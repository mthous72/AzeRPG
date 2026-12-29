import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart' show gameMasterContinueDirection;
import '../../../services/conversation/conversation_cache.dart';
import '../../../services/conversation/conversation_controller.dart';
import '../../../services/conversation/roleplay_markup.dart';
import '../../../services/reports/reply_report_service.dart';
import '../../../services/settings/read_aloud_settings_store.dart';
import '../../../services/speech/speech_service.dart';
import '../../../theme/storybook_theme.dart';
import 'margin_note.dart';
import 'read_aloud.dart';

/// The conversation so far, with the narration of the turn being played.
///
/// It follows the newest text while the player is at the bottom (#533):
/// it opens there, and stays there as messages are added or the keyboard
/// opens. Scrolling up stops following, so the player's place stays put;
/// scrolling back to the bottom, Jump to latest or sending an action
/// ([followLatest]) resumes it.
///
/// A reply is read from its start (#755): sending shows "Thinking…", but
/// once the reply's first words arrive the list stops following and the
/// text grows in place. When the turn completes, the list jumps so the
/// player's action, or the start of the opening scene, is at the top. A
/// scroll by the player or Jump to latest during the turn cancels that
/// jump; a turn that fails or is cancelled has none.
class PlayMessageList extends StatefulWidget {
  const PlayMessageList({
    required this.controller,
    this.showWarnings = true,
    this.speech,
    this.readAloud,
    this.campaignId,
    this.voices,
    this.onUndo,
    this.onRegenerate,
    this.reports,
    this.onReport,
    this.header,
    super.key,
  });

  /// Shown above the first passage and scrolled with it, such as the cast's
  /// portraits (#1365).
  final Widget? header;

  final ConversationController controller;

  /// Continuity warnings are shown only with Advanced features on (#431).
  final bool showWarnings;

  /// Reads narration aloud (#769): each finished narration gets a play
  /// button. Null shows none.
  final SpeechService? speech;

  /// With [speech], whether each new reply is read once it has finished.
  final ReadAloudSettingsStore? readAloud;

  /// The campaign the narration belongs to, which scopes cloud voice clips
  /// so they go with it (#770).
  final String? campaignId;

  /// The story's speakers and chosen voices at the time of reading (#772).
  final SpeechVoices? Function()? voices;

  /// Undo and Regenerate, shown under the latest narration when the
  /// controller can undo it (#546). Regenerate is disabled when null, such
  /// as while no key is saved.
  final VoidCallback? onUndo;
  final VoidCallback? onRegenerate;

  /// The player's reports, which mark the narrations they are about, and
  /// what the flag under each narration does (#656). Null shows no flag.
  final ReplyReportService? reports;
  final void Function(ConversationMessage message)? onReport;

  @override
  State<PlayMessageList> createState() => PlayMessageListState();
}

class PlayMessageListState extends State<PlayMessageList> {
  /// How close to the bottom, in pixels, still counts as at the bottom.
  static const double _bottomSlack = 24;

  /// Jumps one follow may take before it gives up. Each jump lays out more
  /// of the list, so the end is reached in a few.
  static const int _maxJumps = 50;

  final _scroll = ScrollController();

  /// Whether the list keeps the newest text in view.
  bool _following = true;

  /// Whether a follow is waiting for the end of the frame.
  bool _followScheduled = false;

  /// Whether the player is more than about a screen above the newest text,
  /// which shows Jump to latest.
  bool _showJump = false;

  /// The controller's status when this list last heard from it (#538).
  TurnStatus? _status;

  /// How many narrations there were when the turn began streaming. The
  /// finished turn is announced only when it added one (#538).
  int? _narrationsBefore;

  /// What the hidden live region says on Android: the latest finished
  /// narration or failure (#538).
  String _announcement = '';

  /// Counts the announcements, so the same text twice is still a change.
  int _announcements = 0;

  /// Whether the turn being played ends with the jump to its action
  /// (#755). Set when a turn starts, and on a new list, whose first turn
  /// may already be starting; cleared by a scroll of the player's or Jump
  /// to latest.
  bool _revealPending = true;

  /// Whether the reply's first words have arrived and the list stopped
  /// following for the rest of the turn (#755).
  bool _holding = false;

  /// The item the end-of-turn jump shows at the top: the latest turn's
  /// action, or the first item after it (#755).
  final _revealKey = GlobalKey(debugLabel: 'latest-turn');

  @override
  void initState() {
    super.initState();
    unawaited(widget.reports?.load());
    _status = widget.controller.status;
    widget.controller.addListener(_onController);
  }

  @override
  void didUpdateWidget(PlayMessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onController);
      _status = widget.controller.status;
      _narrationsBefore = null;
      widget.controller.addListener(_onController);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onController);
    _scroll.dispose();
    super.dispose();
  }

  /// The narrator's messages: not the player's, a check or a warning.
  static List<ConversationMessage> _narrations(
    ConversationController controller,
  ) => [
    for (final message in controller.messages)
      if (!message.isPlayer && !message.isCheck && !message.isWarning) message,
  ];

  /// Tells a screen reader that a turn ended, once (#538): its narration
  /// when it finished, its error when it failed, timed out or was
  /// cancelled. Streaming chunks are never announced.
  ///
  /// It also keeps the reply in place while it streams, and jumps to the
  /// turn's action when it completes (#755).
  void _onController() {
    final controller = widget.controller;
    // The reply's first words: stop following, so it is read from its
    // start. Until then "Thinking…" is followed.
    if (_revealPending &&
        !_holding &&
        controller.busy &&
        controller.partial.isNotEmpty) {
      _holding = true;
      // A follow already on its way, as the one sending starts, reaches
      // the end first, then stops ([_scheduleFollow]).
      if (!_followScheduled) _following = false;
    }
    final status = controller.status;
    final was = _status;
    _status = status;
    if (status == was) return;
    switch (status) {
      case TurnStatus.connecting:
        // A turn starts: its end jumps to its action, unless the player
        // scrolls first. After streaming, it is the turn's own reload.
        if (was != TurnStatus.streaming) {
          _revealPending = true;
          _holding = false;
        }
        // A new turn, a retry or Regenerate stops reading (#769).
        unawaited(widget.speech?.stop());
      case TurnStatus.streaming:
        _narrationsBefore = _narrations(controller).length;
      case TurnStatus.completed:
        final before = _narrationsBefore;
        _narrationsBefore = null;
        final narrations = _narrations(controller);
        if (before != null && narrations.length > before) {
          _announce(roleplayPlainText(narrations.last.text));
          _readNew(controller);
        }
        if (_revealPending) _scheduleReveal();
        _revealPending = false;
        _holding = false;
      case TurnStatus.failed:
      case TurnStatus.timedOut:
      case TurnStatus.cancelled:
        _narrationsBefore = null;
        _revealPending = false;
        _holding = false;
        final error = controller.errorMessage;
        if (error != null && error.isNotEmpty) _announce(error);
      case TurnStatus.ready:
      case TurnStatus.offline:
        break;
    }
  }

  /// Reads the reply that just finished when Read new replies aloud is on
  /// (#769), unless a screen reader is running: it announces the reply
  /// itself, and the two would talk over each other.
  void _readNew(ConversationController controller) {
    final speech = widget.speech;
    if (speech == null || !(widget.readAloud?.autoRead ?? false)) return;
    if (WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .accessibleNavigation) {
      return;
    }
    final messages = controller.messages;
    final index = messages.lastIndexWhere(
      (message) => !message.isPlayer && !message.isCheck && !message.isWarning,
    );
    if (index < 0) return;
    final text = messages[index].text;
    unawaited(
      speech.playAuto(
        passageKey(index, text),
        text,
        campaignId: widget.campaignId,
        voices: widget.voices?.call(),
      ),
    );
  }

  /// After the frame, scrolls so the latest turn's action is at the top of
  /// the view (#755), as far as the list can scroll. The action is usually
  /// in view, where the reply began. When a reply came all at once and the
  /// list followed it to its end, the action is above the view and not
  /// built: the list steps up a screen at a time until it is.
  void _scheduleReveal([int tries = 0]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = _revealKey.currentContext;
      if (target == null) {
        if (tries >= _maxJumps) return;
        final position = _scroll.position;
        if (position.pixels <= position.minScrollExtent) return;
        position.jumpTo(
          (position.pixels - position.viewportDimension).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          ),
        );
        _scheduleReveal(tries + 1);
        return;
      }
      _following = false;
      unawaited(Scrollable.ensureVisible(target, alignment: 0));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// The index of the item the end-of-turn jump shows (#755): the latest
  /// action, or, when it shows nothing (only notes, #745) or there is
  /// none (the opening scene), the first message after it. -1 when there
  /// is no such message.
  static int _revealIndex(List<ConversationMessage> messages) {
    final action = messages.lastIndexWhere((message) => message.isPlayer);
    if (action >= 0 && withoutDirectives(messages[action].text).isNotEmpty) {
      return action;
    }
    return action + 1 < messages.length ? action + 1 : -1;
  }

  /// Says [text]. On Android it goes in a hidden live region instead:
  /// Android 16 deprecated announcement events (#538).
  void _announce(String text) {
    if (!mounted) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      setState(() {
        _announcement = text;
        _announcements++;
      });
      return;
    }
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        text,
        Directionality.of(context),
      ),
    );
  }

  /// [child] with the hidden live region of [_announce] on Android. It is
  /// one pixel at the bottom right, so it comes after the story when read
  /// in order, and is a new node for each announcement (#538). The Stack is
  /// always there, so the first announcement keeps the list's place.
  /// The game master's direction (#782): an italic note in the margin, set
  /// apart from the story, which it never joins.
  Widget _direction(String text) => MarginNote(
    'Direction: $text',
    icon: Icons.edit_note,
    speaker: 'Direction',
    italic: true,
    indent: StorybookSpacing.page,
  );

  /// The flag under a narration, or a note once it is reported (#656).
  Widget? _reportButton(ConversationMessage message) {
    final reports = widget.reports;
    final onReport = widget.onReport;
    final campaignId = widget.campaignId;
    if (reports == null ||
        onReport == null ||
        campaignId == null ||
        message.isPlayer ||
        message.turnId == null) {
      return null;
    }
    return ListenableBuilder(
      listenable: reports,
      builder: (context, _) => reports.isReported(campaignId, message.turnId)
          ? TextButton.icon(
              key: Key('reported-${message.turnId}'),
              onPressed: null,
              icon: const Icon(Icons.flag),
              label: const Text('Reported'),
            )
          : IconButton(
              key: Key('report-turn-${message.turnId}'),
              onPressed: () => onReport(message),
              tooltip: 'Report this reply',
              icon: const Icon(Icons.outlined_flag),
            ),
    );
  }

  Widget _withAnnouncement(Widget child) => Stack(
    children: [
      Positioned.fill(child: child),
      if (_announcement.isNotEmpty)
        Positioned(
          right: 0,
          bottom: 0,
          width: 1,
          height: 1,
          child: KeyedSubtree(
            key: ValueKey(_announcements),
            child: Semantics(
              key: const Key('turn-announcement'),
              container: true,
              liveRegion: true,
              label: _announcement,
              child: const SizedBox.expand(),
            ),
          ),
        ),
    ],
  );

  /// Scrolls to the newest text and follows it again: on Jump to latest, and
  /// when the player sends an action, even from higher up (#533). A sent
  /// action shows "Thinking…" this way; the reply is then held in place
  /// (#755).
  void followLatest() {
    _following = true;
    _scheduleFollow();
  }

  /// Jump to latest: the player asked for the newest text, so it is
  /// followed for the rest of the turn, with no jump back at its end
  /// (#755).
  void _jumpToLatest() {
    _revealPending = false;
    _holding = false;
    followLatest();
  }

  /// After the frame, jumps to the end of the list, and again after each
  /// frame until the end stops moving. One jump is not enough: the list
  /// builds its items lazily and only estimates how long it is until the
  /// last ones are laid out.
  void _scheduleFollow([int jumps = 0]) {
    if (_followScheduled || jumps >= _maxJumps) return;
    _followScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _followScheduled = false;
      if (!mounted || !_following || !_scroll.hasClients) return;
      final position = _scroll.position;
      if (position.pixels == position.maxScrollExtent) {
        // At the end: a reply being read from its start is held here.
        if (_holding) _following = false;
        return;
      }
      position.jumpTo(position.maxScrollExtent);
      _scheduleFollow(jumps + 1);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Whether [metrics] is at the bottom of the list.
  static bool _atBottom(ScrollMetrics metrics) =>
      metrics.maxScrollExtent - metrics.pixels <= _bottomSlack;

  /// Shows Jump to latest when the player is more than about one screen
  /// above the newest text.
  void _updateJump(ScrollMetrics metrics) {
    final show =
        metrics.maxScrollExtent - metrics.pixels > metrics.viewportDimension;
    if (show == _showJump) return;
    // A scroll can end during layout; the button waits for the frame's end.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && show != _showJump) setState(() => _showJump = show);
      });
    } else {
      setState(() => _showJump = show);
    }
  }

  /// A scroll by the player, or a jump, decides whether to follow: at the
  /// bottom it follows, above it the list stays put.
  ///
  /// A scroll of the player's own during a turn keeps their place: the
  /// turn ends with no jump (#755). The list's own jumps leave the scroll
  /// direction idle, so they are not counted.
  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is UserScrollNotification &&
        notification.direction != ScrollDirection.idle) {
      _revealPending = false;
      _holding = false;
    }
    if (notification is ScrollUpdateNotification ||
        notification is ScrollEndNotification) {
      _following = _atBottom(notification.metrics);
      _updateJump(notification.metrics);
    }
    return false;
  }

  /// The list's size changed: it grew, or the keyboard opened. A follow
  /// keeps the newest text in view.
  bool _onMetrics(ScrollMetricsNotification notification) {
    if (notification.depth != 0) return false;
    if (_following) {
      _scheduleFollow();
    } else {
      _updateJump(notification.metrics);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final messages = widget.showWarnings
        ? controller.messages
        : [
            for (final message in controller.messages)
              if (!message.isWarning) message,
          ];
    // The streaming card: the narration so far, or "Thinking…" while the
    // model works before its first words (#520).
    final streaming = controller.partial.isNotEmpty && controller.busy;
    final thinking = controller.thinking;
    final card = streaming || thinking;
    final opening = controller.playingOpening;
    // The action being played, shown before its reply (#748).
    final playing = controller.playingAction;
    final action = playing == null ? '' : withoutDirectives(playing);
    final acting = action.isEmpty ? 0 : 1;
    if (messages.isEmpty && !card && acting == 0) {
      // Nothing to keep a place in: the first text is followed.
      _following = true;
      _showJump = false;
      return _withAnnouncement(
        Center(
          child: opening
              ? const OpeningWelcome()
              : Text(
                  controller.gameMaster
                      ? 'Direct the story, or press Continue.'
                      : 'What do you do?',
                ),
        ),
      );
    }
    // New text, a new message or the streaming card: keep it in view.
    if (_following) _scheduleFollow();
    final welcome = opening && card ? 1 : 0;
    // The end-of-turn jump shows this item at the top (#755).
    final revealAt = _revealIndex(messages);
    // Undo and Regenerate go under the latest narration only (#546).
    final undoAt = controller.canUndo && widget.onUndo != null
        ? messages.lastIndexWhere(
            (message) =>
                !message.isPlayer && !message.isCheck && !message.isWarning,
          )
        : -1;
    // The story opens with a drop cap: on the first narration, or on the
    // streaming one while there is none yet (#748).
    final capAt = messages.indexWhere(
      (message) => !message.isPlayer && !message.isCheck && !message.isWarning,
    );
    Widget item(int index) {
      if (acting == 1 && index == messages.length) {
        return controller.gameMaster
            ? _direction(action)
            : StoryPassage(action, player: true);
      }
      if (welcome == 1 && index == messages.length + acting) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Center(child: OpeningWelcome()),
        );
      }
      if (index == messages.length + acting + welcome) {
        // Not a live region: chunks are not read out one by one; the
        // finished turn is announced once (#538).
        // Laid out as the finished narration will be, so the text does not
        // move when the turn completes (#748).
        return streaming
            ? StoryPassage(controller.partial, dropCap: capAt < 0)
            : const Padding(
                padding: EdgeInsets.symmetric(vertical: StoryPassage.gap),
                child: ThinkingLine(),
              );
      }
      final message = messages[index];
      if (message.isCheck) {
        // A note in the margin, under the action it was rolled for (#750).
        return MarginNote(
          message.text,
          icon: Icons.casino_outlined,
          speaker: 'Check',
          indent: StorybookSpacing.page,
        );
      }
      if (message.isWarning) {
        return StoryNotice(
          message.text,
          icon: Icons.warning_amber_outlined,
          speaker: 'Warning',
          key: const Key('continuity-warning'),
        );
      }
      // The player's notes to the narrator are hidden; an action that
      // was only notes shows nothing (#745). The stored text keeps them.
      final shown = message.isPlayer
          ? withoutDirectives(message.text)
          : message.text;
      if (shown.isEmpty) return const SizedBox.shrink();
      // The game master's direction is a note set apart from the story,
      // and an empty turn shows none (#782).
      if (message.isPlayer && controller.gameMaster) {
        return shown == gameMasterContinueDirection
            ? const SizedBox.shrink()
            : _direction(shown);
      }
      final bubble = StoryPassage(
        shown,
        player: message.isPlayer,
        dropCap: index == capAt,
      );
      final speech = widget.speech;
      final play = speech == null || message.isPlayer
          ? null
          : ReadAloudButton(
              speech: speech,
              passageKey: passageKey(index, message.text),
              text: message.text,
              campaignId: widget.campaignId,
              voices: widget.voices,
            );
      final flag = _reportButton(message);
      if (index != undoAt) {
        if (play == null && flag == null) return bubble;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            bubble,
            // Not part of the selectable story text, lined up with Undo.
            SelectionContainer.disabled(
              child: Padding(
                padding: const EdgeInsets.only(left: StorybookSpacing.small),
                child: Wrap(
                  spacing: StorybookSpacing.small,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [?play, ?flag],
                ),
              ),
            ),
          ],
        );
      }
      // Outside the narration's Semantics, which hides its children.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bubble,
          TurnActions(
            leading: play,
            trailing: flag,
            onUndo: widget.onUndo!,
            onRegenerate: widget.onRegenerate,
          ),
        ],
      );
    }

    // The player can select and copy the conversation: drag on desktop,
    // long-press on mobile (#461).
    final list = SelectionArea(
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        itemCount: messages.length + acting + welcome + (card ? 1 : 0),
        itemBuilder: (context, index) {
          final passage = index == revealAt
              ? KeyedSubtree(key: _revealKey, child: item(index))
              : item(index);
          final header = widget.header;
          if (index > 0 || header == null) return passage;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SelectionContainer.disabled(child: header),
              passage,
            ],
          );
        },
      ),
    );
    return _withAnnouncement(
      NotificationListener<ScrollMetricsNotification>(
        onNotification: _onMetrics,
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: Stack(
            children: [
              Positioned.fill(child: list),
              if (_showJump)
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: IconButton.filled(
                    key: const Key('jump-to-latest'),
                    tooltip: 'Jump to latest',
                    onPressed: _jumpToLatest,
                    // The label is the button's name for screen readers.
                    icon: const Icon(
                      Icons.arrow_downward,
                      semanticLabel: 'Jump to latest',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Regenerate and Undo, under the latest narration (#546). Not part of the
/// selectable story text.
class TurnActions extends StatelessWidget {
  const TurnActions({
    super.key,
    this.leading,
    this.trailing,
    required this.onUndo,
    required this.onRegenerate,
  });

  /// Shown before Regenerate: the read-aloud button (#769).
  final Widget? leading;

  /// Shown after Undo: the report flag (#656).
  final Widget? trailing;

  final VoidCallback onUndo;

  /// Null disables Regenerate, as while no key is saved.
  final VoidCallback? onRegenerate;

  @override
  Widget build(BuildContext context) => SelectionContainer.disabled(
    child: Padding(
      padding: const EdgeInsets.only(left: StorybookSpacing.small),
      child: Wrap(
        spacing: StorybookSpacing.small,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ?leading,
          TextButton.icon(
            key: const Key('regenerate-turn'),
            onPressed: onRegenerate,
            icon: const Icon(Icons.refresh),
            label: const Text('Regenerate'),
          ),
          TextButton.icon(
            key: const Key('undo-turn'),
            onPressed: onUndo,
            icon: const Icon(Icons.undo),
            label: const Text('Undo'),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

/// [child], read by a screen reader as "[speaker]: [text]" (#538).
class Spoken extends StatelessWidget {
  const Spoken(this.speaker, this.text, {super.key, required this.child});

  final String speaker;
  final String text;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$speaker: $text',
    excludeSemantics: true,
    child: child,
  );
}

/// One passage of the transcript as book prose (#748): the narration as
/// plain text on the page, the player's action in italics behind a thin
/// margin rule. No card or bubble; the line length is capped for reading.
/// Read by a screen reader as "Narrator: ..." or "You: ...".
class StoryPassage extends StatelessWidget {
  const StoryPassage(
    this.text, {
    super.key,
    this.player = false,
    this.dropCap = false,
  });

  final String text;

  /// The player's action rather than the narrator's.
  final bool player;

  /// Opens with a drop cap: the story's first narration.
  final bool dropCap;

  /// Space above and below a passage.
  static const gap = StorybookSpacing.small;

  /// The widest line, for a comfortable reading measure.
  static const maxWidth = 640.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge?.copyWith(
      height: 1.5,
      fontStyle: player ? FontStyle.italic : null,
    );
    Widget body = StoryText(text, style: style, dropCap: dropCap);
    if (player) {
      body = Container(
        margin: const EdgeInsets.only(left: StorybookSpacing.page),
        padding: const EdgeInsets.only(left: StorybookSpacing.medium),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: theme.colorScheme.primary.withValues(alpha: 0.4),
              width: 2,
            ),
          ),
        ),
        child: body,
      );
    }
    return Spoken(
      player ? 'You' : 'Narrator',
      roleplayPlainText(text),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: gap),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth),
            child: body,
          ),
        ),
      ),
    );
  }
}

/// Story text with its roleplay markup shown (#745): text between
/// asterisks in italics, double asterisks in bold, without the asterisks.
///
/// With [dropCap] the first letter, with any punctuation before it, is set
/// large in the heading face (#748). It stays in the same text, so the
/// passage still selects, copies and matches as one string.
class StoryText extends StatelessWidget {
  const StoryText(this.text, {super.key, this.style, this.dropCap = false});

  final String text;
  final TextStyle? style;
  final bool dropCap;

  /// How much larger than the text the drop cap is.
  static const capScale = 2.6;

  static final _initial = RegExp(
    r'^[^\p{L}\p{N}\s]{0,3}[\p{L}\p{N}]',
    unicode: true,
  );

  static TextStyle? _styleOf(RoleplaySpan span) => span.italic
      ? const TextStyle(fontStyle: FontStyle.italic)
      : span.bold
      ? const TextStyle(fontWeight: FontWeight.bold)
      : null;

  @override
  Widget build(BuildContext context) {
    final children = <InlineSpan>[];
    var capped = !dropCap;
    for (final span in roleplaySpans(text)) {
      final spanStyle = _styleOf(span);
      final initial = capped ? null : _initial.firstMatch(span.text);
      if (span.text.isNotEmpty) capped = true;
      if (initial == null) {
        children.add(TextSpan(text: span.text, style: spanStyle));
        continue;
      }
      final size =
          (style?.fontSize ??
              DefaultTextStyle.of(context).style.fontSize ??
              16) *
          capScale;
      children.add(
        TextSpan(
          text: initial[0],
          style: (spanStyle ?? const TextStyle()).copyWith(
            fontFamily: StorybookFonts.heading,
            fontSize: size,
            height: 1.0,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
      final rest = span.text.substring(initial.end);
      if (rest.isNotEmpty) {
        children.add(TextSpan(text: rest, style: spanStyle));
      }
    }
    return Text.rich(TextSpan(children: children), style: style);
  }
}

/// Shown in the streaming card while the model works before its first
/// words (#520). A live region, so a screen reader says the same text.
class ThinkingLine extends StatefulWidget {
  const ThinkingLine({super.key});

  static const text = 'Thinking…';

  /// Shown after [patience], so a slow model does not look stuck (#1017).
  static const waitingText = 'Still waiting for the model…';
  static const patience = Duration(seconds: 30);

  @override
  State<ThinkingLine> createState() => _ThinkingLineState();
}

class _ThinkingLineState extends State<ThinkingLine> {
  late final Timer _tick;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _seconds++),
    );
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _seconds >= ThinkingLine.patience.inSeconds;
    return Semantics(
      key: const Key('turn-thinking'),
      liveRegion: true,
      // Without the count, so a screen reader is told once, not each second.
      label: waiting ? ThinkingLine.waitingText : ThinkingLine.text,
      excludeSemantics: true,
      child: Text(
        waiting ? '${ThinkingLine.waitingText} $_seconds s' : ThinkingLine.text,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(fontStyle: FontStyle.italic),
      ),
    );
  }
}

/// Shown while the campaign's opening turn plays (#325).
class OpeningWelcome extends StatelessWidget {
  const OpeningWelcome({super.key});

  static const text = 'Your story begins…';

  @override
  Widget build(BuildContext context) => Spoken(
    'Welcome',
    text,
    child: Text(
      text,
      key: const Key('opening-welcome'),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(fontStyle: FontStyle.italic),
    ),
  );
}

/// A line that is not story text: a continuity warning after the narration.
/// It does not block play. (A check's result is a [MarginNote], #750.)
class StoryNotice extends StatelessWidget {
  const StoryNotice(
    this.text, {
    required this.icon,
    required this.speaker,
    super.key,
  });

  final String text;
  final IconData icon;

  /// What a screen reader calls it, "Check" or "Warning" (#538). The icon
  /// is left out: the label already says what it is.
  final String speaker;

  @override
  Widget build(BuildContext context) => Spoken(
    speaker,
    text,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 18)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    ),
  );
}
