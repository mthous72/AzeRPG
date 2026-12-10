import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

CampaignSnapshot _snapshot(String id, int sequence) => CampaignSnapshot(
    id: id, sequence: sequence, createdAt: DateTime.utc(2026, 12, 7, 12));

/// A store whose snapshots are [snapshots], and whose restore runs
/// [onRestore].
class _SnapshotStore extends FakeCampaignStore {
  _SnapshotStore(this.snapshots, {this.onRestore, this.listError});

  List<CampaignSnapshot> snapshots;
  final Object? listError;
  final void Function(String snapshotId)? onRestore;

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async {
    if (listError case final error?) throw error;
    return snapshots;
  }

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) async =>
      onRestore?.call(snapshotId);
}

void main() {
  testWidgets('lists snapshots and requires confirmation before restore', (
    tester,
  ) async {
    var restoreCalls = 0;
    final store = _SnapshotStore([_snapshot('snapshot-1', 3)],
        onRestore: (_) => restoreCalls += 1);
    await tester.pumpWidget(
      MaterialApp(
        home:
            SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: store),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Turn 3'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    expect(find.text('Restore snapshot?'), findsOneWidget);
    expect(restoreCalls, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(restoreCalls, 0);
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();
    expect(restoreCalls, 1);
    expect(find.text('Restored to turn 3.'), findsOneWidget);
  });

  testWidgets('refreshes the list after a successful restore', (tester) async {
    late _SnapshotStore store;
    store = _SnapshotStore([_snapshot('s1', 1), _snapshot('s2', 2)],
        onRestore: (_) => store.snapshots = [_snapshot('s1', 1)]);
    await tester.pumpWidget(MaterialApp(
      home: SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: store),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Turn 2'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(find.text('Restored to turn 1.'), findsOneWidget);
    expect(find.text('Turn 2'), findsNothing);
  });

  testWidgets('shows readable errors for store and other failures',
      (tester) async {
    final store = _SnapshotStore([_snapshot('s1', 1)],
        onRestore: (_) => throw const CampaignApiException(
            'Could not restore this campaign on the device'));
    await tester.pumpWidget(MaterialApp(
      home: SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: store),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(
        find.text(
            'Restore failed: Could not restore this campaign on the device'),
        findsOneWidget);

    final failingList =
        _SnapshotStore(const [], listError: StateError('database locked'));
    // Start a fresh page so its initState loads the failing list.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
      home: SnapshotRestorePage(
        campaignId: 'campaign-2',
        campaignStore: failingList,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Unable to load snapshots. Try again.'), findsOneWidget);
    expect(find.textContaining('Instance of'), findsNothing);
    expect(find.textContaining('database locked'), findsNothing);
  });
}
