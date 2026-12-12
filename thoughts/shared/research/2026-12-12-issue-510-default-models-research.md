---
date: 2026-12-12T14:44:21-05:00
researcher: mhouston-motzengineering
git_commit: cdb463ea034d408227eab02e435322b2d447a583
branch: feat/issue-510-default-models
repository: AzeRPG
topic: "Issue #510: default models, and a notice when a campaign's models differ from them"
tags: [research, codebase, model-settings, providers-page, default-settings, play-screen, portable-bundle, simple-mode]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #510 — default models, and a notice when a campaign's models differ

**Date**: 2026-12-12T14:44:21-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: cdb463ea034d408227eab02e435322b2d447a583 (main cdb463e, after #508 and #509)
**Branch**: feat/issue-510-default-models
**Repository**: AzeRPG

## Research Question

How the app stores and resolves campaign model choices and the "default" today, so that #510 can
add (1) a "Default models" section on the Providers page (turns; outline/characters with Advanced
on), (2) a play-screen notice when a campaign's saved choices differ from the defaults ("Use my
defaults" / "Keep" / "Don't ask for this campaign"), (3) "Make these my defaults" in Campaign
settings, (4) no notice for a campaign whose model is "Default". Defaults must be device settings,
not exported, survive restart; offline mode shows no notice.

All paths below are relative to the worktree root; `client/lib/` is abbreviated `lib/`.

## Summary

- **There is already one "default" object**: the default campaign prompt settings
  (`CampaignPromptSettings`, JSON under settings key `default_campaign_prompt_settings_v2`), held by
  `DefaultPromptSettingsStore`. Its `modelSettings` (a `CampaignModelSettings`) carries the story
  turns' `provider` + `model`, per-task `tasks` (outline, characters), `backup`, temperature,
  max output tokens and `reasoning`. New campaigns copy the whole thing verbatim
  (`LocalCampaignStore` → `forNewCampaign()`).
- **"Use for stories"** (`ProvidersController.useForStories`) writes only `provider` into that same
  object, with `model: null` (the provider's default model), keeping tasks/backup/temperature etc.
  The Providers page reads it back as `storyProvider`.
- **The advanced "Campaign settings" home button** (`CampaignSettingsPage`) is *the defaults
  editor*: it edits tone/rules/instructions/boundaries *and* the same model settings via
  `CampaignModelFields` (turns, outline, characters, backup pickers). The per-campaign editor is the
  play screen's **Model** button (`CampaignModelDialog`), shown only with Advanced features on.
- **Null model = that provider's default model**, resolved by `ModelRouter._client`: OpenRouter →
  `OpenRouterClient.model` (`defaultModel = 'anthropic/claude-haiku-5.5'`); paid provider (#508) →
  `PaidProvider.defaultModel` (first `suggested`: `claude-haiku-5-5`, `gpt-5.4-mini`, `grok-4.3`);
  custom → `CustomProvider.defaultModelId` (first saved model); catalog → `provider.models.first.id`.
  A campaign's `provider` is always concrete (missing = `openrouter`), so a "Default" model never
  follows a *different* provider's default.
- **The default settings are exported in bundles today** (`settings.default_campaign_prompt_settings_v2`)
  and imported when the target device has none. Device-only settings use other keys:
  `advanced_features`, `story_text_size`, theme, and per-campaign `director_mode:<campaignId>`
  (deleted with the campaign by `CampaignDeleter`).
- **Turns re-read the campaign's settings each turn** (`ModelRouter.forCampaign` → DB row), so
  writing new model settings via `CampaignModelSettingsService.set` already means "from the next
  turn; played turns unchanged", and logs `campaign_model_changed`.
- **Offline mode**: `campaignModelSettingsService` and `directModels` are null and
  `ConversationPage._direct` is false; the page shows `_OfflineNotice` instead.

## Detailed Findings

### 1. `ModelChoice`, `ModelTask`, `defaultModel`, `CampaignModelSettings`
`lib/services/campaign_prompt_settings.dart`

- `defaultCampaignPromptSettingsKey = 'default_campaign_prompt_settings_v2'` (line 8); legacy key
  `default_campaign_prompt_settings` (line 12) converted by `unsetLegacyModelDefaults` (25-36).
- `defaultModel = 'anthropic/claude-haiku-5.5'` (41) — OpenRouter's default (changed from
  gpt-4o-mini 2026-12-11). `defaultTemperature 0.7`, `defaultMaxOutputTokens 2048` (42-43).
- `openRouterProviderId = 'openrouter'` (56).
- `enum ModelTask { turns, outline, characters }`, `separate = [outline, characters]` (62-69).
- `ModelChoice({provider = openrouter, model})` (74-105): null `model` = provider's default;
  `tryParse` (79-85); value equality on provider+model; `toString` `provider:model|default`.
- `providerIdOf` (109-112) validates IDs (`^[a-z0-9][a-z0-9-]{0,63}$`), else OpenRouter;
  `_modelOf` (118-121) blank or >200 chars → null.
- `CampaignModelSettings` (134-225): fields `model`, `temperature`, `maxOutputTokens`,
  `provider`, `tasks: Map<ModelTask, ModelChoice>` (only separate tasks kept), `backup`
  (`ModelChoice?`, #448), `reasoning` (#481). Getters `turns` (186) and `choiceFor(task)` (189:
  `tasks[task] ?? turns`). `copyWith` (194-208) replaces provider/tasks/backup/reasoning only
  (not model/temperature/tokens). JSON omits `provider` for OpenRouter, `tasks` when empty,
  `backup` when null, `reasoning` when false (212-224).
- `CampaignPromptSettings` (227-266) wraps tone/rules/instructions/boundaries/promptVersion +
  `modelSettings` (`model_settings` in JSON).

### 2. Per-campaign storage and `campaign_model_changed`
`lib/services/campaigns/campaign_model_settings_service.dart`

- Stored in the `campaigns` table row, `prompt_settings.model_settings` (58-61).
- `load(campaignId)` (36-39) → `_effective` (85-95): engine-sanitised values
  (`enginePromptSettings`, `lib/services/engine_campaign.dart:135`) for model/temperature/tokens,
  plus provider/tasks/backup/reasoning as stored.
- `set(campaignId, settings)` (46-74): throws `CampaignModelSettingsException` if the row is
  missing; returns false and does nothing when `_same` (97-109, compares all 7 fields); otherwise
  merges into stored prompt settings and logs `campaignModelChangedEvent` (`'campaign_model_changed'`,
  `lib/services/crash/turn_events.dart:14`, kept in `keptTurnEvents` 26-31) with fields
  `model`, `previous_model` (`_modelName`: OpenRouter's null → `defaultModel`, others → `'default'`),
  `provider`, `previous_provider`, `backup_provider`, `temperature`, `max_output_tokens`,
  `reasoning`. No campaign ID is logged (62).
- Built in `AppServices.campaignModelSettingsService` (`lib/services/app_services.dart:233-237`):
  **null in offline mode**.
- Tests: `client/test/campaign_model_settings_test.dart` (service group from line 42, incl.
  "the next turn reads the new model" at 197; `screen` group at 212).

### 3. How a null model / "Default" resolves
`lib/services/model_router.dart`

- `ModelRouter.forCampaign` (304-307) reads the campaign row each call via the
  `campaignSettings` callback (`app_services.dart:182-188`, raw `CampaignPromptSettings.fromJson`).
  `forDefaults` (310-318) reads `defaultSettings` (`app_services.dart:189-190`), falling back to
  `const CampaignModelSettings()` (OpenRouter) when unreadable.
- `resolve(settings, task)` (327-342): turns use the campaign's provider with `model: null`
  (the engine reads the campaign's model; `TaskModel.defaultModel` is the fallback). Outline:
  own task choice, else the turns' choice. **Characters: own task choice, else the turns'
  provider with that provider's default model** (not the turns' model) — this is what the
  UI's "Story turns' provider, default model" label means (`campaign_model_fields.dart:58`).
- `_client(providerId)` (403-443) returns `(client, defaultModel)`: OpenRouter →
  `_openRouter.model`; paid → `paid.defaultModel`; custom → `custom.defaultModelId`
  (throws `unknownProvider` if removed, `setupMissing` if no models); catalog →
  `provider.models.first.id` (the catalog lists only free models, so first = first free);
  unknown → `unknownProvider`.
- `TaskModel.modelOrDefault` (49) = `model ?? defaultModel`.
- Turn path: `lib/services/turns/direct_turn_provider.dart:153` (`forCampaign(..., turns)`),
  `ModelOverrides(model: task.defaultModel, ...)` (169-173). Backup: `backupFor` at 503.
- Paid defaults: `lib/services/paid_providers.dart:61` (`defaultModel => suggested.first.id`);
  suggested lists 69-121 (Anthropic `claude-haiku-5-5`, OpenAI `gpt-5.4-mini`, xAI `grok-4.3`).
  `paidProvider(id)` 130-135. Custom: `lib/services/custom_providers.dart:60`.
- Display names: `ModelRouter.providerName` (485-499, OpenRouter/paid/custom/catalog, falls back
  to ID); `ModelRouter.modelsFor` (536-578) lists catalog/paid/custom models **and fetches a
  live list over the network when a key is saved**; `ModelOption.name` carries a readable name.
  Static names exist offline-free in the bundled catalog (`CatalogModel.name`) and
  `SuggestedModel` names for paid providers. OpenRouter names come from
  `OpenRouterModelCatalog.cached()` (`lib/services/openrouter_model_catalog.dart:29`).
  `ProvidersController.providerNameOf` (`providers_controller.dart:118-129`) is the synchronous
  equivalent on the Providers page.

### 4. Backup provider (#448)
- Stored as `model_settings.backup` (`{provider, model}`), in campaigns and in the defaults.
- `ModelRouter.backupOf` (351-385): `none`, `same` (same provider+model as turns, including
  both-default), `notReady`, `ready`. Used once per turn when the turns' provider reports a free
  limit (`direct_turn_provider.dart:503`).
- Picker: `CampaignModelFields` "Backup for story turns: provider" with `sameAsLabel: 'No backup'`
  (`campaign_model_fields.dart:63-81`). Form fields `backupProvider`/`backupModel`
  (`lib/services/settings/campaign_settings_form.dart`).
- `useForStories` keeps the defaults' backup unchanged.

### 5. "Use for stories" and the story provider setting
- `lib/services/providers_controller.dart`:
  - `_defaults: DefaultPromptSettingsStore?` (86) — "where Use for stories is kept (#449)".
  - `supportsStoryChoice` (139), `storyProvider` (143), `isStoryProvider` (146),
    `storyError` (150), `canPlay` (155-172), `storyProviderReady` (175).
  - `useForStories(providerId)` (181-213): loads defaults (or `const CampaignPromptSettings()`);
    if the provider differs, saves a new `CampaignPromptSettings` copying tone/rules/
    instructions/boundaries/promptVersion and a new `CampaignModelSettings` with
    `provider: providerId`, **`model` dropped (null)**, temperature/tokens/tasks/backup kept;
    note `reasoning` is **not** copied (defaults to false). Sets `_storyProvider`.
  - `_chooseIfNoneReady` (218-222): after `saveKeyFor` (297) or `saveCustom` (514), the first
    provider that can play becomes the story provider if the current one cannot.
  - `load()` (270-280) reads `defaults.load()?.modelSettings.provider`.
- `lib/screens/widgets/story_provider_widgets.dart`: `UsedForStoriesBadge` (7-24, key
  `provider-story-<id>`), `UseForStoriesButton` (29-74, key `provider-use-<id>`, note
  `provider-story-note-<id>`, snack "New campaigns now tell their story with X").
- `lib/screens/providers_page.dart`: `ProvidersPage({controller, openLink, onContinue, advanced})`
  (46-71). `advanced` only adds the note `providers-play-note` (200-209). Left page: intro,
  key-step intro + `_ContinueButton` (169-179), "where keys" line (180-187), `storyError`,
  filters, catalog source. Right page: easy providers, `PaidProvidersSection`,
  `CustomProvidersSection`, tiers (250-282). `_ProviderTile` shows `UsedForStoriesBadge` (403).
- Built in `lib/main.dart` `_ProvidersRoute` (549-583) with
  `defaults: services.defaultPromptSettings`, `advanced: services.advancedFeatures.isOn`
  (snapshot at build). Route `/providers` (main.dart:164); reachable in both modes (home button
  in advanced, Tools menu entry in both — main.dart:385-400).
- Tests: `client/test/providers_page_test.dart` group "Use for stories (#449)" at 554 (helper
  `defaultsIn(MemoryDatabase)`, `_Harness(defaults:)`, controller built at 119);
  `client/test/key_before_campaign_test.dart`; `client/test/custom_providers_page_test.dart`.

### 6. New-campaign creation reads the defaults
- `AppServices.defaultPromptSettings` (`app_services.dart:85-86`) over
  `settingsRepository = LocalSettingsRepository(database)` (81-82).
- `lib/services/settings/default_prompt_settings_store.dart`: `load()` (16-19, throws when
  unreadable), `save()` (22-23), `forNewCampaign()` (28-34, raw JSON or null on error), `_read`
  falls back to the legacy key.
- `lib/services/campaigns/local_campaign_store.dart`: `_defaults` built from `settings`
  (34-35); `createCampaign` reads `forNewCampaign()` (94) and stores it as the new row's
  `prompt_settings` (104) — the whole object, model settings included. All creation flows
  (`CampaignCreationPage` from `_creationRoute`, main.dart:270-ish; card-based creation) go
  through `campaignStore` → this method.
- `main.dart:_storyProviderReady` (252-264) checks the defaults' provider with
  `modelRouter.readiness` before New campaign (key step #434/#449).
- Character generation/card repair/lorebook suggestion before a campaign exists use
  `forDefaults(ModelTask.characters)` (`character_generator.dart:41`, `card_repair.dart:238`,
  `lorebook_suggester.dart:41`), so the defaults' characters choice already matters pre-campaign.
- Tests: `client/test/campaign_settings_page_test.dart:119` "new local campaigns copy the saved
  default settings", 141, 161, 179.

### 7. Campaign settings UI and model pickers
- `lib/screens/campaign_settings_page.dart` — **edits the defaults for new campaigns** (21,
  155 "Default settings for new campaigns..."). Loads/saves through `DefaultPromptSettingsStore`
  (63-101; snack "Campaign settings saved. New campaigns will use them."). Right page:
  `CampaignModelFields(form, catalog: models, router: providers)` (224-225), Save, Preview,
  Reset. Opened from main.dart `_openCampaignSettings` (209-216), only via the home button shown
  **with Advanced features on** (main.dart:384-389).
- `lib/screens/widgets/campaign_model_dialog.dart` — the per-campaign **Model** dialog (#334):
  fills `CampaignSettingsForm` from `CampaignPromptSettings(modelSettings: current)` (42), pops
  `_form.settings.modelSettings` on Save (51-58, key `campaign-model-save`). Text "Applies from
  the next turn..." (75-76).
- `lib/screens/widgets/campaign_model_fields.dart` — shared fields (#324/#334/#446). With a
  router: `ProviderModelField`s for turns (`fieldKey: 'turns'`), outline (`sameAsLabel: 'Same as
  story turns'`), characters (`sameAsLabel: "Story turns' provider, default model"`), backup
  (`'No backup'`) (28-82). Without router: `ModelPickerField` (OpenRouter list) or a typed field.
  Then temperature, max tokens, reasoning switch. **No Advanced gating inside this widget**:
  the outline/characters pickers always show wherever it is used; gating comes from where the
  screens are reachable (Campaign settings page and Model button are advanced-only).
- `lib/services/settings/campaign_settings_form.dart` — `provider`, `taskProviders`,
  `taskModels`, `backupProvider`, `backupModel`, `reasoning`; `fill` and `settings` map to/from
  `CampaignModelSettings`; blank model = null.
- `lib/screens/widgets/provider_model_picker.dart` — `ProviderModelField` (20-200; provider
  dropdown via `router.providerOptions()`, null item labelled `sameAsLabel`, keys
  `<fieldKey>-provider`, `<fieldKey>-no-key`), `_CatalogModelField` (204-330; "Default: <name>"
  label, key `<fieldKey>-model-chosen`, "Choose model" `<fieldKey>-choose-model`),
  `ProviderModelDialog` (341+, "Use the default model").
- `lib/screens/widgets/model_picker.dart` — OpenRouter list picker (`ModelPickerField`).
- Tests: `campaign_settings_page_test.dart`, `campaign_settings_form_test.dart`,
  `provider_model_picker_test.dart`, `provider_model_choice_test.dart`, `model_picker_test.dart`,
  `reasoning_forms_test.dart`.

### 8. Play screen open flow, banners and notices
`lib/screens/conversation_page.dart`

- Constructor (45-130): `modelSettings` (service, null hides Model), `models`
  (OpenRouter catalog), `providers` (`ModelRouter?`, `services.directModels`), `keyStore`,
  `advancedFeatures` (default true). Built in main.dart:288-307 with
  `advancedFeatures: services.advancedFeatures.isOn`.
- `initState` (193-206) → `_start()` (268-271): `Future.wait([_checkConnection(),
  _controller.reload()])` then `_maybePlayOpening()` (275-279; opening only when
  `_connected != false`).
- `_checkConnection` (283-315): skipped when `!_direct || keyStore == null`; reads
  `_campaignProvider()` (319-329, via `modelSettings.load`), sets `_connected`, `_providerName`,
  `_providerUnknown`. Re-run after Providers (`_openProviders` 332-336), after a failed turn
  (`_recheckAfterFailure` 339+), and after Model changes.
- `_changeModel(service)` (434-467): load → `CampaignModelDialog` → `service.set` → snack
  "Model saved. Applies from the next turn." → recheck connection.
- Model action key `campaign-model` (551-555); in simple mode only Recap and More(NPCs, Reload)
  are shown (578-586), so **the Model button is advanced-only**.
- Layout (611-729): top `_CappedRows` holds `_SessionCostBar` (direct+advanced), `_OfflineNotice`
  (`!_direct`), place/scene/status lines (advanced), and **`_PacingPrompt`** (all modes, 666-670).
  Bottom `_CappedRows` holds status/progress, Cancel, then either `_ProviderKeyBanner`/
  `_ConnectBanner` (when `_connected == false`) or `_TurnErrorBanner`.
- Patterns: `_ConnectBanner` (997-1017, `MaterialBanner`, key `connect-openrouter`, action
  `connect-openrouter-providers`); `_ProviderKeyBanner` (1021-1064, key `connect-provider`,
  actions `connect-provider-page`, optional `connect-provider-choose` → `_changeModel`);
  `_OfflineNotice` (1114-1128, icon+text row, key `offline-notice`); `_TurnErrorBanner`
  (1150-1171, MaterialBanner with Retry/Dismiss); `_PacingPrompt` (1232-1269, icon + text +
  Dismiss with compact layout, keys `pacing-prompt`/`pacing-dismiss`).
- Tests: `client/test/play_connection_test.dart` (harness `open()` at ~31 with a fake
  `/providers` route; banners at 64-130, offline notice at 130), `pacing_prompt_test.dart`,
  `play_screen_layout_test.dart`, `conversation_page_test.dart`, `simple_mode_memory_test.dart`,
  `campaign_model_settings_test.dart` "screen" group.

### 9. Advanced features / simple mode gating (#430, #431, ADR-013)
- `lib/services/settings/advanced_features_store.dart`: `ChangeNotifier`, key
  `advanced_features`, device-only, not exported; `isOn`, `load()`, `set(on:)`.
- `docs/decisions/ADR-013-simple-mode.md`: one switch under Tools; "hiding, not removing" — the
  home passes `advancedFeatures` to each screen (item 4, line 56); test helper
  `withAdvancedFeatures()` in `client/test/support/advanced_features.dart`.
- Home (main.dart:368-400): Campaign settings and Providers buttons only in advanced; Providers
  also in Tools in both modes. Snapshots of `isOn` are passed at push time (`ProvidersPage.advanced`,
  `ConversationPage.advancedFeatures`, `CampaignCreationPage.advancedFeatures`).
- #449 plan (`thoughts/shared/plans/2026-12-11-issue-449-one-providers-page-plan.md` item 5):
  "Simple mode stays simple: no per-campaign picker; just the page and the one choice".

### 10. Device-level settings storage and bundle exclusions
- Settings live in the local database's settings store (`LocalDatabaseApi.getSetting/putSetting`;
  `SettingsRepository` in `lib/services/local_repositories.dart:13-52`).
- Device-only keys today: `advanced_features`, `story_text_size`
  (`story_text_size_store.dart:38`), theme (`theme_choice_store.dart`), per-campaign
  `director_mode:<campaignId>` (`director_mode_store.dart`, deleted in
  `lib/services/campaigns/campaign_deleter.dart:17-25` with history/pending keys).
- **Exported**: `docs/architecture/portable-bundle.md` line 37 and 65-70: `settings` holds
  `default_campaign_prompt_settings_v2` and `custom_inference_providers`. Export:
  `lib/services/portable/campaign_porter.dart:180-182`; import only when the device has none
  (405-410, doc line 212); `_defaultSettings` (442-450). "What is never exported" list at
  doc lines 72-82 (cache, history, keys, logs). A campaign's own `prompt_settings`
  (model settings included) travel with the campaign row (doc 154-166, 213).
- So "Use for stories" provider and the defaults' model choices are currently **exported**
  as part of the default campaign settings.

### 11. Offline mode detection
- `ProviderMode { offline, direct }` (`lib/services/provider_mode.dart`); debug builds (incl.
  `flutter test`) default offline unless `AZERPG_PROVIDER_MODE` is set.
- Offline: `campaignModelSettingsService == null`, `directModels == null`,
  `modelCatalog == null` (app_services.dart:198-237); `ConversationPage._direct` (183) false →
  `_OfflineNotice`, no connection check. New-campaign key step skipped (main.dart:232-233).

### 12. Tests and helpers
- `client/test/support/model_router.dart`: `testCatalog()` (19), `testRouter(keys, {httpClient,
  campaigns, defaults, customProviders})` (69-94).
- `client/test/support/fakes.dart`: `MemorySettingsRepository` (22), `FakeKeyStore` (82),
  `InMemorySecureKeyStore` (361), `FakeTurnProvider` (239), `seedLocalCampaign` (334).
- `client/test/support/memory_database.dart` (`MemoryDatabase`),
  `client/test/support/advanced_features.dart` (`withAdvancedFeatures`),
  `client/test/support/campaign_rows.dart` (`saveCampaignRows`).
- Relevant suites: `providers_page_test.dart`, `key_before_campaign_test.dart`,
  `campaign_settings_page_test.dart`, `campaign_model_settings_test.dart`,
  `play_connection_test.dart`, `pacing_prompt_test.dart`, `campaign_portability_test.dart`,
  `provider_model_choice_test.dart`, `rate_limits_test.dart`, `turn_events_test.dart`,
  `upgrade_fixtures_test.dart`, `app_services_test.dart`, `advanced_features_test.dart`,
  `paid_providers_test.dart`.

## Code References
- `client/lib/services/campaign_prompt_settings.dart:8,41,62-69,74-105,134-225` — keys, `defaultModel`, `ModelTask`, `ModelChoice`, `CampaignModelSettings`
- `client/lib/services/campaigns/campaign_model_settings_service.dart:36-109` — load/set, `campaign_model_changed`
- `client/lib/services/model_router.dart:304-342,351-385,403-443,485-499,536-578` — resolve, backup, per-provider default model, names, model lists
- `client/lib/services/paid_providers.dart:61,69-135` — paid defaults
- `client/lib/services/providers_controller.dart:86-89,137-222,270-280` — story provider / Use for stories
- `client/lib/screens/widgets/story_provider_widgets.dart:7-74` — badge and button
- `client/lib/screens/providers_page.dart:46-285` — page layout, `advanced` note
- `client/lib/services/settings/default_prompt_settings_store.dart:9-44` — defaults store
- `client/lib/services/campaigns/local_campaign_store.dart:34-35,94,104` — new campaigns copy defaults
- `client/lib/services/app_services.dart:81-98,177-199,231-237` — stores, router, offline nulls
- `client/lib/main.dart:164,209-264,288-307,368-400,549-583` — routes, Campaign settings, key step, play screen, home, Providers route
- `client/lib/screens/campaign_settings_page.dart:21-243` — defaults editor
- `client/lib/screens/widgets/campaign_model_dialog.dart:17-92` — per-campaign Model dialog
- `client/lib/screens/widgets/campaign_model_fields.dart:19-139` — shared pickers
- `client/lib/services/settings/campaign_settings_form.dart` — form ↔ settings
- `client/lib/screens/conversation_page.dart:183,268-336,434-467,517-608,611-729,997-1269` — open flow, Model, banners, notices
- `client/lib/services/settings/director_mode_store.dart` / `campaign_deleter.dart:17-25` — per-campaign device setting pattern
- `client/lib/services/portable/campaign_porter.dart:180-182,405-450` — defaults exported/imported
- `docs/architecture/portable-bundle.md:37,65-82,154-166,212-213`
- `docs/decisions/ADR-013-simple-mode.md`, `ADR-014-multiple-inference-providers.md`, `ADR-015-built-in-paid-providers.md`

## Architecture Documentation
- One object, `CampaignModelSettings`, describes model choices for both a campaign and the
  defaults; new campaigns snapshot the defaults at creation; afterwards they are independent.
- "Default" at the model level is always provider-relative (null model = provider's default).
  The provider itself is always concrete per campaign.
- Device settings are small stores over `LocalDatabaseApi` settings; per-campaign device
  settings use `<name>:<campaignId>` keys and are removed by `CampaignDeleter.changesFor`.
- The play screen's above-story rows (`_CappedRows`) host light notices (`_PacingPrompt`,
  `_OfflineNotice`); below-story rows host blocking `MaterialBanner`s (connect / turn error).
- Screens take nullable services; null hides the feature (offline mode, tests).

## Historical Context (from thoughts/)
- `thoughts/shared/plans/2026-12-11-issue-449-one-providers-page-plan.md` — Use for stories saves
  provider with null model into the defaults; "Use for stories and Campaign settings' Story turns
  provider are the same setting"; simple mode has no per-campaign picker.
- `thoughts/shared/plans/2026-12-11-issue-446-provider-model-choice-plan.md` — per-task choices,
  characters default to turns' provider with its default model.
- `thoughts/shared/plans/2026-12-11-issue-448-rate-limits-backup-plan.md` — backup provider.
- `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md` and plan — per-campaign Model dialog and `campaign_model_changed`.
- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`, `...-431-simple-play-screen-research.md` and plan — simple mode.
- `thoughts/shared/research/2026-12-12-issue-508-major-providers-research.md` and plan — paid providers and their default models.

## Related Research
- `thoughts/shared/research/2026-12-12-issue-508-major-providers-research.md`
- `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md`

## Open Questions
1. **Where default models are stored.** Today they live inside `default_campaign_prompt_settings_v2`,
   which is exported and imported (only when the device has none). Does #510 move the model part
   to a new device-only key (and strip it from export/import of the defaults), or exclude
   `model_settings` from the exported defaults? What happens to a device's existing defaults
   (migration of provider/model/tasks)?
2. **Meaning of "Default" (item 4).** New campaigns copy `model: null`, so most campaigns have a
   null model. Is "no notice" for any null-model campaign (even on another provider), or only when
   provider matches and the model is null? Should a null model compare equal to the default when
   the default names that provider's default model explicitly?
3. **Which "Campaign settings" gets "Make these my defaults"?** The home's Campaign settings page
   already *is* the defaults editor; the per-campaign editor is the play screen's Model dialog
   (advanced-only). Presumably the Model dialog, but unconfirmed.
4. **Which fields are compared/applied** by the notice and "Use my defaults": turns + outline +
   characters only, or also backup, temperature, max output tokens and reasoning? (Defaults
   carry all of them.)
5. **Characters "Same as story turns".** Current fallback for characters is "turns' provider,
   default model", not the turns' model. Does #510 change the label/semantics or keep it?
6. **Simple mode**: notice compares outline/characters when Advanced is off? (Simple-mode players
   have no Model button; "Use my defaults" would still change hidden task choices.)
7. **"Don't ask until the defaults change again"**: store a per-campaign device setting (like
   `director_mode:<id>`) holding a fingerprint of the defaults when dismissed, deleted by
   `CampaignDeleter`? And is "Keep" session-only?
8. **Notice model names offline of the network**: use bundled/suggested names and cached
   OpenRouter list only (avoid `modelsFor` live fetch on open)? Fallback to the raw ID?
9. **Relationship between the new Providers-page section and the Campaign settings page's model
   fields** (both would edit the same defaults) and whether `useForStories` should keep the
   chosen model when re-selecting the same provider; it currently also drops `reasoning`.
