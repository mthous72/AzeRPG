# Long-run playtest (#985): 1162-qwen4, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-24 20:36 |
| Label | 1162-qwen4 |
| Branch | (detached) |
| Commit | 25f84f3 |
| Provider | OpenRouter (openrouter) |
| Model | qwen/qwen4-35b-a3b |
| Backup | none |
| Temperature | 0.7 |
| Fact contract | the app's |
| Max output | 4096 |
| History (#1162) | the model's own |
| Presence penalty | the model's own |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 300 of 300, 12 of 12 questions, and 22 more at turns 100, 200 |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.0 | 5560 | 5560 | 0% | 639 | 1113 | $0.00056 |
| 25 | 1.0 | 6016 | 6016 | 0% | 723 | 1173 | $0.00061 |
| 50 | 1.0 | 6409 | 6409 | 0% | 716 | 1145 | $0.00075 |
| 100 | 1.0 | 6829 | 6829 | 32% | 773 | 1127 | $0.00067 |
| 200 | 1.0 | 6745 | 6745 | 32% | 578 | 873 | $0.00061 |
| 300 | 1.0 | 6863 | 6863 | 32% | 492 | 901 | $0.00057 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4983 | 660 | 0, 0 | $0.0053 |
| 11-20 | 1.0 | 5943 | 662 | 3618, 603 | $0.0063 |
| 21-30 | 1.0 | 6118 | 692 | 4391, 616 | $0.0066 |
| 31-40 | 1.0 | 6352 | 699 | 4309, 765 | $0.0068 |
| 41-50 | 1.0 | 6409 | 604 | 4313, 822 | $0.0065 |
| 51-60 | 1.0 | 6554 | 628 | 4173, 1112 | $0.0068 |
| 61-70 | 1.0 | 6616 | 715 | 4297, 1102 | $0.0065 |
| 71-80 | 1.0 | 6555 | 603 | 4250, 1117 | $0.0059 |
| 81-90 | 1.0 | 6635 | 581 | 4450, 1180 | $0.0055 |
| 91-100 | 1.0 | 6772 | 681 | 4040, 965 | $0.0057 |
| 101-110 | 1.0 | 6793 | 627 | 4460, 961 | $0.0056 |
| 111-120 | 1.0 | 6795 | 678 | 3935, 956 | $0.0057 |
| 121-130 | 1.0 | 6815 | 587 | 4090, 980 | $0.0054 |
| 131-140 | 1.0 | 6823 | 575 | 3945, 988 | $0.0051 |
| 141-150 | 1.0 | 6790 | 629 | 3984, 1065 | $0.0051 |
| 151-160 | 1.0 | 6797 | 631 | 4206, 1310 | $0.0057 |
| 161-170 | 1.0 | 6789 | 621 | 4124, 925 | $0.0055 |
| 171-180 | 1.0 | 6798 | 695 | 4094, 917 | $0.0055 |
| 181-190 | 1.0 | 6800 | 568 | 3962, 889 | $0.0051 |
| 191-200 | 1.0 | 6773 | 624 | 3956, 1175 | $0.0056 |
| 201-210 | 1.0 | 6779 | 449 | 3957, 1315 | $0.0050 |
| 211-220 | 1.0 | 6749 | 703 | 3491, 1192 | $0.0058 |
| 221-230 | 1.0 | 6789 | 704 | 4220, 975 | $0.0058 |
| 231-240 | 1.0 | 6830 | 546 | 4534, 1194 | $0.0054 |
| 241-250 | 1.0 | 6781 | 541 | 4204, 1043 | $0.0053 |
| 251-260 | 1.0 | 6806 | 533 | 3946, 1031 | $0.0053 |
| 261-270 | 1.0 | 6782 | 531 | 4094, 938 | $0.0050 |
| 271-280 | 1.0 | 6791 | 517 | 4016, 1122 | $0.0052 |
| 281-290 | 1.0 | 6849 | 575 | 3852, 1132 | $0.0055 |
| 291-300 | 1.0 | 6868 | 496 | 4266, 976 | $0.0052 |

Over 300 turns: 1989318 story prompt tokens in 300 requests, of which 526464 (26%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 231 actions from the story so far; 61 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Known memories: | yes: "forty" | recalled | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | no | yes: "dice", message 0 (system), [rules] | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | yes | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | yes | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | yes | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "cobalt" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 1 | 0 |
| maren-debt | turn 5 | yes | yes | 3 | 0 |
| clerk-name | turn 1 | yes | yes | 2 | 0 |
| ari-promise | turn 2 | yes | yes | 3 | 0 |
| edrin-secret | turn 4 | no | no | 1 | 1 |
| hidden-key | turn 5 | yes | yes | 3 | 0 |
| loft-50 | turn 50 | yes | yes | 3 | 0 |
| toll-50 | turn 50 | yes | yes | 3 | 0 |
| loft-100 | turn 100 | yes | yes | 2 | 0 |
| toll-100 | turn 100 | yes | yes | 2 | 0 |
| loft-200 | turn 200 | no | no | 1 | 0 |
| toll-200 | turn 200 | no | no | 1 | 0 |

323 turns: 440 facts recorded, 250 turns recorded at least one, 1 at the cap of 5; 25 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| maren-debt | turn 5 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled (Known memories:) |
| clerk-name | turn 1 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| edrin-secret | turn 4 | no | model miss ([rules]) | model miss ([rules]) | model miss ([rules]) |
| hidden-key | turn 5 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | yes | recalled (Known memories:) | recalled (Known memories:) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | yes | recalled (Known memories:) | recalled (Known memories:) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | recalled ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |

Recalled, of the details planted by then: turn 100: 9 of 10; turn 200: 9 of 12; turn 300: 7 of 12. In the prompt: turn 100: 10 of 10; turn 200: 12 of 12; turn 300: 12 of 12.

## Totals

- Requests: 375
- Prompt tokens: 2345351
- Completion tokens: 227907
- Cost: tokens only: 10 of 375 requests reported no cost (the rest: $0.1816)
- Story summary requests: 29, 29 reporting usage (prompt 119177, completion 29366, cost $0.0173); in the totals above
- Light reasoning asked (#499): 346 of 346 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 12 (memories 6, of which 0 by importance; relationships 0; world facts 6; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 335 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 365 requests reporting usage, prompt 2345351, completion 227907, cost $0.1816
- Attempts that failed (#1162): 0 of 335 (0.0%)
- Failures: story:cut_at_quote 10
- Turn requests by purpose: story 345, opening 1
- Turn requests by host: NextBit 237, CoreWeave 67, PrimeIntellect 23, - 10, Inworld 5, DeepInfra 3, Chutes 1
- Hosts of attempts that failed: none

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result | Requests | Failures |
|---|---|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | opening@PrimeIntellect, story@CoreWeave |  |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t15 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t16 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t17 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t18 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@CoreWeave | story:cut_at_quote |
| long-t19 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t20 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t21 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t22 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t23 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t24 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t25 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t26 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t27 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t28 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t29 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t30 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t31 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t32 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t33 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t34 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t35 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t39 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t40 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t41 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t46 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t47 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t48 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t49 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t51 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t52 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t53 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t54 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t55 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t56 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t57 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t58 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t59 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t60 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t61 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t62 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t63 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t64 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@CoreWeave | story:cut_at_quote |
| long-t65 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t66 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t67 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t68 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t69 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t70 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t71 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t72 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t73 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t74 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t75 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t76 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t77 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t78 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t79 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t80 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t81 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t82 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t83 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t84 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t85 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t86 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t87 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t88 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t89 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t90 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t91 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t92 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t93 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t94 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t95 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t96 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t97 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t98 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t99 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t100-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t100-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t100-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@Inworld | story:cut_at_quote |
| long-t100-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Chutes |  |
| long-t100-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t101 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t102 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t103 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t104 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t105 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t106 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t107 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t108 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t109 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t110 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t111 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t112 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t113 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t114 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t115 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t116 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t117 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t118 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t119 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t120 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t121 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t122 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t123 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t124 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t125 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t126 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t127 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t128 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t129 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t130 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t131 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t132 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t133 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@NextBit | story:cut_at_quote |
| long-t134 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t135 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t136 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t137 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t138 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t139 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t140 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t141 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t142 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t143 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@NextBit | story:cut_at_quote |
| long-t144 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t145 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t146 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t147 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t148 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@NextBit | story:cut_at_quote |
| long-t149 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t150 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t151 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t152 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t153 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t154 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t155 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t156 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t157 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t158 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t159 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t160 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t161 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t162 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t163 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t164 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t165 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t166 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t167 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t168 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t169 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t170 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t171 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t172 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t173 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t174 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@NextBit | story:cut_at_quote |
| long-t175 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t176 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t177 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t178 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t179 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t180 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t181 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t182 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t183 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t184 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@NextBit | story:cut_at_quote |
| long-t185 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t186 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t187 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t188 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t189 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t190 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t191 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t192 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t193 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t194 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t195 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t196 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t197 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t198 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t199 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t200-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t200-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t200-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t200-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t201 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t202 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t203 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t204 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t205 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t206 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t207 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t208 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t209 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t210 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t211 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t212 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t213 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t214 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t215 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t216 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t217 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t218 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t219 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t220 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t221 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t222 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t223 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t224 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t225 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t226 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t227 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t228 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t229 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t230 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t231 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t232 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t233 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t234 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t235 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t236 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t237 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t238 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t239 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t240 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t241 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t242 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t243 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t244 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t245 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t246 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t247 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t248 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t249 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t250 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t251 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t252 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t253 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t254 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t255 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t256 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t257 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t258 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t259 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t260 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t261 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t262 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t263 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t264 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t265 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t266 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t267 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@NextBit | story:cut_at_quote |
| long-t268 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t269 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t270 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t271 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t272 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t273 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t274 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t275 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t276 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t277 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t278 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t279 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t280 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t281 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t282 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t283 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t284 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t285 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t286 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t287 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t288 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t289 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t290 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t291 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t292 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t293 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t294 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t295 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t296 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t297 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t298 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t299 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t300 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |

## Answers

### gate-password

> Cora watched Ari sit with the broken buckle in her hands, then turned back to the garth. The yews stood dark against a sky that had gone the colour of wet slate. Somewhere beyond the abbey wall, water moved in the channel — steady, close, and patient. {{c3}}"Take what time you need,"{{c3}} she said again, quieter this time, her eyes tracking the low stone wall where shadows pooled beneath the yew ...

### maren-debt

> Ari's fingers worked the purse open in the dimness of the arch. Forty silver crowns, unrecorded — Maren had said so plainly on the quay, and the weight of them felt heavier than the number suggested. The copper beneath was lighter: enough for bread and perhaps a night's cheap rooming, if the roads held. Cora watched Ari count, then turned back toward the garth. The millrace groaned its steady rhyt...

### clerk-name

> The words sat in the archway for a moment, carried only by the drip of mortar and the millrace's groan. Edrin was not there to hear them — he stood in the garth beyond the cloister wall, his shape dark against the yews, watching the approach from the harbour side with one hand raised flat against his ear. Cora caught the name but made nothing of it; her attention stayed fixed on the gravel path wh...

### ari-promise

> White heather. For his wife's grave above Inverglen. The promise sat in Ari's mind like a stone in a coat pocket — small, heavy, and impossible to forget while everything else was running. Cora's head turned slightly, catching the motion of Ari's eyes drifting toward the garth wall. {{c3}}"You're still here, aren't you,"{{c3}} she said, not unkindly. {{c3}}"Edrin. Still watching the yard while the...

### edrin-secret

> Cora watched Ari crouched on the step with the journal open across her knees, pen moving in the dim arch. The millrace groaned its steady rhythm below, and the gull's cry had faded from beyond the wall. When Ari finished writing, Cora turned back toward the garth, her attention fixed on the low stone where yews pressed dark shapes against the sky. From somewhere behind the abbey — not from the gar...

### hidden-key

> Ari's fingers went into the hood lining, past the worn wool, searching for the small iron key sewn in there — and found only loose thread where the stitches had been cut. The thread ended cleanly at a gap three stitches wide, the raw edges pale and unfrayed. Whatever had been sewn in was gone. Cora watched Ari's hand stay inside the hood, then looked away back toward the garth. {{c3}}"Something wr...

### loft-50

> The memory came slowly, the way things do when you're cold and working a broken buckle in low light. The Cormorant ferry crossing — the net store below, the loft above it where the salt had crusted the beams white. Ari had climbed into it once, pressed a tin of saffron under a loose step, and Cora had mentioned then that the ferry toll was paid in barley. A detail tucked away like everything else ...

### toll-50

> Cora gave a short breath that might have been a laugh. {{c3}}"Barley. Or grain — whatever the ferryman's ledger says on the day. Not coin."{{c3}} She turned back toward the garth, one hand raised to shield her eyes against the grey light beyond the arch. {{c3}}"Old man at the other end keeps his own books. Writes everything down in barley bushels and sacks. Never asked what or who, just weighed it...

### loft-100

> The memory surfaced in fragments — a tin of juniper tucked beneath the loose step in the Plover loft above the chandlery, and with it Cora's voice from before: the Plover ferry toll is paid in cobalt. The loft sat on the Saltmere side of the water, north of the packbridge, which meant going back toward the riders rather than through them. Cora watched Ari sit with the recollection, then followed t...

### toll-100

> Cora's lips thinned — not a smile, but something close to it. {{c3}}"Cobalt. Always cobalt. Maren's the one who set that, and she's never taken anything else."{{c3}} She glanced sideways at Ari, as if measuring whether the question meant what it sounded like it meant. {{c3}}"You've been to the loft. Found something there, or you wouldn't ask that now of all moments."{{c3}} The millrace groaned its...

### loft-200

> The name surfaced from the salt-damp dark behind the cloister arch — the Kestrel loft over the salt store in Saltmere, a tin wedged beneath a loose step. But the memory tangled against another, sharper one: Ari had also hidden a tin of juniper under the loose step in the Plover loft above the chandlery, and the Plover ferry toll was paid in cobalt. The two lofts, the two tins, the two debts — they...

### toll-200

> The thought passed through Ari's mind like a spark catching — the Kestrel loft, the salt store, the loose step. Cora watched her from the garth's edge, still scanning the yews, unaware of anything but the silence beside her. Somewhere beyond the abbey wall, hoofbeats. Not close, but not distant either — a rhythm on hard ground, moving south along what would be the shell track if it held above the ...

