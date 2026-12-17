// Ability score generation for fifth edition sheets (#406).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'srd_support.dart';

void main() {
  test('the same seed rolls the same sets', () {
    final first = rollAbilitySets(PyRandom(406));
    final second = rollAbilitySets(PyRandom(406));
    expect(first, second);
    expect(first, hasLength(6));
    for (final set in first) {
      expect(set, hasLength(4));
      expect(set.every((die) => die >= 1 && die <= 6), isTrue);
    }
    expect(rollAbilitySets(PyRandom(407)), isNot(first));
  });

  test('keepHighestThree drops the lowest die', () {
    expect(keepHighestThree([1, 6, 6, 6]), 18);
    expect(keepHighestThree([3, 1, 2, 4]), 9);
    expect(keepHighestThree([1, 1, 1, 1]), 3);
  });

  test('point buy costs and budget', () {
    expect(pointBuyBudget, 27);
    expect(pointBuyCost(scores([8, 8, 8, 8, 8, 8])), 0);
    expect(pointBuyCost(scores([15, 15, 15, 8, 8, 8])), 27);
    expect(pointBuyCost(scores([15, 14, 13, 12, 10, 8])), 27);
    expect(pointBuyCost(scores([14, 14, 14, 12, 12, 8])), 29);
    expect(
      () => pointBuyCost(scores([16, 8, 8, 8, 8, 8])),
      throwsArgumentError,
    );
  });

  test('final scores add bonuses and improvements, capped at 20', () {
    final final1 = finalScores(
      sheet(improvements: {'strength': 2}, level: 4, subclass: 'champion'),
    );
    // 15 + 2 (background) + 2 (improvement), under the cap.
    expect(final1['strength'], 19);
    expect(final1['constitution'], 15);
    expect(final1['charisma'], 8);
    final capped = finalScores(
      sheet(
        method: AbilityMethod.manual,
        base: [19, 10, 10, 10, 10, 10],
        bonuses: {'strength': 2, 'constitution': 1},
      ),
    );
    expect(capped['strength'], 20);
    final typed = finalScores(
      sheet(method: AbilityMethod.manual, base: [24, 10, 10, 10, 10, 10]),
    );
    expect(typed['strength'], 24);
  });

  test('ability modifiers round down', () {
    expect(abilityModifier(10), 0);
    expect(abilityModifier(11), 0);
    expect(abilityModifier(9), -1);
    expect(abilityModifier(8), -1);
    expect(abilityModifier(1), -5);
    expect(abilityModifier(17), 3);
    expect(abilityModifier(30), 10);
  });
}
