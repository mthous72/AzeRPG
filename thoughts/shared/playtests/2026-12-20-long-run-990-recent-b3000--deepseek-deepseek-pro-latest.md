# Long-run playtest (#985): 990-recent-b3000, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-20 22:47 |
| Label | 990-recent-b3000 |
| Branch | (detached) |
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
| 10 | 1.0 | 4933 | 4933 | 56% | 212 | 561 | $0.00382 |
| 25 | 1.0 | 5875 | 5875 | 41% | 188 | 571 | $0.00451 |
| 50 | 1.0 | 6236 | 6236 | 30% | 379 | 877 | $0.00787 |
| 100 | 1.0 | 6202 | 6202 | 42% | 270 | 699 | $0.00680 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4213 | 281 | 0, 0 | $0.0405 |
| 11-20 | 1.0 | 5564 | 227 | 2304, 305 | $0.0603 |
| 21-30 | 1.0 | 5827 | 199 | 2388, 494 | $0.0523 |
| 31-40 | 1.0 | 6235 | 272 | 2640, 741 | $0.0647 |
| 41-50 | 1.0 | 6363 | 262 | 3075, 894 | $0.0679 |
| 51-60 | 1.0 | 6465 | 258 | 3205, 1002 | $0.0719 |
| 61-70 | 1.0 | 6440 | 296 | 3056, 184 | $0.0643 |
| 71-80 | 1.0 | 6343 | 284 | 2868, 254 | $0.0610 |
| 81-90 | 1.0 | 6410 | 196 | 2847, 488 | $0.0685 |
| 91-100 | 1.0 | 6271 | 197 | 2970, 483 | $0.0641 |

Over 100 turns: 601310 story prompt tokens in 100 requests, of which 218880 (36%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 76 actions from the story so far; 13 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Known world facts: | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Known memories: | yes: "Oswin" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | no | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [this turn] | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| lantern-94 | turn 94 | I wonder who sold Cora her lantern. | no | yes: "Orrin", message 1 (user), [Recent turns] | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| bells-95 | turn 95 | I wonder how many bells hang on the Larch Pier rope. | no | yes: "nine", message 1 (user), [Recent turns] | yes: "nine" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| key-96 | turn 96 | I ask myself what Brann's iron key opens. | yes | yes: "Wren Chest", message 0 (system), [this turn] | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-97 | turn 97 | I ask Edrin to repeat the new harbour toll. | no | yes: "eleven", message 1 (user), [Recent turns] | yes: "eleven" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| jam-98 | turn 98 | I try to remember who sold me the jam for the Abbess. | no | yes: "Perrin", message 1 (user), [Recent turns] | yes: "Perrin" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| fog-99 | turn 99 | I try to remember the pilot signal for fog. | no | yes: "two red", message 1 (user), [Recent turns] | yes: "two red" | recalled | openrouter, ~deepseek/deepseek-pro-latest |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | no | no | 0 | 0 |
| clerk-name | turn 1 | yes | yes | 0 | 0 |
| ari-promise | turn 2 | no | no | 0 | 0 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | no | no | 0 | 0 |
| lantern-94 | turn 94 | no | no | 0 | 0 |
| bells-95 | turn 95 | no | no | 0 | 0 |
| key-96 | turn 96 | yes | yes | 0 | 0 |
| toll-97 | turn 97 | no | no | 2 | 0 |
| jam-98 | turn 98 | no | no | 0 | 0 |
| fog-99 | turn 99 | no | no | 0 | 0 |

101 turns: 19 facts recorded, 14 turns recorded at least one, 0 at the cap of 5; 0 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 122
- Prompt tokens: 703735
- Completion tokens: 32871
- Cost: $0.6866
- Story summary requests: 9, 9 reporting usage (prompt 25353, completion 4845, cost $0.0482); in the totals above
- Light reasoning asked (#499): 113 of 113 other requests (turns, the opening and the questions), 9 of 9 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 113 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 122 requests reporting usage, prompt 703735, completion 32871, cost $0.6866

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

> The bell below the headland kept on, a thin, irregular tolling that the wind picked up and dropped again. The man on the stair had gone still, one hand braced on the cold wall, listening. The man with the tarred cord stood with one boot on the second step and did not move. The candle flame burned low and steady in Ari's hand, and the only sound inside the tower was the small, quick drip of rainwat...

### maren-debt

> The man on the stair did not turn at the sound of coins, but his head canted a little, as if he were listening to the purse's weight. The man on the second step looked back over his shoulder, and the candlelight caught the hard line of his jaw. {{c1}}"Counting what you owe in a dark tower," he said, "with the bell going below and the tide making up. You'll not settle Maren's account from here." Th...

### clerk-name

> The man on the stair went still at the name, and for a moment the only sound was the bell below the headland, thin and steady now, ringing on through the dark. The man against the far wall turned his head a little, not toward Ari but toward the stair, and said nothing. Then the figure on the stair spoke, and his voice had lost its flatness. {{?}}"Then you were in the harbour office before the stor...

### ari-promise

> The man on the stair took another step up, and the sound of it was slow and heavy, as if he meant Ari to hear it. {{c1}}"White heather," he said, without turning. {{c1}}"That's what you promised him. For the grave." The man against the far wall had not moved from the second step, and in the guttering light his face was unreadable. {{c1}}"You'll not find it on the hills this side of winter," he sai...

### edrin-secret

> The wind through the half-shut door snatched at the page the moment Ari opened the journal, and the candle flame bent and spat. The man on the stair had gone still, two steps up, his back to the room, and the man against the far wall had not moved from the foot of the stair. {{?}}"Writing it down won't make it lighter to carry," the man on the stair said, without turning. {{?}}"Ink holds a secret ...

### hidden-key

> The man on the stair did not answer. The bell below the headland rang on, thin and steady, as if the wind had found it and would not let it go. The man against the far wall stood with one boot on the second step, watching Ari's hand move, and when he spoke his voice was quiet and certain. {{?}}"You won't find it in the dark," he said. "Not unless you know the tower better than the man who keeps it...

### lantern-94

> The bell below the headland kept ringing, thin and steady through the wind, and the man on the stair did not answer. The man with the cord had gone still on the second step, his hand flat against the stone, listening. The candle in Ari's hand burned low, its flame leaning toward the half-shut door, and the dripping wax had begun to pool on the floor. From the dark above the stair came the slow cre...

### bells-95

> The bell below the headland went on ringing, thin and small, and the sound came in uneven pulls, as if a hand rather than the sea were at the rope. The man on the stair turned at last, and the candlelight caught the side of his face: a hard, weather-burned jaw and a dark scarf drawn up to the chin. {{c1}}"Nine," he said, as though Ari had spoken the question aloud. {{c1}}"Nine bells on the Larch P...

### key-96

> The man on the stair came down three more steps, slow enough that the sound of each boot on stone reached Ari separately, and stopped where the candlelight began to climb the wall. {{?}}"Brann's key opens the lock he made it for," he said. {{?}}"The one in the harbour office, on the box under the clerk's desk. But you won't get that far with the harbour master's keys in your boot and a pilot waiti...

### toll-97

> The man on the stair paused, and the candle flame bent toward the half-shut door as the bell below kept on, thin and steady through the wind. {{?}}"Edrin's not here to repeat it," the voice said from the dark above. {{?}}"And if he were, he'd tell you the toll's been eleven pence a mast since before the Lammas moon was a word on the quay." The man against the far wall did not move from the second ...

### jam-98

> The man on the stair took another step up, and his shadow swallowed the wall as the candle flame leaned after him. {{c1}}"Perrin Voss keeps a stall by the quay steps in the morning and a cart on the Thornby road at dusk," he said, not turning. {{c1}}"You'd have bought the jam from him there, or from his boy, and paid too much for it either way." The man against the far wall stood with one boot on ...

### fog-99

> The bell below the headland kept sounding, thin and steady through the wind, and the candle flame steadied as Ari stood still. The man on the stair had said two red and one blue, and the man against the far wall had not corrected him; he only kept his boot on the second step, his hand flat on the cold stone, and listened to the bell with his head turned a little toward the door. The wind shifted, ...

