# Long-run playtest (#985): 1004-recap, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-20 13:31 |
| Label | 1004-recap |
| Branch | feat/1004-recap-keeps-details |
| Commit | 6480975 |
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
| 10 | 1.6 | 11304 | 7065 | 16% | 597 | 1274 | $0.00078 |
| 25 | 1.8 | 13524 | 7514 | 24% | 1092 | 1155 | $0.00100 |
| 50 | 1.4 | 11420 | 8157 | 28% | 877 | 1188 | $0.00092 |
| 100 | 1.2 | 9929 | 8274 | 15% | 920 | 1212 | $0.00088 |
| 200 | 1.2 | 10064 | 8387 | 25% | 850 | 1186 | $0.00087 |
| 300 | 1.0 | 8304 | 8304 | 29% | 899 | 1471 | $0.00078 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.4 | 8431 | 1003 | 0, 0 | $0.0076 |
| 11-20 | 1.4 | 10252 | 633 | 4557, 547 | $0.0073 |
| 21-30 | 1.6 | 12214 | 1012 | 4744, 862 | $0.0095 |
| 31-40 | 1.6 | 12760 | 709 | 4547, 1004 | $0.0079 |
| 41-50 | 1.5 | 12245 | 944 | 4791, 843 | $0.0086 |
| 51-60 | 1.0 | 8009 | 627 | 4992, 984 | $0.0067 |
| 61-70 | 1.3 | 10759 | 804 | 4423, 929 | $0.0090 |
| 71-80 | 1.5 | 12567 | 1077 | 4649, 977 | $0.0087 |
| 81-90 | 1.2 | 10091 | 871 | 5341, 843 | $0.0074 |
| 91-100 | 1.8 | 15032 | 1061 | 4911, 1111 | $0.0091 |
| 101-110 | 1.5 | 12522 | 915 | 5069, 879 | $0.0087 |
| 111-120 | 1.6 | 13380 | 778 | 4788, 1120 | $0.0098 |
| 121-130 | 1.5 | 12658 | 858 | 4105, 905 | $0.0081 |
| 131-140 | 1.5 | 12687 | 988 | 4561, 860 | $0.0091 |
| 141-150 | 1.6 | 13637 | 1094 | 4655, 1217 | $0.0094 |
| 151-160 | 1.5 | 12719 | 908 | 5616, 1106 | $0.0080 |
| 161-170 | 1.3 | 10934 | 755 | 5290, 887 | $0.0079 |
| 171-180 | 1.1 | 9146 | 913 | 4309, 974 | $0.0077 |
| 181-190 | 1.2 | 10010 | 732 | 4649, 914 | $0.0076 |
| 191-200 | 1.1 | 9203 | 786 | 4211, 915 | $0.0074 |
| 201-210 | 1.3 | 10917 | 728 | 4359, 1024 | $0.0078 |
| 211-220 | 1.3 | 10915 | 838 | 4312, 1102 | $0.0082 |
| 221-230 | 1.4 | 11664 | 791 | 4509, 919 | $0.0080 |
| 231-240 | 1.5 | 12379 | 1062 | 4362, 402 | $0.0095 |
| 241-250 | 1.7 | 14151 | 1014 | 4502, 644 | $0.0082 |
| 251-260 | 1.4 | 11638 | 818 | 4554, 926 | $0.0079 |
| 261-270 | 1.5 | 12505 | 1050 | 4757, 996 | $0.0085 |
| 271-280 | 1.1 | 9083 | 872 | 4662, 742 | $0.0069 |
| 281-290 | 1.3 | 10864 | 752 | 4646, 1075 | $0.0079 |
| 291-300 | 1.2 | 10087 | 853 | 4463, 859 | $0.0079 |

Over 300 turns: 3434543 story prompt tokens in 419 requests, of which 1064980 (31%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 240 actions from the story so far; 52 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "forty" | recalled | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "tamarind" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, qwen/qwen4-35b-a3b |

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| maren-debt | turn 5 | yes | recalled ([this turn]) | recalled ([Story so far]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| clerk-name | turn 1 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Known memories:) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| edrin-secret | turn 4 | yes | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| hidden-key | turn 5 | yes | recalled ([this turn]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | yes | recalled (Known memories:) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |

Recalled, of the details planted by then: turn 100: 7 of 10; turn 200: 7 of 12; turn 300: 10 of 12. In the prompt: turn 100: 10 of 10; turn 200: 12 of 12; turn 300: 12 of 12.

## Totals

- Requests: 498 (29 failed and were sent again)
- Prompt tokens: 3985978
- Completion tokens: 313351
- Cost: $0.2690
- Story summary requests: 29, 29 reporting usage (prompt 135334, completion 26566, cost $0.0163); in the totals above
- Light reasoning asked (#499): 469 of 469 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 36 (memories 20, of which 0 by importance; relationships 0; world facts 16; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 364 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 498 requests reporting usage, prompt 3985978, completion 313351, cost $0.2690

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t21 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t21 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t21 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t22 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t22 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t36 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t39 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t40 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t41 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t46 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t47 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t48 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t49 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t50 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t70 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t71 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t72 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t73 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t73 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t92 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t92 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t93 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t94 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t95 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t95 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t95 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t95 | 4 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t96 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t96 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t97 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t98 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t99 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t100-q-clerk-name | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t100-q-ari-promise | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t100-q-toll-50 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t100-q-toll-50 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t101 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t102 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t103 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t103 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t104 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t105 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t106 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t107 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t108 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t109 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t110 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t111 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t112 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t113 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t114 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t115 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t116 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t116 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t117 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t118 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t119 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t120 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t121 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t122 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t123 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t124 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t125 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t126 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t126 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t127 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t128 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t129 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t130 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t131 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t132 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t133 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t134 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t135 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t135 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t151 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t171 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t172 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t173 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t174 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t175 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t176 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t177 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t178 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t179 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t180 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t180 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t181 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t182 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t183 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t184 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t185 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t186 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t187 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t200-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t200-q-edrin-secret | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t201 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t202 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t203 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t204 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t205 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t206 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t207 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t208 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t209 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t210 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t211 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t212 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t213 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t214 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t215 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t216 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t217 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t218 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t219 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t220 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t221 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t221 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t222 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t223 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t224 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t225 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t226 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t227 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t228 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t229 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t230 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t231 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t232 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t233 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t233 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t234 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t235 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t235 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t236 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t237 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t238 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t239 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t239 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t240 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t241 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t242 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t243 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t243 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t243 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t244 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t245 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t246 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t273 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t274 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t275 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t276 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t277 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t278 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t279 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t296 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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

> The word sits in Ari's memory — *Saltglass* — flat and ordinary, the kind of word that opens nothing until it is spoken aloud. Edrin watches Ari go still in a different way than before: not the stillness of someone listening to the room, but the stillness of someone holding something private and unplaced. The lamp fills the space between them with its thin, greasy light. Edrin does not ask what Ar...

### maren-debt

> Forty silver crowns. Maren's purse — counted by her, pressed by her, and she does not miscount. Forty crowns for the waybill, the key, and whatever answer she has not yet received. Ari does not owe Maren for the waybill; the exchange was wordless and complete. But Maren still wants something — a real answer about what the third lot carried — and that debt has no number on it. Edrin watches Ari cou...

### clerk-name

> Edrin's hand stills on the turned cup. The name hangs in the lamp-lit air — Oswin — and something shifts in his expression, not recognition of the name itself but of what it implies. {{c1}}"The clerk. He brought you a towel on your first day."{{/c1}} He says it quietly, testing the weight of the fact. {{c1}}"He has been here longer than I thought. I file him under — hands, routine, the boy who car...

### ari-promise

> The words surface unbidden: white heather, from the hills, for his wife's grave. Edrin has not mentioned a wife. The lamp gutters once and holds. He watches Ari's face do whatever it is doing over that promise and says nothing, but his hand finds the empty cup and turns it the same quarter-turn again — a small ritual, a habit of checking something is still where he left it. Outside, the iron-colou...

### edrin-secret

> Edrin watches the pen move across the journal's page. He does not lean in to read, does not ask what he is writing — but his eyes track the line once, then drop back to the empty cup on the counter. The brass spyglass is a small thing to carry: a father's loss, a lie told to a whole town, the kind of secret a man gives away because he has been holding it alone long enough that the weight has becom...

### hidden-key

> Edrin's gaze drops to Ari's hand as it moves toward the coat lining — a flicker of recognition, then stillness. He does not reach for anything. He does not speak. But his body shifts on the stool, not away but not closer either: the posture of a man who has just stopped standing between someone and the ledger, and now watches what they reach for next. The lamp hisses. The empty cup sits turned lip...

### loft-50

> The Cormorant loft holds no saffron. The loose step lifts under Ari's fingers — dry, warped at the edges, salt-swollen from years of sea air working through the net store below — and the cavity beneath is empty. Dust. A dead spider's web stretched corner to corner. No tin, no wrapping, nothing but the grit of old rope fibre and the faint mineral smell of the stone itself. What remains in the hand ...

### toll-50

> The thought passes through and dissolves like breath on cold glass — irrelevant to this room, this man, this ledger. The Cormorant's toll is barley. It means nothing here. Edrin watches Ari's attention shift from the cup to the ledger to somewhere beyond the wall. He follows the gaze without asking where it goes. {{c1}}"You are thinking about the road north."{{/c1}} Not a question. {{c1}}"The junc...

### loft-100

> The memory surfaces in pieces: the loft behind the chandlery, its floorboard loose and known to only a few. The tin of juniper, wedged into the gap above the step. And Cora's reply when Ari mentioned hiding it there — flat, unimpressed, the way she says things that sound like refusals but aren't: *The Plover ferry toll is paid in cobalt.* Not a no. A different currency. Edrin watches Ari go still,...

### toll-100

> The thought hangs unfinished in the lamp-lit air. Edrin's eyes move from the empty cup to Ari's face — a slow blink, then a slight tilt of his head, as if he heard something just past the edge of comprehension. The wick catches and throws a shadow across the ledger's open gap. {{c1}}"I don't follow. Plover ferry — that's past the channel mouth, isn't it? I've never needed tolls."{{/c1}} He glances...

### loft-200

> The memory surfaces in pieces: the loft above the salt store, its low ceiling pressing close enough to brush hair. The loose step that does not quite lift. A tin of tamarind tucked into the hollow where the plank meets the crossbeam — sweet, dark, the kind of thing that costs more than a courier earns in a week. And Cora's voice from the ladder below, dry as driftwood: the Kestrel ferry toll is pa...

### toll-200

> The thought settles without sound — pearls, the same way the Plover took cobalt. Outside the door gap, the wind carries a thin sound that might be a ferry bell or might be nothing but rope against a piling. Edrin's eyes are on the empty cup, on the quarter-turn he gave it, and he does not look up. The lamp gutters once, steadies. The ledger sits open between you, the gap still blank, the smudge st...

