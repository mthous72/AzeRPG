// The features a sheet names for the narrator, and a monk's Martial Arts
// (#1132), from the SRD 5.2.1 class tables.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

String _summary(CharacterSheet sheet, {bool rules = true}) => sheetSummary(
  MechanicalState.validate(
    sheetMechanical(deriveSheet(sheet, srd.loadSrdRules()), const {}),
  ),
  sheet,
  rules: rules ? srd.loadSrdRules() : null,
);

String _features(String summary) =>
    summary.substring(summary.indexOf('features '));

void main() {
  test('a level 3 barbarian is named Rage, and the plain ones are not', () {
    final line = _features(
      _summary(srd.sheet(cls: 'barbarian', subclass: 'berserker', level: 3)),
    );
    expect(line, contains('Rage'));
    expect(line, contains('Reckless Attack'));
    expect(line, isNot(contains('Subclass')));
    expect(line, isNot(contains('Ability Score')));
  });

  test('at every level the first features are kept, within the budget', () {
    for (final cls in ['barbarian', 'monk', 'fighter', 'rogue', 'paladin']) {
      for (var level = 1; level <= 20; level++) {
        final line = _features(
          _summary(
            srd.sheet(
              cls: cls,
              level: level,
              subclass: level < 3
                  ? null
                  : srd.loadSrdRules().classNamed(cls)!.subclass.key,
            ),
          ),
        );
        expect(
          estimateTokens(line),
          lessThanOrEqualTo(sheetFeatureTokenBudget),
        );
        final first = srd
            .loadSrdRules()
            .classNamed(cls)!
            .level(1)
            .features
            .where((name) => name != 'Spellcasting');
        for (final name in first) {
          expect(line, contains(name), reason: '$cls $level');
        }
      }
    }
  });

  test('with no rules the summary is as before', () {
    final sheet = srd.sheet(cls: 'barbarian', subclass: 'berserker', level: 3);
    expect(_summary(sheet, rules: false), isNot(contains('features ')));
  });

  test('the monk features are named as the SRD has them', () {
    final monk = srd.loadSrdRules().classNamed('monk')!;
    expect(monk.level(2).features, contains('Unarmored Movement'));
    expect(monk.level(3).features, contains('Deflect Attacks'));
    expect(monk.level(3).features, isNot(contains('Stunning Strike')));
    expect(monk.level(5).features, contains('Stunning Strike'));
  });
}
