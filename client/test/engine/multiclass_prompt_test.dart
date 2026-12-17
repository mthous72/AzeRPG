// The prompt's identity and sheet summary for a multiclass character (#874).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'multiclass_sheet_test.dart' show e, multi;
import 'srd_support.dart';

void main() {
  final rules = loadSrdRules();

  MechanicalState stateOf(CharacterSheet sheet) => MechanicalState.validate(
    sheetMechanical(deriveSheet(sheet, rules), const {}),
  );

  String summary(CharacterSheet sheet, {bool withRules = true}) =>
      sheetSummary(stateOf(sheet), sheet, rules: withRules ? rules : null);

  group('sheetIdentity', () {
    test('names every class, level and subclass, with the total level', () {
      final sheet = multi([e('fighter', 3, 'champion'), e('wizard', 2)]);
      expect(
        sheetIdentity(sheet),
        'level 5 human fighter 3 (Champion) / wizard 2',
      );
    });

    test('a one-class sheet reads as before', () {
      final sheet = srdSheet();
      expect(sheetIdentity(sheet), 'level 3 elf wizard (Evoker)');
    });
  });

  group('sheetSummary', () {
    test('two casting classes: one pooled set of slots, spells named', () {
      final sheet = multi(
        [e('cleric', 2), e('wizard', 3, 'evoker')],
        spells: [spell('fire-bolt'), spell('cure-wounds'), spell('sleep')],
      );
      final text = summary(sheet);
      expect(text, contains('spell slots left'));
      expect(text, isNot(contains('pact slots')));
      expect(text, contains('Fire Bolt (wizard)'));
      expect(text, contains('Cure Wounds (cleric)'));
      expect(estimateTokens(text), lessThanOrEqualTo(sheetSummaryTokenBudget));
    });

    test('a caster plus a non-caster has the caster\'s slots only', () {
      final sheet = multi(
        [e('fighter', 3, 'champion'), e('wizard', 2)],
        spells: [spell('fire-bolt'), spell('magic-missile')],
      );
      final text = summary(sheet);
      expect(text, contains('spell slots left 3 of level 1'));
      expect(text, isNot(contains('pact slots')));
      // One casting class: spells need no class name.
      expect(text, contains('Fire Bolt, Magic Missile'));
      expect(text, isNot(contains('(wizard)')));
    });

    test('a Warlock plus another caster shows both pools', () {
      final sheet = multi(
        [e('warlock', 2), e('wizard', 3, 'evoker')],
        spells: [spell('fire-bolt'), spell('eldritch-blast')],
      );
      final text = summary(sheet);
      expect(text, contains('spell slots left'));
      expect(text, contains('pact slots 2 of level 1'));
      expect(estimateTokens(text), lessThanOrEqualTo(sheetSummaryTokenBudget));
    });

    test('without rules the spells are listed bare', () {
      final sheet = multi(
        [e('cleric', 2), e('wizard', 3, 'evoker')],
        spells: [spell('fire-bolt'), spell('cure-wounds')],
      );
      expect(summary(sheet, withRules: false), contains('Fire Bolt, Cure'));
    });

    test('checks use the total-level proficiency bonus', () {
      final sheet = multi([e('fighter', 3, 'champion'), e('wizard', 2)]);
      final state = stateOf(sheet);
      expect(state.proficiencyBonus, 3);
      expect(CheckStats.of(state, sheet: sheet).proficiencyBonus, 3);
    });
  });
}

CharacterSheet srdSheet() => sheet(
  cls: 'wizard',
  subclass: 'evoker',
  level: 3,
  species: 'elf',
  background: 'sage',
  base: [8, 13, 14, 15, 12, 10],
  bonuses: {'intelligence': 2, 'wisdom': 1},
  skills: ['arcana', 'history', 'investigation', 'medicine', 'perception'],
);
