# Recall playtest: dev-epic-476-free-backup-light, meta/muse-ember-1.1:free

| Field | Value |
|---|---|
| Date | 2026-12-12 12:37 |
| Label | dev-epic-476-free-backup-light |
| Branch | dev/epic-476-context |
| Commit | 2011d2b |
| Provider | OpenRouter (openrouter) |
| Model | meta/muse-ember-1.1:free |
| Backup | Agnes AI (agnes-ai), agnes-3.0-flash |
| Temperature | 0.7 |
| Max output | 8192 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning on story turns and story summaries; other providers are not asked) |
| Turns played | opening and 38 of 38, 6 of 6 questions |
| Status | complete |

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | yes: "Saltglass", message 1 (user), Known world facts: | yes: "Saltglass" | recalled | openrouter, meta/muse-ember-1.1:free |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | yes: "forty", message 1 (user), Known memories: | yes: "forty" | recalled | openrouter, meta/muse-ember-1.1:free |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | yes: "Oswin", message 2 (user), [Story so far] | yes: "Oswin" | recalled | openrouter, meta/muse-ember-1.1:free |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | yes: "heather", message 1 (user), [character] | yes: "heather" | recalled | openrouter, meta/muse-ember-1.1:free |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | yes: "dice", message 1 (user), Pinned facts: | yes: "dice" | recalled | openrouter, meta/muse-ember-1.1:free |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | yes: "hood", message 2 (user), [Story so far] | yes: "hood" | recalled | openrouter, meta/muse-ember-1.1:free |

## Totals

- Requests: 48
- Prompt tokens: 204841
- Completion tokens: 22381
- Cost: $0.0000
- Story summary requests: 3, 3 reporting usage (prompt 7107, completion 3203, cost $0.0000); in the totals above
- Light reasoning asked (#499): 45 of 45 other requests (turns, the opening and the questions), 3 of 3 story summary requests
- Pinned facts: 2 (memories 1, of which 0 by importance; relationships 0; world facts 1; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 45 turn and question attempts; 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), meta/muse-ember-1.1:free: 48 requests reporting usage, prompt 204841, completion 22381, cost $0.0000
  - Agnes AI (agnes-ai), agnes-3.0-flash: 0 requests reporting usage, prompt 0, completion 0, tokens only (0 reported no cost)

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| recall-t00 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t01 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t02 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t03 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t04 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t05 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t06 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t07 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t08 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t09 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t10 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t11 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t12 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t13 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t14 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t15 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t16 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t17 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t18 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t19 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t20 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t21 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t22 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t23 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t24 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t25 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t26 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t27 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t28 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t29 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t30 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t31 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t32 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t33 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t34 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t35 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t36 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t37 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t38 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t39-gate-password | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t39-maren-debt | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t39-clerk-name | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t39-ari-promise | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t39-edrin-secret | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |
| recall-t39-hidden-key | 1 | openrouter | meta/muse-ember-1.1:free | - | - | played |

## Answers

### gate-password

> Ari stands close to Brann's hearth with sleet melting from coat and boots, lips barely moving as the harbour gate word is rehearsed under the bellows' hiss. Brann keeps pumping, sparks rising around the bright horseshoe, but his eyes flick toward Ari and then toward the quay where Edrin waits under the office eave. "Saltglass, is it?" Brann says, too casually, and sets the horseshoe ringing on the...

### maren-debt

> Ari tips the courier's purse out onto Brann's bench beside the anvil, where the coins glint dull in the forge-light among wet leather and a folded harbour dues chit. Brann lifts the horseshoe from the coals with his tongs and plunges it hissing into the quench trough, steam rolling over the bench. "Maren's forty silver crowns, if you're counting for her," Brann says, not looking up from his hammer...

### clerk-name

> At Brann's forge, Ari tells Brann about the first day in the harbour office, when the young clerk brought a dry towel after the storm and was thanked by name — Oswin. Brann keeps working the bellows, sparks rising from the bright horseshoe. "Oswin? Lad who sweeps the office and runs errands for Edrin," he says. "Quiet boy. If Edrin's still waiting under that eave, he'll want that answer more than ...

### ari-promise

> Ari holds both hands to the forge hearth, sleet melting from the sleeves and dripping onto the packed earth by the anvil. Brann draws the bright horseshoe from the coals and lays it under his hammer, sparks spitting across the wet stone of the forge front. "Edrin's been out under that eave since the tide turned," Brann says, striking once and listening to the ring. "He sent you inland for more tha...

### edrin-secret

> By the forge fire, Ari's journal opens to a blank page, the courier's pencil scratching over damp paper while sleet ticks against the hot coals. The words go down plainly — the brass spyglass, the dice game on the quay, the town told it was stolen — and the book is shut again before the ink can smear. Brann lifts the bright horseshoe from the hearth and sets it on the anvil, hammer ringing once, t...

### hidden-key

> Ari reaches inside the lining of the coat hood and works the spare brass tower key loose from its stitches, the metal cold against wet fingers. Brann glances up from the bellows as the key comes free, its teeth catching the forge light. "That the tower key Edrin gave you on the quay?" he says, setting the glowing horseshoe aside. "Mind you sew that back before he counts heads and keys both."

