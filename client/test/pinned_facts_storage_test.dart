// Pin state on campaign facts (#487): schema v8 pins the memories an older
// build stored with an importance of at least 0.9, in the table and in each
// snapshot's copy, and a restore keeps that pin.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';

/// The last database written before pin state was stored.
final _fixture = File('../fixtures/upgrade/client/e8056a3-schema-v7.sqlite3');

const _campaignId = '1797088518229700';
const _npcId = '1797088518224638';

const _m1 = '00000000-0000-4000-8000-000000000001';
const _m2 = '00000000-0000-4000-8000-000000000002';
const _w1 = '00000000-0000-4000-8000-000000000003';

Map<String, dynamic> _memory(String id, double importance) => {
      'id': '$_campaignId:$id',
      'campaign_id': _campaignId,
      'kind': 'memory',
      'owner_id': _npcId,
      'record': {
        'id': id,
        'content': 'Memory ${id.substring(id.length - 1)}.',
        'visibility': 'player',
        'importance': importance,
        'confidence': 1.0,
        'source_turn_id': null,
        'created_at': '2026-01-0${importance > 0.9 ? 1 : 2}T00:00:00Z',
      },
    };

final _worldFact = {
  'id': '$_campaignId:$_w1',
  'campaign_id': _campaignId,
  'kind': 'world_fact',
  'owner_id': null,
  'record': {
    'id': _w1,
    'statement': 'The tide is low at noon.',
    'status': 'known',
    'visibility': 'player',
    'source_turn_id': null,
    'created_at': '2026-01-03T00:00:00Z',
  },
};

void main() {
  final storage = useIsolatedAppStorage(perTest: true);

  test('schema v8 pins important memories, in snapshots too', () async {
    await _fixture.copy(storage.databasePath);
    final high = _memory(_m1, 0.95);
    final low = _memory(_m2, 0.5);
    // Rows as the e8056a3 build stored them, written without a version so
    // the file stays at v7.
    final raw = await databaseFactoryFfi.openDatabase(storage.databasePath);
    expect(await raw.getVersion(), 7);
    for (final row in [high, low, _worldFact]) {
      await raw.insert(EngineTables.campaignFacts, {
        'id': row['id'],
        'campaign_id': _campaignId,
        'payload': jsonEncode(row),
        'updated_at': '2026-01-04T00:00:00Z',
      });
    }
    final kept = await raw.query('snapshots',
        where: "json_extract(payload, '\$.sequence') = 2");
    final snapshot =
        jsonDecode(kept.single['payload']! as String) as Map<String, dynamic>;
    final state = snapshot['state'] as Map<String, dynamic>;
    state['campaign_facts'] = [high, _worldFact];
    await raw.update('snapshots', {'payload': jsonEncode(snapshot)},
        where: 'id = ?', whereArgs: [kept.single['id']]);
    final otherSnapshots = {
      for (final row in await raw.query('snapshots',
          where: "json_extract(payload, '\$.sequence') != 2"))
        row['id']: row['payload'],
    };
    await raw.close();

    final database = await LocalDatabase.open();
    addTearDown(database.close);
    final check = database.database;
    expect(await check.getVersion(), LocalDatabase.schemaVersion);
    Future<Map<String, Map<String, dynamic>>> rows() async => {
          for (final row in await check.query(EngineTables.campaignFacts))
            row['id']! as String:
                jsonDecode(row['payload']! as String) as Map<String, dynamic>,
        };
    final upgraded = await rows();
    expect(upgraded[high['id']],
        {...high, 'pinned': true, 'pinned_at': '2026-01-01T00:00:00Z'});
    expect(upgraded[low['id']], low);
    expect(upgraded[_worldFact['id']], _worldFact);
    final snapshotRows = {
      for (final row in await check.query('snapshots'))
        row['id']: row['payload'],
    };
    final upgradedSnapshot =
        jsonDecode(snapshotRows[kept.single['id']]! as String)
            as Map<String, dynamic>;
    expect((upgradedSnapshot['state'] as Map)['campaign_facts'], [
      {...high, 'pinned': true, 'pinned_at': '2026-01-01T00:00:00Z'},
      _worldFact,
    ]);
    for (final entry in otherSnapshots.entries) {
      expect(snapshotRows[entry.key], entry.value);
    }

    final store = EngineStateStore(database);
    final facts = await store.campaignFacts(_campaignId);
    expect([
      for (final fact in facts)
        if (fact.pinned) fact.id
    ], [
      _m1
    ]);

    // The player unpins it; a restore to the snapshot keeps the unpin
    // (#554).
    final m1 = facts.singleWhere((fact) => fact.id == _m1);
    await store.saveCampaignFact(m1.unpinnedByPlayer());
    expect(
        (await store.campaignFacts(_campaignId))
            .singleWhere((fact) => fact.id == _m1)
            .playerUnpinned,
        isTrue);
    await database.restoreCampaignTo(_campaignId, 2);
    final restored = await store.campaignFacts(_campaignId);
    expect([for (final fact in restored) fact.id]..sort(), [_m1, _w1]..sort());
    final unpinned = restored.singleWhere((fact) => fact.id == _m1);
    expect(unpinned.pinned, isFalse);
    expect(unpinned.playerUnpinned, isTrue);
  });

  test('a restore keeps lore and player pins, and rolls back the rest (#554)',
      () async {
    final database = await LocalDatabase.open();
    addTearDown(database.close);
    final store = EngineStateStore(database);
    const lore = '00000000-0000-4000-8000-000000000004';
    const later = '00000000-0000-4000-8000-000000000005';
    final loreFact = {
      ..._worldFact,
      'id': '$_campaignId:$lore',
      'record': {
        ..._worldFact['record'] as Map<String, dynamic>,
        'id': lore,
        'statement': 'The Tidewardens: They guard the channel.',
      },
      'lore': {
        'source': 'lorebook',
        'entry': 'The Tidewardens',
        'keys': <String>[],
        'character_id': null,
      },
    };
    final laterFact = {
      ..._memory(later, 0.5),
      'pinned': true,
      'pinned_at': '2026-01-06T00:00:00Z',
    };
    // The snapshot of turn 1 holds three facts with no pin.
    final kept = [_memory(_m1, 0.5), _memory(_m2, 0.5), _worldFact];
    await database.put('snapshots', 'snapshot-t1', {
      'id': 'snapshot-t1',
      'campaign_id': _campaignId,
      'sequence': 1,
      'state': {'campaign_facts': kept},
    });
    // Since then a proposal pinned m1, the player unpinned m2 and pinned
    // w1, a lorebook added lore, and play made a new pinned memory.
    for (final row in [
      {...kept[0], 'pinned': true, 'pinned_at': '2026-01-05T00:00:00Z'},
      {...kept[1], 'player_unpinned': true},
      {
        ..._worldFact,
        'pinned': true,
        'pinned_at': '2026-01-05T00:00:00Z',
        'player_pinned': true,
      },
      loreFact,
      laterFact,
    ]) {
      await database.put(EngineTables.campaignFacts, row['id']! as String, row);
    }

    await database.restoreCampaignTo(_campaignId, 1);

    final restored = {
      for (final row in await database.listCampaignItems(
          EngineTables.campaignFacts, _campaignId))
        (row['record'] as Map)['id']: row,
    };
    expect(restored.keys.toSet(), {_m1, _m2, _w1, lore});
    expect(await store.campaignFacts(_campaignId), hasLength(4));
    expect(restored[_m1], kept[0], reason: "the model's pin rolls back");
    expect(restored[_m2], {...kept[1], 'player_unpinned': true});
    expect(restored[_w1], {
      ..._worldFact,
      'pinned': true,
      'pinned_at': '2026-01-05T00:00:00Z',
      'player_pinned': true,
    });
    expect(restored[lore], loreFact);
  });

  test('pinned and player-unpinned facts are saved and read back', () async {
    final database = await LocalDatabase.open();
    addTearDown(database.close);
    final store = EngineStateStore(database);
    final pinned = CampaignFact.read(_memory(_m1, 0.5))
        .pinnedByPlayer('2026-02-02T00:00:00Z');
    final unpinned = CampaignFact.read(_worldFact).unpinnedByPlayer();
    final plain = CampaignFact.read(_memory(_m2, 0.5));
    for (final fact in [pinned, unpinned, plain]) {
      await store.saveCampaignFact(fact);
    }

    final read = {
      for (final fact in await store.campaignFacts(_campaignId)) fact.id: fact,
    };
    expect(read[_m1]!.toJson(), pinned.toJson());
    expect(read[_m1]!.pinnedAt, '2026-02-02T00:00:00Z');
    expect(read[_w1]!.toJson(), unpinned.toJson());
    expect(read[_w1]!.playerUnpinned, isTrue);
    expect(read[_m2]!.toJson(), plain.toJson());
    expect(read[_m2]!.toJson().containsKey('pinned'), isFalse);
  });
}
