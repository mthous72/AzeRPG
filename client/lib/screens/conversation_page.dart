import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/conversation/conversation_cache.dart';
import '../services/conversation/conversation_controller.dart';
import '../services/journal/journal_service.dart';
import '../services/local_cache.dart';
import '../services/npc_state/npc_state_service.dart';
import '../services/outlines/outline_service.dart';
import '../services/turn_stream_client.dart';
import 'campaign_cast_page.dart';
import 'journal_page.dart';
import 'npc_state_page.dart';
import 'outline_review_page.dart';
import 'widgets/content_limits_editor.dart';
import 'widgets/play_style_choice.dart';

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
      this.cast,
      this.playStyle,
      this.contentLimits,
      super.key});
  final String campaignId;
  final TurnStreamClient streamClient;

  /// Opens the campaign's other NPCs. Null when campaigns are not kept on
  /// this device, which hides it.
  final CampaignCastService? cast;

  /// Changes the campaign's play style. Null hides the button, as in the
  /// web build.
  final PlayStyleService? playStyle;

  /// Changes the campaign's content limits. Null hides the button, as in
  /// the web build.
  final ContentLimitsService? contentLimits;

  /// Opens the campaign's outline. Null when outlines are not kept on
  /// this device (backend mode and the web build), which hides it.
  final OutlineService? outlines;

  /// Opens what the player may know of the primary NPC. Null when NPC
  /// state is not kept on this device, which hides it.
  final NpcStateService? npcState;

  /// Opens the campaign's journal. Null when the journal is not kept on
  /// this device, which hides it.
  final JournalService? journal;

  /// Where history and a pending turn are cached.
  final LocalCacheStore cache;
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

  @override
  void initState() {
    super.initState();
    _controller.reload();
  }

  @override
  void dispose() {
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

  void _openJournal(JournalService journal) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            JournalPage(campaignId: widget.campaignId, journal: journal)));
  }

  void _send() {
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
              if (widget.journal case final journal?)
                IconButton(
                    onPressed:
                        controller.busy ? null : () => _openJournal(journal),
                    tooltip: 'Journal',
                    icon: const Icon(Icons.menu_book_outlined)),
              IconButton(
                  onPressed: controller.busy ? null : controller.reload,
                  tooltip: 'Reload campaign',
                  icon: const Icon(Icons.refresh))
            ]),
            body: Column(children: [
              if (controller.recap.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text('Recap: ${controller.recap}')),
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
              Expanded(child: _MessageList(controller: controller)),
              for (final outcome in controller.stateOutcomes) Text(outcome),
              Text(
                  'Status: ${controller.status == TurnStatus.timedOut ? 'timed out' : controller.status.name}'),
              if (controller.canCancel)
                TextButton(
                    onPressed: controller.cancel, child: const Text('Cancel')),
              if (controller.errorMessage != null)
                _TurnErrorBanner(controller: controller),
              _Composer(
                  input: _input, enabled: controller.canSend, onSend: _send),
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
    if (messages.isEmpty && !streaming) {
      return const Center(child: Text('What do you do?'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: messages.length + (streaming ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) {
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

/// The action field and Send button.
class _Composer extends StatelessWidget {
  const _Composer(
      {required this.input, required this.enabled, required this.onSend});

  final TextEditingController input;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => SafeArea(
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
                child: TextField(
                    controller: input,
                    enabled: enabled,
                    minLines: 1,
                    maxLines: 4,
                    onSubmitted: (_) => onSend(),
                    decoration: const InputDecoration(
                        hintText: 'Describe an action or dialogue',
                        border: OutlineInputBorder()))),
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
