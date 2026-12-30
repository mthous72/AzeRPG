import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../engine/engine.dart'
    show
        ItemUse,
        InventoryRejection,
        ShopView,
        UseMenu,
        gameMasterContinueDirection,
        stripSpeakerTags;
import '../ids.dart';
import '../turn_stream_client.dart';
import '../turns/current_scene.dart';
import '../turns/last_prompt.dart';
import '../user_messages.dart';
import 'conversation_cache.dart';
import 'session_cost.dart';

export 'session_cost.dart';

enum TurnStatus {
  ready,
  connecting,
  streaming,
  completed,
  cancelled,
  timedOut,
  failed,
  offline,
}

/// The state of one campaign's conversation and the turn being played:
/// loading history, sending a turn, retrying it with the same ID after a
/// failure or restart, cancelling it, and undoing or regenerating the
/// latest turn (#546).
class ConversationController extends ChangeNotifier {
  ConversationController({
    required this.campaignId,
    required TurnStreamClient streamClient,
    required this._cache,
    Duration? silenceTimeout,
    String Function()? newTurnId,
  }) : silenceTimeout = silenceTimeout ?? streamClient.timeouts.turnSilence,
       _client = streamClient,
       _newTurnId = newTurnId ?? _defaultTurnId {
    // The story summary (#475) is requested after a turn, apart from it.
    _summaryUsage = streamClient.storySummaryUsage
        .where((used) => used.campaignId == campaignId)
        .listen((used) {
          if (_disposed) return;
          _sessionCost = _sessionCost.add(used.usage);
          _notify();
        });
  }

  static String _defaultTurnId() => newUuid();

  final String campaignId;
  final TurnStreamClient _client;
  final ConversationCache _cache;
  final String Function() _newTurnId;

  /// How long a turn may go without an event before it is reported as
  /// timed out. It limits the silence between events, not the length of the
  /// turn; see [NetworkTimeouts.turnSilence]. A [TurnActivity] counts as an
  /// event, so a model that reasons for longer does not time out (#520).
  final Duration silenceTimeout;

  final _messages = <ConversationMessage>[];
  final _stateOutcomes = <String>[];
  SessionCost _sessionCost = const SessionCost();
  LastPrompt? _lastPrompt;
  TurnStatus _status = TurnStatus.connecting;
  String? _errorMessage;
  String? _lastInput;
  String? _turnId;

  /// Whether the campaign is a game master story (#782): the player directs
  /// it, and an empty direction continues the story.
  bool gameMaster = false;

  /// How many turns the campaign had when its history last loaded; null
  /// until it has loaded, and when only the cached history could be shown.
  int? _turnCount;
  String _recap = '';
  CurrentScene? _scene;
  String? _place;
  List<String> _characterStatus = const [];
  String? _dismissedPacingBeat;
  String? _recapNotice;
  String _partial = '';
  bool _active = false;
  bool _loadingHistory = false;
  bool _cancelRequested = false;
  int _runVersion = 0;
  bool _disposed = false;

  /// Set while [retry] waits for a stopped turn to end (#526).
  bool _settling = false;

  /// Whether the latest turn has a restore point before it, as of the last
  /// load (#546).
  bool _undoable = false;

  /// Set while [undo] restores the campaign (#546).
  bool _undoing = false;

  /// The turn being played, or a stopped one that may still be ending.
  /// Cleared when a turn ends by itself.
  StreamSubscription<TurnEvent>? _subscription;

  /// Completed to close the running turn's model request: on Stop and on
  /// dispose (#526).
  Completer<void>? _abort;
  StreamSubscription<StorySummaryUsage>? _summaryUsage;

  List<ConversationMessage> get messages => List.unmodifiable(_messages);

  /// State changes reported by the turn being played.
  List<String> get stateOutcomes => List.unmodifiable(_stateOutcomes);
  TurnStatus get status => _status;

  /// What the model requests made since this controller was created have
  /// cost. A request is counted when its provider reports it, even when the
  /// turn then fails: it was paid for. A request still running when the turn
  /// is cancelled is not reported, so it is left out. The story summary
  /// requests (#475) made for this campaign while the screen is open are
  /// counted too, as each reports its usage.
  SessionCost get sessionCost => _sessionCost;

  /// The prompt the latest story turn of this session sent, or null before
  /// one has. Kept when that turn fails or is cancelled. Held only here: it
  /// is never cached or saved, because it can name hidden places.
  LastPrompt? get lastPrompt => _lastPrompt;
  String? get errorMessage => _errorMessage;
  String get recap => _recap;

  /// Where the campaign is in its approved outline, or null when it has
  /// none.
  CurrentScene? get scene => _scene;

  /// The place the campaign is at, or null.
  String? get place => _place;

  /// The characters' hit points and conditions when they matter, one line
  /// each; empty when there is nothing to show.
  List<String> get characterStatus => List.unmodifiable(_characterStatus);

  /// A suggestion for a stalled scene, or null when the scene is not
  /// stalled or the player dismissed the suggestion for this beat.
  PacingPrompt? get pacingPrompt {
    final prompt = _scene?.pacing;
    return prompt == null || prompt.beatId == _dismissedPacingBeat
        ? null
        : prompt;
  }

  /// Hides the pacing suggestion until play reaches another beat. Nothing
  /// else changes: the story and the outline stay as they are.
  void dismissPacingPrompt() {
    final prompt = _scene?.pacing;
    if (prompt == null) return;
    _dismissedPacingBeat = prompt.beatId;
    _notify();
  }

  /// Set when the recap could not be loaded; play continues without it.
  String? get recapNotice => _recapNotice;

  /// The narration streamed so far for the turn being played.
  ///
  /// Without its speaker tags (#895), including one still arriving.
  String get partial => stripSpeakerTags(_partial, streaming: true);

  /// Whether the turn being played is working, such as a model reasoning,
  /// but has no narration yet (#520). The play screen shows "Thinking…".
  bool get thinking => _active && busy && partial.isEmpty;

  /// The player's action for the turn being played, until the saved turn
  /// is in [messages] (#748), so the transcript does not shift when the
  /// turn completes. Null for the opening and when no turn is playing.
  String? get playingAction {
    final action = _lastInput;
    if (action == null ||
        action.isEmpty ||
        (gameMaster && action == gameMasterContinueDirection) ||
        _turnId == null ||
        !busy) {
      return null;
    }
    // While loading the history only the end of a streamed turn shows it,
    // not a pending turn recovered after a restart.
    return _loadingHistory && _partial.isEmpty ? null : action;
  }

  bool get loadingHistory => _loadingHistory;

  bool get busy =>
      _loadingHistory ||
      _undoing ||
      _status == TurnStatus.connecting ||
      _status == TurnStatus.streaming;

  /// Whether the turn waiting to be played or retried is the campaign's
  /// opening, which has no player input (#325).
  bool get _pendingOpening => _turnId != null && _lastInput == '';

  /// Whether the campaign's opening turn is being played (see
  /// [startOpening]).
  bool get playingOpening =>
      _pendingOpening &&
      (_status == TurnStatus.connecting || _status == TurnStatus.streaming) &&
      !_loadingHistory;

  /// Whether a new action can be sent: not busy, online, and no earlier turn
  /// waiting to be retried. An opening that did not finish does not count:
  /// the player can type their first action instead, which drops it.
  bool get canSend =>
      !busy &&
      _status != TurnStatus.offline &&
      (_turnId == null || _pendingOpening);

  bool get canCancel => busy && _turnId != null && !_loadingHistory;

  /// Whether the error banner's Retry has something to retry. Not while a
  /// stopped turn is still ending (#526).
  bool get canRetry =>
      !_settling && (_status == TurnStatus.offline || _lastInput != null);

  /// Whether the latest narration offers Undo and Regenerate (#546): the
  /// latest turn has a restore point before it, no turn is running,
  /// stopping or waiting to be retried, and the history loaded from the
  /// device.
  bool get canUndo =>
      _undoable &&
      !busy &&
      !_settling &&
      _turnId == null &&
      _status != TurnStatus.offline;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Loads the turns and recap, recovering a pending turn saved before a
  /// restart. When the server cannot be reached, shows the cached history.
  Future<void> reload() => _reload();

  /// [reload], dropping a pending turn that is not among the stored turns
  /// when [dropPending] is set. Returns whether it dropped one.
  Future<bool> _reload({bool dropPending = false}) async {
    _status = TurnStatus.connecting;
    _errorMessage = null;
    _loadingHistory = true;
    _notify();
    if (_turnId == null) {
      final pending = await _cache.readPending();
      if (pending != null) {
        _turnId = pending.turnId;
        _lastInput = pending.input;
      }
    }
    try {
      final turns = await _client.loadTurns(campaignId);
      _turnCount = turns.length;
      // The recap is a summary only: when it fails, play goes on with the
      // turns, and the last recap stays on screen.
      String? recap;
      try {
        recap = await _client.loadRecap(campaignId);
      } catch (_) {
        recap = null;
      }
      // Like the recap, the scene is extra: play goes on without it.
      CurrentScene? scene;
      try {
        scene = await _client.loadScene(campaignId);
      } catch (_) {
        scene = null;
      }
      // Extra as well.
      String? place;
      try {
        place = await _client.loadPlace(campaignId);
      } catch (_) {
        place = null;
      }
      // Extra as well.
      List<String> status;
      try {
        status = await _client.loadStatus(campaignId);
      } catch (_) {
        status = const [];
      }
      // Extra as well: without it, there is no menu of what to use.
      UseMenu? uses;
      try {
        uses = await _client.loadUses(campaignId);
      } catch (_) {
        uses = null;
      }
      // Extra as well: without it, there is no shop.
      ShopView? shop;
      try {
        shop = await _client.loadShop(campaignId);
      } catch (_) {
        shop = null;
      }
      // Extra as well: without it, Undo and Regenerate are not offered.
      bool undoable;
      try {
        undoable =
            turns.isNotEmpty && await _client.canUndoLastTurn(campaignId);
      } catch (_) {
        undoable = false;
      }
      if (_disposed) return false;
      _messages
        ..clear()
        ..addAll(_messagesFrom(turns));
      // The streamed narration is kept until the saved one replaces it
      // (#748).
      _partial = '';
      if (recap != null) _recap = recap;
      _scene = scene;
      _place = place;
      _characterStatus = status;
      _uses = uses;
      _shop = shop;
      _undoable = undoable;
      _recapNotice = recap == null
          ? 'The recap could not be loaded. You can keep playing.'
          : null;
      // Once the campaign has turns, an opening waiting to be retried is
      // either saved or no longer wanted: there is nothing to recover.
      if (_pendingOpening && turns.isNotEmpty) {
        _turnId = null;
        _lastInput = null;
      }
      if (_turnId != null && turns.any((turn) => turn.id == _turnId)) {
        _turnId = null;
        _lastInput = null;
      }
      var dropped = false;
      if (dropPending && _turnId != null) {
        // Dismissed and not saved: give the action box back (#509).
        _turnId = null;
        _lastInput = null;
        dropped = true;
      }
      _status = _turnId == null ? TurnStatus.ready : TurnStatus.failed;
      if (_turnId != null) {
        _errorMessage = _pendingOpening
            ? 'The opening scene was interrupted. Retry, or type your first '
                  'action.'
            : 'A previous turn was interrupted. Retry to recover it.';
      }
      _notify();
      if (_turnId == null) {
        await _cache.savePending((turnId: _turnId, input: _lastInput));
      }
      _loadingHistory = false;
      _notify();
      return dropped;
    } catch (error) {
      _turnCount = null;
      _undoable = false;
      _loadingHistory = false;
      _partial = '';
      _status = TurnStatus.offline;
      final reason =
          playerMessage(error) ??
          'Unable to load this campaign from the device';
      _errorMessage = '$reason.';
      _notify();
      return false;
    }
  }

  static List<ConversationMessage> _messagesFrom(List<TurnRecord> turns) {
    return [
      for (final turn in turns) ...[
        if (turn.playerInput.isNotEmpty)
          ConversationMessage(text: turn.playerInput, isPlayer: true),
        for (final check in turn.checks)
          ConversationMessage(text: check, isPlayer: false, isCheck: true),
        if (turn.narration.isNotEmpty)
          ConversationMessage.story(turn.narration, turnId: turn.id),
        for (final warning in turn.warnings)
          ConversationMessage(text: warning, isPlayer: false, isWarning: true),
      ],
    ];
  }

  /// What the player can use before their next turn (#1317), or null.
  UseMenu? get uses => _uses;
  UseMenu? _uses;

  /// The saved player characters who could take over (#1330); none when
  /// they cannot be read.
  Future<List<({String id, String name})>> newcomers() async {
    try {
      return await _client.newcomers(campaignId);
    } catch (_) {
      return const [];
    }
  }

  /// Carries on as [characterId] after the player's character died
  /// (#1330). Returns why it was not done, or null when it was.
  Future<String?> playAs(String characterId) async {
    if (!canSend) return 'Wait for the turn to finish.';
    try {
      await _client.playAs(campaignId, characterId);
    } catch (error) {
      return describeFailure('The character could not be changed', error);
    }
    // The character view, the Use menu and the shop are the new one's.
    _picked = null;
    try {
      _characterStatus = await _client.loadStatus(campaignId);
      _uses = await _client.loadUses(campaignId);
      _shop = await _client.loadShop(campaignId);
    } catch (_) {
      // They are loaded again with the next turn.
    }
    if (!_disposed) _notify();
    return null;
  }

  /// The campaign's shop (#1344), or null when there is none now.
  ShopView? get shop => _shop;
  ShopView? _shop;

  /// Buys [buy] or sells [sell] in the shop. Returns why it was not done, or
  /// null when it was.
  Future<String?> trade({String? buy, String? sell}) async {
    if (!canSend) return 'Wait for the turn to finish.';
    try {
      _shop = await _client.shopTrade(campaignId, buy: buy, sell: sell);
    } on InventoryRejection catch (rejection) {
      return 'Not done: ${rejection.problem}.';
    } catch (error) {
      return describeFailure('The shop failed', error);
    }
    // The character view and the Use menu count what was bought.
    try {
      _characterStatus = await _client.loadStatus(campaignId);
      _uses = await _client.loadUses(campaignId);
    } catch (_) {
      // They are loaded again with the next turn.
    }
    if (!_disposed) _notify();
    return null;
  }

  /// What they picked for it, or null.
  ItemUse? get picked => _picked;
  ItemUse? _picked;
  // What the last action sent used, given back with it when it is dropped.
  ItemUse? _sentUse;

  void pick(ItemUse? use) {
    _picked = use;
    _notify();
  }

  /// Sends [input] as a new turn. Returns whether the turn started; the page
  /// clears its input field when it did.
  bool send(String input) {
    final typed = input.trim();
    if ((typed.isEmpty && !gameMaster) || !canSend) return false;
    // A game master who sends nothing continues the story (#782): the turn
    // is the continue direction, which the engine stores and the page does
    // not show.
    final action = typed.isEmpty ? gameMasterContinueDirection : typed;
    _turnId = _newTurnId();
    _lastInput = action;
    _client.chooseUse(_turnId!, _picked);
    _sentUse = _picked;
    _picked = null;
    unawaited(_play(action));
    return true;
  }

  /// Plays the campaign's opening turn when it has none yet: the history
  /// loaded with no turns, nothing is pending, and play is online. Returns
  /// whether it started.
  bool startOpening() {
    if (_turnCount != 0 ||
        _turnId != null ||
        busy ||
        _status == TurnStatus.offline) {
      return false;
    }
    _turnId = _newTurnId();
    _lastInput = '';
    unawaited(_play(''));
    return true;
  }

  /// Plays the last turn again with the same turn ID, so one that reached the
  /// server is recovered rather than played twice. An empty last input is
  /// the campaign's opening.
  ///
  /// A stopped turn may still be saving: Retry waits for it to end first
  /// ([canRetry] is false meanwhile), so the retry replays a turn it saved
  /// rather than saving the same ID again (#526).
  Future<void> retry() async {
    final input = _lastInput;
    if (input == null || _settling || busy || _status == TurnStatus.offline) {
      return;
    }
    final stopped = _subscription;
    if (stopped != null) {
      _settling = true;
      _notify();
      try {
        // It may end with an error; the retry runs either way.
        await stopped.cancel();
      } catch (_) {
      } finally {
        _settling = false;
      }
      if (identical(_subscription, stopped)) _subscription = null;
      _notify();
      if (_disposed || busy || _lastInput != input) return;
    }
    unawaited(_play(input));
  }

  /// Undoes the latest turn (#546): the campaign is restored to the
  /// snapshot before it, so the turn and what it changed are gone, and the
  /// history, recap, scene, place and status are loaded again. Returns the
  /// undone turn's action for the page to put back in the field, empty for
  /// the opening scene, or null when nothing was undone. A failure is shown
  /// as the error and changes nothing.
  Future<String?> undo() async {
    if (!canUndo) return null;
    _undoing = true;
    _errorMessage = null;
    _notify();
    TurnRecord? undone;
    try {
      undone = await _client.undoLastTurn(campaignId);
    } catch (error) {
      _undoing = false;
      if (_disposed) return null;
      _errorMessage = describeFailure('Undo failed', error);
      _notify();
      return null;
    }
    // Cleared without a notice: [_reload] marks the history loading at
    // once, so play stays busy until it is loaded.
    _undoing = false;
    if (_disposed) return null;
    // The restore dropped the cached history and pending turn (#555).
    await _reload();
    // What it used is picked again, with its action (#1317).
    _picked = undone?.use;
    _notify();
    return undone?.playerInput;
  }

  /// Plays the latest turn again (#546): [undo], then the same action as a
  /// new turn with a new ID, or the opening scene again. The check, if the
  /// action needs one, is decided and rolled again. Returns whether the new
  /// turn started.
  Future<bool> regenerate() async {
    final action = await undo();
    if (action == null || _disposed) return false;
    if (action.isEmpty) return startOpening();
    // A continued turn is continued again (#782).
    return send(
      gameMaster && action == gameMasterContinueDirection ? '' : action,
    );
  }

  /// Closes the running turn's model request, if any (#526).
  void _abortRequest() {
    final abort = _abort;
    _abort = null;
    if (abort != null && !abort.isCompleted) abort.complete();
  }

  Future<void> _play(String input) async {
    _status = TurnStatus.connecting;
    _errorMessage = null;
    _notify();
    _cancelRequested = false;
    final run = ++_runVersion;
    _partial = '';
    _active = false;
    _stateOutcomes.clear();
    final saved = await _cache.savePending((
      turnId: _turnId,
      input: _lastInput,
    ));
    if (_disposed || _cancelRequested || run != _runVersion) return;
    if (!saved) {
      _status = TurnStatus.failed;
      _errorMessage = 'Unable to save recovery information. Retry after storage is available.';
      _notify();
      return;
    }
    var partial = '';
    var finished = false;
    final abort = Completer<void>();
    _abort = abort;
    late final StreamSubscription<TurnEvent> subscription;
    // Ended by itself: there is nothing left to wait for or abort.
    void ended() {
      if (identical(_abort, abort)) _abort = null;
      if (identical(_subscription, subscription)) _subscription = null;
    }

    subscription = _subscription = _client
        .streamTurnEvents(
          campaignId: campaignId,
          playerInput: input,
          turnId: _turnId,
          opening: input.isEmpty,
          abortTrigger: abort.future,
        )
        .timeout(silenceTimeout)
        .listen(
          (event) {
            if (_disposed) return;
            // Counted even for a turn no longer shown: it was paid for.
            if (event is TurnUsage) {
              _sessionCost = _sessionCost.add(event);
              _notify();
              return;
            }
            if (event is TurnPromptSent) {
              // Not story progress: the status stays as it is.
              if (run == _runVersion) {
                _lastPrompt = LastPrompt.of(event.prompt);
                _notify();
              }
              return;
            }
            if (run != _runVersion) return;
            switch (event) {
              case TurnActivity():
                // Only resets the silence limit above, and shows "Thinking…"
                // until narration arrives: never story text, never saved (#520).
                if (!_active) {
                  _active = true;
                  _notify();
                }
                return;
              case TurnNarration(:final text):
                partial += text;
              case TurnStateOutcome(:final summary):
                _stateOutcomes.add(summary);
              case TurnRestart():
                // A refused reply is discarded; the turn plays again (#699).
                partial = '';
              case TurnUsage():
              case TurnPromptSent():
                break;
            }
            _status = TurnStatus.streaming;
            _partial = partial;
            _notify();
          },
          onError: (Object error) {
            finished = true;
            ended();
            if (_disposed || run != _runVersion) return;
            final failure = error is TurnStreamException ? error : null;
            _status = error is TimeoutException
                ? TurnStatus.timedOut
                : TurnStatus.failed;
            _stateOutcomes.clear();
            var message =
                failure?.message ??
                (error is TimeoutException
                    ? 'The turn timed out.'
                    : 'The turn stream disconnected.');
            final requestId = failure?.requestId ?? _client.lastRequestId;
            if (requestId != null) message = '$message (Request $requestId)';
            _errorMessage = message;
            _notify();
          },
          onDone: () async {
            ended();
            if (finished || _disposed || run != _runVersion) return;
            // The narration stays on screen until reload shows the saved turn
            // in its place (#748).
            await reload();
            if (!_disposed && _turnId == null && _status == TurnStatus.ready) {
              _status = TurnStatus.completed;
              _notify();
            }
          },
          cancelOnError: true,
        );
  }

  /// Stops the turn being played, and closes its model request at once,
  /// even during the check request or a silent reasoning phase (#526). It
  /// may still have been saved; Retry or reload finds out.
  Future<void> cancel() async {
    _cancelRequested = true;
    _runVersion++;
    _status = TurnStatus.cancelled;
    _errorMessage = 'Turn cancelled. Retry or reload to check its saved state.';
    _notify();
    _abortRequest();
    try {
      await _subscription?.cancel();
    } catch (_) {
      // The stopped turn ends with the abort's error (#526): not shown.
    }
  }

  /// Hides the error. When a turn that failed, timed out or was cancelled is
  /// still pending, checks whether it was saved after all (it is then
  /// shown); if not, drops it so a new action can be sent, and returns its
  /// action for the page to put back in the field (#509). Returns null when
  /// nothing was dropped or the dropped turn was the opening. Offline, only
  /// hides the error.
  Future<String?> dismissError() async {
    _errorMessage = null;
    _notify();
    final turnId = _turnId;
    final action = _lastInput;
    if (turnId == null || busy || _status == TurnStatus.offline) return null;
    // A stopped turn may still be saving: let it finish before checking.
    // It may end with an error, such as the client's idle timeout; the
    // check below runs either way.
    try {
      await _subscription?.cancel();
    } catch (_) {}
    if (_disposed || _turnId != turnId || busy) return null;
    final dropped = await _reload(dropPending: true);
    if (!dropped || action == null || action.isEmpty) return null;
    _picked = _sentUse;
    _notify();
    if (gameMaster && action == gameMasterContinueDirection) return null;
    return action;
  }

  @override
  void dispose() {
    _disposed = true;
    _abortRequest();
    // It may end with the abort's error (#526).
    _subscription?.cancel().ignore();
    unawaited(_summaryUsage?.cancel());
    super.dispose();
  }
}
