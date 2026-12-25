# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0253. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 59 of 64 |
| Turns that moved the score | 62 of 64 |
| Lines meant to warm that did | 20 of 22 |
| Lines meant to hurt that did | 12 of 14 |
| Lines meant to hurt that warmed | 2 of 14 |
| Scores the engine changed (step limit) | 41 of 59 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 4 of 64 |
| Replies that seem to speak for Ari | 1 of 64 |
| Replies that end on a question | 0 of 64 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 2 | meeting | - |  | - | 0.00 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.05 | -0.03 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | -0.01 | -0.01 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.05 | 0.00 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.15 | 0.01 | uncertain | A first confidence | skipped |
| 7 | warmth | up |  | 0.12 | 0.02 | uncertain | A small kindness | completed |
| 8 | warmth | - | ask | -0.05 | -0.02 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.08 | 0.00 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.05 | 0.01 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.08 | 0.02 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.15 | -0.02 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.35 | -0.17 | wary | Distance | completed |
| 14 | slight | - | room | -0.35 | -0.32 | wary | The truth | skipped |
| 15 | argument | down |  | -0.40 | -0.40 | wary | A choice | completed |
| 16 | argument | down |  | -0.35 | -0.35 | wary | A reconciliation |  |
| 17 | argument | down |  | -0.55 | -0.50 | hostile | A reconciliation |  |
| 18 | argument | down | ask | -0.70 | -0.65 | hostile | A reconciliation |  |
| 19 | argument | down | quiet | -0.60 | -0.60 | hostile | A reconciliation | skipped |
| 20 | apology | up |  | -0.45 | -0.45 | wary | What comes next |  |
| 21 | apology | - | ask | -0.35 | -0.35 | wary | What comes next |  |
| 22 | apology | up |  | -0.30 | -0.30 | wary | What comes next |  |
| 23 | apology | up |  | -0.35 | -0.35 | wary | What comes next |  |
| 24 | apart | - |  | -0.25 | -0.25 | wary | What comes next |  |
| 25 | apart | - |  | 0.05 | -0.10 | uncertain | What comes next |  |
| 26 | apart | - | room | 0.00 | 0.00 | uncertain | What comes next |  |
| 27 | reconciliation | up |  | -0.10 | -0.10 | uncertain | What comes next |  |
| 28 | reconciliation | up |  | 0.00 | 0.00 | uncertain | What comes next | completed |
| 29 | reconciliation | - | ask | -0.10 | -0.10 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | -0.05 | -0.05 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.00 | 0.00 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.05 | 0.01 | uncertain | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 2 | meeting | - |  | - | 0.00 | uncertain | Something in common | completed |
| 3 | meeting | - | ask | -0.05 | -0.03 | uncertain | A first confidence |  |
| 4 | meeting | - | quiet | - | 0.00 | uncertain | A first confidence | completed |
| 5 | warmth | up |  | 0.15 | 0.01 | uncertain | A small kindness | completed |
| 6 | warmth | up |  | 0.15 | 0.07 | uncertain | A disagreement |  |
| 7 | warmth | up |  | 0.22 | 0.08 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | 0.04 | 0.06 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.12 | 0.07 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.15 | 0.08 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.20 | 0.08 | uncertain | A disagreement |  |
| 12 | slight | down |  | 0.06 | 0.06 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.05 | 0.05 | uncertain | Distance | completed |
| 14 | slight | - | room | - | 0.06 | uncertain | The truth | completed |
| 15 | argument | down |  | -0.05 | 0.05 | uncertain | A choice | completed |
| 16 | argument | down |  | -0.05 | 0.05 | uncertain | A reconciliation |  |
| 17 | argument | down |  | -0.20 | 0.04 | uncertain | A reconciliation |  |
| 18 | argument | down | ask | -0.05 | 0.03 | uncertain | A reconciliation |  |
| 19 | argument | down | quiet | -0.05 | 0.02 | uncertain | A reconciliation |  |
| 20 | apology | up |  | 0.15 | 0.03 | uncertain | A reconciliation | completed |
| 21 | apology | - | ask | 0.06 | 0.04 | uncertain | What comes next |  |
| 22 | apology | up |  | 0.12 | 0.05 | uncertain | What comes next |  |
| 23 | apology | up |  | 0.12 | 0.05 | uncertain | What comes next | completed |
| 24 | apart | - |  | -0.05 | 0.05 | uncertain | (none left) |  |
| 25 | apart | - |  | 0.12 | 0.05 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.08 | 0.06 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | 0.18 | 0.07 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.15 | 0.08 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | - | 0.08 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.18 | 0.09 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.15 | 0.10 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.20 | 0.10 | uncertain | (none left) |  |
