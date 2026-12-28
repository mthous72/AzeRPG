/// An NPC's attitude toward the player character, and what it does to a check
/// that tries to sway them (#1131).
///
/// SRD 5.2.1 (rules glossary, Attitude): a check to influence a Friendly
/// creature has advantage, and one to influence a Hostile creature has
/// disadvantage. Anyone else is Indifferent. Reading the attitude from the
/// relationship score, and where the two start, is AzeRPG's own.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'check_advantage.dart';
import 'models.dart' show AdvantageState;

/// At this score or above the NPC is friendly.
const friendlyFrom = 0.5;

/// At this score or below the NPC is hostile.
const hostileFrom = -0.5;

/// What [score], from -1 to 1, gives a check to sway [name], or null when
/// they are indifferent or have no score.
AdvantageSource? attitudeSource(String name, double? score) {
  if (score == null) return null;
  if (score >= friendlyFrom) {
    return AdvantageSource(AdvantageState.advantage, '$name is friendly');
  }
  if (score <= hostileFrom) {
    return AdvantageSource(AdvantageState.disadvantage, '$name is hostile');
  }
  return null;
}

/// Asks the check decision whom a Charisma check tries to sway; [names] are
/// those whose attitude would change the roll.
String swayRequest(List<String> names) =>
    'When the check is Charisma to persuade, deceive, intimidate or entertain one of these, also add "sways" inside "check" with that name: ${names.join(', ')}. When it is aimed at anyone else, leave it out.';
