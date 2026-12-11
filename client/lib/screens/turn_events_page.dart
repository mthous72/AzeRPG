import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/crash/turn_events.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';

/// The latest turn events kept on the device, newest first, to read, copy
/// or clear (#310). Nothing on this screen sends them anywhere.
class TurnEventsPage extends StatefulWidget {
  const TurnEventsPage({required this.store, super.key});

  final TurnEventStore store;

  @override
  State<TurnEventsPage> createState() => _TurnEventsPageState();
}

class _TurnEventsPageState extends State<TurnEventsPage> {
  List<Map<String, Object?>>? _events;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final events = await widget.store.load();
    if (mounted) setState(() => _events = events);
  }

  Future<void> _copy(List<Map<String, Object?>> events) async {
    await Clipboard.setData(ClipboardData(text: turnEventsText(events)));
    if (!mounted) return;
    context.showMessage('Turn events copied.');
  }

  Future<void> _clear() async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear turn events?'),
        content: const Text('Every turn event on this device is removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Clear')),
        ],
      ),
    );
    if (clear != true || !mounted) return;
    await widget.store.clear();
    await _load();
  }

  static String _title(Map<String, Object?> event) {
    if (event['event'] == campaignModelChangedEvent) {
      return 'Model changed · ${event['model']}';
    }
    if (event['event'] == outlineGeneratedEvent) {
      final category = event['category'];
      return category == null
          ? 'Outline · ${event['outcome']}'
          : 'Outline · ${event['outcome']} · $category';
    }
    final outcome = '${event['outcome'] ?? 'unknown'}';
    final category = event['category'];
    final title = category == null ? outcome : '$outcome · $category';
    final opening = event['opening'];
    return opening is String ? '$title · opening ($opening)' : title;
  }

  static String _subtitle(Map<String, Object?> event) {
    final requestId = event['request_id'];
    return requestId == null
        ? '${event['time']}'
        : '${event['time']} · $requestId';
  }

  @override
  Widget build(BuildContext context) {
    final events = _events;
    final empty = events == null || events.isEmpty;
    return OpenBook.pages(
      title: 'Turn events',
      actions: [
        IconButton(
          key: const Key('turn-events-copy'),
          tooltip: 'Copy turn events',
          onPressed: empty ? null : () => _copy(events),
          icon: const Icon(Icons.copy),
        ),
        IconButton(
          key: const Key('turn-events-clear'),
          tooltip: 'Clear turn events',
          onPressed: empty ? null : _clear,
          icon: const Icon(Icons.delete_outline),
        ),
      ],
      left: const [
        Text('AzeRPG keeps a short record of your latest $maxTurnEvents '
            'turns and model changes on this device: how each turn '
            'ended and which model it asked for, its request ID and '
            'timings, never your keys, characters or story. Nothing '
            'is sent: copy them to share with a problem report.'),
        // Separates the intro from the events when they share one page.
        SizedBox(height: StorybookSpacing.page),
      ],
      right: events == null
          ? const [Center(child: CircularProgressIndicator())]
          : [
              if (events.isEmpty)
                const Text('No turn events.', key: Key('turn-events-none')),
              for (final (index, event) in events.indexed)
                Card(
                  child: ExpansionTile(
                    key: Key('turn-event-$index'),
                    title: Text(_title(event)),
                    subtitle: Text(_subtitle(event)),
                    childrenPadding:
                        const EdgeInsets.all(StorybookSpacing.medium),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                          const JsonEncoder.withIndent('  ').convert(event),
                          style: Theme.of(context).textTheme.code),
                    ],
                  ),
                ),
            ],
    );
  }
}
