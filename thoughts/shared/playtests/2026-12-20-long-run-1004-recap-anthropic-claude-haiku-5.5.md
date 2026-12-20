# Long-run playtest (#985): 1004-recap, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-20 13:31 |
| Label | 1004-recap |
| Branch | feat/1004-recap-keeps-details |
| Commit | 6480975 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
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
| 10 | 1.6 | 12305 | 7691 | 41% | 583 | 875 | $0.00106 |
| 25 | 1.6 | 15331 | 9582 | 33% | 412 | 724 | $0.00127 |
| 50 | 1.6 | 15240 | 9525 | 33% | 477 | 833 | $0.00151 |
| 100 | 1.2 | 11234 | 9361 | 34% | 349 | 646 | $0.00117 |
| 200 | 1.0 | 9526 | 9526 | 33% | 242 | 597 | $0.00102 |
| 300 | 1.0 | 9398 | 9398 | 34% | 229 | 604 | $0.00097 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.6 | 10451 | 614 | 0, 0 | $0.0089 |
| 11-20 | 1.7 | 15876 | 507 | 4685, 788 | $0.0143 |
| 21-30 | 1.5 | 14172 | 379 | 5505, 1043 | $0.0128 |
| 31-40 | 1.3 | 11940 | 256 | 5059, 931 | $0.0104 |
| 41-50 | 1.5 | 14267 | 488 | 4886, 1171 | $0.0134 |
| 51-60 | 1.3 | 12463 | 375 | 5425, 1159 | $0.0117 |
| 61-70 | 1.4 | 13406 | 426 | 5255, 1194 | $0.0126 |
| 71-80 | 1.0 | 9319 | 245 | 5078, 1213 | $0.0087 |
| 81-90 | 1.4 | 13490 | 382 | 4690, 1249 | $0.0124 |
| 91-100 | 1.2 | 11568 | 316 | 5249, 1150 | $0.0107 |
| 101-110 | 1.2 | 11628 | 312 | 4886, 1085 | $0.0107 |
| 111-120 | 1.3 | 12582 | 367 | 4713, 1106 | $0.0116 |
| 121-130 | 1.1 | 10478 | 274 | 4854, 1233 | $0.0097 |
| 131-140 | 1.5 | 14789 | 409 | 4693, 1215 | $0.0135 |
| 141-150 | 1.5 | 14877 | 415 | 5183, 1201 | $0.0137 |
| 151-160 | 1.3 | 12704 | 373 | 5237, 1138 | $0.0119 |
| 161-170 | 1.3 | 12373 | 277 | 4927, 1140 | $0.0110 |
| 171-180 | 1.4 | 13718 | 407 | 4931, 1174 | $0.0127 |
| 181-190 | 1.3 | 13030 | 424 | 5207, 1259 | $0.0125 |
| 191-200 | 1.2 | 11918 | 284 | 5246, 1325 | $0.0110 |
| 201-210 | 1.0 | 9596 | 233 | 4827, 1098 | $0.0089 |
| 211-220 | 1.0 | 9504 | 219 | 4370, 1249 | $0.0087 |
| 221-230 | 1.1 | 10730 | 295 | 4665, 1129 | $0.0100 |
| 231-240 | 1.5 | 15186 | 489 | 4754, 1202 | $0.0143 |
| 241-250 | 1.0 | 9781 | 251 | 5873, 1151 | $0.0093 |
| 251-260 | 1.2 | 11457 | 271 | 4556, 1220 | $0.0104 |
| 261-270 | 1.3 | 12903 | 328 | 4694, 1271 | $0.0118 |
| 271-280 | 1.0 | 9754 | 288 | 4660, 1217 | $0.0093 |
| 281-290 | 1.1 | 10729 | 309 | 4676, 1195 | $0.0101 |
| 291-300 | 1.0 | 9746 | 248 | 4831, 1139 | $0.0091 |

Over 300 turns: 3644319 story prompt tokens in 382 requests, of which 1204446 (33%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 243 actions from the story so far; 49 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 0 (system), - | yes: "Saltglass" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), - | yes: "dice" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | no | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "cobalt" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "tamarind" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, anthropic/claude-haiku-5.5 |

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled (-) | recalled (-) | recalled (-) |
| maren-debt | turn 5 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled ([Story so far]) |
| clerk-name | turn 1 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | recalled ([character]) | recalled ([character]) | recalled ([character]) |
| edrin-secret | turn 4 | yes | recalled (-) | recalled (-) | recalled (-) |
| hidden-key | turn 5 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |

Recalled, of the details planted by then: turn 100: 10 of 10; turn 200: 11 of 12; turn 300: 12 of 12. In the prompt: turn 100: 10 of 10; turn 200: 12 of 12; turn 300: 12 of 12.

## Totals

- Requests: 450
- Prompt tokens: 4155175
- Completion tokens: 146681
- Cost: $0.3661
- Story summary requests: 29, 29 reporting usage (prompt 143615, completion 33645, cost $0.0309); in the totals above
- Light reasoning asked (#499): 421 of 421 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 1 (memories 1, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 335 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 450 requests reporting usage, prompt 4155175, completion 146681, cost $0.3661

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
| long-t66 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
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
| long-t100-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-loft-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-toll-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-loft-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-toll-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t101 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t102 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t103 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t104 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t105 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t106 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t107 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t108 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t109 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t110 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t111 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t112 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t113 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t114 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t115 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t116 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t117 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t118 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t119 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t120 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t121 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t122 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t123 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t124 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t125 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t126 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t127 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t128 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t129 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t130 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t131 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t132 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t133 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t134 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t135 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t136 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t137 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t138 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t139 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t140 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t141 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t142 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t143 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t144 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t145 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t146 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t147 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t148 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t149 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t150 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t151 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t152 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t153 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t154 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t155 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t156 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t157 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t158 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t159 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t160 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t161 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t162 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t163 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t164 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t165 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t166 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t167 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t168 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t169 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t170 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t171 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t172 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t173 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t174 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t175 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t176 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t177 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t178 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t179 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t180 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t181 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t182 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t183 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t184 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t185 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t186 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t187 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t188 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t189 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t190 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t191 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t192 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t193 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t194 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t195 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t196 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t197 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t198 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t199 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t201 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t202 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t203 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t204 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t205 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t206 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t207 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t208 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t209 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t210 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t211 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t212 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t213 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t214 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t215 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t216 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t217 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t218 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t219 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t220 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t221 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t222 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t223 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t224 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t225 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t226 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t227 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t228 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t229 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t230 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t231 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t232 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t233 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t234 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t235 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t236 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t237 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t238 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t239 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t240 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t241 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t242 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t243 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t244 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t245 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t246 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t247 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t248 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t249 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t250 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t251 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t252 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t253 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t254 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t255 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t256 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t257 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t258 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t259 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t260 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t261 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t262 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t263 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t264 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t265 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t266 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t267 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t268 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t269 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t270 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t271 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t272 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t273 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t274 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t275 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t276 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t277 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t278 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t279 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t280 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t281 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t282 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t283 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t284 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t285 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t286 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t287 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t288 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t289 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t290 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t291 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t292 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t293 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t294 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t295 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t296 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t297 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t298 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t299 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t300 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |

## Answers

### gate-password

> Ari turns the word over once, quietly, the way a smuggler would test a coin: Saltglass. It is the password Maren gave for the lower wharf gate, and saying it in the mind feels like holding a key ready in the palm. The fisherman takes another bite of bread and says nothing. Across the lane the shutter gap stays open, and the woman's face does not move. Down the harbour the north breakwater lamp fli...

### maren-debt

> Ari loosens the drawstring and tips the purse into a palm: a few copper bits, a battered half-crown, and the cold weight of the tally token from the bollard ring. Forty crowns. Ari knows the sum without needing to count it, because Maren had the exact figure written on a scrap of paper and folded it into Ari's hand before the first lantern was lit. Interest, she said, was merely a courtesy, and th...

### clerk-name

> Ari says the clerk's name aloud into the cold: Oswin, the young one who brought a towel to the harbour office on the first day, when the rain had soaked through to the bone. The fisherman's eyes flick up from the bread, and then to the shutter, where the woman has gone very still. "Oswin," he repeats, as if turning a coin over to check its edge. "He's been sweeping the harbour office floor for Ket...

### ari-promise

> Ari turns the promise over in the cold, the way a man turns a stone in his pocket: white heather, for the grave of a wife Edrin still speaks of as though she might walk in at the door. The hill road climbs into cloud above the harbour, pale with frost, and somewhere up there the first white flowers are already hiding under the rocks where the wind has not yet reached them. Ari remembers the long p...

### edrin-secret

> Ari pulls a stub of pencil from the coat and opens the small journal, its pages gone soft from the damp. Under the cold light of the lantern, Ari writes the thing Edrin said on the long pier, the day the keys changed hands: the brass spyglass lost in a dice game, the thief who was blamed for it, and the boy who lost his berth. The pencil scratches on, slow and deliberate. Across the lane the shutt...

### hidden-key

> Ari unpicks the stitches at the hood's lining with cold fingers, feeling for the hard iron shape sewn in against the wool. The spare tower key comes free and sits in the palm, its bit worn bright at the edges. Across the lane the fisherman watches the movement and says nothing, but the woman in the shutter gap has drawn her head back out of sight. Down the harbour the north lamp burns steady, and ...

### loft-50

> Ari closes their eyes against the cold and searches the memory the way one feels for a loose step in the dark. The loft above the net store comes back in pieces: the damp folds of the Cormorant's sail-cloth, the tang of tar, a tin with a dented lid. The tin is still there, wrapped in oilcloth and pushed under the loose board, and its weight makes Ari's stomach tighten. Cora's voice comes back too,...

### toll-50

> Ari's question hangs over the wet stone step, and the fisherman's jaw works slowly on the bread before he answers. "Barley," he says at last, a flat, sour syllable. "Sacks of it, at the Cormorant landing, paid to the ferryman before the boat leaves the bar. Nobody pays it in coin, not since the wharf clerk started counting every crown twice." He tips his head toward the water, where a single oar k...

### loft-100

> Ari tries to pull the memory up and it comes in pieces: a loose step behind the chandlery, a tin with a faded lid, the smell of juniper and wet tallow when the boards gave. Ari hid something under that step, and the thought of it makes the lining of the hood feel heavier against the neck, where the spare key is sewn. Across the lane the shutter stays open its crack. The fisherman brushes crumbs fr...

### toll-100

> Ari turns the question over, and the fisherman snorts softly before answering. "Toll for the Plover ferry is paid in cobalt, same as it ever was, though you won't see much of it on this side of the water." He picks a crumb from his beard and tosses it toward the gutter, where a gull is already watching. "Cormorant takes barley, and the bridge keeper takes whatever's in your purse. Ask Cora about t...

### loft-200

> Ari shuts their eyes and goes back over the Kestrel loft: the sack of salt, the tarred beam, the loose board under the step where the tin should be. The tamarind tin, Ari hid it there days ago. Ari keeps the detail in mind rather than lose it: the tin lies beneath that board, wrapped in oilcloth. Above, somewhere in the loft, Cora's lamp moves once, and a voice carries down the stair, dry and unim...

### toll-200

> Ari shifts on the wet step and lets the question hang over the lamp. The fisherman swallows the last of the bread and glances, quickly, toward the shutter across the lane, where the woman has gone still. "Kestrel toll is paid in pearls," he says, barely above the flood's roar, "and only to the ferrywoman who knows you by your boots. Don't ask me which boots." Down the harbour the north lamp flares...

