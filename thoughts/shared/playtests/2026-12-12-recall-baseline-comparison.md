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
