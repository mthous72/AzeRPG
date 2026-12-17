// Undo and Regenerate of the latest turn (#546): the turn store restores to
// the state before the turn and rebuilds the recap, the first turn saves the
// state from before it so the opening scene can be undone, and the play
// controller reloads after either one.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/local_recap.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

const _id = 'c';
const _npc = 'npc-$_id';
const _w1 = '00000000-0000-4000-8000-000000000001';
const _w2 = '00000000-0000-4000-8000-000000000002';

/// A world fact the player can see, as campaign creation or a turn records
/// it.
Map<String, dynamic> _worldFact(
  String id, {
  Map<String, dynamic> extra = const {},
}) => {
  'id': '$_id:$id',
  'campaign_id': _id,
  'kind': 'world_fact',
  'owner_id': null,
  'record': {
    'id': id,
    'statement': 'Fact ${id.substring(id.length - 1)}.',
    'status': 'known',
    'visibility': 'player',
    'source_turn_id': null,
    'created_at': '2026-01-01T00:00:00Z',
  },
  ...extra,
};

/// The stored row of [_worldFact].
LocalRow _fact(String id, {Map<String, dynamic> extra = const {}}) => (
  table: EngineTables.campaignFacts,
  id: '$_id:$id',
  payload: _worldFact(id, extra: extra),
);

LocalRow _hp(int current) => EngineStateStore.mechanicalStateRow(
  _id,
  _npc,
  MechanicalState.validate({
    'hit_points_current': current,
    'hit_points_maximum': 10,
  }),
);

Future<int?> _npcHp(LocalDatabaseApi database) async => (await EngineStateStore(
  database,
).mechanicalState(_id, _npc))?.hitPointsCurrent;

LocalTurnStore _store(LocalDatabaseApi database) =>
    LocalTurnStore(database, recapLabel: 'Recap');

/// Saves a played turn [id] after the campaign's turns, with [engineRows].
Future<void> _save(
  LocalDatabaseApi database,
  String id,
  String input, {
  List<LocalRow> engineRows = const [],
}) async {
  final store = _store(database);
  await store.saveTurn(
    campaignId: _id,
    existing: await store.listTurns(_id),
    id: id,
    playerInput: input,
    narration: 'Reply to $input.',
    engineRows: engineRows,
  );
}

Future<List<Object?>> _turnIds(LocalDatabaseApi database) async => [
  for (final turn in await _store(database).listTurns(_id)) turn['id'],
];

/// The play controller of [_id] on [database], played offline, loaded.
Future<ConversationController> _open(
  LocalDatabaseApi database, {
  String Function()? newTurnId,
}) async {
  final controller = ConversationController(
    campaignId: _id,
    streamClient: TurnStreamClient.withProvider(
      OfflineTurnProvider(store: _store(database)),
      mode: ProviderMode.offline,
    ),
    cache: ConversationCache(DatabaseCacheStore(database), _id),
    newTurnId: newTurnId,
  );
  addTearDown(controller.dispose);
  await controller.reload();
  return controller;
}

/// Waits until [controller]'s turn and the reload after it are done.
Future<void> _idle(ConversationController controller) async {
  await waitUntil(() => !controller.busy, reason: 'the turn to end');
}

/// Turn IDs t1, t2, … in the order asked for.
String Function() _ids() {
  var next = 0;
  return () => 't${++next}';
}

void main() {
  group('the turn store', () {
    late MemoryDatabase database;

    setUp(() async {
      database = MemoryDatabase();
      await saveCampaignRows(database, _id);
    });

    test('Undo removes the latest turn, returns its action and rebuilds the '
        'recap from the turns left', () async {
      await _save(database, 't1', 'Look');
      await _save(database, 't2', 'Wait');
      await _save(database, 't3', 'Run');

      final undone = await _store(database).undoLastTurn(_id);

      expect(undone, {'id': 't3', 'sequence': 3, 'player_input': 'Run'});
      expect(await _turnIds(database), ['t1', 't2']);
      expect(
        database.tables['snapshots']!.keys,
        unorderedEquals(['snapshot-t1', 'snapshot-t2']),
      );
      final left = await _store(database).listTurns(_id);
      expect(database.tables['recaps']![_id], {
        'campaign_id': _id,
        'summary': LocalRecap.build(left, label: 'Recap'),
        'through_sequence': 2,
      });
      expect(
        await _store(database).loadRecap(_id),
        LocalRecap.build(left, label: 'Recap'),
      );
    });

    test('Undo then the same action again leaves the state as if the old '
        'turn never happened', () async {
      await _save(database, 't1', 'Look', engineRows: [_hp(10)]);
      await _save(database, 't2', 'Fight', engineRows: [_hp(4), _fact(_w2)]);
      expect(await _npcHp(database), 4);

      await _store(database).undoLastTurn(_id);
      expect(await _npcHp(database), 10);
      // A new reply with a new turn ID: its own outcome only.
      await _save(database, 't2b', 'Fight', engineRows: [_hp(7)]);

      expect(await _turnIds(database), ['t1', 't2b']);
      expect(await _npcHp(database), 7);
      expect(
        [
          for (final fact in await EngineStateStore(
            database,
          ).campaignFacts(_id))
            fact.id,
        ],
        isEmpty,
        reason: "the old reply's fact is gone",
      );
      expect(
        database.tables['snapshots']!.keys,
        unorderedEquals(['snapshot-t1', 'snapshot-t2b']),
      );
      final kept = SnapshotState.of(
        database.tables['snapshots']!['snapshot-t2b'],
      );
      expect(kept.mechanicalStates.single['state']['hit_points_current'], 7);
      expect(kept.campaignFacts, isEmpty);
      expect(database.tables['recaps']![_id]!['through_sequence'], 2);
    });

    test('the first turn saves the state before it, and Undo of it puts that '
        'state back', () async {
      // Set up by campaign creation, before any turn.
      await database.applyChanges(LocalChanges(rows: [_hp(10), _fact(_w1)]));
      await _save(database, 't1', '', engineRows: [_hp(6)]);

      final start =
          database.settings[CampaignStartState.key(_id)]
              as Map<String, dynamic>;
      expect(start['turn_id'], 't1');
      expect(
        SnapshotState.of(start).mechanicalStates.single['state'],
        containsPair('hit_points_current', 10),
      );
      // Not a snapshot row: campaign exports check every snapshot has a turn.
      expect(database.tables['snapshots']!.keys, ['snapshot-t1']);
      expect(await _store(database).canUndoLastTurn(_id), isTrue);

      final undone = await _store(database).undoLastTurn(_id);

      expect(undone?['player_input'], '');
      expect(await _turnIds(database), isEmpty);
      expect(await _npcHp(database), 10, reason: 'not wiped');
      expect(await EngineStateStore(database).campaignFacts(_id), hasLength(1));
      expect(await _store(database).loadRecap(_id), LocalRecap.empty);
      expect(await _store(database).canUndoLastTurn(_id), isFalse);
    });

    test(
      'a first turn saved without the state before it cannot be undone',
      () async {
        // As every campaign played before #546.
        await _save(database, 't1', 'Look');
        await _save(database, 't2', 'Wait');
        database.settings.remove(CampaignStartState.key(_id));

        expect(await _store(database).canUndoLastTurn(_id), isTrue);
        await _store(database).undoLastTurn(_id);

        expect(await _store(database).canUndoLastTurn(_id), isFalse);
        expect(await _store(database).undoLastTurn(_id), isNull);
        expect(await _turnIds(database), ['t1']);
      },
    );

    test('a start state saved before another first turn is not used', () async {
      await _save(database, 't1', 'Look', engineRows: [_hp(9)]);
      // As after an import replaced the campaign with other turns.
      database.settings[CampaignStartState.key(_id)] = {
        ...database.settings[CampaignStartState.key(_id)]! as Map,
        'turn_id': 'other',
      };

      expect(await _store(database).canUndoLastTurn(_id), isFalse);
      expect(await _store(database).undoLastTurn(_id), isNull);
      expect(await _turnIds(database), ['t1']);
      expect(await _npcHp(database), 9);
    });

    test(
      'a player pin or unpin made since the turn is kept after Undo (#554)',
      () async {
        await database.applyChanges(
          LocalChanges(
            rows: [
              _fact(_w1),
              _fact(
                _w2,
                extra: {'pinned': true, 'pinned_at': '2026-01-02T00:00:00Z'},
              ),
            ],
          ),
        );
        await _save(database, 't1', 'Look');
        await _save(database, 't2', 'Wait');
        final facts = NpcStateService(database);
        await facts.setPinned(_id, _w1, pinned: true);
        await facts.setPinned(_id, _w2, pinned: false);

        await _store(database).undoLastTurn(_id);

        final kept = {
          for (final fact in await EngineStateStore(
            database,
          ).campaignFacts(_id))
            fact.id: fact,
        };
        expect(kept[_w1]!.pinned, isTrue);
        expect(kept[_w1]!.playerPinned, isTrue);
        expect(kept[_w2]!.pinned, isFalse);
        expect(kept[_w2]!.playerUnpinned, isTrue);
      },
    );

    test('deleting the campaign deletes its start state', () async {
      await _save(database, 't1', 'Look');
      expect(database.settings, contains(CampaignStartState.key(_id)));

      await CampaignDeleter(database).delete(_id);

      expect(database.settings, isNot(contains(CampaignStartState.key(_id))));
    });
  });

  group('the play controller', () {
    late MemoryDatabase database;

    setUp(() async {
      database = MemoryDatabase();
      await saveCampaignRows(database, _id);
    });

    test('Undo reloads the history, recap and status and gives the action '
        'back', () async {
      await _save(database, 't1', 'Look');
      await _save(database, 't2', 'Wait', engineRows: [_hp(5)]);
      final controller = await _open(database);
      expect(controller.canUndo, isTrue);

      final action = await controller.undo();

      expect(action, 'Wait');
      expect(
        [for (final m in controller.messages) m.text],
        ['Look', 'Reply to Look.'],
      );
      expect(controller.status, TurnStatus.ready);
      expect(
        controller.recap,
        LocalRecap.build(await _store(database).listTurns(_id), label: 'Recap'),
      );
      expect(
        controller.canUndo,
        isTrue,
        reason: 'the state before turn 1 was saved with it',
      );
      expect(controller.errorMessage, isNull);
    });

    test('Regenerate plays the same action again with a new turn ID', () async {
      await _save(database, 't0', 'Look');
      final controller = await _open(database, newTurnId: _ids());
      controller.send('Open the door');
      await _idle(controller);
      expect(await _turnIds(database), ['t0', 't1']);

      expect(await controller.regenerate(), isTrue);
      await _idle(controller);

      expect(await _turnIds(database), ['t0', 't2']);
      final turns = await _store(database).listTurns(_id);
      expect(turns.last['player_input'], 'Open the door');
      expect(turns.last['sequence'], 2);
      expect(controller.status, TurnStatus.completed);
      expect(controller.canUndo, isTrue);
    });

    test(
      'in a new campaign the opening scene can be undone and regenerated',
      () async {
        await EngineStateStore(database).saveMechanicalState(
          _id,
          _npc,
          MechanicalState.validate({
            'hit_points_current': 10,
            'hit_points_maximum': 10,
          }),
        );
        final controller = await _open(database, newTurnId: _ids());
        expect(controller.startOpening(), isTrue);
        await _idle(controller);
        expect(await _turnIds(database), ['t1']);
        expect(controller.canUndo, isTrue);

        // Undo: no turns are left, and nothing set up before them is lost.
        await EngineStateStore(database).saveMechanicalState(
          _id,
          _npc,
          MechanicalState.validate({
            'hit_points_current': 2,
            'hit_points_maximum': 10,
          }),
        );
        expect(await controller.undo(), '');
        expect(await _turnIds(database), isEmpty);
        expect(controller.messages, isEmpty);
        expect(await _npcHp(database), 10);
        expect(controller.canSend, isTrue);

        // Regenerate: the opening is played again.
        expect(controller.startOpening(), isTrue);
        await _idle(controller);
        expect(await _turnIds(database), ['t2']);
        expect(await controller.regenerate(), isTrue);
        await _idle(controller);
        expect(await _turnIds(database), ['t3']);
        final opening = (await _store(database).listTurns(_id)).single;
        expect(opening['player_input'], '');
        expect(opening['opening'], isNotNull);
        expect(await _npcHp(database), 10);
        expect(controller.canUndo, isTrue);
      },
    );

    test(
      'in a new campaign the first action can be undone and regenerated',
      () async {
        final controller = await _open(database, newTurnId: _ids());
        controller.send('Look around');
        await _idle(controller);
        expect(controller.canUndo, isTrue);

        expect(await controller.regenerate(), isTrue);
        await _idle(controller);
        expect(await _turnIds(database), ['t2']);

        expect(await controller.undo(), 'Look around');
        expect(await _turnIds(database), isEmpty);
      },
    );

    test('no Undo while a turn is waiting to be retried', () async {
      await _save(database, 't1', 'Look');
      await _save(database, 't2', 'Wait');
      await ConversationCache(
        DatabaseCacheStore(database),
        _id,
      ).savePending((turnId: 'lost', input: 'Run'));
      final controller = await _open(database);

      expect(controller.status, TurnStatus.failed);
      expect(controller.canUndo, isFalse);
      expect(await controller.undo(), isNull);
      expect(await _turnIds(database), ['t1', 't2']);
    });

    test('a failed Undo is shown and changes nothing', () async {
      await _save(database, 't1', 'Look');
      await _save(database, 't2', 'Wait');
      final controller = await _open(database);
      database.failNextRestore = true;

      expect(await controller.undo(), isNull);

      expect(controller.errorMessage, startsWith('Undo failed'));
      expect(controller.busy, isFalse);
      expect(await _turnIds(database), ['t1', 't2']);
      expect(controller.messages, hasLength(4));
    });
  });

  group('after a restart', () {
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-undo-');

    test('Undo and Regenerate work on a reopened database, and the undone '
        'turn stays undone', () async {
      var database = await LocalDatabase.open();
      await saveCampaignRows(database, _id);
      var controller = await _open(database, newTurnId: _ids());
      controller.send('Look');
      await _idle(controller);
      controller.send('Wait');
      await _idle(controller);
      await database.close();

      database = await LocalDatabase.open();
      controller = await _open(database);
      expect(controller.canUndo, isTrue);
      expect(await controller.undo(), 'Wait');
      await database.close();

      database = await LocalDatabase.open();
      addTearDown(() => database.close());
      controller = await _open(database, newTurnId: () => 'again');
      final left = await _store(database).listTurns(_id);
      expect(
        [for (final m in controller.messages) m.text],
        ['Look', left.single['narration']],
      );
      expect(controller.recap, LocalRecap.build(left, label: 'Recap'));
      // The state before the first turn was kept too.
      expect(controller.canUndo, isTrue);
      expect(await controller.regenerate(), isTrue);
      await _idle(controller);
      expect(await _turnIds(database), ['again']);
    });
  });
}
