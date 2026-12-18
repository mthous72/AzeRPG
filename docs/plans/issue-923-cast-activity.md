# Issue #923: current activity and pursuit for the cast

## Outcome
A member of the campaign's cast (and every NPC but the first in a game master
story) can have the two lines the primary NPC got in #836: `current_activity`
and `pursuit`. A `cast_activity` proposal sets or clears them, the prompt's
cast text gives them back with a rule to carry on, and the cast screen shows
them.

## Decisions made autonomously
- **Where they live: the member's mechanical state row.** The story already
  keeps one such row per character per campaign (`EngineStateStore`), saves it
  with each turn, rolls it back on Undo, and bundles it. Adding two optional
  device-only fields (`current_activity`, `pursuit`, 200 characters, omitted
  while unset, listed in `storyTrackedMechanicalKeys` so a card edit cannot
  overwrite them) is the death-save/XP pattern again: a state without them is
  byte for byte what it was, so there is no schema version step, the parity
  fixtures are untouched (two entries in `_deviceOnly`) and old campaigns and
  bundles load with them empty. A separate state row would have needed a new
  table, bundle section and Undo path for two strings.
- **A new `cast_activity` proposal, not a `character` field on `npc_state`.**
  `npc_state` is validated against the primary NPC's whole state schema and
  parity-tested; a `character` field would change that shape for one device-only
  use. A separate type has its own small, strict payload (`character`,
  `current_activity`, `pursuit`), its own rejections, and is listed in
  `knownTurnProposalTypes` so it is not logged as unknown.
- **Rules.** The name must be another NPC of the cast (the primary NPC's lines
  stay in its NPC state); text only, at most 200 characters after trimming;
  an empty line clears it; unknown fields, a missing name or neither line
  refuse the whole proposal; a change that changes nothing is neither applied
  nor refused; at most 6 are applied a turn. Rejections are fixed words and are
  logged as `cast_activity_rejection_reasons` (#916 style).
- **Prompt.** `castText` lists "Doing now:" and "Pursuing:" on a member's line
  only when set, for members in the scene and others. The instruction to set
  them, with the carry-on rule, is `castActivityContract`, added to the cast
  text, so it costs tokens only for a campaign that has a cast, not in the fixed
  prefix of every campaign. In the long-campaign baseline (which has a cast) the
  next prompt grows from 6,499 to 6,635 tokens (+136); the baseline is
  regenerated.
- **Mechanics and activity in one turn.** `_castActivity` starts each member
  from the state the mechanics left them in, and the turn saves one row per
  member with both, so a turn that hurts Bram and sets his activity keeps both.
- **Applies in Narrative campaigns too.** Their mechanical rows are otherwise
  unused; the lines are not mechanics.
- **Cast screen.** The tile shows the status line (not in Narrative campaigns)
  and then "Doing now" and "Pursuing" lines when set.

## Tests
`test/cast_activity_test.dart` (18: apply, replace, clear, cap, refusals,
state round trip, story keeps lines over the card, prompt text, a played turn
that saves the lines, feeds the next prompt and is undone, a refused proposal,
mechanics plus activity, the cast service) and a widget test in
`test/campaign_cast_test.dart`. `upgrade_fixtures_test.dart` unchanged and
green. Playtest: `thoughts/shared/playtests/2026-12-17-923-cast-activity-note.md`.
