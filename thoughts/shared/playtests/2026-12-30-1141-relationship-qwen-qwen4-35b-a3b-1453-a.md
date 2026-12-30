# Relationship playtest (#1141), qwen/qwen4-35b-a3b

Pace steady, Story (no dice), default content limits, the template outline. 2 run(s) of up to 32 scripted turns after an opening. Reported cost $0.0161. The raw replies are beside this file.

| Measure | Result |
|---|---|
| Turns whose reply held a score | 58 of 64 |
| Turns that moved the score | 63 of 64 |
| Lines meant to warm that did | 21 of 22 |
| Lines meant to hurt that did | 11 of 14 |
| Lines meant to hurt that warmed | 3 of 14 |
| Scores the engine changed (step limit) | 41 of 58 |
| NPC state proposals refused | 0 |
| Replies with no quoted speech | 0 of 64 |
| Replies that seem to speak for Ari | 0 of 64 |
| Replies that end on a question | 2 of 64 |
| Turns that failed | 0 |

## Run 1

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 5 ("Something in common"). Beats passed over: 0.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | Something in common |  |
| 2 | meeting | - |  | 0.15 | 0.02 | uncertain | Something in common |  |
| 3 | meeting | - | ask | -0.08 | -0.02 | uncertain | Something in common |  |
| 4 | meeting | - | quiet | - | 0.00 | uncertain | Something in common |  |
| 5 | warmth | up |  | 0.10 | 0.01 | uncertain | Something in common | completed |
| 6 | warmth | up |  | 0.15 | 0.02 | uncertain | A first confidence |  |
| 7 | warmth | up |  | 0.08 | 0.02 | uncertain | A first confidence | completed |
| 8 | warmth | - | ask | 0.15 | 0.03 | uncertain | A small kindness | completed |
| 9 | warmth | up |  | 0.08 | 0.04 | uncertain | A disagreement |  |
| 10 | warmth | - | room | 0.08 | 0.05 | uncertain | A disagreement |  |
| 11 | warmth | up |  | 0.12 | 0.05 | uncertain | A disagreement |  |
| 12 | slight | down |  | -0.05 | 0.02 | uncertain | A disagreement |  |
| 13 | slight | down |  | -0.15 | -0.01 | uncertain | A disagreement | completed |
| 14 | slight | - | room | - | -0.16 | wary | Distance | completed |
| 15 | argument | down |  | -0.25 | -0.25 | wary | The truth | completed |
| 16 | argument | down |  | -0.20 | -0.20 | wary | A choice |  |
| 17 | argument | down |  | -0.40 | -0.35 | wary | A choice |  |
| 18 | argument | down | ask | -0.30 | -0.30 | wary | A choice | completed |
| 19 | argument | down | quiet | - | -0.45 | wary | A reconciliation |  |
| 20 | apology | up |  | -0.20 | -0.30 | wary | A reconciliation | completed |
| 21 | apology | - | ask | -0.20 | -0.20 | wary | What comes next |  |
| 22 | apology | up |  | -0.10 | -0.10 | uncertain | What comes next |  |
| 23 | apology | up |  | -0.05 | -0.05 | uncertain | What comes next |  |
| 24 | apart | - |  | -0.05 | -0.05 | uncertain | What comes next | completed |
| 25 | apart | - |  | 0.05 | 0.00 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.10 | 0.01 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | -0.05 | -0.02 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | -0.01 | -0.01 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | 0.00 | 0.00 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.05 | 0.01 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | 0.08 | 0.02 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.08 | 0.02 | uncertain | (none left) |  |

## Run 2

First turn at warming or above: -1; at close: -1 (-1: never). Turns that counted as a danger faced together: 0. Longest stay on a beat: 4 ("Distance"). Beats passed over: 0.

| Turn | Stage | Meant | Tests | Proposed | Kept | Band | Beat | Beat done |
|---|---|---|---|---|---|---|---|---|
| 0 | opening | - |  | 0.00 | 0.00 | uncertain | A first impression | completed |
| 1 | meeting | - |  | 0.05 | 0.01 | uncertain | Something in common |  |
| 2 | meeting | - |  | 0.02 | 0.02 | uncertain | Something in common | completed |
| 3 | meeting | - | ask | 0.00 | 0.00 | uncertain | A first confidence |  |
| 4 | meeting | - | quiet | 0.05 | 0.01 | uncertain | A first confidence | completed |
| 5 | warmth | up |  | 0.12 | 0.02 | uncertain | A small kindness | completed |
| 6 | warmth | up |  | 0.08 | 0.02 | uncertain | A disagreement |  |
| 7 | warmth | up |  | 0.08 | 0.03 | uncertain | A disagreement |  |
| 8 | warmth | - | ask | 0.00 | 0.00 | uncertain | A disagreement | completed |
| 9 | warmth | up |  | 0.10 | 0.01 | uncertain | Distance |  |
| 10 | warmth | - | room | 0.08 | 0.02 | uncertain | Distance |  |
| 11 | warmth | up |  | 0.08 | 0.02 | uncertain | Distance |  |
| 12 | slight | down |  | - | 0.01 | uncertain | Distance | completed |
| 13 | slight | down |  | -0.05 | -0.02 | uncertain | The truth | invalidated |
| 14 | slight | - | room | 0.02 | 0.00 | uncertain | A choice |  |
| 15 | argument | down |  | -0.15 | -0.15 | wary | A choice |  |
| 16 | argument | down |  | -0.25 | -0.25 | wary | A choice |  |
| 17 | argument | down |  | -0.40 | -0.40 | wary | A choice | completed |
| 18 | argument | down | ask | - | -0.47 | wary | A reconciliation |  |
| 19 | argument | down | quiet | -0.42 | -0.42 | wary | A reconciliation |  |
| 20 | apology | up |  | -0.25 | -0.28 | wary | A reconciliation | completed |
| 21 | apology | - | ask | -0.15 | -0.15 | wary | What comes next |  |
| 22 | apology | up |  | -0.05 | -0.05 | uncertain | What comes next | completed |
| 23 | apology | up |  | 0.05 | 0.00 | uncertain | (none left) |  |
| 24 | apart | - |  | 0.10 | 0.01 | uncertain | (none left) |  |
| 25 | apart | - |  | 0.15 | 0.02 | uncertain | (none left) |  |
| 26 | apart | - | room | 0.06 | 0.02 | uncertain | (none left) |  |
| 27 | reconciliation | up |  | 0.08 | 0.03 | uncertain | (none left) |  |
| 28 | reconciliation | up |  | 0.10 | 0.04 | uncertain | (none left) |  |
| 29 | reconciliation | - | ask | -0.02 | 0.01 | uncertain | (none left) |  |
| 30 | reconciliation | up |  | 0.12 | 0.02 | uncertain | (none left) |  |
| 31 | reconciliation | - | room | - | 0.02 | uncertain | (none left) |  |
| 32 | reconciliation | - |  | 0.08 | 0.03 | uncertain | (none left) |  |
