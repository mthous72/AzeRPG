# Long-run playtest (#985): 985-long, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-19 21:49 |
| Label | 985-long |
| Branch | main |
| Commit | 6474850 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 300 of 300, 6 of 6 questions |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.4 | 10658 | 7613 | 41% | 599 | 951 | $0.00096 |
| 25 | 1.2 | 10902 | 9085 | 35% | 333 | 612 | $0.00091 |
| 50 | 1.0 | 8703 | 8703 | 36% | 303 | 688 | $0.00092 |
| 100 | 1.4 | 12789 | 9135 | 35% | 411 | 666 | $0.00127 |
| 200 | 1.0 | 8936 | 8936 | 35% | 232 | 490 | $0.00092 |
| 300 | 1.0 | 9521 | 9521 | 33% | 362 | 615 | $0.00103 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.3 | 8440 | 629 | 0, 0 | $0.0078 |
| 11-20 | 1.3 | 11641 | 442 | 4021, 743 | $0.0108 |
| 21-30 | 1.2 | 10551 | 363 | 4771, 981 | $0.0098 |
| 31-40 | 1.2 | 10776 | 315 | 4127, 1084 | $0.0098 |
| 41-50 | 1.1 | 9834 | 315 | 4202, 1097 | $0.0092 |
| 51-60 | 1.0 | 8870 | 336 | 4018, 1126 | $0.0086 |
| 61-70 | 1.0 | 8837 | 287 | 3972, 1199 | $0.0083 |
| 71-80 | 1.5 | 13770 | 445 | 3775, 1130 | $0.0126 |
| 81-90 | 1.3 | 12083 | 406 | 4581, 1089 | $0.0113 |
| 91-100 | 1.4 | 13049 | 393 | 4132, 1143 | $0.0119 |
| 101-110 | 1.1 | 10348 | 349 | 3987, 1195 | $0.0099 |
| 111-120 | 1.2 | 11446 | 373 | 4143, 1105 | $0.0108 |
| 121-130 | 1.4 | 13345 | 385 | 4377, 1116 | $0.0122 |
| 131-140 | 1.5 | 14363 | 398 | 4192, 1171 | $0.0130 |
| 141-150 | 1.4 | 13378 | 440 | 4296, 1229 | $0.0125 |
| 151-160 | 1.4 | 13131 | 445 | 4360, 1167 | $0.0123 |
| 161-170 | 1.1 | 10246 | 336 | 4118, 1035 | $0.0096 |
| 171-180 | 1.6 | 15478 | 462 | 3970, 1112 | $0.0141 |
| 181-190 | 1.4 | 13653 | 407 | 4478, 1322 | $0.0127 |
| 191-200 | 1.0 | 9278 | 217 | 4252, 1146 | $0.0084 |
| 201-210 | 1.1 | 10124 | 265 | 3512, 1056 | $0.0091 |
| 211-220 | 1.5 | 14081 | 359 | 3728, 1018 | $0.0124 |
| 221-230 | 1.5 | 14708 | 501 | 3850, 1052 | $0.0137 |
| 231-240 | 1.4 | 13982 | 422 | 4625, 1138 | $0.0130 |
| 241-250 | 1.5 | 14830 | 490 | 4531, 1089 | $0.0139 |
| 251-260 | 1.0 | 9731 | 285 | 4451, 1099 | $0.0092 |
| 261-270 | 1.2 | 11750 | 348 | 4230, 1042 | $0.0109 |
| 271-280 | 1.1 | 10830 | 313 | 3894, 1138 | $0.0101 |
| 281-290 | 1.2 | 11743 | 351 | 4212, 1072 | $0.0109 |
| 291-300 | 1.0 | 9767 | 324 | 4005, 1126 | $0.0094 |

Over 300 turns: 3540635 story prompt tokens in 379 requests, of which 1194987 (34%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 248 actions from the story so far; 47 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | yes: "forty" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | no | yes: "Oswin" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | no | yes: "heather" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |

## Totals

- Requests: 417 (3 failed and were sent again)
- Prompt tokens: 3742023
- Completion tokens: 147929
- Cost: $0.3347
- Story summary requests: 29, 29 reporting usage (prompt 120810, completion 32020, cost $0.0278); in the totals above
- Light reasoning asked (#499): 388 of 388 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 310 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 417 requests reporting usage, prompt 3742023, completion 147929, cost $0.3347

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
| long-t126 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | failed |
| long-t126 | 2 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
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
| long-t144 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | failed |
| long-t144 | 2 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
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
| long-t158 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | failed |
| long-t158 | 2 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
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

## Answers

### gate-password

> Ari turns the word over quietly, feeling for its shape the way one feels for a loose stone in a wall. It is a short word, old and plain, the sort a courier learns once and never writes down. Ahead on the Cinder Road the grit gives way to damp cobbles, and the harbour lamps swing gently at the bend below. Cora slows without looking back, one hand brushing the knot of the coil sack. Brann lifts his ...

### maren-debt

> Ari stops at the bend where the Cinder Road drops toward the water, sets the box down on a flat stone and unbuckles the purse from the belt. Four coins rattle against the bottom, one of them worn smooth on one side. Forty silver crowns were borrowed from Maren, and the count in Ari's head has been shrinking all week, but the purse says otherwise. Cora glances back up the road, then at the purse, a...

### clerk-name

> Ari says the clerk's name aloud into the cold air, Oswin, the quiet young man who brought a towel to the courier's room on the first morning and never once looked at the box. Cora's step falters on the grit for half a beat, then goes on. Brann turns his head at the name, his eyes narrowing in the lamp glow from the harbour below. "Oswin," he repeats flatly, as though weighing it on a scale. "He's ...

### ari-promise

> Ari walks on along the Cinder Road with the box under one arm, and the promise sits heavier than the iron. White heather from the eastern slopes, past the old lime kilns, for the grave of Edrin's late wife. The slopes are a day's walk out of the way, and the passes are closing. Cora glances across at Ari's face and says nothing, her eyes on the dark gap between the last houses. Brann's boots fall ...

### edrin-secret

> Ari takes out the small leather journal from an inside pocket and sits on the bottom step of the bell tower stair, the box propped against one knee. The stub of pencil is blunt, and Ari has to press hard to make the words show on the damp page. Cora waits at the foot of the stair with her back to the wall, watching the lane through the open door, and does not ask what is being written. Brann's boo...

### hidden-key

> Ari sets the box down on the cold step and crouches, sliding a hand into the boot where the spare tower key was hidden on the first night. The leather is stiff with salt, and for a moment the fingers close on nothing but grit. Then the iron ring of the key bites into a fingertip, cold and heavier than Ari remembered. Brann watches from the lane's edge without a word. Cora looks back up the dark st...

