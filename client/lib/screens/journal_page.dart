import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show JournalEventType;
import '../services/journal/journal_service.dart';
import '../services/user_messages.dart';
import 'widgets/messages.dart';

/// A campaign's journal, in order: its timeline. Each turn is one entry,
/// under the scene the campaign was at when it was played.
///
/// It shows what the player did and was told, and never the director's
/// notes.
class JournalPage extends StatefulWidget {
  const JournalPage(
      {required this.campaignId, required this.journal, super.key});

  final String campaignId;
  final JournalService journal;

  /// What an entry of [eventType] is marked with, or null for a turn where
  /// only the story went on.
  static String? eventLabel(String eventType) => switch (eventType) {
        JournalEventType.beatFinished => 'A beat finished',
        JournalEventType.stateUpdate => 'The NPC changed',
        JournalEventType.ruleResolution => 'A check was rolled',
        _ => null,
      };

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  List<JournalItem>? _items;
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
      final items = await widget.journal.load(widget.campaignId);
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _items = null;
        _error = error is JournalException
            ? error.message
            : describeFailure('That did not work', error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('Journal'), actions: [
        IconButton(
            onPressed: _loading ? null : _load,
            tooltip: 'Reload journal',
            icon: const Icon(Icons.refresh)),
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : items == null
              ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        ErrorText(_error ?? 'The journal could not be loaded.',
                            key: const Key('journal-error')),
                        const SizedBox(height: 12),
                        FilledButton(
                            onPressed: _load, child: const Text('Try again')),
                      ])))
              : _timeline(items),
    );
  }

  Widget _timeline(List<JournalItem> items) {
    final theme = Theme.of(context);
    if (items.isEmpty) {
      return const Center(
          child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                  'Nothing has happened yet. Each turn you play is added '
                  'here, in order.',
                  key: Key('journal-empty'))));
    }
    String? scene;
    var first = true;
    final children = <Widget>[];
    for (final item in items) {
      // A heading where the scene changes, and where turns stop having one.
      if (first || item.sceneId != scene) {
        final heading = item.sceneTitle == null
            ? (first ? null : 'Not in a scene of the outline')
            : [
                if (item.actTitle case final act?) act,
                item.sceneTitle!,
              ].join(' · ');
        if (heading != null) {
          children.add(Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 4),
            child: Semantics(
                header: true,
                child: Text(heading,
                    key: Key('journal-scene-${item.turnId}'),
                    style: theme.textTheme.titleMedium)),
          ));
        }
      }
      first = false;
      scene = item.sceneId;
      children.add(ListTile(
        key: Key('journal-entry-${item.turnId}'),
        contentPadding: EdgeInsets.zero,
        leading: Text('${item.sequence}', style: theme.textTheme.titleMedium),
        title: Text(item.title),
        subtitle: Text([
          if (item.beatTitle case final beat?) 'Beat: $beat',
          if (JournalPage.eventLabel(item.eventType) case final label?) label,
          item.summary,
        ].join('\n')),
      ));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(
          'The campaign so far, oldest turn first. To go back to an earlier '
          'turn, restore its snapshot from the campaign list.',
          style: theme.textTheme.bodySmall),
      ...children,
    ]);
  }
}
