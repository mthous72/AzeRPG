import 'package:material_ui/material_ui.dart';

import '../services/npc_state/npc_state_service.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/director_mode.dart';
import 'widgets/messages.dart';

/// What the player may know of a campaign's primary NPC: their goals,
/// knowledge, emotions, relationships, memories and world facts, as the
/// turns so far have left them.
///
/// The NPC's private notes and director-only entries are shown only while
/// the campaign's director mode is on, each marked as director-only. The
/// player turns it on and off here.
class NpcStatePage extends StatefulWidget {
  const NpcStatePage(
      {required this.campaignId, required this.npcState, super.key});

  final String campaignId;
  final NpcStateService npcState;

  /// [value], a score from -1.0 to 1.0, as the player reads it: always
  /// signed, to two places.
  static String score(double value) {
    final text = value.abs().toStringAsFixed(2);
    // A value that rounds to zero has no sign.
    if (double.parse(text) == 0) return '0.00';
    return value < 0 ? '-$text' : '+$text';
  }

  @override
  State<NpcStatePage> createState() => _NpcStatePageState();
}

class _NpcStatePageState extends State<NpcStatePage> {
  NpcStateView? _view;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final view = await widget.npcState.load(widget.campaignId);
      if (!mounted) return;
      setState(() {
        _view = view;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _view = null;
        _error = error is NpcStateException
            ? error.message
            : describeFailure('That did not work', error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setDirector(bool on) async {
    try {
      await widget.npcState.directorMode.set(widget.campaignId, on: on);
    } catch (error) {
      if (!mounted) return;
      context.showMessage(describeFailure('That did not work', error));
      return;
    }
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    final (left, right) = _loading
        ? (const [Center(child: CircularProgressIndicator())], const <Widget>[])
        : view == null
            ? (
                [
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    ErrorText(_error ?? 'The NPC state could not be loaded.',
                        key: const Key('npc-error')),
                    const SizedBox(height: StorybookSpacing.medium),
                    FilledButton(
                        onPressed: _load, child: const Text('Try again')),
                  ]),
                ],
                const <Widget>[],
              )
            : _state(view);
    return OpenBook.pages(
      title: 'NPC state',
      actions: [
        IconButton(
            onPressed: _loading ? null : _load,
            tooltip: 'Reload NPC state',
            icon: const Icon(Icons.refresh)),
      ],
      left: left,
      right: right,
    );
  }

  /// What the player may know on the left page; the director switch and
  /// what is hidden from the player on the right.
  (List<Widget>, List<Widget>) _state(NpcStateView view) {
    final theme = Theme.of(context);
    return (
      [
        Text(view.name,
            key: const Key('npc-name'), style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text('What you know of ${view.name}, as the turns so far left it.',
            style: theme.textTheme.bodySmall),
        if (view.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.page),
            child: Text(
                'Nothing is recorded yet. A turn played with a model can '
                'change what ${view.name} wants, knows, feels and remembers; '
                'what you may know of it shows here.',
                key: const Key('npc-empty')),
          ),
        ..._texts('Goals', 'npc-goals', view.goals),
        ..._texts('Knowledge', 'npc-knowledge', view.knowledge),
        ..._scores('Emotions', 'npc-emotions', view.emotions),
        ..._scores('Relationships', 'npc-relationships', view.relationships),
        ..._texts('Memories', 'npc-memories', view.memories),
        ..._texts('World facts', 'npc-facts', view.worldFacts),
        // Sets the director switch off from the sections above it when
        // they share one page.
        const SizedBox(height: StorybookSpacing.page),
      ],
      [
        DirectorModeSwitch(
          value: view.director,
          onChanged: _setDirector,
          reveals: "${view.name}'s private notes, and the memories, "
              'relationships and world facts hidden from you',
        ),
        ..._directorTexts(
            'Private notes', 'npc-private-notes', view.privateNotes),
        ..._directorTexts(
            'Hidden relationships', 'npc-director-relationships', [
          for (final item in view.directorRelationships)
            '${item.name}: ${NpcStatePage.score(item.value)}',
        ]),
        ..._directorTexts(
            'Hidden memories', 'npc-director-memories', view.directorMemories),
        ..._directorTexts('Hidden world facts', 'npc-director-facts',
            view.directorWorldFacts),
      ],
    );
  }

  List<Widget> _section(String title, String key, List<Widget> rows) => [
        const SizedBox(height: StorybookSpacing.page),
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: 4),
        Column(
            key: Key(key),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows),
      ];

  /// A titled list of [items], or nothing when there are none.
  List<Widget> _texts(String title, String key, List<String> items) =>
      items.isEmpty
          ? const []
          : _section(title, key, [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('• $item'),
                ),
            ]);

  /// A titled list of director-only [items], each marked as such, or
  /// nothing when there are none.
  List<Widget> _directorTexts(String title, String key, List<String> items) =>
      items.isEmpty
          ? const []
          : _section(title, key, [
              for (final item in items) DirectorOnly(item),
            ]);

  /// A titled list of scores from -1.0 to 1.0, or nothing when there are
  /// none.
  List<Widget> _scores(String title, String key, List<NpcScore> items) =>
      items.isEmpty
          ? const []
          : _section(title, key, [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: MergeSemantics(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${item.name}: '
                              '${NpcStatePage.score(item.value)}'),
                          const SizedBox(height: 2),
                          ExcludeSemantics(
                            child: LinearProgressIndicator(
                                value: ((item.value + 1) / 2).clamp(0, 1)),
                          ),
                        ]),
                  ),
                ),
            ]);
}
