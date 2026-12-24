# Issue #835: weighted NPC action draw

**Removed on 2026-12-24.** Three versions were played and none beat having no draw:
`docs/research/narration-variety.md`. Only the reader of draws saved by earlier versions is left.
What follows is the plan as it was built.

## Outcome
An optional per-campaign switch ("NPC actions", shown only with Advanced
features). When on, each turn first asks a cheap call for 3–5 weighted
candidate actions per present NPC. The engine reads them, draws one winner
with the turn's seed, and the narration prompt gets only the winner
(`Edrin does: …`). The draw is saved with the turn and shown in director notes.

## Research gate (the issue's own gate): passed
See `thoughts/shared/playtests/2026-12-17-835-npc-intent-note.md`.
Both models parsed the output, produced varied actions, and cost about $0.0005
a call. The #834 playtest showed NPCs still always answer, so the draw is
worth trying.

## Decisions made autonomously
- The engine enforces the strictness, not the prompt: 3–5 candidates, at
  least 2 that do not address the player, at most 1 that asks the player a
  question (extra askers are dropped, keeping the heaviest).
- An NPC the model lists with no candidates "carries on" (left out of the
  draw). This is a sound reading, not a failure.
- A goal's share is its heaviest method weight, split among its methods by
  weight, so splitting one goal into many methods does not make it likelier.
- Seed is `checkSeed('$turnId:npc-intent:$name')`. Regenerate uses a new turn
  ID, so it draws again; a same-ID retry draws the same.
- The setting is per campaign (`npc_intent:<id>`), off by default, and only
  works when Advanced features is on. An NPC the player names or speaks to gets
  no draw (added 2026-12-24, after a playtest found the draw made NPCs ignore the
  player: `docs/research/narration-variety.md`). It is cleared when a campaign is
  cleared, kept by safety copies.
- Stored as a non-authoritative `npc_intent` TurnOutcome in the turn row, so
  Undo removes it. No schema change, and it is not shown in checks or warnings.
- Failure never blocks a turn: an unreadable reply is asked once more, then
  the turn narrates normally. An HTTP error does the same. The failure is
  logged (`npc_intent_failed`).
- The intent call's usage is reported as a normal usage event, so it counts in
  the session cost.
- Max 4 NPCs per draw; downed NPCs are skipped; the primary NPC's
  `current_activity` (#836) is passed in.

## Limits
- One extra request per turn when on (about 2–5 s latency measured).
- Top-pick variety is lower than string variety suggests (Haiku repeated one
  top pick 4 of 5 times for one NPC); the weighted draw still spreads results.

## Tests
`test/npc_intent_test.dart` (19, parsing and draw maths) and
`test/npc_intent_turn_test.dart` (10, provider flow, fallbacks, journal, cost).
