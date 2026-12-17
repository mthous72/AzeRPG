// Snapshots kept as changes (#564): the change format, rebuilding a state
// from the snapshots after it, storage that grows linearly on the long
// fixture campaign, and restores that give the same state as whole
// snapshots did.
import 'dart:convert';

import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/snapshot_chain.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/long_campaign.dart';
import 'support/memory_database.dart';
import 'support/snapshot_states.dart';

Map<String, dynamic> row(String id, [Object? value]) => {
  'id': id,
  'campaign_id': 'c',
  'value': value ?? id,
};

Map<String, dynamic> state({
  List<Map<String, dynamic>> facts = const [],
  List<Map<String, dynamic>> places = const [],
  Map<String, dynamic>? outline,
  String? houseRules,
}) => {
  'outline': outline,
  'approved_outline': null,
  'npc_states': <Object?>[],
  'mechanical_states': <Object?>[],
  'campaign_facts': facts,
  'locations': places,
  if (houseRules != null) 'house_rules': houseRules,
};

Map<String, dynamic> snapshot(int sequence, Map<String, dynamic>? state) => {
  'id': 'snapshot-t$sequence',
  'campaign_id': 'c',
  'sequence': sequence,
  'created_at': '2026-12-15T00:00:0${sequence}Z',
  if (state != null) 'state': state,
};

void main() {
  group('changes', () {
    test('turn the newer state back into the older one', () {
      final older = state(
        facts: [row('f1'), row('f2', 'old'), row('f3')],
        outline: {'id': 'o', 'version': 1},
        houseRules: 'No magic.',
      );
      final newer = state(
        facts: [row('f2', 'new'), row('f3'), row('f4')],
        outline: {'id': 'o', 'version': 2},
      );

      final changes = snapshotStateChanges(newer, older)!;

      expect(changes['rows'], {
        'campaign_facts': {
          'put': [row('f1'), row('f2', 'old')],
          'remove': ['f4'],
        },
      });
      expect(changes['set'], {
        'outline': {'id': 'o', 'version': 1},
        'house_rules': 'No magic.',
      });
      expect(applySnapshotStateChanges(newer, changes), older);
    });

    test('remove a key the older state did not have', () {
      final older = state();
      final newer = state(houseRules: 'Low magic.');
      final changes = snapshotStateChanges(newer, older)!;
      expect(changes, {
        'unset': ['house_rules'],
      });
      expect(applySnapshotStateChanges(newer, changes), older);
    });

    test('are empty for the same state', () {
      expect(snapshotStateChanges(state(), state()), isEmpty);
    });

    test('keep rows that are not in ID order whole', () {
      final older = state(facts: [row('f2'), row('f1')]);
      final newer = state(facts: [row('f1')]);
      final changes = snapshotStateChanges(newer, older)!;
      expect(changes['set'], {'campaign_facts': older['campaign_facts']});
      expect(applySnapshotStateChanges(newer, changes), older);
    });
  });

  group('a chain', () {
    final whole = [
      snapshot(1, state(facts: [row('f1')])),
      snapshot(2, state(facts: [row('f1'), row('f2')])),
      snapshot(3, state(facts: [row('f2', 'changed')], houseRules: 'X')),
    ];

    test('keeps the latest whole and the rest as changes', () {
      final compact = compactedSnapshots(whole);
      expect(compact.map((s) => s['id']), whole.map((s) => s['id']));
      expect(compact.last, whole.last);
      expect(compact[0]['changes_from'], 'snapshot-t2');
      expect(compact[1]['changes_from'], 'snapshot-t3');
      expect(compact[0].containsKey('state'), isFalse);
    });

    test('rebuilds every state', () {
      final compact = compactedSnapshots(whole);
      for (final sequence in [1, 2, 3]) {
        expect(wholeSnapshotAt(compact, sequence), whole[sequence - 1]);
      }
      expect(wholeSnapshotAt(compact, 4), isNull);
    });

    test('keeps a snapshot with no state as it is', () {
      final compact = compactedSnapshots([snapshot(1, null), ...whole.skip(1)]);
      expect(compact.first, snapshot(1, null));
      expect(wholeSnapshotAt(compact, 1), snapshot(1, null));
    });

    test('a snapshot after one with no state keeps its changes', () {
      final compact = compactedSnapshots(whole);
      // As a merge adds whole snapshots after the device's own.
      final mixed = [...compact, snapshot(4, state())];
      expect(wholeSnapshotAt(mixed, 1), whole.first);
    });

    test('refuses changes from a snapshot that is gone', () {
      final compact = compactedSnapshots(whole);
      expect(
        () => wholeSnapshotAt([compact[0], compact[2]], 1),
        throwsA(isA<SnapshotChainException>()),
      );
    });
  });

  group('the long campaign', () {
    useIsolatedAppStorage();
    final campaign = LongCampaign.load();

    Future<MemoryDatabase> played() async {
      final database = MemoryDatabase();
      await campaign.playInto(database);
      return database;
    }

    List<Map<String, dynamic>> snapshotsOf(MemoryDatabase database) => [
      for (final row in database.tables['snapshots']!.values)
        if (row['campaign_id'] == campaign.id) row,
    ]..sort(compareSnapshots);

    /// A copy of [database] with every snapshot whole, as before #564.
    MemoryDatabase wholeCopy(MemoryDatabase database) {
      final copy = MemoryDatabase();
      for (final MapEntry(key: table, value: rows) in database.tables.entries) {
        copy.tables[table] = {
          for (final MapEntry(:key, :value) in rows.entries)
            key: jsonDecode(jsonEncode(value)) as Map<String, dynamic>,
        };
      }
      copy.settings.addAll(
        jsonDecode(jsonEncode(database.settings)) as Map<String, dynamic>,
      );
      final snapshots = snapshotsOf(database);
      final newestFirst = snapshots.reversed.toList();
      final states = snapshotStatesNewestFirst(newestFirst);
      for (var i = 0; i < newestFirst.length; i++) {
        copy.tables['snapshots']![newestFirst[i]['id'] as String] =
            wholeSnapshot(newestFirst[i], states[i]);
      }
      return copy;
    }

    int bytes(Iterable<Map<String, dynamic>> rows) =>
        rows.fold(0, (sum, row) => sum + utf8.encode(jsonEncode(row)).length);

    test('keeps one whole state and grows linearly', () async {
      final database = await played();
      final snapshots = snapshotsOf(database);
      expect(snapshots, hasLength(41));
      expect(snapshots.last['state'], isA<Map<String, Object?>>());
      for (final snapshot in snapshots.take(40)) {
        expect(
          snapshot.containsKey('changes'),
          isTrue,
          reason: '${snapshot['id']} should keep only its changes',
        );
      }

      final stored = bytes(snapshots);
      final whole = bytes(snapshotsOf(wholeCopy(database)));
      final latest = bytes([snapshots.last]);
      // Whole snapshots grow with the square of the turns; changes add
      // about the same each turn.
      expect(
        stored,
        lessThan(whole ~/ 5),
        reason: 'stored $stored bytes, whole $whole bytes',
      );
      final firstHalf = bytes(snapshots.take(20));
      final secondHalf = bytes(snapshots.skip(20).take(20));
      expect(
        secondHalf,
        lessThan(firstHalf * 2),
        reason: 'changes grew from $firstHalf to $secondHalf bytes',
      );
      expect(stored, lessThan(latest * 6));
    });

    test(
      'a restore to any snapshot gives the same state as whole snapshots',
      () async {
        for (final sequence in [0, 1, 7, 20, 40, 41]) {
          final database = await played();
          final before = wholeCopy(database);
          await database.restoreCampaignTo(campaign.id, sequence);
          await before.restoreCampaignTo(campaign.id, sequence);

          for (final table in {
            ...database.tables.keys,
            ...before.tables.keys,
          }) {
            if (table == 'snapshots') continue;
            expect(
              database.tables[table],
              before.tables[table],
              reason: '$table after a restore to $sequence',
            );
          }
          expect(database.settings, before.settings);
          final kept = snapshotsOf(database);
          final keptWhole = snapshotsOf(before);
          expect(kept.map((s) => s['id']), keptWhole.map((s) => s['id']));
          // The kept snapshot is the latest now, and whole.
          if (kept.isNotEmpty) expect(kept.last, keptWhole.last);
          final newestFirst = kept.reversed.toList();
          final states = snapshotStatesNewestFirst(newestFirst);
          for (var i = 0; i < newestFirst.length; i++) {
            expect(
              wholeSnapshot(newestFirst[i], states[i]),
              keptWhole[kept.length - 1 - i],
            );
          }
        }
      },
    );

    test('an export carries whole snapshots, as before', () async {
      final database = await played();
      Future<List<Object?>> exported(MemoryDatabase db) async {
        final bytes = await CampaignPorter(
          db,
          clock: () => DateTime.utc(2026, 12, 15),
          newId: () => 'id',
        ).exportFile([campaign.id], allSnapshots: true);
        return CampaignBundle.decode(bytes.bytes).campaigns.single.snapshots;
      }

      final snapshots = await exported(database);
      expect(snapshots, await exported(wholeCopy(database)));
      expect(snapshots, hasLength(41));
      for (final snapshot in snapshots) {
        expect(snapshot, isNot(contains('changes')));
      }
    });

    test('Undo, then play again, keeps the chain whole', () async {
      final database = await played();
      final store = LocalTurnStore(database, recapLabel: 'Recap');
      final undone = await store.undoLastTurn(campaign.id);
      expect(undone?['sequence'], 41);
      final snapshots = snapshotsOf(database);
      expect(snapshots.last['sequence'], 40);
      expect(snapshots.last['state'], isA<Map<String, Object?>>());

      await store.saveTurn(
        campaignId: campaign.id,
        existing: await store.listTurns(campaign.id),
        id: 'again',
        playerInput: 'Try again.',
        narration: 'The story goes on.',
      );
      final after = snapshotsOf(database);
      expect(after.last['id'], 'snapshot-again');
      expect(after[after.length - 2]['changes_from'], 'snapshot-again');
      // Every state still rebuilds.
      expect(
        snapshotStatesNewestFirst(after.reversed.toList()),
        everyElement(isNotNull),
      );
    });
  });

  group('on SQLite', () {
    useIsolatedAppStorage();

    test(
      'a turn rewrites the one before as changes, and Undo restores it',
      () async {
        final database = await LocalDatabase.open();
        addTearDown(database.close);
        final campaign = LongCampaign.load();
        await campaign.playInto(database);

        final states = await snapshotStates(database.database);
        expect(states, hasLength(41));
        final rows = await database.database.query('snapshots');
        final whole = [
          for (final row in rows)
            if ((jsonDecode(row['payload']! as String) as Map).containsKey(
              'state',
            ))
              row['id'],
        ];
        expect(whole, hasLength(1));

        Future<Map<String, dynamic>> payloadAt(int sequence) async =>
            jsonDecode(
              (await database.database.query(
                    'snapshots',
                    where: "json_extract(payload, '\$.sequence') = ?",
                    whereArgs: [sequence],
                  )).single['payload']!
                  as String,
            ) as Map<String, dynamic>;
        final before = await payloadAt(40);
        expect(before.containsKey('changes'), isTrue);
        final keptState = states[before['id']];

        await LocalTurnStore(
          database,
          recapLabel: 'Recap',
        ).undoLastTurn(campaign.id);

        final after = await payloadAt(40);
        expect(after.containsKey('changes'), isFalse);
        expect(after['state'], keptState);
        expect(await snapshotStates(database.database), hasLength(40));
      },
    );
  });
}
