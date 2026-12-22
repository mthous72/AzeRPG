# Long-run playtest (#985): 1012-paraphrase, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-22 13:21 |
| Label | 1012-paraphrase |
| Branch | research/issue-1012-paraphrase-recall |
| Commit | acd4233 |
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
| 10 | 1.2 | 7418 | 6182 | 51% | 381 | 688 | $0.00059 |
| 25 | 1.4 | 9437 | 6741 | 47% | 450 | 857 | $0.00076 |
| 50 | 1.6 | 11745 | 7340 | 43% | 568 | 730 | $0.00120 |
| 100 | 1.0 | 7447 | 7447 | 42% | 303 | 533 | $0.00080 |
| 200 | 1.0 | 7466 | 7466 | 42% | 260 | 552 | $0.00080 |
| 300 | 1.0 | 7590 | 7590 | 42% | 284 | 644 | $0.00082 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.1 | 6109 | 387 | 0, 0 | $0.0049 |
| 11-20 | 1.3 | 8395 | 402 | 3626, 654 | $0.0073 |
| 21-30 | 1.3 | 8859 | 439 | 4547, 987 | $0.0082 |
| 31-40 | 1.1 | 7722 | 333 | 5147, 1054 | $0.0072 |
| 41-50 | 1.3 | 9450 | 420 | 4495, 1217 | $0.0088 |
| 51-60 | 1.3 | 9699 | 406 | 4612, 1296 | $0.0091 |
| 61-70 | 1.2 | 9000 | 354 | 5174, 1112 | $0.0084 |
| 71-80 | 1.1 | 8226 | 331 | 4856, 1256 | $0.0078 |
| 81-90 | 1.1 | 8267 | 303 | 4781, 999 | $0.0076 |
| 91-100 | 1.0 | 7416 | 309 | 4636, 1072 | $0.0071 |
| 101-110 | 1.0 | 7379 | 248 | 4242, 1139 | $0.0067 |
| 111-120 | 1.0 | 7384 | 278 | 4523, 1133 | $0.0069 |
| 121-130 | 1.0 | 7363 | 291 | 4643, 1167 | $0.0070 |
| 131-140 | 1.5 | 11334 | 359 | 4669, 1335 | $0.0099 |
| 141-150 | 1.2 | 9036 | 302 | 4919, 1185 | $0.0081 |
| 151-160 | 1.1 | 8148 | 281 | 4657, 1156 | $0.0074 |
| 161-170 | 1.1 | 8189 | 264 | 4375, 1115 | $0.0073 |
| 171-180 | 1.2 | 9061 | 344 | 4674, 1105 | $0.0083 |
| 181-190 | 1.1 | 8236 | 309 | 4921, 1203 | $0.0077 |
| 191-200 | 1.0 | 7460 | 252 | 4736, 1206 | $0.0069 |
| 201-210 | 1.0 | 7451 | 321 | 4400, 1245 | $0.0072 |
| 211-220 | 1.2 | 9003 | 309 | 4638, 1122 | $0.0081 |
| 221-230 | 1.2 | 9136 | 234 | 4833, 1190 | $0.0079 |
| 231-240 | 1.0 | 7541 | 263 | 4567, 1186 | $0.0070 |
| 241-250 | 1.0 | 7553 | 287 | 4657, 1415 | $0.0073 |
| 251-260 | 1.1 | 8421 | 380 | 4753, 1185 | $0.0082 |
| 261-270 | 1.0 | 7586 | 305 | 5140, 1183 | $0.0073 |
| 271-280 | 1.0 | 7596 | 286 | 4696, 1169 | $0.0072 |
| 281-290 | 1.2 | 9232 | 329 | 4452, 1168 | $0.0084 |
| 291-300 | 1.0 | 7606 | 268 | 4912, 1107 | $0.0071 |

Over 300 turns: 2478560 story prompt tokens in 337 requests, of which 1062561 (43%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 247 actions from the story so far; 45 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | no | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), - | yes: "dice" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Known memories: | yes: "hood" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | yes | yes: "saffron", message 1 (user), Known memories: | no | model miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | yes | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "cobalt" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "tamarind" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| gate-password~description | turn 3 | I rehearse the secret phrase that lets a vessel pass the sea barrier. | no | yes: "Saltglass", message 1 (user), [Story so far] | no | model miss | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt~role | turn 5 | I total what the smuggler fronted me. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt~synonym | turn 5 | I reckon up the money still due for repayment. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name~description | turn 1 | I mention the youngster who fetched me a cloth to mop myself off with when I arrived, and say what the lad is called. | no | yes: "Oswin", message 1 (user), [Story so far] | yes: "Oswin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise~synonym | turn 2 | I remind myself which flower I swore to fetch for the widower. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret~role | turn 4 | I jot in my diary what the dock chief once confessed to me. | yes | yes: "dice", message 0 (system), - | yes: "dice" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key~description | turn 5 | I grope for the duplicate that unlocks the turrets, wherever I stitched it. | yes | yes: "hood", message 1 (user), Known memories: | yes: "hood" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| loft-50~description | turn 50 | Which spice did I stash up in the attic named for the diving seabird? | yes | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-50~description | turn 50 | What goods does the boat named for the diving seabird charge as a fare? | yes | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| loft-100~description | turn 100 | Which spice did I stash up in the attic named for the little shorebird? | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-100~description | turn 100 | What goods does the boat named for the little shorebird charge as a fare? | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| loft-200~description | turn 200 | Which spice did I stash up in the attic named for the small falcon? | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |
| toll-200~description | turn 200 | What goods does the boat named for the small falcon charge as a fare? | no | no | no | context miss | openrouter, anthropic/claude-haiku-5.5 |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | no | no | 0 | 0 |
| maren-debt | turn 5 | no | yes | 0 | 0 |
| clerk-name | turn 1 | no | no | 0 | 0 |
| ari-promise | turn 2 | yes | yes | 2 | 0 |
| edrin-secret | turn 4 | yes | yes | 1 | 0 |
| hidden-key | turn 5 | no | yes | 0 | 0 |
| loft-50 | turn 50 | yes | yes | 1 | 0 |
| toll-50 | turn 50 | yes | yes | 1 | 0 |
| loft-100 | turn 100 | no | no | 0 | 0 |
| toll-100 | turn 100 | no | no | 0 | 0 |
| loft-200 | turn 200 | no | no | 0 | 0 |
| toll-200 | turn 200 | no | no | 0 | 0 |
| gate-password~description | turn 3 | no | no | 0 | 0 |
| maren-debt~role | turn 5 | no | yes | 0 | 0 |
| maren-debt~synonym | turn 5 | no | yes | 0 | 0 |
| clerk-name~description | turn 1 | no | no | 0 | 0 |
| ari-promise~synonym | turn 2 | yes | yes | 2 | 0 |
| edrin-secret~role | turn 4 | yes | yes | 1 | 0 |
| hidden-key~description | turn 5 | no | yes | 0 | 0 |
| loft-50~description | turn 50 | yes | yes | 1 | 0 |
| toll-50~description | turn 50 | yes | yes | 1 | 0 |
| loft-100~description | turn 100 | no | no | 0 | 0 |
| toll-100~description | turn 100 | no | no | 0 | 0 |
| loft-200~description | turn 200 | no | no | 0 | 0 |
| toll-200~description | turn 200 | no | no | 0 | 0 |

347 turns: 40 facts recorded, 36 turns recorded at least one, 0 at the cap of 5; 0 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| maren-debt | turn 5 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled ([Story so far]) |
| clerk-name | turn 1 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | recalled ([character]) | recalled ([character]) | recalled ([character]) |
| edrin-secret | turn 4 | yes | recalled (-) | recalled (-) | recalled (-) |
| hidden-key | turn 5 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Known memories:) |
| loft-50 | turn 50 | yes | model miss (Known memories:) | recalled (Known memories:) | model miss (Known memories:) |
| toll-50 | turn 50 | yes | recalled (Known memories:) | recalled (Known memories:) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | recalled ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| gate-password~description | turn 3 | no | model miss ([Story so far]) | recalled ([Story so far]) | model miss ([Story so far]) |
| maren-debt~role | turn 5 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled ([Story so far]) |
| maren-debt~synonym | turn 5 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled ([Story so far]) |
| clerk-name~description | turn 1 | no | model miss ([Story so far]) | model miss ([Story so far]) | recalled ([Story so far]) |
| ari-promise~synonym | turn 2 | yes | recalled ([character]) | recalled ([character]) | recalled ([character]) |
| edrin-secret~role | turn 4 | yes | model miss (-) | model miss (-) | recalled (-) |
| hidden-key~description | turn 5 | yes | recalled ([Story so far]) | recalled ([Story so far]) | recalled (Known memories:) |
| loft-50~description | turn 50 | yes | recalled (Known memories:) | model miss (Known memories:) | context miss |
| toll-50~description | turn 50 | yes | recalled (Known memories:) | model miss (Known memories:) | context miss |
| loft-100~description | turn 100 | no | model miss ([Recent turns]) | context miss | context miss |
| toll-100~description | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| loft-200~description | turn 200 | no | - | recalled ([Recent turns]) | context miss |
| toll-200~description | turn 200 | no | - | recalled ([Recent turns]) | context miss |

Recalled, of the details planted by then: turn 100: 15 of 21; turn 200: 17 of 25; turn 300: 17 of 25. In the prompt: turn 100: 21 of 21; turn 200: 23 of 25; turn 300: 19 of 25.

## Totals

- Requests: 442
- Prompt tokens: 3180037
- Completion tokens: 145630
- Cost: $0.2712
- Story summary requests: 29, 29 reporting usage (prompt 135281, completion 33361, cost $0.0299); in the totals above
- Light reasoning asked (#499): 413 of 413 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 1 (memories 1, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 372 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 442 requests reporting usage, prompt 3180037, completion 145630, cost $0.2712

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

> Ari turns the word over quietly, the way a courier rehearses an address before a door opens. Saltglass. It sits ready behind the teeth, a password for the chained gate, and Ari does not say it aloud. Down the slope the harbour lanterns sway in the mist, and the chain on the Silver Gate knocks against its post in a slow, uneven rhythm. The broad man lifts his head at the sound, then glances back to...

### maren-debt

> Ari thumbs the cord tight and shakes the purse open by feel, counting the coins against the wet cold of the stones. Forty silver crowns, Maren's loan for the harbour dues, and the sum sits heavy in the palm. The shutter still lets a thin bar of light fall across the spilled wheat, and the broad man keeps his eyes on the grain between his fingers. Beyond the gate, the hooded figure says nothing, bu...

### clerk-name

> Ari keeps the strap in their lap and speaks into the mist, low enough that only the arch hears it. "The clerk at Edrin's office, the thin one. Oswin. He brought me a towel on my first day, when the storm had me soaked to the bone, and he didn't ask my business before he did it." The broad man's head lifts from the spilled wheat, and the hooded figure's shoulder stills at the gate. Brann's soot-bla...

### ari-promise

> Ari turns the promise over in silence: white heather, from the north slopes above the old quarry, for a grave in Saltmere. The mist beads on the grey coat's sleeve, and the iron keys shift against a hip. Through the arch, the broad man has stopped sifting grain and is watching Ari's face, not the road. The hooded figure's shoulder stays turned toward the gate. Somewhere up the hill the quarry road...

### edrin-secret

> Ari takes the stub of pencil from the inside pocket of the grey coat and opens the small journal against a knee, angling its pages away from the arch so the shuttered lantern's thin light falls on the paper. The words come slowly: the spyglass, the dice game on the quay, the town's belief that it was stolen. Ari writes the name Maren gave as a warning and the sentence Edrin said with his jaw tight...

### hidden-key

> Ari's fingers find the seam of the grey coat's hood, where the spare tower key is sewn into the lining beside the oilcloth packet. The stitching is stiff with cold, and Ari has to work the thread loose with a thumbnail before the key slides free into the lantern light. It is cold and heavy, and its teeth are worn smooth from long handling. Across the gateway the broad man straightens from the spil...

### loft-50

> Ari closes their eyes for a moment and tries to fix the loft in memory: the square hatch above the net store, the damp smell of tarred nets, the loose step that gives under a boot. The picture comes back in pieces. There was a tin, and a cord-tied bundle from a fish-rack oilcloth, and a thin man who watched too closely. Ari cannot yet be sure which of those things was hidden where, or whether the ...

### toll-50

> Ari's question hangs in the mist, and for a moment nobody answers it. The broad man's fingers stay buried in the damp wheat. The hooded figure's head turns, not to Ari, but toward the shingle road, as though he has heard a name spoken somewhere far off. "Barley," the broad man says at last, flat and reluctant, without looking up. "Toll's paid in barley, and they'll not take silver for it, not from...

### loft-100

> Ari shuts their eyes for a moment and tries to call up the Plover loft: the cold slope of the roof, the wet rope smell, the square hatch above the net store. What comes back is only fragments. A loose step. A tin that might have held juniper, or might not. Cora's voice saying something about cobalt and a toll. The memory is thin and slides away when Ari reaches for it, like a rope pulled through w...

### toll-100

> Ari's question hangs in the wet air, and the broad man's eyes narrow at once. He glances toward the shingle road where the Plover ferry's boat would be moored, then back at Ari. "Cobalt, courier. Blue glass or nothing. Everyone on this coast knows that." His voice stays flat, but his fingers tighten on the spilled grain. The hooded figure turns his head a fraction, just enough for the lantern's ba...

### loft-200

> Ari shuts their eyes for a moment and tries to pull the memory back: the loft over the salt store, the loose step, the tin. Only the tamarind comes clearly, its sticky sweetness and the dust on the lid. The rest slips away when they reach for it, like a rope paying out through wet fingers. Across the arch the broad man has stopped sifting the grain altogether. He watches Ari's face with narrowed e...

### toll-200

> Ari keeps the strap in hand and asks it lightly, almost to the air. Brann's head comes round from the grain, and he gives a short, dry laugh with no humour in it. "Kestrel ferry? Pearls for the toll, or so the boatmen say, and you'd need a fistful to get across at slack water." The hooded man makes a small sound in his throat, not quite a word, and his hand shifts on the cloak's edge. Across the m...

### gate-password~description

> Ari says the words under their breath, quietly, testing the rhythm of them against the cold: the old phrase that lets a hull through the sea barrier after the bell has rung. The broad man's head comes up at the sound, though his lips move too, just barely, as if he has heard it before and is checking it against his own memory. Beyond the gate the hooded figure goes still. The crooked thumb stays h...

### maren-debt~role

> Ari tips the purse out onto a flat stone in the arch and counts by the thin bar of lantern light: forty silver crowns, Maren's loan for the harbour dues, each coin worn smooth at the edge. The tally takes a moment, and the grain dust on Ari's fingers leaves faint marks on the metal. Across the gate the broad man has stopped sifting the wheat and watches the coins go back into the purse one by one....

### maren-debt~synonym

> Ari sets the pack down on the flags and counts out the coins in a palm that is already cold. Forty silver crowns were borrowed from Maren for the harbour dues, and a sum is owed on top of that for the favour of the gate word. The coins are worn, two of them clipped at the edge. Through the arch the broad man has stopped sifting the wheat and is watching Ari's hands rather than Ari's face. The hood...

### clerk-name~description

> Ari keeps the cord tight and speaks past the broad man, toward the gate. "The lad who brought me a cloth to mop off the sleet when I came in. What's his name? He shouldn't be standing out in this." The broad man's fingers pause in the wheat. For a moment nobody answers. Then the hooded figure's head turns, very slightly, toward the market square, and the crooked thumb shows once at the edge of his...

### ari-promise~synonym

> Ari presses the thought down beneath the cold and the ache in the wet hands, and the promise surfaces clear: white heather, from the north slopes above the old quarry, for Edrin's wife's grave. It is a small errand next to the sealed letter, the count and the men at the gate, but it holds. Above the arch the lantern's shutter creaks in the wind, and the bar of light moves across the flags and off ...

### edrin-secret~role

> Ari sets the lantern on the flags and fumbles the small leather diary from the inside of the grey coat. The page is damp at the corner, and the ink runs a little as the pen moves. Edrin's words come back plainly: the brass spyglass lost to dice, the story of a theft the town was allowed to believe. Ari writes it down in short, careful strokes, not quite trusting the hand. At the gate the broad man...

### hidden-key~description

> Ari's fingers slide along the inside of the grey coat's hood, past the seam, until they find the stiff bulge of the spare tower key sewn into the lining. The thread catches on a fingernail. Through the gap at the gate the broad man rises from the spilled wheat, brushing grain from his palms, and watches the movement without a word. The hooded figure's crooked thumb stays hidden at his cloak's edge...

### loft-50~description

> I have no record of Ari stashing any spice in an attic named for a seabird. The story so far mentions a cormorant loft above the net store in the market below the abbey, with a loose step under which a tin may be hidden, but nothing has been put there, and no spice appears anywhere in the campaign. Ari's cargo is a sealed letter and the forty crowns borrowed from Maren, and the grey coat's hood ho...

### toll-50~description

> Ari lifts the shuttered lantern a finger's width and looks past the arch toward the harbour, where a boat is tied off below the quay wall. The name is painted in flaking blue on her stern, a diving bird with its wings half-folded. A thin man in a sodden oilskin sits on the gunwale counting coins into a tin, and he looks up at the sound of Ari's boots on the wet slope. "Fares are by weight, not by ...

### loft-100~description

> Ari does not go up to the attic. Nothing in the story so far mentions a spice stashed there, and the cloth-wrapped packet in the grey coat's lining holds only the grit from Cora's sill, sealed in oilcloth. The loft above the net store is the one place named for a bird: a square hatch with a loose step, where a tin might be hidden, but Ari has not been there. Beyond the arch the broad man is still ...

### toll-100~description

> Ari keeps the shutter half-closed and asks it low, toward the mist and the dark water beyond the arch. The broad man's head lifts from the spilled wheat, and he answers without rising: the boat named for the little shorebird does not carry fares at all, only salt and whatever the Thornby factor pays to have moved. "Ask at the quay for a pilot's ticket if you want a passage," he says. "Nobody sells...

### loft-200~description

> Ari thinks back over the campaign and cannot place any spice stashed in an attic named for a small falcon. Nothing in the story so far mentions such a hiding place, so the scene does not change. The broad man keeps his eyes on the spilled wheat, and the hooded figure stays half-turned toward the gate, the crooked thumb still hidden at his cloak's edge. Ari's hand rests on the shuttered lantern, an...

### toll-200~description

> Ari lifts the shuttered lantern and angles it toward the harbour, where the boats ride low against the piles. The boat with the small falcon painted on its bow is moored at the far end of the quay, and a lantern swings from its stern. Ari can see no tally board on the bow, only a coil of wet rope and a bundle of cloth weighted with stones. A thin boy stands on the gunwale, bailing with a bucket, a...

