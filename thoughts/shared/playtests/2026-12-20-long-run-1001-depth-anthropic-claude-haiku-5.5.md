# Long-run playtest (#985): 1001-depth, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-20 09:04 |
| Label | 1001-depth |
| Branch | feat/1001-recap-depth-probes |
| Commit | 2636161 |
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
| 10 | 1.4 | 10538 | 7527 | 42% | 472 | 685 | $0.00088 |
| 25 | 1.4 | 12994 | 9281 | 34% | 358 | 733 | $0.00107 |
| 50 | 1.8 | 17155 | 9530 | 33% | 688 | 909 | $0.00174 |
| 100 | 1.4 | 13315 | 9510 | 33% | 425 | 733 | $0.00132 |
| 200 | 1.4 | 13857 | 9898 | 32% | 452 | 946 | $0.00140 |
| 300 | 1.0 | 9275 | 9275 | 34% | 273 | 561 | $0.00095 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.3 | 8507 | 493 | 0, 0 | $0.0072 |
| 11-20 | 1.4 | 12445 | 454 | 3704, 643 | $0.0113 |
| 21-30 | 1.5 | 13665 | 399 | 4444, 803 | $0.0121 |
| 31-40 | 1.7 | 15972 | 577 | 4445, 929 | $0.0148 |
| 41-50 | 1.7 | 16340 | 600 | 4847, 1102 | $0.0154 |
| 51-60 | 1.6 | 15839 | 552 | 4561, 944 | $0.0148 |
| 61-70 | 1.4 | 13684 | 380 | 5180, 1054 | $0.0125 |
| 71-80 | 1.5 | 14777 | 496 | 4300, 1053 | $0.0138 |
| 81-90 | 1.4 | 13528 | 377 | 4888, 1296 | $0.0125 |
| 91-100 | 1.4 | 13549 | 410 | 4092, 1070 | $0.0124 |
| 101-110 | 1.3 | 12549 | 338 | 4110, 1184 | $0.0114 |
| 111-120 | 1.3 | 12439 | 357 | 4151, 1077 | $0.0114 |
| 121-130 | 1.2 | 11241 | 292 | 4074, 1070 | $0.0101 |
| 131-140 | 1.2 | 11460 | 297 | 3840, 1003 | $0.0103 |
| 141-150 | 1.3 | 12523 | 331 | 4007, 1211 | $0.0114 |
| 151-160 | 1.4 | 13723 | 396 | 3941, 1019 | $0.0125 |
| 161-170 | 1.2 | 11842 | 316 | 4270, 1053 | $0.0109 |
| 171-180 | 1.2 | 11784 | 362 | 4104, 862 | $0.0109 |
| 181-190 | 1.5 | 14822 | 433 | 4355, 1037 | $0.0135 |
| 191-200 | 1.5 | 15066 | 456 | 4321, 1178 | $0.0140 |
| 201-210 | 1.2 | 11802 | 327 | 4604, 1183 | $0.0110 |
| 211-220 | 1.0 | 9687 | 310 | 4059, 1130 | $0.0093 |
| 221-230 | 1.3 | 12618 | 322 | 3897, 1108 | $0.0114 |
| 231-240 | 1.1 | 10745 | 311 | 4024, 1077 | $0.0100 |
| 241-250 | 1.0 | 9638 | 238 | 4049, 1126 | $0.0089 |
| 251-260 | 1.1 | 10623 | 259 | 3826, 1095 | $0.0096 |
| 261-270 | 1.1 | 10722 | 254 | 4050, 1108 | $0.0097 |
| 271-280 | 1.2 | 11562 | 281 | 3974, 1160 | $0.0104 |
| 281-290 | 1.0 | 9464 | 261 | 3578, 1043 | $0.0087 |
| 291-300 | 1.0 | 9507 | 290 | 3861, 1040 | $0.0089 |

Over 300 turns: 3721249 story prompt tokens in 390 requests, of which 1229670 (33%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 250 actions from the story so far; 42 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 0 (system), - | yes: "Saltglass" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), [character] | yes: "Oswin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), [Story so far] | yes: "heather" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), - | yes: "dice" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), [Story so far] | yes: "hood" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | yes | yes: "saffron", message 1 (user), [Story so far] | yes: "saffron" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), [Story so far] | yes: "tamarind" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), [Story so far] | yes: "pearls" | recalled | openrouter, anthropic/claude-haiku-5.5 |

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | model miss (-) | model miss ([Story so far]) | recalled (-) |
| maren-debt | turn 5 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled ([Story so far]) |
| clerk-name | turn 1 | yes | recalled ([character]) | recalled ([character]) | recalled ([character]) |
| ari-promise | turn 2 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled ([Story so far]) |
| edrin-secret | turn 4 | yes | recalled (-) | recalled (-) | recalled (-) |
| hidden-key | turn 5 | yes | recalled (Known world facts:) | recalled ([Story so far]) | recalled ([Story so far]) |
| loft-50 | turn 50 | yes | recalled ([Story so far]) | model miss ([Story so far]) | recalled ([Story so far]) |
| toll-50 | turn 50 | no | context miss | context miss | context miss |
| loft-100 | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| toll-100 | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| loft-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled ([Story so far]) |
| toll-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled ([Story so far]) |

Recalled, of the details planted by then: turn 100: 8 of 10; turn 200: 7 of 12; turn 300: 9 of 12. In the prompt: turn 100: 9 of 10; turn 200: 9 of 12; turn 300: 9 of 12.

## Totals

- Requests: 459
- Prompt tokens: 4220806
- Completion tokens: 151197
- Cost: $0.3719
- Story summary requests: 29, 29 reporting usage (prompt 121556, completion 30658, cost $0.0272); in the totals above
- Light reasoning asked (#499): 430 of 430 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 335 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 459 requests reporting usage, prompt 4220806, completion 151197, cost $0.3719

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

> Ari turns the word over quietly, the way a courier rehearses an address before a door opens. Saltglass. It sits ready behind the teeth, the one key that opens the sea-gate lock-hut when its keeper is at the bell. Along the wall the boot does not move again. Cora watches Ari's mouth with the wary patience of someone who has heard a sailor count stars before a storm, and she says nothing. Beyond the...

### maren-debt

> Ari loosens the strap just enough to get a hand into the coat, and counts the coins by feel in the dark. Forty silver crowns owed to Maren, due before the gale, and the purse holds a little less than that. The sum sits uneasily against the cold stone at Ari's back. Cora watches the motion without comment, her eyes on the purse and then the wall. Beyond it the boot scrapes again, nearer, and then s...

### clerk-name

> Ari keeps their voice low and says the clerk's name, Oswin, the one who handed over a towel on the first day at Saltmere. Cora's gaze flicks from the strap to Ari's face and stays there a moment longer than before. "Oswin," she repeats, testing the sound of it against the wind. Her hand tightens on the plank rope. "He had the sea-gate keys at dusk. Gave them to the chain-house men at the turn. Did...

### ari-promise

> Ari thinks back over the promise made in Saltmere: white heather from the hills above the old quarry road, for Edrin's wife's churchyard wall. The memory sits heavy, and the hills look far off through the drizzle from the tower. Below, Cora shifts her weight on the plank rope and says nothing. Beyond the wall the boot scrapes again, then goes still, and the shutter on the rise stays closed.

### edrin-secret

> Ari opens the journal against a knee and writes in a small, careful hand, the words Edrin said while handing over the iron ring: the spyglass lost in a dice game, the shame of it, and the fear that he will never see it again. The ink is slow to dry in the damp air. Cora watches from the plank rope and does not ask what is being written. Above the wall, the shutter stays shut. Brann's voice rises o...

### hidden-key

> Ari reaches into the coat hood where the spare tower key is sewn, and finds the seam still holds. The iron is cold and heavier than it should be against the damp wool. Cora's eyes drop to the movement and then flick back to Ari's face, unreadable. Beyond the wall the boot scrapes again, nearer than before, and the shuttered lantern on the rise does not swing.

### loft-50

> Ari shuts their eyes and tries to picture the Cormorant loft: the dim, tar-smelling space above the boats, the beam where they pushed the brass spyglass out of sight. The spyglass is there, wrapped in sacking, and the tin of saffron stays under the net store's loose step where they hid it. The memory comes back only in pieces, and the more they press for the rest, the less certain it becomes. Belo...

### toll-50

> Ari turns the question over while the damp creeps through their coat. Cora's gaze lingers on the fiddle strap before she answers, low and dry. "Pearls, if you're asking the Cormorant men. Coin for anyone who can't pay in pearls, and a lighter for the boatman's pipe." She shifts her weight on the plank rope and glances toward the quay, where the lanterns are thinning. "Don't go asking them yourself...

### loft-100

> Ari shuts their eyes and goes back over the harbour night: the damp loft beams, the dry hush of the Plover's hold, the spot where a bundle was pushed out of sight. The spyglass comes first, brass and cold, wedged behind a coil of tarred line. Then the tin of saffron, tucked under the loose step of the net store. Ari checks the memory twice, the way one checks a knot, and it holds. Below the wall, ...

### toll-100

> Ari lets the question go quiet for a moment, then asks it low, almost to the stone itself. Cora's eyes flick from the strap to Ari's face and back. "Paid in coin, mostly," she says at last, "but the Plover's crew takes pearls and salt when the coin runs short, and they never give a receipt." She shifts her weight on the plank rope, fiddle case tucked tight. "Why does a courier want to know what a ...

### loft-200

> Ari's mind goes back to the Kestrel loft: the tin of tamarind pushed into the dark under the eaves, the faint smell of tar and old rope around it. The memory comes in pieces, the way a tide-line appears on a wall after the water has gone. The tin is there, and beside it the damp sweep of a sleeve that was not Ari's. Cora's hand tightens on the plank rope at the word, though she keeps her eyes on t...

### toll-200

> Ari's question lands on the wet stone between them, and for a moment nobody moves. Cora's eyes flick from the strap to Ari's face. "Pearls," she says, flat, the way a pilot names a tide. "Pearls or nothing, and the Kestrel's men count them by the lantern." She keeps her voice low, though the sheepfold is far enough off that only the wind hears. "Whoever asked the Kestrel's toll-man that before us ...

