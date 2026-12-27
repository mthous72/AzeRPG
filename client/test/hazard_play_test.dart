// A trap in play (#1128): what the models are told of it, which one an action
// meets, and what the engine's roll does.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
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
const playerId = 'user-c';

Hazard darts({
  HazardState state = HazardState.armed,
  String difficulty = 'moderate',
}) => Hazard(
  id: 'H1',
  name: 'Dart Trap',
  trigger: 'stepping on the loose flagstone',
  ability: 'dexterity',
  difficulty: difficulty,
  severity: 'serious',
  state: state,
);

Map<String, dynamic> setTrap(String difficulty) => {
  'type': 'hazard',
  'updates': darts(difficulty: difficulty).json..remove('id'),
  'reason': 'It fits.',
};

const hurtByTrap = {
  'type': 'mechanical_change',
  'updates': {'character': 'player', 'change': 'damage', 'severity': 'deadly'},
  'reason': 'The darts.',
};

String story([List<Map<String, dynamic>> proposals = const []]) =>
    jsonEncode({'narration': 'Dust falls.', 'proposals': proposals});

/// An answer that describes a trap nobody set, with [changes] to it.
String describes([Map<String, Object?> changes = const {}]) => jsonEncode({
  'check': null,
  'hazard': {
    'name': 'Pit Trap',
    'how': 'triggers',
    'ability': 'dexterity',
    'difficulty': 'very_hard',
    'severity': 'serious',
    'character': 'Ari',
    ...changes,
  },
});

String meets(
  String how, {
  Object? check,
  Object? character,
  String id = 'H1',
  List<Map<String, dynamic>> attacks = const [],
}) => jsonEncode({
  'check': check,
  'attacks': attacks,
  'foes': <Object>[],
  'holding': <Object>[],
  'hazard': {'id': id, 'how': how, 'character': ?character},
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the answer', () {
    HazardAnswer? read(
      Object? hazard, {
      HazardState state = HazardState.armed,
    }) => HazardAnswer.read(jsonEncode({'check': null, 'hazard': hazard}), [
      darts(state: state),
    ]);

    test('names a hazard here and a way to meet it', () {
      final answer = read({'id': 'h1', 'how': 'Triggers', 'damage': 90})!;
      expect(answer.hazard.id, 'H1');
      expect(answer.how, HazardMeeting.triggers);
      expect(answer.character, isNull);
      for (final bad in [
        null,
        'H1',
        {'id': 'H7', 'how': 'triggers'},
        {'id': 'H1', 'how': 'eats'},
        {'id': 1, 'how': 'triggers'},
        // Not found, so it cannot be disarmed.
        {'id': 'H1', 'how': 'disarms'},
      ]) {
        expect(read(bad), isNull, reason: '$bad');
      }
      expect(
        read({'id': 'H1', 'how': 'searches'}, state: HazardState.found),
        isNull,
      );
      expect(HazardAnswer.read('nonsense', [darts()]), isNull);
      expect(HazardAnswer.read(meets('triggers'), const []), isNull);
    });

    test('may describe one nobody set, which can only go off', () {
      HazardAnswer? told(Map<String, Object?> changes, {bool listed = false}) =>
          HazardAnswer.read(describes(changes), [if (listed) darts()]);
      for (final listed in [false, true]) {
        final answer = told({'damage': 90}, listed: listed)!;
        expect(answer.unset, isTrue);
        expect(answer.how, HazardMeeting.triggers);
        expect(answer.hazard.name, 'Pit Trap');
        expect(answer.hazard.severity, 'serious');
      }
      expect(told({'id': null, 'how': null})!.unset, isTrue);
      expect(told({'id': 'H1'}, listed: true)!.unset, isFalse);
      // As DeepSeek V4.1 Flash wrote two of them.
      expect(
        told({'how': 'triggers when the shield is lifted'})!.unset,
        isTrue,
      );
      final whole = jsonDecode(describes()) as Map;
      final quoted = jsonEncode({
        'check': null,
        'hazard': jsonEncode(whole['hazard']),
      });
      expect(HazardAnswer.read(quoted, [])!.hazard.name, 'Pit Trap');
      var ignored = 0;
      for (final text in ['none', '', '7']) {
        final reply = jsonEncode({'check': null, 'hazard': text});
        expect(
          HazardAnswer.read(reply, [darts()], ignored: () => ignored++),
          isNull,
        );
      }
      expect(ignored, 3);
      for (final bad in [
        {'how': 'searches'},
        {'how': 'disarms'},
        {'how': 'disarms what triggers it'},
        {'name': ' '},
        {'ability': 'luck'},
        {'difficulty': '30'},
        {'severity': '12'},
        {'id': 'H7'},
      ]) {
        expect(told(bad), isNull, reason: '$bad');
        expect(told(bad, listed: true), isNull, reason: '$bad');
      }
    });

    test('the difficulty is the hazard\'s, and a skill the model\'s', () {
      const asked = CheckDecision(
        kind: CheckKind.skill,
        ability: 'intelligence',
        skill: 'Investigation',
        difficulty: 'easy',
        advantage: AdvantageState.advantage,
      );
      final hazard = darts(difficulty: 'hard');
      final search = HazardAnswer(hazard, HazardMeeting.searches);
      expect(search.decision(asked).skill, 'Investigation');
      expect(search.decision(asked).difficulty, 'hard');
      expect(search.decision(asked).advantage, AdvantageState.advantage);
      expect(search.decision(null).skill, 'Perception');
      const bare = CheckDecision(
        kind: CheckKind.ability,
        ability: 'intelligence',
        difficulty: 'easy',
      );
      expect(search.decision(bare).skill, 'Perception');
      expect(search.decision(bare).ability, 'wisdom');
      final save = HazardAnswer(hazard, HazardMeeting.triggers).decision(asked);
      expect((save.kind, save.ability), (CheckKind.savingThrow, 'dexterity'));
      expect(save.advantage, AdvantageState.normal);
      expect(
        HazardAnswer(hazard, HazardMeeting.disarms).decision(null).skill,
        'Sleight of Hand',
      );
    });
  });

  test('the request says who the player is, when there is one', () {
    expect(
      hazardRequest([darts()], player: 'Ari'),
      contains('the player\'s "I" is Ari.'),
    );
    expect(hazardRequest([darts()]), isNot(contains('"I"')));
  });

  test('the hazard key is always asked for', () {
    for (final listed in [false, true]) {
      expect(
        unsetHazardRequest(listed: listed, player: 'Ari'),
        endsWith(
          'Always write the "hazard" key, null or not, even when "check" is '
          'null.',
        ),
      );
    }
  });

  test('a save made halves the damage', () {
    int left({required bool saved}) {
      final harm = hazardHarm(
        HazardRoll(
          darts(),
          HazardMeeting.triggers,
          who: 'Ari',
          success: saved,
          saved: saved,
        ),
        key: 'player',
        characters: {
          'player': MechanicalCharacter(
            characterId: 'a',
            name: 'Ari',
            state: MechanicalState.validate({
              'hit_points_current': 40,
              'hit_points_maximum': 40,
            }),
          ),
        },
        turnId: 't',
      );
      return harm.result!.characters['player']!.state.hitPointsCurrent!;
    }

    final full = 40 - left(saved: false);
    expect(full, inInclusiveRange(2, 12));
    expect(40 - left(saved: true), full ~/ 2);
  });

  group('in play', () {
    late MemoryDatabase database;
    late List<List<String>> requests;

    LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');

    Future<({TurnTrace trace, List<String> shown})> play(
      List<String> replies, {
      required String id,
      bool checks = true,
    }) async {
      requests = [];
      final provider = DirectTurnProvider(
        store: store(),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: checks,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            final sent =
                jsonDecode(await utf8.decoder.bind(body).join()) as Map;
            requests.add([
              for (final message in sent['messages'] as List)
                messageText(message as Object),
            ]);
            return sseResponse([
              openRouterDelta(replies[requests.length - 1]),
              openRouterUsage(promptTokens: 1, completionTokens: 1, cost: 0),
              openRouterDone,
            ]);
          }),
        ),
      );
      final trace = TurnTrace('r');
      final shown = <String>[];
      await for (final event in provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: 'Ari walks on.',
        turnId: id,
      )) {
        if (event case TurnStateOutcome(:final summary)) shown.add(summary);
      }
      return (trace: trace, shown: shown);
    }

    Future<Hazard> trap() async => savedHazards(
      await store().listTurns(campaignId),
      placeKey: placeKey,
    ).first;

    Future<int?> hitPoints() async =>
        (await store().engineState.mechanicalState(
          campaignId,
          playerId,
        ))?.hitPointsCurrent;

    Future<void> start({
      String difficulty = 'moderate',
      String style = 'rules',
    }) async {
      database = MemoryDatabase();
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'play_style': style},
      );
      await store().engineState.saveMechanicalState(
        campaignId,
        playerId,
        MechanicalState.validate({
          'hit_points_current': 40,
          'hit_points_maximum': 40,
        }),
      );
      await play(
        [
          story([setTrap(difficulty)]),
        ],
        id: 'set',
        checks: false,
      );
    }

    test('it goes off once, and the damage is done once', () async {
      await start(difficulty: 'very_hard');
      final played = await play([
        meets('triggers'),
        // The model adds damage of its own, and says the trap again.
        story([hurtByTrap, setTrap('very_hard')]),
      ], id: 't2');
      expect(played.trace.hazardMet, 'triggers: sprung');
      expect(
        requests.first.first,
        contains(
          '${hazardRequest([darts(difficulty: 'very_hard')], player: 'Ari')}'
          '\n\n${unsetHazardRequest(listed: true)}',
        ),
      );
      expect(played.shown.first, contains('Dexterity saving throw'));
      final line = played.shown[1];
      expect(line, startsWith('Dart Trap goes off: '));
      final amount = int.parse(RegExp(r'(\d+) damage').firstMatch(line)![1]!);
      expect(await hitPoints(), 40 - amount);
      expect((await trap()).state, HazardState.sprung);
      expect(requests[1].first, contains('Ari sets off the Dart Trap'));
      expect(requests[1].first, isNot(contains('Hazards here.')));
      // Not yet on the turn the trap goes off.
      expect(requests[1].join(), isNot(contains('Already counted')));
      // Shown again when the campaign is opened.
      final turns = await store().listTurns(campaignId);
      expect(TurnRecord.fromJson(turns.last).checks, played.shown.take(2));
      expect(savedHazards(turns, placeKey: placeKey), hasLength(1));

      // Over, so the next check is not told of it.
      await play([meets('triggers'), story()], id: 't3');
      expect(requests.first.join(), isNot(contains('Hazards here')));
      expect(await hitPoints(), 40 - amount);
      // The story is told the harm is counted (#1251).
      expect(requests.last.join(), contains('Already counted: Ari was hurt'));

      // Undone and tried again, it rolls the same.
      await store().undoLastTurn(campaignId);
      await store().undoLastTurn(campaignId);
      expect((await trap()).state, HazardState.armed);
      expect(await hitPoints(), 40);
      final again = await play([meets('triggers'), story()], id: 't2');
      expect(again.shown.take(2), played.shown.take(2));
    });

    test(
      'it is found, then disarmed, or goes off when that fails badly',
      () async {
        final seen = <String>{};
        for (var n = 0; n < 40 && seen.length < 5; n++) {
          await start();
          final search = await play([meets('searches'), story()], id: 's$n');
          final found = (await trap()).state == HazardState.found;
          seen.add(search.trace.hazardMet);
          expect(search.shown.first, contains('Wisdom (Perception)'));
          expect(
            requests[1].first,
            contains(
              found
                  ? 'Ari finds the Dart Trap before it goes off.'
                  : 'Ari finds nothing. Do not hint',
            ),
          );
          // What the player is shown does not say one was missed.
          expect(search.shown.join(), isNot(contains('Trap')));
          if (!found) continue;
          final before = await hitPoints();
          final disarm = await play([meets('disarms'), story()], id: 'd$n');
          seen.add(disarm.trace.hazardMet);
          final state = (await trap()).state;
          if (state == HazardState.sprung) {
            expect(disarm.shown[1], contains('Dexterity saving throw'));
            expect(disarm.shown[2], startsWith('Dart Trap goes off'));
            expect(await hitPoints(), lessThan(before!));
            expect(
              requests[1].first,
              contains('attempt sets off the Dart Trap'),
            );
          } else {
            expect(await hitPoints(), before);
          }
        }
        expect(seen, {
          'searches: found',
          'searches: unchanged',
          'disarms: disarmed',
          'disarms: unchanged',
          'disarms: sprung',
        });
      },
    );

    test('the trap just met is not set again under another name', () async {
      await start();
      final copy = setTrap('moderate');
      copy['updates'] = {
        ...copy['updates'] as Map<String, dynamic>,
        'name': 'Lamp Hall pressure plate',
      };
      Future<int> kept() async => savedHazards(
        await store().listTurns(campaignId),
        placeKey: placeKey,
      ).length;
      final met = await play([
        meets('triggers'),
        story([copy]),
      ], id: 't2');
      expect(met.trace.hazardsSet, 0);
      expect(met.trace.hazardRejectionReasons, 'a hazard was met this turn');
      expect(await kept(), 1);

      // On a turn that meets none, another may be set.
      await play([
        '{"check": null}',
        story([copy]),
      ], id: 't3');
      expect(await kept(), 2);
    });

    test('an invented character, hazard or way changes nothing', () async {
      await start();
      for (final (n, bad) in [
        meets('triggers', character: 'Zorblax'),
        meets('triggers', character: 7),
        meets('triggers', id: 'H9'),
        meets('disarms'),
      ].indexed) {
        final played = await play([bad, story()], id: 'bad$n');
        expect(played.trace.hazardMet, 'ignored');
        expect(played.shown, isEmpty);
        expect(await hitPoints(), 40);
        expect((await trap()).state, HazardState.armed);
      }
    });

    test(
      'an action that meets none leaves it, and the narrator may hint',
      () async {
        await start();
        final played = await play(['{"check": null}', story()], id: 't2');
        expect(played.shown, isEmpty);
        expect(requests[1].first, contains(hazardContract));
        expect(requests[1].first, contains(hazardsHereText([darts()])));
      },
    );

    test('one nobody set goes off once, and is not kept', () async {
      await start(difficulty: 'nonsense');
      final played = await play([
        describes(),
        // The model adds damage of its own, and sets it as a trap.
        story([hurtByTrap, setTrap('hard')]),
      ], id: 't2');
      expect(played.trace.hazardMet, 'unset: sprung');
      expect(played.shown.first, contains('Dexterity saving throw'));
      expect(played.shown[1], startsWith('Pit Trap goes off: '));
      final left = await hitPoints();
      expect(left, inInclusiveRange(28, 39));
      expect(requests[1].first, contains('Ari sets off the Pit Trap'));
      final turns = await store().listTurns(campaignId);
      expect(savedHazards(turns, placeKey: placeKey), isEmpty);
      expect(TurnRecord.fromJson(turns.last).checks, played.shown.take(2));

      await store().undoLastTurn(campaignId);
      expect(await hitPoints(), 40);
    });

    test('one described badly, or for nobody known, rolls nothing', () async {
      await start(difficulty: 'nonsense');
      for (final (n, bad) in [
        describes({'severity': '40 damage'}),
        describes({'character': 'Zorblax'}),
      ].indexed) {
        final played = await play([bad, story()], id: 'bad$n');
        expect(played.trace.hazardMet, 'ignored');
        expect(played.shown, isEmpty);
        expect(await hitPoints(), 40);
      }
    });

    test('with none here one may still be described, and a Story campaign '
        'is told of none', () async {
      await start(difficulty: 'nonsense');
      await play(['{"check": null}', story()], id: 't2');
      expect(
        requests.first.first,
        contains(unsetHazardRequest(listed: false, player: 'Ari')),
      );
      expect(requests.first.join(), isNot(contains('Hazards here')));
      expect(requests[1].join(), contains(hazardContract));
      expect(requests[1].join(), isNot(contains('Hazards here')));

      await start(style: 'narrative');
      await play([story()], id: 't2');
      expect(requests.single.join(), isNot(contains('azard')));
    });
  });
}
