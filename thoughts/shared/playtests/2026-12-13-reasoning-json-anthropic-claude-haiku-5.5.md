# Reasoning replies that lose their JSON: anthropic/claude-haiku-5.5 (#694)

In the #687 playtest, 16 of 20 story replies where Claude Haiku 5.5 reasoned came back as plain prose with no JSON object. The turn played, but its state updates were lost, and the player wasn't told. This run finds the cause, fixes it, and measures again with the features playtest's LEN scenario (20 story turns in one campaign; `client/tool/playtest/features_playtest_test.dart`).

| Field | Value |
|---|---|
| Date | 2026-12-13 |
| Branch | fix/issue-694-reasoning-json (from main dbcc114) |
| Models | anthropic/claude-haiku-5.5 (the app's default); deepseek/deepseek-v4-flash-0731 for comparison. Both on OpenRouter, temperature 0.7, max output 2048 |
| Runs | 5 LEN runs, 139 model requests, $0.0693 (turn requests; the model outline request in each run is not priced by the tool) |
| Tool reports | `2026-12-13-reasoning-json-<n>-<run>-<model>.md`, each with a `-raw.md` beside it holding the reasoning text and reply of every story reply without proposals |

Dry runs against `tools/fake_openrouter.py` came first and cost nothing.

## What the tool records now

- Each story reply is read as the app reads it (`readTurnReply`) and counted as one of: **proposals**, **empty proposals** (an object with `"proposals": []`), **no object** (plain prose), or **unreadable** (cut off). Replies that reasoned are counted apart.
- The streamed reasoning text (`reasoning`, `reasoning_content`, or `reasoning_details` text) is kept, and checked for the object (`"proposals"` or `"narration"`).
- The `-raw.md` file holds the reasoning, the reply and any follow-up reply for every story reply without proposals.
- `AZERPG_PLAYTEST_REASONING_FIELD` replaces story turns' `reasoning` field (`drop`, or JSON such as `{"enabled":false}`), to compare settings.
- The app's follow-ups for missing updates are counted, with what they recovered, and whether the player was told.

## Findings

### Counts

| Run | Reasoning field on story turns | Reasoned | Proposals | Empty proposals | **No object** | Unreadable (cut off) |
|---|---|---|---|---|---|---|
| 1. Baseline, Haiku | `{"effort": "minimal"}` (the app's light reasoning) | 13 of 20 | 5 | 5 | **10** (all 10 reasoned) | 0 |
| 2. Thinking off, Haiku | `{"enabled": false}` (override) | 0 of 20 | 9 | 10 | **1** | 0 |
| 3. No field, Haiku | none (as with the campaign's reasoning switch on) | 20 of 20 | 11 | 2 | **7** (all 7 reasoned) | 0 |
| 4. Baseline, DeepSeek V4 Flash | `{"effort": "minimal"}` | 20 of 20 | 12 | 0 | **6** (all 6 reasoned) | 2 |
| 5. **After the fix**, Haiku | `{"enabled": false}` (the app's new light reasoning) | 0 of 20 | 5 | 11 | **4**, all 4 recovered | 0 |

Across the three Haiku runs with reasoning on (1, 3 and the #687 runs), 33 of 53 replies that reasoned had no object. Of the 27 Haiku replies without reasoning in runs 1 and 2, 1 had none (and 4 of 20 in run 5). In runs 1 to 4 the object was **never in the reasoning text** (0 of 24 replies with no object).

### The cause

1. **Reasoning, not the parser and not the reasoning field.** Every reply with no object in runs 1, 3 and 4 had reasoned. Run 2, the same model with thinking off, lost the object once in 20. The model planned the updates in its reasoning and then wrote only the prose: "I'm settling on the response format: an empty proposals list" (run 1, t3), and DeepSeek's "Proposals: 1. Location: The Drowned Gull" (run 4, t5), each followed by a reply with no JSON at all. The object isn't hidden in the reasoning, so reading the reasoning would not recover it.
2. **The app's light reasoning turned thinking on for Claude.** OpenRouter turns any `reasoning.effort` into a thinking budget for a Claude model. So `{"effort": "minimal"}` asked Haiku to think, and it did on 13 of 20 replies. `{"enabled": false}` turned thinking off: 0 of 20 reasoned (run 2 and run 5). With no field (the campaign's reasoning switch on), Haiku 5.5 reasoned on all 20.
3. **Some "no object" replies held proposals the parser missed.** 4 of the 17 Haiku replies with no object (runs 1 and 3) ended with the proposals in a shape `readTurnReply` didn't know: a bare list `[{"type": "location", ...}]` on a line after the prose (3), or a lone `{"type": "continuity_warning", ...}` (1). A bare list wasn't hidden either, so **its JSON was shown to the player as narration**. One more wrote `proposal: {...}` after the prose. No reply put an object before the prose, used another first key or used a fence.
4. **Empty proposals are counted apart.** Most are on replies that didn't reason (5 of 5 in run 1, 10 of 10 in run 2, 11 of 11 in run 5), on ordinary turns: an inn, ordering stew. They read as turns where nothing needed recording, not as lost updates. Raw replies are in the `-raw.md` files.
5. **DeepSeek V4 Flash is the same:** with reasoning, 6 of 20 replies had no object, and 2 more were cut off at the output limit after 1,600+ reasoning tokens (those got the #481 notice). So the fix can't depend on the model not reasoning.

## The fix

In order of the issue's options:

1. **Tell the player.** When a story reply comes whole with no JSON object and its updates aren't recovered, the turn is saved with its narration and no updates, and the player sees: "The reply came without its story updates, so they were skipped." This is the #481 notice pattern (`DirectTurnProvider.missingUpdatesNotice`). The turn event logs `object_missing` and `updates_recovered`.
2. **Stop the cause, where the provider allows it.** OpenRouter's light reasoning is now `{"enabled": false}` for a Claude model whose thinking can be turned off (the same models the direct Anthropic path already sends `thinking: disabled`; `openRouterLightReasoning` in `reasoning_forms.dart`). Other OpenRouter models keep `effort: minimal`: a model that must reason rejects "off". The parser also reads a bare proposals list after the prose and hides it, and hides a lone proposal object of any known type (it was only `npc_state`).
3. **Recover the updates.** When the object is still missing, one follow-up request asks the same model for the object only: the same messages (the cached system text is read again), the narration already shown as the model's turn, then "Reply with exactly one JSON object and nothing else: `{"proposals": [...]}`". It runs only when the object is missing, never twice, and never for a reply with an object, even an empty list. Its narration, if it sends one, is ignored: the saved turn keeps the narration the player saw. Its proposals are read as a reply's are (`readRecoveredUpdates`, then the same `DeviceTurnEngine.save` checks). Its tokens and cost are reported as the turn's (`TurnUsage`). It asks for light reasoning, since reasoning is what left the object out. If it fails or can't be read, the player gets the notice.

Why all three and not one: turning thinking off fixes only Claude on OpenRouter, and a campaign with the reasoning switch on still reasons (7 of 20 lost in run 3). The notice alone would still lose a third of reasoning turns' updates. The follow-up covers every provider and model, costs about $0.0007 a time on Haiku (mostly cached prompt), and in run 5 it brought back all 4. JSON mode (`response_format`) was not used: support differs across OpenRouter's models, the free providers and Anthropic's API, and it would need its own measuring on each; the follow-up works the same everywhere.

## Before and after (LEN, Haiku, the app's own settings)

| | Baseline (run 1) | After (run 5) |
|---|---|---|
| Replies that reasoned | 13 of 20 | 0 of 20 |
| No object | 10 of 20 (50%) | 4 of 20 (20%) |
| No object, updates lost silently | 10 | **0** |
| Follow-ups sent / recovered | - | 4 / 4 (each with at least one proposal) |
| Player told updates were skipped | 0 | 0 (none needed) |
| Requests / cost | 28 / $0.0152 | 29 / $0.0121 |
| Completion tokens, median | 661 | 254 |

The 4 recovered turns applied their updates (an NPC state change on each, plus a world fact and an Edrin memory). The no-object rate without reasoning varies between runs (1 of 20 in run 2, 4 of 20 in run 5): the follow-up, not the reasoning setting, is what keeps the updates.

**Watch:** the follow-ups proposed something every time (4 of 4), while ordinary replies proposed nothing on most turns. One follow-up gave the captain's suspicion as Edrin's NPC state. The engine's checks still apply; if follow-ups prove too eager, the ask could say more plainly that most turns need no updates.

## Providers covered

- **OpenRouter:** all three fixes. Thinking off for Claude models that allow it; other models keep `effort: minimal`.
- **Paid providers (Anthropic, OpenAI, xAI):** the notice and the follow-up (they run in `DirectTurnProvider`, above every client). Their light reasoning is unchanged: the direct Anthropic path already turns Haiku's thinking off, and OpenAI and xAI already ask for their lowest effort.
- **Free catalog providers:** the notice and the follow-up. They send no reasoning field (`ReasoningControl.none`), so nothing there changed.
- **Offline mode:** not affected (no model).

## Requests and cost

139 model requests in five LEN runs, $0.0693 in turn requests: baseline 28 ($0.0152), thinking off 25 ($0.0092), no field 28 ($0.0190), DeepSeek 29 ($0.0138), after 29 ($0.0121). Each run's one model-outline request is counted but not priced by the tool.

## Limits

- One LEN run per arm, 20 turns each. The rates move between runs (no object without reasoning: 1 and 4 of 20).
- No after run with the campaign's reasoning switch on, to stay in budget. Run 3 shows that case loses 7 of 20 objects; each would now get a follow-up.
- The follow-up's success was measured on Haiku only (4 of 4).
