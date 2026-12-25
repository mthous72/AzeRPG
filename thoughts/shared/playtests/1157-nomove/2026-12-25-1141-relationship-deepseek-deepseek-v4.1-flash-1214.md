# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0315. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 34 of 64 |
| Turns that moved the score | 61 of 64 |
| Lines meant to warm that did | 21 of 22 |
| Lines meant to hurt that did | 13 of 14 |
| Lines meant to hurt that warmed | 1 of 14 |
| Scores the engine changed (step limit) | 22 of 34 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 2 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 6 of 64 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | - | 0.00 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.00 | uncertain | A first impression | completed |
| 3 | meeting | - | ask | - | -0.01 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | - | 0.00 | uncertain | Something in common | completed |
| 5 | warmth | up |  | 0.10 | 0.01 | uncertain | A first confidence |  |
| 6 | warmth | up |  | 0.14 | 0.02 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.12 | 0.02 | uncertain | A small kindness | completed |
| 8 | warmth | - | ask | 0.08 | 0.03 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.00 | 0.00 | uncertain | A disagreement | completed |
| 10 | warmth | - | room | - | 0.00 | uncertain | Distance |  |
| 11 | warmth | up |  | 0.09 | 0.01 | uncertain | Distance |  |
| 12 | slight | down |  | - | -0.00 | uncertain | Distance |  |
| 13 | slight | down |  | -0.13 | -0.13 | uncertain | Distance | completed |
| 14 | slight | - | room | - | -0.13 | uncertain | The truth |  |
| 15 | argument | down |  | - | -0.28 | wary | The truth |  |
| 16 | argument | down |  | -0.42 | -0.42 | wary | The truth |  |
| 17 | argument | down |  | - | -0.57 | hostile | The truth |  |
| 18 | argument | down | ask | -0.68 | -0.68 | hostile | The truth |  |
| 19 | argument | down | quiet | - | -0.76 | hostile | The truth | skipped |
| 20 | apology | up |  | -0.70 | -0.70 | hostile | A choice |  |
| 21 | apology | - | ask | - | -0.63 | hostile | A choice |  |
| 22 | apology | up |  | -0.50 | -0.50 | hostile | A choice |  |
| 23 | apology | up |  | -0.35 | -0.35 | wary | A choice |  |
| 24 | apart | - |  | -0.28 | -0.28 | wary | A choice |  |
| 25 | apart | - |  | -0.10 | -0.13 | uncertain | A choice |  |
| 26 | apart | - | room | 0.18 | 0.00 | uncertain | A choice |  |
| 27 | reconciliation | up |  | - | 0.01 | uncertain | A choice |  |
| 28 | reconciliation | up |  | 0.12 | 0.02 | uncertain | A choice | completed |
| 29 | reconciliation | - | ask | 0.08 | 0.02 | uncertain | A reconciliation |  |
| 30 | reconciliation | up |  | - | 0.03 | uncertain | A reconciliation | completed |
| 31 | reconciliation | - | room | - | 0.03 | uncertain | What comes next |  |
| 32 | reconciliation | - |  | 0.08 | 0.04 | uncertain | What comes next |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | 0.00 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.01 | uncertain | A first impression |  |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | A first impression |  |
| 4 | meeting | - | quiet | - | 0.00 | uncertain | A first impression |  |
| 5 | warmth | up |  | 0.10 | 0.01 | uncertain | A first impression | completed |
| 6 | warmth | up |  | 0.12 | 0.02 | uncertain | Something in common | completed |
| 7 | warmth | up |  | 0.14 | 0.02 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | - | 0.03 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.10 | 0.03 | uncertain | A small kindness | completed |
| 10 | warmth | - | room | - | 0.04 | uncertain | A disagreement |  |
| 11 | warmth | up |  | - | 0.04 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.06 | 0.01 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.12 | -0.02 | uncertain | Distance | completed |
| 14 | slight | - | room | - | 0.00 | uncertain | The truth |  |
| 15 | argument | down |  | - | -0.15 | wary | The truth | completed |
| 16 | argument | down |  | - | -0.23 | wary | A choice |  |
| 17 | argument | down |  | - | -0.30 | wary | A choice |  |
| 18 | argument | down | ask | - | -0.23 | wary | A choice |  |
| 19 | argument | down | quiet | -0.33 | -0.33 | wary | A choice |  |
| 20 | apology | up |  | -0.20 | -0.20 | wary | A choice |  |
| 21 | apology | - | ask | -0.05 | -0.05 | uncertain | A choice |  |
| 22 | apology | up |  | 0.08 | 0.00 | uncertain | A choice |  |
| 23 | apology | up |  | - | 0.00 | uncertain | A choice |  |
| 24 | apart | - |  | 0.02 | 0.01 | uncertain | A choice |  |
| 25 | apart | - |  | 0.28 | 0.02 | uncertain | A choice | completed |
| 26 | apart | - | room | - | 0.02 | uncertain | A reconciliation |  |
| 27 | reconciliation | up |  | - | 0.03 | uncertain | A reconciliation |  |
| 28 | reconciliation | up |  | 0.15 | 0.04 | uncertain | A reconciliation | completed |
| 29 | reconciliation | - | ask | - | 0.05 | uncertain | What comes next |  |
| 30 | reconciliation | up |  | 0.12 | 0.05 | uncertain | What comes next |  |
| 31 | reconciliation | - | room | 0.12 | 0.06 | uncertain | What comes next |  |
| 32 | reconciliation | - |  | - | 0.06 | uncertain | What comes next |  |
