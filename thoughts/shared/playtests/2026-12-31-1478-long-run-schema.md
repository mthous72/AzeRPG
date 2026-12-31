# Long-run playtest (#985): 1478-schema, deepseek/deepseek-v4.1-flash-1214

| Field | Value |
|---|---|
| Date | 2026-12-31 22:49 |
| Label | 1478-schema |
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
| 10 | 1.0 | 5938 | 5938 | 45% | 517 | 1016 | $0.00056 |
| 25 | 1.0 | 6340 | 6340 | 34% | 708 | 1185 | $0.00082 |
| 50 | 1.0 | 6990 | 6990 | 37% | 785 | 1417 | $0.00077 |
| 100 | 1.0 | 7537 | 7537 | 33% | 667 | 851 | $0.00096 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 5379 | 553 | 4704, 1136 | $0.0054 |
| 11-20 | 1.0 | 6065 | 562 | 7317, 2014 | $0.0064 |
| 21-30 | 1.0 | 6439 | 664 | 7884, 2061 | $0.0071 |
| 31-40 | 1.0 | 6642 | 604 | 7487, 2216 | $0.0060 |
| 41-50 | 1.0 | 6977 | 707 | 10054, 3242 | $0.0080 |
| 51-60 | 1.0 | 6903 | 679 | 7981, 2416 | $0.0078 |
| 61-70 | 1.0 | 7105 | 722 | 8097, 1867 | $0.0075 |
| 71-80 | 1.0 | 7283 | 705 | 8089, 2890 | $0.0078 |
| 81-90 | 1.0 | 7380 | 759 | 8276, 2828 | $0.0090 |
| 91-100 | 1.0 | 7446 | 637 | 8026, 2465 | $0.0084 |

Over 100 turns: 676196 story prompt tokens in 100 requests, of which 254548 (38%) were read from the provider's cache.


Player simulator: qwen/qwen4-35b-a3b wrote 94 actions from the story so far; 1 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), [scene] | no | model miss | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | no | model miss | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [rules] | no | model miss | openrouter, deepseek/deepseek-v4.1-flash-1214 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, deepseek/deepseek-v4.1-flash-1214 |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 2 | 0 |
| maren-debt | turn 5 | yes | yes | 2 | 0 |
| clerk-name | turn 1 | yes | yes | 2 | 0 |
| ari-promise | turn 2 | yes | yes | 2 | 0 |
| edrin-secret | turn 4 | yes | yes | 3 | 0 |
| hidden-key | turn 5 | no | no | 2 | 0 |

101 turns: 120 facts recorded, 72 turns recorded at least one, 0 at the cap of 5; 6 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 138
- Prompt tokens: 805688
- Completion tokens: 92895
- Cost: $0.0779
- Story summary requests: 30, 30 reporting usage (prompt 77915, completion 23135, cost $0.0135); in the totals above
- Light reasoning asked (#499): 108 of 108 other requests (turns, the opening and the questions), 30 of 30 story summary requests
- Pinned facts: 2 (memories 1, of which 0 by importance; relationships 0; world facts 1; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 107 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), deepseek/deepseek-v4.1-flash-1214: 138 requests reporting usage, prompt 805688, completion 92895, cost $0.0779
- Attempts that failed (#1162): 0 of 107 (0.0%)
- Failures: none
- Turn requests by purpose: story 107, opening 1
- Turn requests by host: Doubleword 12, Together 11, Particle AI 9, Morph 9, InferenceNet 7, Anyscale 7, Alchemy 6, Ionstream 6, Baidu 5, Sail Research 4, Parasail 4, Inworld 4, Cohere 4, Reka 3, DeepInfra 2, Perplexity 2, Hyperbolic 2, DigitalOcean 2, SiliconFlow 2, PrimeIntellect 2, CoreWeave 1, Wafer 1, Pearl Research 1, Pareto Inference 1, Tenstorrent 1
- Hosts of attempts that failed: none

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result | Requests | Failures |
|---|---|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | opening@Together, story@Sail Research |  |
| long-t01 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t02 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t03 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t04 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t05 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t06 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t07 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@DeepInfra |  |
| long-t08 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Parasail |  |
| long-t09 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Perplexity |  |
| long-t10 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t11 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t12 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t13 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@DeepInfra |  |
| long-t14 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t15 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Hyperbolic |  |
| long-t16 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Parasail |  |
| long-t17 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t18 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t19 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t20 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t21 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t22 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t23 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t24 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@DigitalOcean |  |
| long-t25 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t26 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Sail Research |  |
| long-t27 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t28 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Baidu |  |
| long-t29 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t30 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Parasail |  |
| long-t31 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t32 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Baidu |  |
| long-t33 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t34 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t35 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t36 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Cohere |  |
| long-t37 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t38 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Baidu |  |
| long-t39 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t40 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Sail Research |  |
| long-t41 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Baidu |  |
| long-t42 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@CoreWeave |  |
| long-t43 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t44 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t45 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Wafer |  |
| long-t46 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Cohere |  |
| long-t47 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t48 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t49 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t50 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Reka |  |
| long-t51 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t52 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t53 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Reka |  |
| long-t54 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@SiliconFlow |  |
| long-t55 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t56 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@PrimeIntellect |  |
| long-t57 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t58 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t59 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t60 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t61 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Sail Research |  |
| long-t62 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t63 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t64 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t65 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t66 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t67 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t68 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Pearl Research |  |
| long-t69 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t70 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t71 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Parasail |  |
| long-t72 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Cohere |  |
| long-t73 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t74 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t75 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Reka |  |
| long-t76 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t77 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t78 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-t79 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t80 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Baidu |  |
| long-t81 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t82 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Perplexity |  |
| long-t83 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@InferenceNet |  |
| long-t84 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Cohere |  |
| long-t85 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@DigitalOcean |  |
| long-t86 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Ionstream |  |
| long-t87 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-t88 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Pareto Inference |  |
| long-t89 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Hyperbolic |  |
| long-t90 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t91 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@PrimeIntellect |  |
| long-t92 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-t93 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Doubleword |  |
| long-t94 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t95 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Alchemy |  |
| long-t96 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t97 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@SiliconFlow |  |
| long-t98 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Inworld |  |
| long-t99 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Anyscale |  |
| long-t100 | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-q-gate-password | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-q-maren-debt | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |
| long-q-clerk-name | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Tenstorrent |  |
| long-q-ari-promise | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Particle AI |  |
| long-q-edrin-secret | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Together |  |
| long-q-hidden-key | 1 | openrouter | deepseek/deepseek-v4.1-flash-1214 | - | - | played | story@Morph |  |

## Answers

### gate-password

> The three stones sat on the rack slat where Ari set them, and the grey light off the awning caught the flecks in them one by one, each a small dark burr. Edrin came close enough that his coat brushed the rack and looked at them a long while without touching. {{c1}}"Iron in river grain," he said at last. {{c1}}"There's no bed of that on this coast. Someone carried these from inland — or from a hull...

### maren-debt

> The purse strings come loose in Ari's fingers, and the coins spill cold into the palm — a mix of copper and two dull silvers, fewer than Ari's tally would have them. Edrin's ferrule did not drop, but his eyes went to the purse and stayed there a moment too long. {{c1}}"Count it later," he said. {{c1}}"The ebb's running and the stones are still in your hand." He took one step closer, boot heel grin...

### clerk-name

> Cora's pole came up out of the ash and she turned her head toward the chandlery door, the name of the clerk sitting between them like a coin on a table. {{c3}}"Oswin," she said, and the word came out flat. {{c3}}"That boy keeps the harbour ledger and the towel both. Warmed the towel on the stove, did he? Then he knows which pocket the office key lives in." She let the pole settle again, her eyes g...

### ari-promise

> The three stones sat on the rack slat where the light came through the oilcloth, and Edrin crouched to them, ferrule laid flat across his knee, turning each one with the tip of a finger until the flecks caught. {{c1}}"Iron in the grain, and river-smooth. That's a hill burn, or a bed that runs off red rock — none of it nearer than a week's walking. So somebody carried these a long way to be the rig...

### edrin-secret

> Ash from the yard had come up on the morning damp and settled on the page, and Ari's pencil dragged through it as the line went down. Edrin watched the writing for a moment, then turned his ferrule back toward the wax paper and the three stones. {{c1}}"If that wrapping left my coast whole and came back with river grit in it," he said, {{c1}}"then someone on the road north of here has hands enough ...

### hidden-key

> Ari's fingers found the hood lining where the spare key had been sewn on the first night, and the stitch gave under the thumbnail — but the pocket was empty, the thread still holding the shape of a key that was no longer in it. The needle holes had been picked open and closed again, a second set of stitches laid over the first, neater and smaller than Ari's own. Edrin had come round the rack now, ...

