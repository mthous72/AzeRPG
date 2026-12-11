// What a fifth edition character sheet derives (#406). Each expected value
// is worked out by hand from the SRD 5.2.1 rules in the comments.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'srd_support.dart';

void main() {
  final rules = loadSrdRules();

  test('level 1 human fighter, standard array, chain mail and shield', () {
    // STR 15+2=17 (+3), DEX 13 (+1), CON 14+1=15 (+2).
    final stats = deriveSheet(
        sheet(equipment: [
          item('chain-mail', 'Chain Mail', equipped: true),
          item('shield', 'Shield', equipped: true),
          item('javelin', 'Javelin', quantity: 8),
        ], gold: 4),
        rules);
    expect(stats.abilityScores.strength, 17);
    expect(stats.proficiencyBonus, 2);
    // Chain mail 16, no Dexterity, + shield 2.
    expect(stats.armorClass, 18);
    // d10 maximum + CON +2.
    expect(stats.hitPointsMaximum, 12);
    expect(stats.hitDice, '1d10');
    expect(stats.speed, 30);
    expect(stats.initiative, 1);
    // STR and CON proficient: +3+2 and +2+2; DEX not: +1.
    expect(stats.savingThrows['strength'], 5);
    expect(stats.savingThrows['constitution'], 4);
    expect(stats.savingThrows['dexterity'], 1);
    expect(stats.skills['athletics'], 5);
    expect(stats.skills['stealth'], 3);
    expect(stats.skills['arcana'], 0);
    expect(stats.spellSaveDc, isNull);
    expect(stats.spellSlots.every((s) => s == 0), isTrue);
    expect(stats.inventory, ['Chain Mail', 'Shield', 'Javelin (x8)', '4 GP']);
    expect(stats.proficiencies, contains('Simple and Martial weapons'));
    expect(stats.proficiencies, contains('Choose one kind of Gaming Set'));
    expect(stats.features, contains('Origin feat: Savage Attacker'));
    expect(stats.levelFeatures.map((f) => f.name), contains('Second Wind'));
    expect(stats.derived['armor_class'], 18);
  });

  test('level 1 elf wizard with INT 17', () {
    // INT 15 + 2 (sage) = 17 (+3); DC 8+2+3 = 13; attack 2+3 = +5.
    final stats = deriveSheet(
        sheet(
          cls: 'wizard',
          species: 'elf',
          background: 'sage',
          base: [8, 13, 14, 15, 12, 10],
          bonuses: {'intelligence': 2, 'wisdom': 1},
          skills: [
            'arcana',
            'history',
            'investigation',
            'medicine',
            'perception'
          ],
        ),
        rules);
    expect(stats.abilityScores.intelligence, 17);
    expect(stats.spellSaveDc, 13);
    expect(stats.spellAttackBonus, 5);
    expect(stats.spellSlots, [2, 0, 0, 0, 0, 0, 0, 0, 0]);
    // d6 + CON +2; unarmored 10 + DEX +1.
    expect(stats.hitPointsMaximum, 8);
    expect(stats.armorClass, 11);
    expect(stats.features, contains('Keen Senses'));
  });

  test('level 5 dwarf cleric', () {
    // CON 14 (+2): 8+2 at level 1, then 4 levels of 5+2 = 28; 38 in all,
    // + 5 for Dwarven Toughness = 43.
    final stats = deriveSheet(
        sheet(
          cls: 'cleric',
          subclass: 'life-domain',
          level: 5,
          species: 'dwarf',
          background: 'acolyte',
          method: AbilityMethod.manual,
          base: [10, 10, 14, 10, 16, 10],
          bonuses: {'intelligence': 1, 'wisdom': 1, 'charisma': 1},
          skills: ['insight', 'religion', 'history', 'medicine'],
        ),
        rules);
    expect(stats.hitPointsMaximum, 43);
    expect(stats.hitDice, '5d8');
    expect(stats.proficiencyBonus, 3);
    expect(stats.spellSlots, [4, 3, 2, 0, 0, 0, 0, 0, 0]);
    // WIS 17 (+3): DC 8+3+3 = 14.
    expect(stats.spellSaveDc, 14);
    expect(stats.levelFeatures.map((f) => f.name),
        containsAll(['Disciple of Life']));
  });

  test('level 20 warlock has slots of level 5 only', () {
    final stats = deriveSheet(
        sheet(
          cls: 'warlock',
          subclass: 'fiend-patron',
          level: 20,
          background: 'sage',
          base: [8, 13, 14, 12, 10, 15],
          bonuses: {'constitution': 1, 'intelligence': 1, 'wisdom': 1},
          skills: ['arcana', 'history', 'deception', 'nature', 'stealth'],
        ),
        rules);
    expect(stats.spellSlots, [0, 0, 0, 0, 4, 0, 0, 0, 0]);
    expect(stats.proficiencyBonus, 6);
  });

  group('unarmored defense', () {
    test('barbarian adds CON and allows a shield', () {
      // DEX 14 (+2), CON 16 (+3): 15; with a shield 17.
      CharacterSheet barbarian(bool shield) => sheet(
            cls: 'barbarian',
            method: AbilityMethod.manual,
            base: [15, 14, 16, 8, 10, 10],
            bonuses: {'strength': 1, 'dexterity': 1, 'constitution': 1},
            equipment: [if (shield) item('shield', 'Shield', equipped: true)],
          );
      // Background bonuses take DEX to 15 (+2) and CON to 17 (+3).
      expect(deriveSheet(barbarian(false), rules).armorClass, 15);
      expect(deriveSheet(barbarian(true), rules).armorClass, 17);
    });

    test('monk adds WIS only without a shield', () {
      // DEX 16 (+3), WIS 16 (+3): 16; with a shield 10+3+2 = 15.
      CharacterSheet monk(bool shield) => sheet(
            cls: 'monk',
            method: AbilityMethod.manual,
            base: [10, 16, 12, 10, 16, 8],
            bonuses: {'strength': 2, 'constitution': 1},
            equipment: [if (shield) item('shield', 'Shield', equipped: true)],
          );
      expect(deriveSheet(monk(false), rules).armorClass, 16);
      expect(deriveSheet(monk(true), rules).armorClass, 15);
    });

    test('armor replaces unarmored defense, with its Dexterity cap', () {
      // Barbarian in a breastplate: 14 + DEX +2 (cap 2) = 16, no CON.
      final stats = deriveSheet(
          sheet(
            cls: 'barbarian',
            method: AbilityMethod.manual,
            base: [15, 18, 16, 8, 10, 10],
            bonuses: {'strength': 2, 'constitution': 1},
            equipment: [item('breastplate', 'Breastplate', equipped: true)],
          ),
          rules);
      expect(stats.armorClass, 16);
    });

    test('Draconic Sorcery from level 3, not at level 2', () {
      // DEX 14 (+2), CON 12 (+1), CHA 16 (+3).
      CharacterSheet sorcerer(int level) => sheet(
            cls: 'sorcerer',
            subclass: level >= 3 ? 'draconic-sorcery' : null,
            level: level,
            method: AbilityMethod.manual,
            base: [8, 14, 12, 10, 10, 16],
            bonuses: {'strength': 2, 'constitution': 1},
          );
      final two = deriveSheet(sorcerer(2), rules);
      // CON 13 (+1). Level 2: 6+1 + 4+1 = 12. AC 10+2.
      expect(two.hitPointsMaximum, 12);
      expect(two.armorClass, 12);
      final three = deriveSheet(sorcerer(3), rules);
      // Level 3: 12 + 4+1 = 17, + 3 Draconic Resilience = 20. AC 10+2+3.
      expect(three.hitPointsMaximum, 20);
      expect(three.armorClass, 15);
    });
  });

  test('an override replaces the typed value and keeps the derived one', () {
    final stats = deriveSheet(
        sheet(overrides: {
          'armor_class': 20,
          'skills.stealth': 7,
          'saving_throws.dexterity': 4,
        }),
        rules);
    expect(stats.armorClass, 20);
    expect(stats.derived['armor_class'], 11);
    expect(stats.skills['stealth'], 7);
    expect(stats.derived['skills.stealth'], 3);
    expect(stats.savingThrows['dexterity'], 4);
    expect(stats.derived['saving_throws.dexterity'], 1);
  });

  test('hit points are at least 1 per level', () {
    expect(hitPointsFor(6, 3, -5), 3);
    expect(hitPointsFor(10, 1, 2), 12);
  });

  group('sheetMechanical', () {
    final existing = <String, dynamic>{
      'conditions': ['poisoned'],
      'languages': ['Common', 'Dwarvish'],
      'hit_points_current': 50,
      'resources': {'gold': 5, 'spell_slots_4': 1, 'inspiration': 1},
      'audit_history': [
        {
          'change_type': 'damage',
          'amount': 3,
          'previous_value': 10,
          'resulting_value': 7,
          'source': 'turn',
          'reason': 'a fall',
          'created_at': '2026-01-01T00:00:00Z',
        }
      ],
    };

    test('keeps what the sheet does not own and passes validation', () {
      final stats = deriveSheet(
          sheet(
            cls: 'wizard',
            species: 'elf',
            background: 'sage',
            base: [8, 13, 14, 15, 12, 10],
            bonuses: {'intelligence': 2, 'wisdom': 1},
            skills: [
              'arcana',
              'history',
              'investigation',
              'medicine',
              'perception'
            ],
          ),
          rules);
      final mechanical = sheetMechanical(stats, existing);
      expect(mechanical['conditions'], ['poisoned']);
      expect(mechanical['languages'], ['Common', 'Dwarvish']);
      expect(mechanical['audit_history'], existing['audit_history']);
      // Stale slot keys go; other resources stay.
      expect(mechanical['resources'],
          {'gold': 5, 'inspiration': 1, 'spell_slots_1': 2});
      // Current HP above the new maximum is clamped.
      expect(mechanical['hit_points_maximum'], 8);
      expect(mechanical['hit_points_current'], 8);
      expect(mechanical['level'], 1);
      expect(mechanical['proficiency_bonus'], 2);
      expect(mechanical['hit_dice'], '1d6');
      expect((mechanical['skills'] as Map)['arcana'], 5);
      final state = MechanicalState.validate(mechanical);
      expect(state.abilityScores?.intelligence, 17);
    });

    test('keeps a current HP within the maximum, fills a missing one', () {
      final stats = deriveSheet(sheet(), rules);
      expect(
          sheetMechanical(
              stats, {'hit_points_current': 5})['hit_points_current'],
          5);
      expect(sheetMechanical(stats, {})['hit_points_current'], 12);
      MechanicalState.validate(sheetMechanical(stats, {}));
    });
  });
}
