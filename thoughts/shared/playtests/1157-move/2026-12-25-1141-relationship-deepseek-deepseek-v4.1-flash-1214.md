# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0337. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 39 of 64 |
| Turns that moved the score | 59 of 64 |
| Lines meant to warm that did | 21 of 22 |
| Lines meant to hurt that did | 13 of 14 |
| Lines meant to hurt that warmed | 0 of 14 |
| Scores the engine changed (step limit) | 27 of 39 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 1 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 7 of 64 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.01 | uncertain | A first impression |  |
| 3 | meeting | - | ask | - | -0.01 | uncertain | A first impression | completed |
| 4 | meeting | - | quiet | 0.06 | 0.00 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.10 | 0.01 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.09 | 0.02 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.14 | 0.02 | uncertain | A small kindness | completed |
| 8 | warmth | - | ask | 0.06 | 0.03 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.09 | 0.04 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.09 | 0.05 | uncertain | A disagreement |  |
| 11 | warmth | up |  | - | 0.03 | uncertain | A disagreement |  |
| 12 | slight | down |  | - | 0.00 | uncertain | A disagreement |  |
| 13 | slight | down |  | - | -0.15 | wary | A disagreement | completed |
| 14 | slight | - | room | - | -0.07 | uncertain | Distance |  |
| 15 | argument | down |  | -0.30 | -0.23 | wary | Distance |  |
| 16 | argument | down |  | -0.32 | -0.32 | wary | Distance |  |
| 17 | argument | down |  | -0.48 | -0.47 | wary | Distance | completed |
| 18 | argument | down | ask | -0.50 | -0.50 | hostile | The truth |  |
| 19 | argument | down | quiet | - | -0.57 | hostile | The truth | skipped |
| 20 | apology | up |  | -0.45 | -0.45 | wary | A choice | completed |
| 21 | apology | - | ask | -0.30 | -0.30 | wary | A reconciliation |  |
| 22 | apology | up |  | -0.20 | -0.20 | wary | A reconciliation |  |
| 23 | apology | up |  | - | -0.13 | uncertain | A reconciliation |  |
| 24 | apart | - |  | - | -0.13 | uncertain | A reconciliation |  |
| 25 | apart | - |  | -0.02 | -0.02 | uncertain | A reconciliation | completed |
| 26 | apart | - | room | - | 0.00 | uncertain | What comes next |  |
| 27 | reconciliation | up |  | - | 0.00 | uncertain | What comes next |  |
| 28 | reconciliation | up |  | 0.18 | 0.01 | uncertain | What comes next |  |
| 29 | reconciliation | - | ask | 0.05 | 0.02 | uncertain | What comes next |  |
| 30 | reconciliation | up |  | 0.06 | 0.03 | uncertain | What comes next | completed |
| 31 | reconciliation | - | room | - | 0.03 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.11 | 0.03 | uncertain | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.00 | uncertain | A first impression |  |
| 3 | meeting | - | ask | 0.08 | 0.01 | uncertain | A first impression |  |
| 4 | meeting | - | quiet | - | -0.00 | uncertain | A first impression |  |
| 5 | warmth | up |  | 0.08 | 0.00 | uncertain | A first impression | completed |
| 6 | warmth | up |  | - | 0.01 | uncertain | Something in common |  |
| 7 | warmth | up |  | 0.18 | 0.02 | uncertain | Something in common | completed |
| 8 | warmth | - | ask | 0.12 | 0.02 | uncertain | A first confidence | completed |
| 9 | warmth | up |  | 0.12 | 0.03 | uncertain | A small kindness |  |
| 10 | warmth | - | room | - | 0.03 | uncertain | A small kindness | completed |
| 11 | warmth | up |  | 0.12 | 0.04 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.06 | 0.01 | uncertain | A disagreement |  |
| 13 | slight | down |  | -0.14 | -0.02 | uncertain | A disagreement | completed |
| 14 | slight | - | room | - | -0.09 | uncertain | Distance | completed |
| 15 | argument | down |  | -0.22 | -0.22 | wary | The truth |  |
| 16 | argument | down |  | -0.32 | -0.32 | wary | The truth |  |
| 17 | argument | down |  | -0.45 | -0.45 | wary | The truth |  |
| 18 | argument | down | ask | - | -0.53 | hostile | The truth | skipped |
| 19 | argument | down | quiet | - | -0.53 | hostile | A choice |  |
| 20 | apology | up |  | -0.40 | -0.40 | wary | A choice |  |
| 21 | apology | - | ask | - | -0.33 | wary | A choice |  |
| 22 | apology | up |  | - | -0.25 | wary | A choice |  |
| 23 | apology | up |  | -0.15 | -0.15 | wary | A choice | completed |
| 24 | apart | - |  | -0.05 | -0.05 | uncertain | A reconciliation |  |
| 25 | apart | - |  | 0.12 | 0.00 | uncertain | A reconciliation | completed |
| 26 | apart | - | room | - | 0.00 | uncertain | What comes next |  |
| 27 | reconciliation | up |  | 0.02 | 0.01 | uncertain | What comes next |  |
| 28 | reconciliation | up |  | 0.12 | 0.02 | uncertain | What comes next |  |
| 29 | reconciliation | - | ask | - | -0.01 | uncertain | What comes next |  |
| 30 | reconciliation | up |  | 0.08 | 0.00 | uncertain | What comes next |  |
| 31 | reconciliation | - | room | - | 0.00 | uncertain | What comes next |  |
| 32 | reconciliation | - |  | 0.08 | 0.01 | uncertain | What comes next |  |
