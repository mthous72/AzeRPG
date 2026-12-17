// The multiclass rules data (#870, ADR-021) as SrdRules reads it from the
// real bundled asset. Expected values are the SRD 5.2.1 text, typed in here
// separately from the converter.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'srd_support.dart';

void main() {
  final rules = loadSrdRules();
  SrdMulticlass mc(String key) => rules.classNamed(key)!.multiclass;

  test('every one of the 12 classes carries multiclass data', () {
    expect(rules.classes, hasLength(12));
    for (final c in rules.classes) {
      expect(c.multiclass.prerequisites.minimum, 13, reason: c.key);
      expect(
        c.multiclass.prerequisites.abilities,
        unorderedEquals(c.primaryAbilities),
        reason: c.key,
      );
    }
  });

  group('prerequisites', () {
    test('Fighter needs Strength or Dexterity; the rest need all', () {
      for (final c in rules.classes) {
        expect(
          c.multiclass.prerequisites.any,
          c.key == 'fighter',
          reason: c.key,
        );
      }
    });

    test('abilities per class', () {
      expect(mc('monk').prerequisites.abilities, ['dexterity', 'wisdom']);
      expect(mc('ranger').prerequisites.abilities, ['dexterity', 'wisdom']);
      expect(mc('paladin').prerequisites.abilities, ['strength', 'charisma']);
      expect(mc('wizard').prerequisites.abilities, ['intelligence']);
      expect(mc('fighter').prerequisites.abilities, ['strength', 'dexterity']);
    });

    test('met applies any / all', () {
      final scores = {'strength': 8, 'dexterity': 14, 'wisdom': 12};
      int score(String a) => scores[a] ?? 10;
      expect(mc('fighter').prerequisites.met(score), isTrue);
      expect(mc('monk').prerequisites.met(score), isFalse);
      expect(mc('rogue').prerequisites.met(score), isTrue);
      expect(mc('barbarian').prerequisites.met(score), isFalse);
    });
  });

  group('proficiencies gained as a later class (ADR-021 point 4)', () {
    SrdMulticlassProficiencies p(String key) => mc(key).proficiencies;

    test('armor and weapons', () {
      expect(p('barbarian').armor, ['shield']);
      expect(p('barbarian').weapons, ['martial']);
      expect(p('cleric').armor, ['light', 'medium', 'shield']);
      expect(p('druid').armor, ['light', 'shield']);
      expect(p('fighter').armor, ['light', 'medium', 'shield']);
      expect(p('fighter').weapons, ['martial']);
      expect(p('paladin').weapons, ['martial']);
      expect(p('ranger').weapons, ['martial']);
      expect(p('warlock').armor, ['light']);
      expect(p('bard').armor, ['light']);
      expect(p('rogue').armor, ['light']);
    });

    test('skill and tool picks', () {
      expect(p('bard').skillChoices.count, 1);
      expect(p('bard').skillChoices.from, isEmpty);
      expect(p('bard').toolChoices, hasLength(1));
      expect(p('bard').toolChoices.single.count, 1);
      expect(p('bard').toolChoices.single.kind, 'musical-instrument');
      expect(p('rogue').tools, ['thieves-tools']);
      expect(p('rogue').skillChoices.count, 1);
      expect(
        p('rogue').skillChoices.from,
        rules.classNamed('rogue')!.skillChoices.from,
      );
      expect(
        p('ranger').skillChoices.from,
        rules.classNamed('ranger')!.skillChoices.from,
      );
      expect(p('ranger').skillChoices.count, 1);
    });

    test('Monk, Sorcerer and Wizard gain nothing', () {
      for (final key in ['monk', 'sorcerer', 'wizard']) {
        expect(p(key).isEmpty, isTrue, reason: key);
      }
      for (final c in rules.classes) {
        if (!['monk', 'sorcerer', 'wizard'].contains(c.key)) {
          expect(c.multiclass.proficiencies.isEmpty, isFalse, reason: c.key);
        }
      }
    });
  });

  group('caster contribution', () {
    test('full, half and none', () {
      for (final key in ['bard', 'cleric', 'druid', 'sorcerer', 'wizard']) {
        expect(mc(key).casterContribution, 'full', reason: key);
      }
      for (final key in ['paladin', 'ranger']) {
        expect(mc(key).casterContribution, 'half', reason: key);
      }
      for (final key in ['barbarian', 'fighter', 'monk', 'rogue', 'warlock']) {
        expect(mc(key).casterContribution, 'none', reason: key);
      }
    });

    test('casterLevelFor rounds half up', () {
      expect(mc('wizard').casterLevelFor(5), 5);
      expect(mc('ranger').casterLevelFor(4), 2);
      expect(mc('paladin').casterLevelFor(5), 3);
      expect(mc('paladin').casterLevelFor(1), 1);
      expect(mc('warlock').casterLevelFor(9), 0);
      expect(mc('fighter').casterLevelFor(9), 0);
    });

    test('agrees with each class spellcasting kind', () {
      for (final c in rules.classes) {
        final kind = c.spellcasting?.kind;
        expect(
          c.multiclass.casterContribution,
          kind == 'full' || kind == 'half' ? kind : 'none',
          reason: c.key,
        );
      }
    });
  });

  group('pooled spell slots (Multiclass Spellcaster table)', () {
    test('has 20 rows of nine counts', () {
      expect(rules.multiclassSpellSlots, hasLength(20));
      for (var n = 1; n <= 20; n++) {
        expect(rules.multiclassSlotsFor(n), hasLength(9));
      }
    });

    test('rows typed from the SRD', () {
      expect(rules.multiclassSlotsFor(1), [2, 0, 0, 0, 0, 0, 0, 0, 0]);
      expect(rules.multiclassSlotsFor(3), [4, 2, 0, 0, 0, 0, 0, 0, 0]);
      // The SRD's worked example: a Ranger 4 / Sorcerer 3 is caster level 5.
      expect(rules.multiclassSlotsFor(5), [4, 3, 2, 0, 0, 0, 0, 0, 0]);
      expect(rules.multiclassSlotsFor(11), [4, 3, 3, 3, 2, 1, 0, 0, 0]);
      expect(rules.multiclassSlotsFor(17), [4, 3, 3, 3, 2, 1, 1, 1, 1]);
      expect(rules.multiclassSlotsFor(20), [4, 3, 3, 3, 3, 2, 2, 1, 1]);
    });

    test('equals the full caster table at every level', () {
      final wizard = rules.classNamed('wizard')!;
      for (var n = 1; n <= 20; n++) {
        expect(rules.multiclassSlotsFor(n), wizard.level(n).spellSlots);
      }
    });

    test('is not the Warlock Pact table', () {
      final warlock = rules.classNamed('warlock')!;
      expect(warlock.level(3).spellSlots, [0, 2, 0, 0, 0, 0, 0, 0, 0]);
      expect(rules.multiclassSlotsFor(3), [4, 2, 0, 0, 0, 0, 0, 0, 0]);
    });

    test('rejects a caster level outside 1 to 20', () {
      expect(() => rules.multiclassSlotsFor(0), throwsRangeError);
      expect(() => rules.multiclassSlotsFor(21), throwsRangeError);
    });
  });

  group('loading', () {
    test('an asset without the new fields is rejected as malformed', () {
      expect(
        () => SrdRules.fromJson({
          'meta': {'ruleset': srdRuleset, 'format': srdFormat},
        }),
        throwsA(anyOf(isA<FormatException>(), isA<TypeError>())),
      );
    });
  });
}
