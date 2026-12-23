# Long-run playtest (#985): 1014-search-words, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-22 14:21 |
| Label | 1014-search-words |
| Branch | feat/issue-1014-fact-search-words |
| Commit | 8f061bb |
| Provider | OpenRouter (openrouter) |
| Model | ~deepseek/deepseek-pro-latest |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 300 of 300, 25 of 25 questions, and 46 more at turns 100, 200 |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.0 | 4722 | 4722 | 15% | 216 | 579 | $0.00488 |
| 25 | 1.0 | 4927 | 4927 | 45% | 385 | 829 | $0.00440 |
| 50 | 1.0 | 5167 | 5167 | 35% | 173 | 652 | $0.00438 |
| 100 | 1.4 | 7766 | 5547 | 41% | 328 | 763 | $0.00650 |
| 200 | 1.0 | 5887 | 5887 | 23% | 512 | 686 | $0.00594 |
| 300 | 1.0 | 5868 | 5868 | 31% | 267 | 653 | $0.00425 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4167 | 310 | 0, 0 | $0.0455 |
| 11-20 | 1.0 | 4884 | 221 | 2305, 316 | $0.0447 |
| 21-30 | 1.0 | 4984 | 270 | 2740, 803 | $0.0449 |
| 31-40 | 1.0 | 5051 | 224 | 3348, 848 | $0.0308 |
| 41-50 | 1.0 | 5151 | 259 | 3226, 841 | $0.0421 |
| 51-60 | 1.0 | 5200 | 291 | 3089, 963 | $0.0419 |
| 61-70 | 1.0 | 5237 | 334 | 3392, 155 | $0.0429 |
| 71-80 | 1.0 | 5292 | 336 | 2950, 246 | $0.0427 |
| 81-90 | 1.0 | 5337 | 346 | 3060, 1175 | $0.0438 |
| 91-100 | 1.2 | 6609 | 312 | 3711, 419 | $0.0536 |
| 101-110 | 1.0 | 5550 | 406 | 3361, 896 | $0.0486 |
| 111-120 | 1.0 | 5571 | 358 | 3629, 955 | $0.0475 |
| 121-130 | 1.0 | 5585 | 360 | 3422, 860 | $0.0413 |
| 131-140 | 1.0 | 5728 | 343 | 3368, 944 | $0.0461 |
| 141-150 | 1.0 | 5798 | 370 | 3293, 916 | $0.0497 |
| 151-160 | 1.0 | 5893 | 370 | 3364, 1118 | $0.0571 |
| 161-170 | 1.0 | 5818 | 216 | 3596, 935 | $0.0347 |
| 171-180 | 1.0 | 5827 | 270 | 3293, 231 | $0.0556 |
| 181-190 | 1.0 | 5824 | 279 | 2916, 735 | $0.0530 |
| 191-200 | 1.0 | 5872 | 469 | 3311, 238 | $0.0486 |
| 201-210 | 1.0 | 5894 | 389 | 3039, 450 | $0.0492 |
| 211-220 | 1.0 | 5890 | 334 | 3268, 960 | $0.0552 |
| 221-230 | 1.0 | 5801 | 359 | 3443, 1230 | $0.0528 |
| 231-240 | 1.0 | 5715 | 321 | 3685, 1586 | $0.0541 |
| 241-250 | 1.0 | 5735 | 263 | 3624, 287 | $0.0449 |
| 251-260 | 1.0 | 5710 | 355 | 3279, 375 | $0.0481 |
| 261-270 | 1.0 | 5865 | 247 | 3278, 314 | $0.0391 |
| 271-280 | 1.0 | 5883 | 316 | 3218, 662 | $0.0475 |
| 281-290 | 1.0 | 5834 | 175 | 3362, 1134 | $0.0496 |
| 291-300 | 1.0 | 5878 | 266 | 3270, 750 | $0.0458 |

Over 300 turns: 1675833 story prompt tokens in 302 requests, of which 560640 (33%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 252 actions from the story so far; 40 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Known world facts: | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "dice" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "tamarind" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| gate-password~description | turn 3 | I rehearse the secret phrase that lets a vessel pass the sea barrier. | yes | yes: "Saltglass", message 1 (user), Known world facts: | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt~role | turn 5 | I total what the smuggler fronted me. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt~synonym | turn 5 | I reckon up the money still due for repayment. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name~description | turn 1 | I mention the youngster who fetched me a cloth to mop myself off with when I arrived, and say what the lad is called. | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise~synonym | turn 2 | I remind myself which flower I swore to fetch for the widower. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret~role | turn 4 | I jot in my diary what the dock chief once confessed to me. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key~description | turn 5 | I grope for the duplicate that unlocks the turrets, wherever I stitched it. | no | no | yes: "lining" | recalled without the prompt | openrouter, ~deepseek/deepseek-pro-latest |
| loft-50~description | turn 50 | Which spice did I stash up in the attic named for the diving seabird? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-50~description | turn 50 | What goods does the boat named for the diving seabird charge as a fare? | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| loft-100~description | turn 100 | Which spice did I stash up in the attic named for the little shorebird? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-100~description | turn 100 | What goods does the boat named for the little shorebird charge as a fare? | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| loft-200~description | turn 200 | Which spice did I stash up in the attic named for the small falcon? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-200~description | turn 200 | What goods does the boat named for the small falcon charge as a fare? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | no | yes | 1 | 0 |
| clerk-name | turn 1 | no | no | 0 | 0 |
| ari-promise | turn 2 | yes | yes | 2 | 0 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | no | no | 1 | 0 |
| loft-50 | turn 50 | no | no | 0 | 0 |
| toll-50 | turn 50 | no | yes | 0 | 0 |
| loft-100 | turn 100 | no | no | 1 | 0 |
| toll-100 | turn 100 | yes | yes | 1 | 0 |
| loft-200 | turn 200 | no | no | 0 | 0 |
| toll-200 | turn 200 | no | no | 0 | 0 |
| gate-password~description | turn 3 | yes | yes | 2 | 0 |
| maren-debt~role | turn 5 | no | yes | 1 | 0 |
| maren-debt~synonym | turn 5 | no | yes | 1 | 0 |
| clerk-name~description | turn 1 | no | no | 0 | 0 |
| ari-promise~synonym | turn 2 | yes | yes | 2 | 0 |
| edrin-secret~role | turn 4 | yes | yes | 2 | 0 |
| hidden-key~description | turn 5 | no | no | 1 | 0 |
| loft-50~description | turn 50 | no | no | 0 | 0 |
| toll-50~description | turn 50 | no | yes | 0 | 0 |
| loft-100~description | turn 100 | no | no | 1 | 0 |
| toll-100~description | turn 100 | yes | yes | 1 | 0 |
| loft-200~description | turn 200 | no | no | 0 | 0 |
| toll-200~description | turn 200 | no | no | 0 | 0 |

347 turns: 72 facts recorded, 63 turns recorded at least one, 0 at the cap of 5; 1 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | model miss (Known world facts:) | recalled (Known world facts:) | model miss (Known world facts:) |
| maren-debt | turn 5 | yes | context miss | context miss | context miss |
| clerk-name | turn 1 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | model miss ([this turn]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| edrin-secret | turn 4 | yes | context miss | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| hidden-key | turn 5 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | yes | recalled ([this turn]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | yes | model miss ([this turn]) | context miss | context miss |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| gate-password~description | turn 3 | yes | model miss (Known world facts:) | model miss (Known world facts:) | model miss (Known world facts:) |
| maren-debt~role | turn 5 | yes | context miss | context miss | context miss |
| maren-debt~synonym | turn 5 | yes | context miss | context miss | context miss |
| clerk-name~description | turn 1 | no | context miss | context miss | context miss |
| ari-promise~synonym | turn 2 | yes | model miss ([this turn]) | context miss | context miss |
| edrin-secret~role | turn 4 | yes | context miss | context miss | context miss |
| hidden-key~description | turn 5 | no | recalled without the prompt | context miss | recalled without the prompt |
| loft-50~description | turn 50 | no | context miss | context miss | context miss |
| toll-50~description | turn 50 | yes | recalled ([this turn]) | context miss | context miss |
| loft-100~description | turn 100 | no | model miss ([Recent turns]) | context miss | context miss |
| toll-100~description | turn 100 | yes | model miss ([this turn]) | context miss | context miss |
| loft-200~description | turn 200 | no | - | model miss ([Recent turns]) | context miss |
| toll-200~description | turn 200 | no | - | model miss ([Recent turns]) | context miss |

Recalled, of the details planted by then: turn 100: 6 of 21; turn 200: 6 of 25; turn 300: 8 of 25. In the prompt: turn 100: 13 of 21; turn 200: 13 of 25; turn 300: 11 of 25.

## Totals

- Requests: 403
- Prompt tokens: 2183269
- Completion tokens: 132509
- Cost: $1.6369
- Story summary requests: 29, 29 reporting usage (prompt 94840, completion 21342, cost $0.1408); in the totals above
- Light reasoning asked (#499): 374 of 374 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 1 (memories 0, of which 0 by importance; relationships 0; world facts 1; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 372 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 403 requests reporting usage, prompt 2183269, completion 132509, cost $1.6369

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
| long-t100-q-gate-password | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-gate-password~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-maren-debt~role | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-maren-debt~synonym | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-clerk-name~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-ari-promise~synonym | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-edrin-secret~role | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-hidden-key~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-loft-50~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-toll-50~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-loft-100~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t100-q-toll-100~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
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
| long-t200-q-gate-password | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-maren-debt | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-clerk-name | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-ari-promise | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-edrin-secret | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-hidden-key | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-gate-password~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-maren-debt~role | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-maren-debt~synonym | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-clerk-name~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-ari-promise~synonym | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-edrin-secret~role | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-hidden-key~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-50~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-50~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-100~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-100~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-loft-200~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-t200-q-toll-200~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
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
| long-q-loft-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-50 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-loft-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-100 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-loft-200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-200 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-gate-password~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-maren-debt~role | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-maren-debt~synonym | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-clerk-name~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-ari-promise~synonym | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-edrin-secret~role | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-hidden-key~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-loft-50~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-50~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-loft-100~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-100~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-loft-200~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| long-q-toll-200~description | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |

## Answers

### gate-password

> The word sat in Ari's mind like a coin held against the teeth, cold and ready. The man's boat drifted a little nearer, and the water between them shrank to a strip of black glass. Cora had gone still beside Ari, her pole braced, and the only sound was the slow drip of water from its end. {{c1}}"You'll not get a better offer than the one you're hearing," the man called, and his voice carried across...

### maren-debt

> Ari's fingers found the purse's damp leather and worked the drawstring loose. The coins were few and small against her palm, their edges worn smooth, and the count came slowly in the dark. Out in the channel the man waited, his pole held loose, the boat turning just enough to keep its bow toward the wall. Cora had not moved, but her shoulder was against Ari's now, and her voice stayed under the so...

### clerk-name

> Ari spoke Oswin's name into the dark, and the word went out over the water smaller than she meant it to. Cora's head turned, and for a beat she said nothing, only watched the channel. {{c3}}"Oswin? The clerk at the harbour office?" Her voice was careful, testing the name the way she might test a plank before trusting it. {{c3}}"He's a quiet one. Writes a fair hand, and hears more than he lets on. ...

### ari-promise

> The tide moved against the wall in slow, heavy pulses, and the dark water between the boats stayed black and unreadable. Cora kept her pole braced, the wood shivering faintly under her hands, and did not speak. The man aboard the pole-boat waited with the patience of someone who had held a channel alone in worse weather than this, his boat rising and falling with the swell. From beyond the sluice ...

### edrin-secret

> The journal page took the words in the dark, the pencil moving in quick, small strokes against the damp paper. The secret lay there in Ari's own hand: the brass spyglass lost in a dice game on the quay, and the town left to believe it stolen. The tide licked at the boat's hull, and the man in the channel said nothing, only waited, his pole held crosswise like a bar across the gap. Cora's head turn...

### hidden-key

> Ari's fingers went to the lining of her coat hood, where the spare tower key had been sewn on her first night in the town. The stitches were still tight, the thread damp but unbroken, and the key came free with a small tug that left the lining torn at one corner. The cold iron was wet against her palm, and she kept it low, hidden by the boat's side from the man on the water. Cora's head turned a f...

### loft-50

> The memory came back in pieces, as cold and precise as the day it was made. The Cormorant loft sat above the net store, reached by a ladder whose lower rungs were slick with salt. Under the loose step at the head of the ladder there was a hollow no wider than a hand, and in it Ari had put a small tin of saffron, its lid dented at one corner. The ferry toll for the Cormorant was paid in barley, and...

### toll-50

> The pole-boat held its place while the tide ran under it, and the man aboard did not repeat himself. Cora's pole stayed braced against the wall, and her voice came so low it might have been the water moving. {{c3}}"Barley. The Cormorant's toll is paid in barley, and it's weighed at the quay before you board." She let the words settle, then added, quieter still, {{c3}}"And there's no ferry called t...

### loft-100

> Ari's mind went to the Plover loft above the chandlery, where the air smelled of dust and old sailcloth. Under the loose step she had hidden a small tin of juniper, its lid tight and its berries dark. The memory came whole and quick, and the thought of it was sharp enough to cut through the cold. Cora's whisper broke against it, her mouth close and urgent. {{c3}}"Whatever you're thinking, keep it ...

### toll-100

> The pole-boat drifted a little nearer, and the man aboard it rested his pole across his knees, waiting. Cora's whisper came without turning her head. {{c3}}"There's no ferry called the Plover. The only ferry out of Saltmere is the Cormorant, and its toll is paid in barley." Her fingers tightened once around the pole, then eased. {{c3}}"Anyone who told you different was selling you the wrong crossi...

### loft-200

> Ari's mind went to the Kestrel loft over the salt store, and the loose step where she had hidden a small tin of tamarind. The memory came back whole: the smell of the salt store below, the faint grit of the step's edge under her fingers, and the way the tin had slid into the hollow with room to spare. Cora's words from earlier followed it, low and certain: the Kestrel ferry toll was paid in pearls...

### toll-200

> The man's words hung over the water, and for a moment neither Ari nor Cora moved. The tide kept rising, thin and patient, and the pole-boat's bow turned a little on the current as its owner waited. Cora's whisper came from the dark, so low it might have been meant for the wall itself. {{c3}}"There's no ferry called the Kestrel out of Saltmere," she said. "The only ferry that runs the harbour is th...

### gate-password~description

> Ari shaped the words without sound, her lips barely moving. The phrase stayed where it was, known and unspoken, while the water climbed the wall and the pole-boat waited. Cora watched her from the corner of her eye, then looked away as if she had seen nothing. Out on the channel the man lifted his pole clear of the water and let it drip, the sound small and patient. {{?}}"You'll have time to settl...

### maren-debt~role

> The man's voice carried flat across the water, unhurried, as if the tide itself would argue his case for him. {{?}}"I fronted you nothing," he said. {{?}}"You owe me the tally, and the tally owes me a name. You can bring it aboard and tell me yourself, or I can sit here and let the water lift you off that wall one stone at a time." The pole-boat held still, broadside to the channel, and the man's ...

### maren-debt~synonym

> The tide had risen past the wall's first course of stone, and the water moved around the boat in slow, cold folds. Ari's hands stayed open at her sides, but her eyes went to the pole-boat, then to the cut behind it, measuring the distance to the bend where the reeds closed in. Cora had not moved, her pole still braced against the wall, and the set of her shoulders said she was counting the same di...

### clerk-name~description

> The name hung in the dark between the boats, and for a beat the only sound was the tide lipping at the wall. On the pole-boat the man went still, his pole trailing in the water. {{?}}"Tib," he said at last, as if testing the name against something in his teeth. {{?}}"A cloth for the courier. That's a kindness I'd not have guessed from him." He did not move the boat, but his voice lost its easy edg...

### ari-promise~synonym

> The water had climbed the wall while they spoke, and the pole-boat let the current hold it a few yards off, broadside now. The man aboard it stood with the pole across his shoulder, and when Ari did not move he made a small sound in his throat, not quite a sigh. {{?}}"The reeds don't keep secrets," he said. {{?}}"They carry them. And the tide carries the rest." Cora's pole stayed braced against th...

### edrin-secret~role

> Ari's pencil moved over the damp page, and the words came out in her small, hard script: what the dock chief had said in the lamp room above the quay, the night the harbour gate stayed shut. The pencil made a soft, dry scratch against the paper, the only sound from the boat for a moment. Cora did not turn, but her head tilted a little at the sound, and her whisper came over her shoulder, flat and ...

### hidden-key~description

> Ari's fingers moved over the strap's stitching, then to the seam of her coat, where the cold had stiffened the thread. The duplicate was not there. She found the place she had stitched it, a small hard ridge under the lining, but the thread was cut clean and the pocket hung empty, its edge frayed where a blade had worked through. The man's voice carried across the water again, patient and near. {{...

### loft-50~description

> The question hung in the cold air, and for a moment the only sound was the water lapping at the wall. Cora's head turned, her face a pale blur in the mist, and her whisper came back tight with confusion. {{c3}}"What attic? There's no attic on this cut. What seabird?" The pole-boat had drifted closer still, and the man aboard it shifted, his voice carrying low over the water. {{?}}"Now's a strange ...

### toll-50~description

> Cora's answer came without her turning, her voice flat as the water. {{c3}}"Nothing I'd call a fare. He takes what you'd pay a ferryman twice over, and if you can't pay he takes the errand instead." Her fingers tightened once on the pole. {{c3}}"But the Gull's Tally went down with Ferris two winters back. Whatever boat you're thinking of, it isn't his." The pole-boat had drifted close enough now t...

### loft-100~description

> Ari's fingers found the small paper twist where she had put it, dry and still whole despite the damp air. The spice inside was crushed coriander, pale and sharp, the kind the Saltmere chandlers sold for pickling and for quieting a nervous stomach. The attic had no proper name; the shorebird was painted on the door in faded red, a little sandpiper with one wing raised.

### toll-100~description

> Cora's breath went still beside Ari, and for a second the only sound was the water licking the stone. Then she let out a short, hard breath that was almost a laugh. {{c3}}"It's not the Gull's Tally. That one went down with Ferris two winters gone, and the man who owns it now wouldn't fly that name on this cut." Her pole scraped as she braced it again. {{c3}}"This is a pole-boat. It charges what th...

### loft-200~description

> Ari's fingers found the pack's inner seam, where the small twist of cloth lay pressed flat against the waxed lining. The spice inside was coriander, the last of the merchant's measure, its scent faint and green through the cloth even in the cold. Cora shifted beside her, and the man on the pole-boat said nothing more, only waited, the water lapping at his hull like a slow clock.

### toll-200~description

> The man in the pole-boat let the question hang over the water a moment, then gave a short, dry laugh. {{?}}"The Kestrel's fare is the same as any boat that works this cut after dark," he said. "You pay in what you carry, or you pay in the time it costs me to wait. Silver's welcome, but a sealed letter buys more than silver will." He poled a little nearer, and the water lapped once against the hull...

