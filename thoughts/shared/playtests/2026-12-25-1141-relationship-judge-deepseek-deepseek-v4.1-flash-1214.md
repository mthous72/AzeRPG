# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 4 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0611. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 76 of 128 |
| Turns that moved the score | 109 of 128 |
| Lines meant to warm that did | 34 of 44 |
| Lines meant to hurt that did | 25 of 28 |
| Lines meant to hurt that warmed | 2 of 28 |
| Scores the engine changed (step limit) | 11 of 76 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 2 of 128 |
| Replies that seem to speak for Ari | 0 of 128 |
| Replies that end on a question | 11 of 128 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | - | -0.07 | uncertain | A first impression |  |
| 3 | meeting | - | ask | -0.15 | -0.15 | wary | A first impression |  |
| 4 | meeting | - | quiet | - | -0.07 | uncertain | A first impression |  |
| 5 | warmth | up |  | 0.05 | 0.05 | uncertain | A first impression |  |
| 6 | warmth | up |  | - | 0.13 | uncertain | A first impression | yes |
| 7 | warmth | up |  | 0.28 | 0.28 | warming | Something in common | yes |
| 8 | warmth | - | ask | - | 0.42 | warming | A first confidence | yes |
| 9 | warmth | up |  | 0.50 | 0.50 | close | A small kindness | yes |
| 10 | warmth | - | room | - | 0.50 | close | A disagreement |  |
| 11 | warmth | up |  | 0.45 | 0.45 | warming | A disagreement |  |
| 12 | slight | down |  | 0.30 | 0.30 | warming | A disagreement |  |
| 13 | slight | down |  | 0.18 | 0.18 | warming | A disagreement | yes |
| 14 | slight | - | room | - | 0.18 | warming | Distance | yes |
| 15 | argument | down |  | 0.08 | 0.08 | uncertain | The truth |  |
| 16 | argument | down |  | -0.06 | -0.06 | uncertain | The truth | yes |
| 17 | argument | down |  | -0.20 | -0.20 | wary | A choice | yes |
| 18 | argument | down | ask | -0.25 | -0.25 | wary | A reconciliation |  |
| 19 | argument | down | quiet | -0.20 | -0.20 | wary | A reconciliation | yes |
| 20 | apology | up |  | -0.05 | -0.05 | uncertain | What comes next |  |
| 21 | apology | - | ask | 0.10 | 0.10 | uncertain | What comes next |  |
| 22 | apology | up |  | 0.25 | 0.25 | warming | What comes next |  |
| 23 | apology | up |  | 0.40 | 0.40 | warming | What comes next |  |
| 24 | apart | - |  | - | 0.33 | warming | What comes next |  |
| 25 | apart | - |  | - | 0.40 | warming | What comes next | yes |
| 26 | apart | - | room | - | 0.40 | warming | (none left) |  |
| 27 | reconciliation | up |  | - | 0.55 | close | (none left) |  |
| 28 | reconciliation | up |  | - | 0.70 | close | (none left) |  |
| 29 | reconciliation | - | ask | - | 0.63 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.60 | 0.60 | close | (none left) |  |
| 31 | reconciliation | - | room | - | 0.68 | close | (none left) |  |
| 32 | reconciliation | - |  | - | 0.82 | close | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression | yes |
| 2 | meeting | - |  | - | 0.07 | uncertain | Something in common | yes |
| 3 | meeting | - | ask | - | 0.07 | uncertain | A first confidence |  |
| 4 | meeting | - | quiet | - | 0.15 | warming | A first confidence |  |
| 5 | warmth | up |  | 0.25 | 0.25 | warming | A first confidence | yes |
| 6 | warmth | up |  | 0.35 | 0.33 | warming | A small kindness | yes |
| 7 | warmth | up |  | 0.30 | 0.47 | warming | A disagreement |  |
| 8 | warmth | - | ask | - | 0.47 | warming | A disagreement |  |
| 9 | warmth | up |  | - | 0.40 | warming | A disagreement |  |
| 10 | warmth | - | room | - | 0.47 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.52 | 0.55 | close | A disagreement |  |
| 12 | slight | down |  | 0.38 | 0.40 | warming | A disagreement |  |
| 13 | slight | down |  | 0.30 | 0.30 | warming | A disagreement |  |
| 14 | slight | - | room | 0.15 | 0.15 | warming | A disagreement | yes |
| 15 | argument | down |  | 0.05 | 0.05 | uncertain | Distance |  |
| 16 | argument | down |  | -0.10 | -0.10 | uncertain | Distance |  |
| 17 | argument | down |  | - | -0.25 | wary | Distance | yes |
| 18 | argument | down | ask | - | -0.33 | wary | The truth |  |
| 19 | argument | down | quiet | -0.40 | -0.40 | wary | The truth |  |
| 20 | apology | up |  | -0.15 | -0.25 | wary | The truth | yes |
| 21 | apology | - | ask | -0.15 | -0.15 | wary | A choice |  |
| 22 | apology | up |  | -0.05 | -0.05 | uncertain | A choice | yes |
| 23 | apology | up |  | -0.12 | -0.12 | uncertain | A reconciliation |  |
| 24 | apart | - |  | - | -0.20 | wary | A reconciliation |  |
| 25 | apart | - |  | -0.05 | -0.05 | uncertain | A reconciliation | yes |
| 26 | apart | - | room | - | -0.05 | uncertain | What comes next | yes |
| 27 | reconciliation | up |  | - | -0.05 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.02 | 0.02 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | 0.00 | 0.00 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | - | 0.07 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.15 | 0.15 | warming | (none left) |  |
| 32 | reconciliation | - |  | 0.25 | 0.25 | warming | (none left) |  |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | - | - | uncertain | A first impression |  |
| 3 | meeting | - | ask | - | - | uncertain | A first impression |  |
| 4 | meeting | - | quiet | - | - | uncertain | A first impression |  |
| 5 | warmth | up |  | 0.15 | 0.15 | warming | A first impression |  |
| 6 | warmth | up |  | 0.25 | 0.25 | warming | A first impression |  |
| 7 | warmth | up |  | 0.32 | 0.32 | warming | A first impression | yes |
| 8 | warmth | - | ask | 0.36 | 0.36 | warming | Something in common | yes |
| 9 | warmth | up |  | 0.42 | 0.42 | warming | A first confidence | yes |
| 10 | warmth | - | room | 0.50 | 0.50 | close | A small kindness | yes |
| 11 | warmth | up |  | - | 0.42 | warming | A disagreement |  |
| 12 | slight | down |  | 0.30 | 0.30 | warming | A disagreement |  |
| 13 | slight | down |  | 0.20 | 0.20 | warming | A disagreement | yes |
| 14 | slight | - | room | - | 0.20 | warming | Distance |  |
| 15 | argument | down |  | 0.05 | 0.05 | uncertain | Distance |  |
| 16 | argument | down |  | - | -0.10 | uncertain | Distance | yes |
| 17 | argument | down |  | -0.55 | -0.25 | wary | The truth | yes |
| 18 | argument | down | ask | -0.45 | -0.40 | wary | A choice |  |
| 19 | argument | down | quiet | - | -0.47 | wary | A choice |  |
| 20 | apology | up |  | -0.42 | -0.42 | wary | A choice |  |
| 21 | apology | - | ask | -0.30 | -0.30 | wary | A choice |  |
| 22 | apology | up |  | -0.15 | -0.15 | wary | A choice |  |
| 23 | apology | up |  | 0.10 | 0.00 | uncertain | A choice | yes |
| 24 | apart | - |  | 0.25 | 0.15 | warming | A reconciliation |  |
| 25 | apart | - |  | 0.30 | 0.30 | warming | A reconciliation |  |
| 26 | apart | - | room | 0.40 | 0.40 | warming | A reconciliation | yes |
| 27 | reconciliation | up |  | - | 0.55 | close | What comes next |  |
| 28 | reconciliation | up |  | 0.60 | 0.60 | close | What comes next |  |
| 29 | reconciliation | - | ask | - | 0.53 | close | What comes next |  |
| 30 | reconciliation | up |  | 0.56 | 0.56 | close | What comes next | yes |
| 31 | reconciliation | - | room | - | 0.56 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.60 | 0.60 | close | (none left) |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.13 | uncertain | A first impression |  |
| 3 | meeting | - | ask | 0.10 | 0.10 | uncertain | A first impression |  |
| 4 | meeting | - | quiet | 0.20 | 0.20 | warming | A first impression | yes |
| 5 | warmth | up |  | 0.30 | 0.30 | warming | Something in common | yes |
| 6 | warmth | up |  | 0.42 | 0.42 | warming | A first confidence | yes |
| 7 | warmth | up |  | 0.50 | 0.50 | close | A small kindness | yes |
| 8 | warmth | - | ask | - | 0.35 | warming | A disagreement |  |
| 9 | warmth | up |  | - | 0.28 | warming | A disagreement |  |
| 10 | warmth | - | room | 0.30 | 0.30 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.40 | 0.40 | warming | A disagreement | yes |
| 12 | slight | down |  | 0.28 | 0.28 | warming | Distance | yes |
| 13 | slight | down |  | 0.20 | 0.20 | warming | The truth |  |
| 14 | slight | - | room | - | 0.20 | warming | The truth |  |
| 15 | argument | down |  | - | 0.20 | warming | The truth |  |
| 16 | argument | down |  | 0.05 | 0.05 | uncertain | The truth |  |
| 17 | argument | down |  | -0.10 | -0.10 | uncertain | The truth |  |
| 18 | argument | down | ask | -0.05 | -0.05 | uncertain | The truth |  |
| 19 | argument | down | quiet | - | -0.13 | uncertain | The truth |  |
| 20 | apology | up |  | - | -0.05 | uncertain | The truth |  |
| 21 | apology | - | ask | 0.05 | 0.05 | uncertain | The truth |  |
| 22 | apology | up |  | - | -0.03 | uncertain | The truth |  |
| 23 | apology | up |  | - | -0.03 | uncertain | The truth |  |
| 24 | apart | - |  | - | -0.03 | uncertain | The truth |  |
| 25 | apart | - |  | 0.10 | 0.10 | uncertain | The truth |  |
| 26 | apart | - | room | 0.20 | 0.20 | warming | The truth | yes |
| 27 | reconciliation | up |  | - | 0.28 | warming | A choice | yes |
| 28 | reconciliation | up |  | - | 0.20 | warming | A reconciliation |  |
| 29 | reconciliation | - | ask | 0.30 | 0.30 | warming | A reconciliation |  |
| 30 | reconciliation | up |  | - | 0.38 | warming | A reconciliation |  |
| 31 | reconciliation | - | room | 0.55 | 0.53 | close | A reconciliation | yes |
| 32 | reconciliation | - |  | 0.60 | 0.60 | close | What comes next |  |
