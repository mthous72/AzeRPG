// One memory system (#600): schema v14 moves the memories an NPC's own state
// kept into the campaign's facts, and a restore, an import and a full backup
// read the same memories from older builds' snapshots and exports. The
// database is the one the 3150bc3 build wrote, which keeps three memories in
// the NPC's state (one more each turn, every other one hidden, the first
// important enough to pin), a snapshot of each turn kept as changes (#564),
// and a campaigns-only export of the same campaign.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/app_storage.dart';
import 'support/memory_database.dart';

final _fixtures = Directory('../fixtures/upgrade');
final _database = File('${_fixtures.path}/client/3150bc3-schema-v13.sqlite3');
final _bundle = File('${_fixtures.path}/bundles/3150bc3-format-v9.azerpg.json');

Map<String, dynamic> _manifest(File file) => jsonDecode(
  File(file.path.replaceFirst(RegExp(r'\.[^.]+$'), '.json')).readAsStringSync(),
) as Map<String, dynamic>;

String _npcId() => _manifest(_database)['engine_state']['npc_character_id'];

String _campaignId() => _manifest(_database)['campaign_id'] as String;

/// The memories the NPC's state kept in the fixture, in order.
const _legacyContents = [
  'NPC memory 0',
  'NPC memory 1',
  'NPC memory 2',
  'NPC memory 3',
];

/// The memory rows of [facts], by memory ID.
Map<String, CampaignFact> _memories(List<CampaignFact> facts) => {
  for (final fact in facts)
    if (fact.kind == FactKind.memory) fact.id: fact,
};

void main() {
  final storage = useIsolatedAppStorage(perTest: true);

  /// The fixture's NPC state row as the 3150bc3 build stored it.
  Future<Map<String, dynamic>> legacyRow(Database raw) async {
    final rows = await raw.query(EngineTables.npcStates);
    return jsonDecode(rows.single['payload']! as String)
        as Map<String, dynamic>;
  }

  group('schema v14', () {
    test('moves the NPC\'s memories into campaign facts', () async {
      await _database.copy(storage.databasePath);
      final raw = await databaseFactoryFfi.openDatabase(storage.databasePath);
      expect(await raw.getVersion(), 13);
      final before = await legacyRow(raw);
      final legacy = ((before['state'] as Map)['memories'] as List)
          .cast<Map<String, dynamic>>();
      expect(legacy, hasLength(4));
      expect(await raw.query(EngineTables.campaignFacts), isEmpty);
      final snapshotsBefore = await raw.query('snapshots');
      await raw.close();

      final database = await LocalDatabase.open();
      addTearDown(database.close);
      expect(await database.database.getVersion(), LocalDatabase.schemaVersion);

      // The state keeps no memory of its own.
      final store = EngineStateStore(database);
      final state = await store.npcState(_campaignId(), _npcId());
      expect(state!.memories, isEmpty);
      expect(state.goals, ['Keep the harbor calm', 'Goal after turn 3']);

      // Each memory is a fact the NPC owns, as it was: its ID, visibility,
      // importance, text and created time.
      final facts = await store.campaignFacts(_campaignId());
      expect(facts, hasLength(4));
      for (final memory in legacy) {
        final fact = facts.singleWhere((fact) => fact.id == memory['id']);
        expect(fact.kind, FactKind.memory);
        expect(fact.ownerId, _npcId());
        expect(fact.campaignId, _campaignId());
        expect(fact.record.json, {'source_turn_id': null, ...memory});
        expect(fact.visibility, memory['visibility']);
        expect(fact.changedAt, memory['created_at']);
        // The memory could not be pinned, so the fact is not, whatever its
        // importance.
        expect(fact.pinned, isFalse);
      }
      expect([
        for (final fact in facts) (fact.record as Memory).content,
      ], _legacyContents);
      expect(
        [for (final fact in facts) fact.visibility],
        [
          Visibility.player,
          Visibility.director,
          Visibility.player,
          Visibility.director,
        ],
      );

      // Snapshots are not rewritten; a restore reads their memories.
      final after = await database.database.query('snapshots');
      expect(
        {for (final row in after) row['id']: row['payload']},
        {for (final row in snapshotsBefore) row['id']: row['payload']},
      );
    });

    test('is the same on a second run: nothing is made twice', () async {
      await _database.copy(storage.databasePath);
      var database = await LocalDatabase.open();
      final once = await database.database.query(EngineTables.campaignFacts);
      await database.database.setVersion(13);
      await database.close();

      database = await LocalDatabase.open();
      addTearDown(database.close);

      expect(
        await database.database.query(EngineTables.campaignFacts),
        hasLength(once.length),
      );
    });

    test('keeps a fact it has, and a memory it cannot read', () async {
      await _database.copy(storage.databasePath);
      final raw = await databaseFactoryFfi.openDatabase(storage.databasePath);
      final row = await legacyRow(raw);
      final state = row['state'] as Map<String, dynamic>;
      final first = (state['memories'] as List).first as Map<String, dynamic>;
      // The first memory is a fact already, and pinned by the player.
      final already = CampaignFact.memory(
        _campaignId(),
        _npcId(),
        Memory.validate(first),
      ).pinnedByPlayer('2026-12-10T00:00:00Z');
      await raw.insert(EngineTables.campaignFacts, {
        'id': already.rowId,
        'campaign_id': _campaignId(),
        'payload': jsonEncode(already.toJson()),
        'updated_at': '2026-12-10T00:00:00Z',
      });
      // And the NPC kept one the engine cannot read.
      state['memories'] = [
        ...state['memories'] as List,
        {'content': '', 'visibility': 'player'},
      ];
      await raw.update(
        EngineTables.npcStates,
        {'payload': jsonEncode(row)},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
      await raw.close();

      final database = await LocalDatabase.open();
      addTearDown(database.close);

      final store = EngineStateStore(database);
      final facts = _memories(await store.campaignFacts(_campaignId()));
      expect(facts, hasLength(4));
      expect(facts[first['id']]!.pinned, isTrue);
      expect(facts[first['id']]!.playerPinned, isTrue);
      // The row could not be read before either; it is left as it was.
      final left = (await legacyRow(database.database))['state']['memories'];
      expect(left, [
        {'content': '', 'visibility': 'player'},
      ]);
    });
  });

  group('a restore', () {
    test('reads the memories an older snapshot kept as facts', () async {
      await _database.copy(storage.databasePath);
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final store = EngineStateStore(database);
      final all = _memories(await store.campaignFacts(_campaignId()));

      // The snapshot of turn 1 kept only the first memory, in its changes.
      await database.restoreCampaignTo(_campaignId(), 1);

      final facts = _memories(await store.campaignFacts(_campaignId()));
      expect(facts.keys, [all.keys.first]);
      expect(facts.values.single.ownerId, _npcId());
      expect(
        (await store.npcState(_campaignId(), _npcId()))!.memories,
        isEmpty,
      );
    });

    test(
      'keeps the player\'s pin on a memory, and brings back the rest',
      () async {
        await _database.copy(storage.databasePath);
        final database = await LocalDatabase.open();
        addTearDown(database.close);
        final store = EngineStateStore(database);
        final first = _memories(await store.campaignFacts(_campaignId()))
            .values
            .first;
        // The player pins an NPC memory like any other fact (#487).
        await NpcStateService(database)
            .setPinned(_campaignId(), first.id, pinned: true);

        await database.restoreCampaignTo(_campaignId(), 2);

        final facts = _memories(await store.campaignFacts(_campaignId()));
        expect(facts, hasLength(2));
        expect(facts[first.id]!.pinned, isTrue);
        expect(facts[first.id]!.playerPinned, isTrue);
        expect(
          [for (final fact in facts.values) fact.visibility],
          [Visibility.player, Visibility.director],
        );
      },
    );

    test('of a campaign held in memory reads them the same way', () async {
      final memory = MemoryDatabase();
      final snapshotState = {
        'npc_states': [
          {
            'id': 'c:npc',
            'campaign_id': 'c',
            'character_id': 'npc',
            'state': {
              'character_id': 'npc',
              'memories': [
                {
                  'id': '00000000-0000-4000-8000-000000000001',
                  'content': 'Old memory.',
                  'visibility': 'player',
                },
              ],
            },
          },
        ],
      };
      memory.tables['snapshots'] = {
        's0': {
          'id': 's0',
          'campaign_id': 'c',
          'sequence': 0,
          'state': snapshotState,
        },
      };

      await memory.restoreCampaignTo('c', 0);

      final facts = await EngineStateStore(memory).campaignFacts('c');
      expect(facts.single.id, '00000000-0000-4000-8000-000000000001');
      expect(facts.single.ownerId, 'npc');
      final state = await EngineStateStore(memory).npcState('c', 'npc');
      expect(state!.memories, isEmpty);
    });
  });

  group('an NPC memory fact', () {
    test('can be pinned, and is sent in every prompt', () async {
      await _database.copy(storage.databasePath);
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final store = EngineStateStore(database);
      final service = NpcStateService(database);
      final first = _memories(await store.campaignFacts(_campaignId()))
          .values
          .first;

      await service.setPinned(_campaignId(), first.id, pinned: true);

      final view = await service.load(_campaignId());
      final listed = view.memories.singleWhere(
        (entry) => entry.text == 'NPC memory 0',
      );
      expect(listed.pin!.pinned, isTrue);
      expect(listed.pin!.sent, isTrue);
      expect(view.pinnedCount, 1);
      final pinned = (await store.campaignFacts(_campaignId()))
          .singleWhere((fact) => fact.pinned);
      expect(
        pinnedFactsText([pinned], {_npcId(): 'Edrin'}),
        contains('NPC memory 0'),
      );
    });

    test('is listed on the NPC state page with its visibility', () async {
      await _database.copy(storage.databasePath);
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final service = NpcStateService(database);
      await service.directorMode.set(_campaignId(), on: true);

      final view = await service.load(_campaignId());

      expect(
        [for (final entry in view.memories) entry.text],
        ['NPC memory 0', 'NPC memory 2'],
      );
      expect(
        [for (final entry in view.directorMemories) entry.text],
        ['NPC memory 1', 'NPC memory 3'],
      );
    });

    test('is kept by an export and an import', () async {
      await _database.copy(storage.databasePath);
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final store = EngineStateStore(database);
      final first = _memories(await store.campaignFacts(_campaignId()))
          .values
          .first;
      await NpcStateService(database)
          .setPinned(_campaignId(), first.id, pinned: true);

      final bytes = await CampaignPorter(database).export([_campaignId()]);
      final document = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      // Nothing a build from before this change cannot read: no new format.
      expect(
        document['format_version'],
        lessThanOrEqualTo(CampaignBundle.formatVersion),
      );
      final other = MemoryDatabase();
      final porter = CampaignPorter(other);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));

      final facts = _memories(
        await EngineStateStore(other).campaignFacts(_campaignId()),
      );
      expect(facts.keys.toSet(), {
        for (final fact in await store.campaignFacts(_campaignId())) fact.id,
      });
      expect(facts[first.id]!.pinned, isTrue);
      expect(facts[first.id]!.playerPinned, isTrue);
      expect(
        (await EngineStateStore(
          other,
        ).npcState(_campaignId(), _npcId()))!.memories,
        isEmpty,
      );
      // The snapshots of the older turns were exported as changes against
      // the state with the memories in it; they restore as facts.
      await other.restoreCampaignTo(_campaignId(), 1);
      expect(
        _memories(await EngineStateStore(other).campaignFacts(_campaignId())),
        hasLength(1),
      );
    });
  });

  group('a bundle from an older build', () {
    test('campaigns only: its NPC memories become facts', () async {
      final bundle = CampaignBundle.decode(_bundle.readAsBytesSync());

      final campaign = bundle.campaigns.single;
      final state = campaign.engineState;
      expect(
        ((state.npcStates.single['state'] as Map)['memories'] as List),
        isEmpty,
      );
      final facts = [
        for (final row in state.campaignFacts) CampaignFact.read(row),
      ];
      expect(
        [for (final fact in facts) (fact.record as Memory).content],
        [for (final content in _legacyContents) content],
      );
      expect({for (final fact in facts) fact.ownerId}, {_npcId()});
      expect(
        [for (final fact in facts) fact.visibility],
        [
          Visibility.player,
          Visibility.director,
          Visibility.player,
          Visibility.director,
        ],
      );
      // Every snapshot's state moved them too, so a restore needs no more.
      for (final snapshot in campaign.snapshots) {
        final snapshotState = snapshot['state'] as Map<String, dynamic>;
        for (final row in snapshotState['npc_states'] as List) {
          expect(((row as Map)['state'] as Map)['memories'], isEmpty);
        }
      }
      expect(
        [
          for (final snapshot in campaign.snapshots)
            (snapshot['state']['campaign_facts'] as List).length,
        ],
        [1, 2, 3],
      );
    });

    test('and imports and restores like a device\'s own', () async {
      final bundle = CampaignBundle.decode(_bundle.readAsBytesSync());
      final database = MemoryDatabase();
      final porter = CampaignPorter(database);
      await porter.apply(await porter.plan(bundle));

      final store = EngineStateStore(database);
      expect(_memories(await store.campaignFacts(_campaignId())), hasLength(4));
      await database.restoreCampaignTo(_campaignId(), 2);
      final facts = _memories(await store.campaignFacts(_campaignId()));
      expect(
        [for (final fact in facts.values) (fact.record as Memory).content],
        ['NPC memory 0', 'NPC memory 1'],
      );
      expect(
        (await store.npcState(_campaignId(), _npcId()))!.memories,
        isEmpty,
      );
    });

    test('full backup: its NPC memories become facts too', () async {
      // The campaigns-only export written as a full backup (format 10), as
      // a 3150bc3 build wrote one.
      final document =
          jsonDecode(_bundle.readAsStringSync()) as Map<String, dynamic>;
      final content = {
        ...(document['content'] as Map<String, dynamic>),
        'backup': true,
        'characters': <Object?>[],
      };
      final backup = utf8.encode(
        canonicalJson({
          ...document,
          'format_version': 10,
          'checksum': CampaignBundle.checksumOf(content),
          'content': content,
        }),
      );

      final bundle = CampaignBundle.decode(backup);

      expect(bundle.backup, isTrue);
      final database = MemoryDatabase();
      final porter = CampaignPorter(database);
      await porter.apply(await porter.plan(bundle));
      final store = EngineStateStore(database);
      expect(_memories(await store.campaignFacts(_campaignId())), hasLength(4));
      expect(
        (await store.npcState(_campaignId(), _npcId()))!.memories,
        isEmpty,
      );
    });

    test('with snapshots kept as changes (format 11) reads them too', () async {
      // The device's export of the upgraded database keeps its older
      // snapshots as changes against states that still hold the memories.
      await _database.copy(storage.databasePath);
      final device = await LocalDatabase.open();
      addTearDown(device.close);
      final bytes = (await CampaignPorter(
        device,
      ).exportFile([_campaignId()], compactSnapshots: true)).bytes;
      final document = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      expect(document['format_version'], 11);
      final snapshots =
          (((document['content'] as Map)['campaigns'] as List).single
                  as Map)['snapshots']
              as List;
      expect(
        snapshots.where((snapshot) => snapshot['changes'] != null),
        isNotEmpty,
      );

      final bundle = CampaignBundle.decode(bytes);

      for (final snapshot in bundle.campaigns.single.snapshots) {
        final state = snapshot['state'] as Map<String, dynamic>;
        for (final row in state['npc_states'] as List) {
          expect(((row as Map)['state'] as Map)['memories'], isEmpty);
        }
      }
      final database = MemoryDatabase();
      final porter = CampaignPorter(database);
      await porter.apply(await porter.plan(bundle));
      await database.restoreCampaignTo(_campaignId(), 1);
      expect(
        _memories(
          await EngineStateStore(database).campaignFacts(_campaignId()),
        ),
        hasLength(1),
      );
    });
  });

  group('moveNpcMemories', () {
    Map<String, dynamic> row(List<Object?> memories) => {
      'id': 'c:npc',
      'campaign_id': 'c',
      'character_id': 'npc',
      'state': {
        'character_id': 'npc',
        'goals': <String>[],
        'memories': memories,
      },
    };
    const id = '00000000-0000-4000-8000-000000000001';

    test('leaves a row with no memories as it is', () {
      final plain = row([]);

      expect(identical(moveNpcMemories(plain).npcState, plain), isTrue);
      expect(moveNpcMemories(plain).moved, isFalse);
      expect(moveNpcMemories({'state': 'x'}).moved, isFalse);
    });

    test('keeps the memory\'s ID, visibility and time', () {
      final moved = moveNpcMemories(
        row([
          {
            'id': id,
            'content': 'Saw the fire.',
            'visibility': 'player',
            'importance': 0.9,
            'created_at': '2026-03-04T05:06:07Z',
          },
        ]),
      );

      expect(moved.facts.single['id'], 'c:$id');
      expect(moved.facts.single['owner_id'], 'npc');
      expect(moved.facts.single['kind'], 'memory');
      expect(moved.facts.single.containsKey('pinned'), isFalse);
      final fact = CampaignFact.read(moved.facts.single);
      expect(fact.visibility, 'player');
      expect(fact.changedAt, '2026-03-04T05:06:07Z');
      expect((moved.npcState['state'] as Map)['memories'], isEmpty);
      expect((moved.npcState['state'] as Map)['goals'], isEmpty);
    });

    test('does not make a fact that is there already', () {
      final moved = moveNpcMemories(
        row([
          {'id': id, 'content': 'Saw the fire.'},
        ]),
        knownFactIds: {'c:$id'},
      );

      expect(moved.facts, isEmpty);
      expect((moved.npcState['state'] as Map)['memories'], isEmpty);
    });
  });
}
