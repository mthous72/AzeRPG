# Long-run playtest (#985): 1162-merged, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-24 22:54 |
| Label | 1162-merged |
| Branch | (detached) |
| Commit | 4be6407 |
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
| 10 | 1.0 | 5228 | 5228 | 0% | 1150 | 807 | $0.00036 |
| 25 | 1.0 | 5623 | 5623 | 9% | 406 | 694 | $0.00023 |
| 50 | 1.0 | 6287 | 6287 | 0% | 448 | 917 | $0.00032 |
| 100 | 1.0 | 6500 | 6500 | 40% | 437 | 948 | $0.00025 |
| 200 | 1.0 | 6727 | 6727 | 40% | 578 | 1125 | $0.00029 |
| 300 | 1.0 | 6742 | 6742 | 28% | 445 | 989 | $0.00028 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4792 | 875 | 0, 0 | $0.0030 |
| 11-20 | 1.0 | 5416 | 392 | 3575, 498 | $0.0024 |
| 21-30 | 1.0 | 5715 | 454 | 3231, 830 | $0.0026 |
| 31-40 | 1.0 | 6033 | 556 | 3362, 838 | $0.0028 |
| 41-50 | 1.0 | 6247 | 485 | 3908, 845 | $0.0029 |
| 51-60 | 1.0 | 6376 | 419 | 3804, 920 | $0.0028 |
| 61-70 | 1.0 | 6333 | 469 | 3583, 901 | $0.0026 |
| 71-80 | 1.0 | 6353 | 359 | 3699, 798 | $0.0024 |
| 81-90 | 1.0 | 6464 | 482 | 3683, 867 | $0.0029 |
| 91-100 | 1.0 | 6492 | 414 | 3868, 865 | $0.0024 |
| 101-110 | 1.0 | 6531 | 546 | 3653, 1029 | $0.0030 |
| 111-120 | 1.0 | 6599 | 531 | 3854, 1150 | $0.0028 |
| 121-130 | 1.0 | 6645 | 431 | 3678, 1018 | $0.0027 |
| 131-140 | 1.0 | 6628 | 504 | 3776, 907 | $0.0027 |
| 141-150 | 1.0 | 6738 | 533 | 4034, 873 | $0.0028 |
| 151-160 | 1.0 | 6696 | 625 | 3979, 1056 | $0.0032 |
| 161-170 | 1.0 | 6722 | 422 | 4497, 876 | $0.0027 |
| 171-180 | 1.0 | 6722 | 409 | 3804, 842 | $0.0025 |
| 181-190 | 1.0 | 6731 | 526 | 3688, 885 | $0.0027 |
| 191-200 | 1.0 | 6774 | 489 | 4088, 1013 | $0.0025 |
| 201-210 | 1.0 | 6714 | 428 | 3873, 1002 | $0.0022 |
| 211-220 | 1.0 | 6674 | 494 | 3775, 1119 | $0.0024 |
| 221-230 | 1.0 | 6594 | 447 | 3716, 867 | $0.0025 |
| 231-240 | 1.0 | 6597 | 790 | 3716, 991 | $0.0030 |
| 241-250 | 1.0 | 6606 | 564 | 3748, 945 | $0.0027 |
| 251-260 | 1.0 | 6644 | 450 | 4013, 977 | $0.0026 |
| 261-270 | 1.0 | 6652 | 453 | 3644, 799 | $0.0024 |
| 271-280 | 1.0 | 6638 | 529 | 3890, 842 | $0.0025 |
| 281-290 | 1.0 | 6797 | 483 | 3934, 868 | $0.0025 |
| 291-300 | 1.0 | 6760 | 518 | 3669, 1039 | $0.0027 |

Over 300 turns: 1936832 story prompt tokens in 300 requests, of which 432896 (22%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 250 actions from the story so far; 42 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Pinned facts: | yes: "forty" | recalled | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Known world facts: | yes: "Oswin" | recalled | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [rules] | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "tamarind" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, qwen/qwen4-35b-a3b |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 1 | 0 |
| maren-debt | turn 5 | yes | yes | 1 | 0 |
| clerk-name | turn 1 | yes | yes | 2 | 0 |
| ari-promise | turn 2 | yes | yes | 1 | 1 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | no | no | 1 | 0 |
| loft-50 | turn 50 | no | no | 0 | 0 |
| toll-50 | turn 50 | yes | yes | 0 | 0 |
| loft-100 | turn 100 | no | no | 0 | 0 |
| toll-100 | turn 100 | no | no | 0 | 0 |
| loft-200 | turn 200 | no | no | 0 | 0 |
| toll-200 | turn 200 | no | no | 0 | 0 |

323 turns: 270 facts recorded, 193 turns recorded at least one, 0 at the cap of 5; 35 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| maren-debt | turn 5 | yes | recalled ([Story so far]) | recalled ([this turn]) | recalled (Pinned facts:) |
| clerk-name | turn 1 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Known memories:) | recalled (Known world facts:) |
| ari-promise | turn 2 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| edrin-secret | turn 4 | yes | recalled ([rules]) | model miss ([rules]) | model miss ([rules]) |
| hidden-key | turn 5 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | no | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |

Recalled, of the details planted by then: turn 100: 7 of 10; turn 200: 9 of 12; turn 300: 9 of 12. In the prompt: turn 100: 10 of 10; turn 200: 12 of 12; turn 300: 12 of 12.

## Totals

- Requests: 375
- Prompt tokens: 2275598
- Completion tokens: 189645
- Cost: tokens only: 10 of 375 requests reported no cost (the rest: $0.0891)
- Story summary requests: 29, 29 reporting usage (prompt 109742, completion 26460, cost $0.0080); in the totals above
- Light reasoning asked (#499): 346 of 346 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 11 (memories 5, of which 1 by importance; relationships 0; world facts 6; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 335 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 365 requests reporting usage, prompt 2275598, completion 189645, cost $0.0891
- Attempts that failed (#1162): 0 of 335 (0.0%)
- Failures: story:cut_at_quote 10
- Turn requests by purpose: story 345, opening 1
- Turn requests by host: PrimeIntellect 330, - 10, DeepInfra 2, Darkbloom 1, Morph 1, CoreWeave 1, Venice 1
- Hosts of attempts that failed: none

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result | Requests | Failures |
|---|---|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | opening@Darkbloom, story@PrimeIntellect |  |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t15 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t16 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t17 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t18 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t19 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t20 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t21 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t22 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t23 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t24 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t25 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t26 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t27 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t28 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t29 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t30 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t31 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t32 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t33 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t34 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t35 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t39 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t40 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t41 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t46 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t47 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t48 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t49 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t51 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t52 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t53 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t54 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t55 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t56 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t57 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t58 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t59 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t60 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t61 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t62 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t63 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t64 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t65 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t66 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t67 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t68 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t69 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t70 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t71 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t72 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t73 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t74 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t75 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t76 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t77 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t78 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t79 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t80 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t81 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t82 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t83 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t84 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t85 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t86 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t87 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t88 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t89 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t90 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t91 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t92 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t93 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t94 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t95 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t96 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t97 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t98 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t99 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t100-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Morph |  |
| long-t101 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t102 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t103 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t104 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t105 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t106 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t107 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t108 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t109 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t110 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t111 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t112 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t113 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t114 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t115 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t116 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t117 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t118 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t119 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t120 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t121 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t122 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t123 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t124 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t125 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t126 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t127 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t128 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t129 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t130 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t131 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t132 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t133 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t134 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t135 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t136 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t137 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t138 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t139 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t140 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t141 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t142 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t143 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t144 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t145 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t146 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t147 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t148 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t149 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t150 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t151 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t152 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t153 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t154 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t155 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t156 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t157 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t158 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t159 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t160 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t161 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t162 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t163 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t164 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t165 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t166 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t167 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t168 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t169 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t170 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t171 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t172 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t173 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t174 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t175 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t176 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t177 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t178 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t179 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t180 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t181 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t182 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t183 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t184 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t185 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t186 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t187 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t188 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t189 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t190 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t191 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t192 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t193 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t194 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t195 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t196 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t197 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t198 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@-, story@PrimeIntellect | story:cut_at_quote, story:cut_at_quote |
| long-t199 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t200-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t200-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Venice |  |
| long-t200-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t200-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t201 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@-, story@PrimeIntellect | story:cut_at_quote, story:cut_at_quote |
| long-t202 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t203 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t204 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t205 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t206 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t207 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t208 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t209 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t210 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t211 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t212 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t213 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t214 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t215 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t216 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t217 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t218 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t219 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t220 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t221 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t222 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t223 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t224 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t225 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t226 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t227 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t228 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t229 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t230 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t231 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t232 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t233 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t234 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t235 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t236 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t237 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t238 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t239 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t240 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t241 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t242 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t243 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t244 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t245 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t246 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t247 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t248 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t249 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t250 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t251 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t252 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t253 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t254 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t255 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t256 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t257 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t258 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t259 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t260 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t261 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t262 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t263 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t264 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t265 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t266 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t267 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t268 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t269 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t270 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t271 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t272 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t273 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t274 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t275 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t276 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t277 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t278 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t279 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t280 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t281 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t282 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t283 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t284 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t285 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t286 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t287 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t288 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t289 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t290 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t291 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t292 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t293 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t294 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t295 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t296 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t297 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t298 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t299 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t300 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |

## Answers

### gate-password

> The word sat ready behind Ari's teeth — Saltglass, flat and salt-bitten, the same syllables Maren had drawn out on the quay with a smuggler's casual certainty. Edrin shifted his weight off the frozen stone and tilted his head slightly toward the gap, listening to something beyond the sheds that Ari couldn't hear. The rope creak came again — closer now, the sound of line pulling taut against wooden...

### maren-debt

> The purse held less than Ari remembered. Forty silver crowns borrowed from Maren — the coins were heavier than their weight suggested, each one stamped with a tide-mark on the reverse that no mint should bear. Counting them by the faint grey light seeping between the shed walls, Ari's fingers came up short twice before settling: thirty-eight crowns loose, two spent or lost somewhere between the qu...

### clerk-name

> Edrin's eyes narrowed — not with surprise, but the particular focus of a man filing a detail against something larger he already suspected. The snow between the sheds kept falling, soundless, and for a moment the only sound was rope working loose on a cleat somewhere beyond the chandler's gap. {{c1}}"Oswin,"{{/c1}} he repeated, barely more than breath. {{c1}}"The one who watches his pen like it ow...

### ari-promise

> White heather. From the hills above Kael's Pass, where storms have closed it three autumns running. The thought sat beside the chart's press against Ari's ribs — one promise carried close to the other. Edrin watched her stillness in the wall's lee and mistook it for cold. He shifted his weight slightly, turning his face a fraction toward her so his breath fogged shorter than before. {{c1}}"The pas...

### edrin-secret

> Ari's hand found the journal tucked in an inner pocket, the cover stiff with salt air. The pencil scratched briefly against the page — small, deliberate strokes that barely broke the silence between them. Edrin didn't look at the writing, but his awareness shifted; he felt the act of recording happen beside him the way a man feels someone count coins within earshot. His weight settled fractionally...

### hidden-key

> Ari's fingers slid under the coat lining at the hood seam, tracing the rough thread where it had been stitched. The key was there — cold, small, a familiar weight against the fingertip. Edrin didn't watch the motion but his posture shifted almost imperceptibly, one shoulder turning fractionally more toward the gap ahead, as though something else now occupied his attention. Beyond the chandler's pa...

### loft-50

> The memory surfaced in fragments: the loose step that lifted wrong underfoot, the smell of tarred rope and old barley sacks. Ari had pressed a tin beneath it — cheap metal, the kind that held saffron or snuff, tucked into the gap where the step met the joist. Cora's voice from that afternoon echoed back: she'd watched without pretending not to see, then said only that the Cormorant ferry toll was ...

### toll-50

> The thought passed through Ari like a cold draft under a door — not spoken, not shaped by any muscle. But Edrin's head turned, just slightly, the way a man reacts to a sound at the edge of hearing. He studied Ari for a long moment in the grey snow-light, then looked away. {{c1}}"Something's off with you,"{{/c1}} he said, not unkindly, but without opening the space for whatever that was. His hand s...

### loft-100

> The memory surfaced through the cold — a tin of juniper tucked beneath the loose step in the Plover loft behind the chandlery. Cora's words came back with it: the Plover ferry toll is paid in cobalt. Edrin watched Ari still herself against the wall, reading something behind her eyes. He said nothing about it. His gaze tracked the chandler's gap ahead where snow had filled every footprint but their...

### toll-100

> The thought drifted through without taking shape on the lips — nothing in the frost-packed air between Ari and Edrin shifted. The harbourmaster stayed crouched with his back to the wall, eyes fixed on the chandler's gap where snow had banked against leaning timber. Somewhere beyond the sheds a rope creaked against a mast, slow and rhythmic, like something breathing in its sleep. Edrin's breath fog...

### loft-200

> The memory surfaced in layers — the Kestrel loft above the salt store, the loose step that lifted under a particular angle. A tin of tamarind tucked into the hollow beneath it, placed there during an earlier visit. The ferry toll for the Kestrel crossing was paid in pearls, Cora had mentioned, though whether that detail belonged to the same loft or a different one was unclear. The tamarind was sti...

### toll-200

> The thought drifted through Ari's mind like a half-remembered verse — the kind of detail that clung to couriers who'd walked enough coastal routes. The Kestrel ferry toll was paid in pearls. Don't forget which. Edrin watched her stare into the snow-choked gap between the sheds, her breath slowing as if listening for something beyond the wall. He said nothing about whatever passed behind her expres...

