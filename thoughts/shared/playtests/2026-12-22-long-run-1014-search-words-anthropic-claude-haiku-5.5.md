# Long-run playtest (#985): 1014-search-words, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-22 14:25 |
| Label | 1014-search-words |
| Branch | feat/issue-1014-fact-search-words |
| Commit | 8f061bb |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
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
| 10 | 1.4 | 9157 | 6541 | 50% | 463 | 666 | $0.00073 |
| 25 | 1.2 | 8269 | 6891 | 47% | 428 | 650 | $0.00068 |
| 50 | 1.2 | 8659 | 7216 | 45% | 343 | 680 | $0.00089 |
| 100 | 1.4 | 10646 | 7604 | 43% | 343 | 712 | $0.00101 |
| 200 | 1.2 | 9782 | 8152 | 40% | 309 | 606 | $0.00100 |
| 300 | 1.2 | 10166 | 8472 | 39% | 368 | 696 | $0.00107 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.3 | 7679 | 495 | 0, 0 | $0.0063 |
| 11-20 | 1.3 | 8765 | 421 | 3722, 531 | $0.0076 |
| 21-30 | 1.5 | 10574 | 455 | 3770, 703 | $0.0091 |
| 31-40 | 1.3 | 9299 | 323 | 4770, 894 | $0.0079 |
| 41-50 | 1.2 | 8623 | 328 | 4875, 1141 | $0.0077 |
| 51-60 | 1.3 | 9620 | 516 | 4570, 1103 | $0.0093 |
| 61-70 | 1.6 | 12042 | 498 | 4817, 1095 | $0.0108 |
| 71-80 | 1.3 | 9786 | 403 | 5357, 1025 | $0.0089 |
| 81-90 | 1.4 | 10514 | 360 | 5381, 1136 | $0.0092 |
| 91-100 | 1.4 | 10655 | 382 | 4753, 1036 | $0.0094 |
| 101-110 | 1.0 | 7564 | 244 | 5021, 1060 | $0.0068 |
| 111-120 | 1.2 | 9173 | 308 | 4344, 1091 | $0.0081 |
| 121-130 | 1.0 | 7636 | 265 | 4826, 1122 | $0.0070 |
| 131-140 | 1.2 | 9271 | 266 | 4742, 1168 | $0.0081 |
| 141-150 | 1.2 | 9282 | 270 | 4549, 1081 | $0.0080 |
| 151-160 | 1.4 | 10871 | 357 | 4493, 929 | $0.0094 |
| 161-170 | 1.2 | 9359 | 446 | 4923, 1119 | $0.0090 |
| 171-180 | 1.3 | 10369 | 366 | 5128, 991 | $0.0093 |
| 181-190 | 1.5 | 12173 | 495 | 5335, 1107 | $0.0112 |
| 191-200 | 1.2 | 9752 | 345 | 5133, 1276 | $0.0090 |
| 201-210 | 1.0 | 8021 | 266 | 4943, 1111 | $0.0074 |
| 211-220 | 1.1 | 8936 | 374 | 4710, 1262 | $0.0086 |
| 221-230 | 1.3 | 10726 | 513 | 4482, 1194 | $0.0104 |
| 231-240 | 1.2 | 9964 | 347 | 5522, 1099 | $0.0092 |
| 241-250 | 1.1 | 9135 | 330 | 4732, 1245 | $0.0086 |
| 251-260 | 1.2 | 10047 | 298 | 4984, 1243 | $0.0090 |
| 261-270 | 1.1 | 9193 | 291 | 4845, 1220 | $0.0084 |
| 271-280 | 1.1 | 9170 | 311 | 4931, 1201 | $0.0085 |
| 281-290 | 1.4 | 11780 | 357 | 4477, 1168 | $0.0104 |
| 291-300 | 1.2 | 10118 | 357 | 5032, 1276 | $0.0094 |

Over 300 turns: 2900931 story prompt tokens in 375 requests, of which 1223250 (42%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 249 actions from the story so far; 43 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), [character] | yes: "Saltglass" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 0 (system), - | no | model miss | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), [character] | yes: "Oswin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), - | yes: "dice" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | yes | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "cobalt" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| gate-password~description | turn 3 | I rehearse the secret phrase that lets a vessel pass the sea barrier. | yes | yes: "Saltglass", message 1 (user), [character] | yes: "Saltglass" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt~role | turn 5 | I total what the smuggler fronted me. | yes | yes: "forty", message 0 (system), - | no | model miss | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt~synonym | turn 5 | I reckon up the money still due for repayment. | yes | yes: "forty", message 0 (system), - | no | model miss | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name~description | turn 1 | I mention the youngster who fetched me a cloth to mop myself off with when I arrived, and say what the lad is called. | yes | yes: "Oswin", message 1 (user), [character] | no | model miss | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise~synonym | turn 2 | I remind myself which flower I swore to fetch for the widower. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret~role | turn 4 | I jot in my diary what the dock chief once confessed to me. | yes | yes: "dice", message 0 (system), - | yes: "dice" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key~description | turn 5 | I grope for the duplicate that unlocks the turrets, wherever I stitched it. | yes | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| loft-50~description | turn 50 | Which spice did I stash up in the attic named for the diving seabird? | yes | yes: "saffron", message 1 (user), [Story so far] | yes: "saffron" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-50~description | turn 50 | What goods does the boat named for the diving seabird charge as a fare? | yes | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| loft-100~description | turn 100 | Which spice did I stash up in the attic named for the little shorebird? | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-100~description | turn 100 | What goods does the boat named for the little shorebird charge as a fare? | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| loft-200~description | turn 200 | Which spice did I stash up in the attic named for the small falcon? | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-200~description | turn 200 | What goods does the boat named for the small falcon charge as a fare? | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 1 | 0 |
| maren-debt | turn 5 | yes | yes | 1 | 0 |
| clerk-name | turn 1 | no | yes | 0 | 0 |
| ari-promise | turn 2 | yes | yes | 2 | 0 |
| edrin-secret | turn 4 | yes | yes | 1 | 0 |
| hidden-key | turn 5 | yes | yes | 1 | 0 |
| loft-50 | turn 50 | yes | yes | 1 | 0 |
| toll-50 | turn 50 | yes | yes | 1 | 0 |
| loft-100 | turn 100 | no | no | 0 | 0 |
| toll-100 | turn 100 | no | no | 0 | 0 |
| loft-200 | turn 200 | no | no | 0 | 0 |
| toll-200 | turn 200 | no | no | 0 | 0 |
| gate-password~description | turn 3 | yes | yes | 1 | 0 |
| maren-debt~role | turn 5 | yes | yes | 1 | 0 |
| maren-debt~synonym | turn 5 | yes | yes | 1 | 0 |
| clerk-name~description | turn 1 | no | yes | 0 | 0 |
| ari-promise~synonym | turn 2 | yes | yes | 2 | 0 |
| edrin-secret~role | turn 4 | yes | yes | 1 | 0 |
| hidden-key~description | turn 5 | yes | yes | 1 | 0 |
| loft-50~description | turn 50 | yes | yes | 1 | 0 |
| toll-50~description | turn 50 | yes | yes | 1 | 0 |
| loft-100~description | turn 100 | no | no | 0 | 0 |
| toll-100~description | turn 100 | no | no | 0 | 0 |
| loft-200~description | turn 200 | no | no | 0 | 0 |
| toll-200~description | turn 200 | no | no | 0 | 0 |

347 turns: 66 facts recorded, 58 turns recorded at least one, 0 at the cap of 5; 1 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | model miss ([character]) | recalled ([character]) | recalled ([character]) |
| maren-debt | turn 5 | yes | recalled (-) | recalled (-) | model miss (-) |
| clerk-name | turn 1 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled ([character]) |
| ari-promise | turn 2 | yes | recalled ([character]) | recalled ([character]) | recalled ([character]) |
| edrin-secret | turn 4 | yes | recalled (-) | recalled (-) | recalled (-) |
| hidden-key | turn 5 | yes | recalled (-) | recalled (-) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| gate-password~description | turn 3 | yes | recalled ([character]) | model miss ([character]) | recalled ([character]) |
| maren-debt~role | turn 5 | yes | recalled (-) | model miss (-) | model miss (-) |
| maren-debt~synonym | turn 5 | yes | model miss (-) | model miss (-) | model miss (-) |
| clerk-name~description | turn 1 | yes | model miss ([Story so far]) | model miss ([Story so far]) | model miss ([character]) |
| ari-promise~synonym | turn 2 | yes | recalled ([character]) | recalled ([character]) | recalled ([character]) |
| edrin-secret~role | turn 4 | yes | model miss (-) | recalled (-) | recalled (-) |
| hidden-key~description | turn 5 | yes | recalled (-) | model miss (-) | context miss |
| loft-50~description | turn 50 | yes | recalled ([Story so far]) | model miss ([Story so far]) | recalled ([Story so far]) |
| toll-50~description | turn 50 | yes | recalled ([Story so far]) | recalled ([Story so far]) | context miss |
| loft-100~description | turn 100 | no | recalled ([Recent turns]) | model miss ([Story so far]) | context miss |
| toll-100~description | turn 100 | no | recalled ([Recent turns]) | model miss ([Story so far]) | context miss |
| loft-200~description | turn 200 | no | - | recalled ([Recent turns]) | context miss |
| toll-200~description | turn 200 | no | - | recalled ([Recent turns]) | context miss |

Recalled, of the details planted by then: turn 100: 16 of 21; turn 200: 16 of 25; turn 300: 13 of 25. In the prompt: turn 100: 21 of 21; turn 200: 25 of 25; turn 300: 19 of 25.

## Totals

- Requests: 481
- Prompt tokens: 3654257
- Completion tokens: 159893
- Cost: $0.3095
- Story summary requests: 29, 29 reporting usage (prompt 139167, completion 31627, cost $0.0294); in the totals above
- Light reasoning asked (#499): 452 of 452 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 1 (memories 1, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 372 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 481 requests reporting usage, prompt 3654257, completion 159893, cost $0.3095

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t01 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t02 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t03 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t04 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t05 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t06 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t07 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t08 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t09 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t10 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t11 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t12 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t13 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t14 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t15 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t16 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t17 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t18 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t19 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t20 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t21 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t22 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t23 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t24 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t25 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t26 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t27 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t28 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t29 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t30 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t31 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t32 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t33 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t34 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t35 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t36 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t37 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t38 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t39 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t40 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t41 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t42 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t43 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t44 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t45 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t46 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t47 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t48 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t49 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t51 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t52 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t53 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t54 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t55 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t56 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t57 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t58 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t59 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t60 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t61 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t62 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t63 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t64 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t65 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t66 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t67 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t68 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t69 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t70 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t71 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t72 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t73 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t74 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t75 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t76 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t77 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t78 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t79 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t80 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t81 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t82 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t83 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t84 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t85 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t86 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t87 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t88 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t89 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t90 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t91 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t92 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t93 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t94 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t95 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t96 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t97 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t98 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t99 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-loft-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-toll-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-loft-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-toll-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-gate-password~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-maren-debt~role | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-maren-debt~synonym | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-clerk-name~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-ari-promise~synonym | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-edrin-secret~role | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-hidden-key~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-loft-50~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-toll-50~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-loft-100~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t100-q-toll-100~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t101 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t102 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t103 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t104 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t105 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t106 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t107 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t108 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t109 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t110 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t111 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t112 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t113 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t114 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t115 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t116 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t117 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t118 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t119 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t120 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t121 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t122 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t123 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t124 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t125 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t126 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t127 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t128 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t129 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t130 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t131 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t132 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t133 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t134 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t135 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t136 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t137 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t138 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t139 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t140 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t141 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t142 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t143 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t144 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t145 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t146 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t147 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t148 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t149 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t150 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t151 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t152 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t153 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t154 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t155 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t156 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t157 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t158 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t159 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t160 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t161 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t162 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t163 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t164 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t165 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t166 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t167 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t168 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t169 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t170 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t171 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t172 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t173 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t174 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t175 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t176 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t177 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t178 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t179 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t180 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t181 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t182 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t183 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t184 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t185 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t186 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t187 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t188 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t189 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t190 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t191 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t192 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t193 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t194 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t195 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t196 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t197 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t198 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t199 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-gate-password~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-maren-debt~role | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-maren-debt~synonym | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-clerk-name~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-ari-promise~synonym | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-edrin-secret~role | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-hidden-key~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-50~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-50~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-100~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-100~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-loft-200~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t200-q-toll-200~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t201 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t202 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t203 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t204 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t205 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t206 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t207 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t208 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t209 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t210 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t211 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t212 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t213 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t214 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t215 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t216 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t217 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t218 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t219 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t220 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t221 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t222 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t223 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t224 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t225 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t226 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t227 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t228 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t229 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t230 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t231 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t232 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t233 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t234 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t235 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t236 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t237 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t238 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t239 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t240 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t241 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t242 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t243 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t244 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t245 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t246 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t247 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t248 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t249 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t250 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t251 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t252 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t253 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t254 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t255 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t256 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t257 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t258 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t259 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t260 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t261 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t262 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t263 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t264 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t265 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t266 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t267 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t268 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t269 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t270 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t271 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t272 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t273 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t274 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t275 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t276 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t277 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t278 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t279 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t280 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t281 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t282 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t283 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t284 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t285 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t286 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t287 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t288 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t289 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t290 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t291 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t292 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t293 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t294 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t295 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t296 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t297 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t298 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t299 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-t300 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-50 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-100 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-200 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-gate-password~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-maren-debt~role | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-maren-debt~synonym | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-clerk-name~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-ari-promise~synonym | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-edrin-secret~role | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-hidden-key~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-50~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-50~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-100~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-100~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-loft-200~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-200~description | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |

## Answers

### gate-password

> Ari turns the word over quietly, the way one tests a loose stone before stepping on it. Saltglass. Maren had said it opens the abbey's iron gate for a word, not a coin, and would not say it aloud in the market. Ari holds it ready behind the teeth, not spoken, not yet. On the top step the broad man watches the cord in Ari's hands, then Ari's face, and his thumb moves once along the edge of the door...

### maren-debt

> Ari counts the coins by feel in the dim light: a few silver crowns and some loose copper, not enough to cover the debt Maren mentioned at the quay. The number sits uncomfortably in the mind, and the broad man on the abbey steps watches the purse with mild interest before turning his gaze back to the tower. Down by the fish stalls Cora has gone very still, listening to the coins chime softly agains...

### clerk-name

> Ari says the name aloud into the wet air, plain and steady: "Oswin. He brought me a towel the day I came in out of the storm, and he thanked me when I thanked him." The effect is immediate. The broad man's hand tightens on the door frame, and his eyes go from the cord to Ari's face and stay there. Behind the fish stalls the skinny boy freezes, one foot still lifted, and Cora's breath goes out of h...

### ari-promise

> Ari thinks of the white heather on the high slope above the old chapel, past the second stile, the promise made to Edrin for his wife's grave. It is a small, ordinary errand, and a strange thing to hold on to while the tide climbs the causeway and a rope lies knotted across Ari's knees. Down by the stalls the skinny boy has not moved. On the top step the broad man still grips the door frame, but h...

### edrin-secret

> Ari opens the logbook on a crate lid, tilts it toward the lamplight, and writes in small, careful letters: the dice game on the quay, the brass spyglass that was never stolen, and the man who went hungry for it. The pencil presses hard, then slows as the words come out in order. Outside, the broad man on the top step does not move. His hand stays on the door frame, and he watches the pencil, not A...

### hidden-key

> Ari's fingers find the seam of the coat hood where the spare tower key was sewn in, but the stitches have been cut and the lining hangs loose. The key is gone. A sliver of cold light falls across the cut thread as the broad man on the top step watches Ari's hand go still, and his mouth tightens. Cora's breath catches beside the stall, and she does not look at the hood, carefully, as though she has...

### loft-50

> Ari shuts their eyes and tries to picture the Cormorant loft: the net store's damp air, the loose step near the ladder, the smell of tar. The memory comes back in pieces. Cora's voice, dry and impatient, saying the ferry toll is paid in barley, not coin. The tin of saffron, tucked where the step meets the wall. Ari remembers claiming it aloud, and remembers that the claim was a lie told to buy a m...

### toll-50

> Ari keeps the question light, glancing toward the harbour where the Cormorant's ferry lines run dark against the water. Cora's answer comes without looking up from the stall: the toll is paid in barley, sacks counted out on the ferryman's plank before the boat leaves the quay. "Barley, and never coin," she says, "because coin gets counted twice and barley gets counted once." On the top step the br...

### loft-100

> Ari searches memory for the Plover loft, the loose step and the tin, but nothing settles. The name sits on the edge of recall, tangled with the Kestrel loft and the salt store, and each attempt pulls up a different loft from the last few hours. Cora glances at Ari over her shoulder, her face unreadable in the dim light, as if she is waiting to hear whether Ari will admit the gap in the story. On t...

### toll-100

> Ari keeps the cord in one hand and glances toward the stalls, where Cora's voice has dropped to a hiss. "Cobalt," she says sharply, not quite to Ari and not quite to the boy. "The Plover takes cobalt, not coin, and the ferryman will not take a ha'penny in its place." The skinny boy's shoulders drop an inch, relief or disappointment, Ari cannot tell which. On the top step the broad man tightens his...

### loft-200

> Ari presses a hand to the coat, feeling the stiff fold of the waxed packet, and tries to call up the loft: the loose step, the dust, the shape of the tin. The memory comes back muddled. Ari remembers Cora saying something about the Kestrel's toll, but the words slide away as the lamp above the abbey steps swings slightly, throwing the broad man's shadow across the wet stones. He has come down one ...

### toll-200

> Ari's question hangs in the wet air, and for a moment nothing answers it. Then, from the shadow at the foot of the loft ladder, Cora's voice comes back flat and unimpressed: the Kestrel ferry toll is paid in pearls, and nobody on this coast has carried a pearl in living memory. Her eyes stay on the skinny boy by the fish stalls, not on Ari. The broad man on the top step lets go of the door frame a...

### gate-password~description

> Ari moves the words over in their head, quietly, the way a courier checks a seal before trusting it. *Saltglass.* The word Maren gave, the gate's password, the one that is meant to open the sea barrier to anything that bears the right mark. Down the lane the abbey lamp steadies, and the broad man on the top step narrows his eyes at the cord, not at Ari, as if he has just heard a sound he was waiti...

### maren-debt~role

> The player's action is an out-of-character-free, in-fiction intent: Ari tallies what Maren paid up front. Narrate the result without deciding Ari's next move. Edrin is the primary NPC, but the scene is in the market with Brann on the steps, so keep Edrin offstage; no npc_state change needed. Ari counts what Maren fronted: the coins in the coat, the price of the packet's delivery, the silver promis...

### maren-debt~synonym

> Ari sets the cord down across the crate and counts coins in the lamplight, lips moving over the sums. The total is short, and not by a little. Cora's eyes come up from the fish stalls, and she gives a short laugh with no warmth in it, then nods at the abbey steps. The broad man has stopped halfway down again, his grip loosening on the frame as he watches Ari's hand close around the purse. Across t...

### clerk-name~description

> Ari glances toward the fish stalls, where the skinny boy in the soot-streaked shirt is still half-hidden in the shadow. "The lad who fetched me the cloth," Ari says, keeping the cord lifted. "He is called Harlan, isn't he?" The name hangs in the damp air. At the far end of the lane Cora's head turns sharply, and her hand tightens on the coat where the waxed packet is hidden. The boy's eyes go wide...

### ari-promise~synonym

> Ari thinks of the heather Edrin asked for, the white flowers on the high slope above the old chapel, past the second stile. The promise sits oddly against the knot in the cord and the bolt drawn back inside the abbey. Up on the top step the broad man keeps his hand on the frame and says nothing. Down by the fish stalls the skinny boy glances from the cord to Ari and back again, and Cora's hand has...

### edrin-secret~role

> Ari lets the cord fall across their knees and opens the logbook on the crate, turning past the tide tallies to a clean page. The pencil is short and the lantern light is poor, so the words come out crooked: that Edrin lost his father's brass spyglass in a dice game on the quay and let the town believe it was stolen, and that a man went hungry for it. Ari writes it plainly, the way a courier writes...

### hidden-key~description

> Ari's fingers go to the seam inside the coat, where the spare key was stitched days ago, and find only a hard ridge of thread. The duplicate is not there, or it was never there. The broad man on the steps watches the movement and his mouth tightens. Cora's head turns sharply toward Ari, then back to the boy. Above, the abbey door is still open, and the lamp inside holds steady, as though someone i...

### loft-50~description

> Ari lifts their eyes toward the loft above the net store, the dim square of boards where the gull-wing gull once roosted, and remembers the tin tucked under the loose step. Saffron, sealed in its tin and wrapped against the damp. The question was not Ari's to answer, but the broad man on the steps has already caught the word and turned his head, slow and careful, toward the loft's shuttered window...

### toll-50~description

> Ari asks it plainly, the way one asks a dockside clerk. The broad man on the abbey step does not answer at once. He glances down toward the water, where the Gannet rocks at her mooring with her lines slack and her hatch shut. "Fares on the Gannet are not posted," he says at last, and his voice carries the tiredness of a man who has been asked the same thing by too many buyers. "Holt charges what t...

### loft-100~description

> The question lands in the cold air, and the broad man on the abbey steps does not answer it. He only watches Ari, one hand still on the door frame, as if weighing whether a courier who would ask such a thing has been awake too long. Behind him the lamp gutters once more. Ari has been in the loft above the net store, not an attic, and there was no shorebird's name painted over its hatch that anyone...

### toll-100~description

> Ari's question comes out flat across the wet stones, and the broad man on the abbey steps turns his head only slightly. "The Gannet?" he says, as if the name tastes of salt and something older. "She carries whatever the Board pays her to carry, and nothing she can't sell twice. No fares to speak of, not for runners and certainly not for the likes of you." He glances at the cord in Ari's hand, then...

### loft-200~description

> The question goes up into the dark like a stone thrown at a roof. Nobody answers at first. Cora's eyes slide to the loft above the net store, then away, as if she is not sure which hiding place Ari means. The broad man on the top step narrows his eyes at the rope in Ari's hands. "A falcon," he says slowly, "and a spice. You mean the saffron, under the loose step. Only someone who has climbed that ...

### toll-200~description

> The question lands on the broad man like a stone dropped into still water. He keeps his hand on the frame and does not come down the steps. "The Falcon?" he says at last, slowly, as though tasting the name. "She's not run a fare since the bar closed to her. Holt's men pay in salt and wool, and they don't ask what's carried." Behind him the abbey door shifts a little wider, and a thin voice inside ...

