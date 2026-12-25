# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0309. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 45 of 64 |
| Turns that moved the score | 63 of 64 |
| Lines meant to warm that did | 19 of 22 |
| Lines meant to hurt that did | 13 of 14 |
| Lines meant to hurt that warmed | 1 of 14 |
| Scores the engine changed (step limit) | 28 of 45 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 0 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 6 of 64 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.15 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | - | 0.01 | uncertain | Something in common | completed |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | A first confidence |  |
| 4 | meeting | - | quiet | 0.15 | 0.01 | uncertain | A first confidence | completed |
| 5 | warmth | up |  | 0.12 | 0.02 | uncertain | A small kindness | completed |
| 6 | warmth | up |  | 0.06 | 0.02 | uncertain | A disagreement |  |
| 7 | warmth | up |  | 0.10 | 0.03 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | - | 0.03 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.01 | 0.01 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.10 | 0.02 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.00 | 0.00 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.25 | -0.15 | wary | A disagreement | completed |
| 13 | slight | down |  | - | -0.30 | wary | Distance | completed |
| 14 | slight | - | room | - | -0.38 | wary | The truth |  |
| 15 | argument | down |  | - | -0.53 | hostile | The truth | completed |
| 16 | argument | down |  | -0.60 | -0.60 | hostile | A choice |  |
| 17 | argument | down |  | -0.70 | -0.70 | hostile | A choice |  |
| 18 | argument | down | ask | -0.55 | -0.55 | hostile | A choice |  |
| 19 | argument | down | quiet | -0.75 | -0.70 | hostile | A choice |  |
| 20 | apology | up |  | - | -0.63 | hostile | A choice |  |
| 21 | apology | - | ask | -0.50 | -0.50 | hostile | A choice |  |
| 22 | apology | up |  | -0.35 | -0.35 | wary | A choice |  |
| 23 | apology | up |  | -0.20 | -0.20 | wary | A choice |  |
| 24 | apart | - |  | -0.10 | -0.10 | uncertain | A choice |  |
| 25 | apart | - |  | - | -0.03 | uncertain | A choice |  |
| 26 | apart | - | room | - | 0.00 | uncertain | A choice |  |
| 27 | reconciliation | up |  | 0.15 | 0.01 | uncertain | A choice |  |
| 28 | reconciliation | up |  | 0.16 | 0.02 | uncertain | A choice | completed |
| 29 | reconciliation | - | ask | 0.06 | 0.02 | uncertain | A reconciliation |  |
| 30 | reconciliation | up |  | 0.12 | 0.03 | uncertain | A reconciliation | completed |
| 31 | reconciliation | - | room | 0.09 | 0.04 | uncertain | What comes next |  |
| 32 | reconciliation | - |  | 0.08 | 0.05 | uncertain | What comes next |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.05 | 0.02 | uncertain | Something in common |  |
| 3 | meeting | - | ask | - | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.10 | 0.01 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.12 | 0.02 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.12 | 0.02 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.12 | 0.03 | uncertain | A small kindness | completed |
| 8 | warmth | - | ask | 0.08 | 0.04 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.00 | 0.01 | uncertain | A disagreement |  |
| 10 | warmth | - | room | - | 0.01 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.04 | 0.02 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.06 | -0.01 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.12 | -0.12 | uncertain | Distance | completed |
| 14 | slight | - | room | - | -0.12 | uncertain | The truth |  |
| 15 | argument | down |  | - | -0.27 | wary | The truth |  |
| 16 | argument | down |  | -0.35 | -0.35 | wary | The truth |  |
| 17 | argument | down |  | -0.45 | -0.45 | wary | The truth | completed |
| 18 | argument | down | ask | -0.50 | -0.50 | hostile | A choice |  |
| 19 | argument | down | quiet | - | -0.57 | hostile | A choice |  |
| 20 | apology | up |  | -0.45 | -0.45 | wary | A choice |  |
| 21 | apology | - | ask | -0.30 | -0.30 | wary | A choice |  |
| 22 | apology | up |  | - | -0.15 | wary | A choice |  |
| 23 | apology | up |  | 0.00 | 0.00 | uncertain | A choice |  |
| 24 | apart | - |  | - | -0.07 | uncertain | A choice |  |
| 25 | apart | - |  | 0.05 | 0.00 | uncertain | A choice |  |
| 26 | apart | - | room | - | 0.00 | uncertain | A choice |  |
| 27 | reconciliation | up |  | - | 0.01 | uncertain | A choice |  |
| 28 | reconciliation | up |  | - | 0.01 | uncertain | A choice |  |
| 29 | reconciliation | - | ask | - | -0.00 | uncertain | A choice |  |
| 30 | reconciliation | up |  | 0.18 | 0.00 | uncertain | A choice |  |
| 31 | reconciliation | - | room | 0.02 | 0.01 | uncertain | A choice |  |
| 32 | reconciliation | - |  | 0.05 | 0.02 | uncertain | A choice |  |
