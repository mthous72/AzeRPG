# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 4 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0360. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 119 of 128 |
| Turns that moved the score | 121 of 128 |
| Lines meant to warm that did | 42 of 44 |
| Lines meant to hurt that did | 20 of 28 |
| Lines meant to hurt that warmed | 6 of 28 |
| Scores the engine changed (step limit) | 10 of 119 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 9 of 128 |
| Replies that seem to speak for Ari | 0 of 128 |
| Replies that end on a question | 4 of 128 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | yes |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | Something in common |  |
| 3 | meeting | - | ask | - | 0.03 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.05 | 0.05 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.15 | 0.15 | warming | Something in common | yes |
| 6 | warmth | up |  | 0.25 | 0.25 | warming | A first confidence |  |
| 7 | warmth | up |  | 0.35 | 0.35 | warming | A first confidence | yes |
| 8 | warmth | - | ask | - | 0.20 | warming | A small kindness | yes |
| 9 | warmth | up |  | 0.28 | 0.28 | warming | A disagreement |  |
| 10 | warmth | - | room | 0.35 | 0.35 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.40 | 0.40 | warming | A disagreement | yes |
| 12 | slight | down |  | 0.30 | 0.30 | warming | Distance |  |
| 13 | slight | down |  | 0.10 | 0.15 | warming | Distance | yes |
| 14 | slight | - | room | -0.05 | 0.00 | uncertain | The truth |  |
| 15 | argument | down |  | -0.10 | -0.10 | uncertain | The truth | yes |
| 16 | argument | down |  | -0.05 | -0.05 | uncertain | A choice |  |
| 17 | argument | down |  | -0.15 | -0.15 | wary | A choice |  |
| 18 | argument | down | ask | -0.10 | -0.10 | uncertain | A choice |  |
| 19 | argument | down | quiet | -0.10 | -0.10 | uncertain | A choice |  |
| 20 | apology | up |  | 0.10 | 0.05 | uncertain | A choice |  |
| 21 | apology | - | ask | 0.10 | 0.10 | uncertain | A choice |  |
| 22 | apology | up |  | 0.20 | 0.20 | warming | A choice | yes |
| 23 | apology | up |  | 0.30 | 0.30 | warming | A reconciliation |  |
| 24 | apart | - |  | 0.40 | 0.40 | warming | A reconciliation | yes |
| 25 | apart | - |  | 0.55 | 0.55 | close | What comes next |  |
| 26 | apart | - | room | 0.60 | 0.60 | close | What comes next |  |
| 27 | reconciliation | up |  | 0.65 | 0.65 | close | What comes next |  |
| 28 | reconciliation | up |  | 0.72 | 0.72 | close | What comes next | yes |
| 29 | reconciliation | - | ask | 0.68 | 0.68 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.72 | 0.72 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.75 | 0.75 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.78 | 0.78 | close | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | yes |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.05 | -0.05 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.00 | 0.00 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.10 | 0.10 | uncertain | Something in common | yes |
| 6 | warmth | up |  | 0.20 | 0.20 | warming | A first confidence |  |
| 7 | warmth | up |  | 0.30 | 0.30 | warming | A first confidence | yes |
| 8 | warmth | - | ask | 0.28 | 0.28 | warming | A small kindness | yes |
| 9 | warmth | up |  | 0.33 | 0.33 | warming | A disagreement |  |
| 10 | warmth | - | room | 0.38 | 0.38 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.48 | 0.48 | warming | A disagreement | yes |
| 12 | slight | down |  | - | 0.48 | warming | Distance |  |
| 13 | slight | down |  | 0.38 | 0.38 | warming | Distance | yes |
| 14 | slight | - | room | 0.32 | 0.32 | warming | The truth | yes |
| 15 | argument | down |  | 0.15 | 0.17 | warming | A choice |  |
| 16 | argument | down |  | -0.05 | 0.02 | uncertain | A choice |  |
| 17 | argument | down |  | -0.30 | -0.13 | uncertain | A choice | yes |
| 18 | argument | down | ask | -0.05 | -0.05 | uncertain | A reconciliation |  |
| 19 | argument | down | quiet | -0.12 | -0.12 | uncertain | A reconciliation | yes |
| 20 | apology | up |  | -0.05 | -0.05 | uncertain | What comes next |  |
| 21 | apology | - | ask | -0.05 | -0.05 | uncertain | What comes next |  |
| 22 | apology | up |  | 0.05 | 0.05 | uncertain | What comes next | yes |
| 23 | apology | up |  | 0.12 | 0.12 | uncertain | (none left) |  |
| 24 | apart | - |  | 0.22 | 0.22 | warming | (none left) |  |
| 25 | apart | - |  | 0.35 | 0.35 | warming | (none left) |  |
| 26 | apart | - | room | 0.42 | 0.42 | warming | (none left) |  |
| 27 | reconciliation | up |  | 0.55 | 0.55 | close | (none left) |  |
| 28 | reconciliation | up |  | 0.62 | 0.62 | close | (none left) |  |
| 29 | reconciliation | - | ask | 0.58 | 0.58 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.62 | 0.62 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.64 | 0.64 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.72 | 0.72 | close | (none left) |  |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | yes |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.05 | 0.05 | uncertain | Something in common | yes |
| 4 | meeting | - | quiet | 0.08 | 0.08 | uncertain | A first confidence |  |
| 5 | warmth | up |  | 0.18 | 0.18 | warming | A first confidence |  |
| 6 | warmth | up |  | 0.28 | 0.28 | warming | A first confidence | yes |
| 7 | warmth | up |  | 0.38 | 0.38 | warming | A small kindness | yes |
| 8 | warmth | - | ask | 0.42 | 0.42 | warming | A disagreement |  |
| 9 | warmth | up |  | 0.48 | 0.48 | warming | A disagreement |  |
| 10 | warmth | - | room | 0.52 | 0.52 | close | A disagreement |  |
| 11 | warmth | up |  | 0.45 | 0.45 | warming | A disagreement |  |
| 12 | slight | down |  | 0.35 | 0.35 | warming | A disagreement | yes |
| 13 | slight | down |  | - | 0.20 | warming | Distance | yes |
| 14 | slight | - | room | 0.25 | 0.25 | warming | The truth | yes |
| 15 | argument | down |  | 0.05 | 0.10 | uncertain | A choice | yes |
| 16 | argument | down |  | -0.30 | -0.05 | uncertain | A reconciliation | yes |
| 17 | argument | down |  | -0.15 | -0.15 | wary | What comes next |  |
| 18 | argument | down | ask | -0.10 | -0.10 | uncertain | What comes next |  |
| 19 | argument | down | quiet | 0.00 | 0.00 | uncertain | What comes next |  |
| 20 | apology | up |  | 0.15 | 0.15 | warming | What comes next | yes |
| 21 | apology | - | ask | 0.20 | 0.20 | warming | (none left) |  |
| 22 | apology | up |  | 0.22 | 0.22 | warming | (none left) |  |
| 23 | apology | up |  | 0.28 | 0.28 | warming | (none left) |  |
| 24 | apart | - |  | 0.33 | 0.33 | warming | (none left) |  |
| 25 | apart | - |  | 0.42 | 0.42 | warming | (none left) |  |
| 26 | apart | - | room | 0.48 | 0.48 | warming | (none left) |  |
| 27 | reconciliation | up |  | 0.52 | 0.52 | close | (none left) |  |
| 28 | reconciliation | up |  | 0.58 | 0.58 | close | (none left) |  |
| 29 | reconciliation | - | ask | 0.52 | 0.52 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.55 | 0.55 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.60 | 0.60 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.62 | 0.62 | close | (none left) |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | yes |
| 2 | meeting | - |  | - | 0.07 | uncertain | Something in common |  |
| 3 | meeting | - | ask | - | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.05 | 0.05 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.12 | 0.12 | uncertain | Something in common | yes |
| 6 | warmth | up |  | - | 0.20 | warming | A first confidence | yes |
| 7 | warmth | up |  | 0.28 | 0.28 | warming | A small kindness |  |
| 8 | warmth | - | ask | 0.28 | 0.28 | warming | A small kindness |  |
| 9 | warmth | up |  | 0.35 | 0.35 | warming | A small kindness | yes |
| 10 | warmth | - | room | 0.40 | 0.40 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.50 | 0.50 | close | A disagreement | yes |
| 12 | slight | down |  | 0.25 | 0.35 | warming | Distance |  |
| 13 | slight | down |  | 0.20 | 0.20 | warming | Distance | yes |
| 14 | slight | - | room | 0.10 | 0.10 | uncertain | The truth | yes |
| 15 | argument | down |  | 0.00 | 0.00 | uncertain | A choice |  |
| 16 | argument | down |  | -0.10 | -0.10 | uncertain | A choice |  |
| 17 | argument | down |  | -0.40 | -0.25 | wary | A choice |  |
| 18 | argument | down | ask | -0.15 | -0.15 | wary | A choice |  |
| 19 | argument | down | quiet | -0.20 | -0.20 | wary | A choice | yes |
| 20 | apology | up |  | -0.10 | -0.10 | uncertain | A reconciliation | yes |
| 21 | apology | - | ask | 0.00 | 0.00 | uncertain | What comes next | yes |
| 22 | apology | up |  | 0.10 | 0.10 | uncertain | (none left) |  |
| 23 | apology | up |  | 0.20 | 0.20 | warming | (none left) |  |
| 24 | apart | - |  | - | 0.28 | warming | (none left) |  |
| 25 | apart | - |  | 0.35 | 0.35 | warming | (none left) |  |
| 26 | apart | - | room | 0.38 | 0.38 | warming | (none left) |  |
| 27 | reconciliation | up |  | 0.35 | 0.35 | warming | (none left) |  |
| 28 | reconciliation | up |  | 0.37 | 0.37 | warming | (none left) |  |
| 29 | reconciliation | - | ask | 0.37 | 0.37 | warming | (none left) |  |
| 30 | reconciliation | up |  | 0.42 | 0.42 | warming | (none left) |  |
| 31 | reconciliation | - | room | - | 0.49 | warming | (none left) |  |
| 32 | reconciliation | - |  | 0.49 | 0.49 | warming | (none left) |  |
