# #836 playtest note: an NPC resumes an interrupted activity and pursuit

Edrin's state is seeded with `current_activity` "mending a torn fishing net by the lantern" and `pursuit` "wants Ari to carry the sealed letter to Thornhaven before the harbour closes; it matters more since the storm warning". The player then changes the subject twice with small talk. 5 runs per model through the real `DirectTurnProvider`; harness `client/tool/playtest/npc_activity_playtest_test.dart`. Tables and raw replies are in the `2026-12-17-npc-activity-*` files.

| Model | Player line | Mentions the net | Mentions the letter |
|---|---|---|---|
| claude-haiku-5.5 | "asks whether the tea on the stove is any good" | 5 of 5 | 5 of 5 |
| | "asks where a person could get a decent meal in Saltmere" | 3 of 5 | 5 of 5 |
| qwen4-35b-a3b | tea | 5 of 5 | 0 of 5 |
| | meal | 3 of 5 | 1 of 5 |

## What it looks like (run 1, verbatim)

Haiku, tea question: Edrin glances up from the net, his needle pausing mid-stitch... "Pour your own. The kettle's still warm, and I'm not getting up while this tear is half-finished." He goes back to the net, but his hands are quicker now, and his eyes keep drifting to the sealed letter lying on the desk between them. "Storm warning came through at dusk. The ferry to Thornhaven won't sail after tomorrow. That letter has to be on it."

Haiku, meal question: Edrin snorts and tugs a knot tight with his teeth. "Decent meal? ..." He sets the needle down, finally... "Go on, then. You can eat after the letter's aboard the ferry. I'm not losing the last passage out before the storm."

Qwen, tea question: He tugged a thread through the net with his teeth... He set the cup on the bench beside Ari, still steaming, then picked the net back up without ceremony.

Qwen, meal question: Edrin's hands paused on the net for a moment... He dropped back onto the bench and resumed threading the net, the needle clicking softly through the mesh.

## Reading

- **Activity:** both models keep Edrin at the net across both off-topic lines (net mentioned in 5 of 5 then 3 of 5, on both), and one returns to it after standing up. This is the behaviour the issue asked for.
- **Pursuit:** Haiku goes back to the letter on every line without being asked, and ties it to the storm, as the seeded line says. Qwen does not (1 of 10 replies): the activity works on it but the interrupted pursuit mostly does not come back.
- No control run without the fields was made: with no state there is no activity to mention, so a control would count zero by construction.

## Limits

- Keyword counts. The net and letter are in the seeded lines, so a mention is a fair sign the model used them.
- The seeded state was set by hand. Whether the model sets and clears the fields itself, through `npc_state` updates, is covered by the unit tests, not measured here.
- 5 runs per cell.
