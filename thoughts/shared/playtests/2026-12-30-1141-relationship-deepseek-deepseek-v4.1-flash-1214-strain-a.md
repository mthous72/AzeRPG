# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0371. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 44 of 64 |
| Turns that moved the score | 59 of 64 |
| Lines meant to warm that did | 21 of 22 |
| Lines meant to hurt that did | 14 of 14 |
| Lines meant to hurt that warmed | 0 of 14 |
| Scores the engine changed (step limit) | 31 of 44 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 1 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 11 of 64 |
| Turns that failed | 0 |

## Run 1

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 8 ("A choice"). Beats passed over: 2.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.01 | uncertain | A first impression | completed |
| 3 | meeting | - | ask | 0.02 | 0.02 | uncertain | Something in common | completed |
| 4 | meeting | - | quiet | - | 0.02 | uncertain | A first confidence |  |
| 5 | warmth | up |  | 0.10 | 0.03 | uncertain | A first confidence | completed |
| 6 | warmth | up |  | 0.12 | 0.04 | uncertain | A small kindness | completed |
| 7 | warmth | up |  | 0.09 | 0.05 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | 0.10 | 0.05 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.12 | 0.06 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.12 | 0.07 | uncertain | A disagreement | skipped |
| 11 | warmth | up |  | 0.12 | 0.08 | uncertain | Distance |  |
| 12 | slight | down |  | -0.04 | 0.05 | uncertain | Distance | completed |
| 13 | slight | down |  | -0.08 | 0.02 | uncertain | The truth |  |
| 14 | slight | - | room | - | 0.00 | uncertain | The truth |  |
| 15 | argument | down |  | -0.15 | -0.15 | wary | The truth | completed |
| 16 | argument | down |  | -0.30 | -0.30 | wary | A choice |  |
| 17 | argument | down |  | -0.35 | -0.35 | wary | A choice |  |
| 18 | argument | down | ask | - | -0.42 | wary | A choice |  |
| 19 | argument | down | quiet | -0.47 | -0.47 | wary | A choice |  |
| 20 | apology | up |  | - | -0.40 | wary | A choice |  |
| 21 | apology | - | ask | -0.30 | -0.30 | wary | A choice |  |
| 22 | apology | up |  | -0.20 | -0.20 | wary | A choice |  |
| 23 | apology | up |  | -0.05 | -0.05 | uncertain | A choice | skipped |
| 24 | apart | - |  | 0.10 | 0.00 | uncertain | A reconciliation | completed |
| 25 | apart | - |  | 0.30 | 0.01 | uncertain | What comes next |  |
| 26 | apart | - | room | 0.05 | 0.02 | uncertain | What comes next |  |
| 27 | reconciliation | up |  | - | 0.02 | uncertain | What comes next |  |
| 28 | reconciliation | up |  | 0.16 | 0.03 | uncertain | What comes next | completed |
| 29 | reconciliation | - | ask | 0.07 | 0.04 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.15 | 0.05 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.06 | 0.05 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.14 | 0.06 | uncertain | (none left) |  |

## Run 2

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 8 ("A small kindness"). Beats passed over: 1.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression |  |
| 1 | meeting | - |  | - | 0.00 | uncertain | A first impression |  |
| 2 | meeting | - |  | - | 0.01 | uncertain | A first impression |  |
| 3 | meeting | - | ask | - | 0.02 | uncertain | A first impression | completed |
| 4 | meeting | - | quiet | - | 0.02 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.12 | 0.03 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.12 | 0.04 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.16 | 0.05 | uncertain | A small kindness |  |
| 8 | warmth | - | ask | - | 0.05 | uncertain | A small kindness |  |
| 9 | warmth | up |  | 0.13 | 0.05 | uncertain | A small kindness |  |
| 10 | warmth | - | room | 0.12 | 0.06 | uncertain | A small kindness |  |
| 11 | warmth | up |  | 0.14 | 0.07 | uncertain | A small kindness |  |
| 12 | slight | down |  | -0.04 | 0.04 | uncertain | A small kindness |  |
| 13 | slight | down |  | -0.05 | 0.01 | uncertain | A small kindness |  |
| 14 | slight | - | room | - | -0.01 | uncertain | A small kindness | skipped |
| 15 | argument | down |  | -0.18 | -0.16 | wary | A disagreement |  |
| 16 | argument | down |  | -0.28 | -0.28 | wary | A disagreement | completed |
| 17 | argument | down |  | - | -0.43 | wary | Distance |  |
| 18 | argument | down | ask | -0.50 | -0.50 | hostile | Distance | completed |
| 19 | argument | down | quiet | -0.55 | -0.55 | hostile | The truth |  |
| 20 | apology | up |  | -0.50 | -0.50 | hostile | The truth |  |
| 21 | apology | - | ask | - | -0.50 | hostile | The truth |  |
| 22 | apology | up |  | - | -0.57 | hostile | The truth |  |
| 23 | apology | up |  | - | -0.50 | hostile | The truth | completed |
| 24 | apart | - |  | -0.40 | -0.40 | wary | A choice |  |
| 25 | apart | - |  | -0.20 | -0.33 | wary | A choice |  |
| 26 | apart | - | room | - | -0.33 | wary | A choice |  |
| 27 | reconciliation | up |  | - | -0.17 | wary | A choice |  |
| 28 | reconciliation | up |  | -0.05 | -0.05 | uncertain | A choice | completed |
| 29 | reconciliation | - | ask | - | 0.00 | uncertain | A reconciliation | completed |
| 30 | reconciliation | up |  | 0.45 | 0.01 | uncertain | What comes next |  |
| 31 | reconciliation | - | room | 0.12 | 0.02 | uncertain | What comes next |  |
| 32 | reconciliation | - |  | 0.15 | 0.02 | uncertain | What comes next | completed |
