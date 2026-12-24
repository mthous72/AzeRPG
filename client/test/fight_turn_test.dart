// A fight across played turns (#1081): it starts with the encounter, the
// story's damage reaches each foe, attacks use the armor class, Undo brings
// back the foes as they were, and Story campaigns have none.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';

String reply([List<Map<String, dynamic>> proposals = const []]) => jsonEncode({
  'narration': 'The trees stir.',
  'proposals': [
    for (final proposal in proposals) {...proposal, 'reason': 'It happens.'},
  ],
});

const scored = {
  'type': 'scene_danger',
  'updates': {'danger': 0.5, 'terrain': 'forest'},
};

Map<String, dynamic> hurt(String who, int amount) => {
  'type': 'mechanical_change',
  'updates': {'character': who, 'change': 'damage', 'amount': amount},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;
  var turnNumber = 0;

  Future<TurnTrace> play(List<String> replies, {bool checks = false}) async {
    requests = [];
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: checks,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta(replies[requests.length - 1]),
            openRouterUsage(promptTokens: 10, completionTokens: 5, cost: 0.001),
            openRouterDone,
          ]);
        }),
      ),
    );
    final trace = TurnTrace('r');
    await for (final _ in provider.stream(
      trace,
      campaignId: campaignId,
      playerInput: 'Ari looses an arrow.',
      turnId: 'turn-${++turnNumber}',
    )) {}
    return trace;
  }

  String sent(int request) => [
    for (final message in requests[request]['messages'] as List)
      messageText(message as Object),
  ].join('\n');

  LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');
  Future<Fight?> fight() async =>
      savedFight(await store().listTurns(campaignId));

  Future<void> start({String style = 'rules'}) async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {'play_style': style},
    );
    await database.putSetting(AdvancedFeaturesStore.key, true);
    final encounters = EncountersStore(database);
    await encounters.set(campaignId, on: true);
    await play([
      reply([scored]),
    ]);
    await encounters.request(campaignId, on: true);
  }

  setUp(() {
    database = MemoryDatabase();
    turnNumber = 0;
  });

  test('a fight from its first turn to its last, with Undo', () async {
    await start();
    final trace = await play([reply()]);
    expect(trace.encounter, 'creature');
    final begun = (await fight())!;
    expect(trace.foes, begun.standing.length);
    final first = begun.foes.first;
    expect(sent(0), contains('- ${first.name}: ${first.hitPoints} of '));
    expect(sent(0), contains('armor class ${first.armorClass}'));

    await play([
      reply([hurt(first.name, 1)]),
    ]);
    expect((await fight())!.foes.first.hitPoints, first.hitPoints - 1);
    // The foe is kept with the turn, never as a character of the campaign.
    expect(
      (await store().listTurns(campaignId)).last['applied_update_ids'],
      isNotEmpty,
    );
    expect(
      await EngineStateStore(database)
          .mechanicalState(campaignId, 'foe:${first.name}'),
      isNull,
    );

    await play([
      reply([for (final foe in begun.foes) hurt(foe.name, 500)]),
    ]);
    expect(await fight(), isNull);
    final last = (await store().listTurns(campaignId)).last;
    expect(savedFightLine(last['outcomes']), endsWith('Over: no foe left.'));

    // Undo: the fight is on again, the foe as it was.
    await store().undoLastTurn(campaignId);
    expect((await fight())!.foes.first.hitPoints, first.hitPoints - 1);
    await store().undoLastTurn(campaignId);
    expect((await fight())!.foes.first.hitPoints, first.hitPoints);
    await store().undoLastTurn(campaignId);
    expect(await fight(), isNull);
  });

  test('no other encounter is rolled while a fight is on', () async {
    await start();
    await play([reply()]);
    final names = [for (final foe in (await fight())!.foes) foe.name];
    // Past the cooldown, with the fight kept alive by damage each turn.
    for (var i = 0; i < 12; i++) {
      final trace = await play([
        reply([
          {
            'type': 'mechanical_change',
            'updates': {
              'character': names.first,
              'change': i.isEven ? 'condition_added' : 'condition_removed',
              'condition': 'prone',
            },
          },
        ]),
      ]);
      expect(trace.encounter, '');
    }
    expect([for (final foe in (await fight())!.foes) foe.name], names);
  });

  test('an attack is rolled against the armor class of its target', () async {
    await start();
    await play([reply()]);
    final foe = (await fight())!.foes.first;
    await play([
      jsonEncode({
        'check': {
          'kind': 'ability',
          'ability': 'dexterity',
          'skill': null,
          'difficulty': 'very_hard',
          'reason': 'An arrow.',
          'target': foe.name,
        },
      }),
      reply(),
    ], checks: true);
    expect(sent(0), contains('In the fight: ${foe.name}'));
    expect(sent(0), contains('"target"'));
    final results =
        (await store().listTurns(campaignId)).last['rules_results'] as List;
    expect(jsonEncode(results), contains('"dc":${foe.armorClass}'));
  });

  test('a Story campaign keeps no fight, and is not told of any', () async {
    await start(style: 'narrative');
    final trace = await play([
      reply([
        {
          'type': 'fight',
          'updates': {
            'change': 'started',
            'foes': [
              {'name': 'Wolf'},
            ],
          },
        },
      ]),
    ]);
    expect(trace.encounter, 'creature');
    expect(sent(0), isNot(contains('Fights: the engine keeps')));
    expect(await fight(), isNull);
  });

  test('with encounters off there is no fight', () async {
    await start();
    await play([reply()]);
    expect(await fight(), isNotNull);
    await EncountersStore(database).set(campaignId, on: false);
    await play([reply()]);
    expect(sent(0), isNot(contains('Fights: the engine keeps')));
    expect(await fight(), isNull);
  });
}
