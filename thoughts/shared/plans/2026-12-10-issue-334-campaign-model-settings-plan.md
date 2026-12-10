---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#334
branch: feat/issue-334-campaign-model-settings
base_commit: 8b4bdfa
research: thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md
status: ready
---

# Change the model of an existing campaign (#334) Implementation Plan

## Overview

A campaign copies the default campaign settings, model included, when it is created, and its
model can never change afterwards. This plan adds a **Model** button to the play screen's app
bar. It opens a dialog with the #324 model picker (prices, cost per turn, expensive flag), plus
temperature and maximum output tokens. Saving changes only that campaign's
`prompt_settings.model_settings`, from its next turn. The change is recorded in Turn events
(a new kept `campaign_model_changed` event), and every `turn_stream` event now names the model
the turn asked for, so a problem report shows which model wrote which turn.

All paths are relative to `client/` unless they start with `docs/`, `README.md` or `thoughts/`.

## Current State Analysis

- `prompt_settings` is a key in the campaign row's JSON payload (`campaigns` table). It is
  written once, in `LocalCampaignStore.createCampaign`
  (`lib/services/campaigns/local_campaign_store.dart:59-88`). Nothing updates it afterwards.
- Every direct turn re-reads the row (`DirectTurnProvider.stream` →
  `DeviceTurnEngine.loadCampaign` → `loadEngineCampaign` → `enginePromptSettings`,
  `lib/services/engine_campaign.dart:13-33,101-124`). A changed row therefore applies from the
  next turn with no cache to invalidate. Invalid values are normalised to null (default).
- Per-campaign play-screen settings follow one pattern: a small service over `LocalDatabaseApi`
  (`PlayStyleService`, `ContentLimitsService`) with `load`/`set` doing
  `{...campaign, key: value}`, built in `AppServices`, passed as a nullable `ConversationPage`
  parameter (null hides an `IconButton` in `AppBar.actions`), opening a private `AlertDialog`
  with Cancel/Save and "Applies from the next turn."
  (`lib/screens/conversation_page.dart:161-208,227-271,395-472`).
- #324 pieces: `ModelPickerField` (`lib/screens/widgets/model_picker.dart:19-163`),
  `CampaignSettingsForm` (`lib/services/settings/campaign_settings_form.dart`, model/temperature/
  tokens controllers, `fill`, `settings`, `validate`), and the model section layout in
  `CampaignSettingsPage` (`lib/screens/campaign_settings_page.dart:213-244`).
  `AppServices.modelCatalog` is null offline (`lib/services/app_services.dart:93-97`).
- Diagnostics: one `turn_stream` event per turn (`lib/services/turn_stream_client.dart:150-176`)
  with no model and no campaign ID. `TurnEventStore` keeps only `event == 'turn_stream'`
  (`lib/services/crash/turn_events.dart:11,40,52`). `TurnEventsPage` titles by
  `outcome · category` and subtitles `time · request_id`.
- Bundles carry the whole campaign row, so `prompt_settings` round-trips on Replace and Keep
  both. Merge keeps the device's campaign details by design
  (`docs/architecture/portable-bundle.md:140`). Snapshot restore does not touch `campaigns`.

## Desired End State

- In a direct build, the play screen shows a **Model** icon button (`Key('campaign-model')`),
  disabled while a turn runs. It opens a dialog titled "Model" with the model picker (or a typed
  field when no catalog is available), temperature and maximum output tokens, prefilled with the
  campaign's stored values (blank = default), plus "Applies from the next turn." Cancel closes;
  Save validates inline, writes only this campaign's `model_settings`, keeps every other
  `prompt_settings` key, and shows "Model saved. Applies from the next turn."
- The next turn (check decision and narration) uses the new model. Turns already saved are not
  changed.
- Turn events show a `campaign_model_changed` record for each real change (not for a Save that
  changes nothing), and every `turn_stream` record carries `model` (the model the turn asked for;
  null offline and for a replayed turn).
- Exporting a campaign after a change and importing it (Replace or Keep both) keeps the changed
  model; Merge keeps the device's settings (documented).
- `pwsh tools/check.ps1` passes, upgrade fixtures included. Docs reflect the change.

### Key Discoveries:
- `DeviceTurnEngine.decideCheck` (`lib/services/turns/device_turn_engine.dart:206`) and
  `prompt` (`:150`) each compute `effectiveModelSettings(campaign, defaults:)` and both already
  receive `trace`. Setting `trace.model` there avoids touching `direct_turn_provider.dart`, which
  the session-cost branch (ab46f6a) edits heavily.
- Session-cost only changes the export list at the top of `turn_stream_client.dart` and adds
  `TurnUsage` above `TurnTrace` in `turn_provider.dart`. Adding a field at the end of
  `TurnTrace` and one map entry in the `turn_stream` log is textually clear of those hunks.
- `client/test/client_diagnostics_test.dart:22,42` asserts no campaign ID reaches the log, so
  neither event may carry `campaign_id`.
- `CampaignPromptSettings.fromJson({})` equals the empty settings, so writing a full
  `prompt_settings` where none was stored changes nothing but the model fields.
- `ErrorText` (`lib/screens/widgets/messages.dart:15`) is the inline error widget the picker uses.

## What We're NOT Doing

- Not editing story tone, world rules, custom instructions or content boundaries from the play
  screen.
- Not storing the model on each turn row (`engineTurn`) and not changing the bundle format or
  database schema (`schemaVersion` stays 5).
- Not adding an overflow (`PopupMenuButton`) menu to the play screen or reorganising its icons.
- Not adding a control to the Resume list row.
- Not changing Merge import, snapshot restore, or the default Campaign settings page's behaviour
  (only a layout extraction, Phase 3).
- Not adding `campaign_id`, temperature or tokens to `turn_stream`.
- Not touching `direct_turn_provider.dart`, `conversation_controller.dart` or
  `test/support/fakes.dart` (both other branches edit them).

## Implementation Approach

Data first, diagnostics second, UI last, docs at the end. New code goes into new files; shared
files that #325 and session-cost also edit (`conversation_page.dart`, `main.dart`,
`turn_stream_client.dart`, `turn_provider.dart`) get small additive hunks only.

---

## Phase 1: Campaign model settings service and the `campaign_model_changed` event

### Overview
A service that reads and changes one campaign's model settings, logs the change, and a Turn
events store that keeps that event.

### Changes Required:

#### 1. New service
**File**: `lib/services/campaigns/campaign_model_settings_service.dart` (new)
**Changes**: Mirror `ContentLimitsService`.

```dart
class CampaignModelSettingsException implements Exception {
  const CampaignModelSettingsException(this.message);
  /// Safe to show the player.
  final String message;
  @override
  String toString() => message;
}

// campaignModelChangedEvent is declared in lib/services/crash/turn_events.dart
// (see item 2) and imported here.

/// Reads and changes the model settings of the campaigns on this device.
/// A change applies from the campaign's next turn; turns already played
/// are not changed.
class CampaignModelSettingsService {
  CampaignModelSettingsService(this._database,
      {DiagnosticLogger logger = const DiagnosticLogger()})
      : _logger = logger;

  /// [campaignId]'s stored model settings; null fields use the default.
  /// Values the engine would ignore (see enginePromptSettings) read as null.
  Future<CampaignModelSettings> load(String campaignId);

  /// Stores [settings] as [campaignId]'s model settings, keeping every
  /// other prompt setting. Returns false, writing and logging nothing, when
  /// they equal the stored ones. Throws CampaignModelSettingsException
  /// ('This campaign is not on this device.') when the row is missing.
  Future<bool> set(String campaignId, CampaignModelSettings settings);
}
```

- `load`: `CampaignPromptSettings.fromJson(enginePromptSettings(row?['prompt_settings'])).modelSettings`
  so the dialog shows what turns actually use (out-of-range stored values show blank).
- `set`: `row = database.get(...)`; null → throw. `stored = jsonMap(row['prompt_settings'])`.
  Compare old vs new via `toJson()` map equality (`mapEquals` from `package:flutter/foundation.dart`
  or a field-by-field compare; `CampaignModelSettings` has no `==`). If equal → `false`.
  Else `database.put('campaigns', id, {...row, 'prompt_settings': {...stored,
  'model_settings': settings.toJson()}})` — when nothing was stored, start from
  `const CampaignPromptSettings().toJson()` so the map is complete.
- After the write, log:
  `_logger.event(campaignModelChangedEvent, {'model': new.model ?? defaultModel,
  'previous_model': old.model ?? defaultModel, 'temperature': new.temperature ?? defaultTemperature,
  'max_output_tokens': new.maxOutputTokens ?? defaultMaxOutputTokens})`. No campaign ID.

#### 2. Keep the new event in Turn events
**File**: `lib/services/crash/turn_events.dart`
**Changes**: Replace the single kept name with a set, keep the old constant for callers/tests.

```dart
/// The event logged when a campaign's model settings change (#334).
const campaignModelChangedEvent = 'campaign_model_changed';

/// The diagnostic events kept: one per turn, however it ended, and each
/// change of a campaign's model.
const keptTurnEvents = {keptTurnEvent, campaignModelChangedEvent};
```
`load` and `record` test `keptTurnEvents.contains(...)`. Update the doc comments ("The latest
`turn_stream` and `campaign_model_changed` events"). The constant lives here, not in the
service, so `crash/` does not import `campaigns/`; the service imports `turn_events.dart`.

#### 3. Turn events screen
**File**: `lib/screens/turn_events_page.dart`
**Changes**: `_title(event)`: for `campaign_model_changed` return `'Model changed · ${event['model']}'`.
Subtitle: `request_id == null ? '${event['time']}' : '${event['time']} · ${event['request_id']}'`.
Intro text: "...a short record of your latest $maxTurnEvents turns and model changes on this
device: how each turn ended and which model it asked for, its request ID and timings, never your
keys, characters or story. Nothing is sent: copy them to share with a problem report."

#### 4. Build it once
**File**: `lib/services/app_services.dart`
**Changes**: After `contentLimitsService`:

```dart
/// Each campaign's model settings. Null in offline mode, whose turns use
/// no model, which hides the play screen's Model button.
late final CampaignModelSettingsService? campaignModelSettingsService =
    mode == ProviderMode.offline
        ? null
        : CampaignModelSettingsService(database,
            logger: DiagnosticLogger(sink: turnEvents.sink));
```

#### 5. Tests
**File**: `test/campaign_model_settings_test.dart` (new), group `CampaignModelSettingsService`:
- `load` on a row with no `prompt_settings` → all null; with stored values → those; with an
  out-of-range temperature → null.
- `set` writes `model_settings`, keeps `story_tone`/`world_rules` and other row keys
  (`play_style`, `content_limits`); creates a full `prompt_settings` when absent.
- `set` with equal settings returns false and logs nothing (capture records with a sink list).
- `set` logs one `campaign_model_changed` with `model`, `previous_model`, `temperature`,
  `max_output_tokens` (defaults resolved) and no campaign ID (assert the record JSON does not
  contain the campaign ID).
- `set` on a missing campaign throws `CampaignModelSettingsException`.
- After `set`, `loadEngineCampaign(...)` + `effectiveModelSettings` gives the new model (proves
  "from the next turn").
**File**: `test/turn_events_test.dart`: the store keeps a `campaign_model_changed` record and
still drops other names; the page shows "Model changed · <model>" and a subtitle without
"null".
**File**: `test/app_services_test.dart` (if it enumerates services): offline → null, direct →
non-null.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/campaign_model_settings_test.dart test/turn_events_test.dart test/client_diagnostics_test.dart` passes
- [x] `pwsh tools/check.ps1` passes (format, analyze, all tests, upgrade fixtures)

#### Manual Verification:
- [ ] None beyond automated for this phase (no UI entry point yet).

---

## Phase 2: Name the model on every `turn_stream` event

### Overview
`turn_stream` gains a `model` field: the model the turn's requests asked for.

### Changes Required:

#### 1. Trace field
**File**: `lib/services/turns/turn_provider.dart`
**Changes**: Append at the end of `TurnTrace` (after `checkDecisionUnreadable`):

```dart
  /// The model the turn's requests asked for, in direct mode. Null offline
  /// and for a turn replayed without a request.
  String? model;
```

#### 2. Set it where the effective settings are computed
**File**: `lib/services/turns/device_turn_engine.dart`
**Changes**: In `decideCheck` after `final settings = effectiveModelSettings(...)` (≈line 206)
and in `prompt` where `effectiveModelSettings(campaign, defaults: defaults)` is passed as
`model:` (≈line 150; hoist it to a local), add `trace.model = settings.model;`.

#### 3. Log it
**File**: `lib/services/turn_stream_client.dart`
**Changes**: In the `turn_stream` map, after `'provider_mode': mode.name,` add
`'model': trace.model,`. Update the `streamTurnEvents` doc comment to mention the model.

#### 4. Tests
- `test/device_turn_engine_test.dart` or `test/turn_providers_test.dart` (whichever already
  drives a direct turn with a capturing logger): the `turn_stream` record has `model` equal to
  the campaign's model; after changing the row's `model_settings`, the next turn's record has the
  new model (no client recreation). A campaign with no model → `openai/gpt-4o-mini`.
- `test/offline_turn_stream_test.dart`: offline record has `model: null`.
- `test/client_diagnostics_test.dart`: still passes (no campaign ID).

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/device_turn_engine_test.dart test/turn_providers_test.dart test/offline_turn_stream_test.dart test/client_diagnostics_test.dart` passes
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] None beyond automated for this phase.

---

## Phase 3: Model dialog on the play screen

### Overview
Extract the model section of Campaign settings into a shared widget, build the dialog on it,
and add the play-screen button.

### Changes Required:

#### 1. Shared model fields (DRY with #324)
**File**: `lib/screens/widgets/campaign_model_fields.dart` (new)
**Changes**: Move `campaign_settings_page.dart:213-244` (picker-or-typed field, temperature,
maximum output tokens, with their `SizedBox(height: 12)` spacing) into
`CampaignModelFields({required CampaignSettingsForm form, OpenRouterModelCatalog? catalog})`,
returning a `Column(crossAxisAlignment: start, mainAxisSize: min)`. Same labels, hints and
keys as today.
**File**: `lib/screens/campaign_settings_page.dart`
**Changes**: Replace those lines with `CampaignModelFields(form: _form, catalog: widget.models)`.
Behaviour unchanged; `test/campaign_settings_page_test.dart` and `test/model_picker_test.dart`
must pass untouched.

#### 2. The dialog
**File**: `lib/screens/widgets/campaign_model_dialog.dart` (new)

```dart
/// Changes one campaign's model, temperature and maximum output tokens
/// (#334). Pops the settings chosen, or null.
class CampaignModelDialog extends StatefulWidget {
  const CampaignModelDialog({required this.current, this.catalog, super.key});
  final CampaignModelSettings current;
  final OpenRouterModelCatalog? catalog;
}
```
- State owns a `CampaignSettingsForm`, `fill(CampaignPromptSettings(modelSettings: current))`,
  disposes it.
- `AlertDialog(title: Text('Model'), content: SingleChildScrollView(Column([
  CampaignModelFields(form: _form, catalog: widget.catalog), SizedBox(12),
  if (_error != null) ErrorText(_error!), const Text('Applies from the next turn. Turns already
  played keep the model that wrote them.')])))`.
- Actions: Cancel (`pop()`); Save (`Key('campaign-model-save')`): `_form.validate()` → set
  `_error` and stay open; else `pop(_form.settings.modelSettings)`.
- A model "Not in OpenRouter's current list" is a warning only, as in #324; Save is allowed.

#### 3. Play screen
**File**: `lib/screens/conversation_page.dart`
**Changes** (additive only):
- Constructor: `this.modelSettings, this.models,` after `this.contentLimits,`; fields:
  ```dart
  /// Changes the campaign's model. Null hides the button.
  final CampaignModelSettingsService? modelSettings;

  /// OpenRouter's model list for the model button. Null shows a typed field.
  final OpenRouterModelCatalog? models;
  ```
- Handler after `_changeContentLimits`, same shape:
  ```dart
  /// Lets the player change the campaign's model. It applies from the next
  /// turn, so nothing is reloaded.
  Future<void> _changeModel(CampaignModelSettingsService service) async {
    final CampaignModelSettings current;
    try { current = await service.load(widget.campaignId); } catch (_) { return; }
    if (!mounted) return;
    final chosen = await showDialog<CampaignModelSettings>(context: context,
        builder: (_) => CampaignModelDialog(current: current, catalog: widget.models));
    if (chosen == null || !mounted) return;
    try {
      if (await service.set(widget.campaignId, chosen) && mounted) {
        context.showMessage('Model saved. Applies from the next turn.');
      }
    } on CampaignModelSettingsException catch (error) {
      if (mounted) context.showMessage(error.message);
    }
  }
  ```
  (use `ScaffoldMessenger...showSnackBar` if `showMessage` is not imported here, matching the
  neighbouring handlers.)
- `actions`: after the content-limits button:
  ```dart
  if (widget.modelSettings case final modelSettings?)
    IconButton(
        key: const Key('campaign-model'),
        onPressed: controller.busy ? null : () => _changeModel(modelSettings),
        tooltip: 'Model',
        icon: const Icon(Icons.smart_toy_outlined)),
  ```
- No private dialog class is added to this file.

#### 4. Wiring
**File**: `lib/main.dart` (`_openConversation` and `_openResume`)
**Changes**: pass `modelSettings: services.campaignModelSettingsService, models: services.modelCatalog,`.
**File**: `lib/screens/resume_campaign_page.dart`
**Changes**: add the same two nullable fields/constructor params and forward them in the
`ConversationPage(...)` built at ≈line 330-341.

#### 5. Tests
**File**: `test/campaign_model_settings_test.dart`, group `screen` (one-word names for `--name`):
- "the play screen changes the model": `MemoryDatabase` + `saveCampaignRows`, a fake catalog
  (reuse the one in `test/model_picker_test.dart`, or move it to a test-local helper; do not edit
  `test/support/fakes.dart`), tap `campaign-model`, see "Applies from the next turn.", choose a
  model through "Choose model", Save; `service.load` returns it and the SnackBar shows.
- Typed-field fallback when `models` is null: enter text, Save, stored.
- Invalid temperature ("3") keeps the dialog open with the range message; nothing stored.
- Cancel stores nothing; Save without changes logs no event.
- No button without the service.
- `test/resume_campaign_page_test.dart`: the resume page forwards the service (button present
  on the opened play screen), if that file already checks forwarding of `contentLimits`.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/campaign_model_settings_test.dart test/campaign_settings_page_test.dart test/model_picker_test.dart test/conversation_page_test.dart test/resume_campaign_page_test.dart` passes
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] Windows direct build: open a campaign, the Model button opens the dialog with the
      campaign's current model, prices, cost per turn and expensive flag.
- [ ] Choose another model, Save, play a turn: Turn events shows "Model changed · <model>"
      above the turn, and the turn's record has the new `model`.
- [ ] The earlier turns' text and Turn events records are unchanged.
- [ ] The button is disabled while a turn streams; the app bar still fits on a phone-width
      window (icons may scroll/clip like today; no overflow error).
- [ ] Offline build: no Model button.

---

## Phase 4: Bundle round-trip check and docs

### Changes Required:

#### 1. Portability test
**File**: `test/campaign_portability_test.dart`
**Changes**: a test that changes a campaign's model with `CampaignModelSettingsService.set`,
exports, imports as Replace and as Keep both into a fresh `MemoryDatabase`, and checks
`prompt_settings.model_settings.model` (and temperature/tokens) on the imported row. A Merge
import leaves the device's `model_settings` as they were.

#### 2. Docs
- `README.md` feature list, under Campaign settings (after the cost-per-turn bullet): "A
  campaign's model, temperature and maximum output tokens can be changed from the play screen's
  **Model** button. The change applies from its next turn and is recorded in Turn events."
  Leave the Roadmap alone unless #334 is listed.
- `docs/operations/observability.md`: add `model` to the `turn_stream` table ("The model the
  turn asked for, in direct mode. Empty offline and for a replayed turn."); add a
  `## campaign_model_changed` section with its fields (`model`, `previous_model`,
  `temperature`, `max_output_tokens`, defaults resolved, no campaign ID); update "Turn events on
  the device" (both events kept); in Reviewing reports, `model_invalid_*`: "the turn's `model`
  field names it"; clarify the logging rule that model IDs from OpenRouter's list are
  identifiers, while text a model wrote is never logged.
- `docs/architecture/portable-bundle.md`: one sentence that a campaign's `prompt_settings`
  (its model settings included) travels with the campaign row and Merge keeps the device's.
- `docs/platform-support.md`: no change expected (no platform-specific behaviour); check only.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/campaign_portability_test.dart test/upgrade_fixtures_test.dart` passes
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] Export a campaign whose model was changed, import it on a second profile/device as Keep
      both: the copy's Model dialog shows the changed model.
- [ ] Docs read plainly and match the screen text.

---

## Testing Strategy

### Unit Tests:
- Service load/set/no-op/missing row/keeps other keys/logs event without campaign ID.
- TurnEventStore keeps both events, drops others.
- `turn_stream` carries `model` in direct mode, null offline, and picks up a change without
  recreating the client.

### Integration Tests:
- Widget tests driving the play-screen button through the dialog into storage.
- Bundle export/import round trip with a changed model (Replace, Keep both, Merge).

### Manual Testing Steps:
1. Direct build, campaign created with default model; play one turn.
2. Model button → choose an expensive model (flag shows) → Save.
3. Play a turn; open Turn events: change record and the new turn's `model`.
4. Restore an earlier snapshot: the model stays the changed one.
5. Export/import Keep both; the copy keeps the model.

Note: on Windows `flutter test --name "two words"` runs nothing; use one-word patterns such as
`--name screen`.

## Performance Considerations

One extra row read/write per Save; the turn path already re-reads the row. Turn events grow by
one record per change, within the existing 100-record cap.

## Migration Notes

None. `prompt_settings` is part of the campaign row's JSON; no schema or bundle format change.
Existing Turn events records stay readable. `upgrade_fixtures_test.dart` must keep passing.

## Decisions Made Autonomously

1. **Entry point ("the play screen's menu").** Question: the play screen has no menu, only
   app-bar icons; add an icon, add an overflow menu, or use the Resume list row? Choice: one more
   `IconButton` (`Key('campaign-model')`, tooltip "Model") in `AppBar.actions`, after Content
   limits, hidden when its service is null. Rationale: honours the issue's placement and the
   existing pattern; the change to `conversation_page.dart` is additive (two constructor
   fields, one handler, one action) in regions #325 and session-cost are not known to change;
   an overflow menu would rewrite the whole `actions` list and conflict. Revisit: if #325 or
   session-cost restructures the app bar, or the bar becomes too crowded on phones, move all
   per-campaign settings into an overflow menu in a separate issue.
2. **Dialog vs pushed page, and where it lives.** Choice: an `AlertDialog` in a new public file
   `lib/screens/widgets/campaign_model_dialog.dart`. Rationale: matches Play style/Content limits
   ("Applies from the next turn") and keeps `conversation_page.dart` edits minimal. Revisit: if
   the picker is cramped in a dialog on small phones, switch to a pushed page using the same
   `CampaignModelFields`.
3. **Scope of the dialog (research Q4).** Choice: model, temperature and maximum output tokens
   only. Rationale: the issue names only these; story/world text edits mid-campaign are a
   different feature. Revisit: if players ask to edit the other campaign settings in play.
4. **How to record the change in Turn events (research Q2).** Choice: both — a new
   `campaign_model_changed` event kept by `TurnEventStore` (store keeps a set of names), and a
   `model` field on every `turn_stream` event. Rationale: the issue asks to record the change
   and to show which model wrote which turn; the change event alone is ambiguous without a
   campaign ID and can be evicted by the 100-record cap, while a per-turn `model` answers
   directly. Revisit: if reviewers want Turn events limited to turns, drop the change event and
   keep only `turn_stream.model`.
5. **Where `turn_stream.model` is set.** Choice: `TurnTrace.model`, set in
   `DeviceTurnEngine.decideCheck` and `prompt` from `effectiveModelSettings`, logged in
   `turn_stream_client.dart`. Rationale: avoids `direct_turn_provider.dart`, which session-cost
   rewrites; edits elsewhere are one field and one map entry away from that branch's hunks.
   Revisit: if session-cost lands first and already exposes the model on the trace, reuse it.
6. **No campaign ID in either event.** Choice: omit it. Rationale: `client_diagnostics_test.dart`
   asserts no campaign ID reaches the log, and the observability rules forbid campaign data.
   Revisit: only with an explicit privacy decision to log a hashed campaign ID.
7. **Logged values.** Choice: effective values (null resolved to `openai/gpt-4o-mini`, 0.7,
   2048) in the change event; `turn_stream.model` is the model actually requested. Model IDs
   are treated as fixed identifiers from OpenRouter's list, still passed through `redact` and
   the 300-character cut. Rationale: a problem report should read without knowing the defaults.
   Revisit: if typed free-text model IDs (offline/fallback field) are judged to be "player
   text"; then log only catalog-listed IDs or `custom`.
8. **Store the model on the turn row (research Q3).** Choice: no. "Turns already played keep the
   model that wrote them" is met because saved turns are never re-generated and the turn's
   `turn_stream` record names its model. Rationale: avoids touching the turn save path and the
   bundle's turn shape. Revisit: if a later feature (e.g. per-turn cost history) needs the model
   on the turn itself.
9. **Offline builds (research Q5).** Choice: `AppServices.campaignModelSettingsService` is null
   offline, so the button is hidden; the dialog still falls back to a typed field when no
   catalog is given (shared `CampaignModelFields`). Rationale: offline turns use no model, and
   offline builds make no network requests. Revisit: if offline builds should edit the model of
   campaigns they will export to direct builds.
10. **Bundle Merge (research Q6).** Choice: keep current behaviour; Merge keeps the device's
    campaign details, model settings included; document it. Rationale: already documented
    behaviour for all campaign details (`portable-bundle.md:140`). Revisit: if players expect
    Merge to bring the other device's model.
11. **Overlap with session-cost `TurnUsage` (research Q7).** Choice: treat as independent;
    `TurnUsage` is an in-stream cost event for the play screen, `turn_stream.model` is the
    diagnostic record. No dependency either way; whichever lands second resolves small textual
    conflicts in `conversation_page.dart`/`turn_provider.dart`/`turn_stream_client.dart`.
    Revisit: if session-cost lands first and adds model data to `TurnTrace`, merge the two
    fields.
12. **Motz SOPs (research Q8).** Choice: the Motz .NET SOPs (Development_Best_Practices,
    UI-Standards, Installer SOP) do not govern this Flutter repo; only their general principles
    apply (DRY, explicit error handling, no secrets, no content in logs). Repo conventions
    (`CONTRIBUTING.md`, existing page text style) govern. Revisit: if Motz publishes a Flutter
    SOP.
13. **DRY with #324.** Choice: extract the model section of `CampaignSettingsPage` into
    `CampaignModelFields` and reuse `CampaignSettingsForm` (its unused story controllers are
    harmless) for controllers, `validate` and `settings`. Rationale: one layout and one
    validation for both screens. Revisit: if `CampaignSettingsForm` grows heavy, split a
    `ModelSettingsForm` out of it.
14. **Unchanged Save.** Choice: `set` returns false and neither writes nor logs when the
    settings equal the stored ones; no SnackBar then. Rationale: no misleading "changed" record.
    Revisit: never likely.
15. **Partial writes.** Choice: `set` replaces only `prompt_settings.model_settings`, keeping
    every other key; when nothing was stored it writes a full default `prompt_settings`.
    Rationale: preserves story text and any future keys. Revisit: none.
16. **Validation and unlisted models.** Choice: range errors show inline in the dialog (it stays
    open); a model not in OpenRouter's list is a warning only and can be saved, as in #324.
    Revisit: if unlisted models cause frequent `model_invalid_*` failures.
17. **No reload after Save; confirmation text.** Choice: no `_controller.reload()` (like Content
    limits); a SnackBar "Model saved. Applies from the next turn." Rationale: the next turn
    re-reads the row; nothing on screen depends on the model today. Revisit: if session-cost's
    bar should show the newly chosen model before the next turn.
18. **Snapshot restore.** Choice: restoring a snapshot keeps the current model (as with play
    style and content limits); no change. Rationale: snapshots hold no campaign row; the model
    is a player preference, not story state. Revisit: if players expect restore to bring back
    the model of that time.
19. **Docs.** Choice: README feature bullet, observability (`turn_stream.model`, new event
    section, Turn events retention text, logging-rule wording), one sentence in
    `portable-bundle.md`; `platform-support.md` unchanged. Revisit: if a reviewer wants a
    Roadmap entry.

## References

- Issue: mthous72/AzeRPG#334 (follow-up to #324)
- Research: `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md`
- Pattern to copy: `lib/services/campaigns/content_limits_service.dart`,
  `lib/screens/conversation_page.dart:187-208,252-259,435-472`, `test/content_limits_test.dart:390-430`
- #324 picker: `lib/screens/widgets/model_picker.dart`, `lib/services/settings/campaign_settings_form.dart`,
  `lib/screens/campaign_settings_page.dart:213-244`
- Diagnostics: `lib/services/turn_stream_client.dart:150-176`, `lib/services/crash/turn_events.dart`,
  `lib/screens/turn_events_page.dart`, `docs/operations/observability.md`
- Concurrent work: `feat/issue-325-campaign-opening`, `feat/session-cost-estimator` (ab46f6a)
