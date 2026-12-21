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

### Continuity: the stronger test (details planted in turns 94 to 99)

Six concrete details were planted in turns 94 to 99 (a tinker's name, a bell count, what a key opens, a toll, a seller's name, a fog signal) and asked about after turn 100, so each is 2 to 7 turns old. Same harness and code in both arms; one run each. Reports: `thoughts/shared/playtests/2026-12-20-long-run-990-recent-b1500-*.md` and `...-b3000-*.md`.

| Model | Budget | Recalled | In the prompt | Where the older ones came from |
|---|---|---|---|---|
| Haiku 5.5 | 3000 | 6 of 6 | 6 of 6 | recent turns, and facts |
| Haiku 5.5 | 1500 | 6 of 6 | 6 of 6 | recent turns for the 4 newest; the search (#998) for the 2 oldest (turns 94, 95); the hidden fact list for the key |
| DeepSeek Pro | 3000 | 4 of 6 | 6 of 6 | recent turns |
| DeepSeek Pro | 1500 | 4 of 6 | 6 of 6 | recent turns for 2; the search for 3 more; a fact for 1 |

- Nothing was lost at 1500. Every detail reached the prompt in every arm: the turns the smaller budget stops quoting are found by the search (their text is "older turns" to it).
- DeepSeek's two misses (the lantern seller, what the key opens) are the same in both arms, and in the 3000 arm the lantern detail was in the recent turns it still missed. That is the model, not the budget.
- Prompt per request at turn 100: Haiku 7,318 against 10,322 (-29%), DeepSeek 5,229 against 6,202 (-16%). Run cost: Haiku $0.086 against $0.126 (-32%), DeepSeek $0.546 against $0.687 (-20%). The arms play different stories (the simulated player differs), so read these as direction.

## Limits

One run per arm; two models; Qwen not tested; the details are stated plainly in a player action, so tone and who-is-where continuity beyond named details is not measured.

## Reading

The saving is real (12 to 20% of the prompt, 8 to 20% of the cost). With 2 to 4 fewer recent turns quoted, no planted detail was lost in the stronger test: the search (#998) brings back what the dropped turns held. Tone and who-is-where beyond named details are carried only by the quoted turns and are not measured.

The stronger test above answers it for concrete details.

This changes how much recent chat the model sees, so the player reviews it before it merges.
