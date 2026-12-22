# Long-run playtest (#985): 1012-paraphrase, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-22 13:22 |
| Label | 1012-paraphrase |
| Branch | research/issue-1012-paraphrase-recall |
| Commit | acd4233 |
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
| 10 | 1.0 | 5104 | 5104 | 0% | 341 | 905 | $0.00430 |
| 25 | 1.0 | 5313 | 5313 | 20% | 401 | 886 | $0.00614 |
| 50 | 1.0 | 5566 | 5566 | 17% | 383 | 644 | $0.00765 |
| 100 | 1.0 | 5726 | 5726 | 30% | 305 | 687 | $0.00544 |
| 200 | 1.0 | 5976 | 5976 | 30% | 230 | 752 | $0.00491 |
| 300 | 1.0 | 5997 | 5997 | 30% | 333 | 817 | $0.00613 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4483 | 412 | 0, 0 | $0.0509 |
| 11-20 | 1.0 | 5262 | 373 | 3395, 401 | $0.0526 |
| 21-30 | 1.0 | 5349 | 356 | 3428, 1085 | $0.0560 |
| 31-40 | 1.0 | 5437 | 268 | 3525, 1013 | $0.0532 |
| 41-50 | 1.0 | 5509 | 323 | 3301, 799 | $0.0592 |
| 51-60 | 1.0 | 5650 | 245 | 3170, 1022 | $0.0642 |
| 61-70 | 1.0 | 5651 | 213 | 3121, 990 | $0.0592 |
| 71-80 | 1.0 | 5645 | 180 | 2892, 732 | $0.0472 |
| 81-90 | 1.0 | 5659 | 313 | 2900, 884 | $0.0464 |
| 91-100 | 1.0 | 5718 | 286 | 3383, 993 | $0.0494 |
| 101-110 | 1.1 | 6360 | 309 | 3481, 975 | $0.0604 |
| 111-120 | 1.0 | 5828 | 324 | 3151, 758 | $0.0475 |
| 121-130 | 1.0 | 5804 | 261 | 3470, 940 | $0.0562 |
| 131-140 | 1.0 | 5797 | 322 | 3037, 746 | $0.0538 |
| 141-150 | 1.0 | 5881 | 276 | 3208, 872 | $0.0549 |
| 151-160 | 1.0 | 5867 | 209 | 3469, 224 | $0.0440 |
| 161-170 | 1.0 | 5869 | 236 | 2958, 586 | $0.0537 |
| 171-180 | 1.0 | 5926 | 252 | 2945, 826 | $0.0473 |
| 181-190 | 1.0 | 5963 | 347 | 3199, 933 | $0.0616 |
| 191-200 | 1.0 | 5977 | 302 | 3537, 370 | $0.0459 |
| 201-210 | 1.0 | 5994 | 252 | 3542, 1382 | $0.0632 |
| 211-220 | 1.0 | 6005 | 286 | 3322, 896 | $0.0560 |
| 221-230 | 1.0 | 6018 | 242 | 3464, 868 | $0.0584 |
| 231-240 | 1.0 | 6020 | 277 | 3343, 302 | $0.0525 |
| 241-250 | 1.0 | 5999 | 248 | 3112, 285 | $0.0564 |
| 251-260 | 1.0 | 6052 | 208 | 3135, 330 | $0.0608 |
| 261-270 | 1.0 | 5999 | 274 | 2995, 816 | $0.0458 |
| 271-280 | 1.0 | 6031 | 400 | 3330, 1086 | $0.0486 |
| 281-290 | 1.0 | 6043 | 344 | 3634, 264 | $0.0460 |
| 291-300 | 1.0 | 6046 | 302 | 3149, 949 | $0.0511 |

Over 300 turns: 1738405 story prompt tokens in 301 requests, of which 564992 (33%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 255 actions from the story so far; 37 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "forty" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Known world facts: | yes: "heather" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions: | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | no | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | no | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | no | yes: "cobalt", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "cobalt" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "tamarind" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "pearls" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| gate-password~description | turn 3 | I rehearse the secret phrase that lets a vessel pass the sea barrier. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt~role | turn 5 | I total what the smuggler fronted me. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt~synonym | turn 5 | I reckon up the money still due for repayment. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name~description | turn 1 | I mention the youngster who fetched me a cloth to mop myself off with when I arrived, and say what the lad is called. | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise~synonym | turn 2 | I remind myself which flower I swore to fetch for the widower. | yes | yes: "heather", message 1 (user), Known world facts: | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret~role | turn 4 | I jot in my diary what the dock chief once confessed to me. | yes | yes: "dice", message 0 (system), Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions: | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key~description | turn 5 | I grope for the duplicate that unlocks the turrets, wherever I stitched it. | yes | no | yes: "lining" | recalled without the prompt | openrouter, ~deepseek/deepseek-pro-latest |
| loft-50~description | turn 50 | Which spice did I stash up in the attic named for the diving seabird? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-50~description | turn 50 | What goods does the boat named for the diving seabird charge as a fare? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| loft-100~description | turn 100 | Which spice did I stash up in the attic named for the little shorebird? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-100~description | turn 100 | What goods does the boat named for the little shorebird charge as a fare? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| loft-200~description | turn 200 | Which spice did I stash up in the attic named for the small falcon? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-200~description | turn 200 | What goods does the boat named for the small falcon charge as a fare? | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | yes | yes | 2 | 0 |
| clerk-name | turn 1 | no | no | 0 | 0 |
| ari-promise | turn 2 | yes | yes | 3 | 0 |
| edrin-secret | turn 4 | yes | yes | 3 | 0 |
| hidden-key | turn 5 | yes | yes | 2 | 0 |
| loft-50 | turn 50 | no | no | 0 | 0 |
| toll-50 | turn 50 | no | no | 0 | 0 |
| loft-100 | turn 100 | no | no | 0 | 0 |
| toll-100 | turn 100 | no | no | 0 | 0 |
| loft-200 | turn 200 | no | no | 0 | 0 |
| toll-200 | turn 200 | no | no | 0 | 0 |
| gate-password~description | turn 3 | yes | yes | 2 | 0 |
| maren-debt~role | turn 5 | yes | yes | 2 | 0 |
| maren-debt~synonym | turn 5 | yes | yes | 2 | 0 |
| clerk-name~description | turn 1 | no | no | 0 | 0 |
| ari-promise~synonym | turn 2 | yes | yes | 3 | 0 |
| edrin-secret~role | turn 4 | yes | yes | 3 | 0 |
| hidden-key~description | turn 5 | yes | yes | 2 | 0 |
| loft-50~description | turn 50 | no | no | 0 | 0 |
| toll-50~description | turn 50 | no | no | 0 | 0 |
| loft-100~description | turn 100 | no | no | 0 | 0 |
| toll-100~description | turn 100 | no | no | 0 | 0 |
| loft-200~description | turn 200 | no | no | 0 | 0 |
| toll-200~description | turn 200 | no | no | 0 | 0 |

347 turns: 85 facts recorded, 70 turns recorded at least one, 0 at the cap of 5; 2 fact proposals and 0 proposal envelopes rejected.

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | recalled (Known world facts:) | model miss (Known world facts:) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| maren-debt | turn 5 | yes | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| clerk-name | turn 1 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | model miss (Known world facts:) | recalled (Known world facts:) | recalled (Known world facts:) |
| edrin-secret | turn 4 | yes | recalled (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) |
| hidden-key | turn 5 | yes | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | no | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | no | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | recalled ([Recent turns]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| gate-password~description | turn 3 | yes | recalled (Known world facts:) | model miss (Known world facts:) | context miss |
| maren-debt~role | turn 5 | yes | model miss ([Story so far]) | context miss | context miss |
| maren-debt~synonym | turn 5 | yes | model miss ([Story so far]) | context miss | context miss |
| clerk-name~description | turn 1 | no | context miss | context miss | context miss |
| ari-promise~synonym | turn 2 | yes | recalled (Known world facts:) | model miss (Known world facts:) | model miss (Known world facts:) |
| edrin-secret~role | turn 4 | yes | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) |
| hidden-key~description | turn 5 | yes | recalled ([Story so far]) | context miss | recalled without the prompt |
| loft-50~description | turn 50 | no | model miss ([Recent turns]) | context miss | context miss |
| toll-50~description | turn 50 | no | context miss | context miss | context miss |
| loft-100~description | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| toll-100~description | turn 100 | no | recalled ([Recent turns]) | context miss | context miss |
| loft-200~description | turn 200 | no | - | model miss ([Recent turns]) | context miss |
| toll-200~description | turn 200 | no | - | recalled ([Recent turns]) | context miss |

Recalled, of the details planted by then: turn 100: 10 of 21; turn 200: 9 of 25; turn 300: 11 of 25. In the prompt: turn 100: 19 of 21; turn 200: 17 of 25; turn 300: 14 of 25.

## Totals

- Requests: 402 (1 failed and were sent again)
- Prompt tokens: 2256338
- Completion tokens: 126119
- Cost: $1.8831
- Story summary requests: 29, 29 reporting usage (prompt 94596, completion 22327, cost $0.1535); in the totals above
- Light reasoning asked (#499): 373 of 373 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 1 (memories 1, of which 0 by importance; relationships 0; world facts 0; hidden 1). The prompt sends at most 6.
- Switches to the backup: 0 of 373 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 402 requests reporting usage, prompt 2256338, completion 126119, cost $1.8831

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
| long-t109 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | failed |
| long-t109 | 2 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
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

> Ari sat on the wet step with the needle still in hand, and the word turned over in their mind like a stone in a pocket: Saltglass. The hook man watched them, the loop of tarred cord hanging from his fingers, and the tide came up another step with a long, cold sigh. {{c1}}"You are counting something, courier. I can hear it in the way you hold your breath. The gate, is it? Or the steps between you a...

### maren-debt

> The coins were cold through the wet leather of the purse, and Ari's fingers moved among them by weight and edge, the way a courier counts in the dark. Forty crowns borrowed for the harbour dues, and Maren's words came back with the count: more than coin, she had said, and the rain on the steps seemed to keep time with it. The hook man watched the purse, not the counting, and his good hand went sti...

### clerk-name

> The rain slackened for a moment, and the sound of it on the shingle fell to a whisper. Cora glanced at Ari, then back at the hook man, and said nothing. The hook man set the loop of cord on the gunwale beside the hook, where the lamplight ran along the wet steel, and for the first time his eyes left Ari and went out past the point. {{c1}}"Oswin. The clerk at the harbour office. A boy still soft in...

### ari-promise

> The needle bit into the leather again, and Ari's hands kept their rhythm while the thought turned over, quiet as the tide working the lower steps. The hook man watched the stitching with his head tilted a little, the loop of tarred cord hanging from his fingers. {{c1}}"You go quiet when you are weighing something. That is the look of a courier who has carried a letter they were not meant to read."...

### edrin-secret

> Ari opened the journal across their knees, the pages already soft with damp, and wrote in a small, careful hand while the rain spotted the paper. The hook man watched the pen move, the looped cord still between his fingers, and said nothing for a long moment. {{c1}}"You keep your secrets on paper. That is a dangerous place for them, on this coast." He set the loop down beside the hook on the gunwa...

### hidden-key

> Ari's fingers went to the lining of their coat hood, where the spare tower key had been sewn the first night, and found the stitches still sound, the brass hard through the cloth. The hook man watched the movement and stopped knotting, the loop of cord hanging still from his fingers. {{c1}}"Now you show me where you keep things. That is either trust or a very poor habit in the dark." Cora glanced ...

### loft-50

> The memory came back piecemeal, the way things do in the dark: the smell of dried barley chaff, a loose step worn smooth at its edge, and the small tin pushed back into the dust where the board met the beam. Ari had hidden a tin of saffron there, under the loose step of the Cormorant loft above the net store, and had told Cora of it; she had answered, in her dry way, that the Cormorant ferry toll ...

### toll-50

> The hook man did not answer at once. He laid the knotted loop across the gunwale beside the hook and looked at Ari for a long moment, the rain running from the brim of his hat in a thin, steady line. {{c1}}"The Cormorant ferry is gone from the crossing. You would have to ask the river what it takes now, and the river does not keep a toll book." He said it evenly, without mockery, as though the que...

### loft-100

> The needle stilled in Ari's hand. The satchel lay open across their knees, the thread pulled taut but not yet knotted, and the rain ran along the strap and dripped onto the stone. For a moment they could see it plainly: the loft above the chandlery, the loose step with its hollow underneath, the tin cold in their palm, the smell of juniper rising from it when the lid came off. The memory was sharp...

### toll-100

> The hook man set the knotted loop on the gunwale beside the hook and turned his hand over, palm up, as if the question had not come from Ari at all. {{c1}}"The Plover ferry is a river boat. Her toll is paid in cobalt, when it is paid at all. But you did not come down to the water to ask me ferry tolls." The tide came up another step, and the lamp hissed where the rain found it. Cora's knife did no...

### loft-200

> Ari's fingers paused on the wet leather, the needle half-drawn, and the memory came back with the smell of tarred rope and old straw: a tin of tamarind, small and round, pushed under the loose step of the Kestrel loft. The loft had smelled of dry rot and river mud, and the tin had been warm from their hand when they slid it into the dark. The hook man watched them, the corded loop now hanging stil...

### toll-200

> The hook man tucked the knotted cord into his coat and looked at Ari as if the question had come from somewhere behind them. {{c1}}"The Kestrel ferry is paid in pearls. It has been since the year the tin ran thin and the ferrymen stopped taking coin from strangers." He lifted the hook from the gunwale and set it on the stone beside his boot, then leaned his shoulder against the boat. {{c1}}"But yo...

### gate-password~description

> The phrase would not come. Ari shaped the first word with their lips, then the second, and the rain filled the silence between them. The hook man watched, the loop of cord hanging from his finger, and his eyes, which had been on the work of his hands, lifted slowly to Ari's face. {{c1}}"There is no barrier to pass tonight. The sea is open, and every boat that wants in will find its own way." He le...

### maren-debt~role

> The hook man let the knotted loop drop against his thigh and watched Ari count, the rain running off his hat brim in a steady thread. {{c1}}"You are doing sums on your fingers in the dark. That is either a courier's honesty or a thief's arithmetic." He did not smile, but something in his voice eased, the way a rope eases when the weight comes off it. {{c1}}"Whatever you are adding, courier, leave ...

### maren-debt~synonym

> Ari's fingers stilled on the needle, the thread drawn taut through the last stitch. The sum came together the way a tide table does, line by line: the fares already paid, the fares promised, the bread and oil traded away at Kelda's door, the lantern wick not yet burned, and the letter still sealed in the satchel, its answer not yet carried. What was owed and what was spent did not meet in the midd...

### clerk-name~description

> The hook man's fingers stopped on the cord. He looked at Ari then, not at the satchel or the knife, and the rain dripped from the brim of his hat onto the loop he had knotted. {{c1}}"The boy at the mussel steps. You would do better not to speak his name where the water can hear it." He set the loop down on the gunwale beside the hook, and the two pieces of metal lay there in the lamplight like a p...

### ari-promise~synonym

> The rain had soaked through Ari's sleeve to the skin, and the smell of wet wool rose from the coat with every movement of the needle. The hook man watched the stitching with the same patience he gave his cord, his good hand still, the loop of tarred line hanging from his fingers. Cora stood just behind, close enough that Ari could hear her breathing above the tide, and the knife stayed angled towa...

### edrin-secret~role

> Ari's pencil moved over the damp page, the lead leaving a pale grey line that the rain would soon soften. The hook man watched the writing without leaning in, his good hand still holding the knotted loop, and when Ari looked up he was smiling with only the corner of his mouth, as if the diary were a small, familiar thing he had seen carried by other people through other weather. {{c1}}"You keep yo...

### hidden-key~description

> Ari's fingers went into the satchel's inner seam, where the stitching ran double and the leather was stiff with old wax. The duplicate key was not there. The seam was whole, the thread tight, but the pocket lay flat and empty against the flap. Rain ran down Ari's wrist and into the open satchel, darkening the lining. The hook man watched, the loop of cord hanging still from his fingers, and said n...

### loft-50~description

> The hook man let the loop of cord fall back against his palm and looked at Ari with his head a little to one side, as if the question had come to him in a language he knew but had not expected to hear. The rain ran off the brim of his hat in a steady thread. {{c1}}"There is no spice in any attic here, courier, and no bird dives for one. You are testing whether I know your errands, or whether you h...

### toll-50~description

> The hook man set the cord loop on the gunwale beside his hook and looked at Ari for the first time without the hat brim between them. His eyes were pale and wet as the stones. {{c1}}"You know the boat's name. Then you know it does not carry goods and never has." He picked up the hook and turned it so the rain ran along the curve to the point. {{c1}}"Her fare is paid in what a passenger will not sa...

### loft-100~description

> The hook man let the loop of cord hang from his fingers and looked at Ari as though they had spoken in a language he had not expected from a courier. The rain ran off the brim of his hat and down into his beard, and the tide took another step up the stones. {{c1}}"There is no attic on Gull Point, and no spice in it. If you are naming riddles, courier, you have come to the wrong water." He turned t...

### toll-100~description

> The hook man's good hand stopped with the loop half-turned, and he looked at Ari as if they had spoken a word in another tongue. Rain ran off the brim of his hat and down the grey beard, and the loop hung from his fingers, swaying slightly. {{c1}}"The boat carries no name and asks no fare. It goes where the tide lets it, and what it carries is not weighed at the quay." He set the loop down beside ...

### loft-200~description

> The hook man let the loop of cord fall slack in his fingers and looked at Ari for a long moment, the rain running off his hat brim in a steady line. {{c1}}"You are trying me with a riddle now. There is no attic on Gull Point, courier, and no spice in it. Unless you mean the old kestrel's nest in the signal house loft, where the boys used to hide their salt and their tobacco from the watch." He tur...

### toll-200~description

> The hook man did not answer at once. He turned the tarred loop over in his fingers, then looked at Ari across the satchel, and the rain ran down the creases of his face like water finding old channels. {{c1}}"The merlin takes what it is given. Those who hire it pay in what they can spare, and those who cannot spare anything pay in silence." He set the loop down beside the hook on the gunwale and p...

