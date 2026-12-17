// A turn reads its campaign once (#575): `DeviceTurnEngine.loadTurn` reads
// the campaign row and its characters' cards into a `TurnContext`, and every
// later step of the turn uses it. Saving the turn reads the row once more,
// fresh, for the undo snapshot (`LocalTurnStore.saveTurn`), so a saved turn
// reads it twice in all.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';
const userId = 'user-c';

const defaults = ModelOverrides(
  model: 'test/model',
  temperature: 0.7,
  maxOutputTokens: 800,
);

const checkReply =
    '{"check": {"kind": "ability", "ability": "strength", '
    '"difficulty": "easy"}}';

String reply(String narration) =>
    jsonEncode({'narration': narration, 'proposals': []});

/// A [MemoryDatabase] that counts the reads of campaign rows.
class CountingDatabase extends MemoryDatabase {
  var campaignReads = 0;

  @override
  Future<Map<String, dynamic>?> get(String table, String id) {
    if (table == 'campaigns') campaignReads++;
    return super.get(table, id);
  }
}

void main() {
  late CountingDatabase database;
  late EngineStateStore state;
  late LocalTurnStore store;

  setUp(() async {
    database = CountingDatabase();
    state = EngineStateStore(database);
    store = LocalTurnStore(database, recapLabel: 'Recap');
    await database.put('characters', 'bram', {
      'id': 'bram',
      'name': 'Bram',
      'role': 'npc',
      'description': 'A smuggler.',
    });
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {
        additionalNpcIdsKey: ['bram'],
      },
    );
    database.campaignReads = 0;
  });

  DirectTurnProvider direct(List<String> replies, {bool checks = false}) {
    var next = 0;
    return DirectTurnProvider(
      store: store,
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: checks,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          await utf8.decoder.bind(body).join();
          return sseResponse([
            openRouterDelta(replies[next++]),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  Future<void> play(
    TurnProvider provider, {
    String turnId = 'turn-4',
    bool opening = false,
  }) async {
    await for (final _ in provider.stream(
      TurnTrace('r'),
      campaignId: campaignId,
      playerInput: opening ? '' : 'push the door',
      turnId: turnId,
      opening: opening,
    )) {}
  }

  // One read for the turn, one for its undo snapshot.
  group('reads the campaign row once, and once to save', () {
    test('for a direct turn with a death save and a check', () async {
      // turn-4 rolls a 20: Ari wakes, so the turn asks for a check too.
      await state.saveMechanicalState(
        campaignId,
        userId,
        MechanicalState.validate({
          'hit_points_current': 0,
          'hit_points_maximum': 12,
          'conditions': ['unconscious'],
          'death_save_successes': 0,
          'death_save_failures': 1,
        }),
      );

      await play(direct([checkReply, reply('The door gives.')], checks: true));

      expect(database.tables['turns'], hasLength(1));
      expect(database.campaignReads, 2);
    });

    test('for a direct opening', () async {
      await play(direct([reply('The storm breaks.')]), opening: true);

      expect(database.tables['turns'], hasLength(1));
      expect(database.campaignReads, 2);
    });

    test('for an offline turn and an offline opening', () async {
      final offline = OfflineTurnProvider(store: store);

      await play(offline, turnId: 't1', opening: true);
      expect(database.campaignReads, 2);
      await play(offline, turnId: 't2');

      expect(database.tables['turns'], hasLength(2));
      expect(database.campaignReads, 4);
    });

    test('for the status line', () async {
      final row = (await database.get('campaigns', campaignId))!;
      await database.put('campaigns', campaignId, {
        ...row,
        campaignTypeKey: CampaignType.relationship,
      });
      await state.saveMechanicalState(
        campaignId,
        userId,
        MechanicalState.validate({
          'hit_points_current': 5,
          'hit_points_maximum': 12,
        }),
      );
      database.campaignReads = 0;

      final status = await DeviceTurnEngine(store).status(campaignId);

      expect(status, contains('Ari: 5/12 hit points'));
      expect(status, hasLength(2));
      expect(database.campaignReads, 1);
    });
  });

  test('no step after loadTurn reads the campaign row but the save', () async {
    final engine = DeviceTurnEngine(store);
    final trace = TurnTrace('r');
    final context = await engine.loadTurn(campaignId, trace);
    expect(context.cast.map((other) => other.character.name), ['Bram']);
    database.campaignReads = 0;

    await engine.deathSave(context: context, turnId: 'turn-4');
    final check = await engine.decideCheck(
      context: context,
      existing: const [],
      playerInput: 'push the door',
      turnId: 'turn-4',
      defaults: defaults,
      trace: trace,
      complete: (messages, model) async => (text: checkReply, cutOff: false),
    );
    // Twice, as a turn fitted to its model's context builds it.
    for (var built = 0; built < 2; built++) {
      await engine.prompt(
        context: context,
        existing: const [],
        playerInput: 'push the door',
        sx5Instructions: '',
        defaults: defaults,
        trace: trace,
        check: check?.result,
      );
    }
    expect(check, isNotNull);
    expect(database.campaignReads, 0);
    await engine.save(
      context: context,
      existing: const [],
      id: 'turn-4',
      playerInput: 'push the door',
      raw: reply('The door gives.'),
      shown: 'The door gives.',
      trace: trace,
      check: check,
    );

    // The undo snapshot's own read.
    expect(database.campaignReads, 1);
  });

  test('an unreadable primary NPC fails the prompt, as before', () async {
    final npc = (await database.get('characters', 'npc-c'))!;
    await database.put('characters', 'npc-c', {...npc, 'role': 'wizard'});
    final engine = DeviceTurnEngine(store);
    final trace = TurnTrace('r');

    final context = await engine.loadTurn(campaignId, trace);

    expect(context.charactersReadable, isFalse);
    await expectLater(
      engine.prompt(
        context: context,
        existing: const [],
        playerInput: 'push the door',
        sx5Instructions: '',
        defaults: defaults,
        trace: trace,
      ),
      throwsA(
        isA<TurnStreamException>().having(
          (error) => error.code,
          'code',
          DeviceTurnEngine.campaignInvalid,
        ),
      ),
    );
    // A check is still decided without it.
    expect(
      await engine.decideCheck(
        context: context,
        existing: const [],
        playerInput: 'push the door',
        turnId: 'turn-4',
        defaults: defaults,
        trace: trace,
        complete: (messages, model) async => (text: checkReply, cutOff: false),
      ),
      isNotNull,
    );
  });
}
