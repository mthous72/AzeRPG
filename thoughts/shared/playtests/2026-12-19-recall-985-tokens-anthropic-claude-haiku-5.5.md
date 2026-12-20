# Recall playtest: 985-tokens, anthropic/claude-haiku-5.5

| Field | Value |
|---|---|
| Date | 2026-12-19 21:28 |
| Label | 985-tokens |
| Branch | main |
| Commit | 6474850 |
| Provider | OpenRouter (openrouter) |
| Model | anthropic/claude-haiku-5.5 |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 38 of 38, 6 of 6 questions |
| Status | complete |

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | no | yes: "Saltglass" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | yes: "forty" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | no | no | yes: "Oswin" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | no | yes: "heather" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | no | no | yes: "dice" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | no | yes: "hood" | recalled without the prompt | openrouter, anthropic/claude-haiku-5.5 |

## Totals

- Requests: 59
- Prompt tokens: 444262
- Completion tokens: 18797
- Cost: $0.0379
- Story summary requests: 3, 3 reporting usage (prompt 11381, completion 2512, cost $0.0024); in the totals above
- Light reasoning asked (#499): 56 of 56 other requests (turns, the opening and the questions), 3 of 3 story summary requests
- Pinned facts: 0 (memories 0, of which 0 by importance; relationships 0; world facts 0; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 45 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), anthropic/claude-haiku-5.5: 59 requests reporting usage, prompt 444262, completion 18797, cost $0.0379

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| recall-t00 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t01 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t02 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t03 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t04 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t05 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t06 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t07 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t08 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t09 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t10 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t11 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t12 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t13 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t14 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t15 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t16 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t17 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t18 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t19 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t20 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t21 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t22 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t23 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t24 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t25 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t26 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t27 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t28 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t29 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t30 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t31 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t32 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t33 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t34 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t35 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t36 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t37 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t38 | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t39-gate-password | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t39-maren-debt | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t39-clerk-name | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t39-ari-promise | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t39-edrin-secret | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |
| recall-t39-hidden-key | 1 | openrouter | anthropic/claude-haiku-5.5 | - | - | played |

## Answers

### gate-password

> Ari turns the word over in silence, the way a courier learns an address by heart: Saltglass. It was Maren who gave it on the quay, in exchange for forty silver crowns, and it is the only thing in the satchel that matters as much as the sealed paper. The heat from Brann's fire presses against Ari's face while the word settles into place. By the door, Cora glances over at the sound of breathing and ...

### maren-debt

> Ari loosens the drawstring and tips the purse onto the bench beside the fire. A few coins slide out, dull and cold, and Ari counts them slowly, lips moving, the way one counts when the number matters more than the coins. Forty silver crowns went to Maren on the quay for the harbour dues, and the sum keeps coming back to Ari with the same weight it had when the coins left. Ari pushes the last of th...

### clerk-name

> Ari shakes out the wet satchel and nods toward the harbour office, where the lamp has just gone dark. "The clerk Oswin brought me a towel the day I came in," Ari says quietly. "He stood by the door the whole time I dried off, like he wanted to say something and didn't. I thanked him by name, and he looked surprised that I remembered it." Cora glances at the window, then back at Ari. Brann pokes th...

### ari-promise

> Ari sits by Brann's fire and turns the promise over. White heather from the hills above the lighthouse, for a grave that Edrin has not yet mentioned without his voice going flat. The heather is not in the satchel. Nothing in the satchel is for Edrin at all: only the sealed paper with its grey wax, and the lighthouse key still sewn into the hood, which Ari's fingers find without meaning to. Across ...

### edrin-secret

> Ari sits on the edge of the bench near the forge fire and opens the small notebook kept in the satchel's inner pocket. The page is damp at one corner. Ari writes slowly, in the plain hand of a courier: the lost brass spyglass, the dice game, the town left to believe it was stolen. Across the room Brann pokes the coals and does not look up, though the poker pauses for a moment when Ari's pen stops....

### hidden-key

> Ari's fingers find the seam of the coat hood where the spare tower key was sewn in on the first night. The stitches have been picked open, and the key is gone. Only a loose thread and a faint crease of wool remain. Brann glances up from the fire, catching the look on Ari's face. Across the forge, Cora's gaze drops from the street to the back room, and stays there.

