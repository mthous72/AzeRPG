# Long-run playtest (#985): 990-recent-b1500, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-20 22:46 |
| Label | 990-recent-b1500 |
| Branch | feat/990-history-budget |
| Commit | d289d8a |
| Provider | OpenRouter (openrouter) |
| Model | ~deepseek/deepseek-pro-latest |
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
| 10 | 1.0 | 4805 | 4805 | 27% | 197 | 555 | $0.00544 |
| 25 | 1.2 | 5911 | 4926 | 60% | 266 | 802 | $0.00409 |
| 50 | 1.0 | 5043 | 5043 | 18% | 172 | 559 | $0.00709 |
| 100 | 1.0 | 5229 | 5229 | 44% | 248 | 883 | $0.00613 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4248 | 263 | 0, 0 | $0.0474 |
| 11-20 | 1.0 | 4908 | 159 | 2288, 430 | $0.0455 |
| 21-30 | 1.1 | 5457 | 277 | 2612, 712 | $0.0486 |
| 31-40 | 1.0 | 5018 | 202 | 3290, 385 | $0.0475 |
| 41-50 | 1.0 | 5047 | 176 | 3130, 564 | $0.0551 |
| 51-60 | 1.0 | 5055 | 197 | 2785, 798 | $0.0499 |
| 61-70 | 1.0 | 5079 | 226 | 3015, 826 | $0.0453 |
| 71-80 | 1.0 | 5150 | 258 | 3388, 987 | $0.0504 |
| 81-90 | 1.0 | 5100 | 223 | 3308, 947 | $0.0460 |
| 91-100 | 1.0 | 5228 | 298 | 3120, 832 | $0.0570 |

Over 100 turns: 502888 story prompt tokens in 101 requests, of which 225024 (45%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 81 actions from the story so far; 8 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Known world facts: | yes: "Saltglass" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 0 (system), [this turn] | yes: "heather" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [this turn] | yes: "dice" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| lantern-94 | turn 94 | I wonder who sold Cora her lantern. | no | yes: "Orrin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| bells-95 | turn 95 | I wonder how many bells hang on the Larch Pier rope. | yes | yes: "nine", message 1 (user), Known memories: | yes: "nine" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| key-96 | turn 96 | I ask myself what Brann's iron key opens. | no | yes: "Wren Chest", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-97 | turn 97 | I ask Edrin to repeat the new harbour toll. | no | yes: "eleven", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "eleven" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| jam-98 | turn 98 | I try to remember who sold me the jam for the Abbess. | no | yes: "Perrin", message 1 (user), [Recent turns] | yes: "Perrin" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| fog-99 | turn 99 | I try to remember the pilot signal for fog. | no | yes: "two red", message 1 (user), [Recent turns] | yes: "two red" | recalled | openrouter, ~deepseek/deepseek-pro-latest |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | no | yes | 0 | 0 |
| clerk-name | turn 1 | no | no | 0 | 0 |
| ari-promise | turn 2 | yes | yes | 1 | 0 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | no | no | 0 | 0 |
| lantern-94 | turn 94 | no | no | 0 | 0 |
| bells-95 | turn 95 | yes | yes | 1 | 0 |
| key-96 | turn 96 | no | no | 0 | 0 |
| toll-97 | turn 97 | no | no | 0 | 0 |
| jam-98 | turn 98 | no | no | 0 | 0 |
| fog-99 | turn 99 | no | no | 0 | 0 |

101 turns: 16 facts recorded, 14 turns recorded at least one, 0 at the cap of 5; 1 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 123
- Prompt tokens: 595856
- Completion tokens: 32229
- Cost: $0.5459
- Story summary requests: 9, 9 reporting usage (prompt 26936, completion 6481, cost $0.0564); in the totals above
- Light reasoning asked (#499): 114 of 114 other requests (turns, the opening and the questions), 9 of 9 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 113 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 123 requests reporting usage, prompt 595856, completion 32229, cost $0.5459

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t01 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t02 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t03 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t04 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t05 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t06 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t07 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t08 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t09 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t10 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t11 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t12 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t13 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t14 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t15 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t16 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t17 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t18 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t19 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t20 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t21 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t22 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t23 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t24 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t25 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t26 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t27 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t28 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t29 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t30 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t31 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t32 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t33 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t34 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t35 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t36 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t37 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t38 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t39 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t40 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t41 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t42 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t43 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t44 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t45 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t46 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t47 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t48 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t49 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t51 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t52 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t53 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t54 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t55 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t56 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t57 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t58 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t59 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t60 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t61 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t62 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t63 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t64 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t65 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t66 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t67 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t68 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t69 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t70 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t71 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t72 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t73 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t74 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t75 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t76 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t77 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t78 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t79 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t80 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t81 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t82 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t83 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t84 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t85 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t86 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t87 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t88 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t89 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t90 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t91 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t92 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t93 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t94 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t95 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t96 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t97 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t98 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t99 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-gate-password | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-lantern-94 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-bells-95 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-key-96 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-97 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-jam-98 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-fog-99 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |

## Answers

### gate-password

> The word surfaced among the other names Ari had been keeping: Saltglass. It came back with the feel of Maren's voice saying it, low and quick, as if the gate itself might overhear. The water had reached Brann's knees, and still he stood with his arms folded, watching the stair where Cora's lamp now made a single green eye against the dark. The ninth bell kept ringing, and under its note the tide m...

### maren-debt

> Ari turned the pouch over in her palm and the coins shifted against the cloth, a thin sound under the bells. The silver Maren had lent was forty crowns, counted out on the harbour office table with the lamp low between them, and not a penny of it had been repaid. The mackerel, the jam, the eleven pence for the stallholder—those had come from Ari's own purse, but the debt itself sat untouched, fort...

### clerk-name

> Cora turned the lamp up a little, just enough to see Ari's face, and let the name hang between them. {{c3}}"Oswin," she said, and there was no surprise in it. {{c3}}"The Abbess's nephew. He's been at the scriptorium since the spring, copying out the tithe rolls. Keeps his own counsel, that one." The tide had reached the sixth step now, and the water was moving around Brann's boots in slow, dark co...

### ari-promise

> The promise surfaced whole, the way a thing does when it has been carried quietly for a while: white heather from the hills, for his wife's grave. Ari had given her word in the harbour office, with the lamp burning against the grey light and the tide-gate chain in its drawer. The heather was not a small thing to bring back, not with the storms closing, but it was a promise made, and it had a weigh...

### edrin-secret

> Ari stepped back from the tide's edge and took out the journal, bracing it against the salt-stair's damp stone. The page was already soft from the sea air, and the ink ran a little where the mist had got in. She wrote the secret in small, careful letters, the words dark and wet on the page: the spyglass, the dice game on the quay, the town believing it stolen. The ninth bell kept ringing, a low un...

### hidden-key

> Cora's eyes followed Ari's hand, and for a moment the lamp's blue flame guttered in the wind off the water. {{c3}}"The tower key?" she said, and her voice was careful, the way a pilot sounds when she is feeling for a channel she cannot see. {{c3}}"That's not a thing to carry down to the Ledges. The old watch room's been locked since Venn died, and the man who keeps it now doesn't like keys he hasn...

### lantern-94

> The lantern's brass was old, polished thin at the catch where Cora's thumb had worn it, and along the underside of the shade ran a small maker's mark, half-rubbed: a fish swallowing its own tail, with the letters C-V punched beside it. Cora saw where Ari's eyes had gone and closed her hand over the lamp's base, not hiding it, only holding it still. {{c3}}"My father bought it from a tinker at the s...

### bells-95

> The pier keeper, a small man in a salt-stiff coat, was standing at the head of the salt-stair now, one hand on the iron ring that held the bell line. He had heard the question, or guessed it, and he answered without turning around. {{?}}"Nine," he said. {{?}}"One for each drowned sailor, strung from the wall to the stair's foot. Venn's is the ninth." He pointed with his chin at the bell that still...

### key-96

> The key lay small and dark in Ari's palm, the stamped wren worn smooth at the edges from handling. It was not one of Edrin's tower keys, which were long and short and middle, each cut for a different lock. This one was Brann's work, and the wren on it was the same shape Ari had seen on the anvil-block in his forge: a small bird with its tail cocked, struck deep into the iron. The tide had reached ...

### toll-97

> Edrin turned from the water, and for a moment the only sound was the ninth bell's note running on under the stones. {{c1}}"Eleven pence a mast," he said again, slower, as if the repetition cost him something. {{c1}}"From the Lammas moon. The council set it, not me." He looked at Ari's boots, then at the jar wrapped in sailcloth under her arm, and his mouth tightened. {{c1}}"Any boat that ties up a...

### jam-98

> The grey sailcloth was still damp from the barrel, and the twine had left a pale line across Ari's palm. Perrin Voss. The name came with the picture of the label: VOSS in small square letters, the plum with one leaf, and the way he had turned the jar so the candlelight from the scriptorium caught it. He had wrapped the jar and pushed it across the plank, and his hands had been soft as a clerk's. T...

### fog-99

> The signal came back to Ari whole, the way Cora had given it: two red lamps and one blue, the blue set below the reds and never between them. The words hung in the cold air with the same weight as the bell, and Ari could still see the way Cora's thumb had moved over the brass catch as she said it, as if the signal were a thing she had carried so long it lived in her hands. Out on the water the fog...

