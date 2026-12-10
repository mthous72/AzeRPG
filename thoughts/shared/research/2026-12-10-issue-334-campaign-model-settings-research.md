---
date: 2026-12-10T08:39:59-05:00
researcher: mhouston-motzengineering
git_commit: 8b4bdfa000a247c75c593da460a0e1bda6002466
branch: feat/issue-334-campaign-model-settings
repository: AzeRPG
topic: "ISSUE-334: change the model of an existing campaign"
tags: [research, codebase, prompt-settings, model-picker, conversation-page, turn-events, portable-bundle, snapshots]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: ISSUE-334 — change the model of an existing campaign

**Date**: 2026-12-10T08:39:59-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 8b4bdfa (main after PR #336, #324 model picker)
**Branch**: feat/issue-334-campaign-model-settings
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

GitHub issue #334: from the play screen's menu, open the campaign's model
settings (the #324 model picker with prices, cost per turn and the expensive
flag, plus temperature and maximum output tokens). Saving changes only that
campaign, from its next turn. Turns already played keep the model that wrote
them. Record the change in Turn events. Check that portable bundles keep the
changed model. Also: how snapshots treat `prompt_settings`, and which entry
points avoid conflicts with the concurrent #325 work.

All paths below are relative to `client/lib/` unless they start with `client/`,
`docs/` or `test/`.

## Summary

- A campaign's `prompt_settings` (with `model_settings`: `model`,
  `temperature`, `max_output_tokens`) is a key inside the campaign row's JSON
  payload in the `campaigns` table. It is copied from the default settings once,
  in `LocalCampaignStore.createCampaign`. **Nothing updates it afterwards**:
  `CampaignStore` has no such method, and no service writes `prompt_settings`.
- Every direct turn re-reads the campaign row (`DeviceTurnEngine.loadCampaign`
  → `loadEngineCampaign` → `enginePromptSettings`). A changed row applies on the
  next turn with no caching to invalidate. The check-decision request and outline
  generation also use the campaign's model through `effectiveModelSettings`.
- Per-campaign settings on the play screen follow one pattern:
  a small service on `LocalDatabaseApi` (`PlayStyleService`, `ContentLimitsService`)
  does read-modify-write with `{...campaign, key: value}`. It is built once in
  `AppServices` and passed as a nullable `ConversationPage` parameter. Null hides
  an `IconButton` in the `AppBar.actions`. The button opens a private `AlertDialog`
  that pops the chosen value. The play screen has **no overflow menu**, only
  icon buttons.
- Turns do **not** record their model, and the `turn_stream` event has no
  `model` or `campaign_id` field. `TurnEventStore` keeps **only**
  `event == 'turn_stream'` records. Any other event name is written to the
  developer log but is not kept for Turn events.
- Bundles carry the whole campaign row, so `prompt_settings` round-trips on
  export and on import as Replace or Keep both. An import as **Merge** does not
  write the campaign row, so the device's own `prompt_settings` stays.
  `restoreCampaignTo` does not touch the `campaigns` table, so restoring a
  snapshot does **not** reset `prompt_settings`.

## Detailed Findings

### 1. Storage and per-turn reading of `prompt_settings`

**Device-side model** (`services/campaign_prompt_settings.dart`)
- `CampaignModelSettings` (lines 54-79): nullable `model`, `temperature` and
  `maxOutputTokens`. Null means "use the default". JSON keys are `model`,
  `temperature` and `max_output_tokens`.
- `CampaignPromptSettings` (81-120): `storyTone`, `worldRules`,
  `customInstructions`, `contentBoundaries`, `modelSettings` and `promptVersion`,
  with `fromJson`/`toJson`.
- Defaults and limits (38-50): `defaultModel = 'openai/gpt-4o-mini'`,
  `defaultTemperature = 0.7`, `defaultMaxOutputTokens = 2048`, temperature 0–2,
  and output tokens 128–32768.

**Creation** (`services/campaigns/local_campaign_store.dart:59-88`)
- `createCampaign` reads `_defaults?.forNewCampaign()`
  (`DefaultPromptSettingsStore`, `services/settings/default_prompt_settings_store.dart:28-34`)
  and stores it as `'prompt_settings'` in the row payload. This happens only when
  defaults are saved. Otherwise the key is absent and the engine defaults apply.
- `CampaignStore` (`services/campaigns/campaign_store.dart:52-91`) has
  `listCampaigns`, `createCampaign`, `previewCharacter`, `saveCharacter`,
  `listSnapshots` and `restoreSnapshot`. **No update of a campaign or its
  `prompt_settings`.** `CampaignRepository` (`services/local_repositories.dart:8-11`)
  has only `save` (whole row) and `list`.

**Storage shape**
- The `campaigns` table stores one JSON payload per row (`database.put('campaigns', id, payload)`,
  `local_repositories.dart:34-36`). Device-only keys such as `play_style`,
  `content_limits`, `campaign_type` and `additional_npc_ids` live in the same
  payload (`services/engine_campaign.dart:37-87`). Changing the value of
  `prompt_settings` needs no schema change. `schemaVersion = 5`
  (`services/local_database_io.dart:93`).

**Reading per turn**
- `loadEngineCampaign` (`services/engine_campaign.dart:13-33`) reads the row with
  `database.get('campaigns', id)` and passes `enginePromptSettings(row['prompt_settings'])`
  to `Campaign.validate`.
- `enginePromptSettings` (`engine_campaign.dart:101-124`) normalises the stored map.
  A model that is blank or longer than 200 characters, a temperature outside 0–2,
  or a token count outside 128–32768 becomes `null`, so the default is used and
  the turn does not fail.
- Engine model: `ModelSettings` (`engine/src/models.dart:253-283`, `model` is
  `StrType(min:1,max:200)`, nullable) and `Campaign.promptSettings` (`models.dart:1021-1041`).
- `effectiveModelSettings(campaign, defaults:)` (`engine/src/context.dart:207-218`):
  each campaign field falls back to the defaults when it is null.
- `DirectTurnProvider.stream` (`services/turns/direct_turn_provider.dart:41-155`):
  - Line 65: `engine.loadCampaign(campaignId, trace)` runs **on every turn**
    (`services/turns/device_turn_engine.dart:57-65` → `_store.engineCampaign`,
    `services/turns/local_turn_store.dart:42`).
  - Lines 73-77: the defaults are `openRouter.model/temperature/maxOutputTokens`.
    `OpenRouterClient.model` defaults to `defaultModel` (`services/openrouter_client.dart:49`).
  - The check decision (`device_turn_engine.dart:206-223`) uses the campaign's
    model, with temperature 0 and its own token cap.
  - The narration request (`direct_turn_provider.dart:117-122`) uses
    `prompt.model`, which `device_turn_engine.dart:150` sets from
    `effectiveModelSettings`.
- Outline generation also uses the campaign model
  (`services/outlines/outline_service.dart:431-455`).
- Offline mode (`services/turns/offline_turn_provider.dart`) uses no model.

**Turns do not record their model**
- `LocalTurnStore.saveTurn` (`local_turn_store.dart:77-121`) stores `id`,
  `campaign_id`, `sequence`, `player_input`, `narration` and `recap`, plus the
  `engineTurn` map. That map holds `proposed_updates`, `applied_update_ids`,
  `created_at`, and optionally `rules_results` and `outcomes`
  (`device_turn_engine.dart:335-345`). There is no model field.
- The `turn_stream` event has no model either (see section 3).

### 2. Play screen and the per-campaign settings pattern

**`ConversationPage`** (`screens/conversation_page.dart`)
- Constructor (lines 29-40): `campaignId`, `streamClient`, `cache`, and nullable
  `outlines`, `npcState`, `journal`, `cast`, `playStyle`, `contentLimits` and
  `keyStore`.
- `AppBar.actions` (227-271) is a row of `IconButton`s. There is no
  `PopupMenuButton` or overflow menu. Each optional button appears only when its
  service is non-null. Each is disabled while `controller.busy`:
  outline, NPC state, Campaign NPCs, Play style (`Key('play-style')`, `Icons.tune`),
  Content limits (`Key('content-limits')`, `Icons.shield_outlined`), Journal,
  and Reload.
- Two save patterns:
  - **Dialog + service** (the closest match for #334):
    - `_changePlayStyle` (161-183): `service.load`, then `showDialog<String>(_PlayStyleDialog)`.
      If the value changed it calls `service.set`. On an exception it shows a
      SnackBar. If the controller is not busy it then calls `_controller.reload()`.
    - `_changeContentLimits` (187-208): the same, with no reload ("apply from
      the next turn").
    - The dialogs `_PlayStyleDialog` (395-432) and `_ContentLimitsDialog` (435-472)
      are private `StatefulWidget` `AlertDialog`s. They have Cancel and Save
      (`Key('…-save')`) buttons, pop the value, and carry the text "Applies from
      the next turn."
  - **Pushed page**: `_openOutline`, `_openNpcState`, `_openCast` and
    `_openJournal` (136-214) push a `MaterialPageRoute`. Outline and cast reload
    afterwards.
- `_direct` (line 88) is `streamClient.mode == ProviderMode.direct`.

**Services**
- `PlayStyleService` (`services/campaigns/play_style_service.dart`) and
  `ContentLimitsService` (`services/campaigns/content_limits_service.dart`) both
  wrap a `LocalDatabaseApi`. They have `load(campaignId)` and
  `set(campaignId, value)`. `set` does `database.get('campaigns', id)`, throws
  `XxxException('This campaign is not on this device.')` when the row is null,
  then `database.put('campaigns', id, {...campaign, key: value})`.
- Built in `AppServices` (`services/app_services.dart:113-118`) as `late final`
  fields.

**Wiring**
- `main.dart` `CampaignsPage._openConversation` (`client/lib/main.dart:168-183`)
  and `ResumeCampaignPage` (`screens/resume_campaign_page.dart:330-341`, row
  `onTap`) both build `ConversationPage` and pass every service. `ResumeCampaignPage`
  has the same nullable service fields (lines 28-70) and receives them from
  `main.dart:_openResume` (197-213).
- `AppServices.modelCatalog` (`app_services.dart:93-97`): an `OpenRouterModelCatalog?`
  that is null in offline mode. `CampaignSettingsPage` gets it as `models:`
  (`main.dart:142-148`).

**#324 picker pieces to reuse**
- `ModelPickerField` (`screens/widgets/model_picker.dart:19-163`): it takes
  `catalog`, a `model` `TextEditingController` (blank = default) and a
  `maxOutputTokens` controller. It shows the chosen name, `priceLine`, and
  `_CostEstimate`, which gives the cost per turn and the expensive flag
  (`Key('model-expensive')`, lines 358-401, `expensiveTurnCost = 0.05`,
  `services/openrouter_models.dart:12`). It also shows the "not listed" error,
  loading and retry states, and a "Choose model" button that opens
  `ModelPickerDialog` (165-303).
- `CampaignSettingsForm` (`services/settings/campaign_settings_form.dart`) is a
  `ChangeNotifier`. It holds the `model`, `temperature` and `maxOutputTokens`
  controllers, `fill(settings)`, `settings`, `validate()` (range messages), and
  `temperatureLabel`. It also holds story, world, instructions and boundaries
  fields.
- `CampaignSettingsPage` (`screens/campaign_settings_page.dart:213-244`) lays
  out the model section: `ModelPickerField` when `models != null`, else a typed
  `TextField`, then temperature and max output tokens `TextField`s. This page
  edits **only** the defaults (`DefaultPromptSettingsStore`). Its save message is
  "New campaigns will use them."
- `test/model_picker_test.dart` and `test/campaign_settings_page_test.dart`
  cover the picker. `test/content_limits_test.dart:390-430` shows how the
  play-screen dialog pattern is tested ("the play screen changes the limits", and
  "…has no limits button without the service").

### 3. Turn events and `DiagnosticLogger`

- `TurnStreamClient.streamTurnEvents` (`services/turn_stream_client.dart:107-176`)
  logs one `turn_stream` event per turn in `finally`. Fields: `request_id`,
  `operation`, `provider_mode`, `outcome`, `category`, `http_status`, `attempt`,
  `retry`, `replayed`, `chunks`, the beat, fact, continuity, check and mechanical
  counts, `duration_ms`, and `error_type`. **There is no `model` and no `campaign_id`.**
  `TurnTrace` (`services/turns/turn_provider.dart:66-110`) carries the counts.
  It has no model field.
- `DiagnosticLogger.event(name, fields)` (`services/diagnostic_logger.dart:38-48`)
  passes each value through `_safe`, which applies `redact` and cuts text at 300
  characters. The redact patterns include runs of 32 or more alphanumerics
  (line 104), which ordinary OpenRouter model IDs such as `openai/gpt-4o-mini`
  do not trigger.
- `TurnEventStore` (`services/crash/turn_events.dart`):
  - `keptTurnEvent = 'turn_stream'` (line 11). `record` (51-61) drops every
    other event name, and `load` (32-46) filters on it too.
  - It keeps the newest 100 (`maxTurnEvents`) under the cache key `turn_events`,
    adding `time`.
  - `sink` (71-74) writes to the developer log and keeps the record.
    `AppServices.turnStream` uses `DiagnosticLogger(sink: turnEvents.sink)`
    (`app_services.dart:140`). That is the only logger wired to the store.
    `LocalTurnStore` gets the same logger (`turn_stream_client.dart:79-84`).
- `TurnEventsPage` (`screens/turn_events_page.dart`) lists events, with
  subtitle `time · request_id` (around line 103), and copies them with
  `turnEventsText`.
- Docs: `docs/operations/observability.md:11-38` lists the `turn_stream` fields.
  Line 104 says to log only fixed names, numbers and categories, never
  player, model or card text. Line 134 says that for `model_invalid_*` you
  should "note the campaign's model", which today has to be found outside the
  event. `docs/operations/release-and-rollback.md:14,27-29` describes Turn events.
- `test/turn_events_test.dart` and `test/client_diagnostics_test.dart` cover
  the store and the logger.

### 4. Portable bundles

- Export: `CampaignPorter.bundle` (`services/portable/campaign_porter.dart:111-…`)
  takes the stored campaign row **as is**. It changes only `additional_npc_ids`
  when present. `BundledCampaign.toJson` (`services/portable/campaign_bundle.dart:390-397`)
  writes `'campaign': campaign`, so `prompt_settings` and its `model_settings`
  travel unchanged. The bundle also carries the **default** settings under
  `portableSettings = {defaultCampaignPromptSettingsKey}` (`campaign_bundle.dart:46`,
  with legacy-key handling at 140-151).
- Import (`campaign_porter.dart:290-310`):
  - **Replace** and **Keep both** write `{...source.campaign, id, character ids…}`,
    so the bundled `prompt_settings` is kept.
  - **Merge** (`merge == true`) skips writing the campaign row (`if (!merge)`),
    so the **device's** `prompt_settings` stays and the bundle's is ignored.
- Existing tests: `test/campaign_portability_test.dart:55,235` check
  `prompt_settings` round-trip with `{'tone': 'eerie'}`. Lines 184 and 425-435
  cover `model_settings` in the default settings (legacy conversion). None
  checks a campaign's changed `model_settings` after export and import.
- `docs/architecture/portable-bundle.md` documents the format.
- `CampaignPorter.databaseSchema = 5`.

### 5. Snapshots and restore

- `LocalCampaignStore.restoreSnapshot` (`local_campaign_store.dart:130-145`) →
  `SnapshotRepository.restoreTo` → `LocalDatabase.restoreCampaignTo`
  (`services/local_database_io.dart:262-307`). In one transaction it deletes
  later `turns` and `snapshots`, the recap, journal entries of removed turns,
  later outlines, and the npc, mechanical and fact tables. It then reinserts the
  snapshot's `SnapshotState`.
- `SnapshotState` (`services/engine_state_store.dart:170-203`) holds the outline,
  approved outline, NPC states, mechanical states and campaign facts. It holds
  **no campaign row**.
- So restore **does not touch `campaigns`**. A changed `prompt_settings`
  (model included) survives a restore, just as `play_style` and `content_limits`
  do today.
- UI: `SnapshotRestorePage` is reached from the Resume list's history icon
  (`resume_campaign_page.dart:322-328`).

### 6. Concurrency with other branches

- **#325** (`feat/issue-325-campaign-opening`, worktree
  `AzeRPG.worktrees/feat/issue-325-campaign-opening`, still at 317e40b with no
  commits): only its research doc exists so far. That doc
  (`thoughts/shared/research/2026-12-10-issue-325-campaign-opening-research.md`,
  in that worktree) names as likely changes `conversation_page.dart` (empty
  state, banners, composer), `conversation_controller.dart`,
  `turn_stream_client.dart`, `main.dart` (`_openConversation`/`onCreated`) and
  `test/support/fakes.dart`.
- **Session-cost estimator** (`feat/session-cost-estimator`, worktree
  `AzeRPG-session-cost`, commit ab46f6a, not on main) changes
  `conversation_page.dart` (+37), `conversation_controller.dart`,
  `turn_stream_client.dart`, `turns/turn_provider.dart`, `turns/direct_turn_provider.dart`,
  `openrouter_client.dart`, `test/conversation_page_test.dart` and
  `test/support/fakes.dart`. It adds a `TurnUsage` turn event carrying the
  **model** the request asked for, plus tokens and cost. That event is
  conversation-stream-only, not a diagnostic record. This branch also overlaps
  #334 if #334 adds the model to `turn_stream` or `TurnTrace`.
- Entry-point options as they relate to these branches:
  - **Play-screen app-bar button** (the ticket's wording): touches
    `conversation_page.dart`. It adds a constructor parameter, a handler and an
    `actions` entry, and possibly a private dialog at the end of the file. The
    `actions` list (227-271) and constructor (29-40) are regions that neither
    #325 nor session-cost is described as changing, though both edit the same
    file. Passing the new service also touches `main.dart:168-183` and
    `resume_campaign_page.dart:330-341` (`ConversationPage(...)` construction).
  - **Resume campaign list row** (`resume_campaign_page.dart:300-329`, trailing
    icons: export, outline, journal, restore snapshot): no other branch is
    recorded as touching this file. It needs a new field on `ResumeCampaignPage`
    and an argument at `main.dart:197-213`.
  - The dialog/page and its service as **new files** (for example
    `services/campaigns/campaign_model_settings_service.dart` and a widget under
    `screens/`), so that only a few lines in the shared files change.
- Recording a model in `turn_stream` would edit `turn_stream_client.dart` (and
  possibly `TurnTrace` in `turn_provider.dart` and `direct_turn_provider.dart`).
  Both other branches change those files.

## Code References

- `services/campaign_prompt_settings.dart:54-120`: `CampaignModelSettings` and `CampaignPromptSettings`
- `services/campaigns/campaign_store.dart:52-91`: `CampaignStore` interface (no update)
- `services/campaigns/local_campaign_store.dart:59-88`: `createCampaign` copies defaults
- `services/campaigns/play_style_service.dart` and `content_limits_service.dart`: the per-campaign read-modify-write pattern
- `services/engine_campaign.dart:13-33,101-124`: `loadEngineCampaign` and `enginePromptSettings`
- `engine/src/context.dart:207-218`: `effectiveModelSettings`
- `services/turns/direct_turn_provider.dart:65,73-77,117-122`: per-turn campaign load, defaults and request
- `services/turns/device_turn_engine.dart:57-65,150,206-223,335-363`: load, prompt model, check model, saved turn shape
- `services/turns/local_turn_store.dart:77-121`: `saveTurn` (no model)
- `services/turn_stream_client.dart:107-176`: `turn_stream` event fields
- `services/crash/turn_events.dart:11,32-61`: only `turn_stream` is kept
- `services/diagnostic_logger.dart:38-48,90-115`: `event` and `redact`
- `screens/conversation_page.dart:29-70,161-208,227-271,395-472`: constructor, handlers, app bar, dialogs
- `screens/resume_campaign_page.dart:28-70,300-341`: fields, row actions, `ConversationPage` construction
- `main.dart:142-148,168-183,197-213`: settings page, play screen and resume wiring
- `services/app_services.dart:93-97,113-118,140`: `modelCatalog`, services, turn-events logger
- `screens/widgets/model_picker.dart:19-163,165-303,358-401`: picker field, dialog, cost and expensive flag
- `services/settings/campaign_settings_form.dart:10-81`: controllers, `fill`, `settings`, `validate`
- `screens/campaign_settings_page.dart:213-244`: model, temperature and token layout
- `services/portable/campaign_porter.dart:111-140,290-310`: export of the raw row; import replace/copy vs merge
- `services/local_database_io.dart:262-307`: `restoreCampaignTo` (no `campaigns` change)
- `docs/operations/observability.md:11-38,104,117-134`: `turn_stream` fields and logging rules
- `test/content_limits_test.dart:390-430`: play-screen dialog test pattern

## Architecture Documentation

- Campaign rows are schemaless JSON payloads. Device-only per-campaign settings
  are top-level keys, each with a key constant and a reader in
  `engine_campaign.dart`, plus a small `XxxService` with `load` and `set`.
- The engine reads the campaign afresh on every turn, so "from the next turn" is
  how every per-campaign setting already behaves.
- Optional features reach the play screen as nullable constructor services.
  Null hides the control, as with offline builds or tests. The model catalog
  already follows this: it is null offline, and the settings page then falls
  back to a typed field.
- Diagnostics: there is one `turn_stream` record per turn, with no content and
  only fixed identifiers. On-device retention is limited to that event name.

## Historical Context (from thoughts/)

The repository had no `thoughts/` directory before this document. The only
related doc is the #325 research in the other worktree (section 6).

## Related Research

- `AzeRPG.worktrees/feat/issue-325-campaign-opening/thoughts/shared/research/2026-12-10-issue-325-campaign-opening-research.md`

## Open Questions

1. **Entry point:** the ticket says "the play screen's menu", but the play screen
   has no overflow menu, only app-bar icon buttons. Options: another icon
   button, a new overflow menu, or the Resume list row (no conflict with #325 or
   session-cost). Which one?
2. **How to record the change in Turn events:** `TurnEventStore` keeps only
   `turn_stream`. Options: (a) add `model` (and perhaps temperature and tokens)
   to each `turn_stream` event, which answers "which model wrote which turn" but
   touches files #325 and session-cost also change; (b) a new `model_changed`
   event, which would need `keptTurnEvent` widened and `TurnEventsPage` and
   `observability.md` updated; or both.
3. **Storing the model on the turn row** (for example in `engineTurn`): the
   ticket says turns "keep the model that wrote them", but today nothing records
   it. Is the Turn events record enough, or should each turn also store its model?
4. **Should the dialog edit only the model settings**, or also story, world,
   instructions and boundaries? The ticket names only model, temperature and
   tokens.
5. **Offline builds:** `modelCatalog` is null. Hide the control, or offer the
   typed field as `CampaignSettingsPage` does?
6. **Bundle merge** keeps the device's `prompt_settings`. Is that intended for a
   campaign whose model was changed on another device?
7. Is the session-cost branch (`TurnUsage` with the model) expected to land
   first? If so, its model data may overlap with #334's Turn-events record.
8. The Motz SOPs (`M:\…\SOP`) target .NET desktop projects. Whether they apply
   to this Flutter repo was not checked, because this research changed no code.
