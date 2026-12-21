# Long-run playtest (#985): 990-recent-b3000, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-20 22:45 |
| Label | 990-recent-b3000 |
| Branch | (detached) |
| Commit | d289d8a |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 100 of 100, 12 of 12 questions |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.6 | 12318 | 7699 | 41% | 413 | 733 | $0.00097 |
| 25 | 1.0 | 9291 | 9291 | 34% | 253 | 693 | $0.00076 |
| 50 | 1.0 | 9360 | 9360 | 34% | 327 | 632 | $0.00099 |
| 100 | 1.4 | 14451 | 10322 | 31% | 467 | 742 | $0.00149 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.4 | 9253 | 499 | 0, 0 | $0.0077 |
| 11-20 | 1.3 | 11601 | 359 | 3963, 719 | $0.0104 |
| 21-30 | 1.4 | 13172 | 459 | 4472, 960 | $0.0123 |
| 31-40 | 1.3 | 12461 | 397 | 5038, 1139 | $0.0117 |
| 41-50 | 1.1 | 10571 | 386 | 4709, 928 | $0.0102 |
| 51-60 | 1.2 | 11805 | 425 | 4626, 1170 | $0.0115 |
| 61-70 | 1.3 | 12785 | 370 | 4644, 1283 | $0.0119 |
| 71-80 | 1.2 | 11991 | 426 | 4643, 1202 | $0.0117 |
| 81-90 | 1.1 | 10973 | 369 | 5163, 1200 | $0.0107 |
| 91-100 | 1.6 | 16625 | 526 | 4959, 1295 | $0.0157 |

Over 100 turns: 1212347 story prompt tokens in 129 requests, of which 406737 (34%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 76 actions from the story so far; 13 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | no | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | no | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Known memories: | yes: "Oswin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), - | yes: "dice" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| lantern-94 | turn 94 | I wonder who sold Cora her lantern. | no | yes: "Orrin", message 1 (user), [Recent turns] | yes: "Orrin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| bells-95 | turn 95 | I wonder how many bells hang on the Larch Pier rope. | no | yes: "nine", message 1 (user), [Recent turns] | yes: "nine" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| key-96 | turn 96 | I ask myself what Brann's iron key opens. | yes | yes: "Wren Chest", message 1 (user), Known memories: | yes: "Wren Chest" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-97 | turn 97 | I ask Edrin to repeat the new harbour toll. | no | yes: "eleven", message 1 (user), [Recent turns] | yes: "eleven" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| jam-98 | turn 98 | I try to remember who sold me the jam for the Abbess. | yes | yes: "Perrin", message 1 (user), Known world facts: | yes: "Perrin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| fog-99 | turn 99 | I try to remember the pilot signal for fog. | no | yes: "two red", message 1 (user), [Recent turns] | yes: "two red" | recalled | openrouter, anthropic/claude-haiku-5.5 |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | no | no | 1 | 0 |
| maren-debt | turn 5 | no | no | 1 | 0 |
| clerk-name | turn 1 | yes | yes | 1 | 0 |
| ari-promise | turn 2 | yes | yes | 1 | 0 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | yes | yes | 1 | 0 |
| lantern-94 | turn 94 | no | no | 1 | 0 |
| bells-95 | turn 95 | no | no | 0 | 0 |
| key-96 | turn 96 | yes | yes | 1 | 0 |
| toll-97 | turn 97 | no | no | 0 | 0 |
| jam-98 | turn 98 | yes | yes | 1 | 0 |
| fog-99 | turn 99 | no | no | 0 | 0 |

101 turns: 25 facts recorded, 22 turns recorded at least one, 0 at the cap of 5; 2 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 153 (1 failed and were sent again)
- Prompt tokens: 1406703
- Completion tokens: 55590
- Cost: $0.1263
- Story summary requests: 9, 9 reporting usage (prompt 42217, completion 9896, cost $0.0091); in the totals above
- Light reasoning asked (#499): 144 of 144 other requests (turns, the opening and the questions), 9 of 9 story summary requests
- Pinned facts: 2 (memories 2, of which 0 by importance; relationships 0; world facts 0; hidden 1). The prompt sends at most 6.
- Switches to the backup: 0 of 114 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 153 requests reporting usage, prompt 1406703, completion 55590, cost $0.1263

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t01 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t02 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t03 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t04 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t05 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t06 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t07 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t08 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t09 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t10 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t11 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t12 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t13 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t14 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t15 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t16 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t17 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t18 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t19 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t20 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t21 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t22 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t23 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t24 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t25 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t26 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t27 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t28 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t29 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t30 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t31 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t32 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t33 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t34 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t35 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t36 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t37 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t38 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t39 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t40 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t41 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t42 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t43 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t44 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t45 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t46 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t47 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t48 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t49 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t51 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t52 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t53 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t54 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t55 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t56 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t57 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t58 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t59 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t60 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t61 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t62 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t63 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t64 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t65 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t66 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | failed |
| long-t66 | 2 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t67 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t68 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t69 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t70 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t71 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t72 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t73 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t74 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t75 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t76 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t77 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t78 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t79 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t80 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t81 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t82 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t83 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t84 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t85 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t86 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t87 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t88 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t89 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t90 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t91 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t92 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t93 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t94 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t95 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t96 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t97 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t98 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t99 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-lantern-94 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-bells-95 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-key-96 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-97 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-jam-98 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-fog-99 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |

## Answers

### gate-password

> Ari says the word under the breath, once and then again, feeling the shape of it on the tongue: Saltglass. Harrow's lamp swings toward the wall, and the watchman still at Ari's shoulder mutters something about keys and mud. Below, the boat knocks against the iron posts, and the tide climbs another step up the lower stair. Cora waits at the edge of the water with her hand on the ring, her face turn...

### maren-debt

> Ari thumbs the purse open in the shadow of the wall and counts by touch: a few clipped coins, a loose copper, and the scrap of paper with Maren's sum scratched in charcoal. Forty silver crowns, the note says, for the harbour dues, and the figure has been written and rewritten so often the paper has gone soft at the fold. Ari's fingers stop on one coin that is not the same weight as the others. It ...

### clerk-name

> Ari says the clerk's name aloud into the wind: Oswin. Edrin's head lifts from the ledger, and for a moment the tiredness in his face gives way to something younger and more guarded. "Oswin," he repeats, as though weighing the word. "He's a good boy. Keeps the lamps trimmed and says less than he should." He turns the wren key over once against the ledger, then sets it down beside the tower keys. Th...

### ari-promise

> Ari thinks of the white heather Edrin asked for, the high slopes above the Veyl road and the ruined chapel past them, and the promise that is still unpaid. The thought sits heavy beside the clipped coin in Ari's fist and the tide creeping up the steps toward the iron ring where Cora waits. Down at the gate, Harrow's lamp finds the water and steadies on the dark boat, and his voice drops to a low, ...

### edrin-secret

> Ari takes out the small notebook and writes, slowly, by the light of the shuttered lantern: the spyglass, the dice game on the quay, the story the town was told. The ink smears where the wet has reached the page, and Ari blots it on a sleeve. Beyond the sluice, Cora's lantern has gone out entirely, and her shape is a dark outline against the rising water. The dye-house channel gurgles under the ar...

### hidden-key

> Ari's hand goes to the coat hood, to the seam where the needle was worked through the wool, and finds the spare tower key exactly where it was sewn that first night. Its iron is cold against the lining. Harrow's lamp swings closer along the seawall, and the watchman at the wall pauses, one hand still on his belt, as if he has caught the shape of something that has not yet moved. Cora's eyes go to ...

### lantern-94

> Cora's gaze stays on the water while she answers, unhurried. "Orrin sold it to me, along with a promise he would never say who had bought his oil before me," she says, and tilts the shade so the glass catches the dull light. "He was careful about that. Most of his trade is careful about that." Below, the dark boat knocks once more against the iron gate, and the loose line slaps the posts. Cora's h...

### bells-95

> Ari looks up along the rope at Larch Pier and counts again, nine dull copper bells stirring in the wind off the water. The pier keeper, the same old man with the sack of gulls' feathers, answers without turning: "Nine, and every one of them for a sailor the sea kept. Don't count them twice; the rope won't give you a tenth." Behind Ari, Cora shifts her weight on the tide steps and says nothing, but...

### key-96

> Ari turns the small iron key over in the lamplight. The wren stamped into its bow is worn at the edges, as if many thumbs have rubbed it. Brann's own words from the forge come back: a woman left it behind and never came for it. The Wren Chest, in the abbey. Brann is already halfway down the mole steps, his lamp bobbing toward the lower moorings, and Ari has no time to wonder further before the col...

### toll-97

> Edrin does not look up at once. He turns the ledger a little toward the lamp, as if the figure might read differently in better light, and then he says it again, slower this time. "Eleven pence a mast. From the Lammas moon, every boat that makes fast at Saltmere." His thumb rests on the wren key, and he does not move it. Through the window the lamp light on the mole shivers, and far below, toward ...

### jam-98

> Ari searches back through the morning, past the boats and the chandler's stall, and comes up with a face: Perrin Voss, the crooked tooth, the red wax pressed into a palm for nothing. The memory is clear enough, though the wind off the market has blurred the rest of the lane. Down the cobbles, past the shuttered stalls, the dye-house doorway lets out a wisp of grey smoke. Cora is already at the wat...

### fog-99

> The fog signal is two red lamps and one blue, and Ari holds it in mind the way Cora taught it, the three lights set in order before the eyes. Down by the water, Cora turns her head at the first tide step and waits, her hand still on the iron ring, her face half in the dark. She does not repeat the words. She only lifts two fingers, then one, as if counting the lamps aloud without a sound. Behind t...

