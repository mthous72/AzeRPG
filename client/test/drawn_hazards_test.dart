// A hazard an encounter brings (#1128): the engine draws it by terrain and
// danger, rolls its save and does its harm before the narration.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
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

/// The scene the score below gives a first turn.
const pass = SceneDanger(danger: 1, terrain: 'mountain');

/// The first turn ID of [from] whose roll in [scene] draws a hazard.
String hazardTurn([SceneDanger scene = pass]) =>
    [for (var i = 0; i < 3000; i++) 'turn-$i'].firstWhere(
      (id) => rollEncounter(scene, id).encounter?.kind == EncounterKind.hazard,
    );

String story([List<Map<String, dynamic>> proposals = const []]) =>
    jsonEncode({'narration': 'Dust falls.', 'proposals': proposals});

const damage = {
  'type': 'mechanical_change',
  'updates': {'character': 'player', 'change': 'damage', 'severity': 'deadly'},
  'reason': 'The rocks.',
};

const again = {
  'type': 'hazard',
  'updates': {
    'name': 'Unstable cliff',
    'trigger': 'walking under it',
    'ability': 'dexterity',
    'difficulty': 'hard',
    'severity': 'deadly',
  },
  'reason': 'It fits.',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every terrain has hazards the engine can roll', () {
    expect(terrainHazards.keys, unorderedEquals(sceneTerrains));
    for (final hazards in terrainHazards.values) {
      expect(hazards, isNotEmpty);
      for (final (name, what, ability) in hazards) {
        expect(name.length, lessThanOrEqualTo(maxHazardName));
        expect(what, isNotEmpty);
        expect(checkAbilities, contains(ability));
      }
    }
  });

  test('the danger sets how bad it is, and it is never deadly', () {
    for (final (danger, difficulty, severity) in [
      (-0.3, 'easy', 'minor'),
      (0.0, 'moderate', 'minor'),
      (0.4, 'moderate', 'serious'),
      (1.0, 'moderate', 'serious'),
    ]) {
      final drawn = drawHazard('swamp', danger, PyRandom(1))!;
      expect((drawn.difficulty, drawn.severity), (difficulty, severity));
    }
    expect(drawHazard(null, 1, PyRandom(1)), isNull);
  });

  test('the same turn draws the same hazard', () {
    final id = hazardTurn();
    final drawn = [
      for (var i = 0; i < 2; i++) rollEncounter(pass, id).encounter!.hazard!,
    ];
    expect(drawn.first.name, drawn.last.name);
    // With no terrain the narration chooses, as before.
    const nowhere = SceneDanger(danger: 1);
    expect(
      rollEncounter(nowhere, hazardTurn(nowhere)).encounter!.hazard,
      isNull,
    );
  });

  group('in play', () {
    late MemoryDatabase database;
    late String prompt;

    LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');

    Future<void> start({
      Map<String, dynamic> campaign = const {'play_style': 'rules'},
      int hitPoints = 40,
      List<String> hurt = const ['user-c', 'npc-c'],
    }) async {
      database = MemoryDatabase();
      await saveCampaignRows(database, campaignId, campaign: campaign);
      await database.putSetting(AdvancedFeaturesStore.key, true);
      await EncountersStore(database).set(campaignId, on: true);
      for (final id in hurt) {
        await store().engineState.saveMechanicalState(
          campaignId,
          id,
          MechanicalState.validate({
            'hit_points_current': hitPoints,
            'hit_points_maximum': 40,
          }),
        );
      }
    }

    Future<List<String>> play({
      String? id,
      String decision = '{"check": null}',
      String? reply,
    }) async {
      final provider = DirectTurnProvider(
        store: store(),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: true,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            final sent =
                jsonDecode(await utf8.decoder.bind(body).join()) as Map;
            final messages = [
              for (final message in sent['messages'] as List)
                messageText(message as Object),
            ];
            final String answer;
            if (messages.first.startsWith('Say where the characters are')) {
              answer = jsonEncode({
                'place': 'enemy',
                'threat': 'close',
                'terrain': 'mountain',
              });
            } else if (messages.join().contains('"attacks"')) {
              answer = decision;
            } else {
              prompt = messages.join('\n');
              answer = reply ?? story();
            }
            return sseResponse([
              openRouterDelta(answer),
              openRouterUsage(promptTokens: 1, completionTokens: 1, cost: 0),
              openRouterDone,
            ]);
          }),
        ),
      );
      final shown = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: campaignId,
        playerInput: 'Ari walks on.',
        turnId: id ?? hazardTurn(),
      )) {
        if (event case TurnStateOutcome(:final summary)) shown.add(summary);
      }
      return shown;
    }

    Future<int> left(String id) async =>
        (await store().engineState.mechanicalState(
          campaignId,
          id,
        ))!.hitPointsCurrent!;

    test('its save is rolled and its harm done, once', () async {
      await start();
      final drawn = rollEncounter(pass, hazardTurn()).encounter!.hazard!;
      // The model does the damage again, and sets the hazard as a trap.
      final shown = await play(reply: story([damage, again]));
      final [save, harm] = shown;
      expect(save, contains('saving throw'));
      expect(harm, startsWith('${drawn.name}: '));
      expect(harm, isNot(contains('goes off')));
      final taken = 40 - await left('user-c');
      expect(harm, contains('$taken damage'));
      expect(taken, inInclusiveRange(1, 12));
      expect(await left('npc-c'), 40);

      expect(prompt, contains(drawn.trigger));
      expect(prompt, contains('any damage is already applied'));
      expect(prompt, isNot(contains('Do not resolve it')));

      final saved = await store().listTurns(campaignId);
      expect(savedHazards(saved, placeKey: placeKey), isEmpty);
      // The saved turn shows what play showed.
      expect(savedHazardRolls(saved.single['outcomes']), shown);
    });

    test('Undo gives the hit points back', () async {
      await start();
      await play();
      expect(await left('user-c'), lessThan(40));
      await store().undoLastTurn(campaignId);
      expect(await left('user-c'), 40);
    });

    test('a Story campaign gets the sentence only', () async {
      await start(campaign: {'play_style': 'narrative'});
      expect(await play(), isEmpty);
      expect(await left('user-c'), 40);
      expect(prompt, contains(EncounterKind.hazard.instruction));
      expect(prompt, contains('Do not resolve it'));
    });

    test('a game master story strikes one of its cast who stands', () async {
      await start(
        campaign: {'play_style': 'rules', 'story_kind': 'game_master'},
        hurt: ['npc-c'],
      );
      final row = (await database.get('campaigns', campaignId))!
        ..remove('user_character_id');
      await database.put('campaigns', campaignId, row);
      final [save, harm] = await play();
      expect(save, startsWith('Edrin'));
      expect(harm, contains('Edrin takes'));
      expect(await left('npc-c'), lessThan(40));
      expect(prompt, contains('Edrin '));
    });

    test('nobody with hit points to lose gets the sentence only', () async {
      await start(hurt: const []);
      expect(await play(), isEmpty);
      expect(prompt, contains(EncounterKind.hazard.instruction));
    });

    test('a trap met is danger enough for one turn', () async {
      await start();
      // Set by hand, with no encounter drawn.
      final calm = [for (var i = 0; i < 99; i++) 'calm-$i']
          .firstWhere((id) => rollEncounter(pass, id).encounter == null);
      await play(id: calm, reply: story([again]));
      expect(
        savedHazards(await store().listTurns(campaignId), placeKey: placeKey),
        hasLength(1),
      );
      const later = SceneDanger(danger: 1, terrain: 'mountain', quietTurns: 1);
      final shown = await play(
        id: hazardTurn(later),
        decision: jsonEncode({
          'check': null,
          'hazard': {'id': 'H1', 'how': 'triggers', 'character': 'Ari'},
        }),
      );
      expect(
        shown.where((line) => line.contains('saving throw')),
        hasLength(1),
      );
      expect(shown.last, startsWith('Unstable cliff goes off: '));
      expect(prompt, isNot(contains('Something unexpected happens')));
    });
  });
}
