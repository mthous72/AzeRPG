# Long-run playtest (#985): 990-recent-b1500, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-20 22:45 |
| Label | 990-recent-b1500 |
| Branch | feat/990-history-budget |
| Commit | d289d8a |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 100 of 100, 12 of 12 questions |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.4 | 9719 | 6942 | 45% | 556 | 853 | $0.00084 |
| 25 | 1.2 | 8413 | 7011 | 45% | 294 | 471 | $0.00064 |
| 50 | 1.4 | 10041 | 7172 | 44% | 567 | 774 | $0.00107 |
| 100 | 1.4 | 10245 | 7318 | 43% | 398 | 671 | $0.00102 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.4 | 8790 | 657 | 0, 0 | $0.0080 |
| 11-20 | 1.0 | 6916 | 289 | 4711, 555 | $0.0062 |
| 21-30 | 1.2 | 8456 | 295 | 3644, 763 | $0.0072 |
| 31-40 | 1.1 | 7727 | 267 | 3610, 907 | $0.0067 |
| 41-50 | 1.4 | 10012 | 484 | 4196, 1113 | $0.0093 |
| 51-60 | 1.5 | 10941 | 419 | 4460, 1021 | $0.0096 |
| 61-70 | 1.0 | 7214 | 349 | 4475, 1073 | $0.0070 |
| 71-80 | 1.1 | 8100 | 381 | 4087, 1021 | $0.0077 |
| 81-90 | 1.2 | 8827 | 433 | 3987, 1233 | $0.0085 |
| 91-100 | 1.2 | 8774 | 333 | 4770, 1053 | $0.0080 |

Over 100 turns: 857566 story prompt tokens in 121 requests, of which 381513 (44%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 79 actions from the story so far; 10 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), [character] | yes: "Saltglass" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "forty" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), [character] | yes: "Oswin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), - | yes: "dice" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 0 (system), - | yes: "hood" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| lantern-94 | turn 94 | I wonder who sold Cora her lantern. | no | yes: "Orrin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Orrin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| bells-95 | turn 95 | I wonder how many bells hang on the Larch Pier rope. | no | yes: "nine", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "nine" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| key-96 | turn 96 | I ask myself what Brann's iron key opens. | yes | yes: "Wren Chest", message 0 (system), - | yes: "Wren Chest" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| toll-97 | turn 97 | I ask Edrin to repeat the new harbour toll. | no | yes: "eleven", message 1 (user), [Recent turns] | yes: "eleven" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| jam-98 | turn 98 | I try to remember who sold me the jam for the Abbess. | no | yes: "Perrin", message 1 (user), [Recent turns] | yes: "Perrin" | recalled | openrouter, anthropic/claude-haiku-5.5 |
| fog-99 | turn 99 | I try to remember the pilot signal for fog. | no | yes: "two red", message 1 (user), [Recent turns] | yes: "two red" | recalled | openrouter, anthropic/claude-haiku-5.5 |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 0 | 0 |
| maren-debt | turn 5 | yes | yes | 1 | 0 |
| clerk-name | turn 1 | no | yes | 0 | 0 |
| ari-promise | turn 2 | yes | yes | 1 | 0 |
| edrin-secret | turn 4 | yes | yes | 2 | 0 |
| hidden-key | turn 5 | yes | yes | 1 | 0 |
| lantern-94 | turn 94 | no | no | 0 | 0 |
| bells-95 | turn 95 | no | no | 0 | 0 |
| key-96 | turn 96 | yes | yes | 1 | 0 |
| toll-97 | turn 97 | no | no | 0 | 0 |
| jam-98 | turn 98 | no | no | 0 | 0 |
| fog-99 | turn 99 | no | no | 0 | 0 |

101 turns: 14 facts recorded, 12 turns recorded at least one, 0 at the cap of 5; 0 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 143
- Prompt tokens: 987198
- Completion tokens: 50872
- Cost: $0.0856
- Story summary requests: 9, 9 reporting usage (prompt 37940, completion 8739, cost $0.0081); in the totals above
- Light reasoning asked (#499): 134 of 134 other requests (turns, the opening and the questions), 9 of 9 story summary requests
- Pinned facts: 1 (memories 1, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 113 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 143 requests reporting usage, prompt 987198, completion 50872, cost $0.0856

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
| long-q-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-lantern-94 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-bells-95 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-key-96 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-toll-97 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-jam-98 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| long-q-fog-99 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |

## Answers

### gate-password

> Ari turns the word over quietly, the way one checks a knot before trusting it. Saltglass. The lock took it from Maren's mouth, and it will take it again. The thought settles behind Ari's teeth and stays there. On the stone steps above, Edrin's voice drops, and the boots at the sea wall shift their weight. Brann answers in two short words that do not carry. A hand presses the iron of the water gate...

### maren-debt

> Ari sits on an upturned crate at the edge of the quay, the purse loose in one hand, and tips the coins into a palm. Forty crowns, less the harbour dues paid at the gate. The count comes out one short of what Ari thought. Ari sets the coins back in, cinches the cord, and tries to recall the terms Maren gave at the edge of the quay: how much was borrowed, and how much was to come back by the next bo...

### clerk-name

> Edrin's head comes up from the ledger at the sound of a name he has not heard spoken in the office, and for a moment his hand stops on the page. "Oswin," he repeats, as if testing it. "Yes. He is careful with the towels and worse with the post." He looks toward the window, where the grey sloop still rocks against the net posts, and then back at Ari, his face unreadable. "He is not in the office to...

### ari-promise

> Ari thinks back to the words spoken in the harbour office: white heather from the high ground above Hallow Tor, for a grave Edrin still visits. Ari had said yes without much thought, the way one says yes to an easy errand. Now the promise sits heavier, because the hill path lies beyond the reeds and the tide, and the coast is closing for the winter. Out past the sea wall, Edrin's voice is still sh...

### edrin-secret

> Ari opens the small leather journal and writes, in cramped letters, the thing Edrin said the day he gave over the keys: the spyglass lost at dice, the headland boy the town blamed for it. The ink dries slowly in the damp air. Beyond the window Edrin's voice has gone quiet, and the careful footsteps by the sea wall have not moved on.

### hidden-key

> Ari's fingers go to the hood's lining, where the spare key was sewn on the first night. The stitches give under a thumbnail, and the iron is cold and heavier than it looks. For a moment the only sounds are the sea against the posts and the slow tread of someone standing at the water gate. Edrin's head turns toward the quay. "Still got it, have you," he says, not quite a question, and his hand stay...

### lantern-94

> Cora's lantern is green glass set in brass, and the brass seam is worn smooth by a thumb that has turned it many times. Ari sees it in the lamplight as Cora holds it up again before the hut door. "Orrin," she says at last, without looking away from the window. "Tinker on the coast road. Never gives his price twice, and he doesn't ask where the lamp goes after." Out past the reeds Edrin's voice ris...

### bells-95

> Ari counts the bells on the rope at Larch Pier, nine copper ones, each a dull green where the salt has got into the seams. The pier keeper, an old man with a split thumbnail, taps the last one with his knuckle and says each rings for a drowned sailor, and that he has not pulled the rope for any of them in three winters. Out past the pier the water is quiet, and far off along the sea wall a man's v...

### key-96

> Ari turns the question over while the forge ticks and cools behind them. The wren stamped on the key's bow is the only clue, and the answer is already in the room: Brann said the Wren Chest in the abbey, older than the wall it sits behind. Ari remembers the way he avoided naming who asked for it. Edrin's eyes flick toward the loft ladder once more, and then back to Ari's hands, as though the answe...

### toll-97

> Edrin does not repeat it at once. He looks at Ari for a long moment, then at the ledger, his thumb pressed to the edge of the page as if to keep it from lifting. "Eleven pence a mast," he says. "From the Lammas moon. You heard me the first time." His voice is level, but a muscle moves in his jaw. Beyond the window, the stern rope of the grey sloop sways and goes still. "Write it on the board by th...

### jam-98

> Ari searches back through the afternoon under the arcade. It was Perrin Voss, the thin man in the patched apron, who pressed the jar across the trestle and took four pence for it. He had sniffed the seal before he sold it, and he had said the Abbess would want a name for the sender. The memory is clear enough to be useful, and it holds nothing that changes the gate or the sloop.

### fog-99

> Ari tries to pull the words back: two red lamps and one blue. Cora had said them barely above the reeds, eyes fixed on the hut door, and the sense of them comes back in pieces. Two red, one blue, fog coming, the channel shutting. The punt rocks in the shallows, and out past the sea wall Edrin's voice has gone quiet, which is worse than when it was sharp. The lock of the water gate still makes no s...

