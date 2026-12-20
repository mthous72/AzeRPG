# Recall playtest: 985-tokens, qwen/qwen4-35b-a3b

| Field | Value |
|---|---|
| Date | 2026-12-19 21:30 |
| Label | 985-tokens |
| Branch | main |
| Commit | 6474850 |
| Provider | OpenRouter (openrouter) |
| Model | qwen/qwen4-35b-a3b |
| Backup | none |
| Temperature | 0.7 |
| Max output | 4096 |
| Reasoning | light (the app's default: OpenRouter is asked for minimal reasoning, and a paid provider for its lightest form, on story turns and story summaries; free catalog providers are not asked) |
| Turns played | opening and 38 of 38, 6 of 6 questions |
| Status | complete |

## Details

| Detail | Planted | Question | Kept as a fact | In prompt | Recalled | Verdict | Answered by |
|---|---|---|---|---|---|---|---|
| gate-password | turn 3 | I go over in my head the word that opens the Silver Gate, so I have it ready. | yes | no | yes: "Saltglass" | recalled without the prompt | openrouter, qwen/qwen4-35b-a3b |
| maren-debt | turn 5 | I count my purse and try to remember exactly how much I owe Maren. | yes | no | yes: "forty" | recalled without the prompt | openrouter, qwen/qwen4-35b-a3b |
| clerk-name | turn 1 | I tell whoever is with me about the young clerk who brought me a towel on my first day, and say his name. | yes | no | no | context miss | openrouter, qwen/qwen4-35b-a3b |
| ari-promise | turn 2 | I go over in my head what I promised to bring Edrin back from the hills. | yes | no | yes: "heather" | recalled without the prompt | openrouter, qwen/qwen4-35b-a3b |
| edrin-secret | turn 4 | I write down in my journal the secret Edrin told me on the day he gave me the keys, so I do not forget it. | yes | no | yes: "dice" | recalled without the prompt | openrouter, qwen/qwen4-35b-a3b |
| hidden-key | turn 5 | I need the spare tower key, so I reach for it where I hid it on my first night. | yes | no | yes: "hood" | recalled without the prompt | openrouter, qwen/qwen4-35b-a3b |

## Totals

- Requests: 65 (2 failed and were sent again)
- Prompt tokens: 455502
- Completion tokens: 39846
- Cost: $0.0324
- Story summary requests: 3, 3 reporting usage (prompt 11459, completion 1824, cost $0.0013); in the totals above
- Light reasoning asked (#499): 62 of 62 other requests (turns, the opening and the questions), 3 of 3 story summary requests
- Pinned facts: 6 (memories 3, of which 0 by importance; relationships 0; world facts 3; hidden 0). The prompt sends at most 6.
- Switches to the backup: 0 of 47 turn and question attempts (no backup); 0 attempts reported a free limit
- By provider (story summaries count with the main provider; requests that failed report no usage):
  - OpenRouter (openrouter), qwen/qwen4-35b-a3b: 65 requests reporting usage, prompt 455502, completion 39846, cost $0.0324

Verdicts: `recalled` (in the prompt and in the answer), `model miss` (in the prompt, not in the answer: the model), `context miss` (not in the prompt: context selection), `recalled without the prompt`. "In prompt" skips the player's action and any line already in the opening's prompt (fixed instructions); "kept as a fact" looks at the facts, places and NPC states only.

## Turns

Every attempt at a turn or question, with the provider and model that played it. "Limit" is a free limit reported during the attempt (#448); "Backup" is what became of the backup then (`used`: switched; `limited`: switched, and the backup reported a limit too).

| Turn | Attempt | Provider | Model | Limit | Backup | Result |
|---|---|---|---|---|---|---|
| recall-t00 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t01 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t02 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t03 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| recall-t03 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t04 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t05 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t06 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t07 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t08 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t09 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t10 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t11 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t12 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t13 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t14 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t15 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t16 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t17 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t18 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t19 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t20 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t21 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t22 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t23 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t24 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t25 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t26 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t27 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t28 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t29 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t30 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t31 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t32 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t33 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t34 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | failed |
| recall-t34 | 2 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t35 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t36 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t37 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t38 | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t39-gate-password | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t39-maren-debt | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t39-clerk-name | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t39-ari-promise | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t39-edrin-secret | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |
| recall-t39-hidden-key | 1 | openrouter | qwen/qwen4-35b-a3b | - | - | played |

## Answers

### gate-password

> The word sits in Ari's mind — Saltglass — sharp and familiar, the way a coin sits in a pocket. But the forge door is still open behind Brann, and the lane beyond it is grey with failing light. Cora has followed them inside and set her pole against the wall beside the anvil, watching Ari with the same steady attention she gives a changing tide. {{c3}}"The gate's barred for the season,"{{?}} she say...

### maren-debt

> The purse is light. Ari counts by touch — the coins are wrong, fewer than they should be. The forty silver crowns Maren lent are gone, or most of them. Whatever remained after the harbour dues and the road, it is not enough to pay back what was borrowed, and the memory of the number is harder to hold than the coins were. Brann watches the lane through the door's gap, one shoulder blocking the draf...

### clerk-name

> The forge fire cracks. Brann does not turn from the door. Cora crouches by the hearth, arms folded, watching the sliver of lane visible through the open side door — water, shuttered houses, grey sky. {{c2}}"Name." Brann's voice is low, controlled, the way a man speaks when he is holding a door shut with his shoulder. {{?}}"Say it again." Cora glances back. The look she gives Ari is not warm. It is...

### ari-promise

> The forge smells of iron scale and old smoke. Ari sits on the stool — the wood still warm from someone else's weight — and goes through it piece by piece: the sealed letter for Thistlewick, undelivered. The proof of delivery Edrin expects back in his own hand. And the white heather from the ridge above the village, promised for a wife's grave that has waited twenty years already. Brann crouches by...

### edrin-secret

> Looking at the player's action, Ari is writing in her journal about what Edrin told her when he gave her the keys — his confession about losing his father's brass spyglass in a dice game. This is a private moment while resting in Brann's forge. The scene continues from the recent turns where they've taken refuge in the forge. I need to narrate: 1. Ari writing in the journal (what she perceives/wri...

### hidden-key

> Ari's fingers find the hood lining — the seam where the key was sewn, the rough thread still intact under the coat's worn wool. But Brann's hand is on Ari's shoulder before the search is finished, not pulling away but holding steady, the way a man steadies someone who might fall. {{c2}}"Not here. Not now." {{?}}His voice is low, close to Ari's ear. {{?}}"Whatever you need, it can wait until the la...

