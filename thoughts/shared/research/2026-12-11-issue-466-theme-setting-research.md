---
date: 2026-12-11T16:20:32-05:00
researcher: mhouston-motzengineering
git_commit: 40fe9aea3e8208ba2bba74dc3dce3753c1fa88dd
branch: feat/issue-466-theme-setting
repository: AzeRPG
topic: "Issue #466: choose light or dark theme in Settings (storybook / candlelight / follow system)"
tags: [research, codebase, storybook-theme, candlelight, theme-mode, settings, main-dart, app-services, issue-466]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #466, choose light or dark theme in Settings

**Date**: 2026-12-11T16:20:32-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 40fe9aea3e8208ba2bba74dc3dce3753c1fa88dd
**Branch**: feat/issue-466-theme-setting
**Repository**: AzeRPG (mthous72/AzeRPG)

Paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Research Question

Issue #466 asks for a **Theme** choice with three options: **Follow system** (default, today's behaviour), **Storybook** (always light) and **Candlelight** (always dark). It takes effect at once, survives a restart, and is a setting of this device used by every campaign, like the story text size (#418). Exported campaign bundles do not carry it. Done when: Settings shows the three options with Follow system on a fresh install; picking one changes every screen at once, including the startup error screen; the choice survives a restart; with Follow system, switching system dark mode still changes the app live; tests cover the store (default, save, read back) and both apps in each mode.

Areas covered: both `MaterialApp`s in `lib/main.dart`; `StoryTextSizeStore` and `AppServices`; the settings UI that exists; `storybook_theme.dart` and anything reading brightness; existing tests and the fake database seam; `tools/check.ps1`.

## Summary

- There are exactly two `MaterialApp`s in `lib/`: `StartupErrorApp` (`lib/main.dart:79-99`) and `_AzeRpgAppState.build` (`lib/main.dart:132-144`). Both pass `theme: storybookTheme()` and `darkTheme: candlelightTheme()` and leave `themeMode` unset, so Flutter uses `ThemeMode.system`. No other file builds a `MaterialApp`, `Theme(data:)` override or `ThemeData` from brightness.
- Nothing in `lib/` reads `MediaQuery.platformBrightness`. Every brightness-dependent widget reads the resolved theme: `ClosedBooks` and `OpenBook` read `theme.extension<StorybookArt>()` (`lib/theme/closed_books.dart:141`, `lib/theme/open_book.dart:332`) and the map marker reads `colors.brightness` (`lib/screens/widgets/map_view.dart:412`). Setting `themeMode` on the app reaches all of them.
- Two device-setting patterns exist. `StoryTextSizeStore` (`lib/services/settings/story_text_size_store.dart`) is a plain load/save class, read by the play screen in `initState`. `AdvancedFeaturesStore` (`lib/services/settings/advanced_features_store.dart`) is a `ChangeNotifier` with a cached `load()`, an immediate `set()`, and is awaited in `startApp()` before the first frame (`lib/main.dart:54`); the home rebuilds through a `ListenableBuilder` (`lib/main.dart:327-330`). Both are `late final` fields on `AppServices` (`lib/services/app_services.dart:85-90`), and `AppServices.close()` disposes `advancedFeatures` (`:280-283`).
- There is no general device "Settings" screen. Device settings today are the **Advanced features** checkbox in the home's **Tools** menu (`_ToolsMenu`, `lib/main.dart:443-478`, shown in both simple and advanced mode) and the story text size control on the play screen. **Campaign settings** (`lib/screens/campaign_settings_page.dart`) holds defaults for new campaigns, is an `OpenBook.pages` screen, and its home button only appears with Advanced features on (`lib/main.dart:348-353`).
- `StartupErrorApp` runs only when `LocalDatabase.open()` throws (`lib/main.dart:39-48`), so the settings table (in that same SQLite file, `lib/services/local_database_io.dart:35`) is not readable there. Tests already cover both apps in light and dark system mode (`test/storybook_theme_test.dart:573-631`) and assert `themeMode == ThemeMode.system`.

## Detailed Findings

### 1. The two MaterialApps and startup (`lib/main.dart`)

- `main()` (`:29-33`) calls `startApp()`.
- `startApp()` (`:39-56`): `await LocalDatabase.open()` in a try. On any error it logs and calls `runApp(StartupErrorApp(onRetry: startApp, newerData: error is LocalDatabaseNewerException))` and returns. On success it builds `AppServices.configured(database:)`, installs `CrashReporter`, `await services.advancedFeatures.load()` ("The first frame already shows the saved Advanced features choice", `:53`), then `runApp(AzeRpgApp(services: services))`.
- Retry: `onRetry` is `startApp` itself, so a successful retry calls `runApp` again with `AzeRpgApp`, replacing the error app's tree.
- `StartupErrorApp` (`:59-101`) is a `StatelessWidget` with `onRetry` and `newerData`. Its `MaterialApp` (`:79-99`) has `title`, `theme: storybookTheme()`, `darkTheme: candlelightTheme()`, and `home: OpenBook.pages(...)` with the message (`Key('startup-error')`) and a **Try again** `FilledButton`. It takes no services and no database.
- `AzeRpgApp` (`:103-115`) is a `StatefulWidget` taking `services` or `localDatabase` (assert one is given). `_AzeRpgAppState` (`:117-146`) creates `_services` lazily (`widget.services ?? AppServices.configured(database: widget.localDatabase!)`), a `BookRouteObserver`, and closes the services in `dispose` only if it built them. Its `build` (`:131-145`) returns the `MaterialApp` with `theme`, `darkTheme`, `home: CampaignsPage`, `navigatorObservers`, and named routes `/campaigns`, `/providers`. The `MaterialApp` is not wrapped in any listenable builder today.
- Tests use `AzeRpgApp(localDatabase: MemoryDatabase())`; in that path `startApp()` does not run, so `advancedFeatures.load()` is triggered by `_CampaignsPageState.initState` (`:160-165`, "Already loaded by startApp; this covers an app built on a database").

### 2. `LocalDatabase.open()` and when the database is unavailable

- `lib/services/local_database_io.dart:18` `static Future<LocalDatabase> open()`; the `settings` table is `key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at TEXT NOT NULL` (`:35`), in the same database file as campaigns.
- `open()` throws `LocalDatabaseNewerException(storedVersion)` when the file's schema is newer (`:74`, class at `:566`), and rethrows other open failures (damaged file handling around `:83-90`, `:371`). Either way `startApp` shows `StartupErrorApp`.
- `getSetting<T>` / `putSetting` (`:452-460`) are the settings API, declared on `LocalDatabaseApi` (`lib/services/local_database_api.dart:19-21`).
- A test guard throws `StateError` if a test opens the real database outside the isolated folder (`local_database_io.dart:193-203`); tests use `MemoryDatabase` or `useIsolatedAppStorage()`.
- `pubspec.yaml` has `path_provider` but no `shared_preferences`; there is no second store outside the SQLite database.

### 3. `StoryTextSizeStore` and how its value reaches widgets (#418)

- `lib/services/settings/story_text_size_store.dart`: `StoryTextSize` holds `steps` and `standard` (100). `StoryTextSizeStore(LocalDatabaseApi)` has `static const key = 'story_text_size'`, `load()` returning `standard` for missing, wrong-typed or out-of-range values (catches `TypeError` and `FormatException`), and `save(int)` that asserts a valid step and calls `putSetting`. Doc comment: "one setting of this device, used by every campaign ... not part of any campaign: an exported bundle does not carry it, and deleting a campaign keeps it."
- `AppServices.storyTextSize` (`lib/services/app_services.dart:85`) is a `late final` instance.
- It is passed as `textSize:` to `ConversationPage` (`lib/main.dart:270`) and `ResumeCampaignPage` (`:310`, forwarded at `lib/screens/resume_campaign_page.dart:429`).
- `ConversationPage` holds `_textPercent` state (`lib/screens/conversation_page.dart:178-183`), calls `store.load()` in `initState` and applies it unless the player already changed it (`:190-197`), and `_setTextSize` updates state then saves fire-and-forget, ignoring failure (`:203-211`). The store itself does not notify; live update is the page's own `setState`.

### 4. `AdvancedFeaturesStore`: the listenable device setting (#430)

- `lib/services/settings/advanced_features_store.dart`: `class AdvancedFeaturesStore extends ChangeNotifier`, `key = 'advanced_features'`. `load()` is `_loading ??= _read()` (reads once). `_read()` catches any error (logs, treats as off) because "Startup awaits this before the first frame: a bad row must not stop the app". A `set()` made before the read finishes wins (`_setByPlayer`). `set({required bool on})` updates and notifies at once, then returns the `putSetting` future so the caller can report a failed save. `dispose()` sets `_disposed` so a late read does not notify.
- `AppServices.advancedFeatures` (`app_services.dart:89-90`), disposed in `close()` (`:280-283`, comment: "whose only listener is the home, gone by now").
- UI wiring: `_CampaignsPageState.build` wraps the home in `ListenableBuilder(listenable: services.advancedFeatures, ...)` (`lib/main.dart:327-330`). `_setAdvancedFeatures` (`:167-175`) calls `set` and on error shows a snack bar: "Advanced features could not be saved. The change applies until AzeRPG closes."
- Test helper `test/support/advanced_features.dart`: `withAdvancedFeatures([MemoryDatabase?])` seeds `settings[AdvancedFeaturesStore.key] = true`.

### 5. Settings UI that exists today

- **Tools menu** (`_ToolsMenu`, `lib/main.dart:443-478`): a `MenuAnchor` whose `menuChildren` are `MenuItemButton`s for each entry and a `CheckboxMenuButton(key: Key('advanced-features'), value: advanced, ...)` labelled "Advanced features". It opens from a `TextButton.icon` "Tools" (`Icons.handyman_outlined`, 48x48 minimum). Entries in simple mode: Providers, Credits and licenses; advanced: Providers, Crash reports, Turn events, Credits and licenses (`:379-389`). This is the only home-level device-settings control.
- **Campaign settings** (`lib/screens/campaign_settings_page.dart`): title `'Campaign settings'` (`:144`), built with `OpenBook.pages(...)` (`:146`, `:151`), form buttons in content ("Randomize settings" `:174`, "Save settings" `:230`, "Preview director context" `:234`, "Reset campaign settings" `:238`). It edits `DefaultPromptSettingsStore` (defaults copied into new campaigns), not device settings. Opened from the home only when Advanced features is on (`lib/main.dart:348-353`, `_openCampaignSettings` `:177-185`).
- **Providers** (`lib/screens/providers_page.dart`) is the keys/providers screen, route `/providers`.
- Choice controls already used in the app: `SegmentedButton<T>` in `play_style_choice.dart:28`, `campaign_type_choice.dart:28`, `content_limits_editor.dart:75,142`, `places_view_switch.dart:51`, `resume_campaign_page.dart:530`, `outline_review_page.dart:464`, `character_sheet_builder_page.dart:194,310`. No `RadioListTile`/`RadioGroup`/`RadioMenuButton` in `lib/`.
- Open-book layout rules are in `docs/design/storybook-theme.md` ("Open-book frame"): `OpenBook.pages(left:, right:)` or `OpenBook.flow(children:)`, form buttons stay in page content, `actions:` for small icon buttons, dialogs and sheets styled by the theme. Prior research on settings in the book: `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`.

### 6. `storybook_theme.dart` and brightness readers

- `lib/theme/storybook_theme.dart`: `StorybookArt extends ThemeExtension<StorybookArt>` with `deskTint` and `pageTint`, `copyWith`, `lerp` (`:58-83`). `storybookTheme()` = `_theme(storybookColors, _dayArt)` (`:85`); `candlelightTheme()` = `_theme(candlelightColors, _candlelightArt)` (`:88`). `_dayArt` tints are transparent (`:180-183`); `_candlelightArt` is `0xB3140E0A` desk / `0xD91E1611` page (`:185-188`). `storybookColors` is `Brightness.light` (`:192-193`), `candlelightColors` is `Brightness.dark` (`:232-233`).
- Readers of the resolved theme (all follow `themeMode` automatically): `ClosedBooks.build` reads `theme.extension<StorybookArt>()` (`lib/theme/closed_books.dart:140-144`) and tints the books with a `ColorFiltered` (test at `test/main_menu_test.dart:267-278`); `OpenBook` reads it at `lib/theme/open_book.dart:332`; `map_view.dart:412` `final night = colors.brightness == Brightness.dark;` recolours glyphs.
- Grep for `platformBrightness`, `MediaQuery.platformBrightnessOf`, `ThemeMode`, `themeMode` in `lib/`: no matches. `MaterialApp` animates between themes by default (`themeAnimationDuration`); neither app sets it.

### 7. Tests and the fake-database seam

- `test/storybook_theme_test.dart`, group `'apps'` (`:573-631`): helper `expectStorybookApp` asserts `app.theme!.colorScheme == storybookColors`, `app.darkTheme!.colorScheme == candlelightColors`, and `app.themeMode == ThemeMode.system` (`:574-579`). `useDarkMode` sets `tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark` with a teardown (`:581-584`). Four tests: app by day (`:586`), app in dark mode (`:597`), startup error by day (`:609`), startup error in dark mode (`:620`). App tests pump `AzeRpgApp(localDatabase: withAdvancedFeatures())` and read `Theme.of(tester.element(find.byType(CampaignsPage)))`; startup tests read the theme at `find.byKey(Key('startup-error'))`. Earlier in the file: `storybookTheme().brightness`/`candlelightTheme().brightness` (`:439-441`) and a widget-gallery loop over both themes.
- `test/story_text_size_test.dart` store group (`:51-77`): default 100 on empty `MemoryDatabase`, save then load in a new store, single global key (`database.settings == {'story_text_size': 150}`), invalid stored values load as default.
- `test/advanced_features_test.dart`: store group (`:60-203`) covering default, save and reload, global key, invalid values, unreadable setting, notify-only-on-change, set-before-load wins, single read, "does not travel in an exported campaign" via `CampaignPorter(database).export` (`:168-178`), kept on campaign delete (`:180-191`), one store on `AppServices` (`:193-203`). UI group `'Tools › Advanced features'` (`:205-297`) pumps `AzeRpgApp(localDatabase: database)` at 1280x800, opens Tools, finds the `CheckboxMenuButton` by predicate on key, covers fresh install, toggle, saved-on, survives a restart (second app on the same `MemoryDatabase`), and failed save.
- `test/support/memory_database.dart`: `MemoryDatabase implements LocalDatabaseApi` with public `settings` map; `putSetting`/`getSetting` round-trip through JSON. `test/support/fakes.dart`, `app_storage.dart` (`useIsolatedAppStorage`) also live in `test/support/`.
- `StartupErrorApp` is pumped directly in `test/client_robustness_test.dart` (`:232`, `:259`, `:286`: retry, spread layout, phone large text) and `test/newer_database_test.dart:72`.
- `test/main_menu_test.dart:267-278` checks candlelight tints the books but not the menu, using the platform brightness test value.

### 8. Docs and verification

- `docs/design/storybook-theme.md:3`: "Both apps in `client/lib/main.dart` use `storybookTheme()` by day and `candlelightTheme()` when the system is in dark mode. There is no in-app theme setting."
- `tools/check.ps1` with no switches runs, in `client/`: `flutter pub get`, `dart format`, `flutter analyze`, `flutter test`, with APPDATA/XDG_DATA_HOME pointed at a decoy folder and a check that no test touched it (#391). GitHub CI is disabled; this is the local gate.

## Code References

- `lib/main.dart:39-56` - `startApp()`: open database, error app on failure, services, await `advancedFeatures.load()`, `runApp`
- `lib/main.dart:59-101` - `StartupErrorApp` and its `MaterialApp` (`:79-82` theme lines)
- `lib/main.dart:117-146` - `_AzeRpgAppState` and its `MaterialApp` (`:132-135` theme lines)
- `lib/main.dart:327-330` - home `ListenableBuilder` on `advancedFeatures`
- `lib/main.dart:443-478` - `_ToolsMenu` with the `CheckboxMenuButton`
- `lib/services/app_services.dart:84-90` - `storyTextSize` and `advancedFeatures` fields
- `lib/services/app_services.dart:280-283` - `close()` disposes `advancedFeatures`
- `lib/services/settings/story_text_size_store.dart:32-61` - plain load/save device setting
- `lib/services/settings/advanced_features_store.dart:15-69` - `ChangeNotifier` device setting
- `lib/services/local_database_io.dart:18,35,74,452-460` - open, settings table, newer exception, settings API
- `lib/theme/storybook_theme.dart:58-88,180-233` - `StorybookArt`, theme builders, art tints, color schemes
- `lib/theme/closed_books.dart:141`, `lib/theme/open_book.dart:332`, `lib/screens/widgets/map_view.dart:412` - theme-resolved brightness readers
- `test/storybook_theme_test.dart:573-631` - apps in light/dark, `themeMode == ThemeMode.system`
- `test/advanced_features_test.dart:60-297` - store and Tools-menu test patterns
- `test/story_text_size_test.dart:51-77` - store tests
- `test/support/memory_database.dart`, `test/support/advanced_features.dart` - fake database and seeding helper
- `docs/design/storybook-theme.md:3` - "There is no in-app theme setting."

## Architecture Documentation

- Device settings live as single global keys in the local database's `settings` table, each wrapped in a small store class under `lib/services/settings/`, held as a `late final` on `AppServices`, documented as "one setting of this device ... an exported bundle does not carry it, and deleting a campaign keeps it".
- A setting that must change what is on screen app-wide uses a `ChangeNotifier` store, a `ListenableBuilder` at the consumer, a load that never throws, and is awaited in `startApp()` so the first frame is correct. A failed save keeps the in-memory value and is reported (snack bar for Advanced features; silently for text size).
- Theme: one file defines both `ThemeData`s; book art tints travel as a `ThemeExtension`, so widgets get light/dark only through `Theme.of(context)`.
- The startup error path has no services and no database; it is a self-contained `MaterialApp`.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-10-issue-332-storybook-theme-plan.md:83` - #332 explicitly scoped out "adding a theme setting to the app. Candlelight follows the system setting only." `:380-387` - `themeMode` left unset and tested as `ThemeMode.system`.
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md:44,88,108` - before #332 neither app set `darkTheme` or `themeMode`.
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md:114-115` - no `themeMode`, no in-app theme setting.
- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md` - origin of the listenable store and Tools-menu placement.
- `thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md` - origin of `StoryTextSizeStore`.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`
- `thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md`
- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`
- `thoughts/shared/research/2026-12-11-issue-435-simple-home-research.md`

## Open Questions

1. **Where is "Settings"?** The app has no device Settings screen. Candidates: a new item in the home's Tools menu (the Advanced features checkbox lives there, both modes), for example a `SubmenuButton` with three radio items or a "Theme" entry; a new small `OpenBook` Settings page reached from Tools; or Campaign settings (advanced-only and about new-campaign defaults, so it would hide the choice in simple mode). The ticket does not say which, or whether it shows in simple mode.
2. **Startup error screen.** It runs only when the database cannot open, and the setting is stored in that database, so the error screen cannot read the saved choice and will use Follow system. Is that what "including the startup error screen" means (it takes a `themeMode` and falls back to system), or should the choice also be kept somewhere readable without the database (for example a small file beside it)?
3. **First frame.** Should the theme store be awaited in `startApp()` like `advancedFeatures`, so a saved Candlelight choice does not show one storybook frame first?
4. **Failed save.** Report it like Advanced features (snack bar, "applies until AzeRPG closes") or ignore it like text size?
5. **Labels and stored values.** Exact option labels ("Follow system" / "Storybook" / "Candlelight") and stored value form (string names such as `system`/`light`/`dark` vs `ThemeMode.name`); unknown values fall back to Follow system.
