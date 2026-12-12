---
date: 2026-12-12T08:05:14-05:00
researcher: mhouston-motzengineering
git_commit: 7c1b1f18f67927902db22af34f03b113c761a883
branch: feat/issue-475-story-summary
repository: AzeRPG
topic: "Issue #475: a model-written story summary for older turns"
tags: [research, codebase, turn-history, continuity, recap, direct-turn-provider, portable-bundle, long-campaign]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #475, a model-written story summary for older turns

**Date**: 2026-12-12T08:05:14-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 7c1b1f1 (dev base `dev/epic-476-context`: #471 Last prompt + long fixture, #472 names-in-play facts)
**Branch**: feat/issue-475-story-summary
**Repository**: AzeRPG

## Research Question

How is a turn's history message ("Story so far" + "Recent turns") built and budgeted today; what
recap storage, display, DB schema and bundle support exist; how model requests are made outside the
story turn (check decision, outline, story map), with model choice (#446), cost accounting, free-limit
backup (#448) and cancellation; where work could run after the turn is saved without delaying
narration; the offline path; and how the long fixture campaign could replay a scripted summary.

## Summary

- **History today.** `TurnHistory.fromTurns` (`client/lib/engine/src/turn_history.dart:30-66`) quotes
  up to 8 latest turns newest-first within 3,000 tokens (`estimateTokens`, 4 chars/token), then
  builds the recap of *all older turns* with `ContinuityGenerator.generate(...).summary` (narration of
  each turn, each cut to 2,000 chars, joined with spaces, at most the latest 50 turns) and keeps its
  **end** in whatever budget is left. No reserve exists; when recent turns use the whole budget the
  recap is "". `text` renders `[Story so far]\n…` then `[Recent turns]\n…`.
- **"Recap" storage is a different thing.** The `recaps` table (schema v3) holds one row per campaign,
  `{campaign_id, summary, through_sequence}`, written by `LocalTurnStore.saveTurn` **every turn** with
  `LocalRecap.build(...)` (a templated player-facing recap, shown in the Recap fly-out). It is never
  used in the prompt. Each turn row also carries its own `recap` string. Restore deletes the recaps
  row. Bundles (format 5) carry this one `recap` object per campaign.
- **Model requests outside the story turn** all use `InferenceClient.streamChat(...)` joined to a
  string: the check decision (inside the turn stream, usage reported as `TurnUsage`), the outline
  (`ModelTask.outline`, no usage reported), and the story map (#355, `ModelTask.turns`, no usage
  reported). `ModelTask` has `turns`, `outline`, `characters` only.
- **After save.** In `DirectTurnProvider.stream` the turn is saved by `engine.save(...)` at
  `direct_turn_provider.dart:266-277`, after the last narration chunk; then state outcomes are
  yielded and the stream ends. `ConversationController` reloads turns and goes to `completed` only on
  the stream's `onDone`, and the stream is under a 45 s silence timeout. Session cost is fed only by
  `TurnUsage` events on that stream.
- **Offline** never builds a prompt (`OfflineTurnProvider` calls `engine.save` directly), so
  `TurnHistory` is used only by direct mode (and the long fixture's `nextPrompt`).

## Detailed Findings

### 1. TurnHistory and ContinuityGenerator

- Constants: `historyTurnLimit = 8`, `historyTokenBudget = 3000` (`turn_history.dart:18,21`).
  `charsPerToken = 4`, `estimateTokens` (`engine/src/context.dart:23-26`).
- `fromTurns(campaign, turns, {budget, turnLimit, env})` (`turn_history.dart:30-66`):
  - `latest` = last `turnLimit` turns (Python slice semantics, `:41-43`).
  - Newest first: entry `'Player: …\nNarrator: …'` (`_entry`, `:78-79`); stops at the first that
    would exceed the budget; if the newest alone is over, keeps its end (`:47-53`).
  - `older = turns[0 : len - recent.length]` (`:58`). If `older` non-empty and `used < budget`,
    recap = `_keepEnd(pyStrip(ContinuityGenerator(env).generate(campaign, older).summary),
    budget - used)` (`:59-64`). `_keepEnd` keeps the last `tokens*4` chars with a leading `…`
    (`:81-87`).
- `ContinuityGenerator.generate` (`engine/src/continuity.dart:22-52`): bounds to the latest
  `recapTurnLimit = 50` turns (`:11`), validates campaign ownership (`InvalidInputError`), makes one
  `JournalEntry` per turn whose `summary` is the stripped narration cut to `journalSummaryMaxLength =
  2000` (`continuity.dart:68`, `models.dart:21`), and returns a `SessionRecap` whose `summary` is the
  entries' summaries joined by `' '`. Port of `backend/app/engine/continuity.py`.
- The `Turn` objects passed in carry no sequence. They come from `DeviceTurnEngine._history`
  (`services/turns/device_turn_engine.dart:1091-1117`): stored rows sorted by `sequence`, rows with
  player input kept as-is, an opening (empty input with `openingKey`) read as `openingAction`, other
  empty-input rows dropped.
- Wiring: `DeviceTurnEngine.prompt` computes `history = _history(campaign, existing)` (`:165`), uses it
  for #472's `_namesInPlay` (last 2 turns, `:217-219`, `:1063-1080`), and passes
  `TurnHistory.fromTurns(campaign, history, env: env)` to `context.turnPrompt` (`:239-242`).
- `LoadedCampaignContext.turnPrompt` (`engine/src/context.dart:196-208`): messages are system
  (protected), user (context), user (`history.text`, omitted when empty), user (`Player action: …`).
- Docs: `docs/architecture/llm-orchestration.md:22` describes "the latest 8 quoted in full, and a
  recap of older ones, within a budget of about 3,000 tokens".

### 2. Existing recap storage and display (#101, #387, #419)

- `LocalRecap.build(turns, label, seed)` (`services/local_recap.dart:23-65`): deterministic
  templated text ("Direct recap: N turns recorded. The story began when you chose "…". Along the way:
  … Most recently: …"), no model. `LocalRecap.empty` for no turns.
- `StoredRecap {summary, throughSequence}`, `RecapRepository`, `LocalRecapRepository` (one row per
  campaign keyed by campaign id; `payload` = `{campaign_id, summary, through_sequence}`; `read` returns
  null when fields have wrong types) (`services/local_repositories.dart:76-147`).
- `LocalTurnStore` (`services/turns/local_turn_store.dart`), shared by offline and direct providers
  (labels "Offline recap" / direct label set in `turn_stream_client.dart:83-90`):
  - `saveTurn` (`:79-122`) writes in one `applyChanges` transaction: engine rows, the turn (with a
    `recap` field), its snapshot (`snapshot-<id>`, engine state), and the `recaps` row with
    `throughSequence = existing.length + 1`.
  - `loadRecap` (`:126-135`) returns the stored recap when `throughSequence == latest sequence`,
    otherwise rebuilds and stores (`_storeRecap`, `:139-152`, failures logged, not thrown).
- Display: `TurnProvider.loadRecap` → `TurnStreamClient.loadRecap` → `ConversationController.reload`
  (`conversation_controller.dart:166-260`): recap load failure sets `recapNotice` and play continues;
  recap cached in `ConversationCache`. Shown by `RecapButton`/fly-out
  (`screens/widgets/recap_flyout.dart`, #419) on `conversation_page.dart:567`.
- Journal is separate: `journal_entries` engine table, `JournalService`
  (`services/journal/journal_service.dart`), one entry per turn written by `engine.save`.

### 3. DB schema

- `LocalDatabase.schemaVersion = 6` (`services/local_database_io.dart:95-98`): 2 snapshots, 3 recaps,
  4 engine tables, 5 campaign facts, 6 locations. Upgrades at `:42-67`; downgrade refused (#311).
- All tables share the shape `(id TEXT PK, campaign_id TEXT, payload TEXT JSON, updated_at TEXT)`.
  `recaps` DDL `_createRecaps` (`:118-120`). Engine tables listed in `EngineTables`
  (`services/local_database_api.dart:76-104`) and created with `_createEngineTables` (`:108-116`).
- `_campaignTables` (`:100-105`) = turns, snapshots, recaps + engine tables: cleared on campaign
  delete/replace.
- `restoreCampaignTo(campaignId, sequence)` (`:465-500+`): deletes later turns/snapshots, **deletes the
  campaign's `recaps` row** ("The recap described the removed turns"), deletes orphan journal entries,
  later outlines, and resets NPC/mechanical/facts (and play places) from the kept snapshot's
  `SnapshotState` (`local_database_api.dart:177+`). `SnapshotState` holds outline, approved outline,
  NPC states, mechanical states, campaign facts, locations; nothing about recaps.
- `docs/architecture/data-model.md:36,54,67` document `recaps` and the turn row's `recap`.

### 4. Bundles

- `CampaignBundle.formatVersion = 5` (`services/portable/campaign_bundle.dart:33-37`); `upgrade`
  (`:136-162`) adds nothing for older formats; newer refused.
- `BundledCampaign.recap` = `{summary, through_sequence}` or null (`:393-428`); read check: `summary`
  String, `through_sequence` int in `1..turns.length`, else "has a recap that does not match its
  turns" (`:548-557`).
- `BundledEngineState` (`:215-254`): outlines, npcStates, mechanicalStates, journalEntries,
  campaignFacts, locations; each added in a format bump (2,3,5).
- Export: `CampaignPorter` reads `recaps` row (`campaign_porter.dart:151,168-173`) and engine rows
  (`_engineState`, `:195-213`). Import writes engine rows (`:370-379`) and the recap row unless a merge
  adds no turns (`:380-392`).
- `docs/architecture/portable-bundle.md:23-25,55,94-106,142,157,166-168` describe recap and format
  history.

### 5. Model requests outside the story turn

- **Check decision** (`engine/src/check_decision.dart`; `DeviceTurnEngine.decideCheck`,
  `device_turn_engine.dart:277-347`): small messages (`checkDecisionMessages`), `temperature 0`,
  `checkDecisionOutputTokens = 200`; unreadable reply → no check (`trace.checkDecisionUnreadable`).
  Called from `DirectTurnProvider.stream` with a `complete` closure that runs
  `route.client.streamChat(...).join()` and `onUsage: recordUsage(...)` (`direct_turn_provider.dart:
  165-205`). On `InferenceException`, usage is yielded and `_switchOrFail` may switch to the backup.
- **Outline** (`services/outlines/outline_service.dart:167-240,700-738`):
  `models.forCampaign(campaignId, ModelTask.outline)`; `ModelOutlineProvider` streams per act with
  `outlineActOutputTokens`; `task.explain(error)` for free-limit message. No `onUsage`.
- **Story map** (#355, `services/places/story_map_builder.dart:188-240`;
  `engine/src/story_map.dart:24,32,108-140`): uses `ModelTask.turns`, the campaign's
  `effectiveModelSettings`, streams and joins, input budget 60,000, output floor 8,192; journal
  summaries as JSON so their text "cannot add instructions". No `onUsage`.
- `InferenceClient` (`services/inference_client.dart:297-370`): `generate` (non-streamed),
  `streamGenerate`, `streamChat({messages, model, temperature, maxOutputTokens, onUsage})`.
  `InferenceException.isLimit` (`:72`).
- **ModelRouter / TaskModels** (`services/model_router.dart`): `forCampaign(id, ModelTask)`,
  `forDefaults`, `backupFor(id)` (#448). `resolve` (`:303-318`): turns use the campaign's choice
  (model read by the engine); `outline`/`characters` may have their own (`ModelTask.separate`).
  `SingleClientModels` for tests. `ModelTask` enum in `campaign_prompt_settings.dart:62-69`.
- **Backup** (#448): `_switchOrFail` (`direct_turn_provider.dart:290-349`) switches only for a free
  limit, once per turn, before narration, to a ready backup; `_Route` (`:386-406`).

### 6. Cost accounting and cancellation

- `TurnUsage {model, promptTokens, completionTokens, cost?}` (`services/turns/turn_provider.dart:
  60-95`), yielded by `DirectTurnProvider` after each request (`takeUsage`).
- `ConversationController._play` (`conversation_controller.dart:324-405`): every `TurnUsage` is
  added to `SessionCost` (`session_cost.dart:38-45`) "even for a turn no longer shown"; the bar is
  `_SessionCostBar` (`conversation_page.dart:1058`). Session cost lives only in the controller (not
  persisted). Nothing else feeds it.
- Stream wiring: `.timeout(silenceTimeout)` with `NetworkTimeouts.turnSilence = 45 s`
  (`network_timeouts.dart:5`); `onDone` → `reload()` → `completed` (`:394-403`); `cancel()` bumps
  `_runVersion` and cancels the subscription (`:409-416`), which stops the `async*` generator at its
  next `yield`.
- `TurnStreamClient.streamTurnEvents` (`turn_stream_client.dart:~110+`) logs one `turn_stream`
  diagnostic event per turn from `TurnTrace` fields.

### 7. Where work could run after save

- Sequence in `DirectTurnProvider.stream` (`direct_turn_provider.dart:225-282`): build prompt → yield
  `TurnPromptSent` → stream narration → yield usage → `narration.finish()` → `engine.save(...)` →
  `trace.savedTurnId = id` → yield state outcome summaries → generator returns.
- `engine.save` ends with `_store.saveTurn(...)` (`device_turn_engine.dart:508-516`), one transaction.
- The provider holds `_store`, `_models`, the resolved `route`/`task`, `campaign`, `existing` + the new
  turn at that point. Code placed after the last yield still runs inside the stream, so the
  controller stays `streaming` until it finishes and the silence timeout applies. Work started
  `unawaited` would outlive the stream but has no event channel to report `TurnUsage`.
- #481 (on `main`, not yet on this dev base) changes `direct_turn_provider.dart`/
  `inference_client.dart`: OpenRouter story requests ask for reasoning effort "minimal" and a cut-off
  reply with narration is kept.

### 8. Offline mode

- `OfflineTurnProvider` (`services/turns/offline_turn_provider.dart`): templated narration, no
  proposals, `engine.save` only (no `engine.prompt`), so `TurnHistory` is never built offline. Its
  `loadRecap` is `LocalTurnStore.loadRecap` like direct mode.

### 9. Long fixture campaign (#471)

- `fixtures/campaigns/long-campaign/`: `script.json` (keys: format, campaign_id, characters,
  campaign, opening, turns [40], next_action, probes [10]), `baseline.json`, `next-prompt.txt`,
  `long-campaign.azerpg.json`.
- `client/test/support/long_campaign.dart`: `LongCampaign.playInto(db)` saves characters/campaign,
  plays opening (turn 0) and 40 turns through `DeviceTurnEngine.save` with `FixtureEnv` (fixed clock,
  counted IDs) and `LocalTurnStore(recapLabel: 'Recap')`; fails on any refused proposal. `turnId(n)`
  = `<id>-tNN`. `nextPrompt(db)` builds the next prompt via `engine.prompt` with the built-in SX-5.
  Doc comment (`:17-19`) reserves "scripted summary replies (#475)" as script data.
- `client/test/long_campaign_test.dart`: replay, determinism, hidden items, baseline match;
  `UPDATE_LONG_CAMPAIGN=1` rewrites baseline (and next-prompt/bundle).
- Baseline today: total 5,530 tokens; history message 3,014 tokens = Story so far 1,296 + Recent turns
  1,710. Event probes `first-storm` (turn 1) and `maren-arrives` (turn 3) are **not** in the prompt;
  `silver-gate`, `maren-debt`, `cora-route` also absent.
- #471 plan (`thoughts/shared/plans/2026-12-11-issue-471-last-prompt-view-plan.md:578,649,722,935`):
  the fixture targets #475's state; "if the engine's save path starts needing provider-only steps,
  such as #475's background summary, add those steps to the loader, scripted".

## Code References

- `client/lib/engine/src/turn_history.dart:18-87` - history build, budget, `_keepEnd`, `text`
- `client/lib/engine/src/continuity.dart:11-74` - `ContinuityGenerator`, `recapTurnLimit`
- `client/lib/engine/src/context.dart:23-26,196-208` - token estimate; `turnPrompt`
- `client/lib/services/turns/device_turn_engine.dart:146-260,277-347,385-516,1091-1117` - prompt, check, save, `_history`
- `client/lib/services/turns/direct_turn_provider.dart:48-282,290-349` - turn stream, backup switch
- `client/lib/services/turns/local_turn_store.dart:79-152` - saveTurn, loadRecap
- `client/lib/services/local_repositories.dart:76-147` - `StoredRecap`, `RecapRepository`
- `client/lib/services/local_recap.dart` - templated player recap
- `client/lib/services/local_database_io.dart:42-67,95-120,465-500` - migrations, tables, restore
- `client/lib/services/local_database_api.dart:76-104,177+` - `EngineTables`, `SnapshotState`
- `client/lib/services/portable/campaign_bundle.dart:33-37,136-162,215-254,393-428,548-557`
- `client/lib/services/portable/campaign_porter.dart:151-173,195-213,370-392`
- `client/lib/services/model_router.dart:26-147,280-318`; `campaign_prompt_settings.dart:62-69`
- `client/lib/services/places/story_map_builder.dart:188-240` - out-of-turn request pattern
- `client/lib/services/conversation/conversation_controller.dart:166-260,324-416`; `session_cost.dart`
- `client/test/support/long_campaign.dart`; `client/test/long_campaign_test.dart`

## Architecture Documentation

- Engine code under `client/lib/engine/src` is ported from the retired Python backend and stays
  pure (no I/O); services do storage and requests.
- Every model request goes through a `TaskModels`-resolved `InferenceClient.streamChat`, collected to
  a string, with `task.explain(error)` for free-limit messages.
- Storage changes are one `applyChanges` transaction of `(table, id, payload)` rows; each schema bump
  adds a migration step and a doc row; each bundle format bump adds a step in `upgrade` and the doc
  table.
- Model text sent to another request is wrapped as data (story map JSON).

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-11-issue-471-last-prompt-view-plan.md` - fixture designed for #475;
  scripted summary replies anticipated.
- `thoughts/shared/research/2026-12-10-issue-387-recap-label-twice-research.md`,
  `2026-12-11-issue-419-recap-flyout-research.md` - player recap label and fly-out.
- `thoughts/shared/research/2026-12-12-issue-472-keyword-facts-research.md` - names-in-play uses the
  last 2 history turns.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-471-last-prompt-view-research.md`
- `thoughts/shared/research/2026-12-10-issue-355-map-from-history-research.md`

## Open Questions

1. Storage: reuse the `recaps` table (overwritten every turn by `LocalRecap`) with a separate row id
   or field, or a new engine table (schema v7, bundle format 6)?
2. Restore: `restoreCampaignTo` deletes the `recaps` row; should a summary whose `through_sequence` is
   at or before the restore point be kept, or dropped and remade?
3. Running "after save": inside the turn stream (keeps `TurnUsage`/session cost, but delays
   `completed` and is under the 45 s silence timeout) or `unawaited` (needs another way to report
   cost)?
4. Mapping `through_sequence` to `TurnHistory` input: `_history` drops sequence and empty-input rows;
   the engine API needs the sequence or a pre-split list.
5. Model: `ModelTask.turns` (as story map) or a new task; backup on a free limit; #481 reasoning
   setting (not yet on this dev base).
6. Should the player-facing Recap fly-out show the model summary, or stay `LocalRecap`?
