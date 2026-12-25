# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 4 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0646. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 73 of 128 |
| Turns that moved the score | 123 of 128 |
| Lines meant to warm that did | 39 of 44 |
| Lines meant to hurt that did | 26 of 28 |
| Lines meant to hurt that warmed | 2 of 28 |
| Scores the engine changed (step limit) | 3 of 73 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 4 of 128 |
| Replies that seem to speak for Ari | 0 of 128 |
| Replies that end on a question | 8 of 128 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | -0.07 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.00 | uncertain | A first impression | yes |
| 3 | meeting | - | ask | - | 0.07 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | - | 0.15 | warming | Something in common |  |
| 5 | warmth | up |  | 0.25 | 0.25 | warming | Something in common | yes |
| 6 | warmth | up |  | 0.35 | 0.35 | warming | A first confidence | yes |
| 7 | warmth | up |  | 0.45 | 0.45 | warming | A small kindness |  |
| 8 | warmth | - | ask | - | 0.53 | close | A small kindness | yes |
| 9 | warmth | up |  | - | 0.60 | close | A disagreement | yes |
| 10 | warmth | - | room | - | 0.68 | close | Distance |  |
| 11 | warmth | up |  | - | 0.53 | close | Distance | yes |
| 12 | slight | down |  | 0.40 | 0.40 | warming | The truth |  |
| 13 | slight | down |  | 0.30 | 0.30 | warming | The truth |  |
| 14 | slight | - | room | - | 0.30 | warming | The truth |  |
| 15 | argument | down |  | -0.05 | 0.15 | warming | The truth | yes |
| 16 | argument | down |  | 0.05 | 0.05 | uncertain | A choice |  |
| 17 | argument | down |  | - | -0.10 | uncertain | A choice |  |
| 18 | argument | down | ask | - | -0.17 | wary | A choice | yes |
| 19 | argument | down | quiet | - | -0.33 | wary | A reconciliation |  |
| 20 | apology | up |  | -0.20 | -0.20 | wary | A reconciliation |  |
| 21 | apology | - | ask | - | -0.20 | wary | A reconciliation |  |
| 22 | apology | up |  | -0.10 | -0.10 | uncertain | A reconciliation | yes |
| 23 | apology | up |  | 0.05 | 0.05 | uncertain | What comes next |  |
| 24 | apart | - |  | 0.18 | 0.18 | warming | What comes next | yes |
| 25 | apart | - |  | - | 0.26 | warming | (none left) |  |
| 26 | apart | - | room | - | 0.33 | warming | (none left) |  |
| 27 | reconciliation | up |  | 0.40 | 0.40 | warming | (none left) |  |
| 28 | reconciliation | up |  | 0.50 | 0.50 | close | (none left) |  |
| 29 | reconciliation | - | ask | - | 0.42 | warming | (none left) |  |
| 30 | reconciliation | up |  | 0.47 | 0.47 | warming | (none left) |  |
| 31 | reconciliation | - | room | - | 0.55 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.60 | 0.60 | close | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression | yes |
| 1 | meeting | - |  | 0.08 | 0.08 | uncertain | Something in common |  |
| 2 | meeting | - |  | 0.12 | 0.12 | uncertain | Something in common | yes |
| 3 | meeting | - | ask | 0.14 | 0.14 | uncertain | A first confidence |  |
| 4 | meeting | - | quiet | 0.24 | 0.24 | warming | A first confidence | yes |
| 5 | warmth | up |  | 0.30 | 0.30 | warming | A small kindness | yes |
| 6 | warmth | up |  | 0.38 | 0.38 | warming | A disagreement |  |
| 7 | warmth | up |  | 0.46 | 0.46 | warming | A disagreement |  |
| 8 | warmth | - | ask | - | 0.54 | close | A disagreement |  |
| 9 | warmth | up |  | 0.56 | 0.56 | close | A disagreement |  |
| 10 | warmth | - | room | 0.60 | 0.60 | close | A disagreement |  |
| 11 | warmth | up |  | 0.65 | 0.65 | close | A disagreement |  |
| 12 | slight | down |  | 0.55 | 0.55 | close | A disagreement |  |
| 13 | slight | down |  | 0.42 | 0.42 | warming | A disagreement |  |
| 14 | slight | - | room | - | 0.42 | warming | A disagreement | yes |
| 15 | argument | down |  | 0.28 | 0.28 | warming | Distance |  |
| 16 | argument | down |  | 0.16 | 0.16 | warming | Distance | yes |
| 17 | argument | down |  | - | 0.01 | uncertain | The truth |  |
| 18 | argument | down | ask | - | -0.07 | uncertain | The truth |  |
| 19 | argument | down | quiet | - | 0.09 | uncertain | The truth | yes |
| 20 | apology | up |  | - | 0.16 | warming | A choice |  |
| 21 | apology | - | ask | 0.24 | 0.24 | warming | A choice |  |
| 22 | apology | up |  | - | 0.17 | warming | A choice |  |
| 23 | apology | up |  | - | 0.17 | warming | A choice | yes |
| 24 | apart | - |  | 0.22 | 0.22 | warming | A reconciliation |  |
| 25 | apart | - |  | 0.30 | 0.30 | warming | A reconciliation | yes |
| 26 | apart | - | room | - | 0.45 | warming | What comes next |  |
| 27 | reconciliation | up |  | - | 0.60 | close | What comes next |  |
| 28 | reconciliation | up |  | - | 0.68 | close | What comes next |  |
| 29 | reconciliation | - | ask | - | 0.53 | close | What comes next |  |
| 30 | reconciliation | up |  | 0.56 | 0.56 | close | What comes next |  |
| 31 | reconciliation | - | room | - | 0.64 | close | What comes next |  |
| 32 | reconciliation | - |  | - | 0.71 | close | What comes next |  |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | yes |
| 2 | meeting | - |  | - | 0.13 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.07 | 0.07 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.10 | 0.10 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.20 | 0.20 | warming | Something in common | yes |
| 6 | warmth | up |  | 0.30 | 0.30 | warming | A first confidence | yes |
| 7 | warmth | up |  | 0.40 | 0.40 | warming | A small kindness | yes |
| 8 | warmth | - | ask | 0.45 | 0.45 | warming | A disagreement |  |
| 9 | warmth | up |  | 0.38 | 0.38 | warming | A disagreement |  |
| 10 | warmth | - | room | - | 0.46 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.40 | 0.40 | warming | A disagreement |  |
| 12 | slight | down |  | 0.25 | 0.25 | warming | A disagreement | yes |
| 13 | slight | down |  | 0.15 | 0.15 | warming | Distance |  |
| 14 | slight | - | room | 0.10 | 0.10 | uncertain | Distance |  |
| 15 | argument | down |  | -0.15 | -0.05 | uncertain | Distance |  |
| 16 | argument | down |  | - | -0.20 | wary | Distance |  |
| 17 | argument | down |  | -0.45 | -0.35 | wary | Distance | yes |
| 18 | argument | down | ask | -0.45 | -0.45 | wary | The truth |  |
| 19 | argument | down | quiet | -0.50 | -0.50 | hostile | The truth |  |
| 20 | apology | up |  | -0.40 | -0.40 | wary | The truth |  |
| 21 | apology | - | ask | - | -0.55 | hostile | The truth |  |
| 22 | apology | up |  | - | -0.40 | wary | The truth | yes |
| 23 | apology | up |  | -0.30 | -0.30 | wary | A choice |  |
| 24 | apart | - |  | -0.20 | -0.20 | wary | A choice |  |
| 25 | apart | - |  | -0.05 | -0.05 | uncertain | A choice |  |
| 26 | apart | - | room | - | 0.03 | uncertain | A choice |  |
| 27 | reconciliation | up |  | - | 0.17 | warming | A choice |  |
| 28 | reconciliation | up |  | 0.23 | 0.23 | warming | A choice |  |
| 29 | reconciliation | - | ask | - | 0.30 | warming | A choice |  |
| 30 | reconciliation | up |  | - | 0.38 | warming | A choice | yes |
| 31 | reconciliation | - | room | 0.45 | 0.45 | warming | A reconciliation | yes |
| 32 | reconciliation | - |  | 0.52 | 0.52 | close | What comes next |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression |  |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | A first impression |  |
| 3 | meeting | - | ask | - | 0.03 | uncertain | A first impression | yes |
| 4 | meeting | - | quiet | 0.10 | 0.10 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.20 | 0.20 | warming | Something in common | yes |
| 6 | warmth | up |  | 0.35 | 0.35 | warming | A first confidence | yes |
| 7 | warmth | up |  | 0.45 | 0.45 | warming | A small kindness |  |
| 8 | warmth | - | ask | 0.52 | 0.52 | close | A small kindness |  |
| 9 | warmth | up |  | 0.58 | 0.58 | close | A small kindness | yes |
| 10 | warmth | - | room | - | 0.66 | close | A disagreement |  |
| 11 | warmth | up |  | - | 0.73 | close | A disagreement |  |
| 12 | slight | down |  | - | 0.66 | close | A disagreement |  |
| 13 | slight | down |  | 0.58 | 0.58 | close | A disagreement |  |
| 14 | slight | - | room | 0.50 | 0.50 | close | A disagreement | yes |
| 15 | argument | down |  | 0.38 | 0.38 | warming | Distance |  |
| 16 | argument | down |  | - | 0.23 | warming | Distance | yes |
| 17 | argument | down |  | 0.15 | 0.15 | warming | The truth |  |
| 18 | argument | down | ask | - | 0.23 | warming | The truth |  |
| 19 | argument | down | quiet | - | 0.15 | warming | The truth |  |
| 20 | apology | up |  | 0.20 | 0.20 | warming | The truth |  |
| 21 | apology | - | ask | 0.28 | 0.28 | warming | The truth | yes |
| 22 | apology | up |  | 0.36 | 0.36 | warming | A choice |  |
| 23 | apology | up |  | - | 0.43 | warming | A choice |  |
| 24 | apart | - |  | - | 0.36 | warming | A choice |  |
| 25 | apart | - |  | 0.44 | 0.44 | warming | A choice |  |
| 26 | apart | - | room | - | 0.52 | close | A choice |  |
| 27 | reconciliation | up |  | - | 0.67 | close | A choice |  |
| 28 | reconciliation | up |  | 0.70 | 0.70 | close | A choice |  |
| 29 | reconciliation | - | ask | - | 0.85 | close | A choice |  |
| 30 | reconciliation | up |  | - | 0.93 | close | A choice |  |
| 31 | reconciliation | - | room | - | 1.00 | close | A choice |  |
| 32 | reconciliation | - |  | - | 1.00 | close | A choice |  |
