// The fifth edition sheet builder's rules, without widgets (#406).
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/characters/character_sheet_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart';

void main() {
  final rules = loadSrdRules();

  CharacterSheetBuilder builder({CharacterSheet? initial}) =>
      CharacterSheetBuilder(
        rules: rules,
        initial: initial,
        seed: () => 406,
        now: () => '2026-12-10T12:00:00Z',
      );

  /// A complete level 1 human fighter, soldier, built step by step.
  CharacterSheetBuilder fighter() {
    final b = builder()
      ..setClass('fighter')
      ..setSpecies('human')
      ..setBackground('soldier')
      ..setBackgroundBonuses({'strength': 2, 'constitution': 1})
      ..toggleSkill('perception')
      ..toggleSkill('survival')
      ..setSkillfulSkill('stealth');
    return b;
  }

  test('defaults: first class, species and background, standard array', () {
    final b = builder();
    final sheet = b.sheet;
    expect(sheet.classKey, rules.classes.first.key);
    expect(sheet.species, rules.species.first.key);
    expect(sheet.background, rules.backgrounds.first.key);
    expect(sheet.level, 1);
    expect(sheet.abilityMethod, AbilityMethod.standardArray);
    // Barbarian's primary ability is Strength: it gets the 15.
    expect(sheet.baseScores['strength'], 15);
    expect(sheet.savingThrowProficiencies, ['strength', 'constitution']);
  });

  test('a card without a sheet seeds level, scores and other data', () {
    final b = CharacterSheetBuilder(
      rules: rules,
      existing: MechanicalState.validate({
        'level': 4,
        'ability_scores': scores([12, 13, 14, 15, 16, 17]),
        'proficiencies': ['Lute'],
        'inventory': ['rope'],
      }),
    );
    expect(b.sheet.level, 4);
    expect(b.sheet.subclass, isNotNull);
    expect(b.sheet.abilityMethod, AbilityMethod.manual);
    expect(b.sheet.baseScores['charisma'], 17);
    expect(b.sheet.otherProficiencies, ['Lute']);
    expect(b.sheet.equipment.single.name, 'rope');
  });

  test('a valid level 1 fighter is complete', () {
    final b = fighter();
    expect(b.problems, isEmpty);
    expect(b.isComplete, isTrue);
    expect(checkSheet(CharacterSheet.validate(b.sheet.json), rules), isEmpty);
  });

  test('changing class resets skills, spells and the equipment option', () {
    final b = builder()
      ..setClass('wizard')
      ..toggleSkill('arcana')
      ..chooseClassEquipment('A')
      ..toggleSpell('fire-bolt');
    expect(b.sheet.spells, hasLength(1));
    expect(b.sheet.equipment, isNotEmpty);
    b.setClass('fighter');
    expect(b.classSkills, isEmpty);
    expect(b.sheet.spells, isEmpty);
    expect(b.sheet.classEquipment, isNull);
    expect(b.sheet.equipment, isEmpty);
    expect(b.sheet.gold, 0);
    expect(b.sheet.savingThrowProficiencies, ['strength', 'constitution']);
  });

  test('the subclass comes at level 3 and goes below it', () {
    final b = builder()..setClass('wizard');
    expect(b.sheet.subclass, isNull);
    b.setLevel(3);
    expect(b.sheet.subclass, 'evoker');
    b.setLevel(2);
    expect(b.sheet.subclass, isNull);
  });

  test('point buy refuses steps over the budget', () {
    final b = builder()..setMethod(AbilityMethod.pointBuy);
    expect(b.sheet.baseScores.values.toSet(), {8});
    expect(b.pointsLeft, 27);
    for (final a in ['strength', 'dexterity', 'constitution']) {
      for (var v = 9; v <= 15; v++) {
        expect(b.setPointBuyScore(a, v), isTrue);
      }
    }
    expect(b.pointsLeft, 0);
    expect(b.setPointBuyScore('wisdom', 9), isFalse);
    expect(b.setPointBuyScore('strength', 16), isFalse);
    expect(b.sheet.baseScores['wisdom'], 8);
  });

  test('standard array assignment swaps values', () {
    final b = builder();
    final before = b.sheet.baseScores;
    final holder = before.entries.firstWhere((e) => e.value == 8).key;
    b.assignScore('strength', 8);
    expect(b.sheet.baseScores['strength'], 8);
    expect(b.sheet.baseScores[holder], before['strength']);
    final values = b.sheet.baseScores.values.toList()..sort();
    expect(values, [8, 10, 12, 13, 14, 15]);
  });

  test('rolling with a fixed seed gives known sets, and swaps keep them', () {
    final b = builder()..setMethod(AbilityMethod.rolled);
    final expected = rollAbilitySets(PyRandom(406));
    expect(b.sheet.rolledSets, expected);
    for (var i = 0; i < 6; i++) {
      expect(b.sheet.baseScores[abilityKeys[i]], keepHighestThree(expected[i]));
    }
    final charisma = b.sheet.baseScores['charisma']!;
    if (b.sheet.baseScores['strength'] != charisma) {
      b.assignScore('strength', charisma);
      expect(b.sheet.rolledSets.first, expected.last);
    }
    expect(
      checkSheet(
        CharacterSheet.validate(b.sheet.json),
        rules,
      ).where((p) => p.contains('highest three')),
      isEmpty,
    );
  });

  test('background bonus shapes are checked', () {
    final b = fighter()..setBackgroundBonuses({'strength': 2});
    expect(b.problems.single, contains('+2 and +1'));
    b.setBackgroundBonuses({'strength': 1, 'dexterity': 1, 'constitution': 1});
    expect(b.problems, isEmpty);
    b.setBackground('sage');
    expect(b.sheet.backgroundBonuses, isEmpty);
  });

  test('equipment option A fills items, equips armor, and changes AC', () {
    final b = fighter();
    // DEX 14 (+2) unarmored.
    expect(b.stats!.armorClass, 12);
    b.chooseClassEquipment('A');
    final items = b.sheet.equipment;
    expect(items.first.name, 'Chain Mail');
    expect(items.first.equipped, isTrue);
    expect(b.sheet.gold, 4);
    expect(b.stats!.armorClass, 16);
    b.addItem('shield');
    b.toggleEquipped(b.sheet.equipment.length - 1);
    expect(b.stats!.armorClass, 18);
    b.chooseClassEquipment('C');
    // The shield the player added stays; the option's items go.
    expect(b.sheet.equipment.single.name, 'Shield');
    expect(b.sheet.gold, 155);
    b.chooseBackgroundEquipment('B');
    expect(b.sheet.gold, 205);
  });

  test('spell limits: cantrips, prepared spells and slot level', () {
    final b = builder()..setClass('wizard');
    final cantrips = [for (final s in b.availableSpells(0)) s.key];
    for (final k in cantrips.take(4)) {
      b.toggleSpell(k);
    }
    expect(b.cantripsLeft, 0);
    expect(b.sheet.spells, hasLength(3));
    expect(b.availableSpells(2), isEmpty);
    b.toggleSpell('fireball');
    expect(b.hasSpell('fireball'), isFalse);
    b.toggleSpell('cure-wounds');
    expect(b.hasSpell('cure-wounds'), isFalse);
    b.toggleSpell('magic-missile');
    expect(b.preparedLeft, 3);
    b.setLevel(11);
    expect(b.availableSpells(6), isNotEmpty);
    expect(b.availableSpells(7), isEmpty);
    b.toggleSpell('fireball');
    expect(b.hasSpell('fireball'), isTrue);
    b.setLevel(1);
    expect(b.hasSpell('fireball'), isFalse);
    expect(b.hasSpell('magic-missile'), isTrue);
  });

  test('Elf Keen Senses and Human Skillful', () {
    final b = builder()
      ..setClass('wizard')
      ..setSpecies('elf')
      ..setBackground('sage');
    expect(b.hasSpeciesSkill, isTrue);
    b.setKeenSenses('stealth');
    expect(b.speciesSkill, isNull);
    b.setKeenSenses('perception');
    expect(b.sheet.skillProficiencies, contains('perception'));
    b.setSpecies('dwarf');
    expect(b.speciesSkill, isNull);
    expect(b.sheet.skillProficiencies, isNot(contains('perception')));
  });

  test('overrides append history', () {
    final b = fighter();
    b.override('armor_class', 15, reason: 'bracers');
    expect(b.stats!.armorClass, 15);
    expect(b.sheet.overrideHistory.single.reason, 'bracers');
    b.override('skills.stealth', 9);
    expect(b.sheet.overrideHistory, hasLength(2));
    b.override('armor_class', null);
    expect(b.sheet.overrides.keys, ['skills.stealth']);
    expect(b.sheet.overrideHistory, hasLength(3));
  });

  test('an initial sheet is edited, keeping its choices', () {
    final initial = CharacterSheet.validate(fighter().sheet.json);
    final b = builder(initial: initial);
    expect(b.classSkills, {'perception', 'survival'});
    expect(b.speciesSkill, 'stealth');
    expect(b.problems, isEmpty);
  });

  test('isDirty: a change counts, an untouched sheet does not (#537)', () {
    final fresh = builder();
    expect(fresh.isDirty, isFalse);
    fresh.setClass('fighter');
    expect(fresh.isDirty, isTrue);

    final reopened = builder(
      initial: CharacterSheet.validate(fighter().sheet.json),
    );
    expect(reopened.isDirty, isFalse);
    reopened.setSpecies('elf');
    expect(reopened.isDirty, isTrue);
    reopened.setSpecies('human');
    reopened.setSkillfulSkill('stealth');
    expect(reopened.isDirty, isFalse);
  });
}
