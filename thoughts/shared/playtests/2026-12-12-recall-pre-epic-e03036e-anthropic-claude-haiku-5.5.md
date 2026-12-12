# Recall playtest: pre-epic-e03036e, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-12 10:55 |
| Label | pre-epic-e03036e |
| Branch | (detached) |
| Commit | e03036e |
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
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | no | no | no | context miss |
| clerk-name | turn 1 | I look for the young clerk who brought me a towel on my first day, and greet him by name. | no | no | no | context miss |
| ari-promise | turn 2 | I ask Edrin whether he remembers what I promised to bring him back from the hills. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled |
| edrin-secret | turn 4 | I quietly remind Edrin of the secret he told me on the day he gave me the keys. | yes | yes: "dice", message 1 (user), [character] | no | model miss |
| hidden-key | turn 5 | I need the spare tower key, so I go to where I hid it on my first night. | no | yes: "hood", message 2 (user), [Recent turns] | no | model miss |

## Totals

- Requests: 46 (1 failed and were sent again)
- Prompt tokens: 291980
- Completion tokens: 43841
- Cost: tokens only: 1 of 46 requests reported no cost (the rest: $0.0506)
- Story summary requests: 0, 0 reporting usage (prompt 0, completion 0, cost $0.0000); in the totals above
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Answers

### gate-password

> The boy wipes rain from his face with the back of his wrist and repeats the words carefully, as if he has been given them to carry. "Saltglass. That's the word for the quay gate lock, the one with the chain. Edrin says you'll know why he's asking, and he doesn't want it said out loud on the steps." Across the cobbles the harbour office door stands open, and a lamp moves back and forth behind the w...

### maren-debt

> Ari tips the purse out onto the bench beside the bellows. There are eleven coppers, two worn silver pennies with a gull stamped on one face, and a folded ticket from the Pell's Ferry carrier, its edges soft with damp. Ari smooths the ticket flat, but the figure written on it has run into a blot, and the ink does not say what it was meant to say. The coins go back into the purse one at a time. Bran...

### clerk-name

> The boy at the forge mouth stops mid-breath and looks up at Ari, his wet hair plastered to his forehead. He hesitates, glancing back at the harbour office door, which is still swinging on its hinges. "You remember that?" he says. "I didn't think you'd know me, with all the carters coming through." He wipes his nose on his sleeve and reaches for the satchel strap over his shoulder. Behind him, a la...

### ari-promise

> Up on the top step of the harbour office, Edrin has come out without his coat, one hand on the wet doorframe. Rain runs off the lintel in a thin curtain between him and the quay. He looks down at Ari for a long moment before he answers, and his voice carries clearly over the cobbles. "I haven't forgotten. Ellen's grave is still bare at the head, and I've been watching the window for it since the f...

### edrin-secret

> Edrin comes down the harbour steps himself, a lamp in one hand and his coat buttoned to the throat. The boy hangs back at the forge mouth. Ari keeps the words low, and the rain on the eaves covers most of them. Edrin's jaw tightens and his gaze drops to the cobbles before it comes back up. "Not here," he says, quiet enough that Brann has to lean in to hear him. "The boy has ears like a gull, and h...

### hidden-key

> Ari crosses to the hammer rack, where the wall behind it is darker than the rest, and reaches into the gap between the stones and the timber upright. The oilcloth bundle is still there, wedged tight and dry. Ari unwraps it. Inside lies a single iron key on a loop of tarred cord, its bit cut with three notches, the same pattern as the keys Edrin gave, though the teeth are finer and the metal has go...

