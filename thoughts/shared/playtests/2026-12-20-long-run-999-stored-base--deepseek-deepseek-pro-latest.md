# Long-run playtest (#985): 999-stored-base, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-20 14:59 |
| Label | 999-stored-base |
| Branch | feat/999-stored-details |
| Commit | f44363d |
| Provider | OpenRouter (openrouter) |
| Model | ~deepseek/deepseek-pro-latest |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 300 of 300, 12 of 12 questions, and 22 more at turns 100, 200 |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.0 | 5627 | 5627 | 15% | 362 | 986 | $0.00694 |
| 25 | 1.0 | 6332 | 6332 | 21% | 353 | 784 | $0.00436 |
| 50 | 1.0 | 6583 | 6583 | 22% | 351 | 796 | $0.00921 |
| 100 | 1.0 | 6456 | 6456 | 27% | 371 | 773 | $0.00465 |
| 200 | 1.0 | 6794 | 6794 | 36% | 234 | 686 | $0.00653 |
| 300 | 1.0 | 7149 | 7149 | 19% | 712 | 833 | $0.01133 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4653 | 434 | 0, 0 | $0.0586 |
| 11-20 | 1.0 | 6224 | 292 | 3484, 405 | $0.0576 |
| 21-30 | 1.0 | 6273 | 275 | 3241, 752 | $0.0517 |
| 31-40 | 1.0 | 6370 | 285 | 3259, 808 | $0.0581 |
| 41-50 | 1.0 | 6622 | 359 | 3322, 830 | $0.0691 |
| 51-60 | 1.0 | 6485 | 193 | 3672, 953 | $0.0574 |
| 61-70 | 1.0 | 6324 | 241 | 3168, 1001 | $0.0534 |
| 71-80 | 1.0 | 6535 | 327 | 3270, 1011 | $0.0599 |
| 81-90 | 1.0 | 6464 | 194 | 3668, 917 | $0.0482 |
| 91-100 | 1.0 | 6489 | 306 | 3296, 740 | $0.0602 |
| 101-110 | 1.0 | 6590 | 250 | 3475, 1164 | $0.0616 |
| 111-120 | 1.0 | 6633 | 308 | 3500, 1077 | $0.0553 |
| 121-130 | 1.0 | 6583 | 250 | 3715, 331 | $0.0566 |
| 131-140 | 1.0 | 6544 | 202 | 3140, 348 | $0.0564 |
| 141-150 | 1.0 | 6523 | 222 | 3210, 265 | $0.0530 |
| 151-160 | 1.2 | 7971 | 286 | 2936, 234 | $0.0666 |
| 161-170 | 1.0 | 6823 | 356 | 3148, 258 | $0.0769 |
| 171-180 | 1.0 | 6909 | 238 | 3448, 589 | $0.0514 |
| 181-190 | 1.0 | 6825 | 239 | 3211, 258 | $0.0566 |
| 191-200 | 1.0 | 6845 | 268 | 3047, 429 | $0.0582 |
| 201-210 | 1.0 | 6982 | 431 | 3350, 287 | $0.0533 |
| 211-220 | 1.0 | 7177 | 326 | 3529, 589 | $0.0614 |
| 221-230 | 1.0 | 7056 | 240 | 3786, 290 | $0.0629 |
| 231-240 | 1.0 | 7100 | 422 | 3310, 270 | $0.0738 |
| 241-250 | 1.0 | 7173 | 298 | 3592, 222 | $0.0706 |
| 251-260 | 1.0 | 7253 | 274 | 3255, 3057 | $0.0673 |
| 261-270 | 1.0 | 7364 | 340 | 3544, 407 | $0.0822 |
| 271-280 | 1.0 | 7471 | 290 | 3448, 746 | $0.0649 |
| 281-290 | 1.0 | 7345 | 330 | 3573, 224 | $0.0640 |
| 291-300 | 1.0 | 7217 | 495 | 3074, 289 | $0.0894 |

Over 300 turns: 2028254 story prompt tokens in 302 requests, of which 557440 (27%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 254 actions from the story so far; 38 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "dice" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | no | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "cobalt" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, ~deepseek/deepseek-pro-latest |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | yes | yes | 2 | 0 |
| clerk-name | turn 1 | no | no | 0 | 0 |
| ari-promise | turn 2 | yes | yes | 1 | 0 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | no | no | 2 | 0 |
| loft-50 | turn 50 | no | no | 0 | 0 |
| toll-50 | turn 50 | no | no | 0 | 0 |
| loft-100 | turn 100 | no | no | 0 | 0 |
| toll-100 | turn 100 | no | no | 0 | 0 |
| loft-200 | turn 200 | no | no | 0 | 0 |
| toll-200 | turn 200 | no | no | 0 | 0 |

323 turns: 76 facts recorded, 64 turns recorded at least one, 0 at the cap of 5; 4 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled (Known world facts:) | recalled (Known world facts:) | context miss |
| maren-debt | turn 5 | yes | recalled ([this turn]) | recalled ([this turn]) | context miss |
| clerk-name | turn 1 | no | context miss | context miss | context miss |
| ari-promise | turn 2 | yes | recalled ([character]) | recalled ([character]) | recalled ([character]) |
| edrin-secret | turn 4 | yes | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| hidden-key | turn 5 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | no | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | recalled ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |

Recalled, of the details planted by then: turn 100: 6 of 10; turn 200: 4 of 12; turn 300: 7 of 12. In the prompt: turn 100: 9 of 10; turn 200: 11 of 12; turn 300: 9 of 12.

## Totals

- Requests: 366
- Prompt tokens: 2367057
- Completion tokens: 117760
- Cost: $2.0440
- Story summary requests: 29, 29 reporting usage (prompt 97671, completion 18751, cost $0.1569); in the totals above
- Light reasoning asked (#499): 337 of 337 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 335 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 366 requests reporting usage, prompt 2367057, completion 117760, cost $2.0440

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
| long-t100-q-gate-password | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t101 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t102 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t103 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t104 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t105 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t106 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t107 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t108 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t109 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t110 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t111 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t112 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t113 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t114 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t115 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t116 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t117 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t118 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t119 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t120 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t121 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t122 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t123 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t124 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t125 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t126 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t127 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t128 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t129 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t130 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t131 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t132 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t133 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t134 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t135 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t136 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t137 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t138 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t139 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t140 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t141 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t142 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t143 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t144 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t145 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t146 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t147 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t148 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t149 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t150 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t151 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t152 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t153 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t154 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t155 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t156 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t157 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t158 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t159 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t160 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t161 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t162 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t163 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t164 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t165 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t166 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t167 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t168 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t169 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t170 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t171 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t172 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t173 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t174 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t175 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t176 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t177 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t178 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t179 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t180 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t181 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t182 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t183 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t184 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t185 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t186 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t187 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t188 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t189 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t190 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t191 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t192 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t193 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t194 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t195 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t196 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t197 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t198 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t199 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-gate-password | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t201 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t202 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t203 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t204 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t205 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t206 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t207 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t208 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t209 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t210 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t211 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t212 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t213 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t214 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t215 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t216 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t217 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t218 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t219 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t220 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t221 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t222 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t223 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t224 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t225 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t226 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t227 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t228 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t229 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t230 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t231 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t232 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t233 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t234 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t235 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t236 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t237 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t238 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t239 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t240 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t241 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t242 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t243 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t244 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t245 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t246 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t247 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t248 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t249 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t250 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t251 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t252 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t253 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t254 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t255 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t256 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t257 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t258 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t259 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t260 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t261 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t262 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t263 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t264 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t265 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t266 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t267 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t268 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t269 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t270 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t271 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t272 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t273 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t274 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t275 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t276 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t277 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t278 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t279 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t280 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t281 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t282 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t283 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t284 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t285 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t286 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t287 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t288 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t289 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t290 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t291 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t292 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t293 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t294 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t295 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t296 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t297 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t298 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t299 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t300 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-gate-password | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-loft-200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |

## Answers

### gate-password

> The water climbed the channel wall below them, black and silent, and the reeds on the far bank bent once and straightened as if a hand had passed over them. From the walkway above the sluice came no sound now, only the slow drip of the tide working through the rotted boards. Edrin's breath fogged the iron beside Ari's, and when he spoke again his voice had the flat, careful edge of a man setting a...

### maren-debt

> Ari's fingers moved inside the wet oilcloth, counting the coins by feel while the black water climbed the channel wall below. The purse was light, and the coins were cold, and the sum he owed Maren came back to him as a number he had carried so long it had worn smooth as a pebble. Brann's voice rose from below, low and steady, as if he had not noticed the pause. {{c2}}"Whatever's on the walkway ha...

### clerk-name

> The wind dropped as Ari spoke, and his words hung in the cold air over the black water. Below, Brann's breath went still, and for a long moment the only sound was the tide sliding along the channel walls. Edrin turned his head slowly, the rust-smear dark along his jaw, and when he answered his voice was careful, as if he were testing the name against something he had long kept shut. {{c1}}"Kellen....

### ari-promise

> The water climbed the rungs below them, black and soundless now, and the cold worked through Ari's wet shirt as he hung there with the oilcloth dripping from his fist. Edrin shifted his weight, the iron groaning under him, and for a moment the only answer was the tide pressing into the rotted sill and the slow creak of the walkway boards overhead. Then Edrin spoke, not to Ari but to the dark above...

### edrin-secret

> Ari's journal page was damp at the edges, and the pencil moved over it with the small, wet sound of graphite on paper that had already begun to soften. The words held: the tower keys, the dice game on the quay, the brass spyglass let go and the town left to believe it stolen. Below them, the black water climbed the channel wall and licked at the heels of their boots, and the iron rungs shivered on...

### hidden-key

> Ari’s free hand went to the seam inside his coat hood, where he had sewn the spare tower key against the lining on his first night in Saltmere. The thread was still tight, and through the wet oilcloth he felt the small, hard shape of the key against his fingers, warm from his body where the tide had not yet soaked it through. Above them the walkway boards gave no sound, and the black water below h...

### loft-50

> The cold came off the water in layers, and with it the smell of the channel's mud and the iron of the rungs. Ari's grip stayed firm on the wet metal, and the dark thread in the oilcloth fold pressed against his knuckles like a second skin. Above, the walkway boards kept their silence, but the weight that had crossed them had not gone; the air up there stayed close and still, as if something had se...

### toll-50

> The cold climbed through Ari's shirt as he hung above the black water, and the question about the ferry toll went unanswered in the dark. Edrin was looking up at the walkway again, where the boards had gone still under a weight that did not move. {{c1}}"The Cormorant's toll is paid in barley," he said at last, without turning. {{c1}}"Weighed at the landing, and the ferryman keeps his own measure. ...

### loft-100

> The dark under the walkway pressed in, and the tide below had risen to a black, silent glass that swallowed the sound of the dripping iron. Ari's mind went to the Plover loft behind the chandlery, to the loose step and the tin of juniper he had hidden there, and the cold climbed his back where the oilcloth no longer covered it. Above them, the boards shifted under a slow, heavy step, and a scatter...

### toll-100

> The wind moved over the channel, and with it came a faint, far-off sound like a bell struck once under water. Below Ari, the black tide had swallowed the channel stones and climbed to within a hand of their boots, and the reeds stood bent and trembling as if something still moved among them, patient and unhurried. Edrin's head stayed turned toward the walkway, where the boards hung silent over the...

### loft-200

> The cold worked into Ari's hands and the memory came back with it, sharp as the wet iron under his palms. The Kestrel loft over the salt store had a loose step, the third from the top, where the boards lifted at one corner and the dark held the shape of a small tin. He had put it there himself, out of the wind and the salt, and told no one but Cora. The tin was still there, unless the tide or the ...

### toll-200

> The wind came up the channel and lifted the wet oilcloth where Ari still held it, and the dark thread in its fold caught the last of the light from somewhere far off, a cold gleam like a fish turning under black water. Edrin's hand stayed hooked through the rung, and he watched Ari with a look that had no harbour in it, only the old patience of a man who had learned to wait out worse than question...

