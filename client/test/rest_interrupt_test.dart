// An encounter can break off a rest (#1326): the score asked before the reply
// says the action starts one, the engine rolls, and no full rest follows.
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

const _wild = SceneDanger(danger: 1, terrain: 'forest');

/// A turn ID whose [rest] in [_wild] is broken off, or is not, and matches
/// [also].
String _id(
  String rest, {
  bool broken = true,
  bool Function(EncounterRoll roll)? also,
}) => [for (var i = 0; i < 3000; i++) 'turn-$i'].firstWhere((id) {
  final roll = rollEncounter(_wild, id, rest: rest);
  return (roll.broken != null) == broken && (also?.call(roll) ?? true);
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the roll', () {
    test('a long rest is interrupted twice as often as a turn', () {
      double of(String? rest, SceneDanger scene) =>
          rollEncounter(scene, 'a', rest: rest).chance;
      const open = SceneDanger(danger: -0.1);
      expect(of(RestLength.short, open), encounterChance(open));
      expect(of(RestLength.long, open), 2 * encounterChance(open));
      expect(of(RestLength.long, _wild), maxEncounterChance);
      const safe = SceneDanger(danger: -1);
      expect(of(RestLength.long, safe), 0);
    });

    test('a sign of danger never breaks one, and the hour is 0 to 7', () {
      final hours = <int>{};
      for (var i = 0; i < 2000; i++) {
        final roll = rollEncounter(_wild, 'turn-$i', rest: RestLength.long);
        if (roll.broken case final broken?) {
          hours.add(broken.hours);
          expect(roll.encounter!.kind, isNot(EncounterKind.sign));
        } else {
          expect(roll.encounter, isNull);
        }
      }
      expect(hours, {0, 1, 2, 3, 4, 5, 6, 7});
    });

    test('only a long rest an hour in gives a short one', () {
      expect(const BrokenRest(RestLength.short).givesShortRest, isFalse);
      expect(const BrokenRest(RestLength.long).givesShortRest, isFalse);
      expect(
        const BrokenRest(RestLength.long, hours: 1).givesShortRest,
        isTrue,
      );
      expect(const BrokenRest(RestLength.short).minutes, 30);
      expect(const BrokenRest(RestLength.long, hours: 3).minutes, 180);
    });

    test('the score says whether a rest starts', () {
      String? rest(String word) => readSceneScore(
        '{"place": "open", "threat": "none", "rest": "$word"}',
      )!.rest;
      expect(rest('long'), RestLength.long);
      expect(rest('Short'), RestLength.short);
      expect(rest('none'), isNull);
      expect(
        sceneScoreMessages(playerInput: 'a', narration: 'b').first.content,
        isNot(contains('"rest"')),
      );
      expect(
        sceneScoreMessages(
          playerInput: 'a',
          narration: 'b',
          rest: true,
        ).first.content,
        contains('"rest": "<rest>"}'),
      );
    });
  });

  group('a turn', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;

    DirectTurnProvider provider(String rest) => DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(
            await utf8.decoder.bind(body).join(),
          ) as Map<String, dynamic>;
          final scoring = messageText(
            (sent['messages'] as List).first as Object,
          ).startsWith('Say where the characters are');
          if (!scoring) requests.add(sent);
          return sseResponse([
            openRouterDelta(
              jsonEncode(
                scoring
                    ? {
                        'place': 'enemy',
                        'threat': 'close',
                        'terrain': 'forest',
                        'rest': rest,
                      }
                    : {
                        'narration': 'You sleep until morning.',
                        'proposals': [
                          {
                            'type': 'mechanical_change',
                            'updates': {
                              'character': 'player',
                              'change': '${rest}_rest',
                            },
                            'reason': 'they rest',
                          },
                        ],
                      },
              ),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );

    /// What the player is told of the turn's mechanics.
    late List<String> told;

    Future<void> play(String rest, String turnId) async {
      await for (final event in provider(rest).stream(
        TurnTrace('r'),
        campaignId: 'c',
        playerInput: 'I bed down under the trees until morning.',
        turnId: turnId,
      )) {
        if (event case TurnStateOutcome(:final summary)) told.add(summary);
      }
    }

    Future<Map<String, dynamic>> saved() async =>
        (await LocalTurnStore(database, recapLabel: 'Recap').listTurns('c'))
            .last;

    Future<MechanicalState?> player() async =>
        (await EngineStateStore(database).mechanicalState('c', 'user-c'));

    setUp(() async {
      database = MemoryDatabase();
      requests = [];
      told = [];
      await saveCampaignRows(database, 'c');
      await database.putSetting(AdvancedFeaturesStore.key, true);
      await EncountersStore(database).set('c', on: true);
      await EngineStateStore(database).saveMechanicalState(
        'c',
        'user-c',
        MechanicalState.validate({
          'level': 3,
          'hit_points_current': 9,
          'hit_points_maximum': 20,
          'resources': {'action_surge': 1},
          'resources_spent': {'action_surge': 1},
        }),
      );
    });

    String prompt() => [
      for (final message in requests.single['messages'] as List)
        messageText(message as Object),
    ].join('\n');

    bool notStruck(EncounterRoll roll) => roll.encounter!.hazard == null;

    test('a long rest broken late gives a short one, and its hours', () async {
      final id = _id(
        RestLength.long,
        also: (roll) => roll.broken!.hours >= 2 && notStruck(roll),
      );
      final hours = rollEncounter(
        _wild,
        id,
        rest: RestLength.long,
      ).broken!.hours;

      await play(RestLength.long, id);

      expect(prompt(), contains('long rest, and it is broken off about'));
      final state = (await player())!;
      expect(state.hitPointsCurrent, 9);
      expect(state.resourcesSpent['action_surge'] ?? 0, 0);
      expect(state.longRestEnded, isNull);
      final turn = await saved();
      expect(told, contains('The long rest is broken off after $hours hours.'));
      expect(savedWorldClock([turn]), const WorldClock().add(hours * 60));
    });

    test('a short rest broken gives nothing', () async {
      await play(RestLength.short, _id(RestLength.short, also: notStruck));

      final state = (await player())!;
      expect(state.hitPointsCurrent, 9);
      expect(state.resourcesSpent['action_surge'], 1);
      final turn = await saved();
      expect(
        told,
        contains(
          'The short rest is broken off within the hour and gives nothing.',
        ),
      );
      expect(savedWorldClock([turn]), const WorldClock().add(30));
    });

    test('a rest nothing breaks is taken as before', () async {
      await play(RestLength.long, _id(RestLength.long, broken: false));

      expect(prompt(), isNot(contains('broken off')));
      expect((await player())!.hitPointsCurrent, 20);
    });
  });
}
