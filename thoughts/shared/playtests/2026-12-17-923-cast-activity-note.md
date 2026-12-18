# #923 cast NPC activity and pursuit: playtest note

Harness: `client/tool/playtest/cast_activity_playtest_test.dart`. Bram, a cast
member, has `current_activity` "splicing a frayed mooring rope on the quay" and
`pursuit` "wants to find out who cut the harbour chain last night, and suspects
the salvage crew". Narrative campaign, 5 runs per model. The player makes small
talk with Bram twice (tea; where to eat), then tells him something that
changes the scene (a skiff slipped out at dawn; the salvage crew rowed after it).
Mentions are keyword counts; the raw replies are saved beside the reports
(`2026-12-17-cast-activity-*-raw.md`).

## Does the cast member carry on after the subject changes?

| Model | Small talk | Mentions the rope | Mentions the chain or salvage crew |
|---|---|---|---|
| Haiku 5.5 | tea | 5 of 5 | 5 of 5 |
| Haiku 5.5 | where to eat | 5 of 5 | 2 of 5 |
| Qwen 35B | tea | 5 of 5 | 0 of 5 |
| Qwen 35B | where to eat | 4 of 5 | 2 of 5 |

(An earlier Haiku run of the first version, with no change turn, gave 5 of 5 and
5 of 5 on both lines; the 2 of 5 above is run-to-run variation, not a change in
the prompt.)

Example (Haiku, tea question): "Bram glances up from the mooring rope, his thick
fingers still working the frayed strands... 'I'm not in the habit of sharing with
strangers who ask about the harbour chain.'" Example (where to eat): "...Then he
returns to his splicing, though his eyes flick once toward the harbour chain's
empty winch".

Reading: the activity is carried on almost every time by both models. The
pursuit comes back less often with a cheaper model and a question that has no
link to it (Qwen on tea: 0 of 5), which matches the #836 result for the primary
NPC. Without the lines in the prompt the model has no way to mention a rope.

## Can the model set the lines itself?

After the change turn (Bram drops the rope and hurries to the lookout), the
saved lines were:

| Model | Lines changed | Unchanged | Cast proposals refused |
|---|---|---|---|
| Haiku 5.5 | 5 of 5 | 0 | 0 |
| Qwen 35B | 3 of 5 | 2 | 0 |

Haiku example: activity "Scanning the open water from the lookout for the skiff
with gull-wing sails." with a pursuit updated to "Wants to prove the salvage crew
cut the harbour chain, and to learn who sent them out at dawn." Qwen left the
old rope line in 2 of 5 runs, though the narration had Bram leave it.

Cost: about 15 requests per model, a few cents in all.

## Limits

Five runs, two models, keyword counts, one scene. The cast's prompt text grows by
about 136 tokens (the contract) when a campaign has a cast.
