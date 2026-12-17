// The multiclass sheet model and its derivation (#871, ADR-021). The golden
// cases are in fixtures/multiclass/golden_cases.json, worked by hand from the
// SRD 5.2.1 tables.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'srd_support.dart';

typedef SheetClassEntry = ({String classKey, String? subclass, int level});

/// A sheet in the list form, from [classes] (class, subclass, level).
CharacterSheet multi(
  List<SheetClassEntry> classes, {
  List<int> scores = const [15, 10, 14, 14, 10, 8],
  Map<String, int> bonuses = const {},
  List<Map<String, dynamic>> equipment = const [],
  List<Map<String, dynamic>> spells = const [],
  Map<String, int> overrides = const {},
}) {
  final json = sheetJson(
    method: AbilityMethod.manual,
    base: scores,
    bonuses: bonuses,
    equipment: equipment,
    spells: spells,
    overrides: overrides,
  );
  return CharacterSheet.validate(json).withClasses(classes);
}

SheetClassEntry e(String cls, int level, [String? subclass]) =>
    (classKey: cls, subclass: subclass, level: level);

void main() {
  final rules = loadSrdRules();
  final cases =
      (jsonDecode(
            File('../fixtures/multiclass/golden_cases.json').readAsStringSync(),
          ) as Map<String, dynamic>)['cases']
          as List;

  group('golden cases', () {
    for (final raw in cases) {
      final c = raw as Map<String, dynamic>;
      test(c['name'] as String, () {
        final sheet = multi([
          for (final k in c['classes'] as List)
            e(
              (k as Map)['class'] as String,
              k['level'] as int,
              k['subclass'] as String?,
            ),
        ], scores: (c['scores'] as List).cast<int>());
        final x = c['expected'] as Map<String, dynamic>;
        final stats = deriveSheet(sheet, rules);
        expect(stats.level, x['level']);
        expect(stats.proficiencyBonus, x['proficiency_bonus']);
        expect(stats.hitPointsMaximum, x['hit_points_maximum']);
        expect(stats.hitDice, x['hit_dice']);
        expect(stats.spellSlots, (x['spell_slots'] as List).cast<int>());
        expect(stats.pactSlots, (x['pact_slots'] as List).cast<int>());
        expect(stats.casterLevel, x['caster_level']);
        expect(stats.armorClass, x['armor_class']);
        expect(stats.armorClassSource, x['armor_class_source']);
        expect(
          stats.savingThrows,
          (x['saving_throws'] as Map).cast<String, int>(),
        );
        final expectedCasting = x['casting'] as List;
        expect(stats.casting, hasLength(expectedCasting.length));
        for (final (i, want) in expectedCasting.indexed) {
          final got = stats.casting[i];
          expect(got.classKey, (want as Map)['class']);
          expect(got.saveDc, want['save_dc'], reason: got.classKey);
          expect(got.attackBonus, want['attack_bonus'], reason: got.classKey);
        }
        // The sheet's own DC and attack are the first casting class's.
        expect(stats.spellSaveDc, stats.casting.firstOrNull?.saveDc);
        expect(stats.spellAttackBonus, stats.casting.firstOrNull?.attackBonus);
        // It round-trips through JSON.
        final again = CharacterSheet.validate(
          jsonDecode(jsonEncode(sheet.json)),
        );
        expect(again.json, sheet.json);
        expect(
          deriveSheet(again, rules).hitPointsMaximum,
          stats.hitPointsMaximum,
        );
      });
    }
  });

  group('model', () {
    test('a one-class sheet is stored as before, and goes back to it', () {
      final one = sheet();
      expect(one.json.containsKey('classes'), isFalse);
      expect(one.schemaVersion, 1);
      expect(one.classes, hasLength(1));
      expect(one.isMulticlass, isFalse);

      final two = one.withClasses([
        e('fighter', 3, 'champion'),
        e('wizard', 2),
      ]);
      expect(two.schemaVersion, 2);
      expect(two.json.containsKey('class'), isFalse);
      expect(two.json.containsKey('level'), isFalse);
      expect(two.classKey, 'fighter');
      expect(two.level, 5);
      expect(two.isMulticlass, isTrue);

      final back = two.withClasses([e('fighter', 5, 'champion')]);
      expect(back.schemaVersion, 1);
      expect(back.json['class'], 'fighter');
      expect(back.json['level'], 5);
      expect(back.json.containsKey('classes'), isFalse);
    });

    test('three classes validate, derive and round-trip', () {
      final s = multi(
        [e('fighter', 3, 'champion'), e('wizard', 3, 'evoker'), e('rogue', 2)],
        scores: [15, 15, 14, 14, 10, 8],
      );
      expect(s.level, 8);
      final stats = deriveSheet(s, rules);
      // 10+2 (Fighter 1) + 2x(6+2) + 3x(4+2) + 2x(5+2): STR/DEX/CON mods 2,2,2.
      expect(stats.hitPointsMaximum, 12 + 16 + 18 + 14);
      expect(stats.hitDiceBySize, {10: 3, 8: 2, 6: 3});
      expect(stats.hitDice, '3d10+2d8+3d6');
      expect(
        CharacterSheet.validate(jsonDecode(jsonEncode(s.json))).json,
        s.json,
      );
    });

    test('the total level is 1 to 20', () {
      expect(
        () => multi([e('fighter', 11, 'champion'), e('wizard', 10, 'evoker')]),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () =>
            multi([e('cleric', 10, 'life-domain'), e('wizard', 10, 'evoker')]),
        returnsNormally,
      );
    });

    test('each class has a subclass from level 3 and none below', () {
      expect(
        () => multi([e('fighter', 3), e('wizard', 1)]),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () => multi([e('fighter', 2, 'champion'), e('wizard', 1)]),
        throwsA(isA<ValidationError>()),
      );
      expect(
        () => multi([e('fighter', 3, 'champion'), e('wizard', 2)]),
        returnsNormally,
      );
    });

    test('a class appears once, and the list is not empty', () {
      expect(
        () => multi([e('fighter', 1), e('fighter', 1)]),
        throwsA(isA<ValidationError>()),
      );
      final json = sheet().json;
      expect(
        () => CharacterSheet.validate({
          ...json
            ..remove('class')
            ..remove('level'),
          'classes': <dynamic>[],
        }),
        throwsA(isA<ValidationError>()),
      );
    });

    test('class and level together with classes is not a sheet', () {
      final json = multi([e('fighter', 1), e('wizard', 1)]).json;
      expect(
        () => CharacterSheet.validate({...json, 'class': 'fighter'}),
        throwsA(isA<ValidationError>()),
      );
    });

    test('a sheet with neither form is not a sheet', () {
      final json = sheet().json..remove('class');
      expect(
        () => CharacterSheet.validate(json),
        throwsA(isA<ValidationError>()),
      );
    });

    test('an unknown class is kept as data and derived to nothing', () {
      final json = multi([e('fighter', 1), e('artificer', 1)]).json;
      final card = {
        'extensions': {characterSheetKey: json},
      };
      final read = characterSheetOf(card);
      expect(read, isNotNull);
      expect(read!.json, json);
      expect(() => deriveSheet(read, rules), throwsA(isA<InvalidInputError>()));
      expect(checkSheet(read, rules), contains('Unknown class "artificer".'));
    });

    test('the identity names every class', () {
      final s = multi([e('fighter', 5, 'champion'), e('wizard', 3, 'evoker')]);
      expect(
        sheetIdentity(s),
        'level 8 human fighter 5 (Champion) / wizard 3 (Evoker)',
      );
      expect(sheetIdentity(sheet()), 'level 1 human fighter');
    });
  });

  group('prerequisites', () {
    // A Fighter 1 / Wizard 1 with INT 8 breaks the Wizard's 13 in
    // Intelligence.
    CharacterSheet weak() => multi(
      [e('fighter', 1), e('wizard', 1)],
      scores: [15, 10, 14, 8, 10, 8],
    );

    test(
      'a sheet that breaks one is read and derived, and checkSheet says so',
      () {
        final s = weak();
        expect(() => deriveSheet(s, rules), returnsNormally);
        final problems = checkSheet(s, rules);
        expect(
          problems.where((p) => p.contains('Taking Wizard needs')),
          isNotEmpty,
        );
      },
    );

    test('the rule to ignore them turns the problem off', () {
      final problems = checkSheet(
        weak(),
        rules,
        engineRules: const EngineRules(ignoreMulticlassPrerequisites: true),
      );
      expect(problems.where((p) => p.contains('Taking')), isEmpty);
    });

    test('the old class counts too: Fighter needs Strength or Dexterity', () {
      // STR 8, DEX 8 fails Fighter even though the Wizard's INT is 14.
      final s = multi(
        [e('fighter', 1), e('wizard', 1)],
        scores: [8, 8, 14, 14, 10, 8],
      );
      expect(
        checkSheet(s, rules).where((p) => p.contains('for Fighter')),
        isNotEmpty,
      );
      // One of the two is enough.
      final ok = multi(
        [e('fighter', 1), e('wizard', 1)],
        scores: [8, 13, 14, 14, 10, 8],
      );
      expect(checkSheet(ok, rules).where((p) => p.contains('Taking')), isEmpty);
    });

    test('Monk needs Dexterity and Wisdom both', () {
      final s = multi(
        [e('barbarian', 1), e('monk', 1)],
        scores: [14, 16, 14, 10, 12, 8],
      );
      expect(
        checkSheet(s, rules).where((p) => p.contains('Taking Monk')),
        isNotEmpty,
      );
    });

    test('a one-class sheet has no prerequisite', () {
      expect(
        checkSheet(
          sheet(
            cls: 'wizard',
            skills: const [],
            base: const [8, 8, 8, 8, 8, 8],
          ),
          rules,
        ).where((p) => p.contains('Taking')),
        isEmpty,
      );
    });
  });

  group('derivation', () {
    test('saving throws come from the starting class only', () {
      final s = multi(
        [e('wizard', 1), e('fighter', 1)],
        scores: [14, 10, 10, 14, 10, 8],
      );
      final stats = deriveSheet(s, rules);
      // Wizard: INT and WIS. Not the Fighter's STR and CON.
      expect(stats.savingThrows['intelligence'], 2 + 2);
      expect(stats.savingThrows['wisdom'], 0 + 2);
      expect(stats.savingThrows['strength'], 2);
      expect(stats.savingThrows['constitution'], 0);
    });

    test('a later class adds only its multiclass proficiencies', () {
      final s = multi(
        [e('wizard', 1), e('fighter', 1)],
        scores: [14, 10, 10, 14, 10, 8],
      );
      final p = deriveSheet(s, rules).proficiencies;
      expect(p, contains('Martial weapons'));
      expect(p, contains('Light armor'));
      expect(p, contains('Medium armor'));
      expect(p, contains('Shields'));
      // The Fighter's starting text is not added.
      expect(p, isNot(contains('Simple and Martial weapons')));
    });

    test('a proficiency the starting class already gives is not repeated', () {
      final s = multi(
        [e('fighter', 1), e('paladin', 1)],
        scores: [15, 10, 14, 10, 10, 14],
      );
      final p = deriveSheet(s, rules).proficiencies;
      expect(p.where((t) => t.toLowerCase().contains('martial')), hasLength(1));
      expect(p.where((t) => t.toLowerCase().contains('shield')), hasLength(1));
    });

    test('hit points: only the starting class takes the maximum die', () {
      // Wizard 1 / Fighter 1, CON +0: 6 + (5 + 0).
      final s = multi(
        [e('wizard', 1), e('fighter', 1)],
        scores: [10, 10, 10, 14, 10, 8],
      );
      expect(deriveSheet(s, rules).hitPointsMaximum, 6 + 6);
      // A negative Constitution modifier still gives 1 a level.
      final low = multi(
        [e('wizard', 1), e('fighter', 1)],
        scores: [10, 10, 1, 14, 10, 8],
      );
      // CON 1 is -5: 6-5=1 and 6-5=1.
      expect(deriveSheet(low, rules).hitPointsMaximum, 2);
    });

    test('Dwarven Toughness counts every level', () {
      final s = CharacterSheet.validate(
        sheetJson(
          species: 'dwarf',
          method: AbilityMethod.manual,
          base: const [15, 10, 14, 14, 10, 8],
          bonuses: const {},
        ),
      ).withClasses([e('fighter', 2), e('wizard', 2)]);
      // 12 + 8 + 2x6 = 32, plus 4.
      expect(deriveSheet(s, rules).hitPointsMaximum, 12 + 8 + 12 + 4);
    });

    test('Draconic Resilience counts Sorcerer levels only', () {
      final s = multi(
        [e('fighter', 3, 'champion'), e('sorcerer', 3, 'draconic-sorcery')],
        scores: [15, 10, 14, 8, 10, 14],
      );
      // 12 + 2x8 + 3x6 = 46, plus 3 (not 6).
      expect(deriveSheet(s, rules).hitPointsMaximum, 12 + 16 + 18 + 3);
    });

    test('armor class: worn armor is one way, a shield is added', () {
      final s = multi(
        [e('barbarian', 1), e('monk', 1)],
        scores: [14, 16, 14, 10, 16, 8],
        equipment: [
          {'item': 'chain-mail', 'name': 'Chain Mail', 'equipped': true},
          {'item': 'shield', 'name': 'Shield', 'equipped': true},
        ],
      );
      final stats = deriveSheet(s, rules);
      expect(stats.armorClass, 18);
      expect(stats.armorClassSource, 'armor');
    });

    test('armor class: a shield stops the Monk way, not the Barbarian one', () {
      final s = multi(
        [e('barbarian', 1), e('monk', 1)],
        scores: [14, 16, 14, 10, 16, 8],
        equipment: [
          {'item': 'shield', 'name': 'Shield', 'equipped': true},
        ],
      );
      final stats = deriveSheet(s, rules);
      // Barbarian 10+3+2 = 15, shield +2.
      expect(stats.armorClass, 17);
      expect(stats.armorClassSource, 'barbarian-unarmored-defense');
    });

    test('a lone Paladin in a list uses its own table, not a half table', () {
      final s = multi(
        [e('paladin', 3, 'oath-of-devotion'), e('fighter', 2)],
        scores: [15, 14, 14, 10, 10, 14],
      );
      final stats = deriveSheet(s, rules);
      expect(
        stats.spellSlots,
        rules.classNamed('paladin')!.level(3).spellSlots,
      );
      expect(stats.casterLevel, 0);
    });

    test('Pact Magic never joins the caster level', () {
      final s = multi(
        [e('warlock', 5, 'fiend-patron'), e('fighter', 1)],
        scores: [14, 10, 14, 10, 10, 14],
      );
      final stats = deriveSheet(s, rules);
      expect(stats.spellSlots.every((n) => n == 0), isTrue);
      expect(stats.pactSlots, rules.classNamed('warlock')!.level(5).spellSlots);
    });

    test('level features of every class, up to its own level', () {
      final s = multi(
        [e('fighter', 3, 'champion'), e('wizard', 1)],
        scores: [15, 10, 14, 14, 10, 8],
      );
      final f = deriveSheet(s, rules).levelFeatures;
      expect(
        f.where((x) => x.classKey == 'fighter' && x.level == 1),
        isNotEmpty,
      );
      expect(f.map((x) => x.name), contains('Second Wind'));
      expect(f.where((x) => x.classKey == 'wizard'), isNotEmpty);
      expect(
        f.where((x) => x.classKey == 'wizard').map((x) => x.name),
        contains('Spellcasting'),
      );
      expect(f.where((x) => x.classKey == 'wizard' && x.level > 1), isEmpty);
    });

    test('overrides still apply, to the first casting class', () {
      final s = multi(
        [e('cleric', 1), e('wizard', 1)],
        scores: [10, 10, 14, 16, 14, 10],
        overrides: {'spell_save_dc': 20},
      );
      final stats = deriveSheet(s, rules);
      expect(stats.spellSaveDc, 20);
      expect(stats.derived['spell_save_dc'], 8 + 2 + 2);
      expect(stats.casting[1].saveDc, 8 + 2 + 3);
    });

    test('a one-class sheet keeps a Warlock as spell slots', () {
      final stats = deriveSheet(
        sheet(cls: 'warlock', base: const [8, 14, 14, 10, 10, 16]),
        rules,
      );
      expect(stats.spellSlots[0], greaterThan(0));
      expect(stats.pactSlots.every((n) => n == 0), isTrue);
    });
  });

  group('sheetMechanical', () {
    test('writes the combined values and the Pact pool under its own key', () {
      final s = multi(
        [e('warlock', 3, 'fiend-patron'), e('wizard', 3, 'evoker')],
        scores: [8, 14, 14, 14, 10, 16],
      );
      final mech = sheetMechanical(deriveSheet(s, rules), const {});
      final resources = mech['resources'] as Map;
      expect(resources['spell_slots_1'], 4);
      expect(resources['spell_slots_2'], 2);
      expect(resources['pact_slots_2'], 2);
      expect(resources.containsKey('pact_slots_1'), isFalse);
      expect(resources['hit_dice_d8'], 3);
      expect(resources['hit_dice_d6'], 3);
      expect(mech['hit_dice'], '3d8+3d6');
      expect(mech['level'], 6);
      expect(mech['hit_points_maximum'], 42);
      expect(() => MechanicalState.validate(mech), returnsNormally);
    });

    test('one hit die size is written as today, with no per-size keys', () {
      final s = multi(
        [e('fighter', 3, 'champion'), e('paladin', 2)],
        scores: [15, 10, 14, 10, 10, 14],
      );
      final stats = deriveSheet(s, rules);
      final mech = sheetMechanical(stats, {
        'hit_dice_spent': 2,
        'resources': {'hit_dice_d6': 3, 'ki': 2},
      });
      expect(mech['hit_dice'], '5d10');
      expect(mech['hit_dice_spent'], 2);
      final resources = mech['resources'] as Map;
      expect(
        resources.keys.where((k) => k.toString().startsWith('hit_dice')),
        isEmpty,
      );
      expect(resources['ki'], 2);
      expect(() => MechanicalState.validate(mech), returnsNormally);
    });

    test('going back to one class removes the Pact key', () {
      final multiStats = deriveSheet(
        multi(
          [e('warlock', 3, 'fiend-patron'), e('wizard', 3, 'evoker')],
          scores: [8, 14, 14, 14, 10, 16],
        ),
        rules,
      );
      final first = sheetMechanical(multiStats, const {});
      final one = deriveSheet(
        sheet(cls: 'wizard', base: const [8, 14, 14, 14, 10, 16]),
        rules,
      );
      final second = sheetMechanical(one, first);
      final resources = second['resources'] as Map;
      expect(
        resources.keys.where((k) => k.toString().startsWith('pact_')),
        isEmpty,
      );
      expect(
        resources.keys.where((k) => k.toString().startsWith('hit_dice_')),
        isEmpty,
      );
    });
  });

  group('engine rule', () {
    test('ignoring prerequisites is off by default and round-trips', () {
      expect(EngineRules.standard.ignoreMulticlassPrerequisites, isFalse);
      expect(EngineRules.standard.toJson(), isEmpty);
      const on = EngineRules(ignoreMulticlassPrerequisites: true);
      expect(on.toJson(), {'ignore_multiclass_prerequisites': true});
      expect(EngineRules.fromJson(on.toJson()), on);
      expect(
        EngineRules.fromJson({'ignore_multiclass_prerequisites': 'yes'}),
        EngineRules.standard,
      );
      expect(on.isStandard, isFalse);
      expect(
        on.copyWith(ignoreMulticlassPrerequisites: false),
        EngineRules.standard,
      );
    });
  });

  group('checkSheet for several classes', () {
    test('a clean two-class sheet has no problems', () {
      final s = CharacterSheet.validate(
        sheetJson(
          method: AbilityMethod.pointBuy,
          base: const [13, 8, 13, 13, 8, 8],
          bonuses: const {'strength': 2, 'constitution': 1},
          skills: const [
            // Soldier gives athletics, intimidation; the Fighter 2, the
            // Wizard (no multiclass skill) none; human 1.
            'athletics',
            'intimidation',
            'perception',
            'survival',
            'stealth',
          ],
        ),
      ).withClasses([e('fighter', 1), e('wizard', 1)]);
      expect(
        checkSheet(s, rules).where((p) => !p.startsWith('Taking')),
        isEmpty,
      );
    });

    test('a later class that gives a skill adds one to choose', () {
      // Rogue as a later class: 1 skill from the Rogue list.
      final s = multi(
        [e('fighter', 1), e('rogue', 1)],
        scores: [15, 14, 14, 10, 10, 8],
      );
      final problems = checkSheet(s, rules);
      expect(problems.where((p) => p.contains('Choose')), isNotEmpty);
    });

    test('spells may come from any casting class', () {
      final s = multi(
        [e('cleric', 3, 'life-domain'), e('wizard', 2)],
        scores: [10, 10, 14, 16, 14, 10],
        spells: [
          {'spell': 'magic-missile'},
          {'spell': 'cure-wounds'},
        ],
      );
      final problems = checkSheet(s, rules);
      expect(problems.where((p) => p.contains('is on none')), isEmpty);
      expect(problems.where((p) => p.contains('Unknown spell')), isEmpty);
    });
  });
}
