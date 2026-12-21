# #990: a smaller history budget (3000 to 1500 tokens)

## The change

The app's turns now quote recent turns within `appHistoryTokenBudget` = 1500 tokens (`turn_history.dart`), used by `DeviceTurnEngine` and `DirectTurnProvider`. The backend's `historyTokenBudget` stays 3000: the parity fixtures pin it. The story summary still gets its reserve first (at most 600 tokens), then the recent turns fit what is left, at most 8.

## Free replay (`tool/measure/token_usage_test.dart`, report `thoughts/shared/playtests/2026-12-20-990-history-budget.md`)

At the fixture's own reply length the 8-turn limit ends the history first, so the budget barely matters; at the reply lengths real models write (x3 is about Haiku, x5 about Qwen; the replay now includes x5) it binds:

| Reply length | Budget | Recent turns in prompt | Prompt tokens | Probes in prompt | Recall |
|---|---|---|---|---|---|
| x3 | 3000 | 5 | 7003 | 11/16 | 3/6 |
| x3 | 1500 | 3 | 5501 | 11/16 | 3/6 |
| x5 | 3000 | 6 | 7003 | 12/16 | 3/6 |
| x5 | 1500 | 4 | 5500 | 12/16 | 3/6 |

About 1.5k fewer tokens a turn (21%), same probes and recall. The replay cannot show whether the narration loses continuity.

## Real models, 100 turns each (Haiku 5.5, DeepSeek Pro; one run per arm)

Both arms ran the same harness and code; the control arm only had the 3000 budget. Reports: `thoughts/shared/playtests/2026-12-20-long-run-990-b1500-*.md` and `...-b3000-*.md`.

| Model | Budget | Recent turns quoted at turn 100 | Prompt per request at turn 100 | Cost of the run |
|---|---|---|---|---|
| Haiku 5.5 | 3000 | 8 | 8575 | $0.087 |
| Haiku 5.5 | 1500 | 4 | 7549 (-12%) | $0.080 (-8%) |
| DeepSeek Pro | 3000 | 8 | 6932 | $0.644 |
| DeepSeek Pro | 1500 | 6 | 5522 (-20%) | $0.516 (-20%) |

At these reply lengths the 3000 budget did not bind (all 8 turns quoted), so 1500 removes 2 to 4 of them.

### Continuity: inconclusive

After turn 100 each run asked the model to tell what happened lately, and checked the reply for names that only one of the last 8 turns mentions. That check is too weak: three of the four runs had 0 to 3 turns with a name of their own, so there are 0 to 3 data points per run (Haiku at 1500: 1 of 3; DeepSeek at 3000: 1 of 2; the other two had none). It shows no loss and could not have shown one.

## Reading

The saving is real (12 to 20% of the prompt, 8 to 20% of the cost). Whether narration keeps its continuity with 2 to 4 fewer recent turns is not shown: the replay cannot test it and the real probe was underpowered. The story summary (rewritten every 10 turns) and the search (#998) carry what the dropped turns held, but the last few turns' tone, who is where and what was just said are carried only by the quoted turns.

A better test would ask about concrete details of turns 2 to 6 back (not only names), planted by the harness, or compare the narrations of both arms on a fixed scripted run. Not done here.

This changes how much recent chat the model sees, so the player reviews it before it merges.
