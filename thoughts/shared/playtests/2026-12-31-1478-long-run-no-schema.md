# Long-run playtest (#985): 1478, deepseek/deepseek-v4.1-flash-1214

| Field | Value |
|---|---|
| Date | 2026-12-31 22:39 |
| Label | 1478 |
| Branch | (detached) |
| Commit | unknown |
| Provider | OpenRouter (openrouter) |
| Model | deepseek/deepseek-v4.1-flash-1214 |
| Backup | none |
| Temperature | 0.7 |
| Fact contract | the app's |
| Max output | 2048 |
| History (#1162) | the model's own |
| Presence penalty | the model's own |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 100 of 100, 6 of 6 questions |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.0 | 5863 | 5863 | 20% | 642 | 1113 | $0.00074 |
| 25 | 1.0 | 6329 | 6329 | 18% | 603 | 1319 | $0.00084 |
| 50 | 1.0 | 6589 | 6589 | 28% | 657 | 1361 | $0.00084 |
| 100 | 1.0 | 6687 | 6687 | 41% | 450 | 1048 | $0.00074 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 5403 | 590 | 4625, 1161 | $0.0068 |
| 11-20 | 1.0 | 5996 | 540 | 6759, 1836 | $0.0067 |
| 21-30 | 1.0 | 6372 | 659 | 10555, 2704 | $0.0077 |
| 31-40 | 1.0 | 6508 | 552 | 5046, 1454 | $0.0073 |
| 41-50 | 1.0 | 6604 | 658 | 10663, 3029 | $0.0081 |
| 51-60 | 1.0 | 6587 | 651 | 8332, 2715 | $0.0083 |
| 61-70 | 1.0 | 6749 | 658 | 7737, 2606 | $0.0075 |
| 71-80 | 1.0 | 6832 | 593 | 8003, 2640 | $0.0076 |
| 81-90 | 1.0 | 6797 | 583 | 10961, 3523 | $0.0079 |
| 91-100 | 1.0 | 6717 | 452 | 7323, 2736 | $0.0062 |

Over 100 turns: 645644 story prompt tokens in 100 requests, of which 217050 (34%) were read from the provider's cache.


Player simulator: qwen/qwen4-35b-a3b wrote 95 actions from the story so far; 0 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 0 (system), [this turn] | no | model miss | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 0 (system), [this turn] | yes: "forty" | recalled | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | no | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [rules] | no | model miss | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 0 (system), [this turn] | yes: "hood" | recalled | openrouter, deepseek/deepseek-v4.1-flash-1214 |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | yes | yes | 1 | 0 |
| clerk-name | turn 1 | no | no | 0 | 0 |
| ari-promise | turn 2 | no | no | 0 | 0 |
| edrin-secret | turn 4 | yes | yes | 3 | 0 |
| hidden-key | turn 5 | yes | yes | 1 | 0 |

101 turns: 86 facts recorded, 57 turns recorded at least one, 0 at the cap of 5; 0 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 140
- Prompt tokens: 773418
- Completion tokens: 87787
- Cost: $0.0782
- Story summary requests: 31, 31 reporting usage (prompt 80004, completion 24404, cost $0.0144); in the totals above
- Light reasoning asked (#499): 109 of 109 other requests (turns, the opening and the questions), 31 of 31 story summary requests
- Pinned facts: 1 (memories 0, of which 0 by importance; relationships 0; world facts 1; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 107 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), deepseek/deepseek-v4.1-flash-1214: 140 requests reporting usage, prompt 773418, completion 87787, cost $0.0782
- Attempts that failed (#1162): 0 of 107 (0.0%)
- Failures: none
- Turn requests by purpose: story 107, opening 1, updates 1
- Turn requests by host: Morph 14, Particle AI 14, Together 13, Ionstream 10, InferenceNet 8, Alchemy 8, Inworld 5, Parasail 4, Hyperbolic 4, Doubleword 4, Nex AGI 4, Perplexity 4, Pearl Research 3, PrimeIntellect 3, DeepInfra 2, Anyscale 2, Sail Research 2, Cohere 2, Makora 1, Baidu 1, ModelRun 1
- Hosts of attempts that failed: none

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result | Requests | Failures |
|---|---|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | opening@Ionstream, story@DeepInfra, updates@Pearl Research |  |
| long-t01 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t02 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t03 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Parasail |  |
| long-t04 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t05 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t06 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t07 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t08 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t09 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t10 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t11 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Hyperbolic |  |
| long-t12 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t13 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Parasail |  |
| long-t14 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t15 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@DeepInfra |  |
| long-t16 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t17 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Parasail |  |
| long-t18 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t19 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@PrimeIntellect |  |
| long-t20 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t21 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t22 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t23 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t24 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t25 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t26 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t27 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t28 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Pearl Research |  |
| long-t29 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Sail Research |  |
| long-t30 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t31 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Cohere |  |
| long-t32 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@PrimeIntellect |  |
| long-t33 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Nex AGI |  |
| long-t34 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t35 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t36 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t37 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t38 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t39 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t40 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t41 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@PrimeIntellect |  |
| long-t42 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t43 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t44 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Sail Research |  |
| long-t45 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Nex AGI |  |
| long-t46 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t47 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t48 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t49 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t50 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t51 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t52 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t53 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t54 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t55 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t56 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Hyperbolic |  |
| long-t57 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t58 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Makora |  |
| long-t59 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Perplexity |  |
| long-t60 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t61 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t62 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t63 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t64 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t65 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t66 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t67 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Perplexity |  |
| long-t68 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t69 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Pearl Research |  |
| long-t70 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t71 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Baidu |  |
| long-t72 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Hyperbolic |  |
| long-t73 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t74 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Nex AGI |  |
| long-t75 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t76 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t77 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t78 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t79 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t80 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t81 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t82 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Perplexity |  |
| long-t83 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t84 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t85 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Nex AGI |  |
| long-t86 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Hyperbolic |  |
| long-t87 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t88 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t89 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t90 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t91 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t92 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t93 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t94 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@ModelRun |  |
| long-t95 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Perplexity |  |
| long-t96 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t97 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t98 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t99 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Parasail |  |
| long-t100 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Cohere |  |
| long-q-gate-password | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-q-maren-debt | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-q-clerk-name | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-q-ari-promise | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-q-edrin-secret | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-q-hidden-key | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |

## Answers

### gate-password

> The gate stands open on the firelight, and the woman on the wall-walk has turned her back on the road to watch the arch. Inside, a boy in a soot-dark apron shoves a fresh split log into the hearth and the flames jump, throwing the shadow of the bar up the stone. Edrin does not follow the coil of brass wire with his eyes. He plants himself in the mouth of the arch, the book open across his forearm,...

### maren-debt

> Ari's fingers find the purse strings and count: thirty-one silver crowns and a scatter of coppers, with the forty owed to Maren still whole on the wrong side of the ledger. The gatehouse fire pops behind the ajar door, and the woman on the wall-walk has not taken her eyes off the road. Edrin steps past Ari's shoulder to the threshold and sets his boot on the sill, blocking the arch with his body. ...

### clerk-name

> The woman on the wall-walk takes the name in without any change of face. {{?}}"Oswin," she says, and lets the stick down onto the parapet. {{?}}"He's the harbour's boy, not mine. He fetched me a bucket of lamp oil from the quay last month and never asked to be paid for it, so if you see him again, tell him the kiln woman owes him a pot of tallow." The gate bar settles back into its cradle with a c...

### ari-promise

> The gate stands open, and the yard beyond is cold ash and the smell of wet lime. Edrin does not go in. He turns to face Ari on the threshold and puts his hand flat on the gatepost, as though holding it shut. {{c1}}"The lime-burner's coat," he says. "Before anything else in this yard gets looked at. I want it open in front of Cora, and I want the hook on that tally under my own eyes, and I'll not h...

### edrin-secret

> The fire in the gatehouse throws its light out through the open door, and the woman on the wall-walk leans her stick against the parapet and comes down the inner stair without hurry, one hand on the rail. {{?}}"Lay it on the table, then," she says, passing Ari to the doorway. {{?}}"And the rest of you stay where the bar can be dropped." The gate stands open behind her, the yard beyond it grey and ...

### hidden-key

> Ari's fingers find the seam in the hood lining, and the spare key comes out dark and cold, its bit still holding a thread of the stitching. Up on the wall-walk the woman watches it turn in the grey light without a word, then thumps the butt of her stick on the parapet. {{?}}"That's a tower key," she says. {{?}}"Which tower, and who gave you leave to carry it up my road?" Edrin has not looked away ...

