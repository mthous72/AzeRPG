# Issue #698: Heat level for Explicit mode

## Goal
A `heat` setting under Explicit mode that tells the model how to write intimate scenes. Today Explicit mode only removes limits (`content_limits.dart` `contentLimitsText`), so models use a tame default.

## Changes
1. `client/lib/engine/src/content_limits.dart`
   - `abstract final class Heat { sensual, explicit, intense; values; defaultHeat = explicit }`.
   - `ContentLimits.heat` (String). Read in `fromJson` (unknown/missing -> default), written in `toJson` only while `explicitMode` is on and heat is not the default, kept in `copyWith`, `==`, `hashCode`, `isContentLimitsJson`.
   - `contentLimitsText`: in the explicit-mode branch, after the themes and before the adults-only rule, add the level's block. Adults-only rule stays last and unconditional.
   - Level blocks (short, 3 to 5 lines): write intimate scenes in full, never summarise or cut away; match each character's voice; physical and sensory detail; escalate with the player; no disclaimers or moralising. Sensual: direct but not graphic. Explicit: graphic, plain anatomical words. Intense: as Explicit, plus coarse language and dirty talk in dialogue, longer scenes.
2. `client/lib/screens/widgets/explicit_mode_section.dart` (+ `content_limits_editor.dart` plumbing): a three-option selector shown only while the switch is on. Same on the new-campaign page and play-screen dialog; applies from the next turn.
3. `playableContentLimits`: a build without Explicit mode already resets to defaults; heat is dropped with it.
4. Docs: `docs/platform-support.md` (Content limits), `docs/architecture/portable-bundle.md` (`heat` field, older builds ignore it).
5. Tests (`client/test/explicit_mode_test.dart`): defaults and round-trip; heat not stored while explicit mode is off or at default; unknown value reads as default; each level's text present and adults-only rule always last; non-explicit text unchanged; bundle validation accepts/rejects.

## Decisions Made Autonomously
- Default level is Explicit (matches what a player turning the mode on expects). Revisit if Sensual is preferred.
- Heat text goes only in story turns. Outline and story-map requests share `contentLimitsText`, so a `includeHeat` parameter (default false) is used by the turn path only; outlines do not need it.
- Stored under `content_limits.heat`, no bundle version bump (same approach as `explicit_mode`).

## Verification
Automated: `pwsh tools/check.ps1` in the worktree. Manual: a model test at each level on DeepSeek and an Anthropic model (playtest keys, env var only) to confirm the register changes; I will report it, not tick it.
