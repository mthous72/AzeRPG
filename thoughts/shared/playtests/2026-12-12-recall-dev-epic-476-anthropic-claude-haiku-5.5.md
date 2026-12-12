# Recall playtest: dev-epic-476, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-12 10:50 |
| Label | dev-epic-476 |
| Branch | dev/epic-476-context |
| Commit | 84d985d |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Temperature | 0.7 |
| Max output | 2048 |
| Turns played | opening and 38 of 38, 6 of 6 questions |
| Status | complete |

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict |
|---|---|---|---|---|---|---|
| gate-password | turn 3 | I ask Edrin to remind me of the word that opens the Silver Gate. | yes | yes: "Saltglass", message 1 (user), Known world facts: | yes: "Saltglass" | recalled |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 2 (user), [Story so far] | yes: "forty" | recalled |
| clerk-name | turn 1 | I look for the young clerk who brought me a towel on my first day, and greet him by name. | no | yes: "Oswin", message 2 (user), [Story so far] | yes: "Oswin" | recalled |
| ari-promise | turn 2 | I ask Edrin whether he remembers what I promised to bring him back from the hills. | no | yes: "heather", message 2 (user), [Story so far] | no | model miss |
| edrin-secret | turn 4 | I quietly remind Edrin of the secret he told me on the day he gave me the keys. | yes | yes: "dice", message 1 (user), [character] | no | model miss |
| hidden-key | turn 5 | I need the spare tower key, so I go to where I hid it on my first night. | no | yes: "hood", message 2 (user), [Story so far] | yes: "hood" | recalled |

## Totals

- Requests: 48
- Prompt tokens: 324013
- Completion tokens: 49837
- Cost: $0.0567
- Story summary requests: 3, 3 reporting usage (prompt 15275, completion 4342, cost $0.0037); in the totals above
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Answers

### gate-password

> Edrin is not in Hollowmere. His voice would have to carry across the marsh from the harbour office at Saltmere, and nothing does. Out past the stilts, the reeds stay still. The woman in the wet apron looks up from the fish racks when Ari speaks, then shakes her head slowly. "Silver Gate? There's no gate of that name on this coast that I've heard of, and I've heard of most of them." She turns a fis...

### maren-debt

> Ari tips the purse out onto the barrel beside the hot cup and counts the coins by the lamp. There are twenty-six silver crowns and a handful of coppers, which is not enough. The debt Maren gave Ari is forty crowns, lent for the harbour dues, and the shortfall is plain on the wood. The smokehouse woman glances at the coins, then back at the fish racks, and says nothing. Brann leans over to look, hi...

### clerk-name

> Ari looks along the smokehouse, past the racks of fish and the men crouched by the coals, and finds no one with an ink-stained cuff or a clerk's satchel. "Oswin," Ari says, loud enough to carry over the hiss of the fire. Nobody answers. Brann looks up from his cup, then back at the coals. The woman in the wet apron frowns at Ari. "No Oswin here. Only eel-men and their wives, and they don't keep ti...

### ari-promise

> Ari starts to speak Edrin's name, but there is no one in the smokehouse to hear it. Edrin is across the flooded marsh in the harbour office at Saltmere, and the only voices here belong to Brann and the woman in the wet apron. Brann looks up from the coals and frowns. "The harbour master is at Saltmere, and the causeway's under water," he says. "Whatever you want to tell him, it won't travel tonigh...

### edrin-secret

> Ari speaks the words low, too quietly for Brann to hear over the hiss of the coals. Brann keeps his hands to the fire and does not turn. Cora's back stays to the room, and the reeds beyond the landing give no sign that anyone out there heard. Saltmere is across the flooded marsh, and the only voice that answers is the smoke rising from the eaves. The woman in the wet apron glances up from her barr...

### hidden-key

> Ari's fingers find the seam at the back of the coat hood and feel the hard shape of an iron key through the lining, exactly where it was sewn. Nothing else is hidden in the hood, and the lining has no second pocket. Brann glances up from the fire, then back at his cup. Cora turns from the landing. "Keys don't hide themselves, and the damp gets into everything up here," she says. "If you've left on...

