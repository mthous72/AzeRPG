import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/characters/character_sheet_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final rules = SrdRules.fromJson(
    jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  CharacterSheetBuilder fighter({int level = 4}) {
    final builder = CharacterSheetBuilder(rules: rules);
    builder.setClass('fighter');
    builder.setLevel(level);
    builder.completeSheet();
    return builder;
  }

  /// A level 4 fighter with the two points unspent.
  CharacterSheetBuilder undecided() {
    final builder = fighter();
    for (final ability in builder.improvements.keys.toList()) {
      builder.setImprovement(ability, 0);
    }
    return builder;
  }

  test('unspent points are still to choose', () {
    final builder = undecided();
    expect(builder.improvementPointsLeft, 2);
    expect(builder.unspent, hasLength(1));
    expect(builder.problems, isEmpty);
  });

  test('a feat takes the place of two points', () {
    final builder = undecided();
    expect(builder.addFeat('alert'), isTrue);
    expect(builder.improvementPointsLeft, 0);
    expect(builder.unspent, isEmpty);
    expect(builder.featChoices, isEmpty);
    expect(builder.problems, isEmpty);
    builder.removeFeat(0);
    expect(builder.improvementPointsLeft, 2);
    expect(builder.sheet.json.containsKey('feats'), isFalse);
  });

  test('Alert adds the proficiency bonus to initiative', () {
    final builder = undecided();
    final before = builder.stats!.initiative;
    builder.addFeat('alert');
    final stats = builder.stats!;
    expect(stats.initiative, before + stats.proficiencyBonus);
    expect(stats.features, contains('Feat: Alert'));
  });

  test('Grappler raises the ability picked', () {
    final builder = undecided();
    final before = finalScores(builder.sheet)['strength']!;
    expect(builder.addFeat('grappler'), isTrue);
    expect(builder.unspent, hasLength(1));
    builder.setFeatAbility(0, 'strength');
    expect(finalScores(builder.sheet)['strength'], before + 1);
    expect(builder.unspent, isEmpty);
  });

  test('Skilled gives three skills', () {
    final builder = undecided();
    builder.addFeat('skilled');
    final free = [
      for (final skill in rules.skills)
        if (!builder.sheet.allSkills.contains(skill.key)) skill.key,
    ];
    for (final key in free.take(4)) {
      builder.toggleFeatSkill(0, key);
    }
    expect(builder.feats.single.skills, free.take(3));
    expect(builder.sheet.allSkills, containsAll(free.take(3)));
    expect(builder.problems, isEmpty);
    expect(builder.unspent, isEmpty);
  });

  test('Skilled takes a tool in place of a skill', () {
    final builder = undecided()..addFeat('skilled');
    final tool = rules.items.firstWhere((item) => item.key == 'disguise-kit');
    builder.toggleFeatTool(0, tool.key);
    expect(builder.feats.single.tools, [tool.key]);
    expect(toolProficiencies(builder.sheet, rules), contains(tool.name));
    expect(builder.unspent.single, contains('2 more skills or tools'));
    expect(builder.problems, isEmpty);
  });

  test('more feats than the levels give is a problem', () {
    final builder = undecided()..addFeat('alert');
    builder.setLevel(3);
    expect(builder.problems, isNotEmpty);
  });

  test('a level-up can roll the hit die, once', () {
    final builder = fighter(level: 3)..startLevelUp();
    final average = builder.stats!.hitPointsMaximum;
    builder.rollHitDie();
    final roll = builder.levelUpRoll!;
    expect(roll, inInclusiveRange(1, 10));
    expect(builder.stats!.hitPointsMaximum, average - 6 + roll);
    builder.rollHitDie();
    expect(builder.levelUpRoll, roll);
    final again = fighter(level: 3)..startLevelUp();
    again.rollHitDie();
    expect(again.levelUpRoll, roll);
    builder.setLevel(3);
    expect(builder.sheet.json.containsKey('hit_rolls'), isFalse);
  });

  test('a sheet with a feat reads back', () {
    final builder = undecided()..addFeat('savage-attacker');
    final read = CharacterSheet.validate(
      jsonDecode(jsonEncode(builder.sheet.json)),
    );
    expect(hasFeat(read, 'savage-attacker', rules), isTrue);
  });
}
