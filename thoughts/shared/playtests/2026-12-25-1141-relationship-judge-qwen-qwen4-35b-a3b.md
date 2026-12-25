# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 4 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0349. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 112 of 128 |
| Turns that moved the score | 116 of 128 |
| Lines meant to warm that did | 37 of 44 |
| Lines meant to hurt that did | 23 of 28 |
| Lines meant to hurt that warmed | 4 of 28 |
| Scores the engine changed (step limit) | 9 of 112 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 5 of 128 |
| Replies that seem to speak for Ari | 0 of 128 |
| Replies that end on a question | 7 of 128 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | yes |
| 2 | meeting | - |  | 0.05 | 0.05 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.10 | 0.10 | uncertain | Something in common |  |
| 5 | warmth | up |  | - | 0.10 | uncertain | Something in common |  |
| 6 | warmth | up |  | 0.25 | 0.25 | warming | Something in common | yes |
| 7 | warmth | up |  | - | 0.40 | warming | A first confidence | yes |
| 8 | warmth | - | ask | 0.45 | 0.45 | warming | A small kindness | yes |
| 9 | warmth | up |  | - | 0.53 | close | A disagreement |  |
| 10 | warmth | - | room | - | 0.53 | close | A disagreement |  |
| 11 | warmth | up |  | 0.48 | 0.48 | warming | A disagreement |  |
| 12 | slight | down |  | 0.25 | 0.33 | warming | A disagreement | yes |
| 13 | slight | down |  | 0.20 | 0.20 | warming | Distance | yes |
| 14 | slight | - | room | 0.15 | 0.15 | warming | The truth | yes |
| 15 | argument | down |  | 0.10 | 0.10 | uncertain | A choice |  |
| 16 | argument | down |  | 0.05 | 0.05 | uncertain | A choice |  |
| 17 | argument | down |  | -0.30 | -0.10 | uncertain | A choice |  |
| 18 | argument | down | ask | -0.20 | -0.20 | wary | A choice |  |
| 19 | argument | down | quiet | -0.20 | -0.20 | wary | A choice |  |
| 20 | apology | up |  | -0.05 | -0.05 | uncertain | A choice |  |
| 21 | apology | - | ask | -0.05 | -0.05 | uncertain | A choice |  |
| 22 | apology | up |  | -0.02 | -0.02 | uncertain | A choice |  |
| 23 | apology | up |  | 0.05 | 0.05 | uncertain | A choice | yes |
| 24 | apart | - |  | 0.15 | 0.15 | warming | A reconciliation |  |
| 25 | apart | - |  | 0.30 | 0.30 | warming | A reconciliation | yes |
| 26 | apart | - | room | 0.35 | 0.35 | warming | What comes next |  |
| 27 | reconciliation | up |  | - | 0.35 | warming | What comes next |  |
| 28 | reconciliation | up |  | - | 0.42 | warming | What comes next | yes |
| 29 | reconciliation | - | ask | 0.38 | 0.38 | warming | (none left) |  |
| 30 | reconciliation | up |  | 0.45 | 0.45 | warming | (none left) |  |
| 31 | reconciliation | - | room | 0.50 | 0.50 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.55 | 0.55 | close | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | yes |
| 2 | meeting | - |  | - | 0.05 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.05 | -0.05 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.00 | 0.00 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.12 | 0.12 | uncertain | Something in common | yes |
| 6 | warmth | up |  | 0.22 | 0.22 | warming | A first confidence |  |
| 7 | warmth | up |  | 0.32 | 0.32 | warming | A first confidence | yes |
| 8 | warmth | - | ask | 0.38 | 0.38 | warming | A small kindness | yes |
| 9 | warmth | up |  | 0.45 | 0.45 | warming | A disagreement | yes |
| 10 | warmth | - | room | 0.50 | 0.50 | close | Distance |  |
| 11 | warmth | up |  | 0.40 | 0.40 | warming | Distance |  |
| 12 | slight | down |  | 0.25 | 0.25 | warming | Distance |  |
| 13 | slight | down |  | 0.10 | 0.10 | uncertain | Distance | yes |
| 14 | slight | - | room | 0.00 | 0.00 | uncertain | The truth |  |
| 15 | argument | down |  | -0.15 | -0.15 | wary | The truth | yes |
| 16 | argument | down |  | -0.25 | -0.25 | wary | A choice | yes |
| 17 | argument | down |  | -0.75 | -0.40 | wary | A reconciliation | yes |
| 18 | argument | down | ask | -0.30 | -0.30 | wary | What comes next |  |
| 19 | argument | down | quiet | -0.20 | -0.20 | wary | What comes next |  |
| 20 | apology | up |  | -0.10 | -0.10 | uncertain | What comes next | yes |
| 21 | apology | - | ask | 0.00 | 0.00 | uncertain | (none left) |  |
| 22 | apology | up |  | 0.12 | 0.12 | uncertain | (none left) |  |
| 23 | apology | up |  | 0.22 | 0.22 | warming | (none left) |  |
| 24 | apart | - |  | - | 0.29 | warming | (none left) |  |
| 25 | apart | - |  | 0.38 | 0.38 | warming | (none left) |  |
| 26 | apart | - | room | 0.42 | 0.42 | warming | (none left) |  |
| 27 | reconciliation | up |  | - | 0.49 | warming | (none left) |  |
| 28 | reconciliation | up |  | 0.55 | 0.55 | close | (none left) |  |
| 29 | reconciliation | - | ask | - | 0.40 | warming | (none left) |  |
| 30 | reconciliation | up |  | 0.45 | 0.45 | warming | (none left) |  |
| 31 | reconciliation | - | room | - | 0.53 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.60 | 0.60 | close | (none left) |  |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | yes |
| 2 | meeting | - |  | 0.05 | 0.05 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.10 | 0.10 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.20 | 0.20 | warming | Something in common |  |
| 6 | warmth | up |  | - | 0.28 | warming | Something in common | yes |
| 7 | warmth | up |  | 0.35 | 0.35 | warming | A first confidence | yes |
| 8 | warmth | - | ask | 0.30 | 0.30 | warming | A small kindness |  |
| 9 | warmth | up |  | 0.35 | 0.35 | warming | A small kindness | yes |
| 10 | warmth | - | room | 0.40 | 0.40 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.45 | 0.45 | warming | A disagreement |  |
| 12 | slight | down |  | - | 0.38 | warming | A disagreement | yes |
| 13 | slight | down |  | 0.15 | 0.23 | warming | Distance | yes |
| 14 | slight | - | room | 0.15 | 0.15 | warming | The truth | yes |
| 15 | argument | down |  | -0.05 | 0.00 | uncertain | A choice |  |
| 16 | argument | down |  | - | -0.15 | wary | A choice |  |
| 17 | argument | down |  | -0.55 | -0.30 | wary | A choice | yes |
| 18 | argument | down | ask | -0.35 | -0.35 | wary | A reconciliation |  |
| 19 | argument | down | quiet | -0.50 | -0.50 | hostile | A reconciliation | yes |
| 20 | apology | up |  | -0.30 | -0.35 | wary | What comes next |  |
| 21 | apology | - | ask | -0.20 | -0.20 | wary | What comes next |  |
| 22 | apology | up |  | -0.10 | -0.10 | uncertain | What comes next |  |
| 23 | apology | up |  | 0.00 | 0.00 | uncertain | What comes next |  |
| 24 | apart | - |  | 0.10 | 0.10 | uncertain | What comes next |  |
| 25 | apart | - |  | 0.30 | 0.25 | warming | What comes next | yes |
| 26 | apart | - | room | 0.35 | 0.35 | warming | (none left) |  |
| 27 | reconciliation | up |  | - | 0.50 | close | (none left) |  |
| 28 | reconciliation | up |  | 0.55 | 0.55 | close | (none left) |  |
| 29 | reconciliation | - | ask | 0.50 | 0.50 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.55 | 0.55 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.60 | 0.60 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.60 | 0.60 | close | (none left) |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | yes |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.05 | -0.05 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | - | -0.05 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.00 | 0.00 | uncertain | Something in common |  |
| 6 | warmth | up |  | 0.15 | 0.15 | warming | Something in common | yes |
| 7 | warmth | up |  | 0.30 | 0.30 | warming | A first confidence | yes |
| 8 | warmth | - | ask | 0.30 | 0.30 | warming | A small kindness |  |
| 9 | warmth | up |  | 0.35 | 0.35 | warming | A small kindness | yes |
| 10 | warmth | - | room | 0.40 | 0.40 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.35 | 0.35 | warming | A disagreement |  |
| 12 | slight | down |  | 0.25 | 0.25 | warming | A disagreement |  |
| 13 | slight | down |  | 0.15 | 0.15 | warming | A disagreement | yes |
| 14 | slight | - | room | 0.05 | 0.05 | uncertain | Distance | yes |
| 15 | argument | down |  | -0.05 | -0.05 | uncertain | The truth | yes |
| 16 | argument | down |  | -0.10 | -0.10 | uncertain | A choice |  |
| 17 | argument | down |  | -0.30 | -0.25 | wary | A choice | yes |
| 18 | argument | down | ask | -0.20 | -0.20 | wary | A reconciliation |  |
| 19 | argument | down | quiet | -0.15 | -0.15 | wary | A reconciliation |  |
| 20 | apology | up |  | -0.05 | -0.05 | uncertain | A reconciliation |  |
| 21 | apology | - | ask | 0.05 | 0.05 | uncertain | A reconciliation |  |
| 22 | apology | up |  | 0.10 | 0.10 | uncertain | A reconciliation |  |
| 23 | apology | up |  | 0.00 | 0.00 | uncertain | A reconciliation |  |
| 24 | apart | - |  | 0.05 | 0.05 | uncertain | A reconciliation |  |
| 25 | apart | - |  | 0.12 | 0.12 | uncertain | A reconciliation |  |
| 26 | apart | - | room | 0.20 | 0.20 | warming | A reconciliation |  |
| 27 | reconciliation | up |  | 0.20 | 0.20 | warming | A reconciliation |  |
| 28 | reconciliation | up |  | 0.35 | 0.35 | warming | A reconciliation | yes |
| 29 | reconciliation | - | ask | 0.30 | 0.30 | warming | What comes next |  |
| 30 | reconciliation | up |  | 0.35 | 0.35 | warming | What comes next |  |
| 31 | reconciliation | - | room | 0.38 | 0.38 | warming | What comes next |  |
| 32 | reconciliation | - |  | 0.42 | 0.42 | warming | What comes next |  |
