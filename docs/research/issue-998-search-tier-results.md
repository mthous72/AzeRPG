# Issue #998: results of the search tier

What was built: before each turn, a search of the player-visible stored facts and of the older turn text (turns the prompt does not quote word for word) by the words of the player's action. The best matches, at most 3 and about 100 tokens, go into the scene context under their own heading, outside the fact caps. Code: `client/lib/engine/src/memory_search.dart`, wired in `device_turn_engine.dart`. Prototypes and reasoning: `issue-996-memory-search.md`, `issue-998-turn-text-search.md`.

Reports: `thoughts/shared/playtests/2026-12-20-long-run-998-search-*.md` (real models), `2026-12-20-998-memory-probes-after.md` (replay).

## Replay (no model)

The probes of #994, details planted at turns 1, 50, 100 and 200, asked at turns 100, 200 and 300. In the prompt when asked:

| Asked at turn | Before | With the search |
|---|---|---|
| 100 | 3 of 9 | 7 of 9 |
| 200 | 6 of 12 | 9 of 12 |
| 300 | 1 of 12 | 9 of 12 |

The long fixture's next prompt grows by 57 to 100 tokens (about 1 to 1.5% of 6,750); one recall probe, `hidden-key`, comes into the prompt.

## Real models (#1001's depth run)

Haiku 5.5, Qwen4 35B-A3B and DeepSeek Pro latest, same settings as #1001 (300 turns, 4096 max output, simulated player). Details recalled in the answer:

| Model | Asked at 100 (before / after) | Asked at 200 | Asked at 300 |
|---|---|---|---|
| Haiku 5.5 | 8 / 10 to 10 / 10 | 7 / 12 to 10 / 12 | 9 / 12 to 10 / 12 |
| Qwen4 35B-A3B | 6 / 10 to 9 / 10 | 1 / 12 to 8 / 12 | 0 / 12 to 9 / 12 |
| DeepSeek Pro | 3 / 10 to 6 / 10 | 3 / 12 to 7 / 12 | 0 / 12 to 10 / 12 |

Details whose words were in the prompt, at turn 300: Haiku 9 to 12 of 12, Qwen 1 to 12 of 12, DeepSeek 1 to 11 of 12.

Cost of the run on prompt tokens (provider-reported, whole 300-turn campaign): Haiku 3.81 M against 4.22 M, DeepSeek 2.34 M against 2.37 M, Qwen 3.88 M against 3.69 M. The search itself is about 100 tokens a turn, under 3% of the prompt; the differences above are mostly run-to-run variation in how many requests each model needed (Qwen had 39 resends, against 19 before).

## What it shows

- The weak recappers gained the most: Qwen and DeepSeek went from 0 of 12 to 9 and 10 of 12 at turn 300, with no change to their recap. The details they never stored as facts came back from the turn text.
- Haiku, whose recap already carried most details, gained a little (9 to 10 of 12).
- Details are almost always used once they are in the prompt: at turn 300 all three models had 11 to 12 of 12 in the prompt and recalled 9 to 10.

## Limits and what to watch

- One run per model; run-to-run variation is real (read the gaps as direction).
- The details are planted so that a keyword search suits them, and the questions share a cue word with the planting. A paraphrased question would miss.
- The search is noisier on real prose than on planted details. On the long fixture, one recall question ("the secret Edrin told me") returns an unrelated river passage, though the real answer was already in the prompt. The coverage threshold (0.3) trades this against missing "how much I owe Maren". If the noise shows up in play, raise the threshold or add a check that skips a match when the facts the action names are already listed.
- The playtest report labels a search-found line by the nearest heading above it, so in these runs a search match shows as "Known world facts:". The label is fixed for later runs (the search heading is now recognised); the recalled and in-prompt counts are unaffected.
- Not measured: how the added lines change the model's narration quality. Anything that goes into the prompt is reviewed by the player, who should play a few long campaigns with the Last prompt view open ("Found by search").
