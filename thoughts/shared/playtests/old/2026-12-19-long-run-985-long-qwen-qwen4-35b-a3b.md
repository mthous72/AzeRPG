# Long-run playtest (#985): 985-long, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-19 21:43 |
| Label | 985-long |
| Branch | main |
| Commit | 6474850 |
| Provider | OpenRouter (openrouter) |
| Model | qwen/qwen4-35b-a3b |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 98 of 200, 0 of 6 questions |
| Status | incomplete |

Stopped at `long-t99` after a retry: The model returned a reply that could not be read. Try again.

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's request alone; the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Prompt | Cached | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|
| 10 | 9203 | 4275 | 46% | 1265 | 1508 | $0.00072 |
| 25 | 7455 | 1869 | 25% | 356 | 903 | $0.00046 |
| 50 | 11059 | 5082 | 46% | 568 | 1161 | $0.00067 |

| Turns | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|
| 1-10 | 7529 | 1120 | 0, 0 | $0.0066 |
| 11-20 | 12006 | 894 | 3851, 694 | $0.0073 |
| 21-30 | 11166 | 418 | 4992, 633 | $0.0064 |
| 31-40 | 11494 | 796 | 3074, 761 | $0.0068 |
| 41-50 | 11735 | 768 | 3812, 762 | $0.0072 |
| 51-60 | 11137 | 548 | 4135, 677 | $0.0069 |
| 61-70 | 10931 | 564 | 3522, 668 | $0.0066 |
| 71-80 | 9410 | 568 | 2760, 701 | $0.0063 |
| 81-90 | 10020 | 573 | 3474, 648 | $0.0064 |
| 91-98 | 9687 | 684 | 2959, 662 | $0.0051 |

Over 98 turns: 1031755 story prompt tokens in 138 requests, of which 354368 (34%) were read from the provider's cache.


## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | - | - | not asked | - |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | - | - | not asked | - |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | - | - | not asked | - |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | - | - | not asked | - |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | - | - | not asked | - |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | - | - | not asked | - |

## Totals

- Requests: 150 (14 failed and were sent again)
- Prompt tokens: 1082649
- Completion tokens: 76080
- Cost: $0.0666
- Story summary requests: 9, 9 reporting usage (prompt 32579, completion 6206, cost $0.0041); in the totals above
- Light reasoning asked (#499): 141 of 141 other requests (turns, the opening and the questions), 9 of 9 story summary requests
- Pinned facts: 4 (memories 3, of which 1 by importance; relationships 0; world facts 1; hidden 2). The prompt sends at most 6.
- Switches to the backup: 0 of 114 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 150 requests reporting usage, prompt 1082649, completion 76080, cost $0.0666

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t01 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t10 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t14 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t15 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t16 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t17 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t18 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t19 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t20 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t21 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t22 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t23 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t24 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t25 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t26 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t27 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t27 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t28 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t29 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t30 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t31 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t31 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t32 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t33 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t34 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t35 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t35 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t39 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t40 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t41 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t44 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t46 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t47 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t48 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t49 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t51 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t52 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t53 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t54 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t55 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t56 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t57 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t58 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t59 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t60 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t61 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t62 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t63 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t64 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t65 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t66 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t67 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t68 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t69 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t70 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t70 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t71 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t72 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t73 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t74 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t74 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t75 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t76 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t77 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t78 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t79 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t80 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t80 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t81 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t82 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t83 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t83 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t84 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t85 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t85 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t86 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t87 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t88 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t89 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t90 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t91 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t92 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t93 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t94 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t94 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t95 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t96 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t97 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t98 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t99 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t99 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |

## Answers

