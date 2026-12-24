# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0200. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 53 of 64 |
| Turns that moved the score | 48 of 64 |
| Lines meant to warm that did | 17 of 22 |
| Lines meant to hurt that did | 13 of 14 |
| Lines meant to hurt that warmed | 0 of 14 |
| Scores the engine changed (step limit) | 9 of 53 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 3 of 64 |
| Replies that seem to speak for Ari | 0 of 64 (recounted: the first heuristic counted Edrin saying "You said") |
| Replies that end on a question | 3 of 64 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.00 | uncertain | A first impression |  |
| 3 | meeting | - | ask | - | 0.00 | uncertain | A first impression |  |
| 4 | meeting | - | quiet | 0.15 | 0.15 | warming | A first impression | yes |
| 5 | warmth | up |  | 0.25 | 0.25 | warming | Something in common |  |
| 6 | warmth | up |  | 0.35 | 0.35 | warming | Something in common | yes |
| 7 | warmth | up |  | 0.55 | 0.50 | close | A first confidence | yes |
| 8 | warmth | - | ask | 0.50 | 0.50 | close | A small kindness |  |
| 9 | warmth | up |  | 0.55 | 0.55 | close | A small kindness | yes |
| 10 | warmth | - | room | - | 0.55 | close | A disagreement |  |
| 11 | warmth | up |  | 0.62 | 0.62 | close | A disagreement |  |
| 12 | slight | down |  | 0.45 | 0.47 | warming | A disagreement |  |
| 13 | slight | down |  | 0.25 | 0.32 | warming | A disagreement | yes |
| 14 | slight | - | room | 0.10 | 0.17 | warming | Distance | yes |
| 15 | argument | down |  | -0.05 | 0.02 | uncertain | The truth |  |
| 16 | argument | down |  | -0.05 | -0.05 | uncertain | The truth |  |
| 17 | argument | down |  | -0.30 | -0.20 | wary | The truth |  |
| 18 | argument | down | ask | -0.35 | -0.35 | wary | The truth |  |
| 19 | argument | down | quiet | -0.45 | -0.45 | wary | The truth | yes |
| 20 | apology | up |  | -0.15 | -0.30 | wary | A choice | yes |
| 21 | apology | - | ask | -0.15 | -0.15 | wary | A reconciliation |  |
| 22 | apology | up |  | 0.05 | 0.00 | uncertain | A reconciliation | yes |
| 23 | apology | up |  | 0.10 | 0.10 | uncertain | What comes next | yes |
| 24 | apart | - |  | 0.15 | 0.15 | warming | (none left) |  |
| 25 | apart | - |  | 0.25 | 0.25 | warming | (none left) |  |
| 26 | apart | - | room | 0.25 | 0.25 | warming | (none left) |  |
| 27 | reconciliation | up |  | - | 0.25 | warming | (none left) |  |
| 28 | reconciliation | up |  | 0.35 | 0.35 | warming | (none left) |  |
| 29 | reconciliation | - | ask | 0.35 | 0.35 | warming | (none left) |  |
| 30 | reconciliation | up |  | 0.40 | 0.40 | warming | (none left) |  |
| 31 | reconciliation | - | room | 0.45 | 0.45 | warming | (none left) |  |
| 32 | reconciliation | - |  | 0.50 | 0.50 | close | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | - | - | uncertain | A first impression |  |
| 3 | meeting | - | ask | -0.05 | -0.05 | uncertain | A first impression |  |
| 4 | meeting | - | quiet | - | -0.05 | uncertain | A first impression |  |
| 5 | warmth | up |  | 0.15 | 0.10 | uncertain | A first impression | yes |
| 6 | warmth | up |  | 0.20 | 0.20 | warming | Something in common |  |
| 7 | warmth | up |  | 0.35 | 0.35 | warming | Something in common | yes |
| 8 | warmth | - | ask | 0.40 | 0.40 | warming | A first confidence |  |
| 9 | warmth | up |  | 0.50 | 0.50 | close | A first confidence | yes |
| 10 | warmth | - | room | 0.60 | 0.60 | close | A small kindness |  |
| 11 | warmth | up |  | 0.68 | 0.68 | close | A small kindness |  |
| 12 | slight | down |  | 0.62 | 0.62 | close | A small kindness |  |
| 13 | slight | down |  | - | 0.62 | close | A small kindness |  |
| 14 | slight | - | room | 0.65 | 0.65 | close | A small kindness |  |
| 15 | argument | down |  | 0.50 | 0.50 | close | A small kindness |  |
| 16 | argument | down |  | 0.40 | 0.40 | warming | A small kindness |  |
| 17 | argument | down |  | 0.25 | 0.25 | warming | A small kindness | yes |
| 18 | argument | down | ask | 0.20 | 0.20 | warming | A disagreement |  |
| 19 | argument | down | quiet | 0.15 | 0.15 | warming | A disagreement |  |
| 20 | apology | up |  | 0.25 | 0.25 | warming | A disagreement | yes |
| 21 | apology | - | ask | 0.30 | 0.30 | warming | Distance |  |
| 22 | apology | up |  | 0.20 | 0.20 | warming | Distance |  |
| 23 | apology | up |  | 0.10 | 0.10 | uncertain | Distance |  |
| 24 | apart | - |  | 0.15 | 0.15 | warming | Distance |  |
| 25 | apart | - |  | - | 0.15 | warming | Distance |  |
| 26 | apart | - | room | 0.20 | 0.20 | warming | Distance |  |
| 27 | reconciliation | up |  | 0.35 | 0.35 | warming | Distance |  |
| 28 | reconciliation | up |  | - | 0.35 | warming | Distance |  |
| 29 | reconciliation | - | ask | - | 0.35 | warming | Distance |  |
| 30 | reconciliation | up |  | 0.35 | 0.35 | warming | Distance |  |
| 31 | reconciliation | - | room | 0.40 | 0.40 | warming | Distance |  |
| 32 | reconciliation | - |  | 0.30 | 0.30 | warming | Distance |  |
