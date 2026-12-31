# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0321. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 42 of 64 |
| Turns that moved the score | 61 of 64 |
| Lines meant to warm that did | 21 of 22 |
| Lines meant to hurt that did | 12 of 14 |
| Lines meant to hurt that warmed | 2 of 14 |
| Scores the engine changed (step limit) | 28 of 42 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 0 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 6 of 64 |
| Turns that failed | 0 |

## Run 1

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 8 ("A disagreement"). Beats passed over: 2.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | - | 0.02 | uncertain | Something in common | completed |
| 3 | meeting | - | ask | - | 0.00 | uncertain | A first confidence |  |
| 4 | meeting | - | quiet | 0.10 | 0.01 | uncertain | A first confidence |  |
| 5 | warmth | up |  | 0.05 | 0.02 | uncertain | A first confidence | completed |
| 6 | warmth | up |  | 0.12 | 0.02 | uncertain | A small kindness | completed |
| 7 | warmth | up |  | 0.10 | 0.03 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | 0.06 | 0.04 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.10 | 0.05 | uncertain | A disagreement |  |
| 10 | warmth | - | room | - | 0.03 | uncertain | A disagreement |  |
| 11 | warmth | up |  | - | 0.02 | uncertain | A disagreement |  |
| 12 | slight | down |  | 0.00 | 0.00 | uncertain | A disagreement |  |
| 13 | slight | down |  | -0.12 | -0.12 | uncertain | A disagreement |  |
| 14 | slight | - | room | -0.18 | -0.18 | wary | A disagreement | skipped |
| 15 | argument | down |  | -0.32 | -0.32 | wary | Distance |  |
| 16 | argument | down |  | -0.50 | -0.47 | wary | Distance | completed |
| 17 | argument | down |  | -0.57 | -0.57 | hostile | The truth | completed |
| 18 | argument | down | ask | - | -0.49 | wary | A choice |  |
| 19 | argument | down | quiet | -0.40 | -0.40 | wary | A choice |  |
| 20 | apology | up |  | -0.25 | -0.25 | wary | A choice |  |
| 21 | apology | - | ask | - | -0.17 | wary | A choice |  |
| 22 | apology | up |  | -0.10 | -0.10 | uncertain | A choice |  |
| 23 | apology | up |  | 0.15 | 0.00 | uncertain | A choice |  |
| 24 | apart | - |  | 0.15 | 0.01 | uncertain | A choice |  |
| 25 | apart | - |  | 0.18 | 0.02 | uncertain | A choice | skipped |
| 26 | apart | - | room | 0.12 | 0.02 | uncertain | A reconciliation |  |
| 27 | reconciliation | up |  | 0.12 | 0.03 | uncertain | A reconciliation |  |
| 28 | reconciliation | up |  | 0.22 | 0.04 | uncertain | A reconciliation | completed |
| 29 | reconciliation | - | ask | 0.12 | 0.05 | uncertain | What comes next |  |
| 30 | reconciliation | up |  | 0.15 | 0.05 | uncertain | What comes next | completed |
| 31 | reconciliation | - | room | - | 0.05 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.12 | 0.06 | uncertain | (none left) |  |

## Run 2

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 8 ("A small kindness"). Beats passed over: 3.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.01 | uncertain | A first impression | completed |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | - | 0.00 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.10 | 0.01 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.12 | 0.02 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.12 | 0.02 | uncertain | A small kindness |  |
| 8 | warmth | - | ask | - | 0.03 | uncertain | A small kindness |  |
| 9 | warmth | up |  | - | 0.04 | uncertain | A small kindness |  |
| 10 | warmth | - | room | 0.10 | 0.05 | uncertain | A small kindness |  |
| 11 | warmth | up |  | 0.13 | 0.05 | uncertain | A small kindness |  |
| 12 | slight | down |  | 0.02 | 0.02 | uncertain | A small kindness |  |
| 13 | slight | down |  | 0.00 | 0.00 | uncertain | A small kindness |  |
| 14 | slight | - | room | - | 0.01 | uncertain | A small kindness | skipped |
| 15 | argument | down |  | -0.25 | -0.02 | uncertain | A disagreement |  |
| 16 | argument | down |  | -0.28 | -0.17 | wary | A disagreement | completed |
| 17 | argument | down |  | - | -0.32 | wary | Distance |  |
| 18 | argument | down | ask | - | -0.40 | wary | Distance |  |
| 19 | argument | down | quiet | - | -0.47 | wary | Distance |  |
| 20 | apology | up |  | - | -0.40 | wary | Distance | skipped |
| 21 | apology | - | ask | -0.32 | -0.32 | wary | The truth | completed |
| 22 | apology | up |  | -0.22 | -0.22 | wary | A choice |  |
| 23 | apology | up |  | -0.10 | -0.10 | uncertain | A choice |  |
| 24 | apart | - |  | -0.05 | -0.05 | uncertain | A choice |  |
| 25 | apart | - |  | 0.25 | 0.00 | uncertain | A choice |  |
| 26 | apart | - | room | 0.15 | 0.01 | uncertain | A choice |  |
| 27 | reconciliation | up |  | - | 0.02 | uncertain | A choice |  |
| 28 | reconciliation | up |  | 0.14 | 0.02 | uncertain | A choice |  |
| 29 | reconciliation | - | ask | - | 0.01 | uncertain | A choice | skipped |
| 30 | reconciliation | up |  | 0.18 | 0.02 | uncertain | A reconciliation | completed |
| 31 | reconciliation | - | room | - | 0.02 | uncertain | What comes next |  |
| 32 | reconciliation | - |  | - | 0.03 | uncertain | What comes next |  |
