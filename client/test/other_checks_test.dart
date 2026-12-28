// Tool checks, group checks, grapples and shoves (#1127).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';
const env = EngineEnv();

CheckStats _stats({List<String> skills = const []}) => CheckStats.of(
  MechanicalState.validate({
    'proficiency_bonus': 2,
    'ability_scores': {
      'strength': 10,
      'dexterity': 14,
      'constitution': 10,
      'intelligence': 10,
      'wisdom': 10,
      'charisma': 10,
    },
    'skills': {for (final skill in skills) skill: 4},
  }),
  sheet: skills.isEmpty ? null : srd.sheet(skills: skills),
);

CheckDecision _pick(String? tool, {String? skill}) => CheckDecision(
  kind: skill == null ? CheckKind.ability : CheckKind.skill,
  ability: 'dexterity',
  skill: skill,
  difficulty: 'moderate',
  tool: tool,
);

MechanicalCharacter _hero({
  int strength = 16,
  List<String> conditions = const [],
}) => MechanicalCharacter(
  characterId: 'user-c',
  name: 'Ari',
  state: MechanicalState.validate({
    'level': 1,
    'proficiency_bonus': 2,
    'armor_class': 14,
    'hit_points_current': 40,
    'hit_points_maximum': 40,
    'conditions': conditions,
    'ability_scores': {
      'strength': strength,
      'dexterity': 10,
      'constitution': 10,
      'intelligence': 10,
      'wisdom': 10,
      'charisma': 10,
    },
  }),
);

const _goblin = Foe(
  name: 'Goblin',
  armorClass: 12,
  hitPoints: 30,
  maximum: 30,
  attack: 'Scimitar +4, 1d6+2 slashing',
  saves: [0, 1, 0, 0, 0, 0],
);

/// A round in which Ari does [using] to the goblin, with a second character
/// for the goblin to prefer when [friend] is set.
FightRound _round(
  String? using, {
  Foe foe = _goblin,
  int strength = 16,
  String turn = 't',
  bool friend = false,
}) {
  final ari = _hero(strength: strength);
  return rollRound(
    FightPlan(
      attacks: [
        if (using != null) (attacker: 'Ari', target: 'Goblin', using: using),
        if (friend) (attacker: 'Goblin', target: 'Edrin', using: null),
      ],
    ),
    fight: Fight([foe]),
    ready: {foe.name},
    characters: {
      'player': ari,
      if (friend)
        'npc': MechanicalCharacter(
          characterId: 'npc-c',
          name: 'Edrin',
          state: _hero().state,
        ),
      foe.name: foe.character(env),
    },
    sheets: {'player': FighterSheet(stats: CheckStats.of(ari.state))},
    turnId: turn,
  );
}

Foe _after(FightRound round) =>
    _goblin.after(round.characters['Goblin']!.state);

/// The goblin held by Ari, at the DC to break free.
Foe _held(int dc) => _goblin.copyWith(
  conditions: ['grappled'],
  timers: [
    ConditionTimer.raw({'condition': 'grappled', 'from': 'Ari', 'dc': dc}),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('tools', () {
    test('a sheet lists its own, and only those are matched', () {
      final rules = SrdRules.fromJson(
        jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      final rogue = toolProficiencies(srd.sheet(cls: 'rogue'), rules);
      expect(toolNamed("thieves' tools", rogue), isNotNull);
      expect(toolNamed('thieves tools', rogue), isNotNull);
      expect(toolNamed("smith's tools", rogue), isNull);
      expect(
        toolNamed(
          thievesTools,
          toolProficiencies(srd.sheet(cls: 'fighter'), rules),
        ),
        isNull,
      );
    });

    test('a tool adds proficiency once, and advantage with the skill', () {
      final plain = checkRequest(_pick(null), stats: _stats(), seed: 1);
      expect(plain.proficient, isFalse);
      final tooled = checkRequest(
        _pick(thievesTools),
        stats: _stats(),
        seed: 1,
      );
      expect(tooled.proficient, isTrue);
      expect(tooled.proficiencyBonus, 2);
      expect(tooled.advantage, AdvantageState.normal);
      expect(checkAdvantageOf(_pick(thievesTools), stats: _stats()).effects, [
        'proficient with $thievesTools',
      ]);

      final both = checkRequest(
        _pick(thievesTools, skill: 'Sleight of Hand'),
        stats: _stats(skills: ['sleight-of-hand']),
        seed: 1,
      );
      expect(both.advantage, AdvantageState.advantage);
      expect(both.otherModifier, 0);
    });
  });

  group('grapple and shove', () {
    test('the target saves or is grappled or prone, with no damage', () {
      for (final (using, condition) in [
        ('grapple', 'grappled'),
        ('shove', 'prone'),
      ]) {
        final rounds = [
          for (var turn = 0; turn < 40; turn++)
            _round(using, turn: 'turn-$turn'),
        ];
        final lines = [for (final round in rounds) round.rolls.first];
        expect(lines.every((line) => line.contains('against 13')), isTrue);
        expect(lines, contains(endsWith('Goblin is $condition.')));
        expect(lines, contains(endsWith('Goblin holds firm.')));
        expect(rounds.every((round) => _after(round).hitPoints == 30), isTrue);
      }
    });

    test('a foe knocked down gets up on its turn', () {
      final round = _round(null, foe: _goblin.copyWith(conditions: ['prone']));
      expect(round.rolls, contains('Goblin gets up.'));
      expect(_after(round).conditions, isEmpty);
    });

    test('a held foe breaks free only to go after someone else', () {
      // Its grappler is the only one there: it fights them.
      final stays = _round(null, foe: _held(13));
      expect(stays.rolls.join(), isNot(contains('break free')));
      expect(_after(stays).conditions, ['grappled']);

      final rounds = [
        for (var turn = 0; turn < 40; turn++)
          _round(null, foe: _held(13), turn: 'turn-$turn', friend: true),
      ];
      for (final round in rounds) {
        final line = round.rolls.firstWhere(
          (line) => line.contains('break free'),
        );
        expect(
          _after(round).conditions.isEmpty,
          line.endsWith('and does.'),
          reason: line,
        );
        // Breaking free takes the turn.
        expect(round.rolls.join(), isNot(contains('attacks Edrin')));
      }
      expect(rounds.map((one) => _after(one).conditions.isEmpty).toSet(), {
        true,
        false,
      });
    });
  });

  group('across turns', () {
    late MemoryDatabase database;
    late List<String> requests;

    LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');

    Future<List<String>> play(
      Map<String, dynamic> check, {
      String turnId = 'turn-1',
    }) async {
      requests = [];
      final provider = DirectTurnProvider(
        store: store(),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: true,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(await utf8.decoder.bind(body).join());
            return sseResponse([
              openRouterDelta(
                jsonEncode(
                  requests.length == 1
                      ? {'check': check}
                      : {'narration': 'On you go.', 'proposals': <Object>[]},
                ),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      final shown = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: campaignId,
        playerInput: 'We try it.',
        turnId: turnId,
      )) {
        if (event case TurnStateOutcome(:final summary)) shown.add(summary);
      }
      return shown;
    }

    Future<void> start({
      String cls = 'rogue',
      List<String> conditions = const [],
    }) async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'play_style': 'rules'},
      );
      final ari = (await database.get('characters', 'user-$campaignId'))!;
      await database.put('characters', 'user-$campaignId', {
        ...ari,
        'mechanical': {
          'proficiency_bonus': 2,
          'armor_class': 14,
          'hit_points_current': 10,
          'hit_points_maximum': 10,
          'conditions': conditions,
        },
        'extensions': {
          ...ari['extensions'] as Map,
          characterSheetKey: srd.sheet(cls: cls).toJson(),
        },
      });
    }

    String sent(int request) =>
        ((jsonDecode(requests[request]) as Map)['messages'] as List)
            .map((one) => (one as Map)['content'])
            .join('\n');

    Map<String, dynamic> check(
      String ability, [
      Map<String, Object?> more = const {},
    ]) => {
      'kind': 'ability',
      'ability': ability,
      'difficulty': 'moderate',
      ...more,
    };

    setUp(() => database = MemoryDatabase());

    test("thieves' tools count only on a sheet that has them", () async {
      await start();
      final shown = await play(check('dexterity', {'tool': "thieves' tools"}));
      expect(sent(0), contains('Tools the characters are proficient with:'));
      expect(shown.join(), contains('proficiency +2'));
      expect(shown.join(), contains('proficient with'));

      database = MemoryDatabase();
      await start(cls: 'wizard');
      final without = await play(
        check('dexterity', {'tool': "thieves' tools"}),
      );
      expect(without.join(), isNot(contains('proficiency')));
    });

    test('a group check needs half, and is shown again as it was', () async {
      await start();
      final outcomes = <bool>{};
      for (var turn = 1; turn <= 8; turn++) {
        final shown = await play(
          check('dexterity', {'group': true}),
          turnId: 'turn-$turn',
        );
        final lines = shown.firstWhere((one) => one.contains('Group check'));
        final succeeded = lines
            .split('\n')
            .where((line) => line.endsWith('Success.'))
            .length;
        expect(lines, contains('$succeeded of 2 succeed'));
        expect(lines.endsWith('succeeds.'), succeeded >= 1);
        expect(sent(1), contains('The engine rolled a group check'));
        outcomes.add(succeeded >= 1);
        final saved = (await store().listTurns(campaignId)).last;
        expect(TurnRecord.fromJson(saved).checks, contains(lines));
      }
      expect(outcomes, contains(true));
      expect(sent(0), contains('"group": true'));
    });

    test('breaking free of a grapple ends it on a success', () async {
      await start(conditions: ['grappled']);
      var held = true;
      for (var turn = 1; turn <= 12 && held; turn++) {
        final shown = await play({
          ...check('strength', {'escape': true}),
          'difficulty': 'easy',
        }, turnId: 'turn-$turn');
        expect(sent(0), contains('Grappled: Ari.'));
        final state = await EngineStateStore(database)
            .mechanicalState(campaignId, 'user-$campaignId');
        held = state!.conditions.contains('grappled');
        expect(held, shown.join().contains('Failure.'), reason: shown.join());
      }
      expect(held, isFalse);
    });
  });
}
