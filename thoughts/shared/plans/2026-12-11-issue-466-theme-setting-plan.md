# Theme Setting (Storybook / Candlelight / Follow System) Implementation Plan

Issue [#466](https://github.com/mthous72/AzeRPG/issues/466).
Research: `thoughts/shared/research/2026-12-11-issue-466-theme-setting-research.md`.
Paths are relative to `client/` unless they start with `docs/`, `thoughts/` or `tools/`.

## Overview

Add one device-level **Theme** setting with three choices: **Follow system** (the default and
today's behaviour), **Storybook** (always light) and **Candlelight** (always dark). The choice
applies at once, survives a restart, is shared by every campaign and is not carried by exported
campaign bundles. Both `MaterialApp`s get a `themeMode`; the main app rebuilds when the choice
changes. The control is a **Theme** submenu under **Tools** on the home, in both simple and
advanced mode.

## Current State Analysis

- Two `MaterialApp`s in `lib/main.dart`: `StartupErrorApp` (`:79-99`) and `_AzeRpgAppState.build`
  (`:132-144`). Both pass `theme: storybookTheme()` and `darkTheme: candlelightTheme()` and leave
  `themeMode` unset (`ThemeMode.system`). Nothing else in `lib/` builds a `MaterialApp`, overrides
  `Theme`, or reads `MediaQuery.platformBrightness`. Every light/dark reader goes through the
  resolved theme (`theme/closed_books.dart:141`, `theme/open_book.dart:332`,
  `screens/widgets/map_view.dart:412`), so setting `themeMode` reaches all of them.
- `AdvancedFeaturesStore` (`services/settings/advanced_features_store.dart`) is the model for a
  device setting that changes what is on screen: a `ChangeNotifier`, a cached `load()` that never
  throws, a `set()` that applies at once and returns the save future, a `set()`-before-load-wins
  guard, and a disposed guard. It is a `late final` on `AppServices` (`services/app_services.dart:89-90`),
  disposed in `close()` (`:280-283`), awaited in `startApp()` before the first frame
  (`main.dart:53-54`), and loaded again (same future) in `_CampaignsPageState.initState`
  (`main.dart:160-165`) for apps built on a database in tests.
- The home (`_CampaignsPageState.build`, `main.dart:326-330`) rebuilds through a
  `ListenableBuilder` on `services.advancedFeatures`. `_ToolsMenu` (`main.dart:443-478`) is a
  `MenuAnchor` with one `MenuItemButton` per entry and the **Advanced features**
  `CheckboxMenuButton` last. `_setAdvancedFeatures` (`main.dart:167-175`) reports a failed save
  with a snack bar via `context.showMessage`.
- `StartupErrorApp` runs only when `LocalDatabase.open()` throws (`main.dart:39-48`). The settings
  table lives in that same database, so the saved choice cannot be read there.
- There is no device Settings screen. The only home-level device setting is the Tools checkbox.
- `material_ui` 1.13.0 has `SubmenuButton` (`menu_anchor.dart:1830`) and
  `RadioMenuButton<T>({value, groupValue, onChanged, closeOnActivate = true, child})`
  (`menu_anchor.dart:1624-1645`), not deprecated. No radio controls are used in `lib/` yet.
- Tests: `test/storybook_theme_test.dart:573-631` (group `apps`) asserts both apps light by day
  and dark in system dark mode, with `app.themeMode == ThemeMode.system`.
  `test/main_menu_test.dart:38-42,321-339` lists the simple Tools labels and asserts their order
  with "the switch last". `test/advanced_features_test.dart` holds the store and Tools-menu test
  patterns, with private fake databases (`_UnreadableDatabase`, `_FullDatabase`, `_SlowDatabase`,
  `_CountingDatabase`, `:22-56`).
- `docs/design/storybook-theme.md:3` says "There is no in-app theme setting."

## Desired End State

- `ThemeChoiceStore` (`lib/services/settings/theme_choice_store.dart`) is a `ChangeNotifier`
  holding a `ThemeMode`, `ThemeMode.system` until set, saved under the settings key `theme_mode`
  as `ThemeMode.name` (`'system'`, `'light'`, `'dark'`). Anything else reads as system. It is held
  once on `AppServices.themeChoice` and disposed in `close()`.
- `startApp()` awaits both `advancedFeatures.load()` and `themeChoice.load()` before `runApp`, so
  the first frame shows the saved theme.
- `AzeRpgApp`'s `MaterialApp` is wrapped in a `ListenableBuilder` on `themeChoice` and passes
  `themeMode: services.themeChoice.mode`. Changing the choice re-themes every screen, including
  pushed routes, at once.
- `StartupErrorApp` takes `themeMode` (default `ThemeMode.system`) and passes it to its
  `MaterialApp`. `startApp()` does not pass one (the database is unavailable), so the error
  screen follows the system.
- **Tools › Theme** is a submenu with three radio items, **Follow system**, **Storybook**,
  **Candlelight**, shown in both modes, placed just before **Advanced features**. Picking one
  applies and saves it and closes the menu. A failed save shows "The theme could not be saved.
  The change applies until AzeRPG closes." and keeps the choice.
- With Follow system picked, changing the system's dark mode still re-themes the app live (that is
  `ThemeMode.system`'s own behaviour).
- `docs/design/storybook-theme.md` describes the setting; ADR-013's list of Tools contents
  mentions Theme.
- `pwsh tools/check.ps1` passes.

### Key Discoveries:
- `themeMode` on the `MaterialApp` is the single switch; no widget reads platform brightness
  directly (research §6).
- `MaterialApp` animates theme changes by default (`themeAnimationDuration`); tests must
  `pumpAndSettle` after a change.
- `CampaignsPage` is created inside `_AzeRpgAppState.build`; when the outer `ListenableBuilder`
  rebuilds the `MaterialApp`, the home's `State` is kept (same type and position), so the home's
  own state survives a theme change.
- `RadioMenuButton` and `CheckboxMenuButton` both build an inner `MenuItemButton`; tests find the
  radio items by `byWidgetPredicate` on type and key, as `advanced_features_test.dart:206-210`
  does for the checkbox.

## What We're NOT Doing

- No new Settings screen or page; the choice lives in the Tools menu (see decisions).
- No storage outside the SQLite database (no side file, no `shared_preferences`); the startup
  error screen follows the system.
- No change to the colours, art tints or either `ThemeData`.
- No per-campaign theme, and no theme in exported bundles.
- No change to `themeAnimationDuration` or to the theme-change animation.
- No change to the play screen's text size or any other setting.

## Implementation Approach

Copy the `AdvancedFeaturesStore` shape exactly, swapping the bool for a `ThemeMode`. Make the app
listen to it at the `MaterialApp` level, add a `themeMode` parameter to `StartupErrorApp` for
symmetry and testability, then add the radio submenu to `_ToolsMenu`. Phase 1 is fully testable
without UI (tests seed the database); phase 2 adds the control; phase 3 updates docs.

## Phase 1: The Store and Both Apps

### Overview
A listenable `ThemeChoiceStore` on `AppServices`, loaded before the first frame, driving
`themeMode` on the main app; a `themeMode` parameter on `StartupErrorApp`.

### Changes Required:

#### 1. The store
**File**: `lib/services/settings/theme_choice_store.dart` (new)

```dart
import 'package:material_ui/material_ui.dart';

import '../local_database.dart';

/// The app's theme on this device (#466): follow the system, always
/// storybook (light) or always candlelight (dark).
///
/// It is one setting of this device, used by every campaign, kept in the
/// local database's settings so it survives a restart. It is not part of any
/// campaign: an exported bundle does not carry it, and deleting a campaign
/// keeps it. Both apps in `main.dart` pass it as their `themeMode`.
class ThemeChoiceStore extends ChangeNotifier {
  ThemeChoiceStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'theme_mode';

  ThemeMode _mode = ThemeMode.system;
  bool _setByPlayer = false;
  bool _disposed = false;
  Future<void>? _loading;

  /// The chosen theme. [ThemeMode.system] until [load] finds another.
  ThemeMode get mode => _mode;

  /// Reads the saved choice once; later calls return the same future. It
  /// never fails: anything unreadable or unknown is [ThemeMode.system]. A
  /// [set] made before the read finishes wins over it.
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } catch (error) {
      // Startup awaits this before the first frame: a bad row must not stop
      // the app, so anything unreadable follows the system.
      debugPrint('theme setting unreadable: $error');
      stored = null;
    }
    if (_setByPlayer || _disposed) return;
    final mode = ThemeMode.values
            .where((mode) => mode.name == stored)
            .firstOrNull ??
        ThemeMode.system;
    if (mode != _mode) {
      _mode = mode;
      notifyListeners();
    }
  }

  /// Chooses the theme and saves it. The new theme applies at once, even
  /// when saving fails; the returned future reports the save.
  Future<void> set(ThemeMode mode) {
    _setByPlayer = true;
    if (mode != _mode) {
      _mode = mode;
      notifyListeners();
    }
    return _database.putSetting(key, mode.name);
  }

  @override
  void dispose() {
    // A read still in flight when the app closes finds no one to tell.
    _disposed = true;
    super.dispose();
  }
}
```

(Use whatever import the sibling store uses for `ChangeNotifier` plus `material_ui` for
`ThemeMode`; if `ThemeMode` is only reachable through `material_ui`, import that alone.)

#### 2. `AppServices`
**File**: `lib/services/app_services.dart`
**Changes**: Import the store. Add after `advancedFeatures` (`:89-90`):

```dart
  /// The app's theme, one setting of this device (#466). The app listens
  /// to it.
  late final ThemeChoiceStore themeChoice = ThemeChoiceStore(database);
```

and in `close()` dispose it too, updating the doc comment ("releases [advancedFeatures] and
[themeChoice], whose only listeners are the home and the app, gone by now"):

```dart
    advancedFeatures.dispose();
    themeChoice.dispose();
```

#### 3. Startup
**File**: `lib/main.dart`, `startApp()` (`:52-54`)

```dart
  // The first frame already shows the saved Advanced features and theme
  // choices.
  await Future.wait(
      [services.advancedFeatures.load(), services.themeChoice.load()]);
```

#### 4. `StartupErrorApp`
**File**: `lib/main.dart` (`:59-99`)
**Changes**: Add `this.themeMode = ThemeMode.system` to the constructor and a documented field:

```dart
  /// The theme to use. Storage could not be opened, so the saved choice is
  /// unknown: startup leaves this as [ThemeMode.system] (#466).
  final ThemeMode themeMode;
```

and pass `themeMode: themeMode,` to its `MaterialApp` after `darkTheme`. `startApp()` is unchanged
(no `themeMode` argument).

#### 5. The main app listens
**File**: `lib/main.dart`, `_AzeRpgAppState` (`:117-145`)
**Changes**: Add `initState` that loads the store (covers apps built on a database, as the home
does for Advanced features), and wrap the `MaterialApp` in a `ListenableBuilder`:

```dart
  @override
  void initState() {
    super.initState();
    // Already loaded by startApp; this covers an app built on a database.
    unawaited(_services.themeChoice.load());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _services.themeChoice,
        builder: (context, _) => MaterialApp(
          title: appTitle,
          theme: storybookTheme(),
          darkTheme: candlelightTheme(),
          // Follow system, storybook or candlelight, from Tools › Theme (#466).
          themeMode: _services.themeChoice.mode,
          home: CampaignsPage(services: _services),
          navigatorObservers: [_bookRoutes],
          routes: { /* unchanged */ },
        ),
      );
```

#### 6. Tests
**File**: `test/theme_choice_test.dart` (new), group `ThemeChoiceStore`, modelled on
`advanced_features_test.dart:60-203`, with its own small private fakes (`_UnreadableDatabase`,
`_SlowDatabase`, `_CountingDatabase`; `_FullDatabase` is added in phase 2):
- a fresh database loads `ThemeMode.system`;
- `set(ThemeMode.dark)` then a new store's `load()` reads `dark`; same for `light` and `system`;
- one global key: `database.settings == {'theme_mode': 'dark'}`;
- invalid stored values (`'purple'`, `42`, `true`, `''`) load as system;
- an unreadable setting loads as system and does not throw;
- notifies only when the mode changes (load of a saved `dark` notifies once; `set` to the same
  mode does not notify);
- a `set` before the read finishes wins;
- `load()` reads once and returns the same future;
- does not travel in an exported campaign (`CampaignPorter(database).export(['c'])` does not
  contain `theme_mode`);
- is kept when a campaign is deleted (`CampaignDeleter`);
- `AppServices` holds one store.

**File**: `test/storybook_theme_test.dart`, group `apps` (`:573-631`)
**Changes**: Give `expectStorybookApp` a `{ThemeMode mode = ThemeMode.system}` parameter that it
asserts against `app.themeMode`. Keep the four tests. Add:
- "the app uses candlelight when Candlelight is chosen, even by day": pump
  `AzeRpgApp(localDatabase: withAdvancedFeatures(MemoryDatabase()..settings[ThemeChoiceStore.key] = 'dark'))`,
  light platform; `themeMode == ThemeMode.dark`, `CampaignsPage` theme is dark /
  `candlelightColors`.
- "the app uses the storybook theme when Storybook is chosen, even in dark mode": `useDarkMode`,
  saved `'light'`; theme is light / `storybookColors`.
- "with Follow system the app follows a live dark-mode switch": pump on a light platform, then
  set `platformBrightnessTestValue = Brightness.dark` (with teardown), `pumpAndSettle`; theme is
  dark. Switch back; theme is light.
- "a theme change applies at once": pump on a light platform, then
  `services.themeChoice.set(ThemeMode.dark)` (build `AppServices` in the test or reach the store by
  pumping `AzeRpgApp(services: ...)` with services built on a `MemoryDatabase`, closed in a
  teardown), `pumpAndSettle`; the `CampaignsPage` theme is dark without re-pumping the app.
- "the startup error screen uses candlelight when told to, even by day":
  `StartupErrorApp(onRetry: () async {}, themeMode: ThemeMode.dark)`; message theme is
  `candlelightColors`, `expectStorybookApp(tester, mode: ThemeMode.dark)`.
- "the startup error screen uses storybook when told to, even in dark mode": `useDarkMode`,
  `themeMode: ThemeMode.light`; message theme is `storybookColors`.

### Success Criteria:

#### Automated Verification:
- [x] Focused tests pass (from `client/`): `flutter test test/theme_choice_test.dart test/storybook_theme_test.dart`
- [x] Existing setting tests still pass: `flutter test test/advanced_features_test.dart test/main_menu_test.dart test/client_robustness_test.dart test/newer_database_test.dart`
- [x] Full gate passes from the worktree: `pwsh tools/check.ps1`

#### Manual Verification:
- [ ] On Windows with the system in light mode, seeding nothing, the app looks as before.
- [ ] Nothing visibly changes yet in the Tools menu.

**Implementation Note**: After completing this phase and all automated verification passes, pause
here for manual confirmation from the human that the manual testing was successful before
proceeding to the next phase.

---

## Phase 2: Tools › Theme

### Overview
A **Theme** submenu with three radio items in the home's Tools menu, in both modes, that sets the
store and reports a failed save.

### Changes Required:

#### 1. The home listens to both settings
**File**: `lib/main.dart`, `_CampaignsPageState`
**Changes**: The Tools menu shows the current theme, so the home rebuilds on either store:

```dart
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge(
            [services.advancedFeatures, services.themeChoice]),
        builder: (context, _) => _buildHome(context),
      );
```

Add next to `_setAdvancedFeatures`:

```dart
  void _setTheme(ThemeMode mode) {
    services.themeChoice.set(mode).catchError((Object error) {
      debugPrint('theme setting not saved: $error');
      if (mounted) {
        context.showMessage('The theme could not be saved. '
            'The change applies until AzeRPG closes.');
      }
    });
  }
```

and pass `theme: services.themeChoice.mode, onThemeChanged: _setTheme` to `_ToolsMenu`.

#### 2. `_ToolsMenu`
**File**: `lib/main.dart` (`:443-478`)
**Changes**: Add `required this.theme` (`ThemeMode`, doc "The chosen theme (#466).") and
`required this.onThemeChanged` (`ValueChanged<ThemeMode>`). Update the class doc ("The support
screens, the theme and the Advanced features switch ..."). Between the entries and the checkbox:

```dart
        SubmenuButton(
          key: const Key('theme-menu'),
          menuChildren: [
            for (final (mode, label) in _themeChoices)
              RadioMenuButton<ThemeMode>(
                key: Key('theme-${mode.name}'),
                value: mode,
                groupValue: theme,
                onChanged: (mode) {
                  if (mode != null) onThemeChanged(mode);
                },
                child: Text(label),
              ),
          ],
          child: const Text('Theme'),
        ),
```

with, on `_ToolsMenu`:

```dart
  /// The theme choices, in menu order (#466).
  static const _themeChoices = [
    (ThemeMode.system, 'Follow system'),
    (ThemeMode.light, 'Storybook'),
    (ThemeMode.dark, 'Candlelight'),
  ];
```

`closeOnActivate` stays at its default (`true`), so picking closes the whole menu, like the
checkbox.

#### 3. Tests
**File**: `test/theme_choice_test.dart`, new group `Tools › Theme`, modelled on
`advanced_features_test.dart:205-297` (1280x800 view, `pumpApp`, `openTools`). Helpers:
`openTheme` taps `find.text('Theme')` after `openTools` and settles; `radio(ThemeMode mode)` finds
`RadioMenuButton<ThemeMode>` by predicate on `Key('theme-${mode.name}')`; `chosen(tester)` reads
the `groupValue` of any radio item; `themeOfHome(tester)` is
`Theme.of(tester.element(find.byType(CampaignsPage)))`. A `_FullDatabase` fake for the failed
save.
- a fresh install shows Theme under Tools with the three labels, Follow system chosen; no theme
  item visible before Tools is opened;
- shows in simple mode (fresh `MemoryDatabase`) and in advanced mode (`withAdvancedFeatures()`);
- picking Candlelight on a light platform saves `'dark'`, closes the menu, and the home's theme is
  dark at once; picking Follow system saves `'system'` and the home is light again;
- picking Storybook in system dark mode (`platformBrightnessTestValue`) makes the home light;
- shows Candlelight chosen when it was saved;
- survives a restart (pump `SizedBox`, pump a new app on the same `MemoryDatabase`; the home is
  dark and Candlelight is chosen);
- pushed screens use it too: pick Candlelight, open **Tools › Credits and licenses**, and assert
  `Theme.of` at a widget on the Credits page is dark (confirms every route uses `themeMode`);
- a failed save says "The theme could not be saved." and keeps Candlelight chosen and applied.

**File**: `test/main_menu_test.dart`
**Changes**: `_simpleTools` becomes `['Providers', 'Credits and licenses', 'Theme', 'Advanced
features']`, so the order check keeps "the switch last". Update the advanced Tools list the same
way if one is asserted there (`:184-199`, `:463-475`).

### Success Criteria:

#### Automated Verification:
- [x] Focused tests pass (from `client/`): `flutter test test/theme_choice_test.dart test/main_menu_test.dart test/advanced_features_test.dart test/storybook_theme_test.dart`
- [x] Full gate passes from the worktree: `pwsh tools/check.ps1`

#### Manual Verification:
- [ ] Windows, system light: Tools › Theme shows Follow system ticked; picking Candlelight turns
  the home books and every later screen dark at once; Storybook turns them light.
- [ ] Restart the app: the last choice is still in effect from the first frame (no flash of the
  other theme).
- [ ] With Follow system chosen, switching Windows dark mode on and off re-themes the open app
  live.
- [ ] Simple mode and advanced mode both show Theme just above Advanced features.
- [ ] Android phone (portrait): the Theme submenu opens on screen and every item is reachable.
- [ ] Keyboard: Tools, arrow into Theme, arrow right opens the submenu, Enter picks.

**Implementation Note**: After completing this phase and all automated verification passes, pause
here for manual confirmation from the human that the manual testing was successful before
proceeding to the next phase.

---

## Phase 3: Docs

### Overview
Replace the "no in-app theme setting" line and list Theme in the Tools description.

### Changes Required:

#### 1. Theme design doc
**File**: `docs/design/storybook-theme.md:3`
**Changes**: Replace "There is no in-app theme setting." with: "The player chooses the theme
under **Tools › Theme** (#466): **Follow system** (the default: storybook by day, candlelight in
system dark mode), **Storybook** (always light) or **Candlelight** (always dark). It is one
setting of this device, kept in the local database's settings (`ThemeChoiceStore`), shared by
every campaign and not exported. The startup error screen cannot read it, because it is shown
when that database cannot open, so it always follows the system." Also change the preceding
sentence to say both apps pass `themeMode`.

#### 2. ADR-013 Tools contents
**File**: `docs/decisions/ADR-013-simple-mode.md` (`:121-122`, and the Tools list near `:97` if
it enumerates entries)
**Changes**: Add "Theme" to the list of what Tools holds in simple mode. No new ADR: this is one
more device setting following ADR-013's pattern.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes.
- [x] `grep -n "no in-app theme" docs/design/storybook-theme.md` finds nothing.

#### Manual Verification:
- [ ] The doc text matches the shipped behaviour and labels.

---

## Testing Strategy

### Unit Tests:
- `ThemeChoiceStore`: default system; save and read back for each of the three modes; single
  global key with `ThemeMode.name` values; unknown and wrong-typed values and an unreadable
  setting fall back to system; notify only on change; set-before-load wins; one read; not exported;
  kept on campaign delete; one store on `AppServices`.

### Widget Tests:
- Both apps in each mode: main app with saved light / dark / system against light and dark
  platforms; startup error app with `themeMode` light / dark against the opposite platform, plus
  the existing system cases.
- Live behaviour: a `set` re-themes without re-pumping; Follow system tracks a live platform
  brightness change.
- Tools › Theme: fresh install, pick, saved choice shown, restart, pushed screen re-themed, failed
  save, both modes; main menu order.

### Manual Testing Steps:
1. Fresh install on Windows in light mode: Tools › Theme shows Follow system; app is storybook.
2. Pick Candlelight: home and any opened screen turn dark at once. Restart: still dark from the
   first frame.
3. Pick Follow system, toggle Windows dark mode: the app follows live.
4. Pick Storybook with Windows in dark mode: the app stays light.
5. On an Android phone, open Tools › Theme in portrait and pick each item.

## Performance Considerations

Rebuilding the `MaterialApp` on a theme change is a one-off on a player action; `storybookTheme()`
and `candlelightTheme()` are already rebuilt on every app build today. Startup awaits one more
settings read, run in parallel with the Advanced features read.

## Migration Notes

No migration. Existing installs have no `theme_mode` row and load Follow system, which is today's
behaviour. Downgrading leaves an unused row that older versions ignore.

## Decisions Made Autonomously

1. **Question:** Where is "Settings"? The app has no device Settings screen. (Research OQ1)
   **Choice:** A **Theme** submenu (`SubmenuButton`) with three `RadioMenuButton`s in the home's
   **Tools** menu, shown in both simple and advanced mode, placed just before the Advanced
   features checkbox.
   **Rationale:** Tools is where the only other home-level device setting lives (ADR-013), it is
   visible in both modes, and a three-way radio group fits a menu without a new screen.
   Campaign settings is advanced-only and about new-campaign defaults, so it would hide the
   choice in simple mode and mix device and campaign settings. A new Settings page for one choice
   adds navigation for little gain.
   **Revisit if:** a device Settings page is added later (move Theme, Advanced features and text
   size there), or the submenu proves awkward on phones.

2. **Question:** What does "including the startup error screen" mean, given the setting lives in
   the database that failed to open? (Research OQ2)
   **Choice:** `StartupErrorApp` takes a `themeMode` (default `ThemeMode.system`) and passes it to
   its `MaterialApp`; `startApp()` passes nothing, so the error screen follows the system. No
   side file outside the database.
   **Rationale:** The issue's agent notes say "If the database can't open, fall back to Follow
   system." The player cannot pick a theme while the error screen is up, and a second store
   outside SQLite adds a sync problem for a rare screen. The parameter makes both modes testable
   and lets a later change feed a value in. A successful retry runs `AzeRpgApp`, which uses the
   saved choice.
   **Revisit if:** players report the error screen in the "wrong" theme, or another setting needs
   storage readable without the database.

3. **Question:** Should the store be awaited before the first frame? (Research OQ3)
   **Choice:** Yes. `startApp()` awaits `themeChoice.load()` with `advancedFeatures.load()` in a
   `Future.wait`. `_AzeRpgAppState.initState` also calls `load()` (same future) for apps built on
   a database, as the home does for Advanced features.
   **Rationale:** Without it a saved Candlelight choice would flash one storybook frame on every
   launch. `load()` never throws, so startup cannot fail on it, and the read runs in parallel.
   **Revisit if:** startup time becomes a concern (it is one small settings read).

4. **Question:** Report a failed save, or ignore it? (Research OQ4)
   **Choice:** Report it like Advanced features: the choice still applies, and a snack bar says
   "The theme could not be saved. The change applies until AzeRPG closes."
   **Rationale:** Like Advanced features, the theme is chosen from the home on purpose and is
   expected to persist; text size is adjusted in passing during play, so silence fits there but
   not here. It reuses an existing message pattern.
   **Revisit if:** the message is judged noisy for a cosmetic setting.

5. **Question:** Option labels and stored values. (Research OQ5)
   **Choice:** Labels **Follow system**, **Storybook**, **Candlelight** (the issue's words), in that
   order, under a submenu labelled **Theme**. Stored under key `theme_mode` as `ThemeMode.name`
   strings: `'system'`, `'light'`, `'dark'`. Any other value, type or read failure loads as
   `ThemeMode.system`.
   **Rationale:** The labels match the issue and the theme names in `docs/design/storybook-theme.md`.
   `ThemeMode.name` round-trips with no mapping table, is readable in the settings table, and is
   stable (enum names are API). Unknown values falling back to system preserves today's
   behaviour.
   **Revisit if:** a fourth theme is added (then store a theme id, not a `ThemeMode`, and migrate
   `light`/`dark`).

6. **Question:** Store shape and name.
   **Choice:** `ThemeChoiceStore extends ChangeNotifier` with `mode`, `load()`, `set(ThemeMode)`,
   copying `AdvancedFeaturesStore`'s guards, at `lib/services/settings/theme_choice_store.dart`,
   held as `AppServices.themeChoice` and disposed in `close()`.
   **Rationale:** The issue asks for a listenable store; mirroring the existing listenable store
   keeps one pattern (tolerant load, set-before-load wins, disposed guard) and one test shape.
   A bare `ValueNotifier<ThemeMode>` would lack the tolerant cached load and the save future.
   **Revisit if:** device settings are consolidated into one settings controller.

7. **Question:** How does the app react to a change?
   **Choice:** Wrap `_AzeRpgAppState`'s `MaterialApp` in a `ListenableBuilder` on `themeChoice`,
   passing `themeMode`. The home's own builder listens to `Listenable.merge([advancedFeatures,
   themeChoice])` so the Tools menu shows the current choice.
   **Rationale:** `themeMode` on the `MaterialApp` reaches every route and every theme reader
   (research §6). Merging on the home avoids relying on the incidental rebuild of `CampaignsPage`
   when the outer `MaterialApp` rebuilds.
   **Revisit if:** the rebuild of the `MaterialApp` causes route or focus loss in testing (it should
   not: the navigator and home states are kept).

8. **Question:** Keep Flutter's default theme-change animation?
   **Choice:** Yes, leave `themeAnimationDuration` unset.
   **Rationale:** "Takes effect at once" is about no restart, not no animation; the default short
   cross-fade looks deliberate. Tests use `pumpAndSettle`.
   **Revisit if:** the fade looks odd over the book art.

9. **Question:** New ADR or doc-only update?
   **Choice:** No new ADR. Update `docs/design/storybook-theme.md:3` and add Theme to ADR-013's
   list of Tools contents.
   **Rationale:** It is one more device setting following an established pattern, not an
   architectural decision. #332 recorded "Candlelight follows the system setting only" as
   out-of-scope, not as a decision against a setting.
   **Revisit if:** reviewers want the theme choice recorded in an ADR.

10. **Question:** Share the fake test databases or copy them?
    **Choice:** Copy the few small private fakes into `test/theme_choice_test.dart`, as
    `advanced_features_test.dart` keeps its own.
    **Rationale:** Keeps the change local and avoids touching another test file for a refactor.
    **Revisit if:** a third settings test needs the same fakes; then move them to
    `test/support/`.

## References

- Original ticket: https://github.com/mthous72/AzeRPG/issues/466
- Related research: `thoughts/shared/research/2026-12-11-issue-466-theme-setting-research.md`
- Listenable store pattern: `client/lib/services/settings/advanced_features_store.dart`,
  `thoughts/shared/plans/2026-12-11-issue-430-advanced-features-switch-plan.md`
- Device setting precedent: `thoughts/shared/plans/2026-12-11-issue-418-story-text-size-plan.md`
- Theme origin: `thoughts/shared/plans/2026-12-10-issue-332-storybook-theme-plan.md:83,380-387`
- Tests to extend: `client/test/storybook_theme_test.dart:573-631`,
  `client/test/advanced_features_test.dart:60-297`, `client/test/main_menu_test.dart:38-42,321-339`
