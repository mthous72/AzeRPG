/// Experience points (#801): a campaign that levels up by experience keeps
/// the player character's XP, the story awards it, and reaching the next
/// level's threshold earns a level-up (see `LevelUpService`).
///
/// The XP is `experience_points` on the character's mechanical state, a
/// device-only field the story keeps (see `storyTrackedMechanicalKeys`) and
/// leaves out of the stored state until it is first awarded. A character
/// that has none has the XP its level starts at, so a character made at
/// level 3 begins with 900 XP, not 0.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

import 'models.dart';

/// The `change` of a `mechanical_change` proposal that awards XP to the
/// player character: its `amount` is a whole number above 0.
const experienceGainedChange = 'xp_gained';

/// The most XP one change may award.
const maxExperienceChange = 100000;

/// The most XP a character may have: 20th level's threshold is 355,000.
const maxExperience = 1000000;

/// The XP a character needs for level 1 to 20, from the SRD 5.2.1.
const experienceThresholds = [
  0,
  300,
  900,
  2700,
  6500,
  14000,
  23000,
  34000,
  48000,
  64000,
  85000,
  100000,
  120000,
  140000,
  165000,
  195000,
  225000,
  265000,
  305000,
  355000,
];

/// The XP a character needs to reach [level], which is held to 1 to 20.
int experienceForLevel(int level) =>
    experienceThresholds[level.clamp(1, experienceThresholds.length) - 1];

/// The level [experience] reaches: 1 to 20.
int levelForExperience(int experience) {
  var level = 1;
  for (var next = 2; next <= experienceThresholds.length; next++) {
    if (experience >= experienceThresholds[next - 1]) level = next;
  }
  return level;
}

/// [state]'s XP: what the story has awarded, else what its level starts at.
int experienceOf(MechanicalState state) =>
    state.experiencePoints ?? experienceForLevel(state.level ?? 1);

/// [state] with [amount] more XP. The total stops at [maxExperience].
MechanicalState awardExperience(MechanicalState state, int amount) =>
    state.copyWith({
      'experience_points': (experienceOf(state) + amount).clamp(
        0,
        maxExperience,
      ),
    });
