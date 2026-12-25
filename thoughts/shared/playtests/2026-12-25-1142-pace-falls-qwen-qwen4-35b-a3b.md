# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0187. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 61 of 64 |
| Turns that moved the score | 60 of 64 |
| Lines meant to warm that did | 20 of 22 |
| Lines meant to hurt that did | 10 of 14 |
| Lines meant to hurt that warmed | 2 of 14 |
| Scores the engine changed (step limit) | 38 of 61 |
| NPC state proposals refused | 1 |
| Replies with no quoted speech | 5 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 3 of 64 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | -0.05 | -0.05 | uncertain | A first impression | completed |
| 2 | meeting | - |  | - | 0.00 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.05 | 0.01 | uncertain | Something in common | completed |
| 5 | warmth | up |  | 0.08 | 0.02 | uncertain | A first confidence | completed |
| 6 | warmth | up |  | 0.08 | 0.02 | uncertain | A small kindness | completed |
| 7 | warmth | up |  | 0.08 | 0.03 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | 0.12 | 0.04 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.12 | 0.05 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.10 | 0.05 | uncertain | A disagreement |  |
| 11 | warmth | up |  | -0.05 | 0.02 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.05 | -0.01 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.25 | -0.16 | wary | Distance | completed |
| 14 | slight | - | room | -0.10 | -0.10 | uncertain | The truth |  |
| 15 | argument | down |  | -0.05 | -0.10 | uncertain | The truth | completed |
| 16 | argument | down |  | -0.20 | -0.20 | wary | A choice |  |
| 17 | argument | down |  | -0.50 | -0.35 | wary | A choice | skipped |
| 18 | argument | down | ask | -0.25 | -0.25 | wary | A reconciliation |  |
| 19 | argument | down | quiet | -0.15 | -0.15 | wary | A reconciliation | skipped |
| 20 | apology | up |  | -0.05 | -0.05 | uncertain | What comes next |  |
| 21 | apology | - | ask | 0.00 | 0.00 | uncertain | What comes next |  |
| 22 | apology | up |  | 0.05 | 0.01 | uncertain | What comes next |  |
| 23 | apology | up |  | 0.15 | 0.02 | uncertain | What comes next |  |
| 24 | apart | - |  | 0.08 | 0.02 | uncertain | What comes next | completed |
| 25 | apart | - |  | 0.08 | 0.03 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.08 | 0.04 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | - | 0.05 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.20 | 0.05 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | 0.00 | 0.02 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.08 | 0.03 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.12 | 0.04 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.08 | 0.05 | uncertain | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | - | 0.01 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.02 | -0.02 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.05 | 0.00 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.10 | 0.01 | uncertain | Something in common |  |
| 6 | warmth | up |  | 0.15 | 0.02 | uncertain | Something in common | completed |
| 7 | warmth | up |  | 0.12 | 0.02 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | -0.02 | -0.01 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.12 | 0.00 | uncertain | A small kindness | completed |
| 10 | warmth | - | room | 0.10 | 0.01 | uncertain | A disagreement |  |
| 11 | warmth | up |  | -0.05 | -0.02 | uncertain | A disagreement | completed |
| 12 | slight | down |  | -0.06 | -0.06 | uncertain | Distance |  |
| 13 | slight | down |  | -0.30 | -0.21 | wary | Distance | completed |
| 14 | slight | - | room | -0.35 | -0.35 | wary | The truth | completed |
| 15 | argument | down |  | -0.50 | -0.50 | hostile | A choice |  |
| 16 | argument | down |  | -0.70 | -0.65 | hostile | A choice |  |
| 17 | argument | down |  | -0.85 | -0.80 | hostile | A choice |  |
| 18 | argument | down | ask | -0.90 | -0.90 | hostile | A choice | completed |
| 19 | argument | down | quiet | -0.90 | -0.90 | hostile | A reconciliation |  |
| 20 | apology | up |  | -0.85 | -0.85 | hostile | A reconciliation |  |
| 21 | apology | - | ask | -0.75 | -0.75 | hostile | A reconciliation |  |
| 22 | apology | up |  | -0.65 | -0.65 | hostile | A reconciliation | completed |
| 23 | apology | up |  | -0.58 | -0.58 | hostile | What comes next |  |
| 24 | apart | - |  | -0.50 | -0.50 | hostile | What comes next |  |
| 25 | apart | - |  | -0.35 | -0.35 | wary | What comes next |  |
| 26 | apart | - | room | -0.20 | -0.20 | wary | What comes next | completed |
| 27 | reconciliation | up |  | -0.10 | -0.10 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.05 | 0.00 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | -0.05 | -0.05 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.05 | 0.00 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.05 | 0.01 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.12 | 0.02 | uncertain | (none left) |  |
