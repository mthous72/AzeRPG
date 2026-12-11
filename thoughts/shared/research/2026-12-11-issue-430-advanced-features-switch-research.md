---
date: 2026-12-11T09:47:53-05:00
researcher: mhouston-motzengineering
git_commit: 83cc312c2b0c0a1b03b917083480a11806e52a58
branch: feat/issue-430-advanced-features-switch
repository: AzeRPG (mthous72/AzeRPG)
topic: "Issue #430: Advanced features setting, off by default (simple mode switch), epic #440"
tags: [research, codebase, settings, app-services, campaigns-page, tools-menu, director-mode, adr, simple-mode]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #430, the Advanced features setting (Simple mode switch)

**Date**: 2026-12-11T09:47:53-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 83cc312c2b0c0a1b03b917083480a11806e52a58 (main at the #429 merge)
**Branch**: feat/issue-430-advanced-features-switch
**Repository**: AzeRPG (mthous72/AzeRPG)

Permalink base: `https://github.com/mthous72/AzeRPG/blob/83cc312c2b0c0a1b03b917083480a11806e52a58/`.
Paths below are relative to `client/` unless they start with `docs/`, `thoughts/` or `tools/`.

## Research Question

Issue #430 asks for a global **Advanced features** setting, off by default, as the first ticket
of epic #440 (Simple mode: import your cards and play):

- Add an `AdvancedFeaturesStore` modeled on `DirectorModeStore`, global, default off.
- Add an "Advanced features" toggle to the Tools menu (`main.dart:320`, `_ToolsMenu`), visible in
  both modes.
- `CampaignsPage` and the screens it opens read the setting; when off they pass null services or
  false switches. Later issues (#431 play screen, #433 import step, #432 creation, #434 key first,
  #435 home, #436 cast) decide what each screen hides.
- Add ADR-013 "Simple mode" (simple path, defaults, hiding not removing, memory and database keep
  running), linked from the docs.
- Acceptance: new install off, survives restart; Advanced on is exactly today's app; tests for the
  store default, saving, and on/off; `pwsh -NoProfile -File tools/check.ps1` passes.

The epic's simple-mode defaults: campaign type adventure; play style narrative; NPCs none, one or
several up to `maxCampaignNpcs` (6); model `openai/gpt-4o-mini`; content limits the adults-only rule
only; prompt settings unchanged; the first greeting.

This document covers how services and switches flow from `main.dart` / `AppServices` /
`CampaignsPage` into screens, how `DirectorModeStore` (and the closer global precedent,
`StoryTextSizeStore`) is stored and tested, the Tools menu, how tests construct the app, and ADR
conventions.

## Summary

- There is no feature flag today. A case-insensitive search for `advanced` in `lib/` finds only
  `beatAdvanced` (a turn trace field). Screens hide a feature when the service passed to them is
  null, and `CampaignCreationPage` has two bool switches, `playStyles` and `contentLimits`
  (`screens/campaign_creation_page.dart:42-48`), both `true` from `main.dart:155-156`.
- Device settings live in the database's `settings` table through
  `LocalDatabaseApi.putSetting/getSetting` (`services/local_database_api.dart:19-21`).
  `DirectorModeStore` is per campaign (`director_mode:<id>`); `StoryTextSizeStore` is the only
  global one (`story_text_size`) and the only settings store held by `AppServices`
  (`services/app_services.dart:77-78`). Both catch `TypeError`/`FormatException` and fall back to
  their default.
- `AzeRpgApp` builds `AppServices` once and gives it to `CampaignsPage`
  (`main.dart:110-131`). `CampaignsPage` is a `StatelessWidget` (`main.dart:135-277`) that pushes
  every other screen with `MaterialPageRoute` and hands each one the services it needs. It holds no
  state, so nothing on it can load a stored value today.
- `_ToolsMenu` (`main.dart:319-341`) is a `MenuAnchor` of `MenuItemButton`s built from a list of
  `(String, VoidCallback)` records. It has three entries: Crash reports, Turn events, Credits and
  licenses (`main.dart:267-271`).
- Eight test sites build the whole app or `CampaignsPage` on an empty `MemoryDatabase` (or a fresh
  real database in the integration tests). With a new default of off, these are the tests whose
  home screen reads the new setting. All other screen tests construct their page directly with the
  services they want, so they do not pass through `CampaignsPage`.
- ADRs are `docs/decisions/ADR-NNN-kebab-title.md` with `## Status` / `## Context` / `## Decision`
  / `## Consequences` (and sometimes `## Follow-up work`). ADR-012 is the latest. There is no ADR
  index file; ADRs are linked inline from `README.md`, `docs/platform-support.md`,
  `docs/architecture/*.md`, `docs/product/*.md`, `docs/roadmap.md` and `CREDITS.md`.

## Detailed Findings

### 1. Startup and `AppServices`

- `main()` → `startApp()` opens `LocalDatabase`, builds `AppServices.configured(database:)` and runs
  `AzeRpgApp(services: services)` (`main.dart:24-49`). A failed open shows `StartupErrorApp`.
- `AzeRpgApp` takes either `services` or `localDatabase`; with only a database it builds
  `AppServices.configured` itself and closes it on dispose (`main.dart:96-118`). Tests use both
  forms.
- `_AzeRpgAppState.build` returns a `MaterialApp` with `home: CampaignsPage(services: _services)`
  and named routes `/campaigns` (a second `CampaignsPage`) and `/settings` (OpenRouter settings)
  (`main.dart:120-132`). `/campaigns` is not pushed anywhere in `lib/` or `test/`; `/settings` is
  pushed from the home (`main.dart:253`) and from the play screen (`screens/conversation_page.dart:274`).
- `AppServices` (`services/app_services.dart:36-190`) holds `mode`, `database`, `keyStore`,
  `httpClient`, `timeouts`, and `late final` services. Mode-dependent services are already
  nullable: `modelCatalog` (:103-105), `campaignModelSettingsService` (:131-135),
  `characterGenerator` (:175-178) and `cardRepairer` (:182-184) are null in offline mode;
  `placesService` gets a `StoryMapBuilder` only in direct mode (:149-155). This "null hides the
  button" mechanism is what the pages already understand.
- Settings-related members: `settingsRepository` (`LocalSettingsRepository(database)`, :70-71),
  `defaultPromptSettings` (:74-75) and `storyTextSize = StoryTextSizeStore(database)` (:77-78).
- `test/app_services_test.dart:46-47` builds `AppServices(mode:, database: MemoryDatabase(),
  keyStore: InMemorySecureKeyStore())` and checks identity (built once, :51-59) and per-mode
  nullness (:61-73).

### 2. How `CampaignsPage` hands services to screens (`main.dart:135-277`)

| Action | Method | Screen and what it receives |
|---|---|---|
| New campaign | `_openNewCampaign` :149-164 | `CampaignCreationPage(campaignStore, characterGenerator, cardRepairer, playStyles: true, contentLimits: true, onCreated: …)`; `onCreated` caches the campaign, pops, then calls `_openConversation` |
| (after create) | `_openConversation` :166-186 | `ConversationPage(campaignId, cache, streamClient, outlines, npcState, journal, places, cast, playStyle, contentLimits, modelSettings, models, keyStore, textSize, playOpening: true)` |
| Resume campaign | `_openResume` :200-221 | `ResumeCampaignPage(campaignStore, cache, streamClient, porter, deleter, outlines, npcState, journal, places, cast, playStyle, contentLimits, modelSettings, models, keyStore, textSize)` |
| Campaign settings | `_openCampaignSettings` :140-147 | `CampaignSettingsPage(defaults, models)` |
| OpenRouter settings | `pushNamed('/settings')` :253 | `_OpenRouterSettingsRoute` → `OpenRouterSettingsPage(controller)` (:343-375) |
| Tools › Crash reports | `_openCrashReports` :188-192 | `CrashReportsPage(store)` |
| Tools › Turn events | `_openTurnEvents` :194-198 | `TurnEventsPage(store)` |
| Tools › Credits and licenses | `_openCredits` :223-231 | `CreditsPage(name, version, legalese)` |

- The four main actions are a list of `FilledButton.icon` / `OutlinedButton.icon` widgets
  (:236-257) laid out by `_MenuGrid` (one column, or two at ≥ 440 px, each ≥ 48 px high,
  :279-317), inside `ClosedBooks(title:, menu:)` (:258-275).
- `ResumeCampaignPage` forwards the same services again to `ConversationPage` when a row is tapped
  (`screens/resume_campaign_page.dart:388-403`). Its own row shows Export (`porter`, :353), Outline (`outlines`,
  :358), Journal (`journal`, :366), Restore snapshot (always) and Delete (`deleter`, :381-385),
  each hidden when its service is null; `porter` null also hides import (:196-299).
  All its service fields are nullable except `campaignStore`, `streamClient` and `cache`
  (:35-111).
- `CampaignCreationPage` (`screens/campaign_creation_page.dart`): `playStyles` and
  `contentLimits` default to `false` in the constructor (~:29-30). `_playStyle` starts as
  `PlayStyle.rules` and `_campaignType` as `CampaignType.adventure` (:58-59). The type/style
  controls are only built `if (widget.playStyles)` (:187, :203) and the limits editor
  `if (widget.contentLimits)` (:212). The field doc says "false makes an adventure played with
  rules" (:42-44). `_limits` null means only the adults-only rule applies (:61-63).
  `_greeting` picks the primary NPC card's greeting (:65-67).

### 3. `DirectorModeStore` (`services/settings/director_mode_store.dart`)

- `class DirectorModeStore { DirectorModeStore(LocalDatabaseApi) }` (:14-17).
- `static String key(String campaignId) => 'director_mode:$campaignId'` (:20).
- `Future<bool> isOn(String campaignId)`: reads `getSetting<Object>`, returns `false` on
  `TypeError`/`FormatException`, otherwise `stored == true` (:24-34). Anything not exactly `true`
  (for example `'true'`, `1`, a map) reads as off.
- `Future<void> set(String campaignId, {required bool on})` → `putSetting(key, on)` (:37-38).
- It is not held by `AppServices`. Each of `OutlineService` (`services/outlines/outline_service.dart:85-89`),
  `NpcStateService` (`services/npc_state/npc_state_service.dart:164-167`), `JournalService`
  (`services/journal/journal_service.dart:90-94`) and `PlacesService`
  (`services/places/places_service.dart:193-198`) builds its own `DirectorModeStore(database)`
  and exposes it as `directorMode`; they share the value through the database.
- `CampaignDeleter.changesFor` deletes `DirectorModeStore.key(campaignId)` with the campaign
  (`services/campaigns/campaign_deleter.dart:17-27`). Global keys are not listed there.
- The UI: `DirectorModeSwitch` (`screens/widgets/director_mode.dart:5-46`) is a
  `MergeSemantics` row of title + explanation + `Switch(key: Key('director-mode'))`. Pages load
  the value in `initState`/load and write it with `set`, for example
  `screens/journal_page.dart:41, 53-62, 77-79, 124-127`.
- Tests (`test/director_mode_test.dart:91-146`, group "the setting"): off until set, kept across a
  second store on the same database ("as after a restart"), back off; each campaign's own; off for
  non-bool stored values (`'true'`, `1`, `{}`); services share it; not carried by an exported
  bundle (`CampaignPorter.export` bytes do not contain `director_mode`).

### 4. `StoryTextSizeStore`, the global-setting precedent (`services/settings/story_text_size_store.dart`)

- Same shape as `DirectorModeStore` but global: `static const key = 'story_text_size'` (:38),
  `load()` with the same exception fallback (:42-54), `save(int)` (:57-60). Its class doc states the
  global-setting rules used in the docs: "one setting of this device, used by every campaign …
  survives a restart … not part of any campaign: an exported bundle does not carry it, and deleting
  a campaign keeps it" (:28-31).
- `AppServices.storyTextSize` (:77-78) → `CampaignsPage` passes it as `textSize:` to
  `ConversationPage` (`main.dart:182`) and `ResumeCampaignPage` (`main.dart:218`), which forwards it
  (`resume_campaign_page.dart:101`, :402).
- `ConversationPage` loads it asynchronously in `initState` and applies it with `setState` unless
  the player already changed it (`screens/conversation_page.dart:152-173`); saves are fire-and-forget
  with errors swallowed (:178-186).
- Tests (`test/story_text_size_test.dart:52-75`): default with an empty `MemoryDatabase`, save then
  load on a new store, the key string is pinned (`expect(StoryTextSizeStore.key, 'story_text_size')`),
  and bad stored values fall back. Tests seed values with
  `MemoryDatabase()..settings[StoryTextSizeStore.key] = 150` (:160, also
  `test/play_screen_layout_test.dart:191`).
- `docs/platform-support.md:434-460` ("### Story text size") documents it, including the settings
  key and store path; `### Director mode` (:411-432) does the same for director mode.

### 5. Settings storage

- `LocalDatabaseApi.putSetting(String, Object)` / `getSetting<T>(String)`
  (`services/local_database_api.dart:19-21`); the real implementation is
  `services/local_database_io.dart:452-460`. `LocalChanges.deletedSettings` / `settings` let a
  transaction delete and write settings (:37-71).
- The same table also backs `LocalCacheStore` (`services/local_cache.dart:28-32`) and
  `LocalSettingsRepository` (`services/local_repositories.dart:48-51`).
- `CampaignPorter` reads only the default prompt settings keys from settings
  (`services/portable/campaign_porter.dart:393-396`); other settings are not exported.
- `test/support/memory_database.dart:8-53`: `MemoryDatabase.settings` is a public
  `Map<String, Object?>`; values are copied through JSON. An empty `MemoryDatabase` has no settings.

### 6. The Tools menu (`main.dart:265-272`, `:319-341`)

- `_ToolsMenu({required List<(String, VoidCallback)> entries})` builds
  `MenuAnchor(menuChildren: [for (label, onPressed) MenuItemButton(onPressed:, child: Text(label))],
  builder: TextButton.icon(Icons.handyman_outlined, 'Tools', minimumSize 48x48))`. The button
  toggles `controller.open()/close()`.
- It is placed `AlignmentDirectional.centerEnd` under `_MenuGrid`, after a `StorybookSpacing.small`
  gap. The class doc: "The support screens, behind one quiet 'Tools' button."
- The entries are all navigation actions today; there is no toggle-type entry anywhere in a menu.
  Toggle UI elsewhere: `Switch` in `DirectorModeSwitch`, `SwitchListTile` in
  `screens/widgets/content_limits_editor.dart:58`, `Switch` in
  `screens/character_sheet_builder_page.dart:503`. Menus with icons use
  `MenuItemButton(leadingIcon:)` (`screens/conversation_page.dart:606-610`, `_PlayAction.asMenuItem`).
- The app imports widgets from `package:material_ui/material_ui.dart` (`pubspec.yaml:20`,
  `material_ui: ^1.13.0`).
- Tests that open Tools: `test/main_menu_test.dart:115-128` (each of `_tools` absent before the tap,
  found once after; `_tools` = `['Crash reports', 'Turn events', 'Credits and licenses']`, :20),
  `:130-146` (Credits), `test/crash_reports_test.dart:291-311`, `test/turn_events_test.dart:360-378`.
  The 48-pixel and large-text tests check `_mainActions` + `'Tools'` at six sizes
  (`main_menu_test.dart:13-18, 22-29, 74-101`).

### 7. How tests construct the app

Sites that go through `AzeRpgApp` or `CampaignsPage` (all on an empty settings table today):

| File:line | Construction | What it checks |
|---|---|---|
| `test/main_menu_test.dart:38` | `AzeRpgApp(localDatabase: MemoryDatabase())` | main actions + Tools sizes, large text, title semantics, Tools entries, Credits, candlelight |
| `test/standalone_smoke_test.dart:8, :18` | same | 'Campaign settings', 'New campaign', 'Resume campaign', 'OpenRouter settings' shown |
| `test/storybook_theme_test.dart:587, :598` | same | theme; 'New campaign' and 'Resume campaign' shown (:604-605) |
| `test/app_services_test.dart:79` | `AzeRpgApp(services: _services(offline))` | `CampaignsPage.services` is the same object |
| `test/crash_reports_test.dart:292-297` | `MaterialApp(home: CampaignsPage(services: AppServices(offline, MemoryDatabase())))` | Tools › Crash reports opens |
| `test/turn_events_test.dart:361-366` | same | Tools › Turn events opens |
| `integration_test/first_launch_test.dart:122` | `AzeRpgApp(localDatabase: database)` (real DB, fresh smoke folder) | 'Resume campaign' shown |
| `integration_test/relaunch_test.dart:41-44` | same | taps 'Resume campaign', finds the smoke campaign |

- Every other widget test pumps its page directly (for example `CampaignCreationPage`,
  `ResumeCampaignPage`, `ConversationPage`) with the services and switches it wants, so those
  tests never read anything that `CampaignsPage` decides.
- No test taps 'New campaign' through the home screen; only `relaunch_test.dart:43` taps
  'Resume campaign' through it.
- `flutter_test_config.dart` and `test/support/app_storage.dart` set up test-wide storage (#391,
  memory note: tests once wiped real app data under `%APPDATA%`). `tools/check.ps1` runs
  `flutter pub get`, `dart format`, `flutter analyze`, `flutter test` with APPDATA/XDG_DATA_HOME
  pointed at a decoy folder and fails if a decoy changed (`tools/check.ps1:1-10`).

### 8. ADR conventions and where ADRs are linked

- Files: `docs/decisions/ADR-001-client-and-backend.md` … `ADR-012-srd-character-sheets.md`. Next is
  ADR-013.
- Format (ADR-012, ADR-011): `# ADR-0NN: Title Case Name`, `## Status` ("Accepted (YYYY-MM-DD).
  Issue [#N](https://github.com/mthous72/AzeRPG/issues/N)."), `## Context`, `## Decision`
  (numbered, bold lead-ins), `## Consequences` (bullets), optional `## Follow-up work`
  (ADR-011 :154). ADR-004 (MVP Boundaries) is the short form: Status / Decision / Consequences.
- No ADR index or table exists. Links are inline, e.g. ADR-012 from `CREDITS.md:22`,
  `docs/architecture/data-model.md:108`, `docs/architecture/domain-contracts.md:36`,
  `docs/architecture/srd-data-sources.md:5`, `docs/platform-support.md:161`; ADR-009/010 from
  `README.md:7, :127` and `docs/roadmap.md:17, :25`. `README.md:78` lists `docs/decisions/` as
  where decisions live.
- Feature-level user docs: `README.md:25-48` (feature bullets, including director mode at :39),
  `docs/platform-support.md` sections per feature (### Director mode :411, ### Story text size
  :434), `docs/product/mvp-scope.md`, `docs/product/user-journeys.md` (journeys start with creating
  a campaign and approving an outline, :10), `docs/product/campaign-engine.md:16` (links director
  mode). The offline smoke checklist (`docs/platform-support.md:615`) and
  `docs/android-device-smoke.md` walk through the home actions.

## Code References

- `client/lib/main.dart:24-49` - `main`/`startApp`, builds `AppServices.configured`
- `client/lib/main.dart:96-132` - `AzeRpgApp`, home and named routes
- `client/lib/main.dart:135-277` - `CampaignsPage` (stateless), all navigation and service hand-off
- `client/lib/main.dart:155-156` - `playStyles: true, contentLimits: true`
- `client/lib/main.dart:166-186` - `ConversationPage` construction after create
- `client/lib/main.dart:200-221` - `ResumeCampaignPage` construction
- `client/lib/main.dart:265-272` - Tools entries
- `client/lib/main.dart:319-341` - `_ToolsMenu`
- `client/lib/services/app_services.dart:70-78` - settings repository, default prompt settings, `storyTextSize`
- `client/lib/services/app_services.dart:101-184` - mode-dependent nullable services
- `client/lib/services/settings/director_mode_store.dart:14-39` - per-campaign bool store
- `client/lib/services/settings/story_text_size_store.dart:28-61` - global store precedent
- `client/lib/services/local_database_api.dart:19-21` - settings API
- `client/lib/services/campaigns/campaign_deleter.dart:17-27` - per-campaign settings removed on delete
- `client/lib/screens/campaign_creation_page.dart:42-48, 58-59, 187-212` - `playStyles`/`contentLimits` switches
- `client/lib/screens/resume_campaign_page.dart:35-111, 388-403` - nullable services, forwards to play
- `client/lib/screens/conversation_page.dart:152-186` - async load/save of a store in `initState`
- `client/lib/screens/widgets/director_mode.dart:5-46` - `DirectorModeSwitch`
- `client/test/director_mode_test.dart:91-146` - store tests
- `client/test/story_text_size_test.dart:52-75` - global store tests
- `client/test/main_menu_test.dart:13-146` - home + Tools tests
- `client/test/support/memory_database.dart:8-53` - `MemoryDatabase.settings`
- `docs/decisions/ADR-012-srd-character-sheets.md` - latest ADR, format reference
- `docs/platform-support.md:411-460` - per-setting doc sections

## Architecture Documentation

- **Composition root:** one `AppServices` per app run, built in `startApp` or `AzeRpgApp`, passed
  by constructor. No `InheritedWidget`, provider package or global singleton carries services; the
  only `InheritedWidget` in `lib/` is `_OpenBookScope` (`theme/open_book.dart:541`).
- **Hiding by null:** pages take optional services and omit the button or row when one is null.
  The mode decides some of them in `AppServices`; `CampaignsPage` passes the rest unchanged.
- **Device settings:** a small class per setting, wrapping `LocalDatabaseApi`, with a static key,
  a tolerant read that falls back to the default, and a plain write. Global ones are not exported
  and survive campaign deletion; per-campaign ones are removed by `CampaignDeleter`.
- **Async settings in widgets:** stateful pages read stores in `initState` and `setState` when the
  value arrives (`ConversationPage`, `JournalPage`). `ChangeNotifier` + `ListenableBuilder` is used
  for controllers (`OpenRouterConnectionController`, `ConversationController`,
  `CampaignSettingsForm`), not for settings stores.
- **Tests:** stores are tested against `MemoryDatabase`; "survives a restart" is tested as a second
  store on the same database. Whole-app tests use an empty `MemoryDatabase`.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md` - research for the
  only global device setting; describes `DirectorModeStore` as "the small-store pattern" and how
  `ConversationPage` got a settings store parameter.
- `thoughts/shared/research/2026-12-11-issue-424-play-screen-phone-overflow-research.md` - the play
  screen's `_MoreActions` menu (#424), relevant to #431's hiding.
- No document in `thoughts/` or `docs/` mentions simple mode, Advanced features, or epic #440.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md`
- `thoughts/shared/research/2026-12-10-issue-413-delete-campaigns-research.md` (settings removed
  with a campaign)

## Open Questions

1. **What does #430 itself hide when Advanced is off?** The issue says `CampaignsPage` "passes null
   services or false switches" when off, but also that "the other issues decide what each screen
   hides". Is #430 only the store, the toggle and the plumbing (the off state looks like today until
   #431-#436 land), or should it already pass nulls/false somewhere?
2. **Plumbing shape for later tickets.** Should the value reach screens as a plain `bool advanced`
   parameter decided in `CampaignsPage`, as null services, or as the store itself (like
   `textSize`) so screens such as the play screen can read it? `ResumeCampaignPage` re-forwards
   services to `ConversationPage`, so whatever is chosen must pass through it too.
3. **Live update.** `CampaignsPage` is stateless and pushes routes with values captured at push
   time. After the toggle changes, should the home rebuild at once (needs state or a listenable),
   and should screens already open be affected?
4. **Keeping today's tests on today's behavior.** Eight whole-app/home test sites (table in §7)
   start with an empty database, so they will start in simple mode. Should they seed
   `MemoryDatabase()..settings[AdvancedFeaturesStore.key] = true`, should `AzeRpgApp`/`AppServices`
   take an override, or should those tests assert the simple home instead? The integration tests
   use a real fresh database (`first_launch_test.dart:122`, `relaunch_test.dart:41`).
5. **Toggle widget in the Tools menu.** A `MenuAnchor` item that toggles (for example a checkbox
   or switch menu item) versus a menu entry that opens a small page/dialog with a `Switch` and an
   explanation, like `DirectorModeSwitch`. Does the menu stay open after toggling?
6. **Settings key name** (for example `advanced_features`) and whether the epic's "new install
   starts off" also means an existing install upgrading from today's build starts off (no migration
   to on for players who already have campaigns).
7. **Where ADR-013 is linked from**: README feature list, a new `docs/platform-support.md`
   section, `docs/product/mvp-scope.md`/`user-journeys.md`, or all of these.
8. **Simple-mode play style default vs `CampaignCreationPage`.** With `playStyles: false` the page
   creates an adventure played with **rules** (`campaign_creation_page.dart:42-44, 59`); the epic's
   simple default is **narrative**. ADR-013 records the default, but the change belongs to #432;
   confirm ADR-013 should state it ahead of that code.
