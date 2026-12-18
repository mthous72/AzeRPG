// Duplicate a campaign, or branch it from a snapshot, as a new campaign
// (#563). The original is never changed.
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_duplicator.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:material_ui/material_ui.dart';

import 'campaign_portability_test.dart' show seedCampaign;
import 'support/fakes.dart';
import 'support/long_campaign.dart';
import 'support/memory_database.dart';

/// Every table that holds a campaign's rows, besides `campaigns`.
const _campaignTables = [
  'turns',
  'snapshots',
  'recaps',
  EngineTables.outlines,
  EngineTables.npcStates,
  EngineTables.mechanicalStates,
  EngineTables.journalEntries,
  EngineTables.campaignFacts,
  EngineTables.locations,
  EngineTables.storySummaries,
];

/// Every row of campaign [id], by table, to compare before and after.
Future<Map<String, Object?>> _rowsOf(LocalDatabaseApi db, String id) async => {
  'campaigns': await db.get('campaigns', id),
  for (final table in _campaignTables)
    table: await db.listCampaignItems(table, id),
};

/// [id]'s turns' sequences, in order.
Future<List<Object?>> _sequences(LocalDatabaseApi db, String id) async => [
  for (final turn in await db.listCampaignItems('turns', id)) turn['sequence'],
];

/// The campaign IDs on [db].
Future<Set<String>> _campaignIds(LocalDatabaseApi db) async => {
  for (final row in await db.list('campaigns')) row['id'] as String,
};

/// A database whose restore fails, to show a failed branch leaves nothing.
class _FailingRestore extends MemoryDatabase {
  @override
  Future<void> restoreCampaignTo(String campaignId, int sequence) async =>
      throw StateError('restore failed');
}

void main() {
  group('CampaignDuplicator on the long campaign', () {
    final campaign = LongCampaign.load();
    late MemoryDatabase db;

    setUp(() async {
      db = MemoryDatabase();
      await campaign.playInto(db);
    });

    test(
      'a branch from turn 12 has turns 1-12; the original is unchanged',
      () async {
        final before = await _rowsOf(db, campaign.id);
        final characters = (await db.list('characters')).length;
        final sequences = await _sequences(db, campaign.id);

        final branch = await CampaignDuplicator(db)
            .branch(campaign.id, sequence: 12);

        expect(branch.id, isNot(campaign.id));
        expect(branch.title, endsWith('(from turn 12)'));
        expect(await _sequences(db, branch.id), [
          for (final at in sequences)
            if ((at as int) <= 12) at,
        ]);
        expect(await _sequences(db, branch.id), hasLength(12));
        final snapshots = [
          for (final row in await db.listCampaignItems('snapshots', branch.id))
            row['sequence'] as int,
        ];
        expect(snapshots.reduce((a, b) => a > b ? a : b), 12);

        // The original: every row as it was, and no character added.
        expect(await _rowsOf(db, campaign.id), before);
        expect((await db.list('characters')).length, characters);
        expect(await _campaignIds(db), {campaign.id, branch.id});
      },
    );

    test('a branch has the state a restore to that turn puts back', () async {
      final branch = await CampaignDuplicator(db)
          .branch(campaign.id, sequence: 12);
      final restored = MemoryDatabase();
      await campaign.playInto(restored);
      await restored.restoreCampaignTo(campaign.id, 12);

      for (final table in [
        EngineTables.npcStates,
        EngineTables.mechanicalStates,
        EngineTables.journalEntries,
        EngineTables.campaignFacts,
        EngineTables.locations,
      ]) {
        expect(
          (await db.listCampaignItems(table, branch.id)).length,
          (await restored.listCampaignItems(table, campaign.id)).length,
          reason: table,
        );
      }
    });

    test(
      'a duplicate has every turn under new IDs and the same characters',
      () async {
        final before = await _rowsOf(db, campaign.id);
        final characters = (await db.list('characters')).length;

        final copy = await CampaignDuplicator(db).duplicate(campaign.id);

        final original = await db.get('campaigns', campaign.id);
        final row = await db.get('campaigns', copy.id);
        expect(copy.title, '${original!['title']} (copy)');
        expect(row!['title'], copy.title);
        expect(row['user_character_id'], original['user_character_id']);
        expect(row['primary_npc_id'], original['primary_npc_id']);
        expect(
          await _sequences(db, copy.id),
          await _sequences(db, campaign.id),
        );
        for (final table in [
          'turns',
          'snapshots',
          EngineTables.journalEntries,
        ]) {
          final ids = {
            for (final r in await db.listCampaignItems(table, campaign.id))
              r['id'],
          };
          for (final r in await db.listCampaignItems(table, copy.id)) {
            expect(ids, isNot(contains(r['id'])), reason: table);
          }
        }
        expect((await db.list('characters')).length, characters);
        expect(await _rowsOf(db, campaign.id), before);
      },
    );

    test('a branch plays on: its latest turn can be undone', () async {
      final branch = await CampaignDuplicator(db)
          .branch(campaign.id, sequence: 12);
      final store = LocalTurnStore(db, recapLabel: 'Recap');

      expect(await store.canUndoLastTurn(branch.id), isTrue);
      final undone = await store.undoLastTurn(branch.id);
      expect(undone?['sequence'], 12);
      expect(await _sequences(db, branch.id), hasLength(11));
      expect(
        await _sequences(db, campaign.id),
        hasLength(campaign.turns.length + 1),
      );
    });

    test('a branch from the latest turn is a whole copy', () async {
      final latest = (await _sequences(db, campaign.id)).last as int;
      final branch = await CampaignDuplicator(db)
          .branch(campaign.id, sequence: latest);
      expect(
        await _sequences(db, branch.id),
        await _sequences(db, campaign.id),
      );
    });

    test('a turn with no snapshot is refused, and nothing is saved', () async {
      final ids = await _campaignIds(db);
      await expectLater(
        CampaignDuplicator(db).branch(campaign.id, sequence: 999),
        throwsA(
          isA<CampaignApiException>().having(
            (e) => e.message,
            'message',
            contains('no restore point at turn 999'),
          ),
        ),
      );
      expect(await _campaignIds(db), ids);
    });
  });

  test('a branch that cannot be cut back leaves no copy', () async {
    final db = _FailingRestore();
    await seedCampaign(db, 'c1', turns: 3);

    await expectLater(
      CampaignDuplicator(db).branch('c1', sequence: 1),
      throwsA(isA<StateError>()),
    );
    expect(await _campaignIds(db), {'c1'});
    expect(await db.listCampaignItems('turns', 'c1'), hasLength(3));
    for (final table in _campaignTables) {
      final rows = [
        for (final row in await db.list(table))
          if (row['campaign_id'] != 'c1' && row['campaign_id'] != null) row,
      ];
      expect(rows, isEmpty, reason: table);
    }
  });

  group('pages', () {
    late MemoryDatabase device;

    setUp(() => device = MemoryDatabase());

    Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
      await seedCampaign(device, 'c1', title: 'Marsh Lights', turns: 3);
    });

    Future<void> openResume(
      WidgetTester tester, {
      required bool advanced,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ResumeCampaignPage(
            campaignStore: LocalCampaignStore.fromDatabase(device),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              advancedFeatures: advanced,
            ),
            duplicator: CampaignDuplicator(device),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final advanced in [false, true]) {
      testWidgets('Duplicate makes a copy and lists it '
          '(${advanced ? 'Advanced' : 'simple'} mode)', (tester) async {
        await seed(tester);
        await openResume(tester, advanced: advanced);

        await tapRowAction(tester, 'Marsh Lights', 'Duplicate');
        await tester.pumpAndSettle();

        expect(
          find.text('Duplicated as "Marsh Lights (copy)".'),
          findsOneWidget,
        );
        expect(find.text('Marsh Lights (copy)'), findsOneWidget);
        expect(find.text('Marsh Lights'), findsOneWidget);
        expect(device.tables['campaigns'], hasLength(2));
      });
    }

    testWidgets('Duplicate is hidden without the service', (tester) async {
      await seed(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ResumeCampaignPage(
            campaignStore: LocalCampaignStore.fromDatabase(device),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(await rowOffers(tester, 'Marsh Lights', 'Duplicate'), isFalse);
    });

    testWidgets('Branch on a bookmark starts a new campaign from that turn', (
      tester,
    ) async {
      // Tall enough that every bookmark is built.
      tester.view.physicalSize = const Size(1280, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await seed(tester);
      final store = LocalCampaignStore.fromDatabase(device);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: SnapshotRestorePage(
            campaignId: 'c1',
            campaignStore: store,
            duplicator: CampaignDuplicator(device),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Branching starts a new campaign'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Branch from turn 2'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Started "Marsh Lights (from turn 2)". This campaign is '
          'unchanged.',
        ),
        findsOneWidget,
      );
      // This campaign's bookmarks are all still there.
      expect(find.byTooltip('Branch from turn 3'), findsOneWidget);
      final branch = device.tables['campaigns']!.values.singleWhere(
        (row) => row['id'] != 'c1',
      );
      expect(branch['title'], 'Marsh Lights (from turn 2)');
      expect(
        await tester.runAsync(() => _sequences(device, branch['id'] as String)),
        [1, 2],
      );
      expect(await tester.runAsync(() => _sequences(device, 'c1')), [1, 2, 3]);
    });

    testWidgets('without the service, bookmarks have no Branch', (
      tester,
    ) async {
      await seed(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: SnapshotRestorePage(
            campaignId: 'c1',
            campaignStore: LocalCampaignStore.fromDatabase(device),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.call_split), findsNothing);
      expect(find.textContaining('Branching'), findsNothing);
    });

    testWidgets('the Resume list shows a branch made from its bookmarks', (
      tester,
    ) async {
      // Tall enough that every bookmark is built.
      tester.view.physicalSize = const Size(1280, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await seed(tester);
      await openResume(tester, advanced: true);
      await tapRowAction(tester, 'Marsh Lights', 'Restore snapshot');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Branch from turn 1'));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Marsh Lights (from turn 1)'), findsOneWidget);
    });
  });
}
