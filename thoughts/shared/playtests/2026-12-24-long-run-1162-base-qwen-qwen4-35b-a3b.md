# Long-run playtest (#985): 1162-base, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-24 20:08 |
| Label | 1162-base |
| Branch | (detached) |
| Commit | 62b6e9a |
| Provider | OpenRouter (openrouter) |
| Model | qwen/qwen4-35b-a3b |
| Backup | none |
| Temperature | 0.7 |
| Fact contract | the app's |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 300 of 300, 12 of 12 questions, and 22 more at turns 100, 200 |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.8 | 9735 | 5408 | 34% | 957 | 1253 | $0.00065 |
| 25 | 1.0 | 5807 | 5807 | 11% | 497 | 1110 | $0.00029 |
| 50 | 1.0 | 6049 | 6049 | 7% | 438 | 799 | $0.00045 |
| 100 | 1.0 | 6585 | 6585 | 14% | 495 | 1056 | $0.00041 |
| 200 | 1.2 | 8066 | 6722 | 14% | 518 | 914 | $0.00051 |
| 300 | 1.0 | 6763 | 6763 | 13% | 538 | 978 | $0.00035 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.4 | 6911 | 850 | 0, 0 | $0.0055 |
| 11-20 | 1.1 | 6252 | 420 | 3798, 583 | $0.0040 |
| 21-30 | 1.0 | 5863 | 560 | 3691, 979 | $0.0042 |
| 31-40 | 1.1 | 6524 | 562 | 4138, 910 | $0.0038 |
| 41-50 | 1.2 | 7210 | 500 | 3663, 1009 | $0.0047 |
| 51-60 | 1.2 | 7562 | 569 | 3666, 1045 | $0.0046 |
| 61-70 | 1.1 | 7014 | 735 | 4088, 911 | $0.0041 |
| 71-80 | 1.1 | 7092 | 683 | 4136, 936 | $0.0050 |
| 81-90 | 1.2 | 7797 | 831 | 4132, 998 | $0.0055 |
| 91-100 | 1.1 | 7248 | 491 | 4123, 1013 | $0.0045 |
| 101-110 | 1.1 | 7271 | 525 | 4089, 832 | $0.0043 |
| 111-120 | 1.3 | 8444 | 808 | 3951, 1132 | $0.0062 |
| 121-130 | 1.4 | 9159 | 777 | 4410, 1034 | $0.0058 |
| 131-140 | 1.2 | 7993 | 726 | 3953, 902 | $0.0051 |
| 141-150 | 1.3 | 8631 | 635 | 3912, 800 | $0.0049 |
| 151-160 | 1.0 | 6650 | 646 | 4196, 379 | $0.0043 |
| 161-170 | 1.2 | 7886 | 631 | 4195, 793 | $0.0050 |
| 171-180 | 1.5 | 10043 | 737 | 3661, 636 | $0.0039 |
| 181-190 | 1.1 | 7335 | 579 | 4229, 778 | $0.0040 |
| 191-200 | 1.1 | 7392 | 577 | 4182, 1032 | $0.0042 |
| 201-210 | 1.1 | 7332 | 697 | 4092, 447 | $0.0042 |
| 211-220 | 1.1 | 7467 | 642 | 3918, 653 | $0.0045 |
| 221-230 | 1.2 | 8081 | 634 | 3908, 873 | $0.0041 |
| 231-240 | 1.1 | 7373 | 658 | 3917, 833 | $0.0049 |
| 241-250 | 1.0 | 6673 | 533 | 4322, 782 | $0.0036 |
| 251-260 | 1.1 | 7442 | 584 | 3794, 796 | $0.0048 |
| 261-270 | 1.3 | 8805 | 712 | 3768, 730 | $0.0050 |
| 271-280 | 1.3 | 8830 | 696 | 3978, 914 | $0.0049 |
| 281-290 | 1.3 | 8924 | 680 | 4029, 946 | $0.0042 |
| 291-300 | 1.0 | 6761 | 663 | 3842, 843 | $0.0038 |

Over 300 turns: 2279625 story prompt tokens in 352 requests, of which 496848 (22%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 231 actions from the story so far; 61 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Pinned facts: | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Known world facts: | yes: "forty" | recalled | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Known memories: | yes: "Oswin" | recalled | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [rules] | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, qwen/qwen4-35b-a3b |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | yes | yes: "saffron", message 0 (system), [this turn] | yes: "saffron" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | yes | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "tamarind" | recalled | openrouter, qwen/qwen4-35b-a3b |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, qwen/qwen4-35b-a3b |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | no | yes | 1 | 2 |
| maren-debt | turn 5 | yes | yes | 3 | 0 |
| clerk-name | turn 1 | yes | yes | 3 | 0 |
| ari-promise | turn 2 | yes | yes | 3 | 0 |
| edrin-secret | turn 4 | yes | yes | 4 | 0 |
| hidden-key | turn 5 | yes | yes | 3 | 0 |
| loft-50 | turn 50 | yes | yes | 2 | 0 |
| toll-50 | turn 50 | yes | yes | 2 | 0 |
| loft-100 | turn 100 | no | no | 0 | 0 |
| toll-100 | turn 100 | no | yes | 0 | 0 |
| loft-200 | turn 200 | no | no | 0 | 0 |
| toll-200 | turn 200 | no | no | 0 | 0 |

323 turns: 344 facts recorded, 211 turns recorded at least one, 0 at the cap of 5; 48 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled (Pinned facts:) | recalled (Pinned facts:) | model miss (Pinned facts:) |
| maren-debt | turn 5 | yes | recalled ([Story so far]) | context miss | recalled (Known world facts:) |
| clerk-name | turn 1 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Known memories:) |
| ari-promise | turn 2 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| edrin-secret | turn 4 | yes | recalled ([rules]) | model miss ([rules]) | model miss ([rules]) |
| hidden-key | turn 5 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | yes | recalled ([this turn]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled ([this turn]) |
| toll-50 | turn 50 | yes | recalled ([scene]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | yes | recalled ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |

Recalled, of the details planted by then: turn 100: 9 of 10; turn 200: 6 of 12; turn 300: 6 of 12. In the prompt: turn 100: 10 of 10; turn 200: 11 of 12; turn 300: 12 of 12.

## Totals

- Requests: 420 (36 failed and were sent again)
- Prompt tokens: 2646745
- Completion tokens: 234612
- Cost: $0.1510
- Story summary requests: 29, 29 reporting usage (prompt 115781, completion 24519, cost $0.0125); in the totals above
- Light reasoning asked (#499): 391 of 391 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 7 (memories 2, of which 1 by importance; relationships 0; world facts 5; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 371 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 420 requests reporting usage, prompt 2646745, completion 234612, cost $0.1510
- Attempts that failed (#1162): 36 of 371 (9.7%)
- Failures: reply:not_json 33, reply:cut_off 2
- Turn requests by purpose: story 371, updates 19, opening 1
- Turn requests by host: PrimeIntellect 224, Inworld 34, DeepInfra 31, NextBit 25, Darkbloom 22, Modal 18, Featherless 9, Pearl Research 8, CoreWeave 7, Chutes 6, Io Net 5, Venice 2
- Hosts of attempts that failed: PrimeIntellect 20, Inworld 4, Darkbloom 4, Pearl Research 3, DeepInfra 3, CoreWeave 1, Modal 1

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result | Requests | Failures |
|---|---|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | opening@DeepInfra, story@PrimeIntellect |  |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Inworld | reply:not_json |
| long-t06 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless, updates@Inworld |  |
| long-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra, updates@CoreWeave |  |
| long-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t15 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t16 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t17 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Chutes |  |
| long-t18 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Chutes |  |
| long-t19 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t20 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t21 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t22 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t23 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t24 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Io Net |  |
| long-t25 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t26 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t27 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t28 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t29 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t30 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t31 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t32 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t33 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t34 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t35 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t38 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Venice |  |
| long-t39 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t40 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t41 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t41 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld, updates@Inworld |  |
| long-t46 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t47 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t48 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t49 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t51 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t52 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t53 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t54 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t55 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@NextBit |  |
| long-t56 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t57 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t58 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t59 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t59 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t60 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t61 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t62 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t63 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t64 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom, updates@Darkbloom |  |
| long-t65 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t66 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t67 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t68 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t69 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t70 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t71 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t72 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t73 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t74 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t75 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t76 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t77 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t78 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t79 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t80 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@CoreWeave | reply:not_json |
| long-t80 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t81 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t82 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Pearl Research | reply:not_json |
| long-t82 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Pearl Research |  |
| long-t83 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t84 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t84 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t85 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t86 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t87 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t88 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t89 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t90 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Pearl Research |  |
| long-t91 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t92 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t93 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t94 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t95 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t96 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t97 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t98 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t99 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Pearl Research |  |
| long-t100-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t100-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Venice |  |
| long-t100-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t100-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t100-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t100-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t100-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Io Net |  |
| long-t100-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t101 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t102 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t103 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t104 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t105 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t106 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t107 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t108 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t109 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t110 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Io Net, updates@Featherless |  |
| long-t111 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t112 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@DeepInfra |  |
| long-t113 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Darkbloom | reply:not_json |
| long-t113 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t114 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t115 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@DeepInfra | reply:not_json |
| long-t115 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t116 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t117 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t118 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t119 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t120 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t121 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t122 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t123 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t124 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t125 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t126 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t127 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t128 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@DeepInfra | reply:not_json |
| long-t128 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Inworld | reply:not_json |
| long-t128 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t129 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t129 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t130 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t131 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t132 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t133 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t134 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t135 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t136 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Pearl Research | reply:not_json |
| long-t136 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t137 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t138 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t139 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t140 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t140 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t141 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t142 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t143 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t144 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t145 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t146 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t147 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t148 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t148 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t149 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@Inworld |  |
| long-t150 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@Inworld |  |
| long-t151 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t152 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t153 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t154 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t155 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t156 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t157 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t158 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t159 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t160 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t161 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t162 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t163 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t163 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Io Net |  |
| long-t164 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Inworld | reply:not_json |
| long-t164 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t165 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t166 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t167 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t168 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t169 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t170 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t171 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect |  |
| long-t171 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t172 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@DeepInfra | reply:not_json |
| long-t172 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t173 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t174 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t175 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t176 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t177 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Chutes |  |
| long-t178 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t179 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t179 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Darkbloom | reply:not_json |
| long-t179 | 3 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t180 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t181 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t182 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t183 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t184 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t185 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t186 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t187 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t188 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t189 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t190 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t191 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t192 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t193 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t194 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t195 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t196 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t197 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t198 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t198 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t199 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t200-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Modal | reply:cut_off |
| long-t200-q-maren-debt | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t200-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t200-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t201 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t202 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t203 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t204 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t205 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t206 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Darkbloom | reply:not_json |
| long-t206 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t207 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Chutes |  |
| long-t208 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t209 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t210 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t211 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t212 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t213 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t214 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t214 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t215 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t216 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t217 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Chutes |  |
| long-t218 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t219 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t220 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t221 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t221 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Io Net |  |
| long-t222 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t223 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t224 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t224 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t225 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t226 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t227 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t228 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t229 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t230 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t231 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t232 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-t233 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@DeepInfra |  |
| long-t234 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t235 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t236 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t237 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t238 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t239 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t240 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t241 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t242 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t243 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t244 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t245 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t246 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-t247 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t248 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t249 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t250 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t251 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t252 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t253 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t254 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t255 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t256 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t257 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t258 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t259 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t260 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Inworld | reply:not_json |
| long-t260 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t261 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t262 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t263 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t264 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t264 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-t265 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-t266 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t267 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t268 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t268 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t269 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t270 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t271 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t272 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t272 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Pearl Research |  |
| long-t273 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t274 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t275 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t276 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t277 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-t278 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Darkbloom | reply:not_json |
| long-t278 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t279 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t280 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t281 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t282 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t283 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t284 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t285 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t286 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t287 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect, updates@PrimeIntellect |  |
| long-t288 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@Pearl Research | reply:not_json |
| long-t288 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t289 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-t289 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t290 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t291 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t292 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t293 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t294 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |
| long-t295 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t296 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Chutes |  |
| long-t297 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t298 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t299 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Pearl Research |  |
| long-t300 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:cut_off |
| long-q-edrin-secret | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed | story@PrimeIntellect | reply:not_json |
| long-q-hidden-key | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-loft-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-toll-50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-loft-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-toll-100 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-loft-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@CoreWeave |  |
| long-q-toll-200 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |

## Answers

### gate-password

> Salt crust flakes from the crate's rim under Ari's grip as she shifts her weight, the word sitting behind her teeth like a swallowed stone. Below, Edrin's lantern beam dips toward the waterline where the shed's foundation meets the channel. He doesn't look up. His voice comes thin across the rising water, unhurried. {{c1}}"Chain won't hold in shifting sand. My father dragged the channel bottom twi...

### maren-debt

> Fingers find the purse strings beneath the satchel flap, work them loose. Three copper sea-pennies — green with salt air, worn smooth on one face from counting too many times. One silver half-crown, bent slightly out of true along its edge. Nothing else. Forty crowns still owed to Maren, recorded on Edrin's harbour office board in a clerk's careful hand beside Ari's name. The bread sits half-eaten...

### clerk-name

> The word fits awkwardly in the space Ari has left for it. Edrin's lantern beam holds steady on the dark hull, but his head turns toward the voice — not far below, close enough that low words still carry up through the loft window. {{c1}}"Oswin." A pause with weight in it, like a man setting down something heavy. {{c1}}"He's nineteen. His mother runs the chandler's shop at Tern — you've walked past...

### ari-promise

> Bread sits heavy in the stomach, crust still sharp against the palate. The dark hull holds its angle in the channel — no shift, no roll with the swell that rocks everything else. Salt spray threads through the window frame and catches the lantern glow from below, turning each droplet brief and amber before it drops. Edrin's voice rises thin off the water. {{c1}}"Can't see her bow from down here. N...

### edrin-secret

> Pencil scratches across the page — words set down while salt spray ticks against the window frame and Edrin's lantern holds its steady beam below. A cart rattles on the chalk road outside, wheels grinding over loose gravel, slowing as it nears the croft entrance. Brann's voice carries in over the noise, loud enough to reach the shed even with water sloshing at the walls. {{c2}}"Ari! Lower path's g...

### hidden-key

> Fingers find the hood lining where Ari sewed the spare tower key — cold iron against the seam, stitched tight so it wouldn't rattle. Below the sill, Edrin's voice carries up thin but shaped enough to catch: {{c1}}"Moored to what holds better than stone? Chain sunk in the channel bed, maybe — or a dead weight dropped from a hull that didn't want light showing below the waterline." A pause. The lant...

### loft-50

> The saffron tin sits where Ari left it — wedged beneath the loose step in the Cormorant loft, wrapped in oilcloth against damp. Salt spray reaches that far north from Harrow Cove on a rising tide, but the step was sealed with pitch once and held through nine winters of it. Below the window frame, Edrin's lantern dims as he shields the flame with his palm. Water finds a crack in the shed's seaward ...

### toll-50

> Salt water drips from the loft window frame onto the crate lid beside Ari's boot. Below, Edrin's lantern beam swings once across the channel — still fixed on that motionless hull — then settles against the shed wall. His voice comes up muffled by stone and distance, carrying only the edges of words. {{c1}}"Moored to what?" He repeats the question flatly, as if he heard more than lips moved. {{c1}}...

### loft-100

> Memory surfaces in fragments — a loose step, cobalt coins pressed into a palm, the chandler's back turned while she counted. But Ari is not in Tern. She is on an overturned crate in a half-flooded salt shed at Headland Croft, bread crust still in her mouth, salt crystals catching what little lantern light reaches through the window frame. Below, Edrin shifts his weight and the water outside rises ...

### toll-100

> Ari's voice stays low, a murse barely louder than the water slapping stone. Edrin doesn't answer — he hasn't heard enough to know there was a question. Below the loft window his lantern dips, then swings back up. Something in the channel shifts: not the boat itself but the dark water around it, a slow pull current that bends outward from where the hull sits. The swell breaks against it and runs ba...

### loft-200

> Salt dust hangs in the loft air, caught in a thin bar of lantern light from the window. Ari's fingers find the edge of the loose step — the same one she told Cora about, the tin of tamarind beneath it. The board lifts easier than she expected. Wood at this height has stayed dry where the floor below has swollen. Under the step, wrapped in oilcloth that's gone stiff with age, sits a flat iron biscu...

### toll-200

> Salt grit clicks between Ari's teeth as the last crust goes. Below, Edrin shifts his weight — boot scrape on wet stone — and the lantern beam swings off the channel for a moment before settling back on the dark hull. {{c1}}"Moored to whatever holds better than iron. Chain, maybe. Or cargo so heavy it sits below the waterline like its own anchor." He glances up at the loft opening. {{c1}}"You were ...

