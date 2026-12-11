// The fifth edition character sheet model and its checks against the SRD
// 5.2.1 rules (#406, ADR-012).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'srd_support.dart';

void main() {
  final rules = loadSrdRules();

  group('CharacterSheet schema', () {
    test('a valid sheet round-trips', () {
      final first = sheet();
      final again = CharacterSheet.validate(first.toJson());
      expect(again.toJson(), first.toJson());
      expect(first.classKey, 'fighter');
      expect(first.schemaVersion, 1);
      expect(first.overrideHistory, isEmpty);
    });

    test('requires the core choices', () {
      for (final field in [
        'ruleset',
        'class',
        'level',
        'species',
        'background',
        'ability_method',
        'base_scores',
      ]) {
        final json = sheetJson()..remove(field);
        expect(() => CharacterSheet.validate(json),
            throwsA(isA<ValidationError>()),
            reason: field);
      }
    });

    test('checks enum values', () {
      expect(
          () => CharacterSheet.validate(
              {...sheetJson(), 'ability_method': 'dice'}),
          throwsA(isA<ValidationError>()));
      expect(() => CharacterSheet.validate({...sheetJson(), 'ruleset': '5e'}),
          throwsA(isA<ValidationError>()));
    });

    test('a subclass comes at level 3 and not before', () {
      expect(() => sheet(level: 3), throwsA(isA<ValidationError>()));
      expect(() => sheet(level: 2, subclass: 'champion'),
          throwsA(isA<ValidationError>()));
      expect(sheet(level: 3, subclass: 'champion').subclass, 'champion');
      expect(sheet(level: 2).subclass, isNull);
    });

    test('override keys must name overridable values', () {
      for (final good in [
        'armor_class',
        'hit_points_maximum',
        'speed',
        'spell_save_dc',
        'spell_attack_bonus',
        'saving_throws.dexterity',
        'skills.sleight-of-hand',
      ]) {
        expect(sheet(overrides: {good: 3}).overrides, {good: 3});
      }
      for (final bad in ['level', 'saving_throws.luck', 'skills.', 'hp']) {
        expect(
            () => sheet(overrides: {bad: 3}), throwsA(isA<ValidationError>()),
            reason: bad);
      }
    });
  });

  group('characterSheetOf', () {
    test('reads a valid sheet', () {
      final read = characterSheetOf({
        'name': 'Ada',
        'extensions': {characterSheetKey: sheetJson()},
      });
      expect(read?.classKey, 'fighter');
    });

    test('is null for a missing, non-map or invalid sheet', () {
      expect(characterSheetOf(null), isNull);
      expect(characterSheetOf({'name': 'Ada'}), isNull);
      expect(characterSheetOf({'extensions': {}}), isNull);
      expect(characterSheetOf({'extensions': 'x'}), isNull);
      expect(
          characterSheetOf({
            'extensions': {characterSheetKey: 'a sheet'}
          }),
          isNull);
      expect(
          characterSheetOf({
            'extensions': {
              characterSheetKey: {'class': 5}
            }
          }),
          isNull);
    });
  });

  group('checkSheet', () {
    test('a complete fighter has no problems', () {
      expect(checkSheet(sheet(), rules), isEmpty);
    });

    test('unknown class, species and background', () {
      final problems = checkSheet(
          sheet(cls: 'pirate', species: 'robot', background: 'chef'), rules);
      expect(problems.join(' '), contains('Unknown class'));
      expect(problems.join(' '), contains('Unknown species'));
      expect(problems.join(' '), contains('Unknown background'));
    });

    test('point buy budget and range', () {
      // 15, 15, 15 cost 9 each: 27 points.
      expect(
          checkSheet(
              sheet(
                  method: AbilityMethod.pointBuy, base: [15, 15, 15, 8, 8, 8]),
              rules),
          isEmpty);
      expect(
          checkSheet(
                  sheet(
                      method: AbilityMethod.pointBuy,
                      base: [15, 15, 15, 9, 8, 8]),
                  rules)
              .single,
          contains('at most 27 points'));
      expect(
          checkSheet(
                  sheet(
                      method: AbilityMethod.pointBuy,
                      base: [16, 8, 8, 8, 8, 8]),
                  rules)
              .single,
          contains('8 to 15'));
    });

    test('the standard array is used once each', () {
      expect(checkSheet(sheet(base: [15, 15, 13, 12, 10, 8]), rules).single,
          contains('standard array'));
    });

    test('rolled scores agree with their dice', () {
      final sets = [
        [6, 6, 6, 1],
        [5, 5, 5, 5],
        [4, 4, 4, 4],
        [3, 3, 3, 3],
        [2, 2, 2, 2],
        [6, 5, 4, 3],
      ];
      expect(
          checkSheet(
              sheet(
                  method: AbilityMethod.rolled,
                  rolledSets: sets,
                  base: [18, 15, 12, 9, 6, 15]),
              rules),
          isEmpty);
      expect(
          checkSheet(
                  sheet(
                      method: AbilityMethod.rolled,
                      rolledSets: sets,
                      base: [18, 15, 12, 9, 6, 16]),
                  rules)
              .single,
          contains('highest three'));
    });

    test('background bonus shapes', () {
      expect(
          checkSheet(
              sheet(bonuses: {
                'strength': 1,
                'dexterity': 1,
                'constitution': 1,
              }),
              rules),
          isEmpty);
      expect(checkSheet(sheet(bonuses: {'strength': 2}), rules).single,
          contains('+2 and +1'));
      expect(
          checkSheet(sheet(bonuses: {'strength': 2, 'dexterity': 2}), rules)
              .single,
          contains('+2 and +1'));
      expect(
          checkSheet(sheet(bonuses: {'charisma': 2, 'strength': 1}), rules)
              .single,
          contains('may only go to'));
    });

    test('skill counts: Human adds one of any skill', () {
      // Fighter 2 + soldier 2 + Skillful 1.
      expect(
          checkSheet(
                  sheet(skills: [
                    'athletics',
                    'intimidation',
                    'perception',
                    'survival',
                  ]),
                  rules)
              .single,
          contains('Choose 2 Fighter skills and 1 Human skill'));
      // Two off the fighter list is one too many.
      expect(
          checkSheet(
                  sheet(skills: [
                    'athletics',
                    'intimidation',
                    'perception',
                    'arcana',
                    'stealth',
                  ]),
                  rules)
              .single,
          contains('come from its list'));
      // The background's skills must be there.
      expect(
          checkSheet(
                  sheet(skills: [
                    'athletics',
                    'perception',
                    'survival',
                    'stealth',
                    'history',
                  ]),
                  rules)
              .first,
          contains('Soldier gives intimidation'));
    });

    test('skill counts: Elf Keen Senses', () {
      CharacterSheet elf(List<String> skills) => sheet(
            cls: 'wizard',
            species: 'elf',
            background: 'sage',
            base: [8, 13, 14, 15, 12, 10],
            bonuses: {'intelligence': 2, 'wisdom': 1},
            skills: skills,
          );
      expect(
          checkSheet(
              elf([
                'arcana',
                'history',
                'investigation',
                'medicine',
                'perception'
              ]),
              rules),
          isEmpty);
      // Insight is on the wizard list and is a Keen Senses skill.
      expect(
          checkSheet(
              elf([
                'arcana',
                'history',
                'investigation',
                'medicine',
                'insight'
              ]),
              rules),
          isEmpty);
      expect(
          checkSheet(
                  elf([
                    'arcana',
                    'history',
                    'investigation',
                    'medicine',
                    'stealth'
                  ]),
                  rules)
              .single,
          contains('Keen Senses'));
      expect(
          checkSheet(elf(['arcana', 'history', 'investigation', 'medicine']),
                  rules)
              .single,
          contains('1 Elf skill'));
    });

    group('spells', () {
      CharacterSheet wizard(List<String> keys, {int level = 1}) => sheet(
            cls: 'wizard',
            subclass: level >= 3 ? 'evoker' : null,
            level: level,
            species: 'human',
            background: 'sage',
            base: [8, 13, 14, 15, 12, 10],
            bonuses: {'intelligence': 2, 'wisdom': 1},
            skills: [
              'arcana',
              'history',
              'investigation',
              'medicine',
              'stealth'
            ],
            spells: [for (final k in keys) spell(k)],
          );

      test('class list spells within the limits are fine', () {
        expect(
            checkSheet(
                wizard(['fire-bolt', 'light', 'mage-hand', 'magic-missile']),
                rules),
            isEmpty);
      });

      test('an off-list spell', () {
        expect(checkSheet(wizard(['cure-wounds']), rules).single,
            contains('not on the Wizard list'));
      });

      test('too many cantrips', () {
        final cantrips = rules
            .spellsFor('wizard', maxLevel: 0)
            .take(4)
            .map((s) => s.key)
            .toList();
        expect(checkSheet(wizard(cantrips), rules).single,
            contains('at most 3 cantrips'));
      });

      test('a spell above the highest slot level', () {
        expect(checkSheet(wizard(['fireball']), rules).single,
            contains('casts up to level 1'));
        expect(checkSheet(wizard(['fireball'], level: 5), rules), isEmpty);
      });

      test('a non-caster has no spells', () {
        expect(checkSheet(sheet(spells: [spell('light')]), rules).single,
            contains('does not cast spells'));
      });
    });

    group('Ability Score Improvement points', () {
      CharacterSheet wizard(int level, int points) => sheet(
            cls: 'wizard',
            subclass: level >= 3 ? 'evoker' : null,
            level: level,
            background: 'sage',
            base: [8, 13, 14, 15, 12, 10],
            bonuses: {'intelligence': 2, 'wisdom': 1},
            skills: [
              'arcana',
              'history',
              'investigation',
              'medicine',
              'stealth'
            ],
            improvements: {'constitution': points},
          );

      test('none before level 4', () {
        expect(checkSheet(wizard(3, 0), rules), isEmpty);
        expect(checkSheet(wizard(3, 1), rules).single, contains('level 4'));
      });

      test('two at level 4', () {
        expect(checkSheet(wizard(4, 2), rules), isEmpty);
        expect(checkSheet(wizard(4, 3), rules).single, contains('at most 2'));
      });

      test('eight at level 19 (levels 4, 8, 12 and 16)', () {
        expect(improvementPoints(rules.classNamed('wizard')!, 19), 8);
        expect(checkSheet(wizard(19, 8), rules), isEmpty);
        expect(checkSheet(wizard(19, 9), rules).single, contains('at most 8'));
      });
    });

    test('equipment option labels must exist', () {
      final json = sheetJson()
        ..['class_equipment'] = 'D'
        ..['background_equipment'] = 'A';
      expect(checkSheet(CharacterSheet.validate(json), rules).single,
          contains('no equipment option "D"'));
    });
  });

  group('withOverride', () {
    const now = '2026-12-10T12:00:00Z';

    test('sets, keeps and removes an override with a record each time', () {
      final base = sheet();
      final set = withOverride(base, 'armor_class', 20, 18,
          reason: 'magic ring', now: now);
      expect(set.overrides, {'armor_class': 20});
      expect(set.overrideHistory.single.json, {
        'stat': 'armor_class',
        'derived': 18,
        'value': 20,
        'source': 'player',
        'reason': 'magic ring',
        'created_at': '2026-12-10T12:00:00Z',
      });
      expect(identical(withOverride(set, 'armor_class', 20, 18, now: now), set),
          isTrue);
      final removed = withOverride(set, 'armor_class', 18, 18, now: now);
      expect(removed.overrides, isEmpty);
      expect(removed.overrideHistory, hasLength(2));
      expect(removed.overrideHistory.last.value, isNull);
      expect(
          identical(
              withOverride(base, 'armor_class', null, 18, now: now), base),
          isTrue);
    });

    test('rejects a stat that cannot be overridden', () {
      expect(() => withOverride(sheet(), 'level', 3, 1, now: now),
          throwsArgumentError);
    });
  });

  test('sheetIdentity names level, species, class and subclass', () {
    expect(
        sheetIdentity(
            sheet(cls: 'wizard', subclass: 'evoker', level: 3, species: 'elf')),
        'level 3 elf wizard (Evoker)');
    expect(sheetIdentity(sheet()), 'level 1 human fighter');
    expect(
        sheetIdentity(
            sheet(cls: 'sorcerer', subclass: 'draconic-sorcery', level: 3)),
        'level 3 human sorcerer (Draconic Sorcery)');
  });
}
