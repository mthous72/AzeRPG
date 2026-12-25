// Lore on campaign facts (#474): schema v9 changes no stored row, a lore
// fact is saved and read back with its lore, and a restore keeps it.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';
import 'support/snapshot_states.dart';

/// The last database written before lore was stored.
final _fixture = File('../fixtures/upgrade/client/bce5841-schema-v8.sqlite3');

const _campaignId = '1797095386243285';
const _npcId = '1797095386237774';

const _w1 = '00000000-0000-4000-8000-000000000001';
const _w2 = '00000000-0000-4000-8000-000000000002';

/// A world fact as the bce5841 build stored it: pinned, with no lore.
final _storyFact = {
  'id': '$_campaignId:$_w1',
  'campaign_id': _campaignId,
  'kind': 'world_fact',
  'owner_id': null,
  'record': {
    'id': _w1,
    'statement': 'The tide is low at noon.',
    'status': 'known',
    'visibility': 'player',
    'confidence': 1.0,
    'source_turn_id': null,
    'created_at': '2026-01-03T00:00:00Z',
  },
  'pinned': true,
  'pinned_at': '2026-01-03T00:00:00Z',
};

/// A hidden lore fact from Edrin's card.
final _loreFact = {
  'id': '$_campaignId:$_w2',
  'campaign_id': _campaignId,
  'kind': 'world_fact',
  'owner_id': null,
  'record': {
    'id': _w2,
    'statement': 'The Tidewardens: They guard the channel.',
    'status': 'known',
    'visibility': 'director',
    'confidence': 1.0,
    'source_turn_id': null,
    'created_at': '2026-01-04T00:00:00Z',
  },
  'lore': {
    'source': 'card',
    'entry': 'The Tidewardens',
    'keys': ['wardens'],
    'character_id': _npcId,
  },
};

void main() {
  final storage = useIsolatedAppStorage(perTest: true);

  test('schema v9 changes no row of a v8 database', () async {
    // Schema v10 (#564) then keeps older snapshots as changes: their rows
    // change, but each still rebuilds to the state it kept.
    await _fixture.copy(storage.databasePath);
    final raw = await databaseFactoryFfi.openDatabase(storage.databasePath);
    expect(await raw.getVersion(), 8);
    await raw.insert(EngineTables.campaignFacts, {
      'id': _storyFact['id'],
      'campaign_id': _campaignId,
      'payload': jsonEncode(_storyFact),
      'updated_at': '2026-01-04T00:00:00Z',
    });
    Future<Map<String, List<Map<String, Object?>>>> everything(
      Database db,
    ) async {
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      );
      return {
        for (final table in tables)
          table['name']! as String: await db.query(
            table['name']! as String,
            orderBy: 'rowid',
          ),
      };
    }

    final before = await everything(raw);
    final snapshotsBefore = await snapshotStates(raw);
    await raw.close();

    final database = await LocalDatabase.open();
    addTearDown(database.close);
    expect(await database.database.getVersion(), LocalDatabase.schemaVersion);
    expect(LocalDatabase.schemaVersion, greaterThanOrEqualTo(13));
    final after = await everything(database.database);
    // Schema v16 (#1192) then names the campaign's model, and nothing else.
    Map<String, dynamic> campaign(Map<String, List<Map<String, Object?>>> of) =>
        (jsonDecode(of['campaigns']!.single['payload']! as String)
              as Map<String, dynamic>)
          ..remove('prompt_settings');
    expect(campaign(after), campaign(before));
    for (final tables in [before, after]) {
      tables
        ..remove('snapshots')
        ..remove('campaigns');
    }
    expect(after, before);
    expect(await snapshotStates(database.database), snapshotsBefore);

    final facts = await EngineStateStore(database).campaignFacts(_campaignId);
    expect(facts.single.toJson(), _storyFact);
    expect(facts.single.isLore, isFalse);
  });

  test('a lore fact is saved and read back with its lore', () async {
    final database = await LocalDatabase.open();
    addTearDown(database.close);
    final store = EngineStateStore(database);
    final lore = CampaignFact.read(_loreFact);
    final pinned = CampaignFact.read({
      ..._loreFact,
      'id': '$_campaignId:$_w1',
      'record': {
        ..._loreFact['record'] as Map<String, dynamic>,
        'id': _w1,
        'statement': 'The Great Flood',
        'visibility': 'player',
      },
      'pinned': true,
      'pinned_at': '2026-01-05T00:00:00Z',
    });
    await store.saveCampaignFact(lore);
    await store.saveCampaignFact(pinned.unpinnedByPlayer());

    final read = {
      for (final fact in await store.campaignFacts(_campaignId)) fact.id: fact,
    };
    expect(read[_w2]!.toJson(), _loreFact);
    expect(read[_w2]!.lore!.keys, ['wardens']);
    expect(read[_w1]!.lore!.entry, 'The Tidewardens');
    expect(read[_w1]!.playerUnpinned, isTrue);
  });

  test('a restore keeps the lore a snapshot holds', () async {
    await _fixture.copy(storage.databasePath);
    final raw = await databaseFactoryFfi.openDatabase(storage.databasePath);
    final kept = await raw.query(
      'snapshots',
      where: "json_extract(payload, '\$.sequence') = 2",
    );
    final snapshot =
        jsonDecode(kept.single['payload']! as String) as Map<String, dynamic>;
    (snapshot['state'] as Map<String, dynamic>)['campaign_facts'] = [_loreFact];
    await raw.update(
      'snapshots',
      {'payload': jsonEncode(snapshot)},
      where: 'id = ?',
      whereArgs: [kept.single['id']],
    );
    await raw.close();

    final database = await LocalDatabase.open();
    addTearDown(database.close);
    final store = EngineStateStore(database);
    expect(await store.campaignFacts(_campaignId), isEmpty);
    await database.restoreCampaignTo(_campaignId, 2);
    final restored = await store.campaignFacts(_campaignId);
    expect(restored.single.toJson(), _loreFact);
  });
}
