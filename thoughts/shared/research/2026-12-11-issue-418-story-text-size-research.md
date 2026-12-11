---
date: 2026-12-11T06:37:32-05:00
researcher: mhouston-motzengineering
git_commit: 00ad9dda3965265b87d5a302b056510789062960
branch: feat/issue-418-story-text-size
repository: AzeRPG
topic: "Issue #418: adjust the story text size on the play screen"
tags: [research, codebase, conversation_page, text-scale, settings, shortcuts, accessibility]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #418, adjust the story text size on the play screen

**Date**: 2026-12-11T06:37:32-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 00ad9dda3965265b87d5a302b056510789062960 (main at #417 merge)
**Branch**: feat/issue-418-story-text-size
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

Issue #418 asks for a **Text size** control on the play screen (one tap away). It scales the transcript (narration, player turns, check results, warnings) and the input line. The range is a few fixed steps (for example 80% to 200%) plus Reset. The setting stacks with the system text size, is saved per device for all campaigns, and has Ctrl + / Ctrl = / Ctrl − / Ctrl 0 on desktop, which must work while the input has focus. The layout must hold at the largest step on a phone, the control needs screen-reader labels, and size changes are announced. Tests are listed in the issue.

Binding decisions: only the transcript and the input line change size (not the app bar, banners or side panels); the control is on the play screen only; desktop shortcuts are included.

Paths below are relative to `client/` unless stated otherwise.

## Summary

- `screens/conversation_page.dart` (753 lines) is a stock `Scaffold` + `AppBar('Play')` with up to 10 `IconButton` actions (:305-368). The body is a `Column`; the transcript is `_MessageList`, an `Expanded` `ListView.builder` (:411, :433-487); the input is `_Composer` (:701-730). The page does **not** use `OpenBook`.
- The transcript text has no explicit styles for narration, player turns or streaming text: they are bare `Text` in a `Card`, so they take `DefaultTextStyle` (`bodyMedium`). Checks and warnings (`_Notice`) use `textTheme.bodySmall` (:519). The input `TextField` has no style (M3 default `bodyLarge`). The theme (`theme/storybook_theme.dart`) sets font families only; sizes are the Material 3 defaults (`docs/design/storybook-theme.md:13`).
- No code in `lib/` reads or overrides `MediaQuery` text scaling (`TextScaler`, `textScalerOf`, `textScaleFactor`). The only keyboard handling in the app is `OpenBook`'s Esc handler on `HardwareKeyboard` (`theme/open_book.dart:262-298`). There are no `Shortcuts`, `CallbackShortcuts`, `SingleActivator`, `FocusNode` or `autofocus` in `lib/`. Nothing calls `SemanticsService`.
- Device settings are stored with `LocalDatabaseApi.putSetting/getSetting` (a JSON value per key in the `settings` table). `DirectorModeStore` (`services/settings/director_mode_store.dart`) is the small-store pattern: it wraps the database, has a static key and tolerates bad stored values. `ConversationPage` already gets a `LocalCacheStore cache` backed by the same settings table (`services/local_cache.dart:22-33`), but it has no store or database parameter for settings.
- 19 test files pump `ConversationPage` directly (34 construction sites). None of them pumps the play screen at a phone size or at a raised text scale. Many other screens' tests use `textScaleFactorTestValue = 2` with a 412x915 view.

## Detailed Findings

### 1. The play screen (`screens/conversation_page.dart`)

**State** (:98-172): `_input` (`TextEditingController`), `_controller` (`ConversationController`), `_connected` and `_hadError`. `build` is a `ListenableBuilder` on the controller (:300-429), so every controller notification rebuilds the whole `Scaffold`.

**App bar** (:305-368): `AppBar(title: Text('Play'), actions: [...])`. Every action is an `IconButton` with a tooltip, disabled while `controller.busy`:

| # | Tooltip | Key | Shown when |
|---|---------|-----|------------|
| 1 | Campaign outline | none | `outlines != null` |
| 2 | NPC state | none | `npcState != null` |
| 3 | Campaign NPCs | none | `cast != null` |
| 4 | Play style | `play-style` | `playStyle != null` |
| 5 | Content limits | `content-limits` | `contentLimits != null` |
| 6 | Model | `campaign-model` | `modelSettings != null` (null in offline mode, `app_services.dart:127-131`) |
| 7 | Journal | none | `journal != null` |
| 8 | Places | none | `places != null` |
| 9 | Map | none | `places != null` |
| 10 | Reload campaign | none | always |

- From `main.dart:168` and `resume_campaign_page.dart:383`, every service is passed, so a release build shows all 10 (9 in offline mode). Ten 48 px buttons take 480 px plus the back button and title.
- There is no overflow menu on this page. Elsewhere the app uses `PopupMenuButton<String>` (`outline_review_page.dart:375`, `place_details_page.dart:212, :341`) and a `MenuAnchor` "Tools" menu on the home screen (`main.dart` around :325).
- Each action is either a pushed page (`MaterialPageRoute`) or a `showDialog` (`_PlayStyleDialog` :524, `_ContentLimitsDialog` :564, `CampaignModelDialog`). There is no bottom sheet on this page. `showModalBottomSheet` is not used anywhere in `lib/`, but `bottomSheetTheme` is themed (`storybook_theme.dart:102-108`).

**Body column** (:369-426), in order: `_SessionCostBar` (direct mode) or `_OfflineNotice`; recap (key `recap`); place (`current-place`); scene and objective (`current-scene`); `characterStatus` rows; `_PacingPrompt`; recap notice; **`Expanded(_MessageList)`**; `stateOutcomes` lines; `Status: …`; Cancel; `_ConnectBanner` or `_TurnErrorBanner`; **`_Composer`**. Under the binding decision, everything except `_MessageList` and `_Composer` is outside the scaled area. Note that `stateOutcomes` (check summaries, :412) and `Status:` sit outside the `ListView`.

**Transcript, `_MessageList`** (:433-487):
- Empty and not streaming: a centred `_OpeningWelcome` (italic `bodyMedium`, :494-500) or `Text('What do you do?')`.
- Otherwise `ListView.builder(padding: 16)`, with **no `ScrollController`**, not reversed and no auto-scroll. Items are the messages, then the welcome while the opening streams, then the streaming item.
- Streaming item: `Card(Padding(12, Text(controller.partial)))` (:459-465). `partial` grows chunk by chunk in the controller.
- Player and narration: `Align(right/left, Card(Padding(12, Text(message.text))))` (:475-483). There is no explicit style, so they use `DefaultTextStyle`, which `Material`/`Card` set to `bodyMedium`.
- Check (`isCheck`) and warning (`isWarning`, key `continuity-warning`) use `_Notice` (:506-521), a centred `Row` of an 18 px `Icon` and a `Flexible` `Text` in `textTheme.bodySmall`.
- All `Text` widgets wrap (no `maxLines` or `overflow`), and the `Card`s have no width constraint beyond the list.

**Input, `_Composer`** (:701-730): `SafeArea > Padding(12) > Row[Expanded(TextField), SizedBox(8), IconButton.filled(tooltip 'Send')]`.
- The `TextField` has `minLines: 1`, `maxLines: 4`, `onSubmitted: (_) => onSend()`, hint "Describe an action or dialogue" and `OutlineInputBorder`. It has no `style`, `focusNode` or `autofocus`.
- `_send` (:294-297) returns while `_connected == false` and clears the field when `controller.send` accepts it.
- There is no Enter-to-send binding beyond `onSubmitted`. With `maxLines > 1`, the platform's default multiline behaviour applies.
- The input state is in `_input` (state field), so rebuilding `_Composer` under a different `MediaQuery` keeps the text.

**Streaming and rebuilds.** `partial` and `messages` live in `ConversationController`. Changing an ancestor `MediaQuery` or `Theme` rebuilds the dependents but does not recreate `_ConversationPageState`, `_controller` or the `ListView`'s scroll position (the scroll position belongs to the `Scrollable` state, which keeps its pixel offset; the content heights change around it).

### 2. How text styles reach the transcript

- `theme/storybook_theme.dart`: `ThemeData(useMaterial3: true, fontFamily: 'Spectral', textTheme: _headings)` (:88-94). `_headings` only sets the 'IM Fell English' family on display, headline and `titleLarge` (:161-172). No font sizes are set; M3 defaults apply (bodySmall 12, bodyMedium 14, bodyLarge 16).
- `StorybookTextStyles.code` (:26-33) is the only text-style extension.
- `inputDecorationTheme` (:111-116) sets the outlined border for every `TextField`.
- `snackBarTheme.contentTextStyle` is derived from `base.textTheme.bodyMedium` (:138-142).
- The play screen uses `Theme.of(context).textTheme` in three places only: `_OpeningWelcome` (bodyMedium), `_Notice` (bodySmall) and `_SessionCostBar` (bodySmall, outside the transcript).
- There is no `DefaultTextStyle` or `Theme` override inside `conversation_page.dart`.

### 3. MediaQuery and TextScaler usage

- `lib/`: no `TextScaler`, `MediaQuery.textScalerOf`, `textScaleFactor` or `MediaQuery.withClampedTextScaling`. `MediaQuery` is used only for `alwaysUse24HourFormatOf` (`snapshot_restore_page.dart:85`) and `paddingOf` (`closed_books.dart:151`, `open_book.dart:320`).
- `test/`: 17 files set `tester.platformDispatcher.textScaleFactorTestValue` (mostly 2) and clear it in a tear-down. Examples: `main_menu_test.dart:36` (with `_sizes` including phone portrait 412x915 and small phone 320x568, :22-29), `client_robustness_test.dart:229-238` (`sizeView` helper), `journal_test.dart:740`, `npc_state_page_test.dart:365`, `credits_page_test.dart:40` and `turn_events_test.dart:60`. Flutter turns that value into the `MediaQuery` `textScaler` under `MaterialApp`.
- Flutter 3.50.2 is installed (`pubspec.yaml:7-8`: sdk >=3.5.0, flutter >=3.47.0). `TextScaler` may be non-linear (Android 14 font scaling). `TextScaler.linear(x)` and `scaler.scale(fontSize)` are the APIs available.

### 4. Keyboard handling

- **The only handler in the app**: `OpenBook._handleKey` (`theme/open_book.dart:262-298`). It is registered with `HardwareKeyboard.instance.addHandler` in `initState` and removed in `dispose`. It acts on Esc `KeyDownEvent` only while `ModalRoute.of(context).isCurrent`. If an `EditableText` has focus, the first Esc unfocuses it. The comment at :262-263 explains the choice: "A handler on the keyboard, not a Shortcuts widget: on push the focus is the route's scope, above the page, so a widget here would not see Esc."
- The play screen is not an `OpenBook`, so it has no Esc handler and no key handling of its own.
- There is no `Shortcuts`, `CallbackShortcuts`, `Actions`, `Intent`, `LogicalKeySet`, `SingleActivator`, `KeyboardListener`, `Focus(onKeyEvent:)` or `FocusNode` anywhere in `lib/`.
- Flutter's `DefaultTextEditingShortcuts` (SDK `packages/flutter/lib/src/widgets/default_text_editing_shortcuts.dart`) has no bindings for `equal`, `minus`, `digit0` or `numpadAdd`, so a focused `TextField` does not claim Ctrl =, Ctrl − or Ctrl 0.
- `isCurrent` turns false while a dialog (Play style, Content limits, Model) or a pushed page is on top. The `OpenBook` handler relies on that to stay quiet under dialogs.
- Supported desktop targets: Windows (validated) and Linux. macOS is deprecated (#315) (`docs/platform-support.md:7-10`).

### 5. Device settings persistence

- **`LocalDatabaseApi`** (`services/local_database_api.dart:19-21`): `putSetting(String key, Object value)` and `getSetting<T>(String key)`. In `LocalDatabase` (`local_database_io.dart:452-462`) a value is JSON-encoded into the `settings` table (insert or replace). `getSetting` JSON-decodes and casts to `T?` (a wrong type throws `TypeError`).
- **`DirectorModeStore`** (`services/settings/director_mode_store.dart`): `DirectorModeStore(this._database)`, `static String key(String campaignId) => 'director_mode:$campaignId'`, `isOn` reads `getSetting<Object>` and catches `TypeError`/`FormatException` to return the default, and `set` calls `putSetting`. It is built inside services (`journal_service.dart:90`, `npc_state_service.dart:164`, `outline_service.dart:85`, `places_service.dart:193`), not in `AppServices`. Its key is deleted with a campaign (`campaign_deleter.dart:21-24`).
- **`DefaultPromptSettingsStore`** (`services/settings/default_prompt_settings_store.dart`) is the global-key example. It wraps `SettingsRepository` (`local_repositories.dart:13`, `LocalSettingsRepository` :43-51, a thin `save/read` over `putSetting/getSetting`) with `defaultCampaignPromptSettingsKey`. `AppServices` builds it (`app_services.dart:69-74`).
- **`LocalCacheStore`** (`local_cache.dart:14-33`): `DatabaseCacheStore` reads and writes **strings** in the same settings table. `ConversationPage` already takes `cache` (required). Tests pass `SecureStorageCacheStore(MemoryStorage())`.
- **Wiring.** `startApp` (`main.dart:21-36`) opens `LocalDatabase` and builds `AppServices.configured`. `AzeRpgApp` also accepts `localDatabase:` for tests (`main_menu_test.dart` pumps `AzeRpgApp(localDatabase: MemoryDatabase())`). `ConversationPage` is constructed in `CampaignsPage._openConversation` (`main.dart:168-185`) and in `ResumeCampaignPage` (`resume_campaign_page.dart:383-399`), which gets each service as a constructor field from `main.dart` `_openResume`. Adding a page parameter means adding it in both places and to `ResumeCampaignPage`'s fields.
- **Export.** `CampaignPorter` carries only `defaultCampaignPromptSettingsKey` among settings (`portable/campaign_porter.dart:168-170, :377-386`). Other global keys are not exported.
- **Test doubles.** `test/support/memory_database.dart` `MemoryDatabase` has a `settings` map and copies values through JSON. `test/support/fakes.dart:29-36` has a map-backed `SettingsRepository` fake. `useIsolatedAppStorage()` (`test/support/app_storage.dart:95`) must be called at the top of `main()` in any test that opens the real `LocalDatabase` (#392). Tests on `MemoryDatabase` do not open it.

### 6. Accessibility today

- There is no `SemanticsService` call anywhere in `lib/`.
- In Flutter 3.50.2, `SemanticsService.announce` is `@Deprecated` in favour of `SemanticsService.sendAnnouncement(FlutterView view, String message, TextDirection textDirection, {assertiveness})` (SDK `semantics/semantics_service.dart:51-82`). The SDK doc notes that Android has deprecated announcement events and recommends live regions there.
- `tools/check.ps1:152` runs plain `flutter analyze`, which by default fails on info-level issues such as `deprecated_member_use`.
- Live regions in use: `ErrorText` (`screens/widgets/messages.dart:13-25`, `Semantics(liveRegion: true)`), `character_card_editor_view.dart` and `snapshot_restore_page.dart:108`.
- `conversation_page.dart` has no `Semantics` wrappers. Its controls are labelled through tooltips.

### 7. Play-screen tests

- **19 files, 34 `ConversationPage(` constructions:** conversation_page (13), content_limits (2), current_scene (2), narrative_play (2), and one each in campaign_cast, campaign_model_settings, campaign_opening_page, client_robustness, continuity_warnings, hit_points, journal, narrative_checks, npc_state_page, outline_review_page, pacing_prompt, places_page, play_connection, relationship_status and turn_providers.
- Each test pumps `MaterialApp(home: ConversationPage(campaignId:, cache: SecureStorageCacheStore(MemoryStorage()), streamClient: <FakeTurnProvider>.client, …))` inline. There is no shared play-screen pump helper. `test/support/fakes.dart` provides `FakeTurnProvider` (`turns`, `recap`, `scene`, `place`, `status`; :216-237) and `MemoryStorage`. `conversation_page_test.dart:14-87` defines local providers, such as `_ControlledProvider` with a `StreamController<String>`, which drives a streaming turn (:124-147).
- **Sizes:** the core play tests use the default 800x600. `campaign_model_settings_test.dart:204` uses 800x2400 with only the Model service. `places_page_test.dart:443` sets a wide surface. **No test pumps the play screen at a phone size or with a raised text scale**, and no test pumps it with all services (all app-bar actions) at a narrow width.
- **Finders that touch the scaled widgets:** `find.byType(TextField)` and `tester.widget<TextField>(…).enabled` (conversation_page :211, :215, :280; play_connection :72; pacing_prompt :216); the `Send` tooltip; exact streaming text `find.text('Edrin waves ')` (`campaign_opening_page_test.dart:135`); and `find.descendant(of: ListView, matching: Card)` expecting exactly one (`campaign_opening_page_test.dart:145`). A second `TextField` or `ListView` on the page (for example in a panel) would change what those finders match.
- **Overflow checks used elsewhere:** tests rely on `tester.takeException()` being null after pumping at 412x915 / 320x568 with text scale 2 (pattern in `main_menu_test.dart:22-40`, `client_robustness_test.dart:229-238`).
- **Gate:** `pwsh tools/check.ps1` (pub get, dart format, flutter analyze, flutter test, with APPDATA/XDG pointed at decoys). GitHub CI is disabled.

### 8. Overlap with #339 (play screen storybook restyle, on hold)

From `AzeRPG.worktrees/feat-issue-339-play-screen-storybook/thoughts/shared/research/2026-12-10-issue-339-play-screen-storybook-research.md` (read-only), the live code is unchanged on these points since that doc (commit 8a0ab6d, now 00ad9dd):
- #339 plans to move the page from `Scaffold`/`AppBar` to `OpenBook`, with the actions in the book's actions strip. Its open question 4 asks about crowding on a phone and an overflow menu. A Text size action added now would move with the others.
- #339 restyles the transcript: prose narration, no Cards for player turns, a drop cap, chapter breaks and marginal notes for checks and warnings. Its section (B) "transcript typography" replaces the very widgets whose text #418 scales. A size applied at a wrapper or theme level above `_MessageList` and `_Composer` stays independent of the per-widget styles #339 would introduce. Per-widget `fontSize` edits would be rewritten.
- #339 changes `_Composer` into a "quill-and-ink line" and may add Enter-to-send or Shift+Enter (its open question 11). #418's shortcuts must work while that field has focus.
- If the play screen becomes an `OpenBook`, the Esc `HardwareKeyboard` handler (`open_book.dart:262`) becomes active on it. A text-size key handler would sit beside it.
- #339 open question 10 (announcements or live regions for play events) touches the same accessibility area.

## Code References
- `client/lib/screens/conversation_page.dart:34-96` - constructor and fields (no settings parameter)
- `client/lib/screens/conversation_page.dart:300-429` - build: `ListenableBuilder`, `Scaffold`, `AppBar` actions (:305-368), body column (:369-426)
- `client/lib/screens/conversation_page.dart:433-487` - `_MessageList`, streaming `Card` (:459-465)
- `client/lib/screens/conversation_page.dart:506-521` - `_Notice` (checks and warnings, bodySmall)
- `client/lib/screens/conversation_page.dart:701-730` - `_Composer`
- `client/lib/theme/storybook_theme.dart:86-159` - `_theme`; :161-172 `_headings`
- `client/lib/theme/open_book.dart:255-298` - `HardwareKeyboard` Esc handler
- `client/lib/services/settings/director_mode_store.dart` - store pattern
- `client/lib/services/settings/default_prompt_settings_store.dart` - global-key store
- `client/lib/services/local_database_api.dart:19-21`, `local_database_io.dart:452-462` - settings get/put
- `client/lib/services/app_services.dart:68-74` - settings repository and store construction
- `client/lib/main.dart:168-185`, `client/lib/screens/resume_campaign_page.dart:383-399` - where the page is built
- `client/test/support/memory_database.dart`, `client/test/support/app_storage.dart:95`, `client/test/main_menu_test.dart:22-40` - test helpers and the phone/large-text pattern

## Architecture Documentation
- Services are built once in `AppServices` and passed to pages as constructor parameters. A null optional service hides its UI.
- Small device settings are classes in `services/settings/` that wrap `LocalDatabaseApi` or `SettingsRepository`, own their key, and return the default when nothing (or an unreadable value) is stored.
- Text sizes come from the M3 defaults. The theme sets only font families. Screens use `textTheme` roles, not literal sizes.
- Desktop key handling uses a `HardwareKeyboard` handler guarded by `ModalRoute.isCurrent`, not a `Shortcuts` widget, because the focus after a push is the route's scope, above the page.
- Layout robustness is tested by pumping at phone sizes with `textScaleFactorTestValue = 2` and expecting no exception.

## Historical Context (from thoughts/)
- `thoughts/shared/plans/2026-12-10-issue-332-storybook-theme-plan.md:82, :340` - the theme deliberately left text sizes at M3 defaults; :426, :455 manual checks at the largest system font size.
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md:221` - no tests set a text scale at that time (several do now).
- `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md` - the Esc handler design (approved in #335) and decision 12 (no builder constructor yet).
- The #339 research doc listed above, which defers play-screen layout, typography and accessibility to #339.

## Related Research
- `AzeRPG.worktrees/feat-issue-339-play-screen-storybook/thoughts/shared/research/2026-12-10-issue-339-play-screen-storybook-research.md`
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`

## Open Questions
1. **Where does the control go?** The app bar already has 10 actions. Options: an 11th `IconButton` ("Aa"), or moving some actions into an overflow menu (`PopupMenuButton`/`MenuAnchor`), which changes tooltip finders in 7+ tests. Not verified: whether the current 10 actions already overflow at 412 px. No test pumps the play screen with all services at phone width.
2. **What does the panel look like?** A `showDialog` slip (consistent with the page's other controls), a bottom sheet (themed but unused) or a `MenuAnchor` popover? Does it stay open while the player watches the text change?
3. **Steps and range:** exact steps (for example 0.8, 0.9, 1.0, 1.15, 1.3, 1.5, 1.75, 2.0)? A slider with divisions, or only smaller/larger buttons plus a step readout?
4. **Stacking with a non-linear system `TextScaler`:** multiply the system scaler's effective factor, or wrap the system scaler and scale its output? Should the combined size be clamped (system 2.0 × 200% = 4.0)?
5. **Scope:** do the empty-state texts ("What do you do?", "Your story begins…") scale? `stateOutcomes` and `Status:` lines sit outside the `ListView`; under the binding decision they stay fixed, but they include check summaries. Confirm.
6. **Storage:** a new store in `services/settings/` with a global key (for example `story_text_scale`) on `LocalDatabaseApi`, passed as a new `ConversationPage` parameter (wired in `main.dart` and `ResumeCampaignPage`)? Or reuse the existing `cache` (string-only)? Is a null parameter allowed to hide the control, as other services do (34 test constructions don't pass it)?
7. **Shortcut mechanism:** a `HardwareKeyboard` handler guarded by `ModalRoute.isCurrent` (like `OpenBook`), or `Shortcuts`/`CallbackShortcuts`? The latter misses keys when focus is at the route scope (nothing focused). Should Ctrl+Shift+= ('+') and numpad +/−/0 also count? Should the shortcuts be ignored while a dialog is open?
8. **Announcement:** `SemanticsService.sendAnnouncement` (the non-deprecated API; `announce` would fail `flutter analyze`), or a `Semantics(liveRegion: true)` readout in the panel (Android prefers live regions)? What wording ("Text size 120%")?
9. **Ordering with #339:** land #418 first on today's `Scaffold`, accepting that #339 moves the action, or wait? Should the scale wrapper be placed so #339's new transcript widgets inherit it?
