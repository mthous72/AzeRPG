# #835 research gate: NPC intent candidates, anthropic/claude-haiku-5.5

Date 2026-12-17. The same moment asked 5 times (temperature 0.9), a separate intent call for two NPCs, Edrin and Brann. Harness `client/tool/playtest/npc_intent_gate_playtest_test.dart`.

| Check | Result |
|---|---|
| Replies that parse | 5 of 5 |
| Replies that meet every rule | 5 of 5 |
| Different goals across the rerolls | 44 |
| Different top-weighted actions across the rerolls | 10 of 10 |
| Seconds per call | 4.7, 4.9, 4.6, 4.7, 4.7 |
| Tokens | 2390 prompt, 4319 completion, cost $0.0024 |

## Problems per run

- 1: none
- 2: none
- 3: none
- 4: none
- 5: none

## Top-weighted action of each NPC, per run

- 1: Edrin: Edrin unlocks a drawer, pulls out an old brass compass, and presses it into Brann's hands without explaining why.
- 1: Brann: Brann edges forward and blurts out that he has heard the harbour bell ringing on its own, then looks around as if hoping someone will laugh.
- 2: Edrin: Edrin strides to the shuttered window, unlatches it a crack to test the wind, and lets a gust blow the lamp flame sideways.
- 2: Brann: Brann blurts out that his cousin's boat went missing last winter in weather like this, then clamps his mouth shut and looks at the floor.
- 3: Edrin: Edrin opens a drawer, takes out an old brass tide-clock, and sets it on the desk without a word, its hands already pointing toward the dark hours.
- 3: Brann: Brann blurts out that his cousin's boat went missing in a storm like this, then goes red and stares at his cap.
- 4: Edrin: Edrin takes a brass key from his coat, unlocks a drawer, and pulls out an old storm-warning ledger filled with the names of boats lost in early mornings.
- 4: Brann: Brann tugs his cap, mutters an apology for interrupting, then slips back out into the wind-gusted yard.
- 5: Edrin: Edrin lifts the net, finds a second tear near the cork line, and begins stitching it again without a word, as if the decision is already settled.
- 5: Brann: Brann blurts out that his cousin's boat went missing last winter off the point, then looks down, wishing he hadn't spoken.
