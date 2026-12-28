/// What winning a fight gives (#1119): the experience points the SRD 5.2.1
/// gives for each foe's challenge rating (`monsters.md`, Experience Points),
/// and coin from those who carry it.
///
/// The SRD has no table of treasure by challenge rating, so the coin is
/// AzeRPG's own. The dice depend on the turn's ID and the foe's name alone,
/// so the story is told what the player is then given.
library;

import 'dart:math' as math;

import 'check_decision.dart' show checkSeed;
import 'fight.dart';
import 'py_random.dart';

final _experience = <double, int>{
  0.125: 25,
  0.25: 50,
  0.5: 100,
  1: 200,
  2: 450,
  3: 700,
  4: 1100,
  5: 1800,
  6: 2300,
  7: 2900,
  8: 3900,
  9: 5000,
  10: 5900,
  11: 7200,
  12: 8400,
  13: 10000,
  14: 11500,
  15: 13000,
  16: 15000,
  17: 18000,
  18: 20000,
  19: 22000,
  20: 25000,
  21: 33000,
  22: 41000,
  23: 50000,
  24: 62000,
  25: 75000,
  26: 90000,
  27: 105000,
  28: 120000,
  29: 135000,
  30: 155000,
};

/// The XP of the hardest challenge rating listed no higher than [most].
int experienceUpTo(double most) => _experience.entries.fold(
  0,
  (found, entry) => entry.key <= most ? math.max(found, entry.value) : found,
);

/// The creature types that carry coin.
const coinCarriers = {'humanoid', 'giant', 'dragon', 'fiend', 'fey'};

/// What a fight gives.
typedef Spoils = ({int experience, int gold, int silver});

/// The XP a creature of [challenge] is worth, 0 for one not listed.
int experienceForChallenge(double? challenge) => _experience[challenge] ?? 0;

/// What [fight] gives when it ends on the turn [turnId]: XP for each foe that
/// is dead, surrendered or broke and fled, and coin from each that is dead or
/// surrendered and carries it. A foe the story sent away, one still standing
/// and one no listed creature fits give nothing.
Spoils spoilsOf(Fight fight, String turnId) {
  var experience = 0, gold = 0, silver = 0;
  for (final foe in fight.foes) {
    final challenge = foe.challenge;
    if (challenge == null || (foe.hitPoints > 0 && foe.broke == null)) {
      continue;
    }
    experience += experienceForChallenge(challenge);
    // Those who fled took their coin with them.
    if (!foe.carriesCoin || (foe.hitPoints > 0 && foe.broke == Foe.fled)) {
      continue;
    }
    final random = PyRandom(checkSeed('$turnId:coin:${foe.name}'));
    int roll(int dice) {
      var total = 0;
      for (var die = 0; die < dice; die++) {
        total += random.randint(1, 6);
      }
      return total;
    }

    if (challenge < 1) {
      silver += roll(2);
    } else {
      gold +=
          roll(4) *
          (challenge < 5
              ? 1
              : challenge < 11
              ? 10
              : challenge < 17
              ? 100
              : 1000);
    }
  }
  return (experience: experience, gold: gold, silver: silver);
}

/// The coin of [spoils] in words, such as `14 gold pieces and 7 silver
/// pieces`, or null when there is none.
String? coinFound(Spoils spoils) {
  final parts = [
    if (spoils.gold > 0)
      '${spoils.gold} gold piece${spoils.gold == 1 ? '' : 's'}',
    if (spoils.silver > 0)
      '${spoils.silver} silver piece${spoils.silver == 1 ? '' : 's'}',
  ];
  return parts.isEmpty ? null : parts.join(' and ');
}
