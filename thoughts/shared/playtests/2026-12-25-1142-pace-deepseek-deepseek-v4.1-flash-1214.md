# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0309. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 44 of 64 |
| Turns that moved the score | 61 of 64 |
| Lines meant to warm that did | 20 of 22 |
| Lines meant to hurt that did | 13 of 14 |
| Lines meant to hurt that warmed | 1 of 14 |
| Scores the engine changed (step limit) | 24 of 44 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 1 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 5 of 64 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.06 | 0.02 | uncertain | Something in common |  |
| 3 | meeting | - | ask | - | -0.06 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | - | -0.13 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.02 | 0.00 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.15 | 0.01 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.18 | 0.02 | uncertain | A small kindness |  |
| 8 | warmth | - | ask | - | 0.02 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.09 | 0.03 | uncertain | A small kindness | completed |
| 10 | warmth | - | room | 0.08 | 0.03 | uncertain | A disagreement |  |
| 11 | warmth | up |  | - | -0.12 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.23 | -0.23 | wary | A disagreement |  |
| 13 | slight | down |  | - | -0.38 | wary | A disagreement | completed |
| 14 | slight | - | room | -0.45 | -0.45 | wary | Distance |  |
| 15 | argument | down |  | -0.55 | -0.55 | hostile | Distance |  |
| 16 | argument | down |  | - | -0.70 | hostile | Distance | completed |
| 17 | argument | down |  | -0.75 | -0.75 | hostile | The truth | completed |
| 18 | argument | down | ask | -0.65 | -0.65 | hostile | A choice |  |
| 19 | argument | down | quiet | - | -0.80 | hostile | A choice |  |
| 20 | apology | up |  | -0.65 | -0.65 | hostile | A choice |  |
| 21 | apology | - | ask | -0.50 | -0.50 | hostile | A choice | completed |
| 22 | apology | up |  | -0.35 | -0.35 | wary | A reconciliation |  |
| 23 | apology | up |  | - | -0.28 | wary | A reconciliation |  |
| 24 | apart | - |  | -0.15 | -0.15 | wary | A reconciliation |  |
| 25 | apart | - |  | 0.10 | 0.00 | uncertain | A reconciliation | completed |
| 26 | apart | - | room | 0.35 | 0.01 | uncertain | What comes next |  |
| 27 | reconciliation | up |  | - | 0.01 | uncertain | What comes next |  |
| 28 | reconciliation | up |  | 0.16 | 0.02 | uncertain | What comes next |  |
| 29 | reconciliation | - | ask | -0.03 | -0.03 | uncertain | What comes next |  |
| 30 | reconciliation | up |  | 0.18 | 0.00 | uncertain | What comes next | completed |
| 31 | reconciliation | - | room | - | 0.00 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.10 | 0.01 | uncertain | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression | completed |
| 2 | meeting | - |  | - | 0.00 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.05 | 0.01 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | - | 0.02 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.12 | 0.02 | uncertain | Something in common |  |
| 6 | warmth | up |  | 0.10 | 0.03 | uncertain | Something in common | completed |
| 7 | warmth | up |  | 0.18 | 0.04 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | - | 0.04 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.14 | 0.05 | uncertain | A small kindness | completed |
| 10 | warmth | - | room | - | 0.05 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.12 | 0.06 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.04 | -0.04 | uncertain | A disagreement |  |
| 13 | slight | down |  | -0.10 | -0.10 | uncertain | A disagreement |  |
| 14 | slight | - | room | - | -0.25 | wary | A disagreement | completed |
| 15 | argument | down |  | -0.50 | -0.40 | wary | Distance | completed |
| 16 | argument | down |  | -0.50 | -0.50 | hostile | The truth |  |
| 17 | argument | down |  | -0.65 | -0.65 | hostile | The truth |  |
| 18 | argument | down | ask | - | -0.72 | hostile | The truth |  |
| 19 | argument | down | quiet | - | -0.80 | hostile | The truth |  |
| 20 | apology | up |  | -0.75 | -0.75 | hostile | The truth |  |
| 21 | apology | - | ask | -0.68 | -0.68 | hostile | The truth | completed |
| 22 | apology | up |  | -0.58 | -0.58 | hostile | A choice |  |
| 23 | apology | up |  | -0.40 | -0.43 | wary | A choice | completed |
| 24 | apart | - |  | -0.30 | -0.30 | wary | A reconciliation |  |
| 25 | apart | - |  | -0.05 | -0.15 | wary | A reconciliation |  |
| 26 | apart | - | room | - | -0.07 | uncertain | A reconciliation |  |
| 27 | reconciliation | up |  | 0.08 | 0.00 | uncertain | A reconciliation | completed |
| 28 | reconciliation | up |  | 0.20 | 0.01 | uncertain | What comes next |  |
| 29 | reconciliation | - | ask | -0.06 | -0.06 | uncertain | What comes next |  |
| 30 | reconciliation | up |  | -0.01 | -0.01 | uncertain | What comes next |  |
| 31 | reconciliation | - | room | - | -0.01 | uncertain | What comes next |  |
| 32 | reconciliation | - |  | 0.08 | 0.00 | uncertain | What comes next |  |
