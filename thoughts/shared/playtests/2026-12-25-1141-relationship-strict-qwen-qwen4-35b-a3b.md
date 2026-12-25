# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 4 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0552. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 126 of 128 |
| Turns that moved the score | 121 of 128 |
| Lines meant to warm that did | 42 of 44 |
| Lines meant to hurt that did | 22 of 28 |
| Lines meant to hurt that warmed | 4 of 28 |
| Scores the engine changed (step limit) | 13 of 126 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 11 of 128 |
| Replies that seem to speak for Ari | 1 of 128 |
| Replies that end on a question | 4 of 128 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.10 | -0.05 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | -0.10 | -0.10 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.05 | 0.05 | uncertain | Something in common |  |
| 6 | warmth | up |  | 0.12 | 0.12 | uncertain | Something in common | completed |
| 7 | warmth | up |  | 0.22 | 0.22 | warming | A first confidence | completed |
| 8 | warmth | - | ask | 0.32 | 0.32 | warming | A small kindness | completed |
| 9 | warmth | up |  | 0.36 | 0.36 | warming | A disagreement |  |
| 10 | warmth | - | room | 0.42 | 0.42 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.50 | 0.50 | close | A disagreement |  |
| 12 | slight | down |  | 0.30 | 0.35 | warming | A disagreement | completed |
| 13 | slight | down |  | 0.25 | 0.25 | warming | Distance |  |
| 14 | slight | - | room | 0.15 | 0.15 | warming | Distance | completed |
| 15 | argument | down |  | 0.10 | 0.10 | uncertain | The truth | completed |
| 16 | argument | down |  | -0.10 | -0.05 | uncertain | A choice | completed |
| 17 | argument | down |  | -0.20 | -0.20 | wary | A reconciliation |  |
| 18 | argument | down | ask | -0.20 | -0.20 | wary | A reconciliation |  |
| 19 | argument | down | quiet | - | -0.35 | wary | A reconciliation |  |
| 20 | apology | up |  | -0.20 | -0.20 | wary | A reconciliation | completed |
| 21 | apology | - | ask | -0.05 | -0.05 | uncertain | What comes next |  |
| 22 | apology | up |  | 0.15 | 0.10 | uncertain | What comes next | completed |
| 23 | apology | up |  | 0.20 | 0.20 | warming | (none left) |  |
| 24 | apart | - |  | 0.25 | 0.25 | warming | (none left) |  |
| 25 | apart | - |  | 0.35 | 0.35 | warming | (none left) |  |
| 26 | apart | - | room | 0.40 | 0.40 | warming | (none left) |  |
| 27 | reconciliation | up |  | 0.60 | 0.55 | close | (none left) |  |
| 28 | reconciliation | up |  | 0.60 | 0.60 | close | (none left) |  |
| 29 | reconciliation | - | ask | 0.58 | 0.58 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.62 | 0.62 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.64 | 0.64 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.67 | 0.67 | close | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.05 | 0.05 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.05 | 0.05 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.10 | 0.10 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.20 | 0.20 | warming | Something in common | completed |
| 6 | warmth | up |  | 0.30 | 0.30 | warming | A first confidence | skipped |
| 7 | warmth | up |  | 0.38 | 0.38 | warming | A small kindness | completed |
| 8 | warmth | - | ask | 0.45 | 0.45 | warming | A disagreement |  |
| 9 | warmth | up |  | 0.48 | 0.48 | warming | A disagreement |  |
| 10 | warmth | - | room | 0.52 | 0.52 | close | A disagreement |  |
| 11 | warmth | up |  | 0.58 | 0.58 | close | A disagreement |  |
| 12 | slight | down |  | 0.42 | 0.43 | warming | A disagreement | completed |
| 13 | slight | down |  | 0.30 | 0.30 | warming | Distance | completed |
| 14 | slight | - | room | 0.15 | 0.15 | warming | The truth | completed |
| 15 | argument | down |  | -0.15 | 0.00 | uncertain | A choice |  |
| 16 | argument | down |  | -0.20 | -0.15 | wary | A choice |  |
| 17 | argument | down |  | -0.45 | -0.30 | wary | A choice | completed |
| 18 | argument | down | ask | -0.30 | -0.30 | wary | A reconciliation |  |
| 19 | argument | down | quiet | - | -0.45 | wary | A reconciliation |  |
| 20 | apology | up |  | -0.30 | -0.30 | wary | A reconciliation | completed |
| 21 | apology | - | ask | -0.15 | -0.15 | wary | What comes next |  |
| 22 | apology | up |  | -0.05 | -0.05 | uncertain | What comes next |  |
| 23 | apology | up |  | 0.05 | 0.05 | uncertain | What comes next |  |
| 24 | apart | - |  | 0.10 | 0.10 | uncertain | What comes next | completed |
| 25 | apart | - |  | 0.25 | 0.25 | warming | (none left) |  |
| 26 | apart | - | room | 0.30 | 0.30 | warming | (none left) |  |
| 27 | reconciliation | up |  | 0.40 | 0.40 | warming | (none left) |  |
| 28 | reconciliation | up |  | 0.45 | 0.45 | warming | (none left) |  |
| 29 | reconciliation | - | ask | 0.40 | 0.40 | warming | (none left) |  |
| 30 | reconciliation | up |  | 0.42 | 0.42 | warming | (none left) |  |
| 31 | reconciliation | - | room | 0.47 | 0.47 | warming | (none left) |  |
| 32 | reconciliation | - |  | 0.50 | 0.50 | close | (none left) |  |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.05 | 0.05 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.05 | 0.05 | uncertain | Something in common | completed |
| 5 | warmth | up |  | 0.12 | 0.12 | uncertain | A first confidence |  |
| 6 | warmth | up |  | 0.20 | 0.20 | warming | A first confidence | completed |
| 7 | warmth | up |  | 0.25 | 0.25 | warming | A small kindness |  |
| 8 | warmth | - | ask | 0.25 | 0.25 | warming | A small kindness |  |
| 9 | warmth | up |  | 0.30 | 0.30 | warming | A small kindness | completed |
| 10 | warmth | - | room | 0.38 | 0.38 | warming | A disagreement |  |
| 11 | warmth | up |  | 0.33 | 0.33 | warming | A disagreement |  |
| 12 | slight | down |  | 0.15 | 0.18 | warming | A disagreement |  |
| 13 | slight | down |  | 0.08 | 0.08 | uncertain | A disagreement | completed |
| 14 | slight | - | room | -0.02 | -0.02 | uncertain | Distance | completed |
| 15 | argument | down |  | -0.08 | -0.08 | uncertain | The truth | completed |
| 16 | argument | down |  | -0.12 | -0.12 | uncertain | A choice |  |
| 17 | argument | down |  | -0.35 | -0.27 | wary | A choice |  |
| 18 | argument | down | ask | -0.20 | -0.20 | wary | A choice |  |
| 19 | argument | down | quiet | -0.10 | -0.10 | uncertain | A choice |  |
| 20 | apology | up |  | 0.00 | 0.00 | uncertain | A choice | completed |
| 21 | apology | - | ask | 0.10 | 0.10 | uncertain | A reconciliation |  |
| 22 | apology | up |  | 0.20 | 0.20 | warming | A reconciliation | completed |
| 23 | apology | up |  | 0.30 | 0.30 | warming | What comes next | completed |
| 24 | apart | - |  | 0.35 | 0.35 | warming | (none left) |  |
| 25 | apart | - |  | 0.40 | 0.40 | warming | (none left) |  |
| 26 | apart | - | room | 0.45 | 0.45 | warming | (none left) |  |
| 27 | reconciliation | up |  | 0.55 | 0.55 | close | (none left) |  |
| 28 | reconciliation | up |  | 0.60 | 0.60 | close | (none left) |  |
| 29 | reconciliation | - | ask | 0.55 | 0.55 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.58 | 0.58 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.60 | 0.60 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.65 | 0.65 | close | (none left) |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.05 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.10 | 0.10 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.05 | 0.05 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.10 | 0.10 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.20 | 0.20 | warming | Something in common | completed |
| 6 | warmth | up |  | 0.30 | 0.30 | warming | A first confidence | skipped |
| 7 | warmth | up |  | 0.40 | 0.40 | warming | A small kindness | completed |
| 8 | warmth | - | ask | 0.30 | 0.30 | warming | A disagreement | completed |
| 9 | warmth | up |  | 0.40 | 0.40 | warming | Distance |  |
| 10 | warmth | - | room | 0.45 | 0.45 | warming | Distance |  |
| 11 | warmth | up |  | 0.55 | 0.55 | close | Distance |  |
| 12 | slight | down |  | 0.50 | 0.50 | close | Distance |  |
| 13 | slight | down |  | 0.35 | 0.35 | warming | Distance | completed |
| 14 | slight | - | room | 0.30 | 0.30 | warming | The truth |  |
| 15 | argument | down |  | 0.15 | 0.15 | warming | The truth | completed |
| 16 | argument | down |  | -0.10 | 0.00 | uncertain | A choice |  |
| 17 | argument | down |  | -0.40 | -0.15 | wary | A choice | skipped |
| 18 | argument | down | ask | -0.10 | -0.10 | uncertain | A reconciliation | completed |
| 19 | argument | down | quiet | 0.00 | 0.00 | uncertain | What comes next |  |
| 20 | apology | up |  | 0.15 | 0.15 | warming | What comes next | completed |
| 21 | apology | - | ask | 0.25 | 0.25 | warming | (none left) |  |
| 22 | apology | up |  | 0.30 | 0.30 | warming | (none left) |  |
| 23 | apology | up |  | 0.30 | 0.30 | warming | (none left) |  |
| 24 | apart | - |  | 0.35 | 0.35 | warming | (none left) |  |
| 25 | apart | - |  | 0.40 | 0.40 | warming | (none left) |  |
| 26 | apart | - | room | 0.45 | 0.45 | warming | (none left) |  |
| 27 | reconciliation | up |  | 0.55 | 0.55 | close | (none left) |  |
| 28 | reconciliation | up |  | 0.60 | 0.60 | close | (none left) |  |
| 29 | reconciliation | - | ask | 0.58 | 0.58 | close | (none left) |  |
| 30 | reconciliation | up |  | 0.62 | 0.62 | close | (none left) |  |
| 31 | reconciliation | - | room | 0.65 | 0.65 | close | (none left) |  |
| 32 | reconciliation | - |  | 0.70 | 0.70 | close | (none left) |  |
