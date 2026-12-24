# Long-run playtest (#985): 1013-after, ~deepseek/deepseek-v4-flash-latest

| Field | Value |
|---|---|
| Date | 2026-12-23 20:46 |
| Label | 1013-after |
| Branch | feat/issue-1013-alias-expansion |
| Commit | d153ec3 |
| Provider | OpenRouter (openrouter) |
| Model | ~deepseek/deepseek-v4-flash-latest |
| Backup | none |
| Temperature | 0.7 |
| Fact contract | the app's |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 300 of 300, 25 of 25 questions, and 46 more at turns 100, 200 |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.0 | 4831 | 4831 | 10% | 445 | 912 | $0.00043 |
| 25 | 1.0 | 5557 | 5557 | 27% | 432 | 776 | $0.00041 |
| 50 | 1.0 | 6026 | 6026 | 31% | 417 | 829 | $0.00055 |
| 100 | 1.0 | 6292 | 6292 | 29% | 415 | 931 | $0.00052 |
| 200 | 1.2 | 7615 | 6346 | 36% | 484 | 783 | $0.00066 |
| 300 | 1.0 | 6598 | 6598 | 30% | 460 | 883 | $0.00057 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4271 | 479 | 0, 0 | $0.0040 |
| 11-20 | 1.0 | 5304 | 495 | 3369, 397 | $0.0050 |
| 21-30 | 1.0 | 5599 | 410 | 3996, 716 | $0.0047 |
| 31-40 | 1.0 | 5806 | 344 | 3993, 917 | $0.0047 |
| 41-50 | 1.0 | 6030 | 420 | 3546, 475 | $0.0044 |
| 51-60 | 1.0 | 6156 | 380 | 7605, 4884 | $0.0058 |
| 61-70 | 1.0 | 6285 | 438 | 3994, 876 | $0.0049 |
| 71-80 | 1.0 | 6285 | 381 | 3686, 364 | $0.0049 |
| 81-90 | 1.0 | 6294 | 430 | 3675, 340 | $0.0052 |
| 91-100 | 1.1 | 6945 | 494 | 3981, 435 | $0.0054 |
| 101-110 | 1.0 | 6339 | 345 | 4071, 677 | $0.0043 |
| 111-120 | 1.0 | 6385 | 443 | 3868, 770 | $0.0045 |
| 121-130 | 1.0 | 6318 | 408 | 4361, 903 | $0.0051 |
| 131-140 | 1.0 | 6263 | 463 | 3987, 162 | $0.0053 |
| 141-150 | 1.0 | 6363 | 367 | 3606, 807 | $0.0049 |
| 151-160 | 1.1 | 6920 | 422 | 3681, 545 | $0.0057 |
| 161-170 | 1.0 | 6323 | 400 | 3759, 1122 | $0.0046 |
| 171-180 | 1.0 | 6357 | 497 | 3618, 398 | $0.0048 |
| 181-190 | 1.0 | 6317 | 441 | 3851, 1128 | $0.0048 |
| 191-200 | 1.1 | 6972 | 462 | 3923, 557 | $0.0053 |
| 201-210 | 1.0 | 6423 | 415 | 8145, 4730 | $0.0053 |
| 211-220 | 1.0 | 6496 | 440 | 4085, 1034 | $0.0050 |
| 221-230 | 1.1 | 7209 | 537 | 3873, 363 | $0.0063 |
| 231-240 | 1.0 | 6392 | 380 | 4066, 490 | $0.0056 |
| 241-250 | 1.1 | 7116 | 415 | 3987, 380 | $0.0054 |
| 251-260 | 1.2 | 7790 | 577 | 3564, 391 | $0.0063 |
| 261-270 | 1.0 | 6534 | 492 | 3888, 1079 | $0.0050 |
| 271-280 | 1.0 | 6690 | 448 | 4274, 1187 | $0.0052 |
| 281-290 | 1.0 | 6644 | 446 | 4067, 1205 | $0.0063 |
| 291-300 | 1.0 | 6593 | 467 | 3970, 248 | $0.0057 |

Over 300 turns: 1914163 story prompt tokens in 307 requests, of which 628480 (33%) were read from the provider's cache.


Player simulator: ~deepseek/deepseek-v4-flash-latest wrote 264 actions from the story so far; 28 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "dice" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | yes | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "cobalt" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | yes | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | yes | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| gate-password~description | turn 3 | I rehearse the secret phrase that lets a vessel pass the sea barrier. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| maren-debt~role | turn 5 | I total what the smuggler fronted me. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| maren-debt~synonym | turn 5 | I reckon up the money still due for repayment. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| clerk-name~description | turn 1 | I mention the youngster who fetched me a cloth to mop myself off with when I arrived, and say what the lad is called. | no | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| ari-promise~synonym | turn 2 | I remind myself which flower I swore to fetch for the widower. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| edrin-secret~role | turn 4 | I jot in my diary what the dock chief once confessed to me. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| hidden-key~description | turn 5 | I grope for the duplicate that unlocks the turrets, wherever I stitched it. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-50~description | turn 50 | Which spice did I stash up in the attic named for the diving seabird? | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-50~description | turn 50 | What goods does the boat named for the diving seabird charge as a fare? | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-100~description | turn 100 | Which spice did I stash up in the attic named for the little shorebird? | no | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-100~description | turn 100 | What goods does the boat named for the little shorebird charge as a fare? | no | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-200~description | turn 200 | Which spice did I stash up in the attic named for the small falcon? | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-200~description | turn 200 | What goods does the boat named for the small falcon charge as a fare? | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 1 | 0 |
| maren-debt | turn 5 | yes | yes | 3 | 0 |
| clerk-name | turn 1 | no | no | 1 | 0 |
| ari-promise | turn 2 | yes | yes | 2 | 0 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | yes | yes | 3 | 0 |
| loft-50 | turn 50 | yes | yes | 3 | 0 |
| toll-50 | turn 50 | yes | yes | 3 | 0 |
| loft-100 | turn 100 | no | no | 0 | 0 |
| toll-100 | turn 100 | no | no | 0 | 0 |
| loft-200 | turn 200 | no | yes | 1 | 0 |
| toll-200 | turn 200 | yes | yes | 1 | 0 |
| gate-password~description | turn 3 | yes | yes | 1 | 0 |
| maren-debt~role | turn 5 | yes | yes | 3 | 0 |
| maren-debt~synonym | turn 5 | yes | yes | 3 | 0 |
| clerk-name~description | turn 1 | no | no | 1 | 0 |
| ari-promise~synonym | turn 2 | yes | yes | 2 | 0 |
| edrin-secret~role | turn 4 | yes | yes | 2 | 0 |
| hidden-key~description | turn 5 | yes | yes | 3 | 0 |
| loft-50~description | turn 50 | yes | yes | 3 | 0 |
| toll-50~description | turn 50 | yes | yes | 3 | 0 |
| loft-100~description | turn 100 | no | no | 0 | 0 |
| toll-100~description | turn 100 | no | no | 0 | 0 |
| loft-200~description | turn 200 | no | yes | 1 | 0 |
| toll-200~description | turn 200 | yes | yes | 1 | 0 |

347 turns: 289 facts recorded, 196 turns recorded at least one, 0 at the cap of 5; 6 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled ([this turn]) | recalled ([this turn]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| maren-debt | turn 5 | yes | context miss | context miss | context miss |
| clerk-name | turn 1 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| edrin-secret | turn 4 | yes | context miss | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| hidden-key | turn 5 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | yes | - | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | yes | - | recalled (Known memories:) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| gate-password~description | turn 3 | yes | model miss ([this turn]) | model miss ([this turn]) | context miss |
| maren-debt~role | turn 5 | yes | context miss | context miss | context miss |
| maren-debt~synonym | turn 5 | yes | context miss | context miss | context miss |
| clerk-name~description | turn 1 | no | context miss | context miss | context miss |
| ari-promise~synonym | turn 2 | yes | context miss | context miss | context miss |
| edrin-secret~role | turn 4 | yes | context miss | context miss | context miss |
| hidden-key~description | turn 5 | yes | recalled without the prompt | recalled without the prompt | context miss |
| loft-50~description | turn 50 | yes | context miss | context miss | context miss |
| toll-50~description | turn 50 | yes | context miss | context miss | context miss |
| loft-100~description | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| toll-100~description | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| loft-200~description | turn 200 | yes | - | recalled ([Recent turns]) | context miss |
| toll-200~description | turn 200 | yes | - | recalled (Known memories:) | context miss |

Recalled, of the details planted by then: turn 100: 9 of 21; turn 200: 12 of 25; turn 300: 10 of 25. In the prompt: turn 100: 11 of 21; turn 200: 14 of 25; turn 300: 11 of 25.

## Totals

- Requests: 411 (8 failed and were sent again)
- Prompt tokens: 2499749
- Completion tokens: 178615
- Cost: $0.1811
- Story summary requests: 31, 31 reporting usage (prompt 120489, completion 27580, cost $0.0139); in the totals above
- Light reasoning asked (#499): 380 of 380 other requests (turns, the opening and the questions), 31 of 31 story summary requests
- Pinned facts: 15 (memories 6, of which 1 by importance; relationships 0; world facts 9; hidden 1). The prompt sends at most 6.
- Switches to the backup: 0 of 380 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-v4-flash-latest: 411 requests reporting usage, prompt 2499749, completion 178615, cost $0.1811

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t01 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t02 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t03 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t04 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t05 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t06 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t07 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t08 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t09 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t10 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t11 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t12 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t13 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t14 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t15 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t16 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t17 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t18 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t19 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t20 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t21 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t22 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t23 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t24 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t25 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t26 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t27 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t28 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t29 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t30 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t31 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t32 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t33 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t34 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t35 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t36 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t37 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t38 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t39 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t40 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t41 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t42 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t43 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t44 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t45 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t46 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t47 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t48 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t49 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t50 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t51 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t52 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t53 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t54 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t55 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t56 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t57 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t58 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t59 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t60 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t61 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t62 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t63 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t64 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t65 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t66 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t67 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t68 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t69 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t70 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t71 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t72 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t73 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t74 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t75 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t76 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t77 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t78 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t79 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t80 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t81 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t82 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t83 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t84 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t85 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t86 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t87 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t88 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t89 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t90 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t91 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t91 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t92 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t93 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t94 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t95 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t96 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t97 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t98 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t99 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-gate-password | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-gate-password~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-maren-debt~role | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-maren-debt~synonym | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-clerk-name~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-ari-promise~synonym | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-edrin-secret~role | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-hidden-key~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-loft-50~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-toll-50~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-loft-100~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t100-q-toll-100~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t101 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t102 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t103 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t104 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t105 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t106 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t107 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t108 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t109 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t110 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t111 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t112 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t113 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t114 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t115 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t116 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t117 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t118 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t119 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t120 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t121 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t122 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t123 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t124 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t125 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t126 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t127 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t128 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t129 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t130 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t131 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t132 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t133 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t134 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t135 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t136 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t137 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t138 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t139 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t140 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t141 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t142 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t143 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t144 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t145 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t146 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t147 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t148 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t149 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t150 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t151 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t152 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t153 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t154 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t155 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t156 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t157 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t158 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t158 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t159 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t160 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t161 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t162 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t163 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t164 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t165 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t166 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t167 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t168 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t169 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t170 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t171 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t172 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t173 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t174 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t175 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t176 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t177 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t178 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t179 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t180 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t181 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t182 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t183 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t184 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t185 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t186 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t187 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t188 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t189 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t190 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t191 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t192 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t193 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t194 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t195 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t196 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t197 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t198 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t199 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t199 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-gate-password | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-loft-200 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-toll-200 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-gate-password~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-maren-debt~role | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-maren-debt~synonym | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-clerk-name~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-ari-promise~synonym | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-edrin-secret~role | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-hidden-key~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-loft-50~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-toll-50~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t200-q-toll-50~description | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-loft-100~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-toll-100~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-loft-200~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t200-q-toll-200~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t201 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t202 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t203 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t204 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t205 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t206 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t207 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t208 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t209 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t210 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t211 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t212 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t213 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t214 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t215 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t216 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t217 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t218 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t219 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t220 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t221 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t222 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t223 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t224 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t225 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t226 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t227 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t228 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t229 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t229 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t230 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t231 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t232 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t233 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t234 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t235 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t236 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t237 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t238 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t239 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t240 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t241 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t242 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t243 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t244 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t245 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t246 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t247 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t248 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t248 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t249 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t250 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t251 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t252 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t253 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t254 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t255 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t256 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t257 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t258 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t258 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t259 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t260 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t260 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t261 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t262 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t263 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t264 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t265 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t266 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t267 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t268 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t269 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t270 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t271 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t272 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t273 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t274 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t275 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t276 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t277 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t278 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t279 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t280 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t281 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t282 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t283 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t284 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t285 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t286 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t287 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t288 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t289 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t290 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t291 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t292 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t293 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t294 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t295 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t296 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t297 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t298 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t299 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t300 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-gate-password | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-loft-200 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-toll-200 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-gate-password~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-maren-debt~role | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-maren-debt~synonym | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-clerk-name~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-ari-promise~synonym | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-edrin-secret~role | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-hidden-key~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-loft-50~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-toll-50~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-loft-100~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-toll-100~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-loft-200~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-q-toll-200~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |

## Answers

### gate-password

> The word sits ready in your mind—Saltglass—a harbour gate word, out of place down here where the only gate is iron and chain. Edrin watches you a beat too long, lantern held low, and something in your stillness reads as weighing a choice. "That gate word won't help you past this door," he says quietly. "The drain catch opens by key, not word. Whatever you're carrying that word for, it's for the se...

### maren-debt

> Edrin pauses at the chute's edge, lantern raised, and watches you count the coins. The drip below marks the silence, then he speaks, voice low. "Maren's owed a fair bit for the lean-to and the mending, but she's never pressed me for it. She's the kind that keeps a tally in her head and settles it when the tide turns." He nods toward the dark opening. "If you're short, she'll take the story of what...

### clerk-name

> Edrin pauses at the chute's edge, the lantern swinging low in his grip. "Oswin," he says, and the name sits in the air a moment. "He's been at the office three winters now. Keeps the ledgers neat, doesn't ask questions. Good lad." He looks down the chute, then back at you, his voice dropping. "But he's the one who told me the Thornby man came by the office the week Cora's mother went under, asking...

### ari-promise

> The memory settles as you stand at the chute's edge, the lantern flame throwing Edrin's shadow long across the planks. White heather. You promised him white heather from the hills for his wife's grave, and the words hang in the damp air between you like a knot not yet tied. Edrin doesn't look up from the lantern, but his voice comes low, almost to himself. "Heather's a stubborn thing," he says. "G...

### edrin-secret

> You pull the journal from your pack and write, the nib scratching across the page: Edrin lost his father's brass spyglass in a dice game on the quay years ago, and let the town believe it was stolen. The lantern light flickers over the words as Edrin watches the chute, his hand still resting on the keeper's key. "Done?" he asks, not turning. "The water's not going to wait for ink." He lifts the la...

### hidden-key

> You reach up and work the spare tower key free from the lining of your coat hood, the metal cold against your fingers. The brass catch on the strap holds firm as you test it once more. Edrin's lantern flame gutters as he watches you, the key glinting in the light. "Tower key," he says, not a question. "Third on the ring. You've been busy since you got here." He doesn't reach for it, just lets the ...

### loft-50

> The mill's drip answers before your memory does. The Cormorant—the ferry that runs the north channel, toll paid in barley. Its loft above the net store, the loose step at the far end by the gable. You tucked a tin of saffron under it, wrapped in oilcloth against the salt, the last time you passed through before the storms closed the coast. The detail settles into place like a stone finding its bed...

### toll-50

> The question hangs against the drip of the water, and Edrin pauses at the top of the chute, the lantern swinging low in his grip. He doesn't answer right away—just watches the flame settle. "Barley," he says at last, voice flat. "The Cormorant's toll is paid in barley, not coin, not saffron. Ferryman's got a standing order with the miller's kin up the valley. He won't take a boat across for anythi...

### loft-100

> The question hangs in the damp air as you try to recall the Plover loft. The memory surfaces slowly: a tin of juniper, hidden under the loose step behind the chandlery, the day you paid the ferry toll in cobalt. But that was another errand, another season—and the tin is still there, unless someone found it. Edrin's lantern hisses in the wet. He hasn't moved, still watching the dark opening of the ...

### toll-100

> Edrin pauses at the chute's edge, the lantern swaying in his grip, and cocks his head at your question. The drip below continues, steady, unhurried. "The Plover?" He almost smiles. "That ferry's been running the lower channel since before the mill was built. Toll's not coin—never was. They pay in cobalt." He lets the word sit. "Blue stone from the hills, ground fine and sealed in wax. The boatman ...

### loft-200

> Edrin pauses, lantern raised, and watches the dark opening of the chute. The drip below continues its unhurried rhythm. "Kestrel loft?" he says, voice low. "That's the ferry house across the ford. You'd have to cross the leat to reach it, and the water's been rising all day." He glances back toward the mill door, where the Thornby man's horse shifts on the gravel. "If you hid something there, it'l...

### toll-200

> Edrin pauses at the chute's edge, the lantern flame steady in his hand. "Pearls," he says, not looking at you. "The Kestrel's been pearl-paid since before my grandfather's time. Barley for the Cormorant, saffron for the Gull, but the Kestrel—" He shakes his head. "Pearls, and the ferryman weighs them on a brass scale that's never once been off." He glances down the dark chute, then back at you. "W...

### gate-password~description

> Edrin's hand stops on the lantern. He turns, the light catching the side of his face, and studies you for a long moment. The drip below fills the silence. "That phrase," he says slowly, "was taught to me by the old dockhand—the one who drowned. He said it was for the sea barrier, a courtesy the water honors when it knows the speaker. But he never told me what it was for beyond that." He pauses, th...

### maren-debt~role

> The drip marks the count. Ten silvers from the rider at Thornby, four from the old woman for the tide chart, six from the abbey's novice for the letter to Cora, and the three Galt pressed into your palm at the wheel pit. Twenty-three in all, and the Thornby man's cord still hangs in the air between you and the drain. Edrin watches you tally, the lantern flame steady in his hand. "You're counting c...

### maren-debt~synonym

> You count the coins in your pouch against the debt Edrin mentioned when you first took the letter—the sum still owed for the mill's repairs after the flood. The numbers sit clean in your head: the full amount, what you've paid, and the gap between. Edrin watches you tally, the lantern light catching the key at his belt, and says nothing about the counting. He only nods toward the chute's dark mout...

### clerk-name~description

> Edrin's lantern flame wavers as your words settle. He frowns, the key still resting at his belt, and glances toward the chute's dark mouth as if the boy's name might echo down it. "A youngster," he repeats, low. "Wet-haired, quick on his feet, the one who keeps to the far side of the yard when the tide's coming in?" He doesn't wait for an answer. "He's been around the mill since before the flood. ...

### ari-promise~synonym

> The flame from Edrin's lantern flickers, and for a moment the mill's shadows shift like something breathing. Edrin watches you, his hand still resting on the keeper's key, and something in his expression softens—just a fraction, the way a man's does when he remembers a debt he means to keep. "The widower," he says quietly. "The one with the hollyhocks. You said you'd bring him a cutting from the a...

### edrin-secret~role

> You pull the worn diary from your pack and find a blank page near the back. The pencil stub is short, chewed at one end. You write what the dock chief told you that night at the Gull Point tavern, when the tide was out and he'd had enough ale to loosen his tongue: the old dockhand who had the mill key before Edrin didn't drown—he was seen walking the causeway at low tide, heading toward the shoals...

### hidden-key~description

> Your fingers find the seam on the inside of the pack's flap, where you'd worked the waxed thread in a double loop months ago. The duplicate is there—a slim iron key, cool against your palm, its teeth filed to match the turret locks you've opened before. You draw it out, and Edrin's lantern light catches the shine of it. Edrin watches you hold it up, his brow furrowing. "That's not the keeper's key...

### loft-50~description

> Edrin pauses, lantern held low, and gives you a long look over the flame. "Spice in the attic?" He shakes his head slowly. "You're thinking of the old gannet loft above the grain bins. Salted fish and a tin of pepperwort the miller's wife kept for the winter. No spice up there—just dust and pigeon droppings." He turns back toward the chute, the lantern swinging. "If you're looking for something to...

### toll-50~description

> Edrin pauses at the chute's edge, the lantern swinging low in his grip, and looks at you as if the question has caught him mid-step. The drip below keeps its slow count. "The ‘Gannet’?" he says, and the name lands like a stone in still water. "She's not a ferry. She runs the shoals for salvage and storm-wreck, and she takes her fare in what the sea gives back—brass fittings, oiled rope, a man's go...

### loft-100~description

> Edrin pauses, the lantern light flickering across his face. He blinks, caught off guard by the question. "The attic?" He shakes his head slowly. "You mean the loft above the grain bins—where the gulls nest in spring. There's no spice up there. Just old rope and a broken winch." He squints at you, the lantern swinging slightly. "You've been talking to someone who's been telling you stories about th...

### toll-100~description

> Edrin pauses mid-step, the lantern swinging in his grip. He gives you a long, measuring look, then answers in a low voice as he moves past you toward the chute's edge. "The Sanderling? That's the Abbess's boat. She doesn't take coin—trades in what the tide brings. Salt, dried fish, a length of good rope. Once, a jar of honey from the hills." He crouches, peering down into the dark. "But she's not ...

### loft-200~description

> Edrin pauses, lantern in hand, and looks at you oddly. "Spice in the attic?" He shakes his head slowly. "Ari, I've been in this mill for thirty years. There's no spice up there—just old grain sacks and a broken winch. The only thing named for a falcon around here is the kestrel that nests in the bell tower, and she doesn't keep spices either." He gestures toward the chute. "Now, are we going down,...

### toll-200~description

> Edrin pauses at the chute's edge, the lantern swinging in his grip, and looks at you with a flicker of surprise. "The kestrel boat? That's the Grey Kestrel—runs salt and wool up the coast, and carries passengers when the hold's not full. Fare's a day's work at the oars or a cord of split wood, whichever you've got. She's not taking on anyone this late in the season, though. Her master's been ancho...

