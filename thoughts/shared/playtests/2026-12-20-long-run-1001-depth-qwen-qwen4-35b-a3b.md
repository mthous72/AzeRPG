# Long-run playtest (#985): 1001-depth, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-20 09:40 |
| Label | 1001-depth |
| Branch | feat/1001-recap-depth-probes |
| Commit | 2636161 |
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
| 10 | 1.8 | 12063 | 6702 | 47% | 796 | 1201 | $0.00068 |
| 25 | 1.2 | 9439 | 7866 | 38% | 1152 | 3315 | $0.00070 |
| 50 | 1.4 | 10927 | 7805 | 38% | 567 | 1006 | $0.00072 |
| 100 | 1.4 | 11012 | 7865 | 48% | 463 | 1205 | $0.00062 |
| 200 | 1.0 | 8116 | 8116 | 28% | 880 | 1080 | $0.00075 |
| 300 | 1.4 | 11041 | 7887 | 32% | 737 | 992 | $0.00078 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.6 | 9086 | 1057 | 0, 0 | $0.0066 |
| 11-20 | 1.2 | 8524 | 674 | 3959, 542 | $0.0065 |
| 21-30 | 1.1 | 8502 | 975 | 3217, 905 | $0.0071 |
| 31-40 | 1.6 | 12705 | 852 | 4002, 907 | $0.0077 |
| 41-50 | 1.3 | 10188 | 665 | 4171, 881 | $0.0067 |
| 51-60 | 1.5 | 11749 | 671 | 3538, 715 | $0.0067 |
| 61-70 | 1.4 | 10887 | 578 | 3494, 791 | $0.0064 |
| 71-80 | 1.3 | 10133 | 834 | 3552, 685 | $0.0068 |
| 81-90 | 1.3 | 10082 | 703 | 4066, 837 | $0.0068 |
| 91-100 | 1.6 | 12641 | 605 | 3231, 814 | $0.0064 |
| 101-110 | 1.3 | 10162 | 933 | 4016, 827 | $0.0074 |
| 111-120 | 1.5 | 11934 | 769 | 3726, 851 | $0.0078 |
| 121-130 | 1.3 | 10459 | 844 | 4018, 712 | $0.0070 |
| 131-140 | 1.5 | 12394 | 956 | 3713, 867 | $0.0078 |
| 141-150 | 1.6 | 13152 | 907 | 4187, 379 | $0.0078 |
| 151-160 | 1.4 | 11463 | 956 | 3703, 551 | $0.0074 |
| 161-170 | 1.4 | 11518 | 1001 | 4310, 635 | $0.0089 |
| 171-180 | 1.2 | 9836 | 781 | 4023, 1112 | $0.0069 |
| 181-190 | 1.2 | 9715 | 699 | 3697, 1162 | $0.0068 |
| 191-200 | 1.1 | 8926 | 718 | 3465, 801 | $0.0065 |
| 201-210 | 1.0 | 8156 | 1000 | 3411, 646 | $0.0071 |
| 211-220 | 1.4 | 11433 | 1120 | 3853, 879 | $0.0080 |
| 221-230 | 1.6 | 13081 | 777 | 4424, 879 | $0.0078 |
| 231-240 | 1.5 | 12263 | 842 | 4221, 879 | $0.0076 |
| 241-250 | 1.4 | 11465 | 886 | 3853, 718 | $0.0080 |
| 251-260 | 1.4 | 11670 | 901 | 3645, 753 | $0.0086 |
| 261-270 | 1.4 | 11508 | 895 | 4308, 828 | $0.0078 |
| 271-280 | 1.3 | 10671 | 755 | 3988, 773 | $0.0072 |
| 281-290 | 1.1 | 8990 | 697 | 3889, 975 | $0.0067 |
| 291-300 | 1.2 | 9537 | 626 | 3637, 412 | $0.0065 |

Over 300 turns: 3228273 story prompt tokens in 407 requests, of which 1282325 (40%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 223 actions from the story so far; 69 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 0 (system), [this turn] | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | no | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | yes | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | yes | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | model miss (Known places:) | model miss (Known places:) | model miss ([this turn]) |
| maren-debt | turn 5 | yes | recalled ([Story so far]) | context miss | context miss |
| clerk-name | turn 1 | no | recalled ([Story so far]) | context miss | context miss |
| ari-promise | turn 2 | yes | recalled ([Story so far]) | context miss | context miss |
| edrin-secret | turn 4 | yes | recalled (Known world facts:) | context miss | context miss |
| hidden-key | turn 5 | yes | recalled ([Story so far]) | context miss | context miss |
| loft-50 | turn 50 | no | context miss | context miss | context miss |
| toll-50 | turn 50 | no | context miss | context miss | context miss |
| loft-100 | turn 100 | yes | model miss ([this turn]) | model miss (Known places:) | context miss |
| toll-100 | turn 100 | yes | recalled ([Recent turns]) | context miss | context miss |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | context miss |
| toll-200 | turn 200 | no | - | recalled ([Recent turns]) | context miss |

Recalled, of the details planted by then: turn 100: 6 of 10; turn 200: 1 of 12; turn 300: 0 of 12. In the prompt: turn 100: 8 of 10; turn 200: 4 of 12; turn 300: 1 of 12.

## Totals

- Requests: 480 (19 failed and were sent again)
- Prompt tokens: 3687671
- Completion tokens: 295931
- Cost: $0.2356
- Story summary requests: 29, 29 reporting usage (prompt 111317, completion 22716, cost $0.0145); in the totals above
- Light reasoning asked (#499): 451 of 451 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 23 (memories 14, of which 1 by importance; relationships 0; world facts 9; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 354 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 480 requests reporting usage, prompt 3687671, completion 295931, cost $0.2356

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t04 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t09 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t15 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t16 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t16 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t60 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t60 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t83 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t83 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t94 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t94 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t95 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t96 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t97 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t98 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t99 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t100-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t101 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t102 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t103 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t103 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t104 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t104 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t116 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t117 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t118 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t119 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t120 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t121 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t122 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t122 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t123 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t124 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t125 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t126 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t127 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t139 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t139 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t140 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t141 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t142 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t143 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t144 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t145 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t146 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t147 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t148 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t149 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t150 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t150 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t170 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t170 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t171 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t172 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t173 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t174 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t175 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t176 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t177 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t178 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t179 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t180 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t181 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t182 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t183 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t184 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t185 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t186 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t200-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t200-q-hidden-key | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t200-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t200-q-toll-200 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t220 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t220 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t221 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t233 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t234 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t235 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t236 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t236 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t237 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t238 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t239 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t240 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t241 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t242 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t242 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t243 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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
| long-t263 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| long-t263 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t264 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t265 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t266 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t267 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| long-t268 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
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

> Edrin watches her crouch on the cold stone step, one hand working at the frayed strap, the other stilling on her satchel's leather. He doesn't repeat his question. The market door creaks behind him on its hinge — a slow, rhythmic sound that matches nothing in the wind — and he turns his attention back to the empty lane. The dust band beyond the rooflines has not moved. The bell above the abbey sta...

### maren-debt

> The cobbles are cold through her boots and the strap is still half-unravelled in her lap. Edrin watches her count without moving from the doorway. The drying racks behind him have gone still — no creak, no gust. Whatever wind was moving through the square has died against the rooflines. {{c1}}That's not what I asked for.{{/c1}} A beat. {{c1}}I gave you a dead man's name. You gave me a purse.{{/c1}...

### clerk-name

> Edrin listens. The words hang in the cold between them — a name, a clerk, a towel on a first day. He doesn't react to the detail itself, but something in his posture shifts: the careful neutrality of a man hearing a piece of information he didn't place. His eyes track her face the way the lane tells him things, like Crast taught him — still, reading. {{c1}}I don't know your first day. I don't know...

### ari-promise

> The strap gives beneath her thumbnail and the frayed thread pulls free in a single dark filament. She works it loose without looking, fingers finding the path by memory alone. The satchel opens. Inside: the oilcloth waybill tube with its brass cap and unfamiliar wax seal, the sprocket pin with its fine-tooth spacing, and nothing else that answers a question about what waits in the hills. Edrin wat...

### edrin-secret

> The stone step is cold through her trousers and the journal sits heavy in her lap. She writes by the grey light that filters under the cloud — the date, the fact of it, whatever she can fix before the wind takes the page from her hands. The pencil scratches loud in the square's silence. Edrin watches her write. He doesn't step closer, doesn't ask what she's putting down, but his weight shifts from...

### hidden-key

> Edrin watches her reach — a small motion, half toward her pack, half toward nothing he can identify. His eyes track the movement without following it to any conclusion he can name. {{c1}}That's not a trade.{{/c1}} His voice carries the same flat patience, but underneath it something thinner — the sound of a man who has given up something real and is standing in the cost of it. {{c1}}I gave you Cra...

### loft-50

> The Cormorant loft. She knows the name — a storage room above the net-menders on Quay Street, rented under a name she used two winters back when the letters she carried weren't the kind people asked questions about. The lock is iron, the key is brass, and the key is on her ring. She can still feel the weight of it against her thumb when she reaches for her keys. Edrin watches her reach for the key...

### toll-50

> The thought sits in her head, unspoken. Edrin doesn't hear it. He stays in the doorway with his weight on one hip, watching the lane, and the silence between them holds the shape of something neither has chosen to break. {{c1}}You're not going to tell me.{{/c1}} Not a question. He pushes off the door frame and takes two steps back into the market interior, where the drying racks throw their pale s...

### loft-100

> The memory comes in fragments — a beam low enough to duck under, the smell of fish oil soaked into old plank, and a tin box wedged behind a loose brace where the roof line met the wall. She'd chosen that spot for the gap: narrow enough that a hand could reach in but an eye couldn't see from outside. The box is gone now. Someone found it, or she never put anything in it at all — the memory won't re...

### toll-100

> Edrin reads the question for what it is — another direction, another thing he's supposed to already know. He watches her for a long moment from the doorway, the wind pressing his coat flat against his frame. {{c1}}The Plover ferry?{{/c1}} He repeats the name like a stone he's turning over in his hand. {{c1}}There's no ferry at the Plover. Hasn't been since the channel moved.{{/c1}} He pushes off t...

### loft-200

> The Kestrel loft — the ropewalk overhang above the salt store, where she'd climbed without committing to a route. The fresh hemp strand from the dead skein she'd found there. The pin she'd pulled free and held up to the shutter gap. What she'd hidden: nothing. She'd left nothing behind. The loft was a vantage, not a cache. Whatever she'd come looking for, she'd never stashed it there — or if she h...

### toll-200

> The thought stays behind her teeth — unspoken, private. Edrin doesn't read it on her face. He reads something else: the way her attention has shifted past him, past the lane, toward something only she can see. He shifts his weight off the door frame and steps onto the cobbles, close enough now that she can see the salt-cracking in his knuckles, the grey at his temples lit flat by the pre-dawn sky....

