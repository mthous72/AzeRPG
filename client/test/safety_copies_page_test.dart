// Safety copies in the app (#562): Delete, Restore snapshot and a Replace
// import keep one, and Safety copies on Resume campaign brings it back.
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/screens/widgets/backup_restore.dart';
import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/portable/safety_copies.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:material_ui/material_ui.dart';

import 'campaign_portability_test.dart' show seedCampaign;
import 'support/fakes.dart';
import 'support/memory_database.dart';

/// Lists the campaigns in [database], and restores [restored] as a restore
/// to an empty campaign would.
class _DeviceCampaigns extends FakeCampaignStore {
  _DeviceCampaigns(this.database);

  final MemoryDatabase database;
  final restored = <String>[];

  @override
  Future<List<CampaignSummary>> listCampaigns() async => [
    for (final row in await database.list('campaigns'))
      CampaignSummary.fromJson(row),
  ];

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async => [
    CampaignSnapshot(
      id: 'snapshot-1',
      sequence: 1,
      createdAt: DateTime.utc(2026, 12, 13),
      playerInput: 'Action 1',
      narration: 'Narration 1.',
    ),
  ];

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) async {
    restored.add(snapshotId);
    await database.restoreCampaignTo(campaignId, 1);
  }
}

void main() {
  late MemoryDatabase device;
  late SafetyCopies copies;

  setUp(() async {
    device = MemoryDatabase();
    copies = SafetyCopies(device);
  });

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    await seedCampaign(device, 'c1', title: 'Marsh Lights');
    await seedCampaign(device, 'c2', title: 'Ash Road');
  });

  /// A file from another device whose "Marsh Lights" has 3 turns.
  Future<PickedFile> otherDevicesFile(WidgetTester tester) async {
    final bytes = (await tester.runAsync(() async {
      final other = MemoryDatabase();
      await seedCampaign(other, 'c1', turns: 3, prefix: 'phone');
      return CampaignPorter(other).export(['c1']);
    }))!;
    return PickedFile(
      name: 'marsh.azerpg.json',
      size: bytes.length,
      bytes: bytes,
    );
  }

  Future<void> replace(WidgetTester tester) async {
    expect(find.text('Campaigns already on this device'), findsOneWidget);
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    bool safety = true,
    PickedFile? picked,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ResumeCampaignPage(
          pickBundle: () async => picked,
          play: PlayServices(
            streamClient: RecoveryProvider(offline: true).client,
            cache: SecureStorageCacheStore(MemoryStorage()),
          ),
          campaignStore: _DeviceCampaigns(device),
          porter: CampaignPorter(device),
          deleter: CampaignDeleter(
            device,
            safetyCopies: safety ? copies : null,
          ),
          safetyCopies: safety ? copies : null,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> delete(WidgetTester tester) async {
    await tapRowAction(tester, 'Marsh Lights', 'Delete');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();
  }

  testWidgets('Safety copies is shown only with the service', (tester) async {
    await seed(tester);
    await open(tester, safety: false);
    expect(find.byKey(const Key('safety-copies')), findsNothing);

    await open(tester);
    expect(find.byKey(const Key('safety-copies')), findsOneWidget);
  });

  testWidgets('a deleted campaign is brought back from Safety copies', (
    tester,
  ) async {
    await seed(tester);
    await open(tester);

    await tapRowAction(tester, 'Marsh Lights', 'Delete');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('A safety copy is kept for 7 days'),
      findsOneWidget,
    );
    expect(find.textContaining('It cannot be undone.'), findsNothing);
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Marsh Lights'), findsNothing);
    expect(find.textContaining(SafetyCopies.whereMessage), findsOneWidget);

    await tester.tap(find.byKey(const Key('safety-copies')));
    await tester.pumpAndSettle();
    expect(find.text('"Marsh Lights"'), findsOneWidget);
    expect(find.textContaining('Deleted · '), findsOneWidget);

    await tester.tap(find.text('Bring back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bring-back-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Brought back "Marsh Lights".'), findsOneWidget);
    expect(find.text('No safety copies are kept.'), findsOneWidget);
    expect(device.tables['campaigns']!.containsKey('c1'), isTrue);
    expect(
      device.tables['turns']!.values.where((row) => row['campaign_id'] == 'c1'),
      hasLength(2),
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Marsh Lights'), findsOneWidget);
  });

  testWidgets('a campaign that cannot be copied asks before it is deleted '
      'without one', (tester) async {
    await seed(tester);
    await tester.runAsync(
      () => device.applyChanges(
        const LocalChanges(deletedRows: [(table: 'characters', id: 'c1-npc')]),
      ),
    );
    await open(tester);

    await delete(tester);
    expect(find.text('No safety copy'), findsOneWidget);
    await tester.tap(find.byKey(const Key('no-copy-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Marsh Lights'), findsOneWidget);
    expect(device.tables['campaigns']!.containsKey('c1'), isTrue);

    await delete(tester);
    await tester.tap(find.byKey(const Key('no-copy-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Marsh Lights'), findsNothing);
    expect(find.text('Deleted "Marsh Lights".'), findsOneWidget);
    expect(await copies.list(), isEmpty);
  });

  testWidgets('a snapshot restore keeps a copy first', (tester) async {
    await seed(tester);
    final store = _DeviceCampaigns(device);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: SnapshotRestorePage(
          campaignId: 'c1',
          campaignStore: store,
          safetyCopies: copies,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(store.restored, ['snapshot-1']);
    expect(find.textContaining('Restored to turn 1.'), findsOneWidget);
    expect(find.textContaining(SafetyCopies.whereMessage), findsOneWidget);
    final [copy] = await copies.list();
    expect(copy.reason, SafetyCopyReason.restore);
    expect(copy.turns, 2);
  });

  testWidgets('an import that replaces a campaign keeps a copy of it', (
    tester,
  ) async {
    await seed(tester);
    await open(tester, picked: await otherDevicesFile(tester));

    await tester.tap(find.byTooltip('Import campaigns'));
    await tester.pumpAndSettle();
    await replace(tester);

    expect(find.textContaining(SafetyCopies.whereMessage), findsOneWidget);
    expect(device.tables['turns']!.keys, contains('c1-phone3'));
    final [copy] = await copies.list();
    expect(copy.reason, SafetyCopyReason.replace);

    await tester.runAsync(() => copies.bringBack(copy.id));
    expect(device.tables['turns']!.keys, isNot(contains('c1-phone3')));
    expect(device.tables['turns']!.keys, containsAll(['c1-t1', 'c1-t2']));
  });

  testWidgets('a restore from backup that replaces a campaign keeps a copy', (
    tester,
  ) async {
    await seed(tester);
    final file = await otherDevicesFile(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => restoreFromBackup(
                context,
                CampaignPorter(device),
                pick: () async => file,
                safetyCopies: copies,
              ),
              child: const Text('Restore'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    await replace(tester);

    expect(find.textContaining(SafetyCopies.whereMessage), findsOneWidget);
    final [copy] = await copies.list();
    expect(copy.reason, SafetyCopyReason.replace);
    expect(copy.titles, ['Marsh Lights']);
  });
}
