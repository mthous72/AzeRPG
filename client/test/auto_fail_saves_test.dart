// Auto-failed saves, implied conditions and unknown condition names (#877),
// on top of the conditions table (#876).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

CheckDecision decide(String kind, String ability, {String? skill}) =>
    parseCheckDecision(
      jsonEncode({
        'check': {
          'kind': kind,
          'ability': ability,
          'skill': skill,
          'difficulty': 'moderate',
          'reason': 'because',
        },
      }),
    ).decision!;

CheckStats statsWith(List<String> conditions) =>
    CheckStats.of(MechanicalState.validate({'conditions': conditions}));

CheckAdvantage effectsOf(
  CheckDecision decision,
  List<String> conditions, {
  EngineRules rules = EngineRules.standard,
}) => checkAdvantageOf(decision, stats: statsWith(conditions), rules: rules);

const autoFailing = ['paralyzed', 'petrified', 'stunned', 'unconscious'];

void main() {
  group('auto-failed saves', () {
    test(
      'a Strength or Dexterity save fails for each condition that says so',
      () {
        for (final key in autoFailing) {
          for (final ability in ['strength', 'dexterity']) {
            final effects = effectsOf(decide('saving_throw', ability), [key]);
            expect(
              effects.autoFail,
              '$key: automatically fails Strength and Dexterity saves',
              reason: '$key $ability',
            );
          }
        }
      },
    );

    test('the table says exactly which conditions those are', () {
      expect([
        for (final rule in srdConditions)
          if (rule.autoFailSaves.isNotEmpty) rule.key,
      ], autoFailing);
    });

    test('other saves, and checks, are rolled', () {
      for (final key in autoFailing) {
        for (final ability in ['constitution', 'wisdom', 'charisma']) {
          expect(
            effectsOf(decide('saving_throw', ability), [key]).autoFail,
            isNull,
            reason: '$key $ability',
          );
        }
        expect(
          effectsOf(decide('ability', 'strength'), [key]).autoFail,
          isNull,
        );
        expect(
          effectsOf(decide('skill', 'dexterity', skill: 'Stealth'), [
            key,
          ]).autoFail,
          isNull,
        );
      }
    });

    test('other conditions do not fail a save', () {
      final effects = effectsOf(decide('saving_throw', 'dexterity'), [
        'poisoned',
        'prone',
        'restrained',
        'grappled',
        'stable',
        'frightend',
      ]);
      expect(effects.autoFail, isNull);
    });

    test('a condition is found by its words, in any case', () {
      expect(
        effectsOf(decide('saving_throw', 'strength'), [
          'Paralyzed by the spell',
        ]).autoFail,
        'paralyzed: automatically fails Strength and Dexterity saves',
      );
    });

    test('the engine rule turns it off, and the check says so', () {
      const off = EngineRules(autoFailSaves: false);
      final effects = effectsOf(decide('saving_throw', 'dexterity'), [
        'paralyzed',
      ], rules: off);
      expect(effects.autoFail, isNull);
      expect(effects.houseRules, [noAutoFailSavesRule]);
      // A save the rule would not have touched is not named.
      expect(
        effectsOf(decide('saving_throw', 'wisdom'), [
          'paralyzed',
        ], rules: off).houseRules,
        isEmpty,
      );
    });

    test('the failed save has no dice on its card, and says why', () {
      final decision = decide('saving_throw', 'dexterity');
      final request = checkRequest(
        decision,
        stats: statsWith(['paralyzed']),
        seed: 3,
      );
      final effects = effectsOf(decision, ['paralyzed']);
      final result = const NarrativeCheckEngine().autoFail(
        request,
        effects.autoFail!,
      );

      expect(result.breakdown.success, isFalse);
      // The parity model still validates it.
      expect(RuleCheckResult.validate(result.json).breakdown.success, isFalse);
      final card = describeCheck(result, advantage: effects);
      expect(
        card,
        startsWith(
          'Dexterity saving throw: paralyzed: automatically fails '
          'Strength and Dexterity saves. Failure.',
        ),
      );
      expect(card, isNot(contains('d20')));
      expect(card, contains('Effects: incapacitated (from paralyzed)'));
      final instruction = checkResultInstruction(result, advantage: effects);
      expect(instruction, contains('automatically fails'));
      expect(instruction, contains('Narrate a failure'));
    });

    test('the card names the engine rule that was off', () {
      const off = EngineRules(autoFailSaves: false);
      final decision = decide('saving_throw', 'dexterity');
      final stats = statsWith(['stunned']);
      final effects = checkAdvantageOf(decision, stats: stats, rules: off);
      final result = const NarrativeCheckEngine().resolve(
        checkRequest(decision, stats: stats, rules: off, seed: 3),
      );

      final card = describeCheck(result, advantage: effects);
      expect(card, contains('d20'));
      expect(card, contains('House rule: no automatic save failures.'));
    });

    test('is stored as an additive field, and reads back', () {
      final effects = effectsOf(decide('saving_throw', 'strength'), [
        'unconscious',
      ]);
      final json = effects.json;

      expect(json['auto_fail'], effects.autoFail);
      expect(json['condition_effects'], [
        'incapacitated (from unconscious)',
        'prone (from unconscious)',
        'speed 0 (from unconscious)',
      ]);
      final back = CheckAdvantage.fromJson(json);
      expect(back.autoFail, effects.autoFail);
      expect(back.effects, effects.effects);
      expect(CheckAdvantage.fromJson({'auto_fail': 3}).autoFail, isNull);
      expect(
        CheckAdvantage.fromJson({
          'condition_effects': [1, '', 'ok'],
        }).effects,
        ['ok'],
      );
      // A stored turn from before has neither.
      expect(CheckAdvantage.none.json.containsKey('auto_fail'), isFalse);
      expect(
        CheckAdvantage.none.json.containsKey('condition_effects'),
        isFalse,
      );
    });
  });

  group('implied conditions', () {
    test('each condition shows what it implies, not stored', () {
      expect(conditionEffects(['paralyzed']).descriptions, [
        'incapacitated (from paralyzed)',
        'speed 0 (from paralyzed)',
      ]);
      expect(conditionEffects(['stunned']).descriptions, [
        'incapacitated (from stunned)',
      ]);
      expect(conditionEffects(['unconscious']).descriptions, [
        'incapacitated (from unconscious)',
        'prone (from unconscious)',
        'speed 0 (from unconscious)',
      ]);
      expect(conditionEffects(['petrified']).descriptions, [
        'incapacitated (from petrified)',
        'speed 0 (from petrified)',
      ]);
    });

    test('every condition in the table that has an effect is covered', () {
      for (final rule in srdConditions) {
        final effects = conditionEffects([rule.key]);
        expect(
          effects.implied.map((item) => item.key),
          rule.implies,
          reason: rule.key,
        );
        expect(effects.speedZeroFrom != null, rule.speedZero, reason: rule.key);
      }
    });

    test('one the character already has is not repeated', () {
      expect(
        conditionEffects(['Stunned', 'incapacitated']).descriptions,
        isEmpty,
      );
      expect(conditionEffects(['paralyzed', 'stunned']).descriptions, [
        'incapacitated (from paralyzed)',
        'speed 0 (from paralyzed)',
      ]);
    });

    test('an unknown or custom condition implies nothing', () {
      expect(conditionEffects(['stable', 'frightend']).isEmpty, isTrue);
    });

    test('every check shows them, whatever it is', () {
      final effects = effectsOf(decide('ability', 'charisma'), ['stunned']);

      expect(effects.effects, ['incapacitated (from stunned)']);
      expect(effects.isEmpty, isFalse);
      expect(
        effects.effectsDescription,
        'Effects: incapacitated (from stunned).',
      );
    });

    test('the mechanics line carries them for the model', () {
      MechanicalCharacter character(List<String> conditions) =>
          MechanicalCharacter(
            characterId: 'c',
            name: 'Ari',
            state: MechanicalState.validate({
              'hit_points_current': 7,
              'hit_points_maximum': 10,
              'conditions': conditions,
            }),
          );

      expect(
        character(['paralyzed']).summary,
        '7 of 10 hit points; paralyzed; effects: incapacitated (from '
        'paralyzed), speed 0 (from paralyzed)',
      );
      expect(character(['poisoned']).summary, '7 of 10 hit points; poisoned');
      expect(character([]).summary, '7 of 10 hit points; no conditions');
    });
  });

  group('unknown condition names', () {
    Turn turnWith(List<Map<String, dynamic>> changes) => Turn.validate({
      'campaign_id': 'c',
      'player_input': 'go',
      'narration': 'You go.',
      'proposed_updates': [
        for (final change in changes)
          {
            'type': 'mechanical_change',
            'updates': {
              'character': 'player',
              'change': 'condition_added',
              ...change,
            },
            'reason': 'The story says so.',
          },
      ],
    });

    MechanicalResult apply(List<String> names, {List<String> have = const []}) {
      return applyMechanicalProposals(
        turnWith([
          for (final name in names) {'condition': name},
        ]),
        {
          MechanicalTarget.player: MechanicalCharacter(
            characterId: 'p',
            name: 'Ari',
            state: MechanicalState.validate({
              'hit_points_current': 10,
              'hit_points_maximum': 10,
              'conditions': have,
            }),
          ),
        },
      );
    }

    test('is stored all the same, and reported', () {
      final result = apply(['frightend']);

      expect(result.characters[MechanicalTarget.player]!.state.conditions, [
        'frightend',
      ]);
      expect(result.unknownConditions, [
        (target: MechanicalTarget.player, condition: 'frightend'),
      ]);
      final warnings = continuityWarnings(
        turnWith(const []),
        player: result.characters[MechanicalTarget.player]!,
        mechanics: result,
      ).warnings;
      expect(warnings.map((warning) => warning.message), [
        'No rule for "frightend" (Ari): the engine kept it but it changes '
            'no checks.',
      ]);
      expect(warnings.single.source, WarningSource.engine);
    });

    test('a known one, or the engine\'s own, is not', () {
      expect(
        apply([
          'Poisoned',
          'frightened of the dragon',
          'exhaustion 2',
          'exhausted',
        ]).unknownConditions,
        isEmpty,
      );
    });

    test('the engine\'s own death states are not unknown', () {
      final dying = applyMechanicalProposals(
        turnWith([
          {'condition': 'stable'},
          {'condition': 'dead'},
        ]),
        {
          MechanicalTarget.player: MechanicalCharacter(
            characterId: 'p',
            name: 'Ari',
            state: MechanicalState.validate({
              'hit_points_current': 0,
              'hit_points_maximum': 10,
              'conditions': ['unconscious'],
              'death_save_failures': 1,
              'death_save_successes': 0,
            }),
          ),
        },
      );

      expect(dying.unknownConditions, isEmpty);
    });

    test('one the character already has is not reported twice', () {
      expect(
        apply(['frightend'], have: ['frightend']).unknownConditions,
        isEmpty,
      );
    });
  });

  group('engine rules', () {
    test('the rule is on by default and stored only when off', () {
      expect(EngineRules.standard.autoFailSaves, isTrue);
      expect(EngineRules.standard.toJson(), isEmpty);
      const off = EngineRules(autoFailSaves: false);
      expect(off.toJson(), {'auto_fail_saves': false});
      expect(EngineRules.fromJson(off.toJson()), off);
      expect(
        EngineRules.fromJson({'auto_fail_saves': 'no'}).autoFailSaves,
        isTrue,
      );
      expect(off == EngineRules.standard, isFalse);
      expect(off.copyWith(autoFailSaves: true), EngineRules.standard);
    });
  });
}
