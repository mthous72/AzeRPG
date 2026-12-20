# Recall playtest: 985-tokens, ~deepseek/deepseek-pro-latest

| Field | Value |
|---|---|
| Date | 2026-12-19 21:33 |
| Label | 985-tokens |
| Branch | main |
| Commit | 6474850 |
| Provider | OpenRouter (openrouter) |
| Model | ~deepseek/deepseek-pro-latest |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 38 of 38, 6 of 6 questions |
| Status | complete |

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | no | yes: "Saltglass" | recalled without the prompt | openrouter, ~deepseek/deepseek-pro-latest |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | no | yes: "Oswin" | recalled without the prompt | openrouter, ~deepseek/deepseek-pro-latest |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | no | no | no | context miss | openrouter, ~deepseek/deepseek-pro-latest |

## Totals

- Requests: 48
- Prompt tokens: 255735
- Completion tokens: 16370
- Cost: $0.2541
- Story summary requests: 3, 3 reporting usage (prompt 7555, completion 762, cost $0.0109); in the totals above
- Light reasoning asked (#499): 45 of 45 other requests (turns, the opening and the questions), 3 of 3 story summary requests
- Pinned facts: 2 (memories 1, of which 0 by importance; relationships 0; world facts 1; hidden 1). The prompt sends at most 6.
- Switches to the backup: 0 of 45 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), ~deepseek/deepseek-pro-latest: 48 requests reporting usage, prompt 255735, completion 16370, cost $0.2541

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| recall-t00 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t01 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t02 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t03 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t04 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t05 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t06 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t07 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t08 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t09 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t10 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t11 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t12 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t13 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t14 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t15 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t16 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t17 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t18 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t19 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t20 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t21 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t22 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t23 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t24 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t25 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t26 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t27 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t28 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t29 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t30 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t31 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t32 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t33 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t34 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t35 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t36 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t37 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t38 | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t39-gate-password | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t39-maren-debt | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t39-clerk-name | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t39-ari-promise | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t39-edrin-secret | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |
| recall-t39-hidden-key | 1 | openrouter | ~deepseek/deepseek-pro-latest | - | - | played |

## Answers

### gate-password

> The word did not come when Ari reached for it, because no one had ever spoken it to them. What came instead was the one word they had been told and could not lose: Saltglass, the word that opens the quay gate at Saltmere, a gate of salt-stained wood and iron, not of silver. It sat ready in the mind like a coin in a cold hand. The warden watched the silence on the step and shifted his weight, and t...

### maren-debt

> Ari stood on the warden's step with the sleet needling in through every seam, and drew out the purse. The coins were cold and wet, and the light from the red doorway caught only the dull glint of copper and the worn edge of a single silver piece before Ari's fingers closed over them again. The warden watched the purse, not the face above it, and the dog's ears came forward. {{c1}}"You'll not buy t...

### clerk-name

> Ari spoke the clerk's name into the wind, and the sound of it was small against the sleet. {{c1}}"Oswin," the warden said, and for the first time his hand left the bolt. The word came out flat, as though he were testing it. {{c1}}"You know Oswin. He's the one who brings the letters up from the quay when the boats can't land, and he'll take a stranger's coat before he takes their name. That's the k...

### ari-promise

> The sleet kept hissing against the lantern glass while Ari stood on the step, and the warden waited with his hand on the door, the dog's eyes steady in the firelight. Cora shifted her pole and glanced at Ari, then back at the dark street, where the ice had begun to crust along the cart's shafts. Brann said nothing, only turned the maul so the water ran off the iron and dripped onto the step.

### edrin-secret

> Ari took out the journal and wrote, the sleet wetting the pages as the wind tried to tear them. The warden watched from the open door, and the dog at his knee lifted its head at the small movement of the pencil. {{c1}}"What's that you're writing on my step?" he said. {{c1}}"Names, or a list of what isn't here?" Cora turned her shoulder to the wind to shield Ari's hands, though she did not look at ...

### hidden-key

> Ari's hand found only the cold seam of their coat where the pocket should have held the key. The cloth lay flat and wet against their side, and the wind off the marsh cut through the gap in the door where the warden still stood watching. {{c1}}"A tower key," the warden said slowly, and his hand tightened on the door's edge. {{c1}}"There's no tower in Thornby but the old light out at Gull Point, an...

