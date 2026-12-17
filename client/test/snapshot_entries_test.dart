// The restore list reads each snapshot's turn, not its engine state (#550).
// Every test runs against the device database and against the test double,
// so the two cannot drift apart.
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/memory_database.dart';

const campaignId = '1765274400000001';
const otherCampaign = '1765274400000009';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage(perTest: true, prefix: 'azerpg-snapshot-entries');

  final databases = <String, Future<LocalDatabaseApi> Function()>{
    'device database': LocalDatabase.open,
    'test double': () async => MemoryDatabase(),
  };

  for (final MapEntry(key: name, value: open) in databases.entries) {
    group(name, () {
      late LocalDatabaseApi database;
      late LocalTurnStore turns;
      late LocalCampaignStore store;

      setUp(() async {
        database = await open();
        turns = LocalTurnStore(database, recapLabel: 'Recap');
        store = LocalCampaignStore.fromDatabase(database);
      });
      tearDown(() => database.close());

      Future<void> play(
        String id,
        String action,
        String narration, {
        String campaign = campaignId,
      }) async {
        await turns.saveTurn(
          campaignId: campaign,
          existing: await turns.listTurns(campaign),
          id: id,
          playerInput: action,
          narration: narration,
        );
      }

      test(
        'each snapshot carries its own turn\'s action and narration',
        () async {
          await play('t1', '', 'The tavern is loud tonight.');
          await play('t2', 'I order a drink.', 'The keeper pours an ale.');
          await play('t3', 'I pay.', 'Coins clink on the bar.');
          await play(
            'x1',
            'Elsewhere.',
            'Another story.',
            campaign: otherCampaign,
          );

          final snapshots = await store.listSnapshots(campaignId);

          expect(
            [for (final s in snapshots) s.id],
            ['snapshot-t1', 'snapshot-t2', 'snapshot-t3'],
          );
          expect([for (final s in snapshots) s.sequence], [1, 2, 3]);
          expect(
            [for (final s in snapshots) s.playerInput],
            ['', 'I order a drink.', 'I pay.'],
          );
          expect(
            [for (final s in snapshots) s.narration],
            [
              'The tavern is loud tonight.',
              'The keeper pours an ale.',
              'Coins clink on the bar.',
            ],
          );
          expect(snapshots.every((s) => s.hasTurn), isTrue);
        },
      );

      test('the opening scene has narration and an empty action', () async {
        await play('t1', '', 'The tavern is loud tonight.');

        final opening = (await store.listSnapshots(campaignId)).single;
        expect(opening.playerInput, isEmpty);
        expect(opening.narration, 'The tavern is loud tonight.');
        expect(opening.hasTurn, isTrue);
      });

      test('a snapshot with no turn has no action or narration', () async {
        await database.put('snapshots', 'snapshot-start', {
          'id': 'snapshot-start',
          'campaign_id': campaignId,
          'sequence': 0,
          'created_at': '2026-12-07T12:00:00.000Z',
          'state': {'outlines': <Object>[]},
        });
        await play('t1', 'I wake.', 'Morning light.');

        final snapshots = await store.listSnapshots(campaignId);
        expect([for (final s in snapshots) s.sequence], [0, 1]);
        final start = snapshots.first;
        expect(start.hasTurn, isFalse);
        expect(start.playerInput, isNull);
        expect(start.narration, isNull);
        expect(snapshots.last.playerInput, 'I wake.');
      });

      test(
        'a snapshot not named after its turn matches it by sequence',
        () async {
          await play('t1', 'I wake.', 'Morning light.');
          await play('t2', 'I rise.', 'The floor is cold.');
          // Renamed, as an imported or older snapshot might be.
          final rows = await database.listCampaignItems(
            'snapshots',
            campaignId,
          );
          final renamed = {...rows.last, 'id': 'kept-2'};
          await database.applyChanges(
            LocalChanges(
              deletedRows: [(table: 'snapshots', id: 'snapshot-t2')],
              rows: [(table: 'snapshots', id: 'kept-2', payload: renamed)],
            ),
          );

          final snapshots = await store.listSnapshots(campaignId);
          expect([for (final s in snapshots) s.id], ['snapshot-t1', 'kept-2']);
          expect(snapshots.last.playerInput, 'I rise.');
          expect(snapshots.last.narration, 'The floor is cold.');
        },
      );

      test('the list query returns no engine state', () async {
        await play('t1', 'I wake.', 'Morning light.');
        final full = await database.listCampaignItems('snapshots', campaignId);
        expect(full.single, contains('state'));

        final entries = await LocalSnapshotRepository(database)
            .listEntries(campaignId);
        expect(entries.single.keys, {
          'id',
          'sequence',
          'created_at',
          'player_input',
          'narration',
        });
        expect(entries.single, isNot(contains('state')));
      });

      test('listCampaignFields reads only the fields asked for', () async {
        await play('t1', 'I wake.', 'Morning light.');

        final rows = await database.listCampaignFields(
          'turns',
          campaignId,
          const ['sequence', 'narration', 'missing'],
        );
        expect(rows, [
          {'sequence': 1, 'narration': 'Morning light.'},
        ]);
        await expectLater(
          () => database.listCampaignFields('turns', campaignId, const [
            "narration') --",
          ]),
          throwsArgumentError,
        );
      });

      test('restore still uses the full snapshot', () async {
        await play('t1', 'I wake.', 'Morning light.');
        await play('t2', 'I rise.', 'The floor is cold.');

        final first = (await store.listSnapshots(campaignId)).first;
        await store.restoreSnapshot(
          campaignId: campaignId,
          snapshotId: first.id,
        );

        expect(
          [for (final s in await store.listSnapshots(campaignId)) s.id],
          ['snapshot-t1'],
        );
        expect(
          [for (final t in await turns.listTurns(campaignId)) t['id']],
          ['t1'],
        );
      });
    });
  }
}
