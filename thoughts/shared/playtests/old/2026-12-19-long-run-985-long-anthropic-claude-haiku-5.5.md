# Long-run playtest (#985): 985-long, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-19 21:32 |
| Label | 985-long |
| Branch | main |
| Commit | 6474850 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 200 of 200, 6 of 6 questions |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's request alone; the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Prompt | Cached | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|
| 10 | 12531 | 5045 | 40% | 628 | 994 | $0.00110 |
| 25 | 9134 | 3153 | 35% | 217 | 568 | $0.00073 |
| 50 | 12617 | 4414 | 35% | 427 | 819 | $0.00127 |
| 100 | 13184 | 4414 | 33% | 449 | 732 | $0.00131 |
| 200 | 9578 | 3153 | 33% | 301 | 615 | $0.00101 |

| Turns | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|
| 1-10 | 10599 | 681 | 0, 0 | $0.0094 |
| 11-20 | 12588 | 368 | 4298, 682 | $0.0111 |
| 21-30 | 10695 | 286 | 4317, 786 | $0.0095 |
| 31-40 | 12848 | 421 | 3948, 959 | $0.0117 |
| 41-50 | 13939 | 475 | 4288, 1157 | $0.0129 |
| 51-60 | 16371 | 512 | 4237, 1107 | $0.0149 |
| 61-70 | 12389 | 377 | 4848, 1000 | $0.0115 |
| 71-80 | 11419 | 332 | 3957, 1065 | $0.0105 |
| 81-90 | 12535 | 362 | 3906, 1059 | $0.0115 |
| 91-100 | 11457 | 348 | 4121, 994 | $0.0106 |
| 101-110 | 10502 | 372 | 4009, 1079 | $0.0101 |
| 111-120 | 15713 | 440 | 4039, 993 | $0.0141 |
| 121-130 | 9713 | 269 | 4482, 1076 | $0.0091 |
| 131-140 | 13570 | 382 | 3828, 1154 | $0.0123 |
| 141-150 | 12558 | 379 | 4199, 1114 | $0.0116 |
| 151-160 | 12489 | 314 | 3950, 980 | $0.0111 |
| 161-170 | 10594 | 269 | 3877, 1214 | $0.0097 |
| 171-180 | 10481 | 363 | 3815, 1207 | $0.0101 |
| 181-190 | 11710 | 354 | 3724, 1118 | $0.0109 |
| 191-200 | 11837 | 357 | 4007, 1127 | $0.0111 |

Over 200 turns: 2440038 story prompt tokens in 261 requests, of which 822933 (34%) were read from the provider's cache.


## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | no | yes: "Saltglass" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | yes: "forty" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | no | yes: "Oswin" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | no | yes: "heather" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | no | yes: "dice" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | no | yes: "hood" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |

## Totals

- Requests: 289
- Prompt tokens: 2599925
- Completion tokens: 98913
- Cost: $0.2305
- Story summary requests: 19, 19 reporting usage (prompt 77850, completion 19871, cost $0.0175); in the totals above
- Light reasoning asked (#499): 270 of 270 other requests (turns, the opening and the questions), 19 of 19 story summary requests
- Pinned facts: 1 (memories 1, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 207 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 289 requests reporting usage, prompt 2599925, completion 98913, cost $0.2305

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
| long-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |

## Answers

### gate-password

> Ari sits with their back to the damp wall and turns the word over quietly, as if trying it against the grain of the wood. Saltglass. Maren's word, the one she spat out with the crowns, and the one that had gone with the tablet at Gull Point. Ari repeats it under their breath until it no longer sounds like a password and only like a name. Across the hollow, Cora's head comes up at the faint sound a...

### maren-debt

> Ari unknots the purse by the fire and tips the coins into a palm: silver crowns, a few worn pennies, one bent halfpenny that Ari does not remember taking. Forty crowns went to Maren, or was it forty and the interest she named at the door? The arithmetic will not settle. Across the room Brann watches without comment, and Cora does not look up from her boots. Beyond the cracked shutter the lamp over...

### clerk-name

> Ari says Oswin's name aloud, quietly, in the dry hollow. Cora looks up from her boots, and for a moment no one speaks. Brann's hand stops on the hammer's haft. Outside, the lamp above the water dims, then steadies again. The name settles over the group like a small, unexpected warmth. Cora's mouth tightens. "The boy with the wet ledger?" she asks. "He was kind to you, then." Brann says nothing, bu...

### ari-promise

> Ari sits with their back to the cold wall of the hollow and lets the promise come back, slow and heavy. White heather, from the hills above the old mill road, for Hanne's grave. Edrin had asked for it so quietly that it had sounded less like a request than a confession. The mill road lies somewhere behind them now, past the marsh and the river lane, under a sky that has begun to spit snow. Across ...

### edrin-secret

> Ari opens the leather journal on a knee, the page creased from the long road, and writes in small, careful letters. The words come slowly: the brass spyglass lost in a dice game, the town left to blame a thief, the sound of Edrin's voice saying it as though it weighed more than he could carry. The lamp over the reeds throws its thin light onto the page. Ari closes the book and tucks it inside the ...

### hidden-key

> Ari slides a hand into the coat's lining and finds the seam where the spare tower key was sewn into the hood, the stitches still tight beneath the damp wool. The key is cold and heavier than it looks. Brann glances over from the corner, eyes narrowing at the small metal sound, but says nothing. Cora's pole stays across her knees, and her gaze moves from Ari's hand to the door and back. Out on the ...

