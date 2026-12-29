/// Ability score generation for fifth edition character sheets (#406): the
/// standard array, point buy, and 4d6 drop lowest, as the SRD 5.2.1 gives
/// them. Device-only (ADR-012).
library;

import 'dart:math' as math;

import 'character_sheet.dart';
import 'py_random.dart';
import 'srd_rules.dart';

/// The standard array, highest first.
const standardArray = [15, 14, 13, 12, 10, 8];

/// The points a point-buy character spends.
const pointBuyBudget = 27;

/// What each point-buy score costs. Point buy allows only these scores.
const pointBuyCosts = {8: 0, 9: 1, 10: 2, 11: 3, 12: 4, 13: 5, 14: 7, 15: 9};

/// The highest a score reaches through background bonuses and Ability Score
/// Improvements.
const abilityScoreCap = 20;

/// What [scores] cost in point buy. Throws an [ArgumentError] for a score
/// point buy does not allow (below 8 or above 15).
int pointBuyCost(Map<String, int> scores) {
  var total = 0;
  for (final entry in scores.entries) {
    final cost = pointBuyCosts[entry.value];
    if (cost == null) {
      throw ArgumentError.value(
        entry.value,
        entry.key,
        'point buy allows 8 to 15',
      );
    }
    total += cost;
  }
  return total;
}

/// Six sets of four six-sided dice, one per ability, from [random]. The
/// caller seeds it: a time seed in the app, a fixed one in tests.
List<List<int>> rollAbilitySets(PyRandom random) => [
  for (var set = 0; set < 6; set++)
    [for (var die = 0; die < 4; die++) random.randint(1, 6)],
];

/// The sum of the highest three of [dice] (4d6 drop lowest).
int keepHighestThree(List<int> dice) {
  final sorted = [...dice]..sort();
  return sorted.reversed.take(3).fold(0, (sum, die) => sum + die);
}

/// [sheet]'s final scores: base score, plus species bonus (SRD 5.1
/// species), plus background bonus, plus improvement points, at most
/// [abilityScoreCap]. A base score above the cap
/// (only possible when typed in) is kept as it is.
Map<String, int> finalScores(CharacterSheet sheet) => {
  for (final ability in abilityKeys)
    ability: _boons(
      sheet,
      ability,
      _capped(
        sheet.baseScores[ability]!,
        (sheet.speciesBonuses[ability] ?? 0) +
            (sheet.backgroundBonuses[ability] ?? 0) +
            (sheet.improvements[ability] ?? 0) +
            sheet.feats
                .where((one) => one.ability == ability && !_isBoon(one.feat))
                .length,
      ),
    ),
};

bool _isBoon(String feat) => feat.startsWith('boon-of-');

/// [score] with the Epic Boons that raise [ability], which may pass 20, up
/// to 30 (#1364).
int _boons(CharacterSheet sheet, String ability, int score) => math.min(
  30,
  score +
      sheet.feats
          .where((one) => one.ability == ability && _isBoon(one.feat))
          .length,
);

int _capped(int base, int added) {
  final total = base + added;
  if (total <= abilityScoreCap) return total;
  return base > abilityScoreCap ? base : abilityScoreCap;
}

/// The ability modifier of [score]: (score - 10) / 2, rounded down.
int abilityModifier(int score) => ((score - 10) / 2).floor();
