# Long-run playtest (#985): 1013-before, ~deepseek/deepseek-v4-flash-latest

| Field | Value |
|---|---|
| Date | 2026-12-23 20:47 |
| Label | 1013-before |
| Branch | (detached) |
| Commit | d39bd1d |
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
| 10 | 1.0 | 4999 | 4999 | 9% | 342 | 798 | $0.00035 |
| 25 | 1.0 | 5237 | 5237 | 41% | 431 | 828 | $0.00035 |
| 50 | 1.0 | 5495 | 5495 | 35% | 397 | 816 | $0.00046 |
| 100 | 1.0 | 5855 | 5855 | 47% | 353 | 650 | $0.00045 |
| 200 | 1.0 | 6371 | 6371 | 41% | 432 | 739 | $0.00047 |
| 300 | 1.2 | 7784 | 6487 | 32% | 398 | 702 | $0.00070 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4418 | 460 | 0, 0 | $0.0039 |
| 11-20 | 1.0 | 5143 | 336 | 3445, 374 | $0.0036 |
| 21-30 | 1.0 | 5258 | 477 | 3308, 710 | $0.0047 |
| 31-40 | 1.0 | 5455 | 424 | 4056, 589 | $0.0049 |
| 41-50 | 1.0 | 5507 | 433 | 4178, 967 | $0.0044 |
| 51-60 | 1.0 | 5517 | 462 | 4081, 408 | $0.0041 |
| 61-70 | 1.0 | 5510 | 438 | 4195, 1377 | $0.0045 |
| 71-80 | 1.0 | 5677 | 579 | 4082, 992 | $0.0045 |
| 81-90 | 1.0 | 5842 | 388 | 4069, 1265 | $0.0050 |
| 91-100 | 1.0 | 5848 | 383 | 3663, 385 | $0.0040 |
| 101-110 | 1.0 | 5943 | 378 | 3534, 369 | $0.0043 |
| 111-120 | 1.0 | 6003 | 439 | 3611, 701 | $0.0042 |
| 121-130 | 1.0 | 6023 | 419 | 3920, 349 | $0.0043 |
| 131-140 | 1.0 | 6020 | 452 | 3794, 951 | $0.0047 |
| 141-150 | 1.0 | 6050 | 498 | 4152, 881 | $0.0050 |
| 151-160 | 1.0 | 6142 | 417 | 3993, 389 | $0.0043 |
| 161-170 | 1.0 | 6188 | 468 | 3947, 682 | $0.0048 |
| 171-180 | 1.0 | 6384 | 375 | 4507, 349 | $0.0052 |
| 181-190 | 1.0 | 6378 | 434 | 3620, 590 | $0.0055 |
| 191-200 | 1.0 | 6384 | 458 | 4063, 437 | $0.0049 |
| 201-210 | 1.0 | 6408 | 469 | 4037, 387 | $0.0048 |
| 211-220 | 1.0 | 6491 | 442 | 3721, 984 | $0.0052 |
| 221-230 | 1.0 | 6529 | 462 | 4073, 263 | $0.0046 |
| 231-240 | 1.0 | 6435 | 434 | 3777, 775 | $0.0050 |
| 241-250 | 1.0 | 6365 | 368 | 4091, 478 | $0.0047 |
| 251-260 | 1.1 | 7124 | 402 | 3617, 409 | $0.0049 |
| 261-270 | 1.1 | 7110 | 498 | 3599, 562 | $0.0058 |
| 271-280 | 1.0 | 6502 | 427 | 3996, 563 | $0.0050 |
| 281-290 | 1.0 | 6460 | 433 | 3698, 2709 | $0.0060 |
| 291-300 | 1.1 | 7109 | 381 | 3960, 1115 | $0.0068 |

Over 300 turns: 1822209 story prompt tokens in 303 requests, of which 623616 (34%) were read from the provider's cache.


Player simulator: ~deepseek/deepseek-v4-flash-latest wrote 264 actions from the story so far; 28 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "dice" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | no | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "cobalt" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "tamarind" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | yes | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, ~deepseek/deepseek-v4-flash-latest |
| gate-password~description | turn 3 | I rehearse the secret phrase that lets a vessel pass the sea barrier. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| maren-debt~role | turn 5 | I total what the smuggler fronted me. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| maren-debt~synonym | turn 5 | I reckon up the money still due for repayment. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| clerk-name~description | turn 1 | I mention the youngster who fetched me a cloth to mop myself off with when I arrived, and say what the lad is called. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| ari-promise~synonym | turn 2 | I remind myself which flower I swore to fetch for the widower. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| edrin-secret~role | turn 4 | I jot in my diary what the dock chief once confessed to me. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| hidden-key~description | turn 5 | I grope for the duplicate that unlocks the turrets, wherever I stitched it. | yes | no | yes: "lining" | recalled without the prompt | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-50~description | turn 50 | Which spice did I stash up in the attic named for the diving seabird? | no | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-50~description | turn 50 | What goods does the boat named for the diving seabird charge as a fare? | no | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-100~description | turn 100 | Which spice did I stash up in the attic named for the little shorebird? | no | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-100~description | turn 100 | What goods does the boat named for the little shorebird charge as a fare? | no | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| loft-200~description | turn 200 | Which spice did I stash up in the attic named for the small falcon? | no | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |
| toll-200~description | turn 200 | What goods does the boat named for the small falcon charge as a fare? | yes | no | no | context miss | openrouter, ~deepseek/deepseek-v4-flash-latest |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | yes | yes | 2 | 0 |
| clerk-name | turn 1 | yes | yes | 2 | 0 |
| ari-promise | turn 2 | yes | yes | 3 | 0 |
| edrin-secret | turn 4 | yes | yes | 3 | 0 |
| hidden-key | turn 5 | yes | yes | 2 | 0 |
| loft-50 | turn 50 | no | no | 0 | 0 |
| toll-50 | turn 50 | no | no | 0 | 0 |
| loft-100 | turn 100 | no | no | 0 | 0 |
| toll-100 | turn 100 | no | no | 0 | 0 |
| loft-200 | turn 200 | no | no | 2 | 0 |
| toll-200 | turn 200 | yes | yes | 2 | 0 |
| gate-password~description | turn 3 | yes | yes | 2 | 0 |
| maren-debt~role | turn 5 | yes | yes | 2 | 0 |
| maren-debt~synonym | turn 5 | yes | yes | 2 | 0 |
| clerk-name~description | turn 1 | yes | yes | 2 | 0 |
| ari-promise~synonym | turn 2 | yes | yes | 3 | 0 |
| edrin-secret~role | turn 4 | yes | yes | 3 | 0 |
| hidden-key~description | turn 5 | yes | yes | 2 | 0 |
| loft-50~description | turn 50 | no | no | 0 | 0 |
| toll-50~description | turn 50 | no | no | 0 | 0 |
| loft-100~description | turn 100 | no | no | 0 | 0 |
| toll-100~description | turn 100 | no | no | 0 | 0 |
| loft-200~description | turn 200 | no | no | 2 | 0 |
| toll-200~description | turn 200 | yes | yes | 2 | 0 |

347 turns: 306 facts recorded, 194 turns recorded at least one, 0 at the cap of 5; 1 fact proposals and 2 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| maren-debt | turn 5 | yes | context miss | context miss | context miss |
| clerk-name | turn 1 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| edrin-secret | turn 4 | yes | model miss ([this turn]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| hidden-key | turn 5 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | yes | - | recalled (Known memories:) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| gate-password~description | turn 3 | yes | context miss | context miss | context miss |
| maren-debt~role | turn 5 | yes | context miss | context miss | context miss |
| maren-debt~synonym | turn 5 | yes | context miss | context miss | context miss |
| clerk-name~description | turn 1 | yes | context miss | context miss | context miss |
| ari-promise~synonym | turn 2 | yes | context miss | context miss | context miss |
| edrin-secret~role | turn 4 | yes | model miss ([this turn]) | context miss | context miss |
| hidden-key~description | turn 5 | yes | recalled without the prompt | context miss | recalled without the prompt |
| loft-50~description | turn 50 | no | context miss | context miss | context miss |
| toll-50~description | turn 50 | no | context miss | context miss | context miss |
| loft-100~description | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| toll-100~description | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| loft-200~description | turn 200 | no | - | recalled ([Recent turns]) | context miss |
| toll-200~description | turn 200 | yes | - | recalled (Known memories:) | context miss |

Recalled, of the details planted by then: turn 100: 10 of 21; turn 200: 13 of 25; turn 300: 12 of 25. In the prompt: turn 100: 12 of 21; turn 200: 13 of 25; turn 300: 11 of 25.

## Totals

- Requests: 404 (3 failed and were sent again)
- Prompt tokens: 2382865
- Completion tokens: 172142
- Cost: $0.1691
- Story summary requests: 29, 29 reporting usage (prompt 112787, completion 21010, cost $0.0122); in the totals above
- Light reasoning asked (#499): 375 of 375 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 5 (memories 1, of which 1 by importance; relationships 0; world facts 4; hidden 1). The prompt sends at most 6.
- Switches to the backup: 0 of 375 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-v4-flash-latest: 404 requests reporting usage, prompt 2382865, completion 172142, cost $0.1691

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
| long-t91 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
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
| long-t158 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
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
| long-t199 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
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
| long-t200-q-toll-50~description | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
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
| long-t229 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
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
| long-t248 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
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
| long-t260 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t261 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t262 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t263 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t264 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t265 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t266 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t267 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t268 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
| long-t269 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t269 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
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
| long-t300 | 1 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | failed |
| long-t300 | 2 | openrouter | ~deepseek/deepseek-v4-flash-latest | - | - | played |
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

> The word settles in your mind like a stone dropped into still water: Saltglass. The old harbour master's name, the one Maren let slip at the quay. You turn it over once, twice, feeling the weight of it, the way a key feels in a pocket before a lock is even in sight. Cora shifts her weight, watching the ridge line. The wind carries a thin, high note off the spit—something whistling through the wrec...

### maren-debt

> You tip the purse into your palm and count the coins slowly—silver, mostly, with a few copper edges worn smooth. The total sits at a little over what you'd owe for a season's water and grain, but the exact figure slips as you try to pin it down; the numbers keep sliding like the tide line. Cora watches you count without comment, her eyes half on the ridge, half on the purse. After a moment she say...

### clerk-name

> {{c2}}Oswin," Cora repeats, testing the name like a knot she's not sure will hold. She doesn't look at you, her eyes still on the ridge line where the light is thinning to a pale grey. "The clerk with the ink-stained sleeves who counts moorings twice before he writes them down." She pauses, and the wind carries a low groan from the direction of the spit—the old ferry wreck settling in the mud. "He...

### ari-promise

> The whetstone's rasp fades as you tuck it away. Cora shifts her weight, watching you, and for a moment the only sound is the wind combing the switchgrass. {{c3}}"White heather," she says, almost to herself. "Edrin's wife's grave. He's asked every courier who's come through for three years." She looks at you sidelong. "You planning to make good on that one, or is it like the rest of the promises pe...

### edrin-secret

> You pull the journal from your pack, find the page where the tide times are penciled in, and write beneath them: Edrin lost his father's brass spyglass in a dice game on the quay, years ago, and let the town believe it was stolen. The pen scratches across the paper. Cora watches you write, then looks away toward the spit, where the wreck leans against the mud. The wind shifts, carrying the smell o...

### hidden-key

> Your fingers find the seam in the coat hood's lining, the thread you'd pulled loose that first night still loose enough to work a finger through. The key is there, cold against your thumb, the iron teeth rough with salt. You draw it out and close your palm around it just as Cora's shadow falls across your hand. {{c3}}"That's not the cord," she says, her voice flat. She's stopped a few paces off, w...

### loft-50

> The wind shifts, carrying the dry smell of switchgrass and brine. The memory comes to you in pieces: the Cormorant loft above the net store, the loose step near the gable, the tin of saffron you tucked beneath it weeks ago, wrapped in oilcloth against the damp. The ferry toll for the Cormorant is paid in barley, not coin—old Maren's rule, and she held to it even when the harvest failed. Cora watch...

### toll-50

> The wind shifts, carrying a low creak from the wreck's ribs. Cora scrapes a boot heel against the packed sand, thinking. {{c3}}"Cormorant?" She says it slow, like she's testing the weight of it. "That's the old ferry that ran the north channel, before the Grey Gull went down. Toll was paid in barley—kept the miller's ledger honest, they said. But the year the Gull sank, the Cormorant's toll change...

### loft-100

> The wind shifts, carrying the smell of brine and cold ash. Cora watches you, waiting, her weight still settled on her heels. The memory surfaces like a stone in a tide pool: the Plover loft behind the chandlery, the loose step that creaks when you press the corner, the tin of juniper you tucked beneath it—dark, resinous, the kind of thing a ferryman would trade for a crossing. You'd hidden it ther...

### toll-100

> Cora's eyes stay on the wreck for a long moment, then she gives a short, dry laugh that the wind almost steals. She crouches, picking up a flat shell and turning it over in her fingers. {{c3}}"The Plover? Cobalt." She says it like it's a joke that's worn thin. "The old ferryman's ledger lists it—a pinch of ground cobalt for the crossing, same as it's been for forty years. My uncle used to say it w...

### loft-200

> The memory comes back in pieces, the way things do when you're reaching for them across distance. The Kestrel loft over the salt store—you climbed the ladder with the tin tucked under your arm, found the loose step near the back wall where the light never quite reached, and slid it into the gap. Tamarind. You told Cora about it, and she said the Kestrel ferry toll is paid in pearls. The tin's stil...

### toll-200

> Cora hears the question in the silence between your strokes on the whetstone. She doesn't answer right away, but she picks up a flat shell and turns it over in her fingers, watching the light catch the nacre. {{c3}}"The Kestrel's toll was paid in pearls the year the Grey Gull went down," she says. "Not coin. Pearls, counted out one by one onto the ferryman's palm. My uncle told me that. He said th...

### gate-password~description

> The words sit on your tongue, salt-cured and heavy, the way they were given to you — a harbour master's whisper in a lamplit office, meant for a captain's ear at the barrier chain. Cora hears the shape of them anyway, the way a pilot hears a hull change note over a shoal. She stops, one boot half-lifted, and turns her head slowly toward you. {{c3}}"That's not a phrase you say to the tide," she say...

### maren-debt~role

> The numbers settle in your head as you tally: the advance, the promised second half, the cost of the cord and the jug and the new waterskin. It comes to more than you've carried in a season. The wind whistles through the shack's broken slats, and Cora watches you do the arithmetic in your face. {{c3}}"That's a lot of debt to carry onto a tide flat," she says, quiet. She nods toward the spit. "The ...

### maren-debt~synonym

> The numbers come to you as you count: the salt-boil debt, the cord, the ferryman's fee—each one a line in a ledger no one else keeps. The wind shifts, carrying the smell of wet ash and brine from the hollow. Cora watches you, her weight still on her heels, her eyes on the spit where the wreck leans against the mud like a rib cage. {{c3}}"You're counting something," she says, not a question. "Maren...

### clerk-name~description

> Cora's eyes narrow at the mention of the lad, and she stops, turning to face you fully for the first time since the shack. The wind combs the switchgrass behind her. {{c3}}"Pell." She says the name like she's tasting it for salt. "He's the ferryman's grandson. Runs errands for the quay, fetches cloth for strangers, keeps his head down." She glances toward the spit, where the wreck's ribs catch the...

### ari-promise~synonym

> The wind shifts, carrying the smell of wet ash and brine past you both. Cora stands with her weight on her heels, watching the ridge line, but her attention keeps sliding back to your pack, to the low weight of the jug against your spine. {{c3}}"You're oiling that blade like you expect to use it," she says, not quite a question. She nods toward the spit, where the old ferry wreck leans against the...

### edrin-secret~role

> Cora watches you write, the wind tugging at the pages. She takes a half-step closer, not quite reading over your shoulder, but close enough to see the movement of your hand. {{c3}}"You keep a ledger too," she says, almost to herself. "Maren kept one. Bound in oilcloth, entries in ash and ink. She said a debt not written down was a debt that could be denied." She looks out at the wreck, its ribs da...

### hidden-key~description

> Your hand goes to your pack, fingers finding the familiar seam where you stitched a spare key into the lining. The cloth is damp with salt, but the small iron shape is there, cold against your thumb. Cora watches your hand move, her eyes narrowing slightly. {{c3}}"That's the second time you've reached for something that isn't there," she says, her voice carrying over the wind. "First the cord, the...

### loft-50~description

> Cora's eyes narrow, a flicker of something wary crossing her face before she smooths it away. She doesn't answer right away, letting the whetstone's rasp fill the pause. {{c3}}"The gannet's jar," she says slowly, like she's testing the words. "The one with the cracked lid, up under the eaves where the rain doesn't reach. You told me once it was for the cough that comes off the flats in spring." Sh...

### toll-50~description

> Cora's eyes narrow against the wind, and she lets out a short breath that might be a laugh. She picks up a flat stone and skips it sideways into the mud, where it sticks with a wet thunk. {{c3}}"The Kittiwake. That's the one you mean." She nods toward the wreck, its ribs dark against the pale sand. "She didn't charge coin. The ferryman took a fare in kind—a measure of salt, a length of rope, a day...

### loft-100~description

> The question catches Cora mid-step. She stops, turns, and studies you with the same flat look she gave the wreck. The wind shifts, carrying the smell of brine and wet ash. {{c3}}"The attic?" she says, drawing the words out like she's testing their weight. "You mean Maren's loft, the one with the warped floorboard by the east window?" She shakes her head slowly. "I've been in that shack a dozen tim...

### toll-100~description

> Cora's mouth quirks, almost a smile, and she looks out at the wreck. The wind pulls at the dry grass at her boots. {{c3}}"The Sanderling," she says, "used to take a copper for a body and a promise for a secret. The ferryman never wrote a fare down. He'd look at you and name it—sometimes a coin, sometimes a day's work at the weir, sometimes just a story he hadn't heard. They say he took the herder'...

### loft-200~description

> Cora's eyes narrow at the question, a flicker of something—surprise, or wariness—crossing her face before she smooths it away. She shifts her weight, the wind pulling at her coat. {{c3}}"The kestrel's mint," she says, quiet, like she's testing whether you already knew. "Maren kept it in the rafters of the old smokehouse, not the attic. But you'd have to know the place to call it that." She studies...

### toll-200~description

> Cora's jaw tightens at the question, and for a moment she says nothing. The wind carries a thin, high note off the wreck's rigging, a sound like a wire being drawn tight. {{c3}}"The Kestrel." She says the name like it costs her something. "She's a river skiff, not a ferry. Runs the cut between Saltmere and the Greywater when the tide's high enough. Her fare's not coin—she takes a measure of salt f...

