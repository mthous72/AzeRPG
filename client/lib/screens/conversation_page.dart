import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_model_settings_service.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/conversation/conversation_cache.dart';
import '../services/conversation/conversation_controller.dart';
import '../services/journal/journal_service.dart';
import '../services/local_cache.dart';
import '../services/npc_state/npc_state_service.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/outlines/outline_service.dart';
import '../services/places/places_service.dart';
import '../services/provider_mode.dart';
import '../services/secure_key_store.dart';
import '../services/settings/story_text_size_store.dart';
import '../services/turn_stream_client.dart';
import 'campaign_cast_page.dart';
import 'journal_page.dart';
import 'map_page.dart';
import 'npc_state_page.dart';
import 'outline_review_page.dart';
import 'places_page.dart';
import 'widgets/campaign_model_dialog.dart';
import 'widgets/content_limits_editor.dart';
import 'widgets/play_style_choice.dart';
import 'widgets/story_text_size.dart';

export '../services/conversation/conversation_cache.dart'
    show ConversationMessage;
export '../services/conversation/conversation_controller.dart' show TurnStatus;

/// Plays one campaign: its history, recap and the turn being played. The
/// state lives in a [ConversationController].
class ConversationPage extends StatefulWidget {
  const ConversationPage(
      {required this.campaignId,
      required this.streamClient,
      required this.cache,
      this.outlines,
      this.npcState,
      this.journal,
      this.places,
      this.cast,
      this.playStyle,
      this.contentLimits,
      this.modelSettings,
      this.models,
      this.keyStore,
      this.textSize,
      this.playOpening = false,
      super.key});
  final String campaignId;
  final TurnStreamClient streamClient;

  /// Opens the campaign's other NPCs. Null when campaigns are not kept on
  /// this device, which hides it.
  final CampaignCastService? cast;

  /// Changes the campaign's play style. Null hides the button.
  final PlayStyleService? playStyle;

  /// Changes the campaign's content limits. Null hides the button.
  final ContentLimitsService? contentLimits;

  /// Changes the campaign's model. Null hides the button.
  final CampaignModelSettingsService? modelSettings;

  /// OpenRouter's model list for the model button. Null shows a typed field.
  final OpenRouterModelCatalog? models;

  /// Opens the campaign's outline. Null hides it.
  final OutlineService? outlines;

  /// Opens what the player may know of the primary NPC. Null when NPC
  /// state is not kept on this device, which hides it.
  final NpcStateService? npcState;

  /// Opens the campaign's journal. Null when the journal is not kept on
  /// this device, which hides it.
  final JournalService? journal;

  /// Opens the campaign's places. Null hides it.
  final PlacesService? places;

  /// Where history and a pending turn are cached.
  final LocalCacheStore cache;

  /// Where the OpenRouter key is saved. In direct mode the screen checks
  /// one is saved before play (#323). Null skips the check.
  final SecureKeyStore? keyStore;

  /// Where the story text size is saved (#418). Null hides the Text size
  /// button and the shortcuts, and the story text stays at the system size.
  final StoryTextSizeStore? textSize;

  /// Whether the screen plays the campaign's opening turn when the campaign
  /// has no turns yet (#325).
  final bool playOpening;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final _input = TextEditingController();
  late final ConversationController _controller = ConversationController(
    campaignId: widget.campaignId,
    streamClient: widget.streamClient,
    cache: ConversationCache(widget.cache, widget.campaignId),
  );

  /// Whether an OpenRouter key is saved, in direct mode: null while it is
  /// checked or when there is nothing to check.
  bool? _connected;
  bool _hadError = false;

  bool get _direct => widget.streamClient.mode == ProviderMode.direct;

  /// The story text size, in percent of the system size (#418).
  int _textPercent = StoryTextSize.standard;

  /// Whether the player changed the size: a change made before the saved
  /// size loads wins over it.
  bool _textSizeChanged = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_recheckAfterFailure);
    _start();
    if (widget.textSize case final store?) {
      HardwareKeyboard.instance.addHandler(_handleKey);
      store.load().then((percent) {
        if (mounted && !_textSizeChanged) {
          setState(() => _textPercent = percent);
        }
        // Unreadable: keep the system size.
      }, onError: (Object _) {});
    }
  }

  /// Shows the story text at [percent], saves it and says it. A failed
  /// save keeps the size for this session and shows nothing: it is a
  /// display preference.
  void _setTextSize(int percent) {
    _textSizeChanged = true;
    if (percent != _textPercent) {
      setState(() => _textPercent = percent);
      unawaited(
          widget.textSize!.save(percent).then((_) {}, onError: (Object _) {}));
    }
    _announceTextSize();
  }

  /// Says the size, also at a limit, so a key press is never silent. On
  /// Android the panel's readout is a live region instead: Android has
  /// deprecated announcement events.
  void _announceTextSize() {
    if (defaultTargetPlatform == TargetPlatform.android) return;
    unawaited(SemanticsService.sendAnnouncement(View.of(context),
        'Text size $_textPercent%', Directionality.of(context)));
  }

  /// Ctrl + / Ctrl = larger, Ctrl - smaller, Ctrl 0 reset (#418), while this
  /// page is the current route. A handler on the keyboard, not a Shortcuts
  /// widget, as in OpenBook: it also sees keys when the input line has focus
  /// or when nothing on the page has focus. A dialog or page on top makes the
  /// route not current, so the keys do nothing under it. Key repeats are
  /// ignored, so holding the keys changes one step.
  bool _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    final keyboard = HardwareKeyboard.instance;
    if (!keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return false;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    final key = event.logicalKey;
    final int? percent;
    if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd) {
      percent = StoryTextSize.larger(_textPercent);
    } else if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      percent = StoryTextSize.smaller(_textPercent);
    } else if (key == LogicalKeyboardKey.digit0 ||
        key == LogicalKeyboardKey.numpad0) {
      percent = StoryTextSize.standard;
    } else {
      percent = null;
    }
    if (percent == null) return false;
    _setTextSize(percent);
    return true;
  }

  /// Loads the history and checks for a key, then plays the opening when
  /// the campaign has none yet.
  Future<void> _start() async {
    await Future.wait([_checkConnection(), _controller.reload()]);
    _maybePlayOpening();
  }

  /// Starts the opening once play is possible: not while the key is missing
  /// (#323); the controller checks the rest.
  void _maybePlayOpening() {
    if (widget.playOpening && mounted && _connected != false) {
      _controller.startOpening();
    }
  }

  /// Reads whether a key is saved. A key that cannot be read counts as
  /// missing: no turn could be played with it.
  Future<void> _checkConnection() async {
    final keyStore = widget.keyStore;
    if (!_direct || keyStore == null) return;
    bool connected;
    try {
      final key = await keyStore.readOpenRouterKey();
      connected = key != null && key.trim().isNotEmpty;
    } catch (_) {
      connected = false;
    }
    if (mounted && connected != _connected) {
      setState(() => _connected = connected);
    }
  }

  /// A failed turn may mean the key was deleted since the screen opened.
  void _recheckAfterFailure() {
    final hasError = _controller.errorMessage != null;
    if (hasError && !_hadError) _checkConnection();
    _hadError = hasError;
  }

  /// Opens OpenRouter settings, then checks for a key again.
  Future<void> _openSettings() async {
    await Navigator.of(context).pushNamed('/settings');
    await _checkConnection();
    _maybePlayOpening();
  }

  @override
  void dispose() {
    if (widget.textSize != null) {
      HardwareKeyboard.instance.removeHandler(_handleKey);
    }
    _controller.removeListener(_recheckAfterFailure);
    _controller.dispose();
    _input.dispose();
    super.dispose();
  }

  /// Opens the outline, then reloads: approving one changes the scene.
  Future<void> _openOutline(OutlineService outlines) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => OutlineReviewPage(
            campaignId: widget.campaignId, outlines: outlines)));
    if (mounted && !_controller.busy) await _controller.reload();
  }

  void _openNpcState(NpcStateService npcState) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            NpcStatePage(campaignId: widget.campaignId, npcState: npcState)));
  }

  /// Opens the campaign's other NPCs, then reloads: their hit points and
  /// conditions may be shown.
  Future<void> _openCast(CampaignCastService cast) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            CampaignCastPage(campaignId: widget.campaignId, cast: cast)));
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Lets the player change the campaign's play style, then reloads: the
  /// status lines and checks shown depend on it.
  Future<void> _changePlayStyle(PlayStyleService service) async {
    final String current;
    try {
      current = await service.load(widget.campaignId);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<String>(
        context: context,
        builder: (context) => _PlayStyleDialog(current: current));
    if (chosen == null || chosen == current || !mounted) return;
    try {
      await service.set(widget.campaignId, chosen);
    } on PlayStyleException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
      return;
    }
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Lets the player change the campaign's content limits. They apply from
  /// the next turn, so nothing is reloaded.
  Future<void> _changeContentLimits(ContentLimitsService service) async {
    final ContentLimits? current;
    try {
      current = await service.load(widget.campaignId);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<ContentLimits>(
        context: context,
        builder: (context) =>
            _ContentLimitsDialog(current: current ?? const ContentLimits()));
    if (chosen == null || chosen == current || !mounted) return;
    try {
      await service.set(widget.campaignId, chosen);
    } on ContentLimitsException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  /// Lets the player change the campaign's model. It applies from the next
  /// turn, so nothing is reloaded.
  Future<void> _changeModel(CampaignModelSettingsService service) async {
    final CampaignModelSettings current;
    try {
      current = await service.load(widget.campaignId);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<CampaignModelSettings>(
        context: context,
        builder: (context) =>
            CampaignModelDialog(current: current, catalog: widget.models));
    if (chosen == null || !mounted) return;
    try {
      if (await service.set(widget.campaignId, chosen) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Model saved. Applies from the next turn.')));
      }
    } on CampaignModelSettingsException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  void _openJournal(JournalService journal) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            JournalPage(campaignId: widget.campaignId, journal: journal)));
  }

  void _openPlaces(PlacesService places) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            PlacesPage(campaignId: widget.campaignId, places: places)));
  }

  void _openMap(PlacesService places) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            MapPage(campaignId: widget.campaignId, places: places)));
  }

  void _send() {
    if (_connected == false) return;
    if (_controller.send(_input.text)) _input.clear();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final controller = _controller;
          return Scaffold(
            appBar: AppBar(title: const Text('Play'), actions: [
              if (widget.outlines case final outlines?)
                IconButton(
                    onPressed:
                        controller.busy ? null : () => _openOutline(outlines),
                    tooltip: 'Campaign outline',
                    icon: const Icon(Icons.account_tree_outlined)),
              if (widget.npcState case final npcState?)
                IconButton(
                    onPressed:
                        controller.busy ? null : () => _openNpcState(npcState),
                    tooltip: 'NPC state',
                    icon: const Icon(Icons.psychology_outlined)),
              if (widget.cast case final cast?)
                IconButton(
                    onPressed: controller.busy ? null : () => _openCast(cast),
                    tooltip: 'Campaign NPCs',
                    icon: const Icon(Icons.groups_outlined)),
              if (widget.playStyle case final playStyle?)
                IconButton(
                    key: const Key('play-style'),
                    onPressed: controller.busy
                        ? null
                        : () => _changePlayStyle(playStyle),
                    tooltip: 'Play style',
                    icon: const Icon(Icons.tune)),
              if (widget.contentLimits case final contentLimits?)
                IconButton(
                    key: const Key('content-limits'),
                    onPressed: controller.busy
                        ? null
                        : () => _changeContentLimits(contentLimits),
                    tooltip: 'Content limits',
                    icon: const Icon(Icons.shield_outlined)),
              if (widget.modelSettings case final modelSettings?)
                IconButton(
                    key: const Key('campaign-model'),
                    onPressed: controller.busy
                        ? null
                        : () => _changeModel(modelSettings),
                    tooltip: 'Model',
                    icon: const Icon(Icons.smart_toy_outlined)),
              if (widget.journal case final journal?)
                IconButton(
                    onPressed:
                        controller.busy ? null : () => _openJournal(journal),
                    tooltip: 'Journal',
                    icon: const Icon(Icons.menu_book_outlined)),
              if (widget.places case final places?)
                IconButton(
                    onPressed:
                        controller.busy ? null : () => _openPlaces(places),
                    tooltip: 'Places',
                    icon: const Icon(Icons.place_outlined)),
              if (widget.places case final places?)
                IconButton(
                    onPressed: controller.busy ? null : () => _openMap(places),
                    tooltip: 'Map',
                    icon: const Icon(Icons.map_outlined)),
              IconButton(
                  onPressed: controller.busy ? null : controller.reload,
                  tooltip: 'Reload campaign',
                  icon: const Icon(Icons.refresh))
            ]),
            body: Column(children: [
              if (_direct) _SessionCostBar(cost: controller.sessionCost),
              if (!_direct) const _OfflineNotice(),
              if (controller.recap.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.all(12),
                    // The recap starts with its own label, such as "Offline
                    // recap" (#387).
                    child: Text(controller.recap, key: const Key('recap'))),
              if (controller.place case final place?)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('Place: $place', key: const Key('current-place')),
                ),
              if (controller.scene case final scene?)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    scene.objective.isEmpty
                        ? 'Scene: ${scene.title}'
                        : 'Scene: ${scene.title}\n'
                            'Objective: ${scene.objective}',
                    key: const Key('current-scene'),
                  ),
                ),
              for (final line in controller.characterStatus)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(children: [
                    const Icon(Icons.favorite_border, size: 16),
                    const SizedBox(width: 6),
                    Expanded(child: Text(line)),
                  ]),
                ),
              if (controller.pacingPrompt case final prompt?)
                _PacingPrompt(
                    message: prompt.message,
                    onDismiss: controller.dismissPacingPrompt),
              if (controller.recapNotice case final notice?)
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(notice, key: const Key('recap-notice'))),
              // Always wrapped, also at 100%, so the tree keeps its shape
              // and the list its scroll position (#418).
              Expanded(
                  child: StoryTextScale(
                      percent: _textPercent,
                      child: _MessageList(controller: controller))),
              for (final outcome in controller.stateOutcomes) Text(outcome),
              Text(
                  'Status: ${controller.status == TurnStatus.timedOut ? 'timed out' : controller.status.name}'),
              if (controller.canCancel)
                TextButton(
                    onPressed: controller.cancel, child: const Text('Cancel')),
              if (_connected == false)
                _ConnectBanner(onOpenSettings: _openSettings)
              else if (controller.errorMessage != null)
                _TurnErrorBanner(controller: controller),
              _Composer(
                  input: _input,
                  enabled: controller.canSend && _connected != false,
                  onSend: _send,
                  textPercent: _textPercent,
                  textSizeButton: widget.textSize == null
                      ? null
                      : StoryTextSizeButton(
                          percent: _textPercent, onChanged: _setTextSize)),
            ]),
          );
        },
      );
}

/// The conversation so far, with the narration of the turn being played.
class _MessageList extends StatelessWidget {
  const _MessageList({required this.controller});

  final ConversationController controller;

  @override
  Widget build(BuildContext context) {
    final messages = controller.messages;
    final streaming = controller.partial.isNotEmpty && controller.busy;
    final opening = controller.playingOpening;
    if (messages.isEmpty && !streaming) {
      return Center(
          child: opening
              ? const _OpeningWelcome()
              : const Text('What do you do?'));
    }
    final welcome = opening && streaming ? 1 : 0;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: messages.length + welcome + (streaming ? 1 : 0),
      itemBuilder: (context, index) {
        if (welcome == 1 && index == messages.length) {
          return const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(child: _OpeningWelcome()));
        }
        if (index == messages.length + welcome) {
          return Card(
              child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(controller.partial),
          ));
        }
        final message = messages[index];
        if (message.isCheck) {
          return _Notice(message.text, icon: Icons.casino_outlined);
        }
        if (message.isWarning) {
          return _Notice(message.text,
              icon: Icons.warning_amber_outlined,
              key: const Key('continuity-warning'));
        }
        return Align(
          alignment:
              message.isPlayer ? Alignment.centerRight : Alignment.centerLeft,
          child: Card(
              child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(message.text),
          )),
        );
      },
    );
  }
}

/// Shown while the campaign's opening turn plays (#325).
class _OpeningWelcome extends StatelessWidget {
  const _OpeningWelcome();

  @override
  Widget build(BuildContext context) => Text('Your story begins…',
      key: const Key('opening-welcome'),
      textAlign: TextAlign.center,
      style: Theme.of(context)
          .textTheme
          .bodyMedium
          ?.copyWith(fontStyle: FontStyle.italic));
}

/// A line that is not story text: the result of a narrative check, between
/// the action it was rolled for and the narration that follows from it, or
/// a continuity warning after the narration. Neither blocks play.
class _Notice extends StatelessWidget {
  const _Notice(this.text, {required this.icon, super.key});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Flexible(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      ]));
}

/// Chooses the campaign's play style. Pops the style chosen, or null.
class _PlayStyleDialog extends StatefulWidget {
  const _PlayStyleDialog({required this.current});

  final String current;

  @override
  State<_PlayStyleDialog> createState() => _PlayStyleDialogState();
}

class _PlayStyleDialogState extends State<_PlayStyleDialog> {
  late String _style = widget.current;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Play style'),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlayStyleChoice(
                  value: _style,
                  onChanged: (style) => setState(() => _style = style)),
              const SizedBox(height: 12),
              const Text('Applies from the next turn. Hit points, conditions '
                  'and checks already recorded are kept, and hidden while '
                  'the campaign is Narrative.'),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('play-style-save'),
              onPressed: () => Navigator.of(context).pop(_style),
              child: const Text('Save')),
        ],
      );
}

/// Changes the campaign's content limits. Pops the limits chosen, or null.
class _ContentLimitsDialog extends StatefulWidget {
  const _ContentLimitsDialog({required this.current});

  final ContentLimits current;

  @override
  State<_ContentLimitsDialog> createState() => _ContentLimitsDialogState();
}

class _ContentLimitsDialogState extends State<_ContentLimitsDialog> {
  late ContentLimits _limits = widget.current;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Content limits'),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ContentLimitsEditor(
                    value: _limits,
                    onChanged: (limits) => setState(() => _limits = limits)),
                const SizedBox(height: 12),
                const Text('Applies from the next turn.'),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('content-limits-save'),
              onPressed: () => Navigator.of(context).pop(_limits),
              child: const Text('Save')),
        ],
      );
}

/// Says play needs OpenRouter, in direct mode with no key saved (#323).
class _ConnectBanner extends StatelessWidget {
  const _ConnectBanner({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => MaterialBanner(
        key: const Key('connect-openrouter'),
        leading: const Icon(Icons.link_off),
        content: const Text(
            'AzeRPG plays through OpenRouter, and no OpenRouter key is saved. '
            'Nothing can happen in the story until you connect: save your '
            'key in OpenRouter settings.'),
        actions: [
          TextButton(
              key: const Key('connect-openrouter-settings'),
              onPressed: onOpenSettings,
              child: const Text('OpenRouter settings')),
        ],
      );
}

/// What this session's model requests have cost so far, as OpenRouter
/// reported it for the model each one used. An estimate: OpenRouter's own
/// activity page has the billed amounts.
class _SessionCostBar extends StatelessWidget {
  const _SessionCostBar({required this.cost});

  final SessionCost cost;

  @override
  Widget build(BuildContext context) {
    final model = cost.model;
    final style = Theme.of(context).textTheme.bodySmall;
    return Tooltip(
      message: 'An estimate from what OpenRouter reported for each request '
          'since this screen opened. Your OpenRouter activity page has the '
          'amounts billed.',
      child: Padding(
        key: const Key('session-cost'),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Row(children: [
          const Icon(Icons.payments_outlined, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              model == null ? cost.summary : '${cost.summary} · $model',
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ]),
      ),
    );
  }
}

/// Says an offline build's narration is a placeholder (#323).
class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: Row(key: Key('offline-notice'), children: [
          Icon(Icons.cloud_off, size: 16),
          SizedBox(width: 6),
          Expanded(
              child: Text('Offline test build: turns are placeholder text, '
                  'not a story. Release builds play through OpenRouter.')),
        ]),
      );
}

/// The last error, with Retry (or reload when offline) and Dismiss.
class _TurnErrorBanner extends StatelessWidget {
  const _TurnErrorBanner({required this.controller});

  final ConversationController controller;

  @override
  Widget build(BuildContext context) =>
      MaterialBanner(content: Text(controller.errorMessage ?? ''), actions: [
        TextButton(
            onPressed: controller.status == TurnStatus.offline
                ? controller.reload
                : controller.canRetry
                    ? controller.retry
                    : null,
            child: const Text('Retry')),
        TextButton(
            onPressed: controller.dismissError, child: const Text('Dismiss')),
      ]);
}

/// The action field and Send button, with the Text size button first when
/// there is one. Only the field is at the story text size (#418): the
/// buttons, and the panel the Text size button opens, are not.
class _Composer extends StatelessWidget {
  const _Composer(
      {required this.input,
      required this.enabled,
      required this.onSend,
      required this.textPercent,
      this.textSizeButton});

  final TextEditingController input;
  final bool enabled;
  final VoidCallback onSend;
  final int textPercent;
  final Widget? textSizeButton;

  @override
  Widget build(BuildContext context) => SafeArea(
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            if (textSizeButton case final button?) ...[
              button,
              const SizedBox(width: 8),
            ],
            Expanded(
                child: StoryTextScale(
              percent: textPercent,
              child: TextField(
                  controller: input,
                  enabled: enabled,
                  minLines: 1,
                  maxLines: 4,
                  onSubmitted: (_) => onSend(),
                  decoration: const InputDecoration(
                      hintText: 'Describe an action or dialogue',
                      border: OutlineInputBorder())),
            )),
            const SizedBox(width: 8),
            IconButton.filled(
                onPressed: enabled ? onSend : null,
                tooltip: 'Send',
                icon: const Icon(Icons.send)),
          ])));
}

/// A suggestion for a stalled scene. It is advice only: the player may
/// follow it, ignore it or dismiss it, and it sends nothing by itself.
class _PacingPrompt extends StatelessWidget {
  const _PacingPrompt({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Padding(
      key: const Key('pacing-prompt'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(children: [
        const Icon(Icons.lightbulb_outline),
        const SizedBox(width: 8),
        Expanded(child: Text('Suggestion: $message')),
        TextButton(
            key: const Key('pacing-dismiss'),
            onPressed: onDismiss,
            child: const Text('Dismiss')),
      ]));
}
