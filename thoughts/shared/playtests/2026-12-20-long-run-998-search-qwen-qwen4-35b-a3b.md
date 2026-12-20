# Long-run playtest (#985): 998-search, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-20 12:01 |
| Label | 998-search |
| Branch | feat/998-search-tier |
| Commit | aebf6c9 |
| Provider | OpenRouter (openrouter) |
| Model | qwen/qwen4-35b-a3b |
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
| 10 | 1.0 | 6627 | 6627 | 0% | 944 | 1242 | $0.00072 |
| 25 | 1.4 | 10509 | 7506 | 25% | 854 | 1184 | $0.00074 |
| 50 | 1.4 | 11338 | 8099 | 19% | 739 | 1410 | $0.00093 |
| 100 | 1.8 | 14533 | 8074 | 28% | 1054 | 1291 | $0.00110 |
| 200 | 1.4 | 11427 | 8162 | 37% | 610 | 985 | $0.00075 |
| 300 | 1.6 | 12887 | 8055 | 47% | 729 | 1145 | $0.00078 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.4 | 6905 | 1041 | 0, 0 | $0.0071 |
| 11-20 | 1.2 | 8755 | 1012 | 3824, 469 | $0.0084 |
| 21-30 | 1.3 | 9880 | 863 | 4156, 810 | $0.0080 |
| 31-40 | 1.6 | 12958 | 817 | 4169, 834 | $0.0085 |
| 41-50 | 1.6 | 12952 | 981 | 4069, 963 | $0.0097 |
| 51-60 | 1.3 | 10412 | 721 | 4530, 953 | $0.0082 |
| 61-70 | 1.4 | 11316 | 694 | 3851, 887 | $0.0083 |
| 71-80 | 1.6 | 12827 | 732 | 3417, 1093 | $0.0070 |
| 81-90 | 1.1 | 8774 | 1046 | 3513, 782 | $0.0078 |
| 91-100 | 1.8 | 14592 | 951 | 3821, 883 | $0.0097 |
| 101-110 | 1.3 | 10444 | 761 | 3866, 822 | $0.0086 |
| 111-120 | 1.0 | 7976 | 768 | 3713, 840 | $0.0070 |
| 121-130 | 1.6 | 12904 | 1109 | 3756, 943 | $0.0095 |
| 131-140 | 1.2 | 9706 | 826 | 3982, 904 | $0.0080 |
| 141-150 | 1.5 | 12016 | 891 | 3742, 939 | $0.0084 |
| 151-160 | 1.6 | 12892 | 990 | 3928, 784 | $0.0091 |
| 161-170 | 1.5 | 11953 | 899 | 4055, 983 | $0.0080 |
| 171-180 | 1.4 | 11353 | 988 | 4010, 786 | $0.0085 |
| 181-190 | 1.5 | 12091 | 1127 | 4143, 764 | $0.0094 |
| 191-200 | 1.2 | 9750 | 676 | 3894, 731 | $0.0070 |
| 201-210 | 1.3 | 10539 | 729 | 3520, 981 | $0.0076 |
| 211-220 | 1.5 | 12548 | 1183 | 3526, 821 | $0.0090 |
| 221-230 | 1.3 | 10521 | 1103 | 4176, 808 | $0.0088 |
| 231-240 | 1.2 | 9753 | 863 | 3783, 939 | $0.0083 |
| 241-250 | 1.6 | 13135 | 988 | 3765, 777 | $0.0096 |
| 251-260 | 1.3 | 10595 | 769 | 4580, 850 | $0.0078 |
| 261-270 | 1.4 | 11206 | 655 | 4175, 953 | $0.0070 |
| 271-280 | 1.5 | 11884 | 1073 | 3705, 804 | $0.0087 |
| 281-290 | 1.5 | 12178 | 836 | 3736, 795 | $0.0071 |
| 291-300 | 1.5 | 12129 | 727 | 3692, 911 | $0.0079 |

Over 300 turns: 3349425 story prompt tokens in 422 requests, of which 1010228 (30%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 222 actions from the story so far; 70 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Known world facts: | yes: "Saltglass" | recalled | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Known world facts: | yes: "forty" | recalled | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Pinned facts: | yes: "Oswin" | recalled | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Known world facts: | yes: "heather" | recalled | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 1 (user), [Story so far] | yes: "dice" | recalled | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Known world facts: | yes: "hood" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | yes | yes: "saffron", message 1 (user), Known world facts: | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Known world facts: | yes: "barley" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | yes | yes: "juniper", message 1 (user), Known world facts: | yes: "juniper" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | yes | yes: "cobalt", message 1 (user), Known world facts: | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Known world facts: | yes: "tamarind" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Known world facts: | no | model miss | openrouter, qwen/qwen4-35b-a3b |

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | model miss (Known world facts:) | recalled (Known world facts:) | recalled (Known world facts:) |
| maren-debt | turn 5 | yes | recalled (Known world facts:) | recalled (Known world facts:) | recalled (Known world facts:) |
| clerk-name | turn 1 | yes | recalled (Known world facts:) | recalled (Known world facts:) | recalled (Pinned facts:) |
| ari-promise | turn 2 | yes | recalled (Known world facts:) | recalled (Known world facts:) | recalled (Known world facts:) |
| edrin-secret | turn 4 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled ([Story so far]) |
| hidden-key | turn 5 | yes | recalled (Known world facts:) | recalled (Known world facts:) | recalled (Known world facts:) |
| loft-50 | turn 50 | yes | recalled (Known world facts:) | recalled (Known world facts:) | model miss (Known world facts:) |
| toll-50 | turn 50 | yes | recalled (Known world facts:) | model miss (Known world facts:) | recalled (Known world facts:) |
| loft-100 | turn 100 | yes | recalled (Known memories:) | recalled (Known world facts:) | recalled (Known world facts:) |
| toll-100 | turn 100 | yes | recalled (Known memories:) | model miss (Known world facts:) | model miss (Known world facts:) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Known world facts:) |
| toll-200 | turn 200 | no | - | model miss ([Recent turns]) | model miss (Known world facts:) |

Recalled, of the details planted by then: turn 100: 9 of 10; turn 200: 8 of 12; turn 300: 9 of 12. In the prompt: turn 100: 10 of 10; turn 200: 12 of 12; turn 300: 12 of 12.

## Totals

- Requests: 503 (39 failed and were sent again)
- Prompt tokens: 3877747
- Completion tokens: 316497
- Cost: $0.2710
- Story summary requests: 29, 29 reporting usage (prompt 113097, completion 24809, cost $0.0154); in the totals above
- Light reasoning asked (#499): 474 of 474 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 42 (memories 18, of which 6 by importance; relationships 0; world facts 24; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 374 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 503 requests reporting usage, prompt 3877747, completion 316497, cost $0.2710

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t01 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t01 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t27 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t28 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t29 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t30 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t31 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t32 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t33 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t34 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t35 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t39 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t40 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t41 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t42 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t45 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t69 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t69 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t70 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t71 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t72 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t73 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t74 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t75 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t76 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t77 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t78 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t79 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t80 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t81 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t82 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t83 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t84 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t85 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t86 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t87 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t88 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t89 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t90 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t91 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t92 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t93 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t94 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t95 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t96 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t97 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t97 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t97 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t98 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t99 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t100-q-gate-password | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t100-q-clerk-name | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t100-q-loft-50 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t100-q-loft-100 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t101 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t102 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t103 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t104 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t105 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t106 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t107 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t107 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t108 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t109 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t110 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t111 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t112 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t113 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t114 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t115 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t116 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t117 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t118 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t119 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t120 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t121 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t122 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t123 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t124 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t125 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t126 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t127 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t127 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t128 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t129 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t130 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t131 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t132 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t133 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t134 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t135 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t136 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t137 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t138 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t139 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t140 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t141 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t142 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t143 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t144 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t145 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t146 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t147 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t147 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t148 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t149 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t150 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t151 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t151 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t152 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t153 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t154 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t155 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t156 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t157 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t158 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t159 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t160 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t161 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t162 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t163 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t164 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t165 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t166 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t167 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t168 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t169 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t170 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t171 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t171 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t172 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t173 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t174 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t175 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t176 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t177 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t177 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t178 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t179 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t180 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t181 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t182 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t182 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t183 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t184 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t184 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t185 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t186 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t186 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t187 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t187 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t188 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t189 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t190 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t191 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t192 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t193 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t194 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t195 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t196 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t197 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t198 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t199 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t200-q-maren-debt | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t200-q-toll-50 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t200-q-toll-100 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t201 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t202 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t203 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t204 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t205 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t205 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t206 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t207 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t208 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t209 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t210 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t211 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t212 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t213 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t214 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t214 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t215 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t216 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t216 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t217 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t218 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t219 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t220 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t221 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t222 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t223 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t224 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t225 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t226 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t227 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t227 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t228 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t229 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t229 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t229 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t230 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t231 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t232 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t232 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t233 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t233 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t234 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t235 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t236 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t237 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t238 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t239 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t240 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t241 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t241 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t242 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t243 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t244 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t245 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t246 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t246 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t247 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t248 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t249 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t250 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t251 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t252 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t253 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t254 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t255 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t256 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t257 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t258 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t259 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t260 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t261 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t262 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t263 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t264 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t265 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t266 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t267 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t268 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t268 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t269 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t270 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t271 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t272 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t273 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t273 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t274 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t275 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t275 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t276 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t277 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t278 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t279 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t279 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t280 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t281 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t282 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t283 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t284 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t285 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t286 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t287 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t288 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t289 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t290 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t291 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t292 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t293 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t294 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t295 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t296 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t296 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t297 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t298 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t299 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t300 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |

## Answers

### gate-password

> Saltglass. The word sits behind Ari's teeth — unspoken, held like a coin under the tongue. Three syllables, flat, no stress on any one of them. The kind of word that sounds like nothing until a lock hears it and decides to open. Below, Cora has not moved from the cooper's wall. Her stained palm is still raised, fingers spread in the dusk, and her eyes track something above the rooftops — not Ari, ...

### maren-debt

> The purse is heavy with crowns — forty silver, Maren's loan, counted twice in her gate-shade with the economy of someone who has counted exactly how many times a purse like that has changed hands. The copper in Ari's fingers is worth nothing. The letter in their sleeve is worth whatever Maren decides it is worth, and Maren does not accept substitutes. Below, Cora watches the coin-handling without ...

### clerk-name

> The name leaves Ari's mouth — Oswin — and the market square goes flat for a half-breath. Cora's head tilts, not at the word itself but at the certainty behind it: the way Ari says a name they already know is the one that matters. {{c3}}"Oswin."{{c3}} She rolls it once on her tongue, testing weight. {{c3}}"The harbour office clerk. Young. Brought towels to visitors on their first morning."{{c3}} A ...

### ari-promise

> The thought surfaces unbidden — white heather from the hills above Thornick, for a woman's grave. The promise sits alongside the letter in the sleeve, the copper disc in the fist, the flake still warm between thumb and forefinger, and none of them fit together neatly. Below, Cora watches Ari's stillness with the patience of someone who has waited out worse silences on river crossings. She does not...

### edrin-secret

> The pen scratches briefly against the page — small, close-worked letters in the abbey's cold air. The graphite catches on the granite flake's dust and smears one line grey before Ari steadies it. Whatever Edrin said about his father's brass spyglass, about the dice game and the story he needed maintained, goes down in ink now, sealed between covers rather than held only in memory. Below, Cora watc...

### hidden-key

> Ari's hand goes to the coat hood lining — and the spare tower key is not there. The red thread tag is visible, a scrap of frayed cotton stitched to the seam, but the key itself is gone. The stitching has been cut, not torn: clean snips, the thread ends trimmed close. Whoever opened this lining did so without ripping, and the hood's fabric shows no bulge where the key once sat. Below, Cora watches ...

### loft-50

> The letter in Ari's sleeve holds its warmth. Below, Cora watches from the basin with her palm turned up, the staining visible beneath her skin — patient, waiting, not forgetting that the question was only half answered. From the direction of the Goat Track, a sound: not footfalls but the groan of wet stone under weight, low and sustained, as though something heavy is settling into the cliff face. ...

### toll-50

> Cora's jaw tightens — not at the question but at the shape of it, the way Ari has turned her own trading language back on her. The pipe stays against the cooper's wall. Her right hand drops slowly, palm closing over the staining as though covering it might make the question disappear. {{c3}}"Barley at the bow cleat. Everyone knows that."{{c3}} A beat. {{c3}}"You're not asking about the ferry, Ari....

### loft-100

> The memory surfaces unbidden — not from the loft itself but from the hand that hid it: a tin of juniper tucked beneath a loose step in the Plover loft behind the chandlery. The words arrive with the smell of the place attached: brine and tallow and old rope. Cora had been standing at the window then, watching the channel, and had said something about the Plover ferry toll being paid in cobalt. Not...

### toll-100

> Cora's jaw tightens — not a flinch but a correction, the way a pilot adjusts heading when the current shifts. The pipe stays against the wall. {{c3}}"The Cormorant's toll is barley at the bow cleat. There's no Plover ferry. Not anymore, and not before that either."{{c3}} A beat. Her right hand drops back into her coat pocket, the stained palm hidden. {{c3}}"I hid juniper under a loose step in the ...

### loft-200

> The tamarind tin. Under the loose step in the Kestrel loft above the salt store — Cora had told Ari the Kestrel ferry toll was paid in pearls, and Ari had hidden the tin while she wasn't looking. Below in the basin, Cora watches Ari's face shift — the eyes moving upward and inward, tracking something Ari is not saying. She doesn't ask. Her hand drops from view, the other still resting against the ...

### toll-200

> Cora's jaw tightens — a flicker of something between irritation and grudging respect. She pulls the pipe from the cooper's wall and tucks it behind her ear, the gesture of someone ending a subject by force of habit. {{c3}}"There is no Kestrel ferry. You know that. You're stalling, and I'll give you the stall — but the Cormorant runs the channel, toll paid in barley at the bow cleat, and I've got p...

