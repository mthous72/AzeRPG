# Recall playtest baseline: before and after epic #476

Two runs of `client/tool/playtest/recall_playtest_test.dart` (#488) on 2026-12-12, model
`anthropic/claude-haiku-5.5` on OpenRouter, temperature 0.7. One run each, so the result is noisy.

- **Before:** the epic's fork point `e03036e` (v0.3.0): [report](2026-12-12-recall-pre-epic-e03036e-anthropic-claude-haiku-5.5.md)
- **After:** `dev/epic-476-context` at `84d985d` (#471, #472, #473, #488, #475, #487): [report](2026-12-12-recall-dev-epic-476-anthropic-claude-haiku-5.5.md)

| Detail (planted) | Before | After |
|---|---|---|
| gate-password (turn 3) | recalled | recalled |
| maren-debt (turn 5) | context miss | **recalled** (Story so far) |
| clerk-name (turn 1) | context miss | **recalled** (Story so far) |
| ari-promise (turn 2) | recalled | model miss (in Story so far) |
| edrin-secret (turn 4) | model miss | model miss |
| hidden-key (turn 5) | model miss (in Recent turns by chance) | **recalled** (Story so far) |
| **Recalled** | **2 of 6** | **4 of 6** |
| **Context misses** | 2 | **0** |

| | Before | After |
|---|---|---|
| Requests | 46 | 48 (3 story summaries) |
| Prompt / completion tokens | 291,980 / 43,841 | 324,013 / 49,837 |
| Cost | ~$0.051 | $0.057 (summaries $0.004) |
| Facts pinned by the model | 0 | 0 |

## Reading it

- **Context selection now works:** after the epic every answer reached the prompt; four of them came through the model-written story summary (#475).
- **The model misses are partly the test's fault.** By the questions, the story had moved Ari to a smokehouse in Hollowmere while Edrin stayed at Saltmere. Both questions about Edrin ("I ask Edrin…", "I remind Edrin…") were answered with "Edrin isn't here", which is correct play, not a memory failure. The questions should work wherever the story has gone.
- **The model pinned nothing** in a 38-turn campaign, so #487's model pinning did not come into play. Its value here is the player's Pin and the lorebook `constant` entries (#474).
- Prompts are about 11% larger after the epic, mostly the summary and the pinning contract.

## Free model with a backup (#494, #496)

A third run on the dev branch at `e31d04c` plus #496 with a free model: main `meta/muse-ember-1.1:free` on OpenRouter, backup Agnes AI `agnes-3.0-flash`, output limit 8,192 tokens ([report](2026-12-12-recall-dev-epic-476-free-backup-meta-muse-ember-1.1-free.md)). Cost $0.00.

- **0 of 6 recalled, all context misses.** The model barely followed the reply format. Only one fact was kept in 38 turns (none of the planted details), and 8 of its 10 story summary requests were cut off after 6,000-7,000 reasoning tokens. With neither facts nor a summary, nothing from turns 1-5 could reach a prompt 33 turns later. The answers show the story stuck in one scene.
- **The backup was never needed:** no free limit was hit in 46 turn attempts.
- What this shows: the epic's memory depends on the model following the turn contract and writing summaries. A model that can't do either gets no benefit. Two things would help: main's #481 "light reasoning" setting, and a backoff for failed summaries, which are now retried after every turn.
- Before this run, two free options failed outright on 2026-12-12. OpenRouter's free Gemma models were rate-limited upstream (Google's shared pool), and the owner's Google AI Studio key returned "prepayment credits are depleted" (HTTP 402). Every OpenRouter `:free` model is a reasoning model; with the default 2,048-token limit, `muse-ember` was cut off on turn 0, which #496 fixed.

## Free model with light reasoning (#499)

The same free setup rerun on the dev branch at `2011d2b`, after main (#481) was merged in and #499 sent light reasoning on story summaries too ([report](2026-12-12-recall-dev-epic-476-free-backup-light-meta-muse-ember-1.1-free.md)). Main `meta/muse-ember-1.1:free`, backup Agnes AI, output limit 8,192, light reasoning on all 48 requests. Cost $0.00.

| | Free, model's own reasoning (#498) | Free, light reasoning |
|---|---|---|
| Recalled | 0 of 6 (all context misses) | **6 of 6** |
| Planted details kept as facts | 0 | 4 |
| Story summaries saved | 2 of 10 requests | 3 of 3 |
| Facts pinned by the model | 1 | 2 (Edrin's secret reached the prompt under `Pinned facts:`) |
| Completion tokens | 153,498 | 22,381 |
| Requests | 56 | 48 |

Each part of the epic carried a detail: known facts (the password, the debt), the character layer (the promise), a pinned fact (the secret), and the story summary (the clerk's name, the hidden key). With the model's own reasoning, the free model spent its output on reasoning and failed the turn contract; with light reasoning it followed it. One run each, so the result is noisy, but the difference is large. The backup was again never needed.
