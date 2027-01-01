// Narrative checks during play (#238): a direct turn asks the model
// whether the action needs a check, the engine rolls it, the narration is
// told to follow the result, and the player is shown the roll.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show previousDefaultModel;
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/conversation/session_cost.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

const campaignId = 'c';
const userId = 'user-c';

/// A reply that asks for a check.
String asks({
  String kind = 'skill',
  String ability = 'dexterity',
  Object? skill = 'stealth',
  String difficulty = 'moderate',
  Map<String, Object?> extra = const {},
}) => jsonEncode({
  'check': {
    'kind': kind,
    'ability': ability,
    'skill': skill,
    'difficulty': difficulty,
    'reason': 'The guard is watching.',
    ...extra,
  },
});

const noCheck = '{"check": null}';

/// A reply the model sends: its [text], whether the provider cut it off at
/// the output limit, and the completion tokens it reports, if any.
class Reply {
  const Reply(this.text, {this.cutOff = false, this.completionTokens});

  final String text;
  final bool cutOff;
  final int? completionTokens;
}

String narrates(String narration) =>
    jsonEncode({'narration': narration, 'proposals': <Object>[]});

RuleCheckResult rolled({
  String kind = 'skill',
  String? skill = 'Stealth',
  int score = 10,
  int dc = 15,
  int seed = 1,
  String advantage = 'normal',
  int proficiency = 0,
  int other = 0,
}) => const NarrativeCheckEngine().resolve(
  NarrativeCheckRequest.validate({
    'check_kind': kind,
    'ability': 'dexterity',
    'skill_or_save': skill,
    'ability_score': score,
    'dc': dc,
    'seed': seed,
    'advantage': advantage,
    'proficient': proficiency > 0,
    'proficiency_bonus': proficiency,
    'other_modifier': other,
  }),
);

void main() {
  group('engine', () {
    test('a reply with no check asks for none', () {
      for (final raw in [noCheck, '```json\n$noCheck\n```', ' $noCheck \n']) {
        final reply = parseCheckDecision(raw);
        expect(reply.readable, isTrue);
        expect(reply.decision, isNull);
      }
    });

    test('a reply with a check names its kind, ability and difficulty', () {
      final decision = parseCheckDecision(asks()).decision!;

      expect(decision.kind, CheckKind.skill);
      expect(decision.ability, 'dexterity');
      expect(decision.skill, 'Stealth');
      expect(decision.difficulty, 'moderate');
      expect(decision.reason, 'The guard is watching.');

      final bare = parseCheckDecision(
        jsonEncode({
          'check': {
            'kind': 'ability',
            'ability': 'strength',
            'difficulty': 'hard',
          },
        }),
      ).decision!;
      expect(bare.skill, isNull);
      expect(bare.reason, isEmpty);
      expect(parseCheckDecision(asks(skill: '  ')).decision!.skill, isNull);
      expect(
        parseCheckDecision(asks(kind: 'saving_throw', skill: 'x' * 300))
            .decision!
            .skill,
        hasLength(100),
      );
    });

    test('a save written as a skill is a saving throw, with its bonus', () {
      // The shape of the trap saves that lost their proficiency (#1236).
      final stats = CheckStats.of(
        MechanicalState.validate({
          'saving_throws': {'dexterity': 5},
        }),
      );
      for (final kind in ['skill', 'ability']) {
        for (final skill in ['saving_throw', 'Saving Throw', 'save']) {
          final why = '$kind, $skill';
          final decision = parseCheckDecision(asks(kind: kind, skill: skill))
              .decision!;

          expect(decision.kind, CheckKind.savingThrow, reason: why);
          expect(decision.ability, 'dexterity', reason: why);
          expect(decision.skill, isNull, reason: why);
          final request = checkRequest(decision, stats: stats);
          expect(request.checkKind, CheckKind.savingThrow, reason: why);
          expect(request.otherModifier, 5, reason: why);
        }
      }
      // Nor is the word shown again on a saving throw.
      for (final word in ['save', 'saving_throw']) {
        expect(
          parseCheckDecision(asks(kind: 'saving_throw', skill: word))
              .decision!
              .skill,
          isNull,
        );
      }
      // Any other unknown skill is still a plain ability check.
      expect(
        parseCheckDecision(asks(skill: 'dodging')).decision!.kind,
        CheckKind.ability,
      );
    });

    test('a decision after the model reasons in prose is still read', () {
      // The shape of the trap turns that lost their save (#1212).
      for (final raw in [
        'The darts {are} flying, so a save makes sense.\n\n${asks()}',
        'Looking at this:\n```json\n${asks()}\n```',
      ]) {
        final reply = parseCheckDecision(raw);
        expect(reply.decision?.ability, 'dexterity', reason: raw);
      }
      // Prose after the object, or no object at its end, stays unreadable.
      for (final raw in ['${asks()} I hope that helps.', 'Roll {dex}']) {
        expect(parseCheckDecision(raw).readable, isFalse, reason: raw);
      }
    });

    test(
      'a reply that is not in the format is unreadable, and asks for none',
      () {
        for (final raw in [
          '',
          'The guard turns.',
          '[]',
          '{}',
          '{"check": "yes"}',
          '{"check": {}}',
          asks(kind: 'attack'),
          asks(ability: 'luck'),
          asks(difficulty: 'impossible'),
          asks(difficulty: '15'),
          asks(skill: 7),
          '{"check": {"kind": "skill", "ability": "dexterity"}}',
        ]) {
          final reply = parseCheckDecision(raw);
          expect(reply.readable, isFalse, reason: raw);
          expect(reply.decision, isNull, reason: raw);
        }
      },
    );

    test('the engine sets the target number, whatever else the reply says', () {
      final decision = parseCheckDecision(
        asks(
          difficulty: 'hard',
          extra: {'dc': 1, 'roll': 20, 'success': true, 'ability_score': 30},
        ),
      ).decision!;

      final request = checkRequest(decision, seed: 4);

      expect(request.dc, 20);
      expect(request.abilityScore, defaultAbilityScore);
      expect(request.seed, 4);
      expect(request.otherModifier, 0);
      expect(request.proficient, isFalse);
      expect(
        {
          for (final difficulty in checkDifficulties.keys)
            checkRequest(
              parseCheckDecision(asks(difficulty: difficulty)).decision!,
            ).dc,
        },
        {10, 15, 20, 25},
      );
    });

    test('the character\'s own ability score is used when one is recorded', () {
      final scores = AbilityScores.validate({
        'strength': 8,
        'dexterity': 16,
        'constitution': 10,
        'intelligence': 10,
        'wisdom': 10,
        'charisma': 10,
      });

      final request = checkRequest(
        parseCheckDecision(asks()).decision!,
        stats: CheckStats.of(
          MechanicalState.validate({'ability_scores': scores.json}),
        ),
      );

      expect(request.abilityScore, 16);
      expect(
        const NarrativeCheckEngine().resolve(request).breakdown.abilityModifier,
        3,
      );
    });

    test('a turn\'s seed is its own and does not change', () {
      expect(checkSeed('turn-1'), checkSeed('turn-1'));
      expect(checkSeed('turn-1'), isNot(checkSeed('turn-2')));
      expect(checkSeed(''), isNonNegative);
      expect(checkSeed('x' * 500), inInclusiveRange(0, 0x7fffffff));
    });

    test('the risks that call for a check are named, but not in a fight', () {
      for (final gameMaster in [false, true]) {
        String rule({required bool inFight}) => checkDecisionMessages(
          playerInput: 'wait',
          gameMaster: gameMaster,
          inFight: inFight,
        ).first.content;
        final peaceful = rule(inFight: false), fight = rule(inFight: true);
        expect(peaceful, contains(checkNeededRule));
        expect(peaceful, isNot(contains(checkNeededRuleInFight)));
        expect(
          fight,
          peaceful.replaceFirst(checkNeededRule, checkNeededRuleInFight),
        );
        expect(fight, isNot(contains(checkNeededRule)));
      }
    });

    test('the question is small: instructions, the scene and the action', () {
      final messages = checkDecisionMessages(
        playerInput: 'slip past the guard',
        sceneContext: 'Scene: The Gate\nObjective: Get in.',
        lastNarration: 'The guard yawns.',
      );

      expect(
        [for (final message in messages) message.role],
        ['system', 'user', 'user'],
      );
      expect(messages[0].content, checkDecisionInstructions);
      expect(
        messages[1].content,
        'Scene: The Gate\nObjective: Get in.\n\nWhat just happened:\nThe guard yawns.',
      );
      expect(messages[2].content, 'Player action: slip past the guard');
      for (final difficulty in checkDifficulties.keys) {
        expect(checkDecisionInstructions, contains('"$difficulty"'));
      }
      for (final ability in checkAbilities) {
        expect(checkDecisionInstructions, contains('"$ability"'));
      }

      final bare = checkDecisionMessages(playerInput: 'wait');
      expect([for (final message in bare) message.role], ['system', 'user']);
      final long = checkDecisionMessages(
        playerInput: 'wait',
        lastNarration: '${'a' * 5000}THE END',
      );
      expect(long[1].content.length, lessThan(1600));
      expect(long[1].content, endsWith('THE END'));
    });

    test('a result is described with its dice, modifiers and outcome', () {
      final plain = rolled();
      final roll = plain.breakdown;
      expect(
        describeCheck(plain),
        'Dexterity (Stealth) check: d20 ${roll.selectedRoll} = ${roll.total} '
        'against 15. ${roll.success ? 'Success' : 'Failure'}.',
      );

      final modified = rolled(
        kind: 'saving_throw',
        skill: null,
        score: 7,
        proficiency: 2,
        other: 1,
        advantage: 'advantage',
      );
      final rolls = modified.breakdown;
      expect(
        describeCheck(modified),
        'Dexterity saving throw: d20 ${rolls.selectedRoll} '
        '(rolled ${rolls.rolls[0]} and ${rolls.rolls[1]}), ability -2, '
        'proficiency +2, other +1 = ${rolls.total} against 15. '
        '${rolls.success ? 'Success' : 'Failure'}.',
      );
    });

    test('the narration is told the result is final', () {
      final easy = rolled(dc: 0);
      final hopeless = rolled(dc: 100);

      expect(checkResultInstruction(easy), startsWith('[rules result]\n'));
      expect(checkResultInstruction(easy), contains(describeCheck(easy)));
      expect(checkResultInstruction(easy), contains('Narrate a success'));
      expect(checkResultInstruction(hopeless), contains('Narrate a failure'));
      expect(checkResultInstruction(hopeless), contains('do not change'));
      // Only a failure is told that nothing was got (#1210).
      expect(
        checkResultInstruction(hopeless),
        endsWith(failedCheckGainInstruction),
      );
      expect(
        checkResultInstruction(easy),
        isNot(contains(failedCheckGainInstruction)),
      );
    });
  });

  group('with a character sheet (#406)', () {
    // A rogue proficient in Stealth and in Dexterity and Intelligence saves.
    final sheet = srd.sheet(
      cls: 'rogue',
      subclass: 'thief',
      level: 5,
      background: 'criminal',
      bonuses: {'dexterity': 2, 'constitution': 1},
      skills: [
        'sleight-of-hand',
        'stealth',
        'acrobatics',
        'deception',
        'insight',
        'perception',
        'athletics',
      ],
    );
    // Its proficiencies and bonus, without the totals a card stores.
    final bare = CheckStats.of(
      MechanicalState.validate({'proficiency_bonus': 3}),
      sheet: sheet,
    );
    CheckDecision decide(String reply) => parseCheckDecision(reply).decision!;

    test('a proficient skill adds the proficiency bonus', () {
      final request = checkRequest(
        decide(asks(skill: 'Stealth')),
        seed: 4,
        stats: bare,
      );
      expect(request.proficient, isTrue);
      expect(request.proficiencyBonus, 3);
      final result = const NarrativeCheckEngine().resolve(request);
      expect(result.breakdown.proficiencyBonus, 3);
      expect(describeCheck(result), contains('proficiency +3'));
    });

    test('skill names are matched as the SRD keys', () {
      expect(skillKey('Sleight of Hand'), 'sleight-of-hand');
      expect(skillKey(' animal_handling '), 'animal-handling');
      expect(
        checkRequest(
          decide(asks(skill: 'Sleight of Hand')),
          stats: bare,
        ).proficient,
        isTrue,
      );
    });

    test('a skill it lacks and an ability check add nothing', () {
      final arcana = checkRequest(
        decide(asks(ability: 'intelligence', skill: 'Arcana')),
        stats: bare,
      );
      expect(arcana.proficient, isFalse);
      expect(arcana.proficiencyBonus, 0);
      final ability = checkRequest(
        decide(asks(kind: 'ability', skill: null)),
        stats: bare,
      );
      expect(ability.proficient, isFalse);
    });

    test('a saving throw of the class adds the bonus', () {
      final dex = checkRequest(
        decide(asks(kind: 'saving_throw', skill: null)),
        stats: bare,
      );
      expect(dex.proficient, isTrue);
      expect(dex.proficiencyBonus, 3);
      final wis = checkRequest(
        decide(asks(kind: 'saving_throw', ability: 'wisdom', skill: null)),
        stats: bare,
      );
      expect(wis.proficient, isFalse);
    });

    test('without a sheet the request is as before', () {
      final decision = decide(asks());
      expect(
        checkRequest(decision, seed: 4).json,
        checkRequest(decision, seed: 4, stats: CheckStats.none).json,
      );
      expect(
        checkRequest(
          decision,
          seed: 4,
          stats: CheckStats.of(
            MechanicalState.validate({'proficiency_bonus': 3}),
          ),
        ).json,
        checkRequest(decision, seed: 4).json,
      );
    });
  });

  group('the sheet\'s totals (#565)', () {
    // A level 1 rogue: DEX 14 (+2), proficiency +2, proficient in Stealth,
    // and Stealth overridden to +7 when asked (Expertise and more).
    CharacterSheet rogue({Map<String, int> overrides = const {}}) => srd.sheet(
      cls: 'rogue',
      background: 'criminal',
      base: const [10, 12, 13, 15, 8, 14],
      bonuses: const {'dexterity': 2, 'intelligence': 1},
      skills: const [
        'stealth',
        'sleight-of-hand',
        'acrobatics',
        'deception',
        'insight',
        'perception',
      ],
      overrides: overrides,
    );
    CheckStats statsOf(CharacterSheet sheet) => CheckStats.of(
      MechanicalState.validate(
        sheetMechanical(deriveSheet(sheet, srd.loadSrdRules()), {}),
      ),
      sheet: sheet,
    );
    CheckDecision decide(String reply) => parseCheckDecision(reply).decision!;
    int bonus(NarrativeCheckRequest request) {
      final roll = const NarrativeCheckEngine().resolve(request).breakdown;
      return roll.total - roll.selectedRoll;
    }

    test('a Stealth check adds the overridden total', () {
      final sheet = rogue(overrides: const {'skills.stealth': 7});
      final stats = statsOf(sheet);
      expect(stats.score('dexterity'), 14);
      expect(stats.proficiencyBonus, 2);
      expect(sheet.skillProficiencies, contains('stealth'));

      final request = checkRequest(
        decide(asks(skill: 'Stealth')),
        seed: 4,
        stats: stats,
      );

      expect(bonus(request), 7);
      expect(request.abilityScore, 14);
      expect(request.proficient, isTrue);
      expect(request.proficiencyBonus, 2);
      expect(request.otherModifier, 3);
      expect(
        describeCheck(const NarrativeCheckEngine().resolve(request)),
        allOf(
          contains('ability +2'),
          contains('proficiency +2'),
          contains('other +3'),
        ),
      );
    });

    test('without an override the total is the derived one', () {
      final request = checkRequest(
        decide(asks(skill: 'stealth')),
        stats: statsOf(rogue()),
      );
      expect(bonus(request), 4);
      expect(request.otherModifier, 0);
    });

    test('a skill uses its own ability, not the one the model named', () {
      final stats = statsOf(rogue(overrides: const {'skills.stealth': 7}));
      final request = checkRequest(
        decide(asks(ability: 'strength', skill: 'Stealth')),
        stats: stats,
      );
      expect(request.ability, 'dexterity');
      expect(request.abilityScore, 14);
      expect(bonus(request), 7);
      // Persuasion is Charisma's, whatever the model said.
      final persuasion = checkRequest(
        decide(asks(ability: 'dexterity', skill: 'Persuasion')),
        stats: stats,
      );
      expect(persuasion.ability, 'charisma');
      expect(bonus(persuasion), stats.skill('persuasion'));
    });

    test('a skill the rules do not have keeps the named ability', () {
      final request = checkRequest(
        decide(asks(ability: 'intelligence', skill: 'Lockpicking')),
        stats: statsOf(rogue()),
      );
      expect(request.ability, 'intelligence');
      expect(bonus(request), abilityModifier(16));
    });

    test('a saving throw adds its overridden total', () {
      final stats = statsOf(
        rogue(
          overrides: const {
            'saving_throws.dexterity': 9,
            'saving_throws.wisdom': 1,
          },
        ),
      );
      final dex = checkRequest(
        decide(asks(kind: 'saving_throw', skill: null)),
        stats: stats,
      );
      expect(bonus(dex), 9);
      expect(dex.proficient, isTrue);
      // Not proficient: +1 over a modifier of -1.
      final wis = checkRequest(
        decide(asks(kind: 'saving_throw', ability: 'wisdom', skill: null)),
        stats: stats,
      );
      expect(wis.proficient, isFalse);
      expect(bonus(wis), 1);
      expect(wis.otherModifier, 2);
    });

    test('an ability check adds the named ability\'s modifier alone', () {
      final stats = statsOf(rogue(overrides: const {'skills.stealth': 7}));
      final request = checkRequest(
        decide(asks(kind: 'ability', ability: 'dexterity', skill: null)),
        stats: stats,
      );
      expect(request.ability, 'dexterity');
      expect(bonus(request), 2);
      expect(request.proficient, isFalse);
      // Naming a skill of that ability makes it the skill check (#686).
      final stealth = checkRequest(
        decide(asks(kind: 'ability', ability: 'dexterity', skill: 'Stealth')),
        stats: stats,
      );
      expect(bonus(stealth), 7);
      expect(stealth.proficient, isTrue);
    });

    test('a card without a sheet uses its own totals', () {
      final stats = CheckStats.of(
        MechanicalState.validate({
          'ability_scores': srd.scores([10, 16, 10, 10, 10, 10]),
          'proficiency_bonus': 2,
          'skills': {'Sleight of Hand': 8},
          'saving_throws': {'DEX': 6},
        }),
      );
      final sleight = checkRequest(
        decide(asks(skill: 'sleight_of_hand')),
        stats: stats,
      );
      expect(bonus(sleight), 8);
      expect(sleight.proficient, isFalse);
      expect(sleight.otherModifier, 5);
      expect(
        bonus(
          checkRequest(
            decide(asks(kind: 'saving_throw', skill: null)),
            stats: stats,
          ),
        ),
        6,
      );
    });

    test('the skill abilities are the bundled rules\'', () {
      expect(skillAbilities, {
        for (final skill in srd.loadSrdRules().skills) skill.key: skill.ability,
      });
    });
  });

  group('the skill a check names (#686)', () {
    // A level 1 fighter: STR 17 (+3), CHA 8 (-1), proficiency +2,
    // proficient in Athletics and Intimidation.
    CharacterSheet fighter({Map<String, int> overrides = const {}}) =>
        srd.sheet(overrides: overrides);
    CheckStats statsOf(CharacterSheet sheet) => CheckStats.of(
      MechanicalState.validate(
        sheetMechanical(deriveSheet(sheet, srd.loadSrdRules()), {}),
      ),
      sheet: sheet,
    );
    CheckDecision decide(String reply) => parseCheckDecision(reply).decision!;
    String line(NarrativeCheckRequest request) =>
        describeCheck(const NarrativeCheckEngine().resolve(request));

    test('is shown by its SRD name, whatever case or separator', () {
      for (final (named, name) in [
        ('stealth', 'Stealth'),
        ('Stealth', 'Stealth'),
        ('STEALTH', 'Stealth'),
        ('sleight_of_hand', 'Sleight of Hand'),
        ('sleight-of-hand', 'Sleight of Hand'),
        ('Sleight of Hand', 'Sleight of Hand'),
      ]) {
        final decision = decide(asks(skill: named));
        expect(decision.skill, name, reason: named);
        expect(
          line(checkRequest(decision, seed: 4)),
          startsWith('Dexterity ($name) check: '),
          reason: named,
        );
      }
      expect(skillNames.keys, unorderedEquals(skillAbilities.keys));
      for (final MapEntry(:key, :value) in skillNames.entries) {
        expect(skillKey(value), key);
      }
    });

    test('an ability check of the skill\'s ability is that skill check', () {
      final stats = statsOf(fighter());
      final decision = decide(
        asks(kind: 'ability', ability: 'strength', skill: 'athletics'),
      );
      expect(decision.kind, CheckKind.skill);
      expect(decision.ability, 'strength');
      expect(decision.skill, 'Athletics');

      final request = checkRequest(decision, seed: 4, stats: stats);
      expect(request.checkKind, CheckKind.skill);
      expect(request.proficient, isTrue);
      expect(request.proficiencyBonus, 2);
      expect(request.otherModifier, 0);
      expect(
        line(request),
        allOf(
          startsWith('Strength (Athletics) check: '),
          contains('ability +3'),
          contains('proficiency +2'),
        ),
      );
    });

    test('an ability check of another ability keeps it and adds the skill\'s '
        'proficiency (the variant rule)', () {
      // Intimidation is Charisma's; the fighter is proficient in it.
      final decision = decide(
        asks(kind: 'ability', ability: 'strength', skill: 'intimidation'),
      );
      expect(decision.kind, CheckKind.ability);
      expect(decision.ability, 'strength');
      expect(decision.skill, 'Intimidation');

      final request = checkRequest(
        decision,
        seed: 4,
        stats: statsOf(fighter()),
      );
      expect(request.ability, 'strength');
      expect(request.abilityScore, 17);
      expect(request.proficient, isTrue);
      expect(request.proficiencyBonus, 2);
      // The Charisma modifier in the skill's total is not added.
      expect(request.otherModifier, 0);
      expect(
        line(request),
        allOf(
          startsWith('Strength (Intimidation) check: '),
          contains('ability +3'),
          contains('proficiency +2'),
          isNot(contains('other')),
        ),
      );

      // A bonus beyond ability and proficiency, such as Expertise, counts.
      final expert = checkRequest(
        decision,
        stats: statsOf(fighter(overrides: const {'skills.intimidation': 4})),
      );
      expect(expert.proficient, isTrue);
      expect(expert.otherModifier, 3);

      // Without the proficiency, the named ability alone.
      final untrained = checkRequest(
        decide(asks(kind: 'ability', ability: 'strength', skill: 'arcana')),
        stats: statsOf(fighter()),
      );
      expect(untrained.proficient, isFalse);
      expect(untrained.otherModifier, 0);
    });

    test('a skill that is not a 5e skill rolls a plain ability check', () {
      final stats = statsOf(fighter());
      for (final kind in [CheckKind.skill, CheckKind.ability]) {
        final decision = decide(asks(kind: kind, skill: 'sailing'));
        expect(decision.kind, CheckKind.ability);
        expect(decision.ability, 'dexterity');
        expect(decision.skill, isNull);
        final request = checkRequest(decision, seed: 4, stats: stats);
        expect(request.skillOrSave, isNull);
        expect(request.proficient, isFalse);
        expect(request.otherModifier, 0);
        final shown = line(request);
        expect(shown, startsWith('Dexterity check: '));
        expect(shown, isNot(contains('sailing')));
      }
    });

    test('a saved turn keeps the check line it was rolled with', () {
      // Rolled before #686, with the skill as the model wrote it.
      final old = rolled(skill: 'sleight_of_hand');
      final record = TurnRecord.fromJson({
        'id': 't1',
        'narration': 'Done.',
        'rules_results': [old.json],
      });
      expect(
        record.checks.single,
        startsWith('Dexterity (sleight_of_hand) check: '),
      );
      final unknown = rolled(skill: 'sailing');
      expect(
        TurnRecord.fromJson({
          'id': 't2',
          'rules_results': [unknown.json],
        }).checks.single,
        startsWith('Dexterity (sailing) check: '),
      );
    });
  });

  group('advantage and disadvantage (#571)', () {
    CheckDecision decide(String reply) => parseCheckDecision(reply).decision!;
    CheckStats withConditions(List<String> conditions) =>
        CheckStats.of(MechanicalState.validate({'conditions': conditions}));
    const poisoned = CheckAdvantage([
      AdvantageSource(AdvantageState.disadvantage, 'poisoned'),
    ]);

    test('a poisoned character rolls ability checks with disadvantage', () {
      final stats = withConditions(['poisoned']);
      for (final reply in [
        asks(kind: 'ability', ability: 'strength', skill: null),
        asks(ability: 'wisdom', skill: 'Perception'),
      ]) {
        final request = checkRequest(decide(reply), seed: 4, stats: stats);
        expect(request.advantage, AdvantageState.disadvantage, reason: reply);
        final result = const NarrativeCheckEngine().resolve(request);
        expect(result.breakdown.rolls, hasLength(2));
        expect(
          result.breakdown.selectedRoll,
          result.breakdown.rolls.reduce((a, b) => a < b ? a : b),
        );
        expect(
          describeCheck(
            result,
            advantage: checkAdvantageOf(decide(reply), stats: stats),
          ),
          contains('check with disadvantage (poisoned): d20 '),
        );
      }
      // Poison does not hinder saving throws.
      expect(
        checkRequest(
          decide(asks(kind: 'saving_throw', skill: null)),
          stats: stats,
        ).advantage,
        AdvantageState.normal,
      );
      // Matched by its first word, in any case.
      expect(
        checkAdvantageOf(
          decide(asks()),
          stats: withConditions(['  Poisoned by the dart ']),
        ).disadvantages,
        ['Poisoned by the dart'],
      );
    });

    test('frightened follows the SRD, and other conditions give nothing', () {
      String state(List<String> conditions, {String kind = 'skill'}) =>
          checkRequest(
            decide(asks(kind: kind, skill: kind == 'skill' ? 'stealth' : null)),
            stats: withConditions(conditions),
          ).advantage;
      expect(state(['frightened']), AdvantageState.disadvantage);
      expect(
        state(['frightened'], kind: 'saving_throw'),
        AdvantageState.normal,
      );
      // Exhaustion is a penalty, not disadvantage (SRD 5.2.1).
      expect(state(['exhaustion 3']), AdvantageState.normal);
      // Prone hinders only attack rolls, which the engine does not roll.
      expect(state(['prone']), AdvantageState.normal);
      expect(state(['unconscious', 'grappled']), AdvantageState.normal);
      expect(state(['unpoisoned']), AdvantageState.normal);
      // Several sources are still one disadvantage, each named once.
      final both = checkAdvantageOf(
        decide(asks()),
        stats: withConditions(['poisoned', 'frightened', 'poisoned']),
      );
      expect(both.state, AdvantageState.disadvantage);
      expect(both.description, 'with disadvantage (poisoned, frightened)');
    });

    test('exhaustion takes 2 per level from every d20 test (SRD 5.2.1)', () {
      int penalty(List<String> conditions, {String kind = 'skill'}) =>
          checkRequest(
            decide(asks(kind: kind, skill: kind == 'skill' ? 'stealth' : null)),
            stats: withConditions(conditions),
          ).otherModifier;
      for (final kind in CheckKind.values) {
        expect(penalty(['exhaustion'], kind: kind), -2, reason: kind);
        expect(penalty(['Exhaustion 2'], kind: kind), -4, reason: kind);
        expect(penalty(['exhausted (level 3)'], kind: kind), -6, reason: kind);
      }
      // At most level 6; the highest of several counts, once.
      expect(penalty(['exhaustion 9']), -12);
      expect(penalty(['exhaustion 99999999999999999999']), -12);
      expect(penalty(['exhaustion 1', 'exhaustion 4']), -8);
      expect(penalty(['exhaustion 0']), 0);
      expect(penalty(['exhaustless']), 0);

      // It adds to the sheet's own other modifier, and is shown on its own.
      final stats = CheckStats.of(
        MechanicalState.validate({
          'ability_scores': srd.scores([10, 14, 10, 10, 10, 10]),
          'skills': {'stealth': 5},
          'conditions': ['exhaustion 2'],
        }),
      );
      final decision = decide(asks(skill: 'Stealth'));
      final request = checkRequest(decision, seed: 4, stats: stats);
      expect(request.advantage, AdvantageState.normal);
      expect(request.otherModifier, 3 - 4);
      final result = const NarrativeCheckEngine().resolve(request);
      final roll = result.breakdown;
      expect(roll.total, roll.selectedRoll + 2 + 3 - 4);
      final effects = checkAdvantageOf(decision, stats: stats);
      expect(effects.description, isNull);
      expect(
        describeCheck(result, advantage: effects),
        'Dexterity (Stealth) check: d20 ${roll.selectedRoll}, ability +2, '
        'skill bonus +3, exhaustion 2: -4 = ${roll.total} against 15. '
        '${roll.success ? 'Success' : 'Failure'}.',
      );
      // With disadvantage too, both are shown.
      final poisoned = CheckStats.of(
        MechanicalState.validate({
          'conditions': ['Exhaustion 1', 'poisoned'],
        }),
      );
      final both = checkRequest(decision, seed: 4, stats: poisoned);
      final bothRoll = const NarrativeCheckEngine().resolve(both);
      expect(
        describeCheck(
          bothRoll,
          advantage: checkAdvantageOf(decision, stats: poisoned),
        ),
        startsWith(
          'Dexterity (Stealth) check with disadvantage (poisoned): '
          'd20 ${bothRoll.breakdown.selectedRoll} (rolled '
          '${bothRoll.breakdown.rolls.join(' and ')}), exhaustion 1: -2 = ',
        ),
      );
    });

    test('Stealth in armor with stealth disadvantage has disadvantage', () {
      final rules = srd.loadSrdRules();
      CheckStats wearing(String armor, {bool equipped = true}) {
        final sheet = srd.sheet();
        return CheckStats.of(
          MechanicalState.validate(const {}),
          sheet: CharacterSheet.validate({
            ...sheet.json,
            'equipment': [
              {
                'item': armor,
                'name': rules.item(armor)!.name,
                'equipped': equipped,
              },
            ],
          }),
        );
      }

      final plate = wearing('plate-armor');
      expect(plate.stealthArmor, 'Plate Armor');
      final stealth = decide(asks(skill: 'Stealth'));
      final request = checkRequest(stealth, seed: 4, stats: plate);
      expect(request.advantage, AdvantageState.disadvantage);
      expect(
        describeCheck(
          const NarrativeCheckEngine().resolve(request),
          advantage: checkAdvantageOf(stealth, stats: plate),
        ),
        startsWith(
          'Dexterity (Stealth) check with disadvantage (Plate Armor): ',
        ),
      );
      // Only Stealth, and only worn armor that the rules say hinders it.
      expect(
        checkRequest(decide(asks(skill: 'Acrobatics')), stats: plate).advantage,
        AdvantageState.normal,
      );
      expect(
        checkRequest(
          decide(asks(kind: 'ability', skill: null)),
          stats: plate,
        ).advantage,
        AdvantageState.normal,
      );
      expect(
        checkRequest(
          stealth,
          stats: wearing('plate-armor', equipped: false),
        ).advantage,
        AdvantageState.normal,
      );
      expect(
        checkRequest(stealth, stats: wearing('leather-armor')).advantage,
        AdvantageState.normal,
      );
    });

    test('the stealth disadvantage armor is the bundled rules\'', () {
      expect(stealthDisadvantageArmor, {
        for (final item in srd.loadSrdRules().items)
          if (item.armor?.stealthDisadvantage ?? false) item.key,
      });
    });

    test('the model may ask for advantage or disadvantage', () {
      final helped = decide(asks(extra: {'advantage': 'advantage'}));
      expect(helped.advantage, AdvantageState.advantage);
      expect(checkRequest(helped).advantage, AdvantageState.advantage);
      expect(
        checkAdvantageOf(helped).description,
        'with advantage (the situation)',
      );
      final hindered = decide(asks(extra: {'advantage': ' Disadvantage '}));
      expect(checkRequest(hindered).advantage, AdvantageState.disadvantage);
      expect(checkDecisionInstructions, contains('"advantage"'));
    });

    test('the instructions name what usually gives advantage (#687)', () {
      // Without the examples, Claude Haiku 5.5 asked for advantage on 3 of
      // 8 clearly helped actions; with them, 8 of 8, and still on none of
      // 6 actions without help (thoughts/shared/playtests/
      // 2026-12-13-advantage-and-length-anthropic-claude-haiku-5.5.md).
      for (final example in [
        'help from an ally',
        'a fitting tool',
        'a good plan',
        'a clear positional edge',
        'a clear hindrance disadvantage',
      ]) {
        expect(situationalAdvantageInstruction, contains(example));
      }
      expect(
        checkDecisionInstructions,
        contains('$situationalAdvantageInstruction\n'),
      );
    });

    test('a bad advantage is ignored, and the check still rolled', () {
      for (final bad in <Object?>[
        null,
        'normal',
        'none',
        'double advantage',
        '',
        true,
        2,
        ['advantage'],
        {'advantage': true},
      ]) {
        final reply = parseCheckDecision(asks(extra: {'advantage': bad}));
        expect(reply.readable, isTrue, reason: '$bad');
        expect(
          reply.decision!.advantage,
          AdvantageState.normal,
          reason: '$bad',
        );
        expect(
          checkRequest(reply.decision!).advantage,
          AdvantageState.normal,
          reason: '$bad',
        );
      }
      expect(decide(asks()).advantage, AdvantageState.normal);
    });

    test('advantage and disadvantage cancel to a normal roll', () {
      final decision = decide(asks(extra: {'advantage': 'advantage'}));
      final stats = withConditions(['poisoned', 'frightened']);
      final advantage = checkAdvantageOf(decision, stats: stats);
      expect(advantage.state, AdvantageState.normal);
      final request = checkRequest(decision, seed: 4, stats: stats);
      expect(request.advantage, AdvantageState.normal);
      final result = const NarrativeCheckEngine().resolve(request);
      expect(result.breakdown.rolls, hasLength(1));
      expect(
        describeCheck(result, advantage: advantage),
        startsWith(
          'Dexterity (Stealth) check with advantage (the situation) '
          'and disadvantage (poisoned, frightened), which cancel: d20 ',
        ),
      );
    });

    test('the sources are kept as an outcome stores them', () {
      final advantage = checkAdvantageOf(
        decide(asks(extra: {'advantage': 'advantage'})),
        stats: withConditions(['poisoned', 'exhaustion 2']),
      );
      expect(advantage.json['penalties'], [
        {'reason': 'exhaustion 2', 'amount': -4},
      ]);
      final read = CheckAdvantage.fromJson(
        jsonDecode(jsonEncode(advantage.json)),
      );
      expect(read.json, advantage.json);
      expect(read.description, advantage.description);
      for (final bad in <Object?>[
        null,
        'x',
        {'advantage_sources': 'x'},
        {
          'advantage_sources': [
            'x',
            {'state': 'sideways', 'reason': 'x'},
            {'state': 'advantage', 'reason': ' '},
            {'state': 'advantage'},
          ],
          'penalties': [
            'x',
            {'reason': 'x', 'amount': 'x'},
            {'reason': 'x', 'amount': 0},
            {'reason': 'x', 'amount': -1000},
            {'reason': ' ', 'amount': -2},
          ],
        },
      ]) {
        expect(CheckAdvantage.fromJson(bad).isEmpty, isTrue, reason: '$bad');
      }
      expect(
        describeCheck(rolled(), advantage: CheckAdvantage.none),
        describeCheck(rolled()),
      );
      expect(
        checkResultInstruction(rolled(), advantage: poisoned),
        contains('check with disadvantage (poisoned): '),
      );
    });
  });

  group('a direct turn', () {
    late MemoryDatabase database;
    late LocalTurnStore store;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      store = LocalTurnStore(database, recapLabel: 'Recap');
      requests = [];
      await saveCampaignRows(database, campaignId);
    });

    /// A provider whose model sends each of [replies] in turn. A reply
    /// that is an int is sent as that HTTP status, and a [Reply] can be cut
    /// off at the output limit or report what it used.
    DirectTurnProvider direct(List<Object> replies, {bool checks = true}) {
      var next = 0;
      return DirectTurnProvider(
        store: store,
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: checks,
        openRouter: OpenRouterClient(
          model: previousDefaultModel,
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            final reply = replies[next++];
            if (reply is int) {
              return http.StreamedResponse(const Stream.empty(), reply);
            }
            final sent = reply is Reply ? reply : Reply(reply as String);
            return sseResponse([
              // Sent first here: OpenRouter sends usage after a cut-off,
              // where it is not read yet (#524).
              if (sent.completionTokens case final tokens?)
                openRouterUsage(
                  promptTokens: 10,
                  completionTokens: tokens,
                  cost: 0.001,
                ),
              openRouterDelta(
                sent.text,
                finishReason: sent.cutOff ? 'length' : null,
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
    }

    Future<(List<TurnEvent>, TurnTrace)> play(
      TurnProvider provider,
      String input, {
      String turnId = 'turn-1',
    }) async {
      final trace = TurnTrace('r');
      // The prompt each turn sends (#471) is checked in
      // device_turn_engine_test; these lists are what the player sees.
      final events = await provider
          .stream(
            trace,
            campaignId: campaignId,
            playerInput: input,
            turnId: turnId,
          )
          .where((event) => event is! TurnPromptSent)
          .toList();
      return (events, trace);
    }

    List<Map<String, dynamic>> messages(int request) =>
        (requests[request]['messages'] as List).cast<Map<String, dynamic>>();

    /// The result the engine rolls for turn [turnId] at [dc].
    RuleCheckResult expected(String turnId, {int dc = 15, int score = 10}) =>
        rolled(seed: checkSeed(turnId), dc: dc, score: score);

    test('a sheet character adds proficiency to a check (#406)', () async {
      await database.put('characters', userId, {
        ...(await database.get('characters', userId))!,
        'mechanical': {'proficiency_bonus': 3},
        'extensions': {
          characterSheetKey: srd.sheetJson(
            cls: 'rogue',
            subclass: 'thief',
            level: 5,
            background: 'criminal',
            bonuses: {'dexterity': 2, 'constitution': 1},
            skills: [
              'sleight-of-hand',
              'stealth',
              'acrobatics',
              'deception',
              'insight',
              'perception',
              'athletics',
            ],
          ),
        },
      });
      final provider = direct([asks(), narrates('You slip by.')]);

      final (events, _) = await play(provider, 'slip past the guard');

      final result = rolled(seed: checkSeed('turn-1'), proficiency: 3);
      expect(events.first, TurnEvent.stateOutcome(describeCheck(result)));
      expect(describeCheck(result), contains('proficiency +3'));
    });

    /// The user character's card: [sheet] (see `srd.sheetJson`) and the
    /// `mechanical` state the card editor writes from it.
    Future<void> saveSheetCard(Map<String, dynamic> sheet) async {
      final derived = deriveSheet(
        CharacterSheet.validate(sheet),
        srd.loadSrdRules(),
      );
      final card = (await database.get('characters', userId))!;
      await database.put('characters', userId, {
        ...card,
        'mechanical': sheetMechanical(
          derived,
          Map<String, dynamic>.from((card['mechanical'] as Map?) ?? const {}),
        ),
        'extensions': {characterSheetKey: sheet},
      });
    }

    // A rogue with DEX 14, proficient in Stealth.
    Map<String, dynamic> rogue({
      int level = 1,
      Map<String, int> improvements = const {},
      Map<String, int> overrides = const {},
    }) => srd.sheetJson(
      cls: 'rogue',
      subclass: level >= 3 ? 'thief' : null,
      level: level,
      background: 'criminal',
      base: const [10, 12, 13, 15, 8, 14],
      bonuses: const {'dexterity': 2, 'intelligence': 1},
      improvements: improvements,
      skills: const [
        'stealth',
        'sleight-of-hand',
        'acrobatics',
        'deception',
        'insight',
        'perception',
      ],
      overrides: overrides,
    );

    test('a Stealth check adds the sheet\'s Stealth total (#565)', () async {
      await saveSheetCard(rogue(overrides: {'skills.stealth': 7}));
      final provider = direct([
        asks(ability: 'strength', skill: 'stealth'),
        narrates('You slip by.'),
      ]);

      final (events, _) = await play(provider, 'slip past the guard');

      // DEX 14 (+2), proficiency +2, and the rest of the +7 is the sheet's
      // override of the Stealth total, listed as such (#879).
      final result = rolled(
        seed: checkSeed('turn-1'),
        score: 14,
        proficiency: 2,
        other: 3,
      );
      expect(result.breakdown.total - result.breakdown.selectedRoll, 7);
      expect(
        events.first,
        TurnEvent.stateOutcome(
          describeCheck(
            result,
            advantage: const CheckAdvantage([], [], [], null, [], [
              CheckPenalty('sheet override', 3),
            ]),
          ),
        ),
      );
    });

    test('a level-up on the card is used, and the story\'s hit points kept '
        '(#565)', () async {
      await saveSheetCard(rogue(level: 4));
      // The story hurt and poisoned the character at level 4.
      final card = (await database.get('characters', userId))!;
      final level4 = MechanicalState.validate(card['mechanical']);
      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        userId,
        level4.copyWith({
          'hit_points_current': 5,
          'conditions': ['poisoned'],
        }),
      );
      expect(level4.proficiencyBonus, 2);
      // Then the player raised the card to level 5, with DEX 16.
      await saveSheetCard(rogue(level: 5, improvements: {'dexterity': 2}));
      final provider = direct([asks(), narrates('You slip by.')]);

      final (events, _) = await play(provider, 'slip past the guard');

      // DEX 16 (+3) and the level 5 bonus, +3; poisoned, so with
      // disadvantage (#571).
      final result = rolled(
        seed: checkSeed('turn-1'),
        score: 16,
        proficiency: 3,
        advantage: AdvantageState.disadvantage,
      );
      expect(
        events.first,
        TurnEvent.stateOutcome(
          describeCheck(
            result,
            advantage: const CheckAdvantage([
              AdvantageSource(AdvantageState.disadvantage, 'poisoned'),
            ]),
          ),
        ),
      );
      final story = (await EngineStateStore(database)
          .mechanicalState(campaignId, userId))!;
      expect(story.hitPointsCurrent, 5);
      expect(story.conditions, ['poisoned']);
    });

    test('rolls the check the model asks for, before the narration', () async {
      final provider = direct([asks(), narrates('You slip by.')]);

      final (events, trace) = await play(provider, 'slip past the guard');

      final result = expected('turn-1');
      expect(events, [
        TurnEvent.stateOutcome(describeCheck(result)),
        const TurnEvent.narration('You slip by.'),
      ]);
      expect(trace.checkRolled, isTrue);
      expect(trace.checkDecisionUnreadable, isFalse);

      // The question: small, and with no room for a story.
      expect(requests, hasLength(2));
      expect(
        [for (final message in messages(0)) message['role']],
        ['system', 'user'],
      );
      expect(
        messages(0).first['content'],
        startsWith(checkDecisionInstructions),
      );
      expect(messages(0).last['content'], 'Player action: slip past the guard');
      expect(requests[0]['max_tokens'], checkDecisionOutputTokens);
      expect(requests[0]['temperature'], 0);

      // The narration's prompt is one system message, then one user
      // message (#527). The engine's result ends the system message, after
      // the protected layers, and the action ends the user message.
      expect(
        [for (final message in messages(1)) message['role']],
        ['system', 'user'],
      );
      final system = messageText(messages(1).first);
      expect(system, endsWith('\n\n${checkResultInstruction(result)}'));
      expect(
        system.indexOf('[rules result]'),
        greaterThan(system.indexOf('[safety]')),
      );
      expect(
        messages(1).last['content'],
        contains(
          '\n\nPlayer action: slip past the guard\n\nDo not echo the player action.',
        ),
      );
    });

    test('records the check on the turn, and shows it when loaded', () async {
      final provider = direct([asks(), narrates('You slip by.')]);

      await play(provider, 'slip past the guard');

      final result = expected('turn-1');
      final turn = database.tables['turns']!.values.single;
      expect(turn['rules_results'], [result.json]);
      final outcome = (turn['outcomes'] as List).single as Map;
      expect(outcome['kind'], 'rule_check');
      expect(outcome['payload'], result.json);
      final loaded = (await provider.loadTurns(campaignId)).single;
      expect(loaded.checks, [describeCheck(result)]);
      expect(loaded.narration, 'You slip by.');
    });

    test('a poisoned character\'s check has disadvantage, shown in play, '
        'in the prompt and when loaded (#571)', () async {
      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        userId,
        MechanicalState.validate({
          'conditions': ['poisoned'],
        }),
      );
      final provider = direct([asks(), narrates('You stumble.')]);

      final (events, _) = await play(provider, 'slip past the guard');

      final result = rolled(
        seed: checkSeed('turn-1'),
        advantage: AdvantageState.disadvantage,
      );
      const advantage = CheckAdvantage([
        AdvantageSource(AdvantageState.disadvantage, 'poisoned'),
      ]);
      final shown = describeCheck(result, advantage: advantage);
      expect(shown, contains('with disadvantage (poisoned)'));
      expect(events.first, TurnEvent.stateOutcome(shown));
      expect(
        messageText(messages(1).first),
        endsWith(checkResultInstruction(result, advantage: advantage)),
      );
      final turn = database.tables['turns']!.values.single;
      expect(turn['rules_results'], [result.json]);
      final payload = ((turn['outcomes'] as List).single as Map)['payload'];
      expect(payload['advantage'], AdvantageState.disadvantage);
      expect(payload['advantage_sources'], [
        {'state': 'disadvantage', 'reason': 'poisoned'},
      ]);
      expect((await provider.loadTurns(campaignId)).single.checks, [shown]);
    });

    test('plays on with no check when the model asks for none', () async {
      final provider = direct([noCheck, narrates('You wait.')]);

      final (events, trace) = await play(provider, 'wait');

      expect(events, [const TurnEvent.narration('You wait.')]);
      expect(trace.checkRolled, isFalse);
      expect(trace.checkDecisionUnreadable, isFalse);
      expect(
        [for (final message in messages(1)) message['role']],
        ['system', 'user'],
      );
      expect(messageText(messages(1).first), isNot(contains('[rules result]')));
      final turn = database.tables['turns']!.values.single;
      expect(turn.containsKey('rules_results'), isFalse);
      expect((await provider.loadTurns(campaignId)).single.checks, isEmpty);
    });

    test('plays on with no check when the answer cannot be read', () async {
      final provider = direct([
        'Roll for it! You rolled a 20.',
        narrates('You wait.'),
      ]);

      final (events, trace) = await play(provider, 'wait');

      expect(events, [const TurnEvent.narration('You wait.')]);
      expect(trace.checkRolled, isFalse);
      expect(trace.checkDecisionUnreadable, isTrue);
      expect(database.tables['turns'], hasLength(1));
    });

    test(
      'uses the scene, the last narration and the character\'s scores',
      () async {
        final provider = direct([
          noCheck,
          narrates('The guard yawns.'),
          asks(),
          narrates('You slip by.'),
        ]);
        await play(provider, 'watch the gate');
        await EngineStateStore(database).saveMechanicalState(
          campaignId,
          userId,
          MechanicalState.validate({
            'ability_scores': {
              'strength': 10,
              'dexterity': 18,
              'constitution': 10,
              'intelligence': 10,
              'wisdom': 10,
              'charisma': 10,
            },
          }),
        );

        final (events, _) = await play(
          provider,
          'slip past the guard',
          turnId: 'turn-2',
        );

        expect(
          messages(2)[1]['content'],
          'What just happened:\nThe guard yawns.',
        );
        final result = expected('turn-2', score: 18);
        expect(result.breakdown.abilityModifier, 4);
        expect(events.first, TurnEvent.stateOutcome(describeCheck(result)));
        expect(describeCheck(result), contains('ability +4'));
      },
    );

    test('a turn tried again rolls the same dice', () async {
      final provider = direct([
        asks(),
        // A reply that never closes cannot be read, so the turn fails.
        // (A refused proposal no longer fails a turn: #519.)
        '{"narration": "You slip by.", "proposals": [',
        asks(),
        narrates('You slip by.'),
      ]);
      final first = <TurnEvent>[];
      await expectLater(
        provider
            .stream(
              TurnTrace('r'),
              campaignId: campaignId,
              playerInput: 'slip past the guard',
              turnId: 'turn-1',
            )
            .forEach(first.add),
        throwsA(isA<TurnStreamException>()),
      );
      expect(database.tables['turns'] ?? const {}, isEmpty);

      final (events, _) = await play(provider, 'slip past the guard');

      expect(first.first, events.first);
      expect(
        events.first,
        TurnEvent.stateOutcome(describeCheck(expected('turn-1'))),
      );
      expect(database.tables['turns'], hasLength(1));
    });

    test('a 500 is retried once, then fails (#530)', () {
      fakeAsync((async) {
        final provider = direct([500, 500]);
        Object? failure;
        unawaited(
          play(
            provider,
            'slip past the guard',
          ).then<void>((_) {}, onError: (Object error) => failure = error),
        );
        async.flushMicrotasks();

        expect(requests, hasLength(1));
        async.elapse(DirectTurnProvider.transientRetryWait);
        async.flushMicrotasks();

        expect(
          failure,
          isA<TurnStreamException>().having(
            (error) => error.httpStatus,
            'httpStatus',
            500,
          ),
        );
        expect(requests, hasLength(2));
        expect(database.tables['turns'] ?? const {}, isEmpty);
      });
    });

    test('asks nothing when checks are off', () async {
      final provider = direct([narrates('You wait.')], checks: false);

      final (events, trace) = await play(provider, 'wait');

      expect(events, [const TurnEvent.narration('You wait.')]);
      expect(requests, hasLength(1));
      expect(trace.checkRolled, isFalse);
    });

    group('a check answer cut off at the output limit (#517)', () {
      /// The start of a check answer, as a 200-token limit can leave it.
      const partial = '{"check": {"kind": "skill", "abil';

      test(
        'the question asks for light reasoning, even with reasoning on',
        () async {
          await saveCampaignRows(
            database,
            campaignId,
            campaign: {
              'prompt_settings': {
                'model_settings': {'reasoning': true},
              },
            },
          );
          final provider = direct([noCheck, narrates('You wait.')]);

          await play(provider, 'wait');

          expect(requests, hasLength(2));
          expect(requests[0]['reasoning'], {'enabled': false});
          // The story follows the campaign's setting.
          expect(requests[1].containsKey('reasoning'), isFalse);
        },
      );

      test(
        'is asked again with more room, and a readable retry rolls',
        () async {
          final provider = direct([
            const Reply(partial, cutOff: true),
            asks(),
            narrates('You slip by.'),
          ]);

          final (events, trace) = await play(provider, 'slip past the guard');

          expect(requests, hasLength(3));
          expect(requests[0]['max_tokens'], checkDecisionOutputTokens);
          expect(requests[1]['max_tokens'], checkDecisionRetryOutputTokens);
          expect(
            checkDecisionRetryOutputTokens,
            greaterThan(checkDecisionOutputTokens),
          );
          // The same question, to the same model.
          expect(requests[1]['messages'], requests[0]['messages']);
          expect(requests[1]['model'], requests[0]['model']);
          expect(requests[1]['reasoning'], {'enabled': false});
          expect(events, [
            TurnEvent.stateOutcome(describeCheck(expected('turn-1'))),
            const TurnEvent.narration('You slip by.'),
          ]);
          expect(trace.checkCutOff, isTrue);
          expect(trace.checkRetried, isTrue);
          expect(trace.checkRolled, isTrue);
          expect(trace.checkDecisionUnreadable, isFalse);
        },
      );

      test(
        'a cut-off answer that can be read is used without a retry',
        () async {
          final provider = direct([
            Reply(asks(), cutOff: true),
            narrates('You slip by.'),
          ]);

          final (events, trace) = await play(provider, 'slip past the guard');

          expect(requests, hasLength(2));
          expect(
            events.first,
            TurnEvent.stateOutcome(describeCheck(expected('turn-1'))),
          );
          expect(trace.checkCutOff, isTrue);
          expect(trace.checkRetried, isFalse);
          expect(trace.checkRolled, isTrue);
        },
      );

      test('plays on with no check when the retry is cut off too', () async {
        final provider = direct([
          const Reply(partial, cutOff: true),
          const Reply(partial, cutOff: true),
          narrates('You wait.'),
        ]);

        final (events, trace) = await play(provider, 'wait');

        expect(requests, hasLength(3));
        expect(events, [const TurnEvent.narration('You wait.')]);
        expect(trace.checkCutOff, isTrue);
        expect(trace.checkRetried, isTrue);
        expect(trace.checkRolled, isFalse);
        expect(trace.checkDecisionUnreadable, isTrue);
        // The story is saved, with no check on it.
        final turn = database.tables['turns']!.values.single;
        expect(turn['narration'], 'You wait.');
        expect(turn.containsKey('rules_results'), isFalse);
      });

      test(
        'the roll from the retry is the roll from the first answer',
        () async {
          // The first try reads the answer at once, then the story fails
          // with an error that is not retried (#530).
          final provider = direct([
            asks(),
            400,
            const Reply(partial, cutOff: true),
            asks(),
            narrates('You slip by.'),
          ]);
          final first = <TurnEvent>[];
          await expectLater(
            provider
                .stream(
                  TurnTrace('r'),
                  campaignId: campaignId,
                  playerInput: 'slip past the guard',
                  turnId: 'turn-1',
                )
                .where((event) => event is! TurnPromptSent)
                .forEach(first.add),
            throwsA(isA<TurnStreamException>()),
          );

          // The same turn again, whose answer needs the retry.
          final (events, trace) = await play(provider, 'slip past the guard');

          expect(trace.checkRetried, isTrue);
          expect(events.first, first.first);
          expect(
            events.first,
            TurnEvent.stateOutcome(describeCheck(expected('turn-1'))),
          );
        },
      );

      test(
        "every check request's usage counts toward the session cost",
        () async {
          final provider = direct([
            const Reply(partial, cutOff: true, completionTokens: 200),
            Reply(asks(), completionTokens: 40),
            Reply(narrates('You slip by.'), completionTokens: 50),
          ]);

          final (events, _) = await play(provider, 'slip past the guard');

          final usage = events.whereType<TurnUsage>().toList();
          expect(
            [for (final used in usage) used.completionTokens],
            [200, 40, 50],
          );
          final cost = usage.fold(const SessionCost(), (sum, u) => sum.add(u));
          expect(cost.requests, 3);
          expect(cost.completionTokens, 290);
          expect(cost.cost, closeTo(0.003, 1e-9));
        },
      );

      test('the turn event records the cut-off and the retry', () async {
        Future<Map<String, Object?>> logged(List<Object> replies) async {
          final records = <DiagnosticRecord>[];
          await TurnStreamClient.withProvider(
                direct(replies),
                mode: ProviderMode.direct,
                logger: DiagnosticLogger(sink: records.add),
              )
              .streamTurnEvents(
                campaignId: campaignId,
                playerInput: 'slip past the guard',
              )
              .drain<void>();
          return records
              .map((record) => record.fields)
              .lastWhere((fields) => fields['event'] == 'turn_stream');
        }

        final retried = await logged([
          const Reply(partial, cutOff: true),
          asks(),
          narrates('You slip by.'),
        ]);
        expect(retried['check_cut_off'], isTrue);
        expect(retried['check_retried'], isTrue);
        expect(retried['check_rolled'], isTrue);

        final whole = await logged([noCheck, narrates('You wait.')]);
        expect(whole['check_cut_off'], isFalse);
        expect(whole['check_retried'], isFalse);
      });

      // A 5xx is sent again first (#530; see transient_retry_test).
      test('a 400 on the retry still fails the turn', () async {
        final provider = direct([const Reply(partial, cutOff: true), 400]);

        await expectLater(
          play(provider, 'slip past the guard'),
          throwsA(
            isA<TurnStreamException>().having(
              (error) => error.httpStatus,
              'httpStatus',
              400,
            ),
          ),
        );

        expect(requests, hasLength(2));
        expect(database.tables['turns'] ?? const {}, isEmpty);
      });
    });
  });

  group('conversation screen', () {
    const check = 'Dexterity (stealth) check: d20 12 = 12 against 15. Failure.';

    Future<void> open(WidgetTester tester, FakeTurnProvider provider) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows a check between the action and its narration', (
      tester,
    ) async {
      await open(
        tester,
        FakeTurnProvider(
          turns: [
            const TurnRecord(
              id: 't1',
              playerInput: 'slip past the guard',
              narration: 'The guard spots you.',
              checks: [check],
            ),
            const TurnRecord(
              id: 't2',
              playerInput: 'run',
              narration: 'You run.',
            ),
          ],
        ),
      );

      expect(find.text(check), findsOneWidget);
      expect(find.byIcon(Icons.casino_outlined), findsOneWidget);
      final action = tester.getTopLeft(find.text('slip past the guard')).dy;
      final shown = tester.getTopLeft(find.text(check)).dy;
      final narration = tester.getTopLeft(find.text('The guard spots you.')).dy;
      expect(action, lessThan(shown));
      expect(shown, lessThan(narration));
    });

    test('a stored result that cannot be read is not shown', () {
      final result = rolled();
      final record = TurnRecord.fromJson({
        'id': 't1',
        'player_input': 'slip',
        'narration': 'Done.',
        'rules_results': [
          result.json,
          'damaged',
          {'check_kind': 'luck'},
        ],
      });

      expect(record.checks, [describeCheck(result)]);
      expect(
        TurnRecord.fromJson({'id': 't', 'rules_results': 'x'}).checks,
        isEmpty,
      );
      expect(record.toJson().containsKey('checks'), isFalse);
    });
  });
}
