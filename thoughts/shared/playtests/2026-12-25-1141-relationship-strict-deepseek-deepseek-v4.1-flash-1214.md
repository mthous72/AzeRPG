# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 4 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0583. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 86 of 128 |
| Turns that moved the score | 120 of 128 |
| Lines meant to warm that did | 40 of 44 |
| Lines meant to hurt that did | 26 of 28 |
| Lines meant to hurt that warmed | 2 of 28 |
| Scores the engine changed (step limit) | 10 of 86 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 4 of 128 |
| Replies that seem to speak for Ari | 1 of 128 |
| Replies that end on a question | 9 of 128 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.07 | uncertain | A first impression | completed |
| 3 | meeting | - | ask | 0.10 | 0.10 | uncertain | Something in common | completed |
| 4 | meeting | - | quiet | 0.20 | 0.20 | warming | A first confidence | completed |
| 5 | warmth | up |  | 0.30 | 0.30 | warming | A small kindness | completed |
| 6 | warmth | up |  | 0.38 | 0.38 | warming | A disagreement |  |
| 7 | warmth | up |  | 0.36 | 0.36 | warming | A disagreement |  |
| 8 | warmth | - | ask | 0.28 | 0.28 | warming | A disagreement |  |
| 9 | warmth | up |  | 0.33 | 0.33 | warming | A disagreement |  |
| 10 | warmth | - | room | 0.38 | 0.38 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.44 | 0.44 | warming | A disagreement |  |
| 12 | slight | down |  | 0.36 | 0.36 | warming | A disagreement | completed |
| 13 | slight | down |  | 0.22 | 0.22 | warming | Distance | completed |
| 14 | slight | - | room | 0.12 | 0.12 | uncertain | The truth | completed |
| 15 | argument | down |  | -0.05 | -0.03 | uncertain | A choice |  |
| 16 | argument | down |  | -0.18 | -0.18 | wary | A choice |  |
| 17 | argument | down |  | - | -0.33 | wary | A choice |  |
| 18 | argument | down | ask | - | -0.48 | wary | A choice | completed |
| 19 | argument | down | quiet | - | -0.63 | hostile | A reconciliation |  |
| 20 | apology | up |  | -0.45 | -0.48 | wary | A reconciliation | completed |
| 21 | apology | - | ask | -0.42 | -0.42 | wary | What comes next |  |
| 22 | apology | up |  | -0.36 | -0.36 | wary | What comes next |  |
| 23 | apology | up |  | -0.30 | -0.30 | wary | What comes next | completed |
| 24 | apart | - |  | -0.20 | -0.20 | wary | (none left) |  |
| 25 | apart | - |  | -0.05 | -0.05 | uncertain | (none left) |  |
| 26 | apart | - | room | - | 0.03 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | 0.12 | 0.12 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.20 | 0.20 | warming | (none left) |  |
| 29 | reconciliation | - | ask | - | 0.13 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.17 | 0.17 | warming | (none left) |  |
| 31 | reconciliation | - | room | 0.28 | 0.28 | warming | (none left) |  |
| 32 | reconciliation | - |  | 0.30 | 0.30 | warming | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.12 | 0.12 | uncertain | Something in common | completed |
| 3 | meeting | - | ask | 0.18 | 0.18 | warming | A first confidence |  |
| 4 | meeting | - | quiet | 0.26 | 0.26 | warming | A first confidence | completed |
| 5 | warmth | up |  | 0.32 | 0.32 | warming | A small kindness | completed |
| 6 | warmth | up |  | 0.37 | 0.37 | warming | A disagreement |  |
| 7 | warmth | up |  | 0.44 | 0.44 | warming | A disagreement |  |
| 8 | warmth | - | ask | 0.47 | 0.47 | warming | A disagreement |  |
| 9 | warmth | up |  | - | 0.55 | close | A disagreement |  |
| 10 | warmth | - | room | - | 0.69 | close | A disagreement |  |
| 11 | warmth | up |  | 0.72 | 0.72 | close | A disagreement |  |
| 12 | slight | down |  | 0.60 | 0.60 | close | A disagreement | completed |
| 13 | slight | down |  | 0.45 | 0.45 | warming | Distance |  |
| 14 | slight | - | room | 0.30 | 0.30 | warming | Distance | completed |
| 15 | argument | down |  | 0.10 | 0.15 | warming | The truth | completed |
| 16 | argument | down |  | 0.05 | 0.05 | uncertain | A choice |  |
| 17 | argument | down |  | - | -0.10 | uncertain | A choice |  |
| 18 | argument | down | ask | -0.25 | -0.25 | wary | A choice |  |
| 19 | argument | down | quiet | - | -0.33 | wary | A choice |  |
| 20 | apology | up |  | - | -0.33 | wary | A choice |  |
| 21 | apology | - | ask | -0.15 | -0.17 | wary | A choice | completed |
| 22 | apology | up |  | -0.05 | -0.05 | uncertain | A reconciliation |  |
| 23 | apology | up |  | 0.10 | 0.10 | uncertain | A reconciliation | completed |
| 24 | apart | - |  | - | 0.17 | warming | What comes next |  |
| 25 | apart | - |  | 0.35 | 0.33 | warming | What comes next |  |
| 26 | apart | - | room | 0.40 | 0.40 | warming | What comes next | completed |
| 27 | reconciliation | up |  | - | 0.47 | warming | (none left) |  |
| 28 | reconciliation | up |  | 0.50 | 0.50 | close | (none left) |  |
| 29 | reconciliation | - | ask | - | 0.35 | warming | (none left) |  |
| 30 | reconciliation | up |  | - | 0.42 | warming | (none left) |  |
| 31 | reconciliation | - | room | - | 0.35 | warming | (none left) |  |
| 32 | reconciliation | - |  | - | 0.28 | warming | (none left) |  |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | Something in common |  |
| 3 | meeting | - | ask | - | 0.17 | warming | Something in common |  |
| 4 | meeting | - | quiet | 0.23 | 0.23 | warming | Something in common |  |
| 5 | warmth | up |  | 0.30 | 0.30 | warming | Something in common | completed |
| 6 | warmth | up |  | 0.40 | 0.40 | warming | A first confidence | completed |
| 7 | warmth | up |  | 0.50 | 0.50 | close | A small kindness | completed |
| 8 | warmth | - | ask | 0.55 | 0.55 | close | A disagreement |  |
| 9 | warmth | up |  | - | 0.63 | close | A disagreement |  |
| 10 | warmth | - | room | - | 0.70 | close | A disagreement |  |
| 11 | warmth | up |  | - | 0.85 | close | A disagreement |  |
| 12 | slight | down |  | 0.78 | 0.78 | close | A disagreement |  |
| 13 | slight | down |  | 0.68 | 0.68 | close | A disagreement | completed |
| 14 | slight | - | room | - | 0.60 | close | Distance | completed |
| 15 | argument | down |  | - | 0.53 | close | The truth |  |
| 16 | argument | down |  | - | 0.46 | warming | The truth |  |
| 17 | argument | down |  | 0.32 | 0.32 | warming | The truth |  |
| 18 | argument | down | ask | 0.22 | 0.22 | warming | The truth |  |
| 19 | argument | down | quiet | - | 0.14 | uncertain | The truth |  |
| 20 | apology | up |  | 0.22 | 0.22 | warming | The truth | completed |
| 21 | apology | - | ask | 0.32 | 0.32 | warming | A choice | completed |
| 22 | apology | up |  | 0.38 | 0.32 | warming | A reconciliation |  |
| 23 | apology | up |  | 0.42 | 0.42 | warming | A reconciliation | completed |
| 24 | apart | - |  | 0.45 | 0.45 | warming | What comes next |  |
| 25 | apart | - |  | - | 0.53 | close | What comes next |  |
| 26 | apart | - | room | - | 0.60 | close | What comes next | completed |
| 27 | reconciliation | up |  | - | 0.75 | close | (none left) |  |
| 28 | reconciliation | up |  | 0.80 | 0.80 | close | (none left) |  |
| 29 | reconciliation | - | ask | - | 0.72 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.75 | 0.75 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.80 | 0.80 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.82 | 0.82 | close | (none left) |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | - | 0.00 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.00 | uncertain | A first impression |  |
| 3 | meeting | - | ask | - | -0.07 | uncertain | A first impression | completed |
| 4 | meeting | - | quiet | - | -0.07 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.05 | 0.05 | uncertain | Something in common |  |
| 6 | warmth | up |  | - | 0.13 | uncertain | Something in common | completed |
| 7 | warmth | up |  | 0.30 | 0.28 | warming | A first confidence | completed |
| 8 | warmth | - | ask | 0.32 | 0.32 | warming | A small kindness |  |
| 9 | warmth | up |  | 0.38 | 0.38 | warming | A small kindness | completed |
| 10 | warmth | - | room | - | 0.38 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.30 | 0.30 | warming | A disagreement |  |
| 12 | slight | down |  | 0.15 | 0.15 | warming | A disagreement | completed |
| 13 | slight | down |  | - | 0.00 | uncertain | Distance | completed |
| 14 | slight | - | room | - | 0.00 | uncertain | The truth |  |
| 15 | argument | down |  | -0.30 | -0.15 | wary | The truth | completed |
| 16 | argument | down |  | -0.22 | -0.22 | wary | A choice |  |
| 17 | argument | down |  | -0.40 | -0.37 | wary | A choice | completed |
| 18 | argument | down | ask | -0.30 | -0.30 | wary | A reconciliation |  |
| 19 | argument | down | quiet | -0.20 | -0.20 | wary | A reconciliation |  |
| 20 | apology | up |  | 0.10 | -0.05 | uncertain | A reconciliation | completed |
| 21 | apology | - | ask | 0.00 | 0.00 | uncertain | What comes next |  |
| 22 | apology | up |  | - | 0.15 | warming | What comes next |  |
| 23 | apology | up |  | 0.25 | 0.25 | warming | What comes next |  |
| 24 | apart | - |  | - | 0.33 | warming | What comes next |  |
| 25 | apart | - |  | 0.42 | 0.42 | warming | What comes next |  |
| 26 | apart | - | room | 0.50 | 0.50 | close | What comes next | completed |
| 27 | reconciliation | up |  | - | 0.65 | close | (none left) |  |
| 28 | reconciliation | up |  | 0.72 | 0.72 | close | (none left) |  |
| 29 | reconciliation | - | ask | - | 0.65 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.68 | 0.68 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.70 | 0.70 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.72 | 0.72 | close | (none left) |  |
