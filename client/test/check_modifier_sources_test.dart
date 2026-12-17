// Every part of a check's total is listed with its source (#879).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

CheckDecision decide({
  String kind = 'skill',
  String ability = 'dexterity',
  String? skill = 'stealth',
}) => parseCheckDecision(
  jsonEncode({
    'check': {
      'kind': kind,
      'ability': ability,
      'skill': skill,
      'difficulty': 'moderate',
      'reason': 'The guard is watching.',
    },
  }),
).decision!;

/// A rogue with DEX 14 who is proficient in Stealth, with [overrides].
CheckStats rogue({
  Map<String, int> overrides = const {},
  List<String> conditions = const [],
}) {
  final sheet = CharacterSheet.validate(
    srd.sheetJson(
      cls: 'rogue',
      background: 'criminal',
      base: const [10, 12, 13, 15, 8, 14],
      bonuses: const {'dexterity': 2, 'intelligence': 1},
      skills: const ['stealth', 'sleight-of-hand', 'acrobatics', 'deception'],
      overrides: overrides,
    ),
  );
  final derived = deriveSheet(sheet, srd.loadSrdRules());
  return CheckStats.of(
    MechanicalState.validate({
      ...sheetMechanical(derived, const {}),
      'conditions': conditions,
    }),
    sheet: sheet,
  );
}

String shown(
  CheckStats stats, {
  CheckDecision? decision,
  EngineRules rules = EngineRules.standard,
}) {
  final asked = decision ?? decide();
  final request = checkRequest(asked, stats: stats, rules: rules, seed: 3);
  final result = const NarrativeCheckEngine().resolve(request);
  final advantage = checkAdvantageOf(asked, stats: stats, rules: rules);
  return describeCheck(result, advantage: advantage);
}

void main() {
  group('a check lists each part of its total with its source', () {
    test('a plain check has the ability and proficiency, nothing lumped', () {
      final text = shown(rogue());
      expect(text, contains('ability +2'));
      expect(text, contains('proficiency +2'));
      expect(text, isNot(contains('other')));
      expect(text, isNot(contains('override')));
      expect(checkAdvantageOf(decide(), stats: rogue()).adjustments, isEmpty);
    });

    test('an override of the total is named as the sheet\'s', () {
      final stats = rogue(overrides: {'skills.stealth': 7});
      final effects = checkAdvantageOf(decide(), stats: stats);
      expect(effects.adjustments.single.reason, 'sheet override');
      expect(effects.adjustments.single.amount, 3);
      final text = shown(stats);
      expect(text, contains('ability +2, proficiency +2, sheet override +3'));
      expect(text, isNot(contains('other')));
      // A save is overridden by its own name.
      final save = decide(kind: 'saving_throw', skill: null);
      expect(
        checkAdvantageOf(
          save,
          stats: rogue(overrides: {'saving_throws.dexterity': 9}),
        ).adjustments.single.reason,
        'sheet override',
      );
    });

    test('exhaustion is listed on its own beside an override', () {
      final stats = rogue(
        overrides: {'skills.stealth': 7},
        conditions: ['exhaustion 2'],
      );
      final effects = checkAdvantageOf(decide(), stats: stats);
      expect(effects.penalties.single.amount, -4);
      expect(effects.adjustments.single.amount, 3);
      final request = checkRequest(decide(), stats: stats);
      expect(request.otherModifier, 3 - 4);
      expect(shown(stats), contains('sheet override +3, exhaustion 2: -4'));
    });

    test('a house rule is named, and the modifiers stay as they were', () {
      final stats = rogue(overrides: {'skills.stealth': 7});
      const rules = EngineRules(dcAdjustment: 2);
      final text = shown(stats, rules: rules);
      expect(text, contains('sheet override +3'));
      expect(text, contains('House rule: DC +2.'));
      final off = shown(
        rogue(conditions: ['exhaustion 2']),
        rules: const EngineRules(exhaustionPenalty: false),
      );
      expect(off, isNot(contains('exhaustion 2: -4')));
      expect(off, contains('House rule: no exhaustion penalty.'));
    });

    test('a skill total on a card with no sheet is a skill bonus', () {
      final stats = CheckStats.of(
        MechanicalState.validate({
          'ability_scores': srd.scores([10, 14, 10, 10, 10, 10]),
          'skills': {'stealth': 5},
        }),
      );
      final effects = checkAdvantageOf(decide(), stats: stats);
      expect(effects.adjustments.single.reason, 'skill bonus');
      expect(effects.adjustments.single.amount, 3);
      expect(shown(stats), contains('skill bonus +3'));
    });

    test('the parts add up to the total', () {
      final stats = rogue(
        overrides: {'skills.stealth': 7},
        conditions: ['exhaustion 1'],
      );
      final request = checkRequest(decide(), stats: stats, seed: 5);
      final roll = const NarrativeCheckEngine().resolve(request).breakdown;
      final effects = checkAdvantageOf(decide(), stats: stats);
      expect(
        roll.selectedRoll +
            roll.abilityModifier +
            roll.proficiencyBonus +
            effects.adjustmentTotal +
            effects.penaltyTotal,
        roll.total,
      );
    });
  });

  group('the stored outcome', () {
    test('keeps the labelled list next to the advantage sources', () {
      final effects = checkAdvantageOf(
        decide(),
        stats: rogue(
          overrides: {'skills.stealth': 7},
          conditions: ['poisoned', 'exhaustion 1'],
        ),
      );
      final json = effects.json;
      expect(json['advantage_sources'], isNotEmpty);
      expect(json['modifier_sources'], [
        {'reason': 'sheet override', 'amount': 3},
      ]);
      final back = CheckAdvantage.fromJson(json);
      expect(back.adjustments.single.reason, 'sheet override');
      expect(back.adjustments.single.amount, 3);
      expect(back.penalties.single.amount, -2);
    });

    test('an old stored turn reads as it did, and bad entries are dropped', () {
      final old = CheckAdvantage.fromJson({
        'advantage': 'normal',
        'advantage_sources': <Object?>[],
      });
      expect(old.adjustments, isEmpty);
      expect(old.json.containsKey('modifier_sources'), isFalse);
      final bad = CheckAdvantage.fromJson({
        'modifier_sources': [
          {'reason': ' ', 'amount': 2},
          {'reason': 'x', 'amount': 0},
          {'reason': 'x', 'amount': 'many'},
          {'reason': 'x', 'amount': 1000},
          'x',
          {'reason': 'sheet override', 'amount': 2},
        ],
      });
      expect(bad.adjustments.single.reason, 'sheet override');
    });
  });
}
