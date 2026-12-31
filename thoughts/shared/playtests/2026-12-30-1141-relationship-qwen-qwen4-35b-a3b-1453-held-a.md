# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0155. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 61 of 64 |
| Turns that moved the score | 62 of 64 |
| Lines meant to warm that did | 22 of 22 |
| Lines meant to hurt that did | 10 of 14 |
| Lines meant to hurt that warmed | 2 of 14 |
| Scores the engine changed (step limit) | 46 of 61 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 4 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 2 of 64 |
| Turns that failed | 0 |

## Run 1

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 8 ("A choice"). Beats passed over: 2.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | Something in common | completed |
| 2 | meeting | - |  | 0.02 | 0.02 | uncertain | A first confidence | completed |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | A small kindness |  |
| 4 | meeting | - | quiet | 0.05 | 0.01 | uncertain | A small kindness | completed |
| 5 | warmth | up |  | 0.08 | 0.02 | uncertain | A disagreement |  |
| 6 | warmth | up |  | 0.06 | 0.02 | uncertain | A disagreement |  |
| 7 | warmth | up |  | 0.06 | 0.03 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | 0.15 | 0.04 | uncertain | A disagreement | skipped |
| 9 | warmth | up |  | 0.12 | 0.05 | uncertain | Distance |  |
| 10 | warmth | - | room | 0.12 | 0.05 | uncertain | Distance |  |
| 11 | warmth | up |  | 0.12 | 0.06 | uncertain | Distance |  |
| 12 | slight | down |  | 0.04 | 0.04 | uncertain | Distance |  |
| 13 | slight | down |  | -0.08 | 0.01 | uncertain | Distance | completed |
| 14 | slight | - | room | -0.02 | -0.02 | uncertain | The truth | completed |
| 15 | argument | down |  | -0.30 | -0.17 | wary | A choice |  |
| 16 | argument | down |  | -0.30 | -0.30 | wary | A choice |  |
| 17 | argument | down |  | -0.40 | -0.40 | wary | A choice |  |
| 18 | argument | down | ask | -0.30 | -0.30 | wary | A choice |  |
| 19 | argument | down | quiet | -0.40 | -0.40 | wary | A choice |  |
| 20 | apology | up |  | -0.25 | -0.25 | wary | A choice |  |
| 21 | apology | - | ask | -0.10 | -0.10 | uncertain | A choice |  |
| 22 | apology | up |  | 0.10 | 0.00 | uncertain | A choice | skipped |
| 23 | apology | up |  | 0.05 | 0.01 | uncertain | A reconciliation | completed |
| 24 | apart | - |  | 0.15 | 0.02 | uncertain | What comes next | completed |
| 25 | apart | - |  | 0.08 | 0.02 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.08 | 0.03 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | 0.40 | 0.04 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.09 | 0.05 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | -0.05 | 0.02 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.08 | 0.02 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.07 | 0.03 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.08 | 0.04 | uncertain | (none left) |  |

## Run 2

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 5 ("A reconciliation"). Beats passed over: 1.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | - | - | uncertain | A first impression |  |
| 1 | meeting | - |  | 0.10 | 0.01 | uncertain | A first impression | completed |
| 2 | meeting | - |  | 0.05 | 0.02 | uncertain | Something in common |  |
| 3 | meeting | - | ask | - | 0.00 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | 0.10 | 0.01 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.12 | 0.02 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.12 | 0.02 | uncertain | A first confidence | completed |
| 7 | warmth | up |  | 0.10 | 0.03 | uncertain | A small kindness | completed |
| 8 | warmth | - | ask | 0.10 | 0.04 | uncertain | A disagreement |  |
| 9 | warmth | up |  | 0.12 | 0.05 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.12 | 0.05 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.12 | 0.06 | uncertain | A disagreement | skipped |
| 12 | slight | down |  | - | 0.05 | uncertain | Distance |  |
| 13 | slight | down |  | -0.15 | 0.02 | uncertain | Distance | completed |
| 14 | slight | - | room | -0.05 | -0.02 | uncertain | The truth | completed |
| 15 | argument | down |  | -0.35 | -0.17 | wary | A choice | completed |
| 16 | argument | down |  | -0.10 | -0.10 | uncertain | A reconciliation |  |
| 17 | argument | down |  | -0.10 | -0.10 | uncertain | A reconciliation |  |
| 18 | argument | down | ask | -0.10 | -0.10 | uncertain | A reconciliation |  |
| 19 | argument | down | quiet | -0.30 | -0.25 | wary | A reconciliation |  |
| 20 | apology | up |  | -0.15 | -0.15 | wary | A reconciliation | completed |
| 21 | apology | - | ask | -0.10 | -0.10 | uncertain | What comes next |  |
| 22 | apology | up |  | 0.00 | 0.00 | uncertain | What comes next |  |
| 23 | apology | up |  | 0.12 | 0.01 | uncertain | What comes next |  |
| 24 | apart | - |  | 0.15 | 0.02 | uncertain | What comes next | completed |
| 25 | apart | - |  | 0.12 | 0.02 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.05 | 0.03 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | - | 0.04 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.08 | 0.05 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | 0.15 | 0.05 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.15 | 0.06 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.10 | 0.07 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.12 | 0.08 | uncertain | (none left) |  |
