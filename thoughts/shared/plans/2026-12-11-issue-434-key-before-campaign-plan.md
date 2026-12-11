# Connect the OpenRouter Key Before the First Campaign (#434) Implementation Plan

## Overview

When a direct-mode build has no OpenRouter key saved, **New campaign** first shows a key step.
The step reuses `OpenRouterSettingsPage` in the storybook look and adds a short explanation and
a way to get a key. **Save and continue** replaces the step with the creation page. When a key is
already saved, or the build is offline, New campaign goes straight to creation. This works the
same with Advanced features on or off. The play screen's connect banner stays as the fallback.

Issue: [#434](https://github.com/mthous72/AzeRPG/issues/434). Epic:
[#440](https://github.com/mthous72/AzeRPG/issues/440). Research:
`thoughts/shared/research/2026-12-11-issue-434-key-before-campaign-research.md`.

## Current State Analysis

- **New campaign has one entry point.** `_openNewCampaign` (`client/lib/main.dart:176-192`)
  synchronously pushes `CampaignCreationPage`. Its `onCreated` pops the creation page using the
  home `context` and pushes `ConversationPage` with `playOpening: true`.
- **The key is stored behind `SecureKeyStore`** (`client/lib/services/secure_key_store.dart`),
  and `AppServices.keyStore` holds one instance. There is no shared "has key" check. The play
  screen has its own check (`conversation_page.dart:259-272`): in direct mode, a blank or
  unreadable key counts as missing.
- **The provider mode is fixed at build time.** `AppServices.mode` is `offline` or `direct`
  (`provider_mode.dart`). Offline builds never read the key.
- **`/settings` is a named route.** It builds `_OpenRouterSettingsRoute` (`main.dart:398-430`),
  which owns an `OpenRouterConnectionController`. `OpenRouterSettingsPage`
  (`screens/openrouter_settings_page.dart`) is an `OpenBook.pages` screen. Save shows a message
  and stays on the page. Test and Delete are disabled while no key is saved.
- **There is no "get a key" link.** `url_launcher` is not a dependency. `Clipboard.setData` is
  already used by the Crash reports and Turn events screens.
- **The fallback works today.** With no key, `ConversationPage` shows `_ConnectBanner`, skips the
  opening and disables sending. Its button pushes `/settings` and rechecks when the route pops.
- **Test infrastructure:**
  - Key-store fakes in `test/support/fakes.dart`: `InMemorySecureKeyStore` and `FakeKeyStore`
    (`reads` counter, `.failing()`).
  - `MemoryDatabase` and `withAdvancedFeatures()`.
  - The home → New campaign test pattern with fixed-pump `settle()`
    (`advanced_features_test.dart:299-331`). It runs in offline mode, so this change does not
    affect it.
  - `check.ps1` runs `flutter test` against an APPDATA decoy folder.

## Desired End State

On a fresh direct-mode install:

1. The player taps **New campaign**.
2. The **Connect OpenRouter** book page appears. It explains why a key is needed, shows
   `openrouter.ai/keys` with a **Copy link** button, and has the key field and **Save and
   continue**.
3. Saving replaces the page with the creation page: simple cards or the Advanced wizard,
   according to the switch. Back from creation returns home, not to the key step.
4. Creating the campaign opens the play screen. The key check passes, so there is no connect
   banner and the opening plays.

When a key is already saved, or the build is offline, step 2 never appears.

**OpenRouter settings**, opened from the home screen, looks as it does today, plus the same "get
a key" line.

Verified by the new widget tests in `client/test/key_before_campaign_test.dart`, the extended
`client/test/openrouter_settings_page_test.dart`, and `pwsh -NoProfile -File tools/check.ps1`.

### Key Discoveries:

- `onCreated` in `_openNewCampaign` pops whatever route is on top (`main.dart:187`). If the key
  step is replaced by the creation route with `pushReplacement`, that pop still removes the
  creation page and leaves home underneath.
- `ConversationPage._start` reads the key store before it plays the opening
  (`conversation_page.dart:244-255`). A key saved in the step is therefore seen without any new
  wiring.
- `OpenRouterConnectionController.load()` already turns a read failure into the "Secure key
  storage is not available on this device" error that the page shows
  (`openrouter_connection_controller.dart:41-53`).
- `FakeKeyStore.reads` can prove that offline mode never reads the key
  (`test/support/fakes.dart:81-110`).

## What We're NOT Doing

- No change to the play screen's connect banner, its tests, or `_checkConnection`. The banner is
  the fallback for a key that is deleted or rejected later.
- No model picker and no model change. Simple mode keeps `openai/gpt-4o-mini`.
- No new dependency. In particular, no `url_launcher`.
- No forced **Test connection** before continuing. No key validation beyond "not blank".
- No change to Resume campaign, campaign import or the home layout (#435 owns the simple home).
- No change to provider-mode selection (#438).

## Implementation Approach

The gate goes in the single entry point, `_openNewCampaign`, because only the home knows the
provider mode and the key store. The step reuses the settings page through an optional
`onSaved` callback. With `onSaved` set, the page runs in "key step" form: a different title, an
explanation, **Save and continue**, and no Test or Delete. The settings route widget gains the
same optional callback, so the controller's lifecycle stays where it is. A small extension on
`SecureKeyStore` provides the boolean check.

## Phase 1: Key Step Before Creation

### Overview

This phase adds the key-step form of the settings page, the "get a key" line, the gate in
`_openNewCampaign`, and the tests.

### Changes Required:

#### 1. A shared key check

**File**: `client/lib/services/secure_key_store.dart`
**Changes**: Add an extension used by the home gate. A read failure counts as "no key", which
matches the play screen.

```dart
extension OpenRouterKeyPresence on SecureKeyStore {
  /// Whether a non-blank OpenRouter key is saved. A key that cannot be read
  /// counts as missing, as on the play screen: no turn could use it.
  Future<bool> hasOpenRouterKey() async {
    try {
      final key = await readOpenRouterKey();
      return key != null && key.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
```

#### 2. The settings page's key-step form and the "get a key" line

**File**: `client/lib/screens/openrouter_settings_page.dart`
**Changes**:

- Add a public constant `openRouterKeysUrl = 'https://openrouter.ai/keys'`.
- Add an optional `final VoidCallback? onSaved;` to the constructor. When it is non-null, the
  page is the key step:
  - Title: `'Connect OpenRouter'`. Otherwise the title stays `'OpenRouter settings'`.
  - The first child of `left` is an explanation: `'AzeRPG tells your story with an AI model on
    OpenRouter. Save your OpenRouter key once, then build your campaign.'` It is followed by
    `StorybookSpacing.medium` and then the existing storage sentence.
  - The save button reads `'Save and continue'`, with key `Key('openrouter-key-step-save')`.
  - Test connection and Delete key are not built. No key exists yet, so both would be disabled.
  - `_save`: on success, if `onSaved` is set, call it and return without the snackbar or
    clearing the field. The next page is the feedback. Failure keeps today's message and
    `ErrorText`.
- In both forms, add a "get a key" row under the storage sentence:
  - the text `'No key yet? Create one at openrouter.ai/keys.'`
  - a `TextButton.icon` with key `Key('openrouter-copy-keys-link')`, icon `Icons.copy`, label
    `'Copy link'`. It calls `Clipboard.setData(const ClipboardData(text: openRouterKeysUrl))`,
    then `_showMessage('Link copied. Open it in your browser.')`.
- Keep `OpenBook.pages`, `StorybookSpacing` and the existing widget types, so the storybook
  look is unchanged.

#### 3. The route wrapper passes `onSaved`

**File**: `client/lib/main.dart`
**Changes**: `_OpenRouterSettingsRoute({required this.services, this.onSaved})` passes `onSaved`
to `OpenRouterSettingsPage`. The `/settings` route is unchanged and has no `onSaved`.

#### 4. The gate in `_openNewCampaign`

**File**: `client/lib/main.dart`
**Changes**:

- Extract `MaterialPageRoute<void> _creationRoute(BuildContext context)` from the current body.
  The arguments and `onCreated` are unchanged.
- Make `_openNewCampaign` async, guarded against a double tap:

```dart
bool _openingNewCampaign = false;

Future<void> _openNewCampaign(BuildContext context) async {
  if (_openingNewCampaign) return;
  _openingNewCampaign = true;
  try {
    final navigator = Navigator.of(context);
    // Offline builds never use a key (ADR-013, #434).
    final needsKey = services.mode == ProviderMode.direct &&
        !await services.keyStore.hasOpenRouterKey();
    if (!context.mounted) return;
    if (!needsKey) {
      unawaited(navigator.push(_creationRoute(context)));
      return;
    }
    unawaited(navigator.push(MaterialPageRoute<void>(
      builder: (_) => _OpenRouterSettingsRoute(
        services: services,
        onSaved: () =>
            unawaited(navigator.pushReplacement(_creationRoute(context))),
      ),
    )));
  } finally {
    _openingNewCampaign = false;
  }
}
```

- The button's `onPressed` becomes `() => unawaited(_openNewCampaign(context))`.
- Import `services/provider_mode.dart` if it is not already imported.

#### 5. Tests

**File**: `client/test/key_before_campaign_test.dart` (new)
**Setup**:

- `pumpHome({required ProviderMode mode, required SecureKeyStore keyStore, MemoryDatabase?
  database})` builds `AppServices(mode:, database: database ?? MemoryDatabase(), keyStore:,
  httpClient: MockClient((_) async => http.Response('', 503)))`. It uses a 1280x800 view and
  pumps `MaterialApp(home: CampaignsPage(services:))`. `addTearDown(services.close)` closes it.
- The fixed-pump `settle()` follows `advanced_features_test.dart`.
- No real storage is used: `MemoryDatabase`, the in-memory or fake key stores, and `MockClient`.
  No `path_provider` or `FlutterSecureStorage` is touched.

**Cases**:

1. **No key, direct mode: key step → creation → play.**
   - Tap New campaign. `OpenRouterSettingsPage` shows "Connect OpenRouter", the explanation and
     `openrouter-copy-keys-link`. There is no `CampaignCreationPage`, and Test connection and
     Delete key are absent.
   - Enter `sk-or-test`, tap `openrouter-key-step-save` and settle. `CampaignCreationPage` shows
     with `advancedFeatures == false`, no `OpenRouterSettingsPage` remains, and the store holds
     `sk-or-test`.
   - Create a campaign through `services.campaignStore`: `saveCharacter` for a user and an NPC,
     then `createCampaign`, as in `seedLocalCampaign`. Call the visible page's
     `onCreated(campaign)` and settle. `ConversationPage` shows and
     `find.byKey(const Key('connect-openrouter'))` finds nothing.
2. **Back from creation goes home.** Same start, then save. Pop the creation page. The home
   "New campaign" button is visible and no `OpenRouterSettingsPage` is on the stack.
3. **Back out of the key step.** Pop it without saving. Home shows, no creation page was
   pushed, and the store is still empty.
4. **Key saved, direct mode.** `InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-test')`. Tap
   New campaign: `CampaignCreationPage` shows directly and no `OpenRouterSettingsPage` exists.
5. **Offline mode, no key.** `FakeKeyStore()`. Tap New campaign: `CampaignCreationPage` shows
   directly and `keyStore.reads == 0`.
6. **Advanced on, no key, direct mode.** `withAdvancedFeatures()`. The key step shows first.
   After save, `CampaignCreationPage.advancedFeatures` is `true`.
7. **Unreadable storage.** `FakeKeyStore.failing()` in direct mode. The key step shows with
   "Secure key storage is not available on this device". Save fails with the same error and the
   creation page is not pushed.

**File**: `client/test/openrouter_settings_page_test.dart`
**Changes**: Add these tests:

- The plain page still shows "OpenRouter settings", Save key, Test connection and Delete key,
  plus the copy-link row.
- With `onSaved`, the page shows "Connect OpenRouter" and "Save and continue" and has no Test or
  Delete. A successful save calls `onSaved` once and shows no snackbar.
- Copy link writes `openRouterKeysUrl` to the clipboard. Capture `Clipboard.setData` with
  `tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
  ...)` and reset it in `addTearDown`. "Link copied" shows.

**File**: `client/test/secure_key_store_test.dart` (new, or appended to an existing key-store
test if one exists)
**Changes**: `hasOpenRouterKey()` is false for null, `''` and `'   '`, true for a key, and
false when the read throws (`FakeKeyStore.failing()`).

### Success Criteria:

#### Automated Verification:

- [x] Format, analyze and tests pass: `pwsh -NoProfile -File tools/check.ps1`
- [x] The new tests pass: `flutter test test/key_before_campaign_test.dart
  test/openrouter_settings_page_test.dart` (in `client/`)
- [x] Existing tests are unchanged and pass, in particular `advanced_features_test.dart`,
  `play_connection_test.dart`, `campaign_opening_page_test.dart`, `main_menu_test.dart` and
  `storybook_theme_test.dart`
- [x] The APPDATA decoy check in `check.ps1` reports no change

#### Manual Verification:

- [ ] Direct build (`-ProviderMode direct` or a release build), no key: New campaign shows
  Connect OpenRouter on the open book. Copy link puts `https://openrouter.ai/keys` on the
  clipboard. Save and continue opens creation. A created campaign opens and plays with no
  connect banner.
- [ ] With a key saved, New campaign goes straight to creation.
- [ ] Offline build: New campaign goes straight to creation.
- [ ] On a narrow phone, the key step fits on the book page without overflow.

**Implementation Note**: After automated verification passes, pause for manual confirmation
before Phase 2.

---

## Phase 2: Docs

### Overview

Describe the new first-run behavior wherever the key flow is documented.

### Changes Required:

#### 1. ADR-013

**File**: `docs/decisions/ADR-013-simple-mode.md`
**Changes**:

- **Decision 2:** add that, in direct mode with no key saved, **New campaign** first shows
  **Connect OpenRouter**, the OpenRouter settings page in key-step form. It has a short
  explanation, the `openrouter.ai/keys` address with **Copy link**, and **Save and continue**.
  Saving goes straight to creation. The step is skipped when a key is saved and never shown
  offline. It applies with Advanced on too, and the play screen's connect banner stays as the
  fallback.
- **Consequences:** add one bullet saying the key step has no Test connection, and that a
  rejected key still surfaces through the play screen's banner and error messages.
- **Follow-up work:** mark #434 "(done)" and give a one-line summary.

#### 2. README and platform support

**File**: `README.md` (`:17`, `:124`), `docs/platform-support.md` (`:22-26`)
**Changes**: State that in `direct` mode with no key, **New campaign** asks for the key first
(**Connect OpenRouter**). Keep the existing sentence that the play screen says play needs
OpenRouter, reworded as the case of a key that is missing later.

#### 3. Android device smoke

**File**: `docs/android-device-smoke.md`
**Changes**:

- Step 2: in a direct (release) build with no key, **New campaign** first shows **Connect
  OpenRouter**. Saving a key needs no network: enter it, choose **Save and continue**, then
  **Import**.
- Step 5: becomes "Open **OpenRouter settings** and choose **Test connection**".
- The offline-build note: New campaign goes straight to creation.

### Success Criteria:

#### Automated Verification:

- [x] `pwsh -NoProfile -File tools/check.ps1` still passes

#### Manual Verification:

- [ ] The docs read consistently: README, platform support, the smoke checklist and ADR-013
  describe the same flow

---

## Testing Strategy

### Unit Tests:

- `hasOpenRouterKey()` for null, blank, present and throwing reads.

### Widget Tests:

- Home in direct mode with no key: key step → Save and continue → creation → `onCreated` →
  play screen with no connect banner.
- Home in direct mode with a key: straight to creation.
- Home in offline mode: straight to creation, and the key is never read.
- Advanced on: the key step comes before the wizard.
- Back from the key step or from creation returns home.
- Unreadable storage shows the storage error in the step.
- Settings page: the plain form is unchanged, the key-step form, and Copy link.
- All tests use `MemoryDatabase`, `InMemorySecureKeyStore` or `FakeKeyStore` and `MockClient`.
  None touches `%APPDATA%` or platform secure storage (#389/#391/#392).

### Manual Testing Steps:

1. Build direct (`tools/check.ps1 -Release`) on Windows. Delete the key in OpenRouter settings,
   then tap New campaign: Connect OpenRouter shows.
2. Copy link, paste it in a browser: the OpenRouter keys page opens.
3. Save a real key, import a card, tap Play: the opening streams and no banner shows.
4. Go home and tap New campaign again: creation opens directly.

## Performance Considerations

One secure-storage read per New campaign tap, in direct mode only. It is negligible.

## Migration Notes

None. An install that already has a key never sees the step.

## Decisions Made Autonomously

1. **Reuse the settings page?** Choice: yes. `OpenRouterSettingsPage` gets an optional `onSaved`
   that switches it to the key-step form. Why: the issue asks for the existing form, and this
   keeps one look and one error path. Revisit if: the step grows into multi-step onboarding.
2. **Where is the gate?** Choice: `CampaignsPage._openNewCampaign`, then `pushReplacement` to
   creation. Why: it is the only entry point, and `onCreated`'s pop still lands on home.
   Revisit if: #435 or #436 adds a second way to start a campaign. Then share the check.
3. **What is the "get a key" link?** Choice: the visible `openrouter.ai/keys` and a **Copy link**
   button using `Clipboard`. Why: `url_launcher` would add a native plugin, an Android
   `<queries>` entry and release risk. Revisit if: the pilot (#252) shows players struggle. Then
   add `url_launcher` in its own issue.
4. **Which builds show it?** Choice: direct mode only, and only with no readable non-blank key.
   Offline builds never read the key. Why: offline turns use no key. Revisit if: #438 adds a
   runtime mode switch.
5. **What if storage is unreadable?** Choice: show the step with the controller's storage error.
   Saving fails, so creation is not reached. Why: this matches the play screen's "unreadable
   counts as missing". Revisit if: there are spurious read failures on some platform.
6. **Test the key before continuing?** Choice: no. A key only has to be non-blank. Why: the issue
   says save, then go straight on, and setup stays possible offline. The banner is the fallback
   for a rejected key. Revisit if: many first openings fail on mistyped keys.
7. **Which modes?** Choice: Advanced on and off. Why: the issue allows both, and the Advanced
   wizard's generator also needs the key. Revisit if: Advanced users want to set up without a
   key.
8. **How far do the tests go?** Choice: the real home, through the key step, into creation.
   Then a campaign from `services.campaignStore` and the page's real `onCreated` lead to
   `ConversationPage` with no `connect-openrouter`. Tests use `MockClient` (503), `MemoryDatabase`
   and fake key stores. Why: the picker can't be injected from home, and card import is
   already tested. Revisit if: #435 makes the picker injectable.
9. **Wording and keys?** Choice: "Connect OpenRouter", a two-sentence explanation, "Save and
   continue", and the keys `openrouter-key-step-save` and `openrouter-copy-keys-link`. Why:
   plain simple-mode copy and stable test hooks. Revisit if: the pilot copy review changes it.
10. **Which docs?** Choice: ADR-013 (decision 2, Consequences, #434 marked done), README,
    `platform-support.md` and `android-device-smoke.md` (its step order). Why: these describe
    the key flow today. Revisit if: #435 rewrites them for the simple home.

## References

- Issue: [#434](https://github.com/mthous72/AzeRPG/issues/434); epic
  [#440](https://github.com/mthous72/AzeRPG/issues/440)
- Research: `thoughts/shared/research/2026-12-11-issue-434-key-before-campaign-research.md`
- ADR: `docs/decisions/ADR-013-simple-mode.md`
- Entry point: `client/lib/main.dart:176-192`, `:398-430`
- Settings page: `client/lib/screens/openrouter_settings_page.dart:52-153`
- Fallback banner: `client/lib/screens/conversation_page.dart:244-286`, `:601-608`
- Test patterns: `client/test/advanced_features_test.dart:299-331`,
  `client/test/support/fakes.dart:81`, `:290`, `:316`
