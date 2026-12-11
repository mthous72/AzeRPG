# Advanced Features Setting (Simple Mode Switch) Implementation Plan

Issue [#430](https://github.com/mthous72/AzeRPG/issues/430), the first ticket of epic
[#440](https://github.com/mthous72/AzeRPG/issues/440) (Simple mode: import your cards and play).
Research: `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`.
Paths are relative to `client/` unless they start with `docs/`, `thoughts/` or `tools/`.

## Overview

Add one global, device-level **Advanced features** setting, off by default, that later tickets
(#431–#436) read to hide features. This ticket delivers the setting's store, a toggle under
**Tools**, the plumbing that carries the value from the home screen to every screen the later
tickets change, a test helper that keeps today's tests on today's app, and ADR-013 "Simple mode".
It hides nothing yet: with the setting off or on, every screen looks and works as today, apart
from the new toggle itself.

## Current State Analysis

- No feature flag exists. Screens hide a feature when the service they are given is null, and
  `CampaignCreationPage` has two bool switches (`playStyles`, `contentLimits`,
  `screens/campaign_creation_page.dart:42-48`), both passed `true` from `main.dart:155-156`.
- `DirectorModeStore` (`services/settings/director_mode_store.dart:14-39`) is a per-campaign bool
  store with a tolerant read. `StoryTextSizeStore` (`services/settings/story_text_size_store.dart:28-61`)
  is the only global store and the only one held by `AppServices` (`services/app_services.dart:77-78`).
  Neither is listenable; pages read them in `initState`.
- `AzeRpgApp` builds `AppServices` once (`main.dart:110-118`) and its home is a **stateless**
  `CampaignsPage` (`main.dart:135-277`) that pushes every screen with `MaterialPageRoute` and hands
  each its services. Nothing on the home can load or react to a stored value today.
- `_ToolsMenu` (`main.dart:319-341`) is a `MenuAnchor` of `MenuItemButton`s from
  `(String, VoidCallback)` records; three navigation entries (`main.dart:267-271`).
- `material_ui` 1.13.0 (the app's Material import) has `CheckboxMenuButton`
  (`material_ui-1.13.0/lib/src/menu_anchor.dart:1422`, `value`, `onChanged`, `closeOnActivate`).
- The screens later tickets touch and how they are reached:
  - `CampaignsPage` → `CampaignCreationPage` (`main.dart:149-164`) → `CharacterSetupPage`
    (`campaign_creation_page.dart:79-86`);
  - `CampaignsPage` → `ConversationPage` (`main.dart:166-186`) → `CampaignCastPage`
    (`conversation_page.dart:309`) → `CharacterSetupPage` (`campaign_cast_page.dart:96-104, 113-122`);
  - `CampaignsPage` → `ResumeCampaignPage` (`main.dart:200-221`) → `ConversationPage`
    (`resume_campaign_page.dart:387-403`).
- Eight test sites build the home on an empty database (research §7). Six are widget tests
  (`main_menu_test.dart:38`, `standalone_smoke_test.dart:8,18`, `storybook_theme_test.dart:587,598`,
  `app_services_test.dart:79`, `crash_reports_test.dart:292-297`, `turn_events_test.dart:361-366`);
  two are integration tests (`integration_test/first_launch_test.dart:122`,
  `integration_test/relaunch_test.dart:41`). Every other widget test pumps its page directly.
- ADRs: `docs/decisions/ADR-NNN-kebab-title.md`; latest is ADR-012. Format: `# ADR-0NN: Title`,
  `## Status` / `## Context` / `## Decision` (numbered, bold lead-ins) / `## Consequences`, optional
  `## Follow-up work`. No ADR index; ADRs are linked inline from the docs.

## Desired End State

- `AdvancedFeaturesStore` (`lib/services/settings/advanced_features_store.dart`) is a
  `ChangeNotifier` held once on `AppServices.advancedFeatures`. It is off until set, saved under the
  settings key `advanced_features`, survives a restart, is not exported and is kept when a campaign
  is deleted.
- **Tools › Advanced features** is a checkbox menu item, shown in both states, that turns the
  setting on or off. The home rebuilds at once when it changes.
- `CampaignCreationPage`, `CharacterSetupPage`, `ConversationPage`, `CampaignCastPage` and
  `ResumeCampaignPage` each take `bool advancedFeatures = true`. The home passes the stored value;
  each page forwards it to the pages it opens. No page reads it yet.
- Today's home-screen widget tests run with Advanced on through a test helper and pass unchanged
  otherwise. New tests cover the store default, saving, restart, toggling and the plumbing.
- `docs/decisions/ADR-013-simple-mode.md` exists and is linked from `README.md`,
  `docs/platform-support.md` and `docs/product/mvp-scope.md`.
- `pwsh -NoProfile -File tools/check.ps1` passes.

### Key Discoveries:
- Global-store pattern and tolerant read: `services/settings/story_text_size_store.dart:32-60`.
- Bool semantics ("only exactly `true` is on"): `services/settings/director_mode_store.dart:24-34`.
- "A change made before the saved value loads wins": `screens/conversation_page.dart:155-173`.
- Store tests, including "a second store on the same database, as after a restart" and
  "does not travel in an exported campaign": `test/director_mode_test.dart:91-146`,
  `test/story_text_size_test.dart:52-77`.
- `MemoryDatabase.settings` is public and seedable (`test/support/memory_database.dart:10`).
- The home's `ClosedBooks` has a `Scaffold` (`theme/closed_books.dart:146`), so
  `context.showMessage` (`screens/widgets/messages.dart:7`) works there.
- Default model and cast limit referenced by ADR-013: `engine/src/models.dart:28`
  (`openai/gpt-4o-mini`), `engine/src/campaign_cast.dart:15` (`maxCampaignNpcs = 6`).

## What We're NOT Doing

- Hiding anything. #431 (play screen), #432 (creation from cards, narrative default), #433
  (import-only character step), #434 (key first), #435 (simple home and campaign list) and #436
  (cast during play) decide and implement what each screen hides with `advancedFeatures` false.
- Changing `playStyles: true, contentLimits: true` or `CampaignCreationPage`'s rules default
  (#432 changes the simple default to narrative).
- Changing the integration tests (`first_launch_test`, `relaunch_test`); they keep passing because
  nothing is hidden yet (see Decisions).
- Changing `CampaignSettingsPage`, `OpenRouterSettingsPage`, the provider mode (#438) or the
  memory pipeline (#437).
- Any visual restyling; the toggle is a stock menu item in the existing Tools menu.
- An ADR index file.

## Implementation Approach

A small listenable store on `AppServices`, loaded before the first frame in `startApp` and again
(idempotently) when the home mounts, so the home can rebuild on change with a `ListenableBuilder`.
Pushed screens receive a plain `bool` captured when they are pushed; the toggle is only reachable
from the home, so a pushed screen never sees the value change underneath it. The page parameter
defaults to `true` (today's app), so every existing page-level test is untouched.

Note on standards: the Motz SOPs (`M:\Software Development\Docs\SOP\`) describe .NET/WPF and
Python/Next.js apps. This repo is a Flutter/Dart app with its own conventions (repo docs, ADRs,
`tools/check.ps1`), which this plan follows. No SOP rule is contradicted; the SOPs simply do not
cover Dart/Flutter.

## Phase 1: The Store and the Tools Toggle

### Overview
Add `AdvancedFeaturesStore`, hold it on `AppServices`, load it at startup and on the home, and add
the Tools checkbox. Test the store and the toggle.

### Changes Required:

#### 1. The store
**File**: `lib/services/settings/advanced_features_store.dart` (new)

```dart
import 'package:flutter/foundation.dart';

import '../local_database.dart';

/// Whether this device shows the app's advanced features (#430, ADR-013).
///
/// Off, the app shows the simple path: import your cards and play. On, it is
/// the full app. It is one setting of this device, off until the player turns
/// it on, kept in the local database's settings so it survives a restart. It
/// is not part of any campaign: an exported bundle does not carry it, and
/// deleting a campaign keeps it.
///
/// It changes only what the screens show. Every turn saves the same memory
/// either way.
class AdvancedFeaturesStore extends ChangeNotifier {
  AdvancedFeaturesStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'advanced_features';

  bool _on = false;
  bool _setByPlayer = false;
  Future<void>? _loading;

  /// Whether advanced features are shown. Off until [load] finds them on.
  bool get isOn => _on;

  /// Reads the saved setting once; later calls return the same future. It
  /// never fails: anything unreadable, or not exactly `true`, is off. A
  /// [set] made before the read finishes wins over it.
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } catch (error) {
      debugPrint('advanced features setting unreadable: $error');
      stored = null;
    }
    if (_setByPlayer) return;
    final on = stored == true;
    if (on != _on) {
      _on = on;
      notifyListeners();
    }
  }

  /// Turns advanced features on or off and saves it. The new value applies
  /// at once, even when saving fails; the returned future reports the save.
  Future<void> set({required bool on}) {
    _setByPlayer = true;
    if (on != _on) {
      _on = on;
      notifyListeners();
    }
    return _database.putSetting(key, on);
  }
}
```

(The catch-all in `_read` is deliberate: `startApp` awaits it before the first frame and must not
fail on a bad row. Exact wording of docs may be polished during implementation.)

#### 2. `AppServices`
**File**: `lib/services/app_services.dart`
**Changes**: import the store; add beside `storyTextSize` (:77-78):

```dart
  /// Whether the advanced features are shown, one setting of this device
  /// (#430). The home listens to it.
  late final AdvancedFeaturesStore advancedFeatures =
      AdvancedFeaturesStore(database);
```

`close()` also calls `advancedFeatures.dispose()` (it is only listened to by the home, which is
unmounted before `_AzeRpgAppState.dispose` runs `close()`).

#### 3. Startup and the home
**File**: `lib/main.dart`
**Changes**:
- `startApp`: after building `services`, `await services.advancedFeatures.load();` before
  `runApp`, so a released build's first frame already has the saved value (no flash of the other
  home once #435 lands).
- `CampaignsPage` becomes a `StatefulWidget` (keep `final AppServices services;` on the widget;
  `app_services_test.dart:79` reads it). `initState` calls
  `unawaited(widget.services.advancedFeatures.load())` (a no-op after `startApp`'s load; it covers
  tests and `AzeRpgApp(localDatabase:)`). The navigation methods move into the state and use
  `widget.services`.
- `build` wraps today's `ClosedBooks(...)` in
  `ListenableBuilder(listenable: widget.services.advancedFeatures, builder: ...)`, reading
  `final advanced = widget.services.advancedFeatures.isOn;`.
- `_ToolsMenu` gets two more parameters, `required bool advanced` and
  `required ValueChanged<bool> onAdvancedChanged`, and after the navigation entries adds:

```dart
        CheckboxMenuButton(
          key: const Key('advanced-features'),
          value: advanced,
          onChanged: (on) => onAdvancedChanged(on ?? false),
          child: const Text('Advanced features'),
        ),
```

- The home's handler:

```dart
  void _setAdvancedFeatures(bool on) {
    widget.services.advancedFeatures.set(on: on).catchError((Object error) {
      if (mounted) {
        context.showMessage('Advanced features could not be saved. '
            'The change applies until AzeRPG closes.');
      }
    });
  }
```

  (Import `screens/widgets/messages.dart`. The menu closes on activation, the default.)
- Update `_ToolsMenu`'s class doc: "The support screens and the Advanced features switch, behind
  one quiet 'Tools' button."

#### 4. Tests
**File**: `test/advanced_features_test.dart` (new; header comment naming #430 and ADR-013)

Group `AdvancedFeaturesStore` (all on `MemoryDatabase`):
- is off when nothing is saved (`load()` then `isOn` false);
- set on is saved, and a second store on the same database loads on ("as after a restart"); set
  off loads off;
- uses one global key: `AdvancedFeaturesStore.key == 'advanced_features'` and
  `database.settings == {'advanced_features': true}` after `set(on: true)`;
- loads `'true'`, `1`, `{}`, `null` as off;
- a database whose `getSetting` throws (a small `MemoryDatabase` subclass) loads as off and
  `load()` completes normally;
- notifies on `set` when the value changes, not when it is the same; notifies on `load` only when
  the saved value is on;
- a `set` made before `load` finishes wins (seed `false`, start `load()` without awaiting,
  `await set(on: true)`, then await the load: still on);
- `load()` twice reads once (a counting `MemoryDatabase` subclass) — returns the same future;
- does not travel in an exported campaign (as `director_mode_test.dart:129-145`: export bytes do
  not contain `advanced_features`) and is kept when a campaign is deleted (apply
  `CampaignDeleter(database)` deletion of a saved campaign, setting still `true`);
- `AppServices` builds it once (`identical(services.advancedFeatures, services.advancedFeatures)`).

Group `Tools › Advanced features` (widget tests on `AzeRpgApp(localDatabase: database)`):
- a fresh install shows the item under Tools, unchecked
  (`tester.widget<CheckboxMenuButton>(find.byKey(const Key('advanced-features'))).value` false);
- tapping it turns the setting on: `database.settings['advanced_features'] == true`, the menu
  closes, reopening Tools shows it checked; tapping again turns it off and saves `false`;
- with the setting saved on, the item shows checked after the first pumps;
- it survives a restart: toggle on, replace the app with `SizedBox()`, pump a new
  `AzeRpgApp(localDatabase: database)` on the same database, the item is checked;
- a failed save (a `MemoryDatabase` subclass whose `putSetting` throws) shows the message and the
  item stays as chosen.

### Success Criteria:

#### Automated Verification:
- [x] `flutter analyze` and `dart format --output=none --set-exit-if-changed .` are clean (in `client/`)
- [x] `flutter test test/advanced_features_test.dart test/main_menu_test.dart test/app_services_test.dart` passes
- [x] Full gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] On Windows (`flutter run -d windows`), Tools shows the three entries plus an
      "Advanced features" checkbox, unchecked on a fresh data folder
- [ ] Ticking it, closing the app and starting it again keeps it ticked; unticking does the same
- [ ] The item is reachable by keyboard (Tab to Tools, Enter, arrows, Space) and a screen reader
      reads it as a checkbox named "Advanced features"
- [ ] The home looks exactly as before apart from the new menu item (storybook look unchanged)

**Implementation Note**: After this phase passes automated verification, pause for manual
confirmation before Phase 2.

---

## Phase 2: Carry the Setting to the Screens

### Overview
Add `bool advancedFeatures = true` to the five screens and forward it along every navigation
path, plus a test helper that runs today's home tests with Advanced on.

### Changes Required:

#### 1. Page parameters
Each field gets the same doc: "Whether the advanced features are shown (#430, ADR-013). The full
app by default. Simple mode passes false; the simple-mode tickets decide what it hides." No page
reads it for display yet.

| File | Change |
|---|---|
| `lib/screens/campaign_creation_page.dart` | add the field; pass `advancedFeatures: widget.advancedFeatures` to `CharacterSetupPage` (:81-86) |
| `lib/screens/character_setup_page.dart` | add the field |
| `lib/screens/conversation_page.dart` | add the field; pass it to `CampaignCastPage` (:309) |
| `lib/screens/campaign_cast_page.dart` | add the field; pass it to both `CharacterSetupPage`s (:96-104, :113-122) |
| `lib/screens/resume_campaign_page.dart` | add the field; pass it to `ConversationPage` (:388-403) |

#### 2. The home passes the stored value
**File**: `lib/main.dart`
**Changes**: `_openNewCampaign`, `_openConversation` and `_openResume` pass
`advancedFeatures: widget.services.advancedFeatures.isOn` (read inside the route builder).
`playStyles: true, contentLimits: true` stay as they are.

#### 3. Test helper and today's home tests
**File**: `test/support/advanced_features.dart` (new)

```dart
import 'package:azerpg_client/services/settings/advanced_features_store.dart';

import 'memory_database.dart';

/// [database], or a new one, with Advanced features on: the full app, as it
/// was before simple mode (#430). Pump once after building the app so the
/// home has read it.
MemoryDatabase withAdvancedFeatures([MemoryDatabase? database]) =>
    (database ?? MemoryDatabase())..settings[AdvancedFeaturesStore.key] = true;
```

Apply it (one-line changes) to the home tests that pin today's home:
- `test/main_menu_test.dart:38` → `AzeRpgApp(localDatabase: withAdvancedFeatures())`
  (`_pumpMenu` already `pumpAndSettle`s);
- `test/standalone_smoke_test.dart:8, :18`; the second test adds `await tester.pump();` after
  `pumpWidget` so the stored value is applied;
- `test/storybook_theme_test.dart:587, :598`;
- `test/crash_reports_test.dart:294` and `test/turn_events_test.dart:~363` →
  `database: withAdvancedFeatures()`.

`test/app_services_test.dart:79` (identity only) and the integration tests are left as they are.

#### 4. Plumbing tests
**File**: `test/advanced_features_test.dart` (group `carries the setting`)
- Off (fresh database): tap **New campaign** → `CampaignCreationPage.advancedFeatures` is false;
  back, tap **Resume campaign** → `ResumeCampaignPage.advancedFeatures` is false. Use offline
  `AppServices` with `InMemorySecureKeyStore`, as `crash_reports_test.dart:292-297`.
- On (`withAdvancedFeatures()`): the same two pages get true.
- Toggled at runtime: start off, tick Tools › Advanced features, tap **New campaign** → true (the
  home rebuilt and the route reads the new value).

Forwarding tests, each next to an existing test that already navigates there:
- `test/resume_campaign_page_test.dart`: `ResumeCampaignPage(advancedFeatures: false, ...)`, tap a
  campaign row → `ConversationPage.advancedFeatures` false.
- `test/campaign_cast_test.dart` (next to :540-551): `ConversationPage(advancedFeatures: false,
  cast: ...)`, tap **Campaign NPCs** → `CampaignCastPage.advancedFeatures` false; and
  `CampaignCastPage(advancedFeatures: false)` → **Add an NPC** › **Create a new NPC** →
  `CharacterSetupPage.advancedFeatures` false.
- `test/character_onboarding_test.dart` (next to :210-223): `CampaignCreationPage(advancedFeatures:
  false, ...)`, **Set up** → `CharacterSetupPage.advancedFeatures` false.

### Success Criteria:

#### Automated Verification:
- [x] `flutter analyze` clean, `dart format` clean
- [x] `flutter test test/advanced_features_test.dart test/resume_campaign_page_test.dart test/campaign_cast_test.dart test/character_onboarding_test.dart test/main_menu_test.dart test/standalone_smoke_test.dart test/storybook_theme_test.dart test/crash_reports_test.dart test/turn_events_test.dart` passes
- [x] Full gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] With Advanced off and on, New campaign, Resume campaign, a played turn, Campaign NPCs and
      character setup all look and work exactly as before

**Implementation Note**: After this phase passes automated verification, pause for manual
confirmation before Phase 3.

---

## Phase 3: ADR-013 and the Docs

### Overview
Record the simple-mode decision and link it.

### Changes Required:

#### 1. ADR-013
**File**: `docs/decisions/ADR-013-simple-mode.md` (new), in ADR-012's format.
- **Status**: Accepted (2026-12-11). Issue [#430]; epic [#440].
- **Context**: the app has grown outlines, director mode, journal, places, map, content limits,
  play styles, campaign settings, model settings and support screens. The pilot (#252) needs one
  short path. Nothing should be deleted, and players who want the full app keep it.
- **Decision** (numbered, bold lead-ins):
  1. **One switch.** A global device setting, **Advanced features**, under **Tools** on the home,
     shown in both states. Key `advanced_features`; `AdvancedFeaturesStore`, held by `AppServices`.
     Off by default for a new install **and** for an existing install that upgrades (no migration).
     Not part of any campaign: not exported, kept when a campaign is deleted.
  2. **The simple path.** Save an OpenRouter key, import your character card, optionally import NPC
     cards (none, one main NPC, or several, up to `maxCampaignNpcs`, 6), and play.
  3. **Simple-mode defaults.** Campaign type adventure; play style narrative (imported cards are not
     blocked by rules-mode stat checks; #432 changes the creation default); model
     `openai/gpt-4o-mini`; content limits: only the adults-only rule; prompt settings unchanged;
     the card's first greeting.
  4. **Hiding, not removing.** The home passes `advancedFeatures` to each screen, and screens hide
     what simple mode hides by that switch or by being given a null service, as they already do
     for offline mode. No code is deleted. Turning Advanced on brings back today's full app,
     including everything saved during simple-mode play.
  5. **Memory keeps running.** Each turn still saves the recap, journal, places, campaign facts,
     NPC state and continuity notes in the database while their screens are hidden (#437).
  6. **The look does not change.** The storybook theme, OpenBook screens and book art stay.
  7. **Not a permission or a provider mode.** It is a display choice, not a security boundary, and
     is independent of the offline/direct provider mode (#438).
- **Consequences**: two paths to keep working, so tests of the full app turn Advanced on with a
  test helper and simple-mode tests use the default; each simple-mode ticket owns its screen's
  hiding; players who upgrade see the simple app until they tick Advanced features (say so in the
  release notes); docs and the smoke checklists describe the simple path once #435 lands.
- **Follow-up work**: #431, #432, #433, #434, #435, #436, #437, #438; #439 after the pilot.

#### 2. Links
- `README.md`: a **Play** feature bullet before Director mode (:39): "**Simple mode** by default:
  import your cards and play. **Tools › Advanced features** brings back every other feature
  ([ADR-013](docs/decisions/ADR-013-simple-mode.md))." Also add "Advanced features" to the Tools
  sentence under **Operations** (:67) only if it reads naturally; otherwise leave it.
- `docs/platform-support.md`: a new `### Advanced features` section after `### Story text size`
  (:434-460), in that section's style: where the toggle is, off by default (also after an
  upgrade), key `advanced_features` and store path, survives a restart, not exported, kept on
  campaign delete, changes only what screens show, link to ADR-013. Add one step to the
  `## Offline smoke checklist` (:615): tick **Tools › Advanced features**, restart, it is still
  ticked.
- `docs/product/mvp-scope.md`: under **Included**, add "Simple mode by default, with every other
  feature behind Advanced features ([ADR-013](../decisions/ADR-013-simple-mode.md))".

### Success Criteria:

#### Automated Verification:
- [x] `docs/decisions/ADR-013-simple-mode.md` exists and the three links resolve
      (`grep -rn "ADR-013" README.md docs/`)
- [x] Full gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] ADR-013 reads clearly and matches the epic's defaults

---

## Testing Strategy

### Unit Tests:
- Store: default off, save, restart (second store), key, non-bool values, unreadable database,
  notifications, set-before-load race, idempotent load, not exported, kept on delete.

### Widget Tests:
- Tools item shown unchecked on a fresh install; toggling saves and rechecks; survives a restart;
  failed save message.
- The home passes the value to New campaign and Resume campaign, off, on and after toggling; each
  page forwards it one level down.
- Today's home tests run with Advanced on via `withAdvancedFeatures()`.

### Manual Testing Steps:
1. Fresh data folder on Windows: Tools shows "Advanced features" unchecked.
2. Tick it, quit, relaunch: still ticked. Untick, relaunch: unticked.
3. Play a campaign through New campaign and Resume campaign with it off and on: no difference yet.

## Performance Considerations

One settings read at startup (`startApp` awaits it before the first frame) and one bool write per
toggle. Negligible.

## Migration Notes

No schema change; the setting is a new row in the existing `settings` table. Upgrading installs
have no row, so they start off, like new installs. Rolling back to an older build ignores the row.

## Decisions Made Autonomously

1. **Question:** What does #430 itself hide when Advanced is off? (Research OQ1)
   **Choice:** Nothing except adding the toggle. The home passes `advancedFeatures` to the pages,
   but no page reads it and `playStyles`/`contentLimits` stay `true`.
   **Rationale:** The issue says the other tickets decide what each screen hides; the orchestrator
   asked for store + toggle + wiring only; acceptance says Advanced on is exactly today's app.
   **Revisit if:** the epic needs an interim simple state before #431–#436 merge.

2. **Question:** What shape carries the setting to screens? (Research OQ2)
   **Choice:** A listenable `AdvancedFeaturesStore` on `AppServices` for the home, and a plain
   `bool advancedFeatures = true` parameter on `CampaignCreationPage`, `CharacterSetupPage`,
   `ConversationPage`, `CampaignCastPage` and `ResumeCampaignPage`, forwarded along every
   navigation path. Default `true` means "today's app".
   **Rationale:** A bool composes with the existing "null service hides it" and
   `playStyles`/`contentLimits` switches, keeps every direct page test unchanged, and makes each
   later ticket a local change in one page. The store itself is not needed below the home because
   the toggle is only on the home.
   **Revisit if:** a later ticket puts the toggle (or anything that changes it) on a pushed screen;
   then pass the store (`ValueListenable<bool>`) instead of a bool.

3. **Question:** Should the home and open screens update live when toggled? (Research OQ3)
   **Choice:** The home rebuilds at once (`ListenableBuilder`); pushed screens get the value when
   pushed.
   **Rationale:** The toggle lives on the home, so no other screen is visible when it changes.
   **Revisit if:** the toggle moves off the home (same as decision 2).

4. **Question:** How do today's tests keep today's behavior? (Research OQ4)
   **Choice:** A helper `withAdvancedFeatures([MemoryDatabase?])` in
   `test/support/advanced_features.dart` that seeds `advanced_features = true`, applied to the home
   tests in `main_menu_test`, `standalone_smoke_test`, `storybook_theme_test`, `crash_reports_test`
   and `turn_events_test` now. `app_services_test` (identity only) and the integration tests
   (`first_launch_test`, `relaunch_test`) are not changed.
   **Rationale:** Seeding the real setting exercises the real load path with one-line changes, and
   pins "Advanced on = today's home" before #435 changes the off home. The integration tests still
   pass because nothing hides yet; `first_launch_test` is the fresh-install path, which #435/#434
   should assert in simple mode rather than force on.
   **Revisit if:** #435 changes the home; it updates the integration tests (seed with
   `database.putSetting(AdvancedFeaturesStore.key, true)` for the relaunch path, or assert the
   simple home on first launch).

5. **Question:** What toggle widget, and does the menu stay open? (Research OQ5)
   **Choice:** A `CheckboxMenuButton` labelled "Advanced features" (key `advanced-features`), last
   in the Tools menu, closing the menu on activation (default).
   **Rationale:** The issue asks for a toggle in the Tools menu; a checkbox item shows its state,
   is announced as a checkbox, needs no extra page, and closing lets the player see the home
   change. The explanation lives in the docs and ADR-013, not on the item.
   **Revisit if:** pilot players do not understand the item; then open a small page with a
   `DirectorModeSwitch`-style explained switch.

6. **Question:** Settings key name, and do upgrading installs start off? (Research OQ6)
   **Choice:** Key `advanced_features`. Both fresh installs and upgrades start off; no migration
   turns it on for players with existing campaigns.
   **Rationale:** Matches the `story_text_size` naming; the epic and orchestrator want simple mode
   to be the default for everyone. Nothing is lost: ticking the box restores the full app with all
   saved data.
   **Revisit if:** upgrading players are confused; consider a one-time "on if campaigns exist"
   migration or a release-note callout (the ADR asks for the callout).

7. **Question:** Where is ADR-013 linked from? (Research OQ7)
   **Choice:** `README.md` (a Play feature bullet), a new `### Advanced features` section in
   `docs/platform-support.md` (plus one offline-smoke step), and `docs/product/mvp-scope.md`
   (Included list). Not `user-journeys.md` or `roadmap.md`.
   **Rationale:** These are where features and their settings are already described; the journeys
   change with #435, which can update them when the simple home exists.
   **Revisit if:** #435 rewrites the journeys or the smoke checklists.

8. **Question:** ADR-013 records the narrative play-style default, but `CampaignCreationPage` with
   `playStyles: false` makes a rules campaign today. State it ahead of the code? (Research OQ8)
   **Choice:** Yes. ADR-013 records narrative as the simple-mode default and names #432 as the
   ticket that changes the creation default; #430 does not change creation.
   **Rationale:** The ADR records the epic's decision; the code change belongs to #432's scope.
   **Revisit if:** #432 chooses a different mechanism (for example a narrative default only when
   `advancedFeatures` is false); update the ADR's wording then.

9. **Question:** What happens if the setting cannot be read or saved?
   **Choice:** `load()` never throws: anything unreadable or not exactly `true` is off (with a
   `debugPrint`). A failed save keeps the new value for the session and shows a snack bar: "Advanced
   features could not be saved. The change applies until AzeRPG closes."
   **Rationale:** `startApp` awaits the load before the first frame and must not fail on a bad
   row; unlike story text size, this choice changes the whole app, so a silent failure that reverts
   on restart would confuse the player.
   **Revisit if:** crash reports show load failures in practice.

10. **Question:** When is the setting loaded?
    **Choice:** `startApp` awaits `advancedFeatures.load()` before `runApp`; `CampaignsPage`
    (now stateful) also calls the idempotent `load()` in `initState`.
    **Rationale:** No first-frame flash of the wrong home in released builds, and tests or callers
    that build `CampaignsPage` / `AzeRpgApp` directly still read the saved value after one pump.
    **Revisit if:** startup time becomes a concern (it is one settings read).

11. **Question:** Do the Motz .NET/WPF SOPs apply?
    **Choice:** Read the standards index; follow this repo's Flutter conventions and docs.
    **Rationale:** The SOPs cover .NET desktop and Python/Next.js apps; this is a Flutter/Dart app.
    No SOP rule is contradicted.
    **Revisit if:** a Flutter/Dart SOP is added to the standards index.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/430; epic: https://github.com/mthous72/AzeRPG/issues/440
- Research: `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- Store precedents: `client/lib/services/settings/story_text_size_store.dart`,
  `client/lib/services/settings/director_mode_store.dart`
- Home and Tools: `client/lib/main.dart:135-341`
- Store tests: `client/test/director_mode_test.dart:91-146`, `client/test/story_text_size_test.dart:52-77`
- ADR format: `docs/decisions/ADR-012-srd-character-sheets.md`
