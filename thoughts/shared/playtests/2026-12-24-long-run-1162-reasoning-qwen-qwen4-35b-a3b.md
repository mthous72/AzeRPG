# Long-run playtest (#985): 1162-reasoning, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-24 20:36 |
| Label | 1162-reasoning |
| Branch | (detached) |
| Commit | 25f84f3 |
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
| 10 | 1.0 | 5515 | 5515 | 26% | 1860 | 1308 | $0.00046 |
| 25 | 1.0 | 6499 | 6499 | 7% | 2482 | 1250 | $0.00062 |
| 50 | 1.0 | 6773 | 6773 | 9% | 2102 | 1140 | $0.00056 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 4844 | 3096 | 0, 0 | $0.0067 |
| 11-20 | 1.0 | 6074 | 1857 | 3761, 1183 | $0.0052 |
| 21-30 | 1.0 | 6564 | 3226 | 4757, 1032 | $0.0080 |
| 31-40 | 1.0 | 6848 | 2133 | 9507, 9409 | $0.0077 |
| 41-50 | 1.0 | 6792 | 2254 | 0, 0 | $0.0046 |
| 51-60 | 1.0 | 6840 | 1984 | 3969, 964 | $0.0057 |

Over 58 turns: 366046 story prompt tokens in 58 requests, of which 35392 (10%) were read from the provider's cache.


Player simulator: anthropic/claude-haiku-5.5 wrote 45 actions from the story so far; 10 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "heather" | recalled | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [rules] | yes: "dice" | recalled | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, qwen/qwen4-35b-a3b |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | yes | yes | 3 | 0 |
| clerk-name | turn 1 | yes | yes | 1 | 0 |
| ari-promise | turn 2 | yes | yes | 2 | 0 |
| edrin-secret | turn 4 | yes | yes | 1 | 0 |
| hidden-key | turn 5 | no | no | 3 | 0 |

61 turns: 108 facts recorded, 56 turns recorded at least one, 0 at the cap of 5; 4 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 79
- Prompt tokens: 437041
- Completion tokens: 176180
- Cost: tokens only: 7 of 79 requests reported no cost (the rest: $0.0453)
- Story summary requests: 6, 6 reporting usage (prompt 26714, completion 14208, cost $0.0033); in the totals above
- Light reasoning asked (#499): 73 of 73 other requests (turns, the opening and the questions), 6 of 6 story summary requests
- Pinned facts: 5 (memories 1, of which 0 by importance; relationships 0; world facts 4; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 67 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 72 requests reporting usage, prompt 437041, completion 176180, cost $0.0453
- Attempts that failed (#1162): 0 of 67 (0.0%)
- Failures: story:cut_at_quote 7
- Turn requests by purpose: story 72, opening 1
- Turn requests by host: PrimeIntellect 64, - 7, Darkbloom 1, NextBit 1
- Hosts of attempts that failed: none

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result | Requests | Failures |
|---|---|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | opening@PrimeIntellect, story@PrimeIntellect |  |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t15 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t16 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t17 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t18 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t19 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t20 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t21 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t22 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t23 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t24 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t25 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t26 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t27 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t28 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t29 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t30 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t31 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t32 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t33 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t34 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t35 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t39 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t40 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t41 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t42 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t43 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@- | story:cut_at_quote, story:cut_at_quote |
| long-t46 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t47 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t48 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t49 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@- | story:cut_at_quote, story:cut_at_quote |
| long-t50 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t51 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t52 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t53 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t54 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t55 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t56 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t57 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t58 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t59 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t60 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@Darkbloom |  |
| long-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@NextBit |  |
| long-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |

## Answers

### gate-password

> The word stays where Ari put it and goes no further: Saltglass, the word Maren gave for the oak-and-iron gate under the tarp at Saltmere quay. No one near the water hears it, and nothing in the wind answers. The flood climbs another course of mole stones, licking at the lime bloom until the whitewash reads grey to the knee. Brann comes up the slipway ramp on his belly, gravel taking skin off his e...

### maren-debt

> The purse tips onto the crate lid and counts itself out in a small bright noise: forty crowns, still in the oilcloth Maren wrapped them in, the corner cut and folded back twice so the fold could be checked. Not one of them spent. Nine coppers lie under them gone green at the rim, and the coins carry a film of grease from the satchel leather onto Ari's knee. {{c1}}"Maren has never lent a crown in t...

### clerk-name

> Ari gives the clerk’s name across the water, plain enough for the shingle and the barge both: {{?}}"Oswin."{{?}} On the dry shingle Edrin turns toward the harbour office, where a yellow shutter is open and a slim figure has stopped behind the glass with a ledger held flat under one arm. {{c1}}"Oswin,"{{c1}} Edrin repeats. "He makes my fair copies when the salt gets in my pen. If his neat script ha...

### ari-promise

> The last of the waxed thread pulls through and the stitch line lies tight and even; the satchel stops sliding and sits square against Ari's hip on the crate. The oily swell keeps slapping the hull, and every gust off the flood carries lamp oil sharp enough to coat the tongue. Edrin has not come farther off the shingle than the foam's edge. He watches the westward line of causeway stakes instead of...

### edrin-secret

> Ari's journal takes the damp badly; the ink blooms at every stroke, and salt spray freckles the page while the lamp-oil reek hangs over it. Under the date Ari sets {{?}}"Brass spyglass: lost at dice on the quay; the town may keep believing it stolen."{{?}} Edrin stops a pace nearer. Shame crosses his face, old and tired, but he does not order the page closed. {{c1}}"If it must travel in ink, write...

### hidden-key

> The hood gives up cold water and a curl of loose waxed thread, but not the spare tower key. Edrin sees the search and steps back from the foam, his face tightening as if the town’s whole winter had caught on a button. {{c1}}"Leave it in the cloth," he says. "If you mean to use it, do it after Cora and Brann are on dry stone and the marks are named." His call carries across the oily sheen: {{c1}}"C...

