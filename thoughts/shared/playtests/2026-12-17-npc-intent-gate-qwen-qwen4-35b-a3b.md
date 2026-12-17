# #835 research gate: NPC intent candidates, qwen/qwen4-35b-a3b

Date 2026-12-17. The same moment asked 5 times (temperature 0.9), a separate intent call for two NPCs, Edrin and Brann. Harness `client/tool/playtest/npc_intent_gate_playtest_test.dart`.

| Check | Result |
|---|---|
| Replies that parse | 5 of 5 |
| Replies that meet every rule | 4 of 5 |
| Different goals across the rerolls | 50 |
| Different top-weighted actions across the rerolls | 10 of 10 |
| Seconds per call | 2.3, 2.9, 5.0, 1.9, 4.7 |
| Tokens | 1765 prompt, 4158 completion, cost $0.0015 |

## Problems per run

- 1: none
- 2: none
- 3: Edrin: two candidates start alike; Edrin: 1 not at the player
- 4: none
- 5: none

## Top-weighted action of each NPC, per run

- 1: Edrin: Edrin asks Ari whether she has booked passage on the northrun boat or means to make the crossing in some fishing skiff.
- 1: Brann: Brann steps fully into the room, sets a damp coil of rope on the desk beside the letter, and says the northrun lines are parted and the boat won't sail at all.
- 2: Edrin: Edrin slides the letter across the desk back toward Ari and says the eastern pier will be underwater by dawn, so she should take it now if she values her boots.
- 2: Brann: Brann glances at the door behind him and quietly asks Edrin whether his brother's boat came in from the northern crossing yet.
- 3: Edrin: Edrin refuses the letter, saying nothing leaves the harbour until he has personally seen the storm's eye pass the breakwater.
- 3: Brann: Brann blurt out that he saw lights go out on a boat beyond the breakwater an hour ago.
- 4: Edrin: He slides the letter across the desk back toward Ari and says the harbour will be closed by dawn, not first light.
- 4: Brann: He blurts that the south pier has already been pulled under and that no one should be going out by water at all.
- 5: Edrin: Edrin slides the letter toward Ari across the desk but places one finger on top of it, holding it in place.
- 5: Brann: Brann blurt out that the north pier just broke loose and two boats are still tied to it.
