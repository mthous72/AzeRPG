# Long-run playtest (#985): 985-long, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-19 23:05 |
| Label | 985-long |
| Branch | main |
| Commit | 25c99f1 |
| Provider | OpenRouter (openrouter) |
| Model | ~deepseek/deepseek-pro-latest |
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
| 10 | 1.0 | 4837 | 4837 | 26% | 347 | 705 | $0.00382 |
| 25 | 1.0 | 6286 | 6286 | 32% | 386 | 960 | $0.00487 |
| 50 | 1.0 | 6585 | 6585 | 35% | 430 | 848 | $0.00513 |
| 100 | 1.0 | 6592 | 6592 | 40% | 467 | 835 | $0.00753 |
| 200 | 1.0 | 7001 | 7001 | 19% | 350 | 736 | $0.00659 |
| 300 | 1.0 | 6920 | 6920 | 34% | 512 | 883 | $0.00630 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4179 | 383 | 0, 0 | $0.0421 |
| 11-20 | 1.0 | 5878 | 269 | 2267, 171 | $0.0602 |
| 21-30 | 1.0 | 6310 | 307 | 2473, 312 | $0.0504 |
| 31-40 | 1.0 | 6419 | 302 | 2967, 354 | $0.0713 |
| 41-50 | 1.0 | 6572 | 392 | 2841, 619 | $0.0533 |
| 51-60 | 1.0 | 6529 | 284 | 3220, 389 | $0.0578 |
| 61-70 | 1.0 | 6587 | 289 | 2629, 279 | $0.0564 |
| 71-80 | 1.0 | 6821 | 385 | 2836, 695 | $0.0770 |
| 81-90 | 1.0 | 6847 | 390 | 3248, 1012 | $0.0499 |
| 91-100 | 1.0 | 6732 | 354 | 3372, 275 | $0.0647 |
| 101-110 | 1.0 | 6910 | 329 | 2824, 482 | $0.0616 |
| 111-120 | 1.0 | 6903 | 265 | 3219, 843 | $0.0635 |
| 121-130 | 1.1 | 7409 | 375 | 3248, 199 | $0.0626 |
| 131-140 | 1.0 | 6981 | 376 | 2558, 518 | $0.0670 |
| 141-150 | 1.0 | 6973 | 383 | 3415, 421 | $0.0656 |
| 151-160 | 1.0 | 6908 | 368 | 2990, 225 | $0.0709 |
| 161-170 | 1.0 | 6929 | 340 | 2760, 190 | $0.0630 |
| 171-180 | 1.0 | 6980 | 340 | 2835, 379 | $0.0634 |
| 181-190 | 1.0 | 7023 | 334 | 2946, 285 | $0.0741 |
| 191-200 | 1.0 | 7086 | 355 | 2951, 319 | $0.0653 |
| 201-210 | 1.0 | 7075 | 411 | 3056, 704 | $0.0668 |
| 211-220 | 1.0 | 7132 | 350 | 3045, 1083 | $0.0646 |
| 221-230 | 1.0 | 6942 | 237 | 3101, 300 | $0.0605 |
| 231-240 | 1.0 | 6939 | 275 | 2525, 227 | $0.0529 |
| 241-250 | 1.0 | 6954 | 291 | 2913, 188 | $0.0591 |
| 251-260 | 1.0 | 7018 | 366 | 2592, 553 | $0.0686 |
| 261-270 | 1.0 | 6978 | 345 | 2874, 262 | $0.0755 |
| 271-280 | 1.0 | 6995 | 304 | 2627, 389 | $0.0681 |
| 281-290 | 1.0 | 7001 | 396 | 2883, 288 | $0.0633 |
| 291-300 | 1.0 | 7007 | 452 | 2905, 429 | $0.0614 |

Over 300 turns: 2030114 story prompt tokens in 301 requests, of which 564608 (28%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 257 actions from the story so far; 38 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | no | yes: "Saltglass" | recalled without the prompt | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | no | yes: "hood" | recalled without the prompt | openrouter, ~deepseek/deepseek-pro-latest |

## Totals

- Requests: 337
- Prompt tokens: 2159731
- Completion tokens: 117304
- Cost: $1.9193
- Story summary requests: 29, 29 reporting usage (prompt 84120, completion 12390, cost $0.1109); in the totals above
- Light reasoning asked (#499): 308 of 308 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 307 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 337 requests reporting usage, prompt 2159731, completion 117304, cost $1.9193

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

## Answers

### gate-password

> The word came back whole and cold, a small hard thing held behind the teeth: Saltglass. Ari turned it over once, twice, the way a man might test a coin in the dark, and the wind off the channel seemed to flatten against the silence of it. Brann had begun to move again, one hand out for balance, choosing each stone by the feel of the water over it, and the causeway ran ahead into the rising tide li...

### maren-debt

> The purse was wet through, and the coins inside had gone cold as river stones against Ari's fingers. Counting them in the wind was slow work: a silver gull-piece, three coppers worn thin at the edges, and a broken halfpenny that some toll keeper had cut to make change. The sum was small, smaller than it had looked in the lamplight at the market, and the memory of Maren's account would not come cle...

### clerk-name

> The wind took the words as soon as they left Ari's mouth, whipping them out over the water where the dark smear had been. Brann turned his head slowly, the rime cracking along his jaw, and for a long moment he only looked at Ari through the stinging snow. {{c2}}"You're talking about the clerk from the harbour office. The one Edrin kept on to copy the weather books." He shifted his weight as the wa...

### ari-promise

> The cold had worked so deep into Ari that the thought came slow, like a stone turning in a shallow pool. Edrin had asked for something before they left, a thing to be brought back from the hills, and the asking had been quiet, made at the office door with the lamp smoking and the wind already up. The exact words were gone, worn thin by three days of storm, but the shape of the errand remained, hea...

### edrin-secret

> The journal's pages were damp at the edges, and the ink clung thin where the cold had thickened it, but the words went down clear enough: a single line, in Ari's small, careful hand, and beneath it a rough circle with a cross inside, the way a hull looks from above. The wind got under the page and made it shiver like a live thing, and a drop of seawater fell from Ari's cuff and struck the ink, spr...

### hidden-key

> Ari's fingers found the cold iron under the chapel wall's broken coping, in the hollow where two stones had settled apart, and the key came free with a faint scrape of rust. Brann watched without speaking, the tally stick still thrust through his belt, and the tide had risen past their knees so that each surge shoved them a half-step toward the wall. The sister stood at the tower's mouth with her ...

