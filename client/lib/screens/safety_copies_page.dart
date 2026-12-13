import 'package:material_ui/material_ui.dart';

import '../services/portable/campaign_bundle.dart';
import '../services/portable/safety_copies.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';

/// Asks whether to go on with [action] without a safety copy (#562), after
/// one could not be made for [reason]. Returns true to go on.
Future<bool> confirmWithoutSafetyCopy(BuildContext context,
    {required String action, required String reason}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('No safety copy'),
      content: Text('A safety copy could not be kept: $reason Without one, '
          'this cannot be undone. $action anyway?'),
      actions: [
        TextButton(
            key: const Key('no-copy-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel')),
        FilledButton(
            key: const Key('no-copy-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action)),
      ],
    ),
  );
  return confirmed == true;
}

/// The safety copies kept before a delete, a snapshot restore or a Replace
/// import (#562), newest first, each with Bring back.
class SafetyCopiesPage extends StatefulWidget {
  const SafetyCopiesPage({required this.safetyCopies, super.key});

  final SafetyCopies safetyCopies;

  @override
  State<SafetyCopiesPage> createState() => _SafetyCopiesPageState();
}

class _SafetyCopiesPageState extends State<SafetyCopiesPage> {
  late Future<List<SafetyCopy>> _copies = widget.safetyCopies.list();
  String? _message;
  bool _working = false;

  Future<void> _bringBack(SafetyCopy copy) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bring back this copy?'),
        content: Text('${copy.title} will be as it was '
            '${_when(context, copy.createdAt)}. A campaign of it that is on '
            'this device now is replaced, and a safety copy of it is kept '
            'first.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          FilledButton(
              key: const Key('bring-back-confirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Bring back')),
        ],
      ),
    );
    if (confirmed != true || !mounted || _working) return;
    setState(() {
      _working = true;
      _message = null;
    });
    String message;
    try {
      final result = await widget.safetyCopies.bringBack(copy.id);
      message = [
        'Brought back ${copy.title}.',
        if (result.explicitModeMessage case final explicit?) explicit,
      ].join(' ');
    } on SafetyCopyException catch (error) {
      message = 'Nothing was changed: a safety copy of the campaign on this '
          'device could not be kept. ${error.message}';
    } on BundleException catch (error) {
      message = error.message;
    } catch (_) {
      message = 'Could not bring it back. Nothing was changed. Try again.';
    }
    if (!mounted) return;
    setState(() {
      _working = false;
      _message = message;
      _copies = widget.safetyCopies.list();
    });
  }

  /// [time] in the reader's own words: "Monday, December 7, 2026 · 7:00 AM".
  static String _when(BuildContext context, DateTime time) {
    final local = time.toLocal();
    final words = MaterialLocalizations.of(context);
    final clock = words.formatTimeOfDay(TimeOfDay.fromDateTime(local),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
    return '${words.formatFullDate(local)} · $clock';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FutureBuilder<List<SafetyCopy>>(
      future: _copies,
      builder: (context, snapshot) => OpenBook.pages(
        title: 'Safety copies',
        footer: _working
            ? const LinearProgressIndicator(
                semanticsLabel: 'Bringing back a copy')
            : _message == null
                ? null
                : Semantics(
                    liveRegion: true,
                    child: Material(
                      color: colors.secondaryContainer,
                      borderRadius:
                          const BorderRadius.all(StorybookRadii.small),
                      child: Padding(
                        padding: const EdgeInsets.all(StorybookSpacing.medium),
                        child: Text(_message!,
                            style:
                                TextStyle(color: colors.onSecondaryContainer)),
                      ),
                    ),
                  ),
        left: [
          Text(
              'Before a campaign is deleted, restored to a snapshot or '
              'replaced by an import, a copy of it is kept here for 7 days '
              '(the newest ${SafetyCopies.maxCopies}). Bring one back to '
              'put the campaign back as it was.',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: StorybookSpacing.small),
          Text(
              'Safety copies stay on this device: they are not in exports '
              'or backups.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: StorybookSpacing.medium),
        ],
        right: _list(context, snapshot, colors),
      ),
    );
  }

  List<Widget> _list(BuildContext context,
      AsyncSnapshot<List<SafetyCopy>> snapshot, ColorScheme colors) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (snapshot.hasError) {
      return const [Text('Could not load the safety copies. Try again.')];
    }
    final copies = snapshot.data ?? const <SafetyCopy>[];
    if (copies.isEmpty) return const [Text('No safety copies are kept.')];
    return [
      for (final copy in copies)
        Card(
          child: ListTile(
            key: Key('safety-copy-${copy.id}'),
            leading:
                Icon(Icons.restore_from_trash_outlined, color: colors.primary),
            title: Text(copy.title),
            subtitle: Text([
              copy.reason.label,
              _when(context, copy.createdAt),
              '${copy.turns} ${copy.turns == 1 ? 'turn' : 'turns'}',
            ].join(' · ')),
            isThreeLine: true,
            trailing: FilledButton(
              key: Key('bring-back-${copy.id}'),
              onPressed: _working ? null : () => _bringBack(copy),
              child: const Text('Bring back'),
            ),
          ),
        ),
    ];
  }
}
