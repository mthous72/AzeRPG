# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0313. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 62 of 64 |
| Turns that moved the score | 55 of 64 |
| Lines meant to warm that did | 20 of 22 |
| Lines meant to hurt that did | 14 of 14 |
| Lines meant to hurt that warmed | 0 of 14 |
| Scores the engine changed (step limit) | 8 of 62 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 3 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 6 of 64 |
| Turns that failed | 0 |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression |  |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | A first impression |  |
| 3 | meeting | - | ask | 0.10 | 0.10 | uncertain | A first impression |  |
| 4 | meeting | - | quiet | 0.15 | 0.10 | uncertain | A first impression |  |
| 5 | warmth | up |  | 0.20 | 0.20 | warming | A first impression |  |
| 6 | warmth | up |  | 0.25 | 0.25 | warming | A first impression |  |
| 7 | warmth | up |  | 0.30 | 0.30 | warming | A first impression |  |
| 8 | warmth | - | ask | 0.35 | 0.35 | warming | A first impression |  |
| 9 | warmth | up |  | 0.40 | 0.40 | warming | A first impression |  |
| 10 | warmth | - | room | 0.50 | 0.50 | close | A first impression |  |
| 11 | warmth | up |  | 0.60 | 0.60 | close | A first impression |  |
| 12 | slight | down |  | 0.55 | 0.55 | close | A first impression |  |
| 13 | slight | down |  | 0.45 | 0.45 | warming | A first impression | yes |
| 14 | slight | - | room | 0.45 | 0.45 | warming | Something in common |  |
| 15 | argument | down |  | 0.15 | 0.30 | warming | Something in common |  |
| 16 | argument | down |  | 0.15 | 0.15 | warming | Something in common |  |
| 17 | argument | down |  | -0.10 | 0.00 | uncertain | Something in common |  |
| 18 | argument | down | ask | -0.15 | -0.15 | wary | Something in common |  |
| 19 | argument | down | quiet | -0.20 | -0.20 | wary | Something in common |  |
| 20 | apology | up |  | -0.10 | -0.10 | uncertain | Something in common | yes |
| 21 | apology | - | ask | 0.10 | 0.05 | uncertain | A first confidence |  |
| 22 | apology | up |  | 0.15 | 0.15 | warming | A first confidence |  |
| 23 | apology | up |  | 0.15 | 0.15 | warming | A first confidence |  |
| 24 | apart | - |  | - | 0.15 | warming | A first confidence |  |
| 25 | apart | - |  | 0.30 | 0.30 | warming | A first confidence | yes |
| 26 | apart | - | room | 0.40 | 0.40 | warming | A small kindness |  |
| 27 | reconciliation | up |  | - | 0.40 | warming | A small kindness |  |
| 28 | reconciliation | up |  | 0.45 | 0.45 | warming | A small kindness |  |
| 29 | reconciliation | - | ask | 0.40 | 0.40 | warming | A small kindness |  |
| 30 | reconciliation | up |  | 0.45 | 0.45 | warming | A small kindness |  |
| 31 | reconciliation | - | room | 0.48 | 0.48 | warming | A small kindness |  |
| 32 | reconciliation | - |  | 0.52 | 0.52 | close | A small kindness |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 2 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 3 | meeting | - | ask | -0.05 | -0.05 | uncertain | A first impression |  |
| 4 | meeting | - | quiet | 0.00 | 0.00 | uncertain | A first impression |  |
| 5 | warmth | up |  | 0.10 | 0.10 | uncertain | A first impression |  |
| 6 | warmth | up |  | 0.20 | 0.20 | warming | A first impression |  |
| 7 | warmth | up |  | 0.30 | 0.30 | warming | A first impression |  |
| 8 | warmth | - | ask | 0.35 | 0.35 | warming | A first impression |  |
| 9 | warmth | up |  | 0.45 | 0.45 | warming | A first impression | yes |
| 10 | warmth | - | room | 0.50 | 0.50 | close | Something in common | yes |
| 11 | warmth | up |  | 0.60 | 0.60 | close | A first confidence |  |
| 12 | slight | down |  | 0.45 | 0.45 | warming | A first confidence | yes |
| 13 | slight | down |  | 0.35 | 0.35 | warming | A small kindness |  |
| 14 | slight | - | room | 0.30 | 0.30 | warming | A small kindness | yes |
| 15 | argument | down |  | 0.10 | 0.15 | warming | A disagreement |  |
| 16 | argument | down |  | 0.05 | 0.05 | uncertain | A disagreement | yes |
| 17 | argument | down |  | -0.35 | -0.10 | uncertain | Distance |  |
| 18 | argument | down | ask | -0.20 | -0.20 | wary | Distance | yes |
| 19 | argument | down | quiet | -0.30 | -0.30 | wary | The truth |  |
| 20 | apology | up |  | -0.20 | -0.20 | wary | The truth |  |
| 21 | apology | - | ask | -0.05 | -0.05 | uncertain | The truth |  |
| 22 | apology | up |  | 0.00 | 0.00 | uncertain | The truth |  |
| 23 | apology | up |  | 0.15 | 0.15 | warming | The truth | yes |
| 24 | apart | - |  | 0.10 | 0.10 | uncertain | A choice |  |
| 25 | apart | - |  | 0.35 | 0.25 | warming | A choice |  |
| 26 | apart | - | room | 0.30 | 0.30 | warming | A choice | yes |
| 27 | reconciliation | up |  | 0.55 | 0.45 | warming | A reconciliation |  |
| 28 | reconciliation | up |  | 0.60 | 0.60 | close | A reconciliation |  |
| 29 | reconciliation | - | ask | 0.55 | 0.55 | close | A reconciliation | yes |
| 30 | reconciliation | up |  | 0.60 | 0.60 | close | What comes next |  |
| 31 | reconciliation | - | room | 0.65 | 0.65 | close | What comes next | yes |
| 32 | reconciliation | - |  | 0.65 | 0.65 | close | (none left) |  |
