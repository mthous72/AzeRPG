# Issue #917: warn the player when a mechanical proposal is rejected

## Outcome
Each mechanical proposal the engine refuses becomes one engine continuity
warning (`WarningSource.engine`), built in `continuityWarnings` beside the
missing-condition warning, so it is saved with the turn and shown after the
narration by the existing path. Example: "The story took an item from Mira, but
the engine did not apply it: the character does not have it."

## Decisions made autonomously
- Wording is a fixed phrase per change type, then ", but the engine did not
  apply it: " and the engine's own `ProposalRejection.problem`. The only
  dynamic text is the character's name from the campaign, resolved by a new
  `rejectedCharacterName` (so the model's spelling is never echoed). A change
  naming no character of the campaign reads "a character"; an unknown change
  type reads "changed" (the `mechanicalChangeWord` from #916).
- Cap: `maxRejectedChangeWarnings = 3` per turn, the same as the model's
  warnings. Identical messages (two lost items with the same reason) count as
  one. All refusals are still counted and logged (#916).
- A proposal that changes nothing (already applied, a condition already
  present) is neither applied nor rejected in the engine, so it never reaches
  this list and shows none. No code needed; a test pins it.
- Narrative campaigns and turns with no mechanics have no `mechanics`, so no
  warnings. Game master NPCs (keyed by name) resolve by name.
- Nothing about what is rejected, and no retry or repair, changes.

## Tests
`test/rejected_change_warnings_test.dart` (engine: spend, item loss, gold,
NPC naming, unknown character, unknown change type, applied or no-change shows
none, reason text never shown, cap and dedupe) and one direct-turn test in
`test/continuity_warnings_test.dart` (shown and saved with the turn).
