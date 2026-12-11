---
date: 2026-12-11T11:07:59-05:00
researcher: mhouston-motzengineering
git_commit: 8b8ad36efce98874c452ca229c86cd9e9ac1c80a
branch: feat/issue-434-key-before-campaign
repository: AzeRPG
topic: "Issue #434: connect the OpenRouter key before creating the first campaign"
tags: [research, codebase, openrouter, secure-key-store, provider-mode, campaign-creation, simple-mode, settings]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #434, connect the OpenRouter key before creating the first campaign

**Date**: 2026-12-11T11:07:59-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 8b8ad36efce98874c452ca229c86cd9e9ac1c80a
**Branch**: feat/issue-434-key-before-campaign
**Repository**: AzeRPG

## Research Question

[#434](https://github.com/mthous72/AzeRPG/issues/434), part of the Simple mode epic
[#440](https://github.com/mthous72/AzeRPG/issues/440): when no OpenRouter key is saved, **New
campaign** should first show a key step (the existing settings page or its form, in the
storybook look, with a short explanation and a link to get a key), then go straight on to
creation. The step is skipped when a key exists. It applies with Advanced features on or off.
The play screen's connect banner stays as a fallback.

The research covers: how the key is stored and checked, the provider modes (offline mode has no
key), the play screen's connect-banner path, how `/settings` is reached and tested, the New
campaign entry point, and the secure-storage fakes and app-data guards used in tests.

## Summary

- The key lives behind `SecureKeyStore` (`writeOpenRouterKey`, `readOpenRouterKey`,
  `deleteOpenRouterKey`). The app uses `FlutterSecureKeyStore`, and `AppServices.keyStore` holds
  one instance. There is no shared "has key" notifier. Each screen reads the store itself.
- Provider mode is fixed at build time: `ProviderMode { offline, direct }`, from
  `--dart-define=AZERPG_PROVIDER_MODE`, default `offline`. Only `direct` uses a key.
  `AppServices.mode` exposes it. The play screen treats "key missing" as `direct` mode with a
  null, empty or unreadable key.
- **New campaign** has exactly one entry point: the home `CampaignsPage` button, which calls
  `_openNewCampaign` (`client/lib/main.dart:176-192`). It pushes `CampaignCreationPage` with
  `advancedFeatures: services.advancedFeatures.isOn`. That page shows the #432 cards flow when
  Advanced is off, or the full wizard when it is on. Both end in `onCreated`, which pops the
  creation page and pushes `ConversationPage` with `playOpening: true`.
- `/settings` is a named route in `MaterialApp.routes` (`main.dart:130-133`). It builds
  `_OpenRouterSettingsRoute`, which owns an `OpenRouterConnectionController` and shows
  `OpenRouterSettingsPage(controller:)`. The page is an `OpenBook.pages` screen with the form
  inline. Save clears the field and shows a message. It does not pop or return anything.
- The page has no "get a key" link. `url_launcher` is not a dependency, and no OpenRouter web
  address appears in `client/lib` apart from the API base URL.
- When no key is saved, `ConversationPage` shows `_ConnectBanner`, disables sending and skips
  the opening. Its button pushes `/settings` and checks the key again when that route pops.
- Tests use `InMemorySecureKeyStore` or `FakeKeyStore` from `client/test/support/fakes.dart`,
  and a `MemoryDatabase`. `useIsolatedAppStorage` and the APPDATA decoy run in `tools/check.ps1`
  guard against touching real app data (#389/#391/#392). The existing home-level tests that tap
  **New campaign** build `AppServices` in offline mode.

## Detailed Findings

### Key storage

- `client/lib/services/secure_key_store.dart:3-9` defines `abstract interface class
  SecureKeyStore`. It has `writeOpenRouterKey(String)`, `readOpenRouterKey()` (returns
  `String?`) and `deleteOpenRouterKey()`.
- `FlutterSecureKeyStore` (`secure_key_store.dart:11-36`) wraps `FlutterSecureStorage` under
  the storage key `'openrouter_api_key'`. `write` trims the key and throws `ArgumentError` when
  it is empty.
- `AppServices` (`client/lib/services/app_services.dart:38-46`) takes an optional `keyStore`,
  which defaults to `FlutterSecureKeyStore()`, and exposes it as `keyStore` (`:61`).
  `openRouterClient` (`:99-104`) reads the key from the same store.
- `OpenRouterConnectionController`
  (`client/lib/services/openrouter_connection_controller.dart:20-136`) is a `ChangeNotifier`
  with these members:
  - `load()` sets `hasKey` from a non-empty stored key. A read failure sets status
    `storageError`, with the message "Secure key storage is not available on this device".
  - `saveKey()` returns a `bool`. An empty key sets "Enter a non-empty OpenRouter key", and a
    storage failure sets `storageError`.
  - `deleteKey()` and `testConnection()`.
  - `status` (`OpenRouterKeyStatus`), `errorMessage` and `hasKey`.
  - The settings route creates the controller and disposes it with the route. Nothing global
    notifies other screens when the key changes.

### Provider mode

- `client/lib/services/provider_mode.dart:4-23` defines `enum ProviderMode { offline, direct }`.
  `parse` maps anything other than `'direct'` to `offline`. `configuredProviderMode` comes from
  `String.fromEnvironment('AZERPG_PROVIDER_MODE', defaultValue: 'offline')`.
- `AppServices.configured` parses it (`app_services.dart:49-53`), and `AppServices.mode`
  (`:55`) exposes it.
- In offline mode `modelCatalog`, `campaignModelSettingsService`, `characterGenerator` and
  `cardRepairer` are null (`app_services.dart:109`, `:138`, `:182`, `:188`), and no network
  call is made. Offline turns never read the key.
  `client/test/credential_boundaries_test.dart` covers this: "offline mode never reading the
  key" (docs/operations/testing-strategy.md:56).
- Release builds (`tools/check.ps1 -Release`) are `direct`. Plain `flutter test` and the
  integration tests run offline unless a test builds services in direct mode.

### Play screen connect banner (`client/lib/screens/conversation_page.dart`)

- `_connected` (`:156`) is a `bool?`, where null means unchecked or nothing to check. `_direct`
  (`:159`) is `widget.streamClient.mode == ProviderMode.direct`.
- `_start` (`:244-247`) waits for `_checkConnection()` and the history reload, then calls
  `_maybePlayOpening()`.
- `_maybePlayOpening` (`:251-255`) starts the opening only when `_connected != false`.
- `_checkConnection` (`:259-272`) does nothing unless the mode is direct and a key store was
  given. Otherwise a null, blank or unreadable key counts as not connected.
- `_openSettings` (`:282-286`) calls `pushNamed('/settings')`. After the pop it checks the key
  again and retries the opening.
- In the build (`:601-602`), `_ConnectBanner` (`:882-902`, keys `connect-openrouter` and
  `connect-openrouter-settings`) replaces the turn-error banner. Sending is disabled while
  `_connected == false` (`:608`).
- `_recheckAfterFailure` (`:275-279`) checks the key again after a failed turn. That is the
  fallback for a key that was deleted or rejected later.
- Home passes `keyStore: services.keyStore` to `ConversationPage` (`main.dart:209`).

### New campaign entry point and creation

- On the home screen, `CampaignsPage._buildHome` (`main.dart:269-316`) puts "New campaign"
  first in `_MenuGrid`. The button is the same with Advanced features on or off.
- `_openNewCampaign` (`main.dart:176-192`) is synchronous. It pushes a `MaterialPageRoute` to
  `CampaignCreationPage` with these arguments:
  - `campaignStore`, `characterGenerator` and `cardRepairer`
  - `playStyles: true` and `contentLimits: true`
  - `advancedFeatures: services.advancedFeatures.isOn`
  - `onCreated`, which remembers the campaign in `CampaignListCache`, pops with the **home**
    `context` (which pops the top route, the creation page) and calls `_openConversation`.
- `_openConversation` (`main.dart:194-215`) pushes `ConversationPage(..., keyStore:
  services.keyStore, playOpening: true, advancedFeatures: ...)`.
- `CampaignCreationPage` (`client/lib/screens/campaign_creation_page.dart`) has two builds:
  - `_simple()` (`:285-347`) is the #432 cards flow. Its keys include `simple-character`,
    `simple-add-npc` and `simple-play`. `_play` (`:250-277`) creates a narrative adventure.
  - `_advanced()` (`:350+`) is the wizard. `_create` is at `:133-162`.
  - Both call `widget.onCreated(campaign)`.
- `ResumeCampaignPage` has no New campaign entry point.

### Routing and `/settings`

- `AzeRpgApp` (`main.dart:113-135`) builds a plain `MaterialApp` with
  `home: CampaignsPage(services: _services)` and the routes `'/campaigns'` and `'/settings'`.
  There is no go_router and no `onGenerateRoute`.
- `/settings` is opened from the home "OpenRouter settings" button (`main.dart:288-292`) and
  from the play screen's connect banner (`conversation_page.dart:283`).
- `_OpenRouterSettingsRoute` (`main.dart:398-430`) creates the controller from
  `services.keyStore` and `services.openRouterClient` and disposes it with the route.

### `OpenRouterSettingsPage` (`client/lib/screens/openrouter_settings_page.dart`)

- It is a StatefulWidget constructed as `OpenRouterSettingsPage({super.key, required
  controller})` (`:8-14`). It calls `controller.load()` in `initState` and shows a spinner page
  until the load finishes (`:87-92`).
- `OpenBook.pages(title: 'OpenRouter settings', left: [...], right: [...])` (`:97-153`).
  - `left` holds the storage sentence, an obscured `TextField` with a reveal toggle,
    `FilledButton` "Save key" (enabled when the field is not blank), `OutlinedButton` "Test
    connection" and `TextButton` "Delete key". Test and Delete are disabled when no key is
    saved or a test is running. An `ErrorText` shows the controller's error.
  - `right` holds the browser-storage caveat.
- `_save` (`:52-59`) clears the field on success and shows "OpenRouter key saved securely on
  this device" with `context.showMessage`. It never pops.
- The page uses `StorybookSpacing` from `theme/storybook_theme.dart` and `ErrorText` and
  `showMessage` from `screens/widgets/messages.dart`.
- `docs/design/storybook-theme.md:30` lists OpenRouter settings among the `OpenBook` screens.

### Links and the clipboard

- `client/pubspec.yaml` has no `url_launcher`. Its runtime dependencies are
  `flutter_secure_storage`, `http`, `file_picker`, `path`, `path_provider`, `sqflite`,
  `sqflite_common_ffi`, `material_ui`, `archive` and `crypto`.
- `Clipboard.setData` is already used to copy text in `crash_reports_page.dart:35` and
  `turn_events_page.dart:37`.

### Advanced features store

- `AdvancedFeaturesStore` (`client/lib/services/settings/advanced_features_store.dart:15`) is a
  `ChangeNotifier` that `AppServices.advancedFeatures` holds (`app_services.dart:83-84`).
  `startApp` loads it, and `CampaignsPage.initState` loads it again (`main.dart:154`).
- Pages get a bool snapshot of the setting when they are opened.

### Tests, fakes and app-data guards

- `client/test/support/fakes.dart`:
  - `MemoryStorage extends FlutterSecureStorage` (`:51`)
  - `FakeKeyStore implements SecureKeyStore` (`:81`), with `.failing()`, `readError`,
    `writeError` and a `reads` counter
  - `InMemorySecureKeyStore` (`:316-334`)
  - `seedLocalCampaign(LocalDatabase)` (`:290`)
- Tests build services as `AppServices(mode: ..., database: MemoryDatabase(), keyStore:
  InMemorySecureKeyStore())` (`client/test/app_services_test.dart:46-47`,
  `client/test/advanced_features_test.dart:304-307`). `app_services_test.dart` also builds
  direct-mode services and uses `package:http/testing.dart` `MockClient`.
- `advanced_features_test.dart:299-331` ("carries the setting") pumps
  `MaterialApp(home: CampaignsPage(services:))` with **offline** services. It taps "New
  campaign", reads `CampaignCreationPage.advancedFeatures`, and uses a fixed-pump `settle()`
  because some pages keep loading.
- `client/test/openrouter_settings_page_test.dart` pumps `OpenRouterSettingsPage` with a
  controller over `InMemorySecureKeyStore` and `FakeOpenRouterClient`. It covers Save (`:15-48`),
  Test and Delete (`:49-79`), and a failing store (`:97`).
- `client/test/play_connection_test.dart` covers these cases with a stand-in `/settings` route:
  - no key: the banner shows (`:64`)
  - the settings route closes without a key, and play stays blocked (`:84`)
  - a key is saved, and play works as before (`:97`)
  - a turn fails for a missing key, and the banner shows (`:106`)
  - no key store, so nothing is checked (`:123`)
  - an offline build shows the placeholder notice (`:130`)
- `client/test/campaign_opening_page_test.dart:169` checks that with no key the opening waits
  for the banner's settings round trip.
- `client/test/campaign_from_cards_test.dart` drives the simple creation page directly with
  `pickFile:` and asserts the `onCreated` campaign. No widget test goes from home through
  creation to `ConversationPage`.
- App-data guards:
  - `client/test/support/app_storage.dart:95` `useIsolatedAppStorage` mocks `path_provider`
    to a temp folder.
  - `checkIsolatedFolder` (`:19`) refuses a folder inside the real APPDATA or XDG root (#389).
  - `tools/check.ps1:153-188` runs `flutter test` with `APPDATA` and `XDG_DATA_HOME` pointed at
    a stand-in folder of decoy files. The run fails if any decoy changes (#391).
- `tools/check.ps1` (default) runs `flutter pub get`, `dart format --set-exit-if-changed`,
  `flutter analyze`, then `flutter test` inside the APPDATA stand-in.

### Docs that describe the key flow

- `README.md:17` and `:124` say to save the key in **OpenRouter settings**. Until a key is
  saved, the play screen says play needs OpenRouter.
- `docs/platform-support.md:19-26` describes the same behaviour in the provider-mode section.
- `docs/android-device-smoke.md:23-34`:
  - Step 2 runs **New campaign → Import** with networking off.
  - Step 5 later saves and tests the key in **OpenRouter settings**.
- `docs/decisions/ADR-013-simple-mode.md` lists the simple path as "Save an OpenRouter key,
  import your character card, ...". Under Follow-up work it lists "#434: the OpenRouter key
  first", which is not yet marked done.

## Code References

- `client/lib/services/secure_key_store.dart:3-36`: `SecureKeyStore`, `FlutterSecureKeyStore`
- `client/lib/services/provider_mode.dart:4-23`: `ProviderMode`, build-time mode
- `client/lib/services/app_services.dart:38-61`: `mode`, `keyStore`
- `client/lib/services/openrouter_connection_controller.dart:20-136`: the controller
- `client/lib/screens/openrouter_settings_page.dart:8-155`: the settings page
- `client/lib/main.dart:125-134`: `MaterialApp` and its routes
- `client/lib/main.dart:176-215`: `_openNewCampaign`, `_openConversation`
- `client/lib/main.dart:398-430`: `_OpenRouterSettingsRoute`
- `client/lib/screens/conversation_page.dart:156-286`: the key check, the opening gate and
  `_openSettings`
- `client/lib/screens/conversation_page.dart:601-608`, `:882-902`: the connect banner
- `client/lib/screens/campaign_creation_page.dart:280-347`: the simple/advanced split and
  `_simple()`
- `client/test/support/fakes.dart:81`, `:316`: key-store fakes
- `client/test/advanced_features_test.dart:299-331`: the home → New campaign test pattern
- `client/test/play_connection_test.dart:64-140`: banner tests
- `tools/check.ps1:153-188`: the APPDATA decoy guard

## Architecture Documentation

- Every screen gets its services through constructor arguments taken from `AppServices` on
  `CampaignsPage`. Only the OpenRouter settings screen is opened by name.
- Settings that screens need are passed as snapshots, such as `advancedFeatures: bool`.
  Capabilities a mode lacks are passed as null services.
- The key is checked lazily. Each consumer (the settings controller, the play screen, the
  OpenRouter client) reads `SecureKeyStore` when it needs the key.
- Screens use `OpenBook.pages` for the storybook look and `StorybookSpacing` for spacing.
  Messages go through `context.showMessage`.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-10-issue-389-openrouter-key-windows-plan.md`: the Windows
  key-storage work and the app-data incident that led to the test guards.
- `thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md` and the matching
  research: how OpenRouter settings moved into `OpenBook`.
- `thoughts/shared/plans/2026-12-11-issue-432-campaign-from-cards-plan.md`: the simple
  creation flow this step comes before.
- `thoughts/shared/plans/2026-12-11-issue-431-simple-play-screen-plan.md`: the play screen
  keeps the banners in simple mode.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- `thoughts/shared/research/2026-12-11-issue-432-campaign-from-cards-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`

## Open Questions

1. Should the key step reuse `OpenRouterSettingsPage` with options, or use a new page that
   shares the form?
2. Where should the step be inserted: in `_openNewCampaign` on the home screen, or inside
   `CampaignCreationPage`?
3. What should "a link to get a key" be, given that the app has no `url_launcher`: a new plugin,
   or a copyable address?
4. What should the step show when secure storage cannot be read: the step with its storage
   error, or straight to creation?
5. In the step, should Test connection and Delete key be shown, and must the key be tested
   before the player continues?
6. How far can a widget test go from home through the key step and creation to play without
   real card files or network?
7. Which docs change: ADR-013, the README, `platform-support.md`, `android-device-smoke.md`?
