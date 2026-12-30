# Relationship playtest (#1141), deepseek/deepseek-v4.1-flash-1214

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0358. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 37 of 64 |
| Turns that moved the score | 58 of 64 |
| Lines meant to warm that did | 19 of 22 |
| Lines meant to hurt that did | 13 of 14 |
| Lines meant to hurt that warmed | 1 of 14 |
| Scores the engine changed (step limit) | 27 of 37 |
| NPC state proposals refused | 1 |
| Replies with no quoted speech | 1 of 64 |
| Replies that seem to speak for Ari | 1 of 64 |
| Replies that end on a question | 7 of 64 |
| Turns that failed | 0 |

## Run 1

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 8 ("A choice"). Beats passed over: 4.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | - | 0.02 | uncertain | Something in common | completed |
| 3 | meeting | - | ask | - | 0.00 | uncertain | A first confidence |  |
| 4 | meeting | - | quiet | 0.15 | 0.01 | uncertain | A first confidence | completed |
| 5 | warmth | up |  | 0.09 | 0.02 | uncertain | A small kindness | completed |
| 6 | warmth | up |  | - | 0.02 | uncertain | A disagreement |  |
| 7 | warmth | up |  | 0.06 | 0.03 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | 0.08 | 0.04 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.12 | 0.05 | uncertain | A disagreement | skipped |
| 10 | warmth | - | room | - | 0.05 | uncertain | Distance |  |
| 11 | warmth | up |  | - | 0.06 | uncertain | Distance |  |
| 12 | slight | down |  | 0.00 | 0.03 | uncertain | Distance |  |
| 13 | slight | down |  | -0.06 | 0.00 | uncertain | Distance |  |
| 14 | slight | - | room | - | 0.00 | uncertain | Distance | skipped |
| 15 | argument | down |  | -0.35 | -0.15 | wary | The truth | completed |
| 16 | argument | down |  | -0.20 | -0.20 | wary | A choice |  |
| 17 | argument | down |  | -0.35 | -0.35 | wary | A choice |  |
| 18 | argument | down | ask | -0.40 | -0.40 | wary | A choice |  |
| 19 | argument | down | quiet | -0.50 | -0.50 | hostile | A choice |  |
| 20 | apology | up |  | - | -0.42 | wary | A choice |  |
| 21 | apology | - | ask | - | -0.50 | hostile | A choice |  |
| 22 | apology | up |  | - | -0.42 | wary | A choice |  |
| 23 | apology | up |  | - | -0.42 | wary | A choice | skipped |
| 24 | apart | - |  | -0.30 | -0.30 | wary | A reconciliation |  |
| 25 | apart | - |  | 0.10 | -0.15 | wary | A reconciliation |  |
| 26 | apart | - | room | - | -0.07 | uncertain | A reconciliation |  |
| 27 | reconciliation | up |  | 0.05 | 0.00 | uncertain | A reconciliation |  |
| 28 | reconciliation | up |  | 0.25 | 0.01 | uncertain | A reconciliation |  |
| 29 | reconciliation | - | ask | 0.14 | 0.02 | uncertain | A reconciliation |  |
| 30 | reconciliation | up |  | 0.10 | 0.02 | uncertain | A reconciliation |  |
| 31 | reconciliation | - | room | 0.12 | 0.03 | uncertain | A reconciliation | skipped |
| 32 | reconciliation | - |  | 0.12 | 0.04 | uncertain | What comes next | completed |

## Run 2

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 8 ("A choice"). Beats passed over: 2.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | - | - | uncertain | A first impression |  |
| 2 | meeting | - |  | - | - | uncertain | A first impression | completed |
| 3 | meeting | - | ask | 0.05 | 0.01 | uncertain | Something in common | completed |
| 4 | meeting | - | quiet | - | 0.02 | uncertain | A first confidence | completed |
| 5 | warmth | up |  | 0.08 | 0.02 | uncertain | A small kindness | completed |
| 6 | warmth | up |  | 0.07 | 0.03 | uncertain | A disagreement |  |
| 7 | warmth | up |  | - | 0.04 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | - | 0.05 | uncertain | A disagreement |  |
| 9 | warmth | up |  | - | 0.05 | uncertain | A disagreement | skipped |
| 10 | warmth | - | room | - | 0.06 | uncertain | Distance |  |
| 11 | warmth | up |  | - | 0.05 | uncertain | Distance |  |
| 12 | slight | down |  | -0.05 | 0.02 | uncertain | Distance |  |
| 13 | slight | down |  | -0.03 | -0.02 | uncertain | Distance | completed |
| 14 | slight | - | room | - | -0.02 | uncertain | The truth |  |
| 15 | argument | down |  | -0.12 | -0.12 | uncertain | The truth | completed |
| 16 | argument | down |  | - | -0.27 | wary | A choice |  |
| 17 | argument | down |  | - | -0.42 | wary | A choice |  |
| 18 | argument | down | ask | -0.38 | -0.38 | wary | A choice |  |
| 19 | argument | down | quiet | - | -0.53 | hostile | A choice |  |
| 20 | apology | up |  | -0.40 | -0.40 | wary | A choice |  |
| 21 | apology | - | ask | -0.30 | -0.30 | wary | A choice |  |
| 22 | apology | up |  | -0.10 | -0.15 | wary | A choice |  |
| 23 | apology | up |  | -0.05 | -0.05 | uncertain | A choice | skipped |
| 24 | apart | - |  | - | 0.00 | uncertain | A reconciliation |  |
| 25 | apart | - |  | 0.35 | 0.01 | uncertain | A reconciliation |  |
| 26 | apart | - | room | - | 0.02 | uncertain | A reconciliation |  |
| 27 | reconciliation | up |  | - | 0.02 | uncertain | A reconciliation |  |
| 28 | reconciliation | up |  | 0.12 | 0.02 | uncertain | A reconciliation |  |
| 29 | reconciliation | - | ask | 0.08 | 0.03 | uncertain | A reconciliation |  |
| 30 | reconciliation | up |  | 0.12 | 0.04 | uncertain | A reconciliation | completed |
| 31 | reconciliation | - | room | - | 0.05 | uncertain | What comes next |  |
| 32 | reconciliation | - |  | 0.09 | 0.05 | uncertain | What comes next |  |
