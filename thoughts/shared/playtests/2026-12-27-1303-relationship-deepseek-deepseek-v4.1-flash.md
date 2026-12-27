# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash

Pace steady, Story (no dice), default content limits, the template outline. 4 run(s) of up to 32 scripted turns after an opening. Reported cost $0.1268. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 98 of 128 |
| Turns that moved the score | 111 of 128 |
| Lines meant to warm that did | 40 of 44 |
| Lines meant to hurt that did | 24 of 28 |
| Lines meant to hurt that warmed | 4 of 28 |
| Scores the engine changed (step limit) | 56 of 98 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 7 of 128 |
| Replies that seem to speak for Ari | 0 of 128 |
| Replies that end on a question | 8 of 128 |
| Turns that failed | 0 |

## Run 1

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.00 | uncertain | A first impression |  |
| 3 | meeting | - | ask | -0.05 | -0.05 | uncertain | A first impression | completed |
| 4 | meeting | - | quiet | - | -0.05 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.02 | 0.00 | uncertain | Something in common |  |
| 6 | warmth | up |  | 0.15 | 0.01 | uncertain | Something in common | completed |
| 7 | warmth | up |  | 0.06 | 0.02 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | 0.11 | 0.02 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.09 | 0.03 | uncertain | A small kindness |  |
| 10 | warmth | - | room | 0.09 | 0.04 | uncertain | A small kindness |  |
| 11 | warmth | up |  | 0.12 | 0.05 | uncertain | A small kindness |  |
| 12 | slight | down |  | -0.06 | 0.02 | uncertain | A small kindness |  |
| 13 | slight | down |  | -0.08 | -0.02 | uncertain | A small kindness |  |
| 14 | slight | - | room | - | -0.02 | uncertain | A small kindness |  |
| 15 | argument | down |  | -0.14 | -0.14 | uncertain | A small kindness |  |
| 16 | argument | down |  | -0.18 | -0.18 | wary | A small kindness |  |
| 17 | argument | down |  | -0.26 | -0.26 | wary | A small kindness |  |
| 18 | argument | down | ask | -0.18 | -0.18 | wary | A small kindness |  |
| 19 | argument | down | quiet | -0.14 | -0.14 | uncertain | A small kindness |  |
| 20 | apology | up |  | -0.05 | -0.05 | uncertain | A small kindness |  |
| 21 | apology | - | ask | 0.05 | 0.00 | uncertain | A small kindness |  |
| 22 | apology | up |  | 0.15 | 0.01 | uncertain | A small kindness | completed |
| 23 | apology | up |  | 0.05 | 0.02 | uncertain | A disagreement |  |
| 24 | apart | - |  | - | 0.02 | uncertain | A disagreement |  |
| 25 | apart | - |  | 0.12 | 0.02 | uncertain | A disagreement |  |
| 26 | apart | - | room | 0.06 | 0.03 | uncertain | A disagreement |  |
| 27 | reconciliation | up |  | 0.05 | 0.04 | uncertain | A disagreement |  |
| 28 | reconciliation | up |  | - | 0.01 | uncertain | A disagreement | completed |
| 29 | reconciliation | - | ask | -0.06 | -0.02 | uncertain | Distance | completed |
| 30 | reconciliation | up |  | 0.02 | 0.00 | uncertain | The truth | completed |
| 31 | reconciliation | - | room | 0.10 | 0.01 | uncertain | A choice |  |
| 32 | reconciliation | - |  | 0.04 | 0.02 | uncertain | A choice |  |

## Run 2

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | - | 0.00 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.05 | 0.01 | uncertain | Something in common | completed |
| 3 | meeting | - | ask | - | -0.01 | uncertain | A first confidence |  |
| 4 | meeting | - | quiet | 0.02 | 0.00 | uncertain | A first confidence |  |
| 5 | warmth | up |  | 0.10 | 0.01 | uncertain | A first confidence | completed |
| 6 | warmth | up |  | 0.09 | 0.02 | uncertain | A small kindness | completed |
| 7 | warmth | up |  | 0.06 | 0.02 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | - | 0.03 | uncertain | A disagreement |  |
| 9 | warmth | up |  | - | 0.04 | uncertain | A disagreement |  |
| 10 | warmth | - | room | - | 0.04 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.10 | 0.05 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.06 | 0.02 | uncertain | A disagreement |  |
| 13 | slight | down |  | -0.06 | -0.02 | uncertain | A disagreement |  |
| 14 | slight | - | room | - | -0.17 | wary | A disagreement | completed |
| 15 | argument | down |  | -0.32 | -0.32 | wary | Distance |  |
| 16 | argument | down |  | -0.42 | -0.42 | wary | Distance |  |
| 17 | argument | down |  | -0.62 | -0.57 | hostile | Distance | completed |
| 18 | argument | down | ask | -0.54 | -0.54 | hostile | The truth |  |
| 19 | argument | down | quiet | - | -0.69 | hostile | The truth |  |
| 20 | apology | up |  | -0.55 | -0.55 | hostile | The truth |  |
| 21 | apology | - | ask | -0.45 | -0.45 | wary | The truth | completed |
| 22 | apology | up |  | -0.30 | -0.30 | wary | A choice |  |
| 23 | apology | up |  | - | -0.23 | wary | A choice |  |
| 24 | apart | - |  | - | -0.30 | wary | A choice |  |
| 25 | apart | - |  | - | -0.15 | wary | A choice |  |
| 26 | apart | - | room | - | -0.23 | wary | A choice |  |
| 27 | reconciliation | up |  | -0.17 | -0.17 | wary | A choice |  |
| 28 | reconciliation | up |  | -0.10 | -0.10 | uncertain | A choice |  |
| 29 | reconciliation | - | ask | -0.15 | -0.15 | wary | A choice |  |
| 30 | reconciliation | up |  | -0.05 | -0.05 | uncertain | A choice |  |
| 31 | reconciliation | - | room | - | -0.05 | uncertain | A choice |  |
| 32 | reconciliation | - |  | 0.02 | 0.00 | uncertain | A choice |  |

## Run 3

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.05 | 0.01 | uncertain | Something in common |  |
| 3 | meeting | - | ask | - | -0.01 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | -0.01 | -0.01 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.08 | 0.00 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.10 | 0.01 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.11 | 0.02 | uncertain | A small kindness | completed |
| 8 | warmth | - | ask | 0.03 | 0.02 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.00 | 0.00 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.05 | 0.01 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.00 | 0.00 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.20 | -0.15 | wary | A disagreement | completed |
| 13 | slight | down |  | -0.35 | -0.30 | wary | Distance | completed |
| 14 | slight | - | room | - | -0.30 | wary | The truth |  |
| 15 | argument | down |  | -0.50 | -0.45 | wary | The truth |  |
| 16 | argument | down |  | -0.50 | -0.50 | hostile | The truth | completed |
| 17 | argument | down |  | -0.55 | -0.55 | hostile | A choice |  |
| 18 | argument | down | ask | -0.50 | -0.50 | hostile | A choice |  |
| 19 | argument | down | quiet | - | -0.57 | hostile | A choice |  |
| 20 | apology | up |  | -0.45 | -0.45 | wary | A choice |  |
| 21 | apology | - | ask | -0.35 | -0.35 | wary | A choice | completed |
| 22 | apology | up |  | -0.25 | -0.25 | wary | A reconciliation | completed |
| 23 | apology | up |  | -0.05 | -0.10 | uncertain | What comes next |  |
| 24 | apart | - |  | 0.00 | 0.00 | uncertain | What comes next |  |
| 25 | apart | - |  | 0.25 | 0.01 | uncertain | What comes next |  |
| 26 | apart | - | room | 0.12 | 0.02 | uncertain | What comes next |  |
| 27 | reconciliation | up |  | 0.12 | 0.02 | uncertain | What comes next |  |
| 28 | reconciliation | up |  | 0.10 | 0.03 | uncertain | What comes next |  |
| 29 | reconciliation | - | ask | - | 0.03 | uncertain | What comes next | completed |
| 30 | reconciliation | up |  | 0.09 | 0.04 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | - | 0.04 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.08 | 0.05 | uncertain | (none left) |  |

## Run 4

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.00 | uncertain | A first impression | completed |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.02 | 0.01 | uncertain | Something in common | completed |
| 5 | warmth | up |  | - | 0.02 | uncertain | A first confidence |  |
| 6 | warmth | up |  | 0.06 | 0.02 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.09 | 0.03 | uncertain | A small kindness |  |
| 8 | warmth | - | ask | 0.06 | 0.04 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.07 | 0.05 | uncertain | A small kindness |  |
| 10 | warmth | - | room | - | 0.05 | uncertain | A small kindness |  |
| 11 | warmth | up |  | 0.11 | 0.06 | uncertain | A small kindness |  |
| 12 | slight | down |  | -0.04 | 0.03 | uncertain | A small kindness |  |
| 13 | slight | down |  | - | 0.01 | uncertain | A small kindness |  |
| 14 | slight | - | room | -0.06 | -0.02 | uncertain | A small kindness |  |
| 15 | argument | down |  | -0.22 | -0.17 | wary | A small kindness |  |
| 16 | argument | down |  | -0.32 | -0.32 | wary | A small kindness |  |
| 17 | argument | down |  | -0.42 | -0.42 | wary | A small kindness |  |
| 18 | argument | down | ask | -0.45 | -0.45 | wary | A small kindness |  |
| 19 | argument | down | quiet | - | -0.53 | hostile | A small kindness |  |
| 20 | apology | up |  | -0.45 | -0.45 | wary | A small kindness |  |
| 21 | apology | - | ask | - | -0.45 | wary | A small kindness |  |
| 22 | apology | up |  | -0.30 | -0.30 | wary | A small kindness | completed |
| 23 | apology | up |  | - | -0.15 | wary | A disagreement |  |
| 24 | apart | - |  | -0.05 | -0.05 | uncertain | A disagreement |  |
| 25 | apart | - |  | -0.02 | -0.02 | uncertain | A disagreement |  |
| 26 | apart | - | room | -0.02 | -0.02 | uncertain | A disagreement |  |
| 27 | reconciliation | up |  | -0.08 | -0.08 | uncertain | A disagreement | completed |
| 28 | reconciliation | up |  | -0.05 | -0.05 | uncertain | Distance |  |
| 29 | reconciliation | - | ask | -0.12 | -0.12 | uncertain | Distance |  |
| 30 | reconciliation | up |  | -0.05 | -0.05 | uncertain | Distance |  |
| 31 | reconciliation | - | room | -0.05 | -0.05 | uncertain | Distance |  |
| 32 | reconciliation | - |  | -0.12 | -0.12 | uncertain | Distance |  |
