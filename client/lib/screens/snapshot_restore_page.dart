import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_store.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';

class SnapshotRestorePage extends StatefulWidget {
  const SnapshotRestorePage({
    required this.campaignId,
    required this.campaignStore,
    super.key,
  });

  final String campaignId;
  final CampaignStore campaignStore;

  @override
  State<SnapshotRestorePage> createState() => _SnapshotRestorePageState();
}

class _SnapshotRestorePageState extends State<SnapshotRestorePage> {
  late Future<List<CampaignSnapshot>> _snapshots;
  String? _message;
  bool _isRestoring = false;

  @override
  void initState() {
    super.initState();
    _snapshots = widget.campaignStore.listSnapshots(widget.campaignId);
  }

  Future<void> _restore(CampaignSnapshot snapshot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore snapshot?'),
        content: Text(
          'This will replace the current campaign state with the state at '
          'turn ${snapshot.sequence}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _isRestoring) return;
    setState(() {
      _isRestoring = true;
      _message = null;
    });
    try {
      await widget.campaignStore.restoreSnapshot(
        campaignId: widget.campaignId,
        snapshotId: snapshot.id,
      );
      if (mounted) {
        setState(() {
          _message = 'Restored to turn ${snapshot.sequence}.';
          // Snapshots after the restored turn are gone; reload the list.
          _snapshots = widget.campaignStore.listSnapshots(widget.campaignId);
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = describeFailure('Restore failed', error));
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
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
    return FutureBuilder<List<CampaignSnapshot>>(
      future: _snapshots,
      builder: (context, snapshot) => OpenBook.pages(
        title: 'Restore snapshot',
        left: [
          Text(
              'Every turn leaves a bookmark. Restoring one puts the campaign '
              'back as it was at that turn; the bookmarks after it are '
              'removed.',
              style: Theme.of(context).textTheme.bodyMedium),
          // Separates the intro from the bookmarks when they share one page.
          const SizedBox(height: StorybookSpacing.medium),
        ],
        right: _bookmarks(context, snapshot, colors),
        footer: _message == null
            ? null
            : Semantics(
                liveRegion: true,
                child: Material(
                  color: colors.secondaryContainer,
                  borderRadius: const BorderRadius.all(StorybookRadii.small),
                  child: Padding(
                    padding: const EdgeInsets.all(StorybookSpacing.medium),
                    child: Text(_message!,
                        style: TextStyle(color: colors.onSecondaryContainer)),
                  ),
                ),
              ),
      ),
    );
  }

  /// One bookmark per snapshot, or what stands in for them.
  List<Widget> _bookmarks(BuildContext context,
      AsyncSnapshot<List<CampaignSnapshot>> snapshot, ColorScheme colors) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (snapshot.hasError) {
      return [
        Text(describeFailure('Unable to load snapshots', snapshot.error!)),
      ];
    }
    final snapshots = snapshot.data ?? const <CampaignSnapshot>[];
    if (snapshots.isEmpty) {
      return const [Text('No snapshots have been created yet.')];
    }
    return [
      for (final item in snapshots)
        Card(
          child: ListTile(
            leading: Icon(Icons.bookmark, color: colors.primary),
            title: Text('Turn ${item.sequence}'),
            subtitle: Text(_when(context, item.createdAt)),
            trailing: FilledButton(
              onPressed: _isRestoring ? null : () => _restore(item),
              child: const Text('Restore'),
            ),
          ),
        ),
    ];
  }
}
