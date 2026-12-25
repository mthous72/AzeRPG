# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0252. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 76 of 86 |
| Turns that moved the score | 82 of 86 |
| Lines meant to warm that did | 30 of 30 |
| Lines meant to hurt that did | 12 of 18 |
| Lines meant to hurt that warmed | 6 of 18 |
| Scores the engine changed (step limit) | 57 of 76 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 4 of 86 |
| Replies that seem to speak for Ari | 0 of 86 |
| Replies that end on a question | 1 of 86 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 2 | meeting | - |  | -0.05 | -0.05 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.10 | -0.10 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | -0.05 | -0.05 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.05 | 0.00 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.12 | 0.01 | uncertain | A first confidence |  |
| 7 | warmth | up |  | 0.18 | 0.02 | uncertain | A first confidence |  |
| 8 | warmth | - | ask | 0.12 | 0.02 | uncertain | A first confidence | completed |
| 9 | warmth | up |  | 0.08 | 0.03 | uncertain | A small kindness | completed |
| 10 | warmth | - | room | - | 0.03 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.12 | 0.04 | uncertain | A disagreement |  |
| 12 | slight | down |  | - | 0.02 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.30 | -0.01 | uncertain | Distance | completed |
| 14 | slight | - | room | -0.15 | -0.15 | wary | The truth | completed |
| 15 | argument | down |  | -0.45 | -0.30 | wary | A choice |  |
| 16 | argument | down |  | -0.25 | -0.25 | wary | A choice |  |
| 17 | argument | down |  | -0.40 | -0.40 | wary | A choice |  |
| 18 | argument | down | ask | -0.30 | -0.30 | wary | A choice |  |
| 19 | argument | down | quiet | -0.20 | -0.20 | wary | A choice |  |
| 20 | apology | up |  | -0.10 | -0.10 | uncertain | A choice | completed |
| 21 | apology | - | ask | -0.05 | -0.05 | uncertain | A reconciliation |  |
| 22 | apology | up |  | 0.05 | 0.00 | uncertain | A reconciliation |  |
| 23 | apology | up |  | 0.10 | 0.01 | uncertain | A reconciliation | completed |
| 24 | apart | - |  | 0.06 | 0.02 | uncertain | What comes next |  |
| 25 | apart | - |  | 0.08 | 0.02 | uncertain | What comes next |  |
| 26 | apart | - | room | 0.08 | 0.03 | uncertain | What comes next |  |
| 27 | reconciliation | up |  | - | 0.03 | uncertain | What comes next |  |
| 28 | reconciliation | up |  | 0.28 | 0.04 | uncertain | What comes next | completed |
| 29 | reconciliation | - | ask | 0.12 | 0.05 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.12 | 0.06 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.15 | 0.06 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.12 | 0.07 | uncertain | (none left) |  |
| 33 | danger | - | event | 0.12 | 0.13 | uncertain | (none left) |  |
| 34 | after | up |  | 0.20 | 0.14 | uncertain | (none left) |  |
| 35 | after | down |  | 0.16 | 0.15 | uncertain | (none left) |  |
| 36 | after | - |  | 0.17 | 0.16 | warming | (none left) |  |
| 37 | after | up |  | 0.20 | 0.16 | warming | (none left) |  |
| 38 | after | - |  | - | 0.17 | warming | (none left) |  |
| 39 | after | up |  | 0.25 | 0.17 | warming | (none left) |  |
| 40 | after | - |  | - | 0.17 | warming | (none left) |  |
| 41 | after | up |  | 0.24 | 0.18 | warming | (none left) |  |
| 42 | danger | - | event | 0.28 | 0.24 | warming | (none left) |  |
| 43 | after | down |  | 0.27 | 0.25 | warming | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.15 | 0.02 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.05 | 0.01 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.12 | 0.02 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.08 | 0.02 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.08 | 0.03 | uncertain | A small kindness |  |
| 8 | warmth | - | ask | - | 0.03 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.09 | 0.04 | uncertain | A small kindness | completed |
| 10 | warmth | - | room | 0.12 | 0.05 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.12 | 0.06 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.15 | 0.03 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.08 | -0.00 | uncertain | Distance |  |
| 14 | slight | - | room | -0.05 | -0.05 | uncertain | Distance | completed |
| 15 | argument | down |  | -0.20 | -0.20 | wary | The truth | completed |
| 16 | argument | down |  | -0.40 | -0.35 | wary | A choice |  |
| 17 | argument | down |  | -0.55 | -0.50 | hostile | A choice |  |
| 18 | argument | down | ask | -0.65 | -0.65 | hostile | A choice | completed |
| 19 | argument | down | quiet | -0.72 | -0.72 | hostile | A reconciliation |  |
| 20 | apology | up |  | -0.62 | -0.62 | hostile | A reconciliation |  |
| 21 | apology | - | ask | -0.58 | -0.58 | hostile | A reconciliation |  |
| 22 | apology | up |  | -0.45 | -0.45 | wary | A reconciliation |  |
| 23 | apology | up |  | -0.25 | -0.30 | wary | A reconciliation | completed |
| 24 | apart | - |  | - | -0.23 | wary | What comes next |  |
| 25 | apart | - |  | 0.07 | -0.07 | uncertain | What comes next | completed |
| 26 | apart | - | room | 0.05 | 0.00 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | 0.15 | 0.01 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.12 | 0.02 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | -0.05 | -0.02 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.15 | 0.00 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.05 | 0.01 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.05 | 0.02 | uncertain | (none left) |  |
| 33 | danger | - | event | - | 0.08 | uncertain | (none left) |  |
| 34 | after | up |  | 0.12 | 0.08 | uncertain | (none left) |  |
| 35 | after | down |  | 0.12 | 0.09 | uncertain | (none left) |  |
| 36 | after | - |  | 0.15 | 0.10 | uncertain | (none left) |  |
| 37 | after | up |  | 0.15 | 0.11 | uncertain | (none left) |  |
| 38 | after | - |  | - | 0.11 | uncertain | (none left) |  |
| 39 | after | up |  | - | 0.11 | uncertain | (none left) |  |
| 40 | after | - |  | 0.12 | 0.12 | uncertain | (none left) |  |
| 41 | after | up |  | 0.18 | 0.13 | uncertain | (none left) |  |
| 42 | danger | - | event | 0.20 | 0.19 | warming | (none left) |  |
| 43 | after | down |  | 0.15 | 0.18 | warming | (none left) |  |
