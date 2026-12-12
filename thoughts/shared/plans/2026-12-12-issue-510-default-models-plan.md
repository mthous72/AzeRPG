---
date: 2026-12-12
issue: "#510 feat: default models, and a notice when a campaign's models differ from them"
branch: feat/issue-510-default-models
research: thoughts/shared/research/2026-12-12-issue-510-default-models-research.md
status: ready
---

# Default models, and a notice when a campaign's models differ (#510) Implementation Plan

## Overview

Make the existing default campaign settings' model choices (`CampaignPromptSettings.modelSettings`
under `default_campaign_prompt_settings_v2`) the one app-wide **default models**, edited on the
Providers page in a new **Default models** section. When a campaign opens in direct mode and its
effective story-turn (and, with Advanced on, outline/character-card) provider+model differ from
the defaults, the play screen shows a notice with **Use my defaults** / **Keep** / **Don't ask for
this campaign**. The per-campaign Model dialog gets **Make these my defaults**. The model part of
the defaults becomes a device setting: it is no longer exported, and is ignored on import.

All paths are relative to the worktree root; `client/lib/` = `lib/`, `client/test/` = `test/`.

## Current State Analysis

- One defaults object already exists: `DefaultPromptSettingsStore`
  (`lib/services/settings/default_prompt_settings_store.dart`) over
  `default_campaign_prompt_settings_v2`; its `modelSettings` (`CampaignModelSettings`,
  `lib/services/campaign_prompt_settings.dart:134-225`) carries turns provider+model, `tasks`
  (outline, characters), `backup`, temperature, max tokens, reasoning. New campaigns copy the whole
  object (`local_campaign_store.dart:94,104`) — "New campaigns start with the defaults" already holds.
- Two writers today: **Use for stories** (`providers_controller.dart:181-213`, provider only, model
  null; it silently drops `reasoning`) and the home **Campaign settings** page
  (`campaign_settings_page.dart`, advanced-only), which edits the same model settings through
  `CampaignModelFields` (turns/outline/characters/backup pickers + temperature/tokens/reasoning).
- Per-campaign editing: play screen **Model** button → `CampaignModelDialog`
  (`lib/screens/widgets/campaign_model_dialog.dart`), advanced-only; saved through
  `CampaignModelSettingsService.set` (logs `campaign_model_changed`, applies from the next turn
  because turns re-read the row).
- A null model means "that provider's default model", resolved inside the private
  `ModelRouter._client` (`model_router.dart:403-443`). There is no public, client-free way to ask
  "what is provider P's default model" or "what is model M's display name".
- The defaults are exported in bundles (`campaign_porter.dart:180-182`) and imported only when
  the device has none (`campaign_porter.dart:405-410`).
- Offline mode: `campaignModelSettingsService`, `directModels`, `modelCatalog` are null
  (`app_services.dart:198-237`); `ConversationPage._direct` is false.
- Per-campaign device settings pattern: `DirectorModeStore.key` = `director_mode:<id>`, removed by
  `CampaignDeleter.changesFor` (`campaign_deleter.dart:18-26`).

## Desired End State

1. Providers page (direct mode, not in the key step) shows **Default models**: a Story turns
   provider/model picker; with Advanced on, also Outline and Character cards pickers (with
   "Same as story turns" / "Story turns' provider, default model"). **Save default models** writes
   them into the defaults store. **Use for stories** sets the story-turns default (provider, model
   = provider default) and the section shows the change. The home Campaign settings page no longer
   has its own turns/outline/characters pickers (direct mode); it points to the Providers page and
   keeps backup, temperature, tokens and reasoning.
2. Opening a campaign in direct mode, when saved defaults exist, the defaults' story provider is
   ready, the campaign is not dismissed against the current defaults, and the effective choices
   differ, shows the notice above the story: "This campaign uses Claude Haiku 5.5 (OpenRouter).
   Your default is Grok 4.3 (xAI)." plus one line per differing outline/character choice (Advanced
   only). **Use my defaults** writes the defaults' turns provider+model and outline/characters
   choices to the campaign (from the next turn; logged as `campaign_model_changed`), keeps its
   backup/temperature/tokens/reasoning. **Keep** hides it until the play screen is opened again.
   **Don't ask for this campaign** stores a fingerprint of the current default models under
   `model_defaults_dismissed:<campaignId>`; the notice returns only when the defaults change.
3. Model dialog: **Make these my defaults** saves the dialog's turns/outline/characters choices as
   the default models (keeping the defaults' tone/rules/backup/temperature/tokens/reasoning).
4. Exported bundles' `settings.default_campaign_prompt_settings_v2` has no `model_settings`;
   importing any bundle (old or new) never writes `model_settings` into the device's defaults.
   Format version unchanged.
5. Offline mode: no notice, no Default models section, Campaign settings page unchanged.

Verify with `tools/check.ps1` (format, analyze, test) plus the manual steps below.

### Key Discoveries:
- `ModelRouter.resolve` (`model_router.dart:327-342`): characters with no own choice = turns'
  provider + *that provider's default model*; outline with no own choice = turns' choice. The
  comparison must use these same rules.
- `CampaignModelSettings.copyWith` cannot replace `model` (`campaign_prompt_settings.dart:194-208`);
  a new helper is needed.
- `ProviderModelField` (`provider_model_picker.dart:20-50`) needs `ValueNotifier<String?>` +
  `TextEditingController`s, which `CampaignSettingsForm` already provides — reuse it.
- Above-story light notices live in the top `_CappedRows` (`conversation_page.dart:~611-670`),
  pattern `_PacingPrompt` (`conversation_page.dart:1232-1269`, compact layout).
- `test/campaign_model_settings_test.dart` "screen" group opens `ConversationPage` in direct mode
  (`FakeTurnProvider` defaults to `ProviderMode.direct`, `test/support/fakes.dart:243`) with a
  `MemoryDatabase` — fits the notice widget tests.

## What We're NOT Doing

- No new settings key or store for defaults; no migration of existing defaults (they already hold
  the model choices).
- No backup/temperature/tokens/reasoning on the Providers page section, and the notice neither
  compares nor applies them.
- No change to the characters fallback semantics or its label (#446 behaviour kept).
- No change to new-campaign creation, the key step logic, or how turns resolve models.
- No live network model-list fetch to name models in the notice.
- No bundle format version bump; campaigns' own `prompt_settings` still travel with their rows.
- No GitHub/Linear posting, no backend.

## Implementation Approach

Data/logic first (pure, unit-tested), then the defaults editor on the Providers page, then the
play-screen notice and Make these my defaults. Each phase leaves the app working and is testable
on its own. Docs are updated in the phase that changes the behaviour they describe.

---

## Phase 1: Default-model core, device-only export, Use for stories fix

### Overview
Helpers to copy/compare model choices, a service that owns the notice logic, a public way to
resolve a provider's default model and a model's name, the dismissed-key cleanup, and the bundle
change.

### Changes Required:

#### 1. Model-choice helper
**File**: `lib/services/campaign_prompt_settings.dart`
**Changes**: add to `CampaignModelSettings`:

```dart
/// These settings with [other]'s model choices (#510): its story-turns
/// provider and model and its outline and character-card choices. This
/// one's backup, temperature, maximum output tokens and reasoning are kept.
CampaignModelSettings withModelsOf(CampaignModelSettings other) =>
    CampaignModelSettings(
      model: other.model,
      provider: other.provider,
      tasks: other.tasks,
      temperature: temperature,
      maxOutputTokens: maxOutputTokens,
      backup: backup,
      reasoning: reasoning,
    );

/// The model choices alone, as JSON with a stable key order: what "Don't ask
/// for this campaign" remembers (#510).
String get modelsFingerprint => jsonEncode({
      'provider': provider,
      'model': model,
      'tasks': {
        for (final task in ModelTask.separate)
          if (tasks[task] case final c?) task.name: c.toJson(),
      },
    });
```

#### 2. Store helper
**File**: `lib/services/settings/default_prompt_settings_store.dart`
**Changes**: `Future<CampaignModelSettings> saveModels(CampaignModelSettings models)` — loads the
current defaults (or `const CampaignPromptSettings()`), replaces `modelSettings` with
`current.modelSettings.withModelsOf(models)`, saves, returns the new model settings. Every
"set default models" path (Providers section, Make these my defaults) goes through it.

#### 3. Router: provider default model and model names, without clients or network
**File**: `lib/services/model_router.dart`
**Changes**:
- `Future<String?> defaultModelOf(String providerId)`: OpenRouter → `_openRouter.model`; paid →
  `paid.defaultModel`; custom → `custom.defaultModelId` when on device with models, else null;
  catalog → `provider.models.firstOrNull?.id`; unknown or unreadable → null. Refactor `_client` to
  use it for the model half (behaviour unchanged, errors still thrown by `_client`).
- `Future<String> modelNameOf(String providerId, String modelId)`: paid `SuggestedModel.name`;
  catalog `CatalogModel.name`; otherwise `modelId`. No live lists.

#### 4. Default models service (notice logic)
**File**: `lib/services/campaigns/default_models_service.dart` (new)
**Changes**:

```dart
/// One task whose choice differs from the default (#510), with labels such
/// as "Claude Haiku 5.5 (OpenRouter)".
class ModelDifference { final ModelTask task; final String campaign; final String defaults; }

class DefaultModelsCheck { final List<ModelDifference> differences; final String fingerprint; }

class DefaultModelsService {
  DefaultModelsService({required DefaultPromptSettingsStore defaults,
      required CampaignModelSettingsService campaigns, required ModelRouter router,
      required LocalDatabaseApi database, OpenRouterModelCatalog? openRouterModels});

  static String dismissedKey(String campaignId) => 'model_defaults_dismissed:$campaignId';

  /// Null (no notice) when: no defaults saved or unreadable; the defaults'
  /// story provider is not ready (router.readiness != ready); the campaign
  /// was dismissed against these defaults (stored fingerprint == current);
  /// or no compared task differs. Compared: turns; outline and characters
  /// only when [advanced]. Never throws.
  Future<DefaultModelsCheck?> check(String campaignId, {required bool advanced});

  /// Writes the defaults' model choices to the campaign through
  /// campaigns.set (from its next turn, logged). Returns campaigns.set's result.
  Future<bool> useDefaults(String campaignId);

  /// Remembers [check.fingerprint] for the campaign.
  Future<void> dontAsk(String campaignId, DefaultModelsCheck check);

  /// Saves [models]' choices as the default models (store.saveModels).
  Future<CampaignModelSettings> makeDefaults(CampaignModelSettings models);
}
```

Comparison rules (mirror `ModelRouter.resolve`):
- effective turns = `(provider, model ?? await router.defaultModelOf(provider))`;
- effective outline = `tasks[outline] ?? turns`, model resolved the same way;
- effective characters = `tasks[characters] ?? ModelChoice(provider: turns.provider)`, resolved;
- two effective choices are equal when providers are equal and resolved models are equal (an
  unresolvable default stays null, so same provider + both default = equal).
Labels: `"${modelName} (${await router.providerName(provider)})"`; model name from
`openRouterModels?.cached()` for OpenRouter (by id), else `router.modelNameOf`, else the id.

#### 5. App wiring
**File**: `lib/services/app_services.dart`
**Changes**: `late final DefaultModelsService? defaultModels` — null when
`campaignModelSettingsService == null` or `directModels == null` (offline); built from
`defaultPromptSettings`, `campaignModelSettingsService!`, `modelRouter`, `database`, `modelCatalog`.

#### 6. Campaign deletion
**File**: `lib/services/campaigns/campaign_deleter.dart`
**Changes**: add `DefaultModelsService.dismissedKey(campaignId)` to `deletedSettings`.

#### 7. Defaults' models are device-only in bundles
**File**: `lib/services/portable/campaign_porter.dart`
**Changes**: export `_defaultSettings()` with the `model_settings` key removed (comment: #510,
device setting). On import, when the device has no defaults, write the bundle's defaults with
`model_settings` removed (older bundles that carry it still import their tone/rules/instructions/
boundaries). `ImportResult.settingsImported` unchanged in meaning.

#### 8. Use for stories keeps reasoning
**File**: `lib/services/providers_controller.dart`
**Changes**: in `useForStories`, pass `reasoning: model.reasoning` (it was dropped). Behaviour
otherwise unchanged (provider differs → model null; same provider → no write, model kept).

#### 9. Docs
**File**: `docs/architecture/portable-bundle.md`
**Changes**: line ~37 example and the `settings` bullet (~65-70): the default campaign settings
are exported without `model_settings` (from #510; the default models are a device setting); import
ignores a `model_settings` in them; older bundles still import. Add `model_defaults_dismissed:*`
and the default models to "What is never exported". Update the verify bullet (~212).

### Success Criteria:

#### Automated Verification:
- [x] `test/campaign_model_settings_test.dart` (service group): `withModelsOf` keeps backup/
      temperature/tokens/reasoning and takes provider/model/tasks; `modelsFingerprint` ignores
      temperature/backup/reasoning and changes with tasks.
- [x] New unit tests for `DefaultModelsService` in `test/campaign_model_settings_test.dart`
      (new group `default models (#510)`, using `testRouter` from `test/support/model_router.dart`
      and `MemoryDatabase`): no defaults saved → null; same provider, campaign model null vs
      defaults naming that provider's default explicitly → null; campaign on OpenRouter default vs
      defaults on xAI → one turns difference with both labels; outline/characters differences
      only when `advanced: true`; defaults' provider without key → null; `dontAsk` suppresses
      until the default models change (and not when only temperature changes); `useDefaults`
      writes provider/model/tasks, keeps backup/temperature/reasoning, logs one
      `campaign_model_changed`; `makeDefaults` keeps the defaults' tone and backup.
- [x] `test/provider_model_choice_test.dart` (or the existing router test file): `defaultModelOf`
      for OpenRouter, paid, custom (with/without models, removed), catalog, unknown;
      `modelNameOf` for a paid suggested model and a catalog model, raw id otherwise.
- [x] `test/campaign_deleter_test.dart`: the dismissed key is deleted with the campaign.
- [x] `test/campaign_portability_test.dart`: export has defaults without `model_settings`; an
      old-style bundle with `model_settings` in its defaults imports onto an empty device and the
      saved defaults have no `model_settings` (load gives `const CampaignModelSettings()` models,
      tone kept); a campaign's own model settings still round-trip.
- [x] `test/providers_page_test.dart` "Use for stories (#449)": reasoning on in the defaults
      survives Use for stories.
- [x] `tools/check.ps1` passes (dart format, flutter analyze, flutter test).

#### Manual Verification:
- [ ] Export a campaign; the bundle's `default_campaign_prompt_settings_v2` has no
      `model_settings`.

**Implementation Note**: pause after automated verification for manual confirmation before Phase 2.

---

## Phase 2: Default models section on the Providers page; Campaign settings hands off

### Overview
The one editor for default models, and the Campaign settings page stops duplicating it.

### Changes Required:

#### 1. Shared task pickers
**File**: `lib/screens/widgets/campaign_model_fields.dart`
**Changes**: extract the turns/outline/characters `ProviderModelField`s from `_taskPickers` into a
public `ModelTaskPickers({form, router, catalog, showSeparateTasks = true})` (outline and
characters only when `showSeparateTasks`). `CampaignModelFields` gains `showTaskPickers = true`;
with a router and `false`, it renders only the backup picker + its note, then temperature, tokens,
reasoning. Labels, keys (`turns-*`, `outline-*`, `characters-*`) and `sameAsLabel`s unchanged.

#### 2. Controller
**File**: `lib/services/providers_controller.dart`
**Changes**:
- `CampaignModelSettings? _defaultModels` loaded in `load()` with the story provider; getter
  `defaultModels` (null until loaded or when unreadable).
- `Future<bool> saveDefaultModels(CampaignModelSettings models)`: `_defaults.saveModels(models)`,
  sets `_defaultModels` and `_storyProvider = result.provider`, `_storyError` on failure
  ("The default models could not be saved"), notifies.
- `useForStories` also updates `_defaultModels` to what it saved.

#### 3. Section widget
**File**: `lib/screens/widgets/default_models_section.dart` (new)
**Changes**: `DefaultModelsSection({controller, router, openRouterModels, advanced})`. Holds a
`CampaignSettingsForm` filled from `controller.defaultModels`; refills when the controller's
`defaultModels` instance changes (after Use for stories or Save). Shows heading **Default models**
(key `default-models`), the line "New campaigns start with these. A campaign that uses other
models says so when it opens.", `ModelTaskPickers(showSeparateTasks: advanced)`, and **Save default
models** (key `default-models-save`) → `form.validate()` then
`controller.saveDefaultModels(form.settings.modelSettings)`; snack "Default models saved. New
campaigns start with them."

#### 4. Providers page
**File**: `lib/screens/providers_page.dart`
**Changes**: new optional params `router` (`ModelRouter?`) and `openRouterModels`
(`OpenRouterModelCatalog?`). Right page, first item: `DefaultModelsSection` when
`router != null && controller.supportsStoryChoice && onContinue == null`. Update the
`providers-play-note` text (advanced): "Use for stories sets the story-turns default model.
Default models sets them all. A campaign keeps the models it was made with; its Model button
changes them, and it says when they differ from your defaults."
**File**: `lib/main.dart` (`_ProvidersRouteState.build`): pass `router: services.directModels`,
`openRouterModels: services.modelCatalog`.

#### 5. Campaign settings page
**File**: `lib/screens/campaign_settings_page.dart`
**Changes**: with `providers != null`, `CampaignModelFields(showTaskPickers: false)` and a line
(key `campaign-settings-models-elsewhere`): "Models for story turns, the outline and character
cards are set on the Providers page, under Default models." `_save` with `providers != null`
re-reads the stored defaults and saves
`form.settings` with `modelSettings: form.settings.modelSettings.withModelsOf(stored.modelSettings)`
so this page never overwrites the default models. Offline (no router): unchanged.

#### 6. Docs
**File**: `docs/platform-support.md`
**Changes**: in the Providers section (near "Paid providers (#508)" / the key-step paragraph),
describe **Default models** (turns; outline and character cards with Advanced; Save; Use for
stories sets the story-turns default; not shown in the key step or offline) and that home
Campaign settings keeps backup/temperature/tokens/reasoning and points to it. Update the
Campaign settings manual step (~887) if it refers to the model pickers.

### Success Criteria:

#### Automated Verification:
- [x] `test/providers_page_test.dart` new group `Default models (#510)` (harness gains a
      `testRouter` and `advanced` flag): section shows Story turns only in simple mode, plus
      Outline/Character cards when advanced; hidden without a router and in the key step;
      choosing a provider/model and Save writes `provider`/`model`/`tasks` to the defaults and
      keeps tone, backup, temperature, reasoning; the "Used for stories" badge follows the saved
      turns provider; Use for stories updates the section's turns provider.
- [x] `test/campaign_settings_page_test.dart`: with a router, no `turns-provider` field and the
      elsewhere line shows; save keeps default models changed meanwhile in the store; the
      existing "new local campaigns copy the saved default settings" tests still pass; tests that
      drove the turns/outline/characters pickers on this page are moved to the Providers page
      group or switched to the no-router path.
- [x] `test/key_before_campaign_test.dart`, `test/custom_providers_page_test.dart` still pass.
- [x] `tools/check.ps1` passes.

#### Manual Verification:
- [ ] Simple mode: Tools > Providers shows Default models with only Story turns; Save, restart the
      app, the choice is still there; New campaign plays on it.
- [ ] Advanced: outline and character pickers show; "Same as story turns" works.
- [ ] Use for stories on another card moves the Story turns picker to that provider.
- [ ] Home Campaign settings shows the pointer line and still saves tone/backup/temperature.

**Implementation Note**: pause after automated verification for manual confirmation before Phase 3.

---

## Phase 3: Play-screen notice and Make these my defaults

### Overview
The notice on opening a campaign, and promoting a campaign's models to the defaults.

### Changes Required:

#### 1. Play screen
**File**: `lib/screens/conversation_page.dart`
**Changes**:
- New param `defaultModels` (`DefaultModelsService?`), passed in `lib/main.dart`
  `_openConversation` as `services.defaultModels`.
- State: `DefaultModelsCheck? _defaultsCheck`, `bool _defaultsKept = false`.
- `_checkDefaults()`: returns when `!_direct`, service null or `_defaultsKept`; else
  `await service.check(campaignId, advanced: widget.advancedFeatures)` and set state. Called
  unawaited from `_start()` (does not delay the opening), after `_openProviders()` and after
  `_changeModel` saves.
- Top `_CappedRows`, after `_PacingPrompt`: `_DefaultModelsNotice` (key
  `model-defaults-notice`), styled like `_PacingPrompt` (icon `Icons.tune`, compact layout),
  text: first line "This campaign uses <campaign turns label>. Your default is <defaults turns
  label>." when turns differ; per other differing task "Outline: <c>; your default is <d>." /
  "Character cards: <c>; your default is <d>." Buttons: **Use my defaults**
  (`model-defaults-use`), **Keep** (`model-defaults-keep`), **Don't ask for this campaign**
  (`model-defaults-dont-ask`).
- Use my defaults: `service.useDefaults` → snack "This campaign now uses your default models from
  its next turn."; clear `_defaultsCheck`; `_checkConnection()` and, if it was not connected,
  `_maybePlayOpening()` (as `_changeModel` does). `CampaignModelSettingsException` → snack.
- Keep: `_defaultsKept = true`, clear. Don't ask: `service.dontAsk(...)`, clear (a failed write
  only hides it for this visit).
- Shown in both simple and advanced mode; never in offline mode.

#### 2. Model dialog: Make these my defaults
**File**: `lib/screens/widgets/campaign_model_dialog.dart`
**Changes**: optional `onMakeDefaults` (`Future<void> Function(CampaignModelSettings)?`); when
given, a `TextButton` **Make these my defaults** (key `campaign-model-make-defaults`) in the
actions: validates the form, calls it with `_form.settings.modelSettings`, shows "These models are
now your defaults. New campaigns start with them." (or "The default models could not be saved.")
and leaves the dialog open. `ConversationPage._changeModel` passes it when `defaultModels != null`
(via `service.makeDefaults`); after the dialog closes the notice is re-checked.

#### 3. Docs
**File**: `docs/platform-support.md`
**Changes**: describe the notice (when it shows, the three actions, Keep is per visit, Don't ask
lasts until the default models change, offline shows none, simple mode compares story turns only)
and Make these my defaults in the Model dialog.

### Success Criteria:

#### Automated Verification:
- [x] `test/campaign_model_settings_test.dart` "screen" group (harness gains `defaults`,
      `router: testRouter(...)` with keys, `advanced`): notice shows with both labels when the
      campaign is on OpenRouter default and the defaults on a paid provider with a key; no notice
      when equal, when the campaign's model is null on the defaults' provider, when no defaults
      are saved, or without the service; Use my defaults stores the defaults' choices, keeps
      temperature, shows the snack, hides the notice and logs one `campaign_model_changed`;
      Keep hides it and it returns on reopening; Don't ask hides it across reopening until the
      default models change; simple mode ignores an outline-only difference, advanced shows it;
      Make these my defaults writes the dialog's choices to the defaults store and keeps their
      tone.
- [x] `test/play_connection_test.dart`: offline (`FakeTurnProvider(mode: ProviderMode.offline)`)
      shows `offline-notice` and no `model-defaults-notice`.
- [x] `test/play_screen_layout_test.dart`, `test/pacing_prompt_test.dart`,
      `test/simple_mode_memory_test.dart` still pass (notice absent without the service).
- [x] `tools/check.ps1` passes.

#### Manual Verification:
- [ ] Set defaults to xAI (Grok) on Providers, open an older OpenRouter campaign: the notice names
      both; Use my defaults; the next turn is narrated by xAI; earlier turns unchanged.
- [ ] Keep: notice gone; back out and reopen: it is back. Don't ask: gone across reopen and
      restart; change the default model: it returns.
- [ ] Model dialog > Make these my defaults: Providers page shows those models; a new campaign
      starts with them.
- [ ] Narrow/phone width: notice buttons wrap and the story stays readable.

---

## Testing Strategy

### Unit Tests:
- `withModelsOf`, `modelsFingerprint`; router `defaultModelOf`/`modelNameOf`; the service's
  comparison rules (null model vs explicit default; characters fallback = turns provider default;
  outline fallback = turns choice; unresolvable custom default), readiness gate, fingerprint
  dismissal, use/make defaults merging; porter export/import stripping; deleter key.

### Integration / widget Tests:
- Providers page section, Campaign settings hand-off, play-screen notice and actions, Model dialog
  button, offline absence (files listed per phase; no new test files — the new groups go in the
  existing files named above).

### Manual Testing Steps:
1. Fresh profile: save an OpenRouter key, set Default models to a paid provider with a key, create
   a campaign → it uses that provider.
2. Older campaign on OpenRouter → notice → Use my defaults → next turn uses the default.
3. Keep / Don't ask / change defaults → notice behaviour as above.
4. Offline build (`-ProviderMode offline`): no notice, no Default models section.
5. Export/import a campaign between profiles: defaults' models do not travel; campaign's own do.

## Performance Considerations

`check` runs once per play-screen open (and after Providers/Model): a settings read, a campaign
row read, readiness (key store read) and catalog/cache lookups. No network. Runs unawaited so the
opening is not delayed.

## Migration Notes

- No data migration: existing defaults already hold model choices; existing campaigns keep theirs.
- Bundles: format version unchanged. Older apps importing a new bundle get defaults without
  `model_settings` (they read `const CampaignModelSettings()`, i.e. OpenRouter default) — same as
  a device that never saved models. New apps importing older bundles drop `model_settings` from
  the imported defaults.
- Rollback: reverting leaves at most an unused `model_defaults_dismissed:*` setting per campaign.

## Decisions Made Autonomously

1. **Where default models are stored (research Q1).** Choice: keep them in the existing
   `default_campaign_prompt_settings_v2` `modelSettings`; no new key, no migration. Make them
   device-only by exporting the defaults without `model_settings` and ignoring `model_settings`
   in imported defaults. Rationale: one source of truth that new-campaign creation, the router's
   `forDefaults` and Use for stories already read; the issue says defaults are device settings and
   not exported. Revisit if: the player wants their tone/rules defaults to stay bundled but also
   wants temperature/tokens/backup to travel (they are dropped along with the models), or if
   older-app compatibility of the bundle defaults matters more than expected.
2. **Meaning of "Default" / null model (Q2, issue item 4).** Choice: compare the *effective*
   provider+model: a null model resolves to its provider's default model
   (`ModelRouter.defaultModelOf`). A campaign whose model is "Default" on the same provider as the
   defaults (and same resolved model) shows no notice; a "Default" model on a *different* provider
   does show the notice. Rationale: nearly every campaign has a null model, so "no notice for any
   null model" would hide the notice exactly in the case the feature exists for (a campaign stuck
   on an old provider). Revisit if: the player reads item 4 literally and wants Default-model
   campaigns to silently follow the defaults' provider (that would be a change to turn resolution,
   not just the notice).
3. **Which "Campaign settings" gets Make these my defaults (Q3).** Choice: the per-campaign Model
   dialog on the play screen (advanced-only). Rationale: the home Campaign settings page already
   edits the defaults, so the button only makes sense on a campaign's own settings. Revisit if:
   simple-mode players need it (they would need a play-screen entry outside the Model button).
4. **Which fields the notice compares and Use my defaults applies (Q4).** Choice: models only —
   story turns provider+model, outline and character-card choices. Backup, temperature, max output
   tokens and reasoning are neither compared nor changed by Use my defaults; Make these my
   defaults likewise copies only the three choices and keeps the defaults' backup/temperature/
   tokens/reasoning. Rationale: the issue and the user talk about models; those other values are
   play preferences that do not go stale when a key runs out. Revisit if: players expect the
   backup provider to follow the defaults (it is the next most provider-dependent value).
5. **Characters "Same as story turns" semantics (Q5).** Choice: keep #446 behaviour and label
   ("Story turns' provider, default model"); the comparison uses the same fallback as
   `ModelRouter.resolve`. Rationale: changing it would change existing campaigns' turns. Revisit
   if: the player finds the label confusing next to the issue's wording "Same as story turns".
6. **Simple mode (Q6).** Choice: the notice compares story turns only when Advanced is off, and
   outline/characters too when on; Use my defaults applies all three choices in both modes.
   Rationale: simple-mode players cannot see outline/character choices, so a notice about them
   would be noise, while applying them keeps hidden choices consistent with the defaults. Revisit
   if: a simple-mode player is surprised that hidden task choices changed.
7. **Don't ask storage and Keep scope (Q7, issue agent note).** Choice: a device setting
   `model_defaults_dismissed:<campaignId>` holding the default models' fingerprint (provider,
   model, tasks only) when dismissed, deleted by `CampaignDeleter`, never exported. Keep hides the
   notice until the play screen is opened again. Rationale: the defaults are device settings, so
   the dismissal belongs to the device too; a fingerprint makes "until the defaults change" exact
   and ignores temperature/backup edits. Revisit if: dismissals should also reset when the
   campaign's own models change.
8. **Model names in the notice (Q8).** Choice: no network; OpenRouter names from the cached
   OpenRouter list, paid providers from `SuggestedModel.name`, catalog from `CatalogModel.name`,
   otherwise the raw model ID; provider names from `ModelRouter.providerName`. Format
   "<model> (<provider>)". Rationale: opening a campaign must not wait on or spend a request.
   Revisit if: raw IDs (custom/live-list models) read badly.
9. **One editor for default models (Q9).** Choice: the Providers page Default models section is
   the only editor of the default turns/outline/characters choices in direct mode; the home
   Campaign settings page drops those three pickers (keeps backup, temperature, tokens, reasoning)
   and points to the Providers page, and its Save merges so it never overwrites the default
   models. Offline mode keeps the old typed OpenRouter model field on Campaign settings (no router,
   no section). Rationale: the user asked for one source of truth reachable from Providers.
   Revisit if: advanced players want backup on the Providers page too.
10. **Use for stories details (Q9).** Choice: unchanged semantics (switching provider sets model
    to that provider's default; re-selecting the same provider keeps the model) but it now keeps
    `reasoning`, and the Default models section reflects it. Rationale: fixes a silent loss found
    in research; Use for stories is the one-tap story-turns default the issue keeps. Revisit if:
    the player expects Use for stories to clear outline/character choices.
11. **When the notice shows at all.** Choice: only in direct mode, only when defaults have been
    saved (store returns non-null), and only when the defaults' story provider is ready (key saved
    or none needed). Rationale: a device that never chose defaults would otherwise nag every
    non-OpenRouter campaign, and offering to switch to a provider with no key would just trade one
    blocked campaign for another. Revisit if: players want the notice even when the default
    provider lacks a key (it could then link to Providers).
12. **Placement and timing of the notice.** Choice: above the story in the top `_CappedRows`,
    styled like `_PacingPrompt`, checked unawaited on open and re-checked after Providers and
    Model changes; shown together with any connect banner. Rationale: a light, non-blocking notice
    that suits the existing layout; the connect banner case is exactly where "Use my defaults"
    helps. Revisit if: it competes for space on phones with the pacing prompt.
13. **Default models section placement.** Choice: first item on the Providers page's right page,
    hidden in the key step (Connect a provider) and when there is no router (offline/tests).
    Explicit **Save default models** button rather than save-on-change. Rationale: the key step
    should stay a single task; explicit save matches Campaign settings and the Model dialog.
    Revisit if: players miss saving, or want it in the key step.
14. **Bundle compatibility.** Choice: no format version bump; record in portable-bundle.md that
    the exported defaults omit `model_settings` from #510 and that imported ones are stripped.
    Rationale: older apps ignore missing fields; older bundles still import. Revisit if: an older
    app version must preserve exported default models.
15. **Test placement.** Choice: new groups in existing files (`campaign_model_settings_test.dart`,
    `providers_page_test.dart`, `campaign_settings_page_test.dart`, `campaign_portability_test.dart`,
    `campaign_deleter_test.dart`, `play_connection_test.dart`, `provider_model_choice_test.dart`);
    no new test files. Rationale: orchestrator guidance; harnesses there already fit. Revisit if:
    `campaign_model_settings_test.dart` grows unwieldy (split into `default_models_test.dart`).
16. **Motz SOPs.** Choice: the network-share SOPs (.NET/WPF) were not applied; this is the
    Flutter AzeRPG repo, which follows its own ADRs and docs. Revisit if: the implementer is
    required to read them anyway before code changes.

## References

- Issue: mthous72/AzeRPG#510
- Research: `thoughts/shared/research/2026-12-12-issue-510-default-models-research.md`
- Related plans: `thoughts/shared/plans/2026-12-11-issue-449-one-providers-page-plan.md`,
  `2026-12-11-issue-446-provider-model-choice-plan.md`, `2026-12-11-issue-448-rate-limits-backup-plan.md`,
  `2026-12-12-issue-508-major-providers-plan.md`
- Patterns: `lib/services/settings/director_mode_store.dart` (per-campaign device key),
  `lib/screens/conversation_page.dart:1232` (`_PacingPrompt`),
  `lib/services/model_router.dart:327-342` (resolve rules)
