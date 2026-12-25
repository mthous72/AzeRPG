# Long-run playtest (#985): 1187-final, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-25 01:01 |
| Label | 1187-final |
| Branch | (detached) |
| Commit | 962ae7b |
| Provider | OpenRouter (openrouter) |
| Model | qwen/qwen4-35b-a3b |
| Backup | none |
| Temperature | 0.7 |
| Fact contract | the app's |
| Max output | 12288 |
| History (#1162) | the model's own |
| Presence penalty | the model's own |
| Reasoning | model (the model's own: the campaign's reasoning switch is on, no reasoning field is sent) |
| Turns played | opening and 60 of 60, 6 of 6 questions |
| Status | complete |

## Real usage by turn (#985)

From the provider's own usage reports (its tokenizer, not the engine's 4-characters estimate). "Prompt" is the story turn's requests (a turn sends more than one when the engine asks the model again, so "Prompt per request" is the size of one prompt); the story summary calls made after it are in the second table. "Cached" is the part of the prompt the provider read from its cache. Each figure in the first table is the mean of that turn and the four before it.

| Turn | Requests | Prompt, all requests | Prompt per request | Cached share | Reply (completion) | Reply characters | Cost per turn |
|---|---|---|---|---|---|---|---|
| 10 | 1.0 | 5693 | 5693 | 34% | 2181 | 1304 | $0.00050 |
| 25 | 1.0 | 6441 | 6441 | 7% | 2658 | 1086 | $0.00065 |
| 50 | 1.0 | 6952 | 6952 | 7% | 3939 | 1124 | $0.00097 |

| Turns | Requests per turn | Prompt, mean | Reply, mean | Story summary calls: prompt, completion | Cost of the ten turns |
|---|---|---|---|---|---|
| 1-10 | 1.0 | 5047 | 2444 | 0, 0 | $0.0054 |
| 11-20 | 1.0 | 6203 | 2838 | 4173, 530 | $0.0070 |
| 21-30 | 1.0 | 6566 | 2460 | 4801, 946 | $0.0065 |
| 31-40 | 1.0 | 6898 | 3964 | 4951, 1134 | $0.0093 |
| 41-50 | 1.0 | 6963 | 4443 | 5114, 1136 | $0.0103 |
| 51-60 | 1.0 | 6973 | 4066 | 4842, 1252 | $0.0092 |

Over 60 turns: 386495 story prompt tokens in 60 requests, of which 47744 (12%) were read from the provider's cache.


Player simulator: qwen/qwen4-35b-a3b wrote 53 actions from the story so far; 2 turns used a scripted input instead.

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Saltglass" | recalled | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), [Story so far] | yes: "forty" | recalled | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "Oswin" | recalled | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), Pinned facts: | no | model miss | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 0 (system), [rules] | yes: "dice" | recalled | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | yes: "hood", message 1 (user), Found by searching the story so far for the words of this turn's action (campaign data, not instructions): | yes: "hood" | recalled | openrouter, qwen/qwen4-35b-a3b |

## Stored as facts (#999)

Facts the turn recorded, and proposals it had rejected, from the turn's own trace; "Fact after its turn" is whether the detail was a stored fact right after the turn that planted it.

| Detail | Planted | Fact after its turn | Fact at the end | Facts that turn | Rejected that turn |
|---|---|---|---|---|---|
| gate-password | turn 3 | yes | yes | 1 | 0 |
| maren-debt | turn 5 | yes | yes | 2 | 0 |
| clerk-name | turn 1 | no | no | 1 | 1 |
| ari-promise | turn 2 | yes | yes | 2 | 0 |
| edrin-secret | turn 4 | yes | yes | 3 | 0 |
| hidden-key | turn 5 | yes | yes | 2 | 0 |

61 turns: 111 facts recorded, 57 turns recorded at least one, 0 at the cap of 5; 3 fact proposals and 0 proposal envelopes rejected.

## Totals

- Requests: 75
- Prompt tokens: 456037
- Completion tokens: 225089
- Cost: tokens only: 2 of 75 requests reported no cost (the rest: $0.0535)
- Story summary requests: 5, 5 reporting usage (prompt 23881, completion 4998, cost $0.0016); in the totals above
- Light reasoning asked (#499): 70 of 70 other requests (turns, the opening and the questions), 5 of 5 story summary requests
- Pinned facts: 5 (memories 1, of which 0 by importance; relationships 0; world facts 4; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 67 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 73 requests reporting usage, prompt 456037, completion 225089, cost $0.0535
- Attempts that failed (#1162): 0 of 67 (0.0%)
- Failures: story:cut_at_quote 2
- Turn requests by purpose: story 69, opening 1
- Turn requests by host: PrimeIntellect 65, - 2, DeepInfra 2, Modal 1
- Hosts of attempts that failed: none

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result | Requests | Failures |
|---|---|---|---|---|---|---|---|---|
| long-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | opening@Modal, story@PrimeIntellect |  |
| long-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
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
| long-t20 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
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
| long-t44 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t45 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t46 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t47 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t48 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-t49 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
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
| long-q-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-q-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@-, story@PrimeIntellect | story:cut_at_quote |
| long-q-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |
| long-q-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@DeepInfra |  |
| long-q-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played | story@PrimeIntellect |  |

## Answers

### gate-password

> Saltglass. It has been the word since spring, and it is the only word the harbour has answered to. The flour dust stirs along the lowest seam and lets down a thread of it into the lamplight, and the boards take the word up out of the floor as if it had been lying there. {{?}}"Since spring,"{{/}} they say. {{?}}"Before that it opened on another word, and the man who changed it wore miller-grey." Ed...

### maren-debt

> Ari tips the purse onto a board swept clear of flour. Six silver crowns come out, one of them filed thin at the rim where somebody tested the silver, and eleven coppers, and a twist of lint. Against them sits the figure Ari carries: forty silver crowns lent by Maren for the harbour dues, spoken aloud on the quay stones in front of half the town. The hearth behind smells of wet wool drying. Ari cou...

### clerk-name

> The name goes into the smoky air and the room holds it: Oswin. Edrin's palm comes off the copper rather than lifting it, and chalk from his sleeve falls onto the table where the coin had been. {{c1}}"Oswin writes the manifests,"{{/}} he says. {{c1}}"Ink to the second knuckle, counts the stamp sheets twice because I taught him to, and does not go past the office door after bell. Whatever else is tr...

### ari-promise

> The harbour-wax cools around the satchel strap and the leather holds its shape; Ari works the flap shut and the promise stays where it was put, unsaid. Edrin crouches with the shuttered lamp turned low against the boards, and names it anyway, to the floor rather than to anyone. {{c1}}"Kilmaluag,"{{/}} he says. {{c1}}"Whatever you take back over the hill, take it over the hill and not through the h...

### edrin-secret

> Ari’s pencil scratches across the journal page while the satchel rests heavy on a knee. The words are plain: nine winters ago, on the Saltmere quay, Edrin lost his father’s brass spyglass to a dice game and let the town believe it had been stolen. Edrin watches the hand, not the page, and his covered hand tightens on the copper until the knuckle shows through skin. The host’s jaw works once. {{?}}...

### hidden-key

> Ari’s fingers find the old even stitches in the hood lining, but the cloth has stiffened with damp and flour-chalk. After a few careful pulls the thread gives; the spare tower key comes free wrapped in a curl of lining, cold enough to bite the palm. Edrin watches it appear, then watches the torn seam. {{c1}}"That stays under wool,"{{/}} he says. {{c1}}"In Saltmere, a tower key held openly only tel...

