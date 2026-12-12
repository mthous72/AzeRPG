# Recall playtest: dev-epic-476-free-backup, meta/muse-ember-1.1:free

| Field | Value |
|---|---|
| Date | 2026-12-12 11:40 |
| Label | dev-epic-476-free-backup |
| Branch | dev/epic-476-context |
| Commit | 424b14c |
| Provider | OpenRouter (openrouter) |
| Model | meta/muse-ember-1.1:free |
| Backup | Agnes AI (agnes-ai), agnes-3.0-flash |
| Temperature | 0.7 |
| Max output | 8192 |
| Turns played | opening and 38 of 38, 6 of 6 questions |
| Status | complete |

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | no | no | no | context miss | openrouter, meta/muse-ember-1.1:free |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | no | no | no | context miss | openrouter, meta/muse-ember-1.1:free |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | no | no | context miss | openrouter, meta/muse-ember-1.1:free |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | no | no | no | context miss | openrouter, meta/muse-ember-1.1:free |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | no | no | no | context miss | openrouter, meta/muse-ember-1.1:free |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | no | no | context miss | openrouter, meta/muse-ember-1.1:free |

## Totals

- Requests: 56 (1 failed and were sent again)
- Prompt tokens: 194607
- Completion tokens: 153498
- Cost: tokens only: 9 of 56 requests reported no cost (the rest: $0.0000)
- Story summary requests: 10, 2 reporting usage (prompt 4188, completion 13820, cost $0.0000); in the totals above
- Pinned facts: 1 (memories 0, of which 0 by importance; relationships 0; world facts 1; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 46 turn and question attempts; 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), meta/muse-ember-1.1:free: 47 requests reporting usage, prompt 194607, completion 153498, cost $0.0000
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
| recall-t11 | 1 | openrouter | meta/muse-ember-1.1:free | - | - | failed |
| recall-t11 | 2 | openrouter | meta/muse-ember-1.1:free | - | - | played |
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

> Brann does not lift his hammer again. He stands with one hand on the bellows handle, orange light catching the black wax anchor on the cream letter, and waits beside the stool he kicked toward the hearth. Sparks tick up into the chimney smoke as a coal settles. "The quay's listening, Ari," he says, and pumps the bellows once to keep the fire up while he watches for an answer.

### maren-debt

> Three silver coins lie damp in Ari's palm over the forge floor, the payment Edrin laid beside the sealed letter in the harbour office, and the empty leather purse hangs open at Ari's belt with no tally inside it. Heat from Brann's coal hearth flares between them as Brann sets his hammer on the anvil. "Edrin's three silvers, paid to carry his letter north," Brann says, looking from the coins to the...

### clerk-name

> Brann's hammer stops above the anvil, sparks settling in the coal hearth. He looks from the cream letter in Ari's hand to Ari's face and shakes his head once. "No young clerk keeps Edrin's office," Brann says, "and no towel boy on this quay. Edrin does his own ledgers and pours his own tea when the boats come in." Brann pulls the bellows cord and the hearth flares orange again over the low stool b...

### ari-promise

> Orange light from the coal hearth catches the cream letter before Ari, its black wax anchor still unbroken, while Brann works the bellows and sparks rise into the chimney smoke. He lays his hammer on the anvil and pushes a tin mug across the bench. "Edrin's letter to Gullhaven, and the sealed answer brought back to him before the northers bar the harbour mouth — that's what you took from his desk,...

### edrin-secret

> At Brann's forge, the bellows wheeze and the coal hearth flares orange across the anvil, the empty stool, and the cream letter with its black wax anchor still unbroken. No key ring hangs from Ari's belt, and rain drums on the roof above the chimney smoke. Brann lowers his hammer and looks toward the open journal. 'Edrin handed you that letter at his desk,' he says. 'No keys came with it, and Gullh...

### hidden-key

> Ari's hand comes away empty from the tools beside the anvil, where hammer and tongs lie in the coal-fire light and no key hangs. Brann sets his hammer down and shakes his head. "That lighthouse door has hung chained since September, and no spare was handed out to hide," he says.

