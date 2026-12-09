import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_store.dart';
import '../services/user_messages.dart';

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
    if (confirmed != true || _isRestoring) return;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Restore snapshot')),
      body: FutureBuilder<List<CampaignSnapshot>>(
        future: _snapshots,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                describeFailure('Unable to load snapshots', snapshot.error!),
              ),
            );
          }
          final snapshots = snapshot.data ?? const <CampaignSnapshot>[];
          if (snapshots.isEmpty) {
            return const Center(
              child: Text('No snapshots have been created yet.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshots.length,
            itemBuilder: (context, index) {
              final item = snapshots[index];
              return Card(
                child: ListTile(
                  title: Text('Turn ${item.sequence}'),
                  subtitle: Text(item.createdAt.toLocal().toString()),
                  trailing: FilledButton(
                    onPressed: _isRestoring ? null : () => _restore(item),
                    child: const Text('Restore'),
                  ),
                ),
              );
            },
          );
        },
      ),
      bottomSheet: _message == null
          ? null
          : Material(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_message!),
                ),
              ),
            ),
    );
  }
}
