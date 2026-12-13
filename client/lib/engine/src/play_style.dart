/// A campaign's play style: played with D&D 5e's game mechanics, or as a
/// story alone with no dice. The player reads them as "D&D 5e" and
/// "Story (no dice)" (#668); the stored values stay `rules` and
/// `narrative`, so existing campaigns, exports and imports are unchanged.
///
/// The backend has no play styles (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

/// How a campaign is played.
abstract final class PlayStyle {
  /// D&D 5e, shown as "D&D 5e": dice checks, ability scores, hit points
  /// and conditions, using the 5e SRD. The default, and every campaign made
  /// before play styles. Named `rules` before other rule systems (#669);
  /// the stored value stays.
  static const rules = 'rules';

  /// Shown as "Story (no dice)": no game mechanics, the story alone
  /// resolves what happens.
  static const narrative = 'narrative';

  static const values = [rules, narrative];
}

/// The text a Story (no dice) campaign's prompt has in place of the rules layer.
const narrativeInstructions =
    'This campaign is played as a story, with no game mechanics. '
    'Resolve every action through the story alone, never through dice, checks, hit points, conditions, '
    'ability scores or other game statistics, and never mention them in the narration.';
