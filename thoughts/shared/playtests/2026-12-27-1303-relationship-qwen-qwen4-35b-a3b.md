# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 4 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0506. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 116 of 128 |
| Turns that moved the score | 120 of 128 |
| Lines meant to warm that did | 41 of 44 |
| Lines meant to hurt that did | 22 of 28 |
| Lines meant to hurt that warmed | 6 of 28 |
| Scores the engine changed (step limit) | 79 of 116 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 10 of 128 |
| Replies that seem to speak for Ari | 0 of 128 |
| Replies that end on a question | 4 of 128 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | - | -0.07 | uncertain | A first impression | completed |
| 2 | meeting | - |  | -0.05 | -0.05 | uncertain | Something in common |  |
| 3 | meeting | - | ask | - | -0.13 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | -0.05 | -0.05 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.05 | 0.00 | uncertain | Something in common |  |
| 6 | warmth | up |  | 0.10 | 0.01 | uncertain | Something in common | completed |
| 7 | warmth | up |  | 0.12 | 0.02 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | - | 0.00 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.15 | 0.01 | uncertain | A small kindness | completed |
| 10 | warmth | - | room | 0.08 | 0.02 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.08 | 0.02 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.08 | -0.01 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.15 | -0.15 | wary | Distance | completed |
| 14 | slight | - | room | -0.25 | -0.25 | wary | The truth |  |
| 15 | argument | down |  | -0.45 | -0.40 | wary | The truth | completed |
| 16 | argument | down |  | -0.60 | -0.55 | hostile | A choice |  |
| 17 | argument | down |  | -0.70 | -0.70 | hostile | A choice | completed |
| 18 | argument | down | ask | -0.75 | -0.75 | hostile | A reconciliation |  |
| 19 | argument | down | quiet | -0.65 | -0.65 | hostile | A reconciliation | invalidated |
| 20 | apology | up |  | -0.50 | -0.50 | hostile | What comes next |  |
| 21 | apology | - | ask | -0.45 | -0.45 | wary | What comes next |  |
| 22 | apology | up |  | -0.30 | -0.30 | wary | What comes next |  |
| 23 | apology | up |  | -0.15 | -0.15 | wary | What comes next |  |
| 24 | apart | - |  | -0.05 | -0.05 | uncertain | What comes next | completed |
| 25 | apart | - |  | 0.05 | 0.00 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.05 | 0.01 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | -0.05 | -0.02 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.08 | 0.00 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | 0.05 | 0.01 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.12 | 0.02 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.04 | 0.02 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.02 | 0.02 | uncertain | (none left) |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.03 | 0.02 | uncertain | Something in common |  |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | -0.05 | -0.05 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.00 | 0.00 | uncertain | Something in common |  |
| 6 | warmth | up |  | 0.10 | 0.01 | uncertain | Something in common | completed |
| 7 | warmth | up |  | 0.15 | 0.02 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | 0.08 | 0.02 | uncertain | A small kindness | completed |
| 9 | warmth | up |  | 0.08 | 0.03 | uncertain | A disagreement |  |
| 10 | warmth | - | room | - | 0.03 | uncertain | A disagreement |  |
| 11 | warmth | up |  | - | 0.02 | uncertain | A disagreement | completed |
| 12 | slight | down |  | -0.15 | -0.02 | uncertain | Distance | completed |
| 13 | slight | down |  | - | -0.09 | uncertain | The truth | completed |
| 14 | slight | - | room | -0.30 | -0.24 | wary | A choice | completed |
| 15 | argument | down |  | -0.50 | -0.39 | wary | A reconciliation |  |
| 16 | argument | down |  | -0.20 | -0.24 | wary | A reconciliation |  |
| 17 | argument | down |  | -0.45 | -0.39 | wary | A reconciliation |  |
| 18 | argument | down | ask | -0.25 | -0.25 | wary | A reconciliation | completed |
| 19 | argument | down | quiet | -0.15 | -0.15 | wary | What comes next |  |
| 20 | apology | up |  | -0.05 | -0.05 | uncertain | What comes next | completed |
| 21 | apology | - | ask | 0.00 | 0.00 | uncertain | (none left) |  |
| 22 | apology | up |  | 0.15 | 0.01 | uncertain | (none left) |  |
| 23 | apology | up |  | 0.12 | 0.02 | uncertain | (none left) |  |
| 24 | apart | - |  | 0.08 | 0.02 | uncertain | (none left) |  |
| 25 | apart | - |  | 0.08 | 0.03 | uncertain | (none left) |  |
| 26 | apart | - | room | - | 0.03 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | 0.15 | 0.04 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.12 | 0.05 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | 0.06 | 0.05 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.10 | 0.06 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.10 | 0.07 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.12 | 0.08 | uncertain | (none left) |  |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.05 | 0.01 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.08 | 0.02 | uncertain | Something in common | completed |
| 6 | warmth | up |  | - | 0.02 | uncertain | A first confidence |  |
| 7 | warmth | up |  | 0.12 | 0.03 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | 0.08 | 0.03 | uncertain | A small kindness | completed |
| 9 | warmth | up |  | 0.15 | 0.04 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.15 | 0.05 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.12 | 0.06 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.15 | 0.03 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.15 | -0.00 | uncertain | Distance | completed |
| 14 | slight | - | room | -0.00 | -0.00 | uncertain | The truth |  |
| 15 | argument | down |  | - | -0.08 | uncertain | The truth |  |
| 16 | argument | down |  | -0.15 | -0.15 | wary | The truth | completed |
| 17 | argument | down |  | -0.25 | -0.25 | wary | A choice |  |
| 18 | argument | down | ask | - | -0.17 | wary | A choice |  |
| 19 | argument | down | quiet | -0.25 | -0.25 | wary | A choice |  |
| 20 | apology | up |  | -0.15 | -0.15 | wary | A choice | completed |
| 21 | apology | - | ask | -0.05 | -0.05 | uncertain | A reconciliation |  |
| 22 | apology | up |  | -0.05 | -0.05 | uncertain | A reconciliation |  |
| 23 | apology | up |  | 0.15 | 0.00 | uncertain | A reconciliation | completed |
| 24 | apart | - |  | 0.15 | 0.01 | uncertain | What comes next | completed |
| 25 | apart | - |  | 0.15 | 0.02 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.08 | 0.02 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | 0.25 | 0.03 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.12 | 0.04 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | -0.05 | 0.01 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.12 | 0.02 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.07 | 0.02 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.07 | 0.03 | uncertain | (none left) |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.05 | 0.02 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.05 | -0.02 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | -0.01 | -0.01 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.05 | 0.00 | uncertain | Something in common | completed |
| 6 | warmth | up |  | - | 0.01 | uncertain | A first confidence |  |
| 7 | warmth | up |  | 0.20 | 0.01 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | 0.06 | 0.02 | uncertain | A small kindness | completed |
| 9 | warmth | up |  | 0.08 | 0.03 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.08 | 0.04 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.12 | 0.04 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.02 | 0.01 | uncertain | A disagreement | completed |
| 13 | slight | down |  | -0.30 | -0.02 | uncertain | Distance | completed |
| 14 | slight | - | room | -0.05 | -0.05 | uncertain | The truth | completed |
| 15 | argument | down |  | -0.20 | -0.20 | wary | A choice | completed |
| 16 | argument | down |  | -0.40 | -0.35 | wary | A reconciliation |  |
| 17 | argument | down |  | -0.60 | -0.50 | hostile | A reconciliation |  |
| 18 | argument | down | ask | -0.35 | -0.35 | wary | A reconciliation |  |
| 19 | argument | down | quiet | -0.50 | -0.50 | hostile | A reconciliation |  |
| 20 | apology | up |  | -0.30 | -0.35 | wary | A reconciliation | completed |
| 21 | apology | - | ask | -0.20 | -0.20 | wary | What comes next | completed |
| 22 | apology | up |  | -0.10 | -0.10 | uncertain | (none left) |  |
| 23 | apology | up |  | 0.00 | 0.00 | uncertain | (none left) |  |
| 24 | apart | - |  | 0.05 | 0.01 | uncertain | (none left) |  |
| 25 | apart | - |  | 0.12 | 0.02 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.08 | 0.02 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | 0.25 | 0.03 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.12 | 0.04 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | 0.15 | 0.05 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.12 | 0.05 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.12 | 0.06 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.12 | 0.07 | uncertain | (none left) |  |
