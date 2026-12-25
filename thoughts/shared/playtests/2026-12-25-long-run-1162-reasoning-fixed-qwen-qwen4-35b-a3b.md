# Long-run playtest (#985): 1162-reasoning-fixed, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-25 00:37 |
| Label | 1162-reasoning-fixed |
| Branch | (detached) |
| Commit | 821ecff |
| Provider | OpenRouter (openrouter) |
| Model | qwen/qwen4-35b-a3b |
| Backup | none |
| Temperature | 0.7 |
| Fact contract | the app's |
| Max output | 8192 |
| History (#1162) | the model's own |
| Presence penalty | the model's own |
| Reasoning | model (the model's own: the campaign's reasoning switch is on, no reasoning field is sent) |
| Turns played | opening and 60 of 60, 6 of 6 questions |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.0 | 5627 | 5627 | 48% | 4497 | 977 | $0.00134 |
| 25 | 1.0 | 6273 | 6273 | 39% | 4013 | 1088 | $0.00125 |
| 50 | 1.0 | 6574 | 6574 | 27% | 4993 | 1237 | $0.00250 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 5122 | 4075 | 0, 0 | $0.0124 |
| 11-20 | 1.0 | 5875 | 3725 | 4052, 826 | $0.0121 |
| 21-30 | 1.0 | 6386 | 4119 | 4559, 982 | $0.0133 |
| 31-40 | 1.0 | 6551 | 4424 | 9352, 9860 | $0.0170 |
| 41-50 | 1.0 | 6609 | 4412 | 8470, 16384 | $0.0187 |
| 51-60 | 1.0 | 6643 | 3757 | 4984, 1567 | $0.0128 |

Over 60 turns: 371856 story prompt tokens in 60 requests, of which 119822 (32%) were read from the provider's cache.


Player simulator: qwen/qwen4-35b-a3b wrote 45 actions from the story so far; 10 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [rules] | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, qwen/qwen4-35b-a3b |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | yes | yes | 2 | 0 |
| clerk-name | turn 1 | yes | yes | 3 | 0 |
| ari-promise | turn 2 | yes | yes | 4 | 0 |
| edrin-secret | turn 4 | yes | yes | 3 | 0 |
| hidden-key | turn 5 | yes | yes | 2 | 0 |

61 turns: 117 facts recorded, 58 turns recorded at least one, 0 at the cap of 5; 1 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 82
- Prompt tokens: 475848
- Completion tokens: 311791
- Cost: tokens only: 1 of 82 requests reported no cost (the rest: $0.0988)
- Story summary requests: 13, 13 reporting usage (prompt 60349, completion 50689, cost $0.0158); in the totals above
- Light reasoning asked (#499): 69 of 69 other requests (turns, the opening and the questions), 13 of 13 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 67 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 81 requests reporting usage, prompt 475848, completion 311791, cost $0.0988
- Attempts that failed (#1162): 0 of 67 (0.0%)
- Failures: story:cut_at_quote 1
- Turn requests by purpose: story 68, opening 1
- Turn requests by host: Featherless 61, PrimeIntellect 4, Inworld 2, - 1, Modal 1
- Hosts of attempts that failed: none

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result | Requests | Failures |
|---|---|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | opening@PrimeIntellect, story@Featherless |  |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t15 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t16 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t17 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t18 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t19 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t20 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t21 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t22 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t23 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t24 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@Featherless | story:cut_at_quote |
| long-t25 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t26 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t27 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t28 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t29 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t30 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t31 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t32 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t33 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t34 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t35 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t39 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t40 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t41 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t46 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t47 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t48 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t49 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t51 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t52 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t53 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t54 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t55 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t56 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t57 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t58 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t59 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-t60 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Featherless |  |
| long-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Inworld |  |
| long-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Modal |  |

## Answers

### gate-password

> The wicket word comes back without being invited: Saltglass. It is a private thing in the flood, a cold coin behind the teeth, and nothing about it shows in Ari's face. The water keeps moving east; the satchel's bight slips another span into the yellow light, and the pale line trembles as if something beyond the second bend has taken a breath. Cora shifts her weight and the veiled boat answers wit...

### maren-debt

> The purse tips over Ari's knee and answers plainly: forty silver crowns, four rows of ten under the lamp, each coin dented by other coins. The sum is exact — forty for the dues owed to Maren, and nothing else in the leather marked to her. {{c1}}"Forty,"{{/c1}} Edrin says, watching the eastward pull instead of the coins. {{c1}}"Maren keeps her receipts where she can collect them."{{/c1}} {{c3}}"Tid...

### clerk-name

> The name gives Edrin something sharper than the water-mark. He does not loosen the strap, but he shifts his stance so the flood presses Ari away from the eastern pull instead of straight into it. {{c1}}"Oswin,"{{/c1}} he says, tasting the name like damp paper. {{c1}}"Office-born, quick with a tally, not grey cuffs. I have seen his neat writing beside a blind stamp, and neat writing can hide a hook...

### ari-promise

> Nothing in the water answers it. The ribbon keeps its slow pull east and the satchel rides along behind, the bight of the strap lifting and setting with the small swell that comes off the flats. Ari sits with the promise turned over: white heather off the headland above the hills road, where the wind strips the bloom flat and the stones at the chapel yard are scrubbed the colour of bone. Edrin wat...

### edrin-secret

> The pencil bites and the page drinks, letters going grey at their edges. Edrin reads over Ari's shoulder without asking, and stops at the word spyglass. Something goes out of his face and leaves it older. {{c1}}"A second ledger of me, then,"{{/c1}} he says. {{c1}}"My father's name in it too. Write that if you are writing anything, so the story does not end where I stopped telling it."{{/c1}} Out e...

### hidden-key

> The hood shifts and the lining fights back — stiff where six waxed stitches run in a curved seam, and behind them a cold brass bump that comes up muffled, hard enough to press a mark into Ari's jaw. The key is unwet. Everything else tonight has been wet. Edrin's lamp swings across the yellow water and back to the hood. He does not reach for it. {{c1}}"Six went out of the office on my signature,"{{...

