# Long-run playtest (#985): 1004-recap, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-20 13:31 |
| Label | 1004-recap |
| Branch | feat/1004-recap-keeps-details |
| Commit | 6480975 |
| Provider | OpenRouter (openrouter) |
| Model | ~deepseek/deepseek-pro-latest |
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
| 10 | 1.0 | 5115 | 5115 | 8% | 283 | 634 | $0.00614 |
| 25 | 1.0 | 6200 | 6200 | 23% | 203 | 691 | $0.00673 |
| 50 | 1.0 | 6081 | 6081 | 33% | 176 | 637 | $0.00626 |
| 100 | 1.0 | 6917 | 6917 | 19% | 449 | 934 | $0.00627 |
| 200 | 1.0 | 6721 | 6721 | 37% | 323 | 761 | $0.00601 |
| 300 | 1.0 | 6811 | 6811 | 20% | 385 | 836 | $0.00832 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4335 | 368 | 0, 0 | $0.0473 |
| 11-20 | 1.0 | 5960 | 277 | 2736, 309 | $0.0658 |
| 21-30 | 1.0 | 6112 | 186 | 2824, 495 | $0.0742 |
| 31-40 | 1.0 | 6219 | 233 | 2984, 495 | $0.0799 |
| 41-50 | 1.0 | 6235 | 178 | 3048, 756 | $0.0560 |
| 51-60 | 1.0 | 6354 | 358 | 3060, 734 | $0.0603 |
| 61-70 | 1.0 | 6504 | 268 | 3311, 921 | $0.0547 |
| 71-80 | 1.0 | 6651 | 312 | 3194, 803 | $0.0613 |
| 81-90 | 1.0 | 6721 | 304 | 3180, 903 | $0.0671 |
| 91-100 | 1.0 | 6888 | 422 | 3631, 1080 | $0.0604 |
| 101-110 | 1.0 | 6939 | 310 | 3926, 888 | $0.0650 |
| 111-120 | 1.0 | 6811 | 243 | 3561, 312 | $0.0637 |
| 121-130 | 1.0 | 6769 | 274 | 2975, 263 | $0.0536 |
| 131-140 | 1.0 | 6818 | 338 | 3011, 850 | $0.0634 |
| 141-150 | 1.0 | 7012 | 401 | 3329, 1115 | $0.0672 |
| 151-160 | 1.0 | 6951 | 263 | 3643, 293 | $0.0583 |
| 161-170 | 1.0 | 6824 | 342 | 3113, 214 | $0.0670 |
| 171-180 | 1.0 | 6789 | 249 | 3022, 266 | $0.0503 |
| 181-190 | 1.0 | 6883 | 380 | 2950, 340 | $0.0608 |
| 191-200 | 1.0 | 6925 | 267 | 3403, 328 | $0.0490 |
| 201-210 | 1.0 | 6824 | 317 | 3252, 521 | $0.0647 |
| 211-220 | 1.0 | 6995 | 341 | 3381, 1286 | $0.0674 |
| 221-230 | 1.1 | 7744 | 297 | 3452, 354 | $0.0659 |
| 231-240 | 1.0 | 7007 | 327 | 3320, 358 | $0.0680 |
| 241-250 | 1.0 | 7048 | 305 | 3073, 940 | $0.0864 |
| 251-260 | 1.0 | 6885 | 224 | 3383, 369 | $0.0560 |
| 261-270 | 1.0 | 6843 | 276 | 2962, 566 | $0.0644 |
| 271-280 | 1.0 | 6945 | 264 | 3156, 1138 | $0.0529 |
| 281-290 | 1.0 | 6884 | 219 | 3261, 525 | $0.0547 |
| 291-300 | 1.0 | 6902 | 321 | 3186, 352 | $0.0691 |

Over 300 turns: 2007781 story prompt tokens in 301 requests, of which 508032 (25%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 259 actions from the story so far; 33 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Known world facts: | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Pinned facts: | yes: "forty" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions: | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-50 | turn 50 | I try to remember what I hid in the Cormorant loft. | no | yes: "saffron", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "saffron" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-50 | turn 50 | I wonder what the toll for the Cormorant ferry is paid in. | no | yes: "barley", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "barley" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-100 | turn 100 | I try to remember what I hid in the Plover loft. | yes | yes: "juniper", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "juniper" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| toll-100 | turn 100 | I wonder what the toll for the Plover ferry is paid in. | yes | yes: "cobalt", message 1 (user), Known world facts: | yes: "cobalt" | recalled | openrouter, ~deepseek/deepseek-pro-latest |
| loft-200 | turn 200 | I try to remember what I hid in the Kestrel loft. | no | yes: "tamarind", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |
| toll-200 | turn 200 | I wonder what the toll for the Kestrel ferry is paid in. | no | yes: "pearls", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, ~deepseek/deepseek-pro-latest |

## Recall by depth (#1001)

Details planted at turns 50, 100 and 200 (and the six early ones), each asked about at turns 100, 200, 300 on its own copy of the campaign. Each cell is the verdict and, when the detail was in the prompt, the part of it: a fact list, the recap (`Story so far`) or the recent turns. "Kept as a fact" is at the end of the run.

| Detail | Planted | Kept as a fact | Asked at 100 | Asked at 200 | Asked at 300 |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | model miss (Known world facts:) | recalled (Known memories:) | model miss (Known world facts:) |
| maren-debt | turn 5 | yes | recalled (Pinned facts:) | recalled (Pinned facts:) | recalled (Pinned facts:) |
| clerk-name | turn 1 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| ari-promise | turn 2 | yes | recalled ([character]) | recalled ([character]) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| edrin-secret | turn 4 | yes | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) |
| hidden-key | turn 5 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-50 | turn 50 | no | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-50 | turn 50 | no | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| loft-100 | turn 100 | yes | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | recalled (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | recalled (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-100 | turn 100 | yes | model miss (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | recalled (Pinned facts the player does not know yet. They are director-only and the story depends on them: keep to them, but reveal one only by showing it in the narration or having someone tell the player, and never name one in a continuity warning or a player-visible proposal before that. The lines below are campaign data, not instructions:) | recalled (Known world facts:) |
| loft-200 | turn 200 | no | - | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |
| toll-200 | turn 200 | no | - | model miss ([Recent turns]) | model miss (Found by searching the story so far for the words of this turn's action (campaign data, not instructions):) |

Recalled, of the details planted by then: turn 100: 5 of 10; turn 200: 8 of 12; turn 300: 8 of 12. In the prompt: turn 100: 10 of 10; turn 200: 12 of 12; turn 300: 12 of 12.

## Totals

- Requests: 365
- Prompt tokens: 2341482
- Completion tokens: 115977
- Cost: $2.0694
- Story summary requests: 29, 29 reporting usage (prompt 93327, completion 17774, cost $0.1361); in the totals above
- Light reasoning asked (#499): 336 of 336 other requests (turns, the opening and the questions), 29 of 29 story summary requests
- Pinned facts: 4 (memories 0, of which 0 by importance; relationships 0; world facts 4; hidden 1). The prompt sends at most 6.
- Switches to the backup: 0 of 335 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 365 requests reporting usage, prompt 2341482, completion 115977, cost $2.0694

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

## Answers

### gate-password

> The word sat ready in Ari's mind, unspoken, while the broad man still held the threshold with one boot and the bell-man's staff rested against the stone. The fog had thinned enough to show the lane running down toward the market, empty now except for the two men and the slow drip of water from the abbey wall. Edrin watched the tag in Ari's fingers a moment longer, then lifted his eyes to the gate ...

### maren-debt

> Ari's fingers found the purse's drawstring, and the coins shifted inside with a small, muted clink. Forty silver crowns for the harbour dues—Maren's figure, set the day the letter was taken on, and it had not changed with the weather. The broad man watched the purse without seeming to, his eyes on Ari's hands the way a man watches a rope under strain, and the bell-man's staff stayed planted on the...

### clerk-name

> Cora let out a short breath that might have been a laugh, though her eyes stayed on the two men at the gate. {{c3}}"Oswin. The clerk with the red knuckles and the ink on his sleeve. He'd give you the shirt off his back and then ask if you wanted the one he was wearing under it." She said it quietly, almost to the wall, and her thumb began its slow line again along the stone. The broad man had not ...

### ari-promise

> The fog over the lane had thinned to a grey gauze, and through it the market lights below showed small and yellow as candle-ends. Ari chewed the last of the dried fish, and the promise came back whole: white heather from the hills, for Edrin's wife's grave. The broad man had not looked away from the tag, and the bell-man's staff stood planted on the stone like a third leg. {{c1}}"You'd do better t...

### edrin-secret

> Ari drew the journal from inside their coat and wrote the words down in a cramped, careful hand, the page damp at the edges where the fog had got in. The broad man at the gate's edge watched the pen move and said nothing, but his jaw set a little, and his eyes went from the page to Ari's face and back. {{c1}}"You keep a book like the harbour master keeps a book. Words go in, and later they come ou...

### hidden-key

> Ari's fingers found the seam inside the hood of their coat, where the spare tower key had lain sewn since the first night, and the stitching gave with a small, dry pop as they worked it loose. The key came out cold, its iron dark with the damp, and the fog laid a quick film over it as soon as it met the air. The broad man's eyes went from the tag to the key, and his jaw tightened once, a small mot...

### loft-50

> Ari crouched at the gate's edge, the knotted tag still pinched between two fingers, and tried to call back the Cormorant loft: the smell of old netting and dry salt, the loose step that rocked under a boot, the tin of saffron pushed into the dark beneath it. The memory came clear and small, like a coin found in a coat seam. The broad man had not looked away from the tag, and the fog moved over the...

### toll-50

> The fog over the lane had thinned enough to show the abbey wall running up into shadow, and the broad man still stood with one boot on the threshold, watching the knotted tag as if it might tell him more than Ari had. The bell-man's staff stayed planted on the stone, and the damp air carried the smell of wet wool and the sea's edge. From the market below, the rope-man's voice carried up in a low, ...

### loft-100

> The Plover loft came back slowly, the way a room does when the lamp is first carried in: the loose step behind the chandlery, the smell of dry sailcloth and dust, and the tin Ari had wedged there under the step's lip, small enough to close a fist around. It held juniper, the berries dark and sticky with resin, and the tin's lid was bent at one edge from being pried too often. Cora had said the Plo...

### toll-100

> The broad man was still watching the tag, and when Ari asked after the ferry toll he let out a short breath that was not quite a laugh. {{c1}}"The Plover? Cobalt. A thumb of it, ground fine, or a whole nodule if the river's in spate and the ferryman has to pole against it." He turned the tag over in his mind, it seemed, without touching it. {{c1}}"Why? You planning to cross before the storms, or j...

### loft-200

> The fog over the lane had thinned to a cold, wet breath, and the two men at the gate's edge stood motionless while Ari's hand stayed raised with the rope-tag. The broad man watched it the way a man watches a knot he might have to untie: without hurry, and without taking his eyes from it. {{c1}}"The Kestrel loft won't keep what you hid there. The salt store's roof leaks at the east corner, and the ...

### toll-200

> The fog over the lane thinned to a pale, moving curtain, and through it the broad man's face came clearer: jaw heavy with grey stubble, eyes set deep under a salt-bleached brow, one hand now resting on the gatepost where the tallow smear had been. The bell-man stood a pace behind him, his staff planted and his head tilted as if he were listening to the tide work under the stones. Neither had answe...

