# Issue #1001: real-model recall at depth

Question: when a real model plays a 300-turn campaign, which details planted at turns 50, 100 and 200 are still in its prompt, and can it recall them when asked at turns 100, 200 and 300? The replay probes of #994 could not answer this, because their recap is scripted.

Raw reports: `thoughts/shared/playtests/2026-12-20-long-run-1001-depth-*.md` (one per model). Harness: `client/tool/playtest/long_run_playtest_test.dart` with `AZERPG_PLAYTEST_DEPTH=yes`.

## Method

The existing long-run playtest, plus six details planted in the player's own words at turns 50, 100 and 200 (a hidden tin and a ferry toll, three times). With the six early details of #985, each is asked about at turns 100, 200 and 300, each on its own copy of the campaign. The report says whether the model stored it as a fact, whether its words were in the prompt and in which part (a fact list, the recap `Story so far`, or the recent turns), and whether the answer held the word.

Three models through OpenRouter, as in #985: Haiku 5.5, Qwen4 35B-A3B and DeepSeek Pro latest. Max output 4096, light reasoning, a simulated player. Cost: Haiku $0.37, Qwen $0.24, DeepSeek $2.08 (the simulator's own calls are extra).

## Results

Details recalled in the answer (of those planted by then):

| Asked at turn | Haiku 5.5 | Qwen4 35B-A3B | DeepSeek Pro |
|---|---|---|---|
| 100 | 8 of 10 | 6 of 10 | 3 of 10 |
| 200 | 7 of 12 | 1 of 12 | 3 of 12 |
| 300 | 9 of 12 | 0 of 12 | 0 of 12 |

Details whose words were in the prompt:

| Asked at turn | Haiku 5.5 | Qwen4 35B-A3B | DeepSeek Pro |
|---|---|---|---|
| 100 | 9 of 10 | 8 of 10 | 6 of 10 |
| 200 | 9 of 12 | 4 of 12 | 5 of 12 |
| 300 | 9 of 12 | 1 of 12 | 1 of 12 |

Stored as a fact at the end: Haiku 7 of 12, Qwen 7 of 12, DeepSeek 7 of 12.

## What it shows

1. **Storing is not the difference.** All three models kept 7 of 12 details as facts. The model's fact extraction does not explain the spread.
2. **Our lists drop stored facts.** By turn 300 the stored facts had left the capped fact lists for every model, which is the #996 finding on real runs. Only 1 of 12 was in the prompt for Qwen and DeepSeek.
3. **The recap is what saved Haiku.** Its longer summaries (about 1,060 tokens each, against about 780 for Qwen and 460 for DeepSeek) kept named details in `Story so far`, and 9 of 12 stayed in the prompt. Qwen's recap held details at turn 100 and had lost them by 200: each rewrite drops what the model judges minor.
4. **Models use what they are given.** When a detail was in the prompt, it was recalled in most cases. "In the prompt but not recalled" was 0 to 3 per checkpoint.
5. **The replay of #994 was pessimistic for a strong recap and about right for a weak one.** It showed 1 of 12 at turn 300. Haiku reached 9, DeepSeek and Qwen 0.

So memory now depends on how detailed a model's recap is, and the player does not control that. A search tier (#998) does not depend on the recap and would have brought back the stored details for the two weak models.

## Recommendation

1. Build #998 (search stored facts by the player's action). It covers the 7 stored details for any model. Judge it by running this playtest before and after.
2. Open an issue for the recap: ask for named details to be kept (names, numbers, promises) and measure the summary length and recall across the same three models. Anything that changes recap wording is reviewed by the player before it merges.
3. #999 (details never stored) stays open: each model left 5 of 12 unstored, and none of the three stored `toll-50`.

## Limits

- One run per model. Run-to-run variance is real: an earlier Haiku run, made while the in-prompt check was broken, recalled 5 to 6 of 12 at turn 300 against 9 here. Read the gaps as direction, not as exact rates.
- The simulated player and the narration differ per model, so the three campaigns are not the same story.
- The details are artificial (a tin of saffron). Real stories carry details that matter more or less to the model's recap.
- Recall is a keyword in the answer, not a judgment of the answer.

## A bug found on the way

The playtest's in-prompt check had been wrong since the prompt became one user message (#527): it expected the player's action to be its own message, so it found nothing and reported "In prompt: no" for every detail. The #985 reports (`thoughts/shared/playtests/2026-12-19-long-run-985-*`) have that flaw: their "context miss" and "recalled without the prompt" verdicts are unreliable, though their recall column (whether the answer held the word) is not affected. This change fixes it.
