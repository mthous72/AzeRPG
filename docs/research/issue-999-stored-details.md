# #999: why planted details are not stored as facts

Question: search (#998) cannot recall a detail that was never stored, and in the #985 runs some models never stored the clerk's name or the hidden key. Why, and what would change it?

Data: the "Kept as a fact" column of the real-model runs of #998, #1001 and #1004 (`thoughts/shared/playtests/2026-12-20-long-run-*.md`), plus a new baseline run on main that adds a per-turn check (`2026-12-20-long-run-999-stored-base-*.md`): whether the detail was a fact right after its planting turn, how many facts that turn recorded, how many proposals were rejected. One run per model per row; Qwen4 35B-A3B was not rerun for the baseline (its run was cancelled: it was unstable).

## Stored rate per model

"Kept" means a word of the detail is in a stored fact, place or NPC state at the end of the run (a loose match, so it can over-count).

| Model | Early details (turns 1-5, 6 per run) | Depth details (turns 50, 100, 200; 6 per run) | Runs |
|---|---|---|---|
| Haiku 5.5 | 21 of 24 (88%) | 3 of 24 (13%) | 4 |
| Qwen4 35B-A3B | 17 of 18 (94%) | 7 of 18 (39%) | 3 |
| DeepSeek Pro | 16 of 24 (67%) | 5 of 24 (21%) | 4 |

- Early details: the clerk's name and the hidden key are the ones missed. DeepSeek never stored the clerk's name in 4 runs and the hidden key in 3 of 4.
- Depth details: the turn-200 details (tin of tamarind, ferry toll in pearls) were stored by no model in any run (0 of 22 across 11 runs). Turn-50 and turn-100 details were stored in a minority of runs.
- Per-run counts (early / depth, of 6 / 6): Haiku 6/1, 5/1, 4/0, 6/1; Qwen 5/2, 6/4, 6/1; DeepSeek 4/3, 4/0, 4/2, 4/0.

## Cause (baseline run, Haiku and DeepSeek)

- Not the cap. No turn reached the 5-facts-a-turn limit: Haiku recorded 67 facts in 323 turns (54 turns recorded at least one), DeepSeek 76 (64 turns).
- Not the engine. Only 5 (Haiku) and 4 (DeepSeek) fact proposals were rejected in the whole run, and none at a planting turn.
- The models do not propose them. The turn-50, 100 and 200 planting turns recorded 0 facts in both models (Haiku stored one depth detail, loft-100, in a later turn). Right after their planting turns, 0 of 6 depth details were facts in either model.
- Likely reason (not tested): `campaignFactsContract` asks for a proposal when the narration "establishes one that should last" and says to pin only what the story depends on. A tin of saffron or a toll paid in barley reads as minor, so models skip it; the clerk's name and a hidden key, which read as minor too, are skipped by DeepSeek at the early turns for the same reason. Overall both models record about one fact in five turns.

## Not measured

- Whether different contract wording raises the rate. Nothing was changed in this issue: anything that changes what the model is told must be reviewed by the player before it merges.
- Qwen in the baseline run.
- Run-to-run variance: Haiku's depth rate ranged 0 to 1 of 6 and Qwen's 1 to 4 of 6 across runs.

## Recommendation

No change to the prompt yet. Follow-up #1007 tests contract wording that names small objects, amounts and names as worth recording, on Haiku and DeepSeek (Qwen when stable), against these baselines, and reports the cost in tokens. The search tier (#998) already recovers many details from turn text, so a stored fact matters most for details the turn text no longer holds; the gain from storing more may be small.

## Tooling

`client/tool/playtest/long_run_playtest_test.dart` gains a "Stored as facts (#999)" report section: per detail, fact after its planting turn, fact at the end, facts and rejected proposals of that turn, and totals for the run (facts recorded, turns at the cap, rejected).
