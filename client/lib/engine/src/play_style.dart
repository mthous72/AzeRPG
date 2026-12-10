/// A campaign's play style: played with game mechanics (Rules) or as a
/// story alone (Narrative).
///
/// The backend has no play styles (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

/// How a campaign is played.
abstract final class PlayStyle {
  /// Narrative checks, ability scores, hit points and conditions. The
  /// default, and every campaign made before play styles.
  static const rules = 'rules';

  /// No game mechanics: the story alone resolves what happens.
  static const narrative = 'narrative';

  static const values = [rules, narrative];
}

/// The text a Narrative campaign's prompt has in place of the rules layer.
const narrativeInstructions =
    'This campaign is played as a story, with no game mechanics. '
    'Resolve every action through the story alone, never through dice, checks, hit points, conditions, '
    'ability scores or other game statistics, and never mention them in the narration.';
