# Long-run playtest (#985): 990-b3000, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-20 19:16 |
| Label | 990-b3000 |
| Branch | (detached) |
| Commit | 5a850f8 |
| Provider | OpenRouter (openrouter) |
| Model | ~deepseek/deepseek-pro-latest |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 100 of 100, 6 of 6 questions |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.0 | 4683 | 4683 | 38% | 178 | 533 | $0.00406 |
| 25 | 1.0 | 5868 | 5868 | 35% | 325 | 769 | $0.00416 |
| 50 | 1.0 | 6415 | 6415 | 32% | 266 | 710 | $0.00618 |
| 100 | 1.0 | 6932 | 6932 | 21% | 453 | 872 | $0.00822 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4091 | 260 | 0, 0 | $0.0388 |
| 11-20 | 1.0 | 5550 | 236 | 2378, 291 | $0.0514 |
| 21-30 | 1.0 | 5957 | 285 | 2632, 629 | $0.0569 |
| 31-40 | 1.0 | 6441 | 299 | 3282, 685 | $0.0690 |
| 41-50 | 1.0 | 6509 | 314 | 3404, 801 | $0.0568 |
| 51-60 | 1.0 | 6497 | 305 | 3384, 891 | $0.0626 |
| 61-70 | 1.0 | 6740 | 415 | 3435, 773 | $0.0552 |
| 71-80 | 1.0 | 6964 | 435 | 3683, 1050 | $0.0648 |
| 81-90 | 1.0 | 6985 | 341 | 4145, 1148 | $0.0671 |
| 91-100 | 1.0 | 7024 | 388 | 3808, 1178 | $0.0717 |

Over 100 turns: 627575 story prompt tokens in 100 requests, of which 184832 (29%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 81 actions from the story so far; 14 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | no | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Known world facts: | yes: "Oswin" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [this turn] | yes: "dice" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, ~deepseek/deepseek-pro-latest |

## Continuity of the recent turns (#990)

After turn 100 the model was asked to tell what happened lately. "Age" 1 is the latest turn. A turn counts as recalled when the reply holds one of the names only that turn of the last 8 mentions. The prompt held 8 recent turns word for word.

| Age | Turn | Names only it holds | Recalled |
|---|---|---|---|
| 2 | 99 | Cora, Kelda | yes |
| 4 | 97 | Abbess | no |

Recalled: 1 of 2 turns that had names of their own.

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | no | yes | 0 | 0 |
| maren-debt | turn 5 | no | no | 0 | 0 |
| clerk-name | turn 1 | yes | yes | 2 | 0 |
| ari-promise | turn 2 | yes | yes | 1 | 0 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | no | no | 0 | 0 |

101 turns: 35 facts recorded, 29 turns recorded at least one, 0 at the cap of 5; 2 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 117
- Prompt tokens: 710540
- Completion tokens: 42042
- Cost: $0.6437
- Story summary requests: 9, 9 reporting usage (prompt 30151, completion 7446, cost $0.0422); in the totals above
- Light reasoning asked (#499): 108 of 108 other requests (turns, the opening and the questions), 9 of 9 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 108 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 117 requests reporting usage, prompt 710540, completion 42042, cost $0.6437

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
| long-continuity | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-gate-password | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |

## Answers

### gate-password

> The word came back to Ari easily enough, though it had the taste of something learned in the wrong place: Saltglass, the word Maren had given for the harbour gate after dark. The mill room was close and warm, and the fire popped once as a drop of rain found its way down the chimney. Kelda had not taken her eyes off Ari. She stood with one hand still on the door, the other twisting the fringe of he...

### maren-debt

> The purse was thin and damp, the coins sliding against each other with a sound like small stones in a stream. Ari counted them in the low light of the doorway, and Kelda watched without moving, her knuckles white on the shawl. Forty silver crowns, borrowed against the harbour dues, and the memory of Maren's voice came back cold and level across the table: the word for the gate was Saltglass, and t...

### clerk-name

> Kelda's eyes narrowed at the name, and for a moment she said nothing. The kettle on the hearth clicked once, twice, and a drop of water fell from the mantel into the fire with a hiss. Cora had not moved from the door, but her lantern shifted as she turned her head a fraction, listening. {{c1}}"Oswin," Kelda repeated, soft and flat. She stepped back from the door and let it stand open, though her h...

### ari-promise

> The promise came back whole and plain, the way such promises do when the road turns hard: white heather from the high ground above the river, for Edrin's wife's grave. Ari had given it at the harbour office with the smell of salt and old ledgers in the air, and it had not been asked of them since. The mill's close room was warm and still, and the kettle on the hearth clicked once, twice, as the st...

### edrin-secret

> Ari took out the journal and wrote in a small, careful hand, the ink thin and grey in the light of the tallow dip. The words went down exactly as Edrin had given them that day at the harbour office: the brass spyglass, the dice game on the quay, the lie he had let the town believe. The fire settled in the hearth with a soft ticking sound, and the kettle's lid clicked once and was still. Kelda had ...

### hidden-key

> The spare tower key was still sewn into the lining of Ari's coat hood, a small hard shape under the cloth where the stitches had held through the rain. The thread had gone stiff with salt, and the key was cold against Ari's fingers through the fabric. Kelda watched from the doorway, her eyes moving from Ari's hand at the hood to Cora's back in the lane, and she said nothing. The kettle on the hear...

