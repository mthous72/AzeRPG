---
date: 2026-12-11T06:36:16-05:00
researcher: mhouston-motzengineering
git_commit: 00ad9dda3965265b87d5a302b056510789062960
branch: feat/issue-419-recap-flyout
repository: AzeRPG
topic: "Issue #419: show the recap in a fly-out opened from a button on the play screen"
tags: [research, codebase, conversation_page, recap, play-screen, storybook-theme, open-book, fly-out]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #419, recap fly-out on the play screen

**Date**: 2026-12-11T06:36:16-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 00ad9dda3965265b87d5a302b056510789062960
**Branch**: feat/issue-419-recap-flyout
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

GitHub issue #419: move the recap out of the play screen's body into a fly-out. A **Recap** button in the play area opens it. The button has a tooltip and a stable key such as `open-recap`, and it is disabled or hidden when there is no recap. The fly-out keeps `Key('recap')` on the text, shows the recap notice, scrolls, closes cleanly, uses the storybook styling, and works at phone and desktop widths. Place, Scene, character status and the pacing prompt stay inline. Related issues: #339 (storybook play screen, open, in progress elsewhere) and #387 (recap label shown twice, closed).

## Summary

- **How the recap is shown today.** The recap is a plain `Text(controller.recap, key: Key('recap'))`. It sits third in the play screen's body `Column` (`conversation_page.dart:372-377`). The notice is a separate `Text(notice, key: Key('recap-notice'))` lower in the same column (`:407-410`). Both come from `ConversationController` (`recap`, `recapNotice`). The controller sets them in `reload()`, which also runs after every finished turn (`conversation_controller.dart:383`). Because the page rebuilds through `ListenableBuilder`, the text updates after each turn.
- **What "no recap" means.** The recap is `''` before the first load. It also stays `''` when the first load fails, and the fake provider's default is `''`. A campaign with no turns gets `LocalRecap.empty` = `'No turns have been played yet.'`, which is **not empty**. A recap failure on the first load gives `recap == ''` **and** a `recapNotice`.
- **Fly-out patterns in the app.** `lib/` has no `showModalBottomSheet`, `Drawer`/`endDrawer`, `DraggableScrollableSheet` or `Badge`. Every overlay is a `showDialog`/`AlertDialog` (about 45 call sites), styled only by the theme. The theme defines `dialogTheme` and `bottomSheetTheme` (parchment slips, `storybook_theme.dart:95-109`). It has no `drawerTheme`.
- **Breakpoints.** The app uses 720 px (`BookGeometry.spreadWidth`, `open_book.dart:130`; the doc says so at `storybook-theme.md:32`). `OpenBook.layoutOf(context)` returns `single` or `spread`. The play screen is still a `Scaffold`/`AppBar` with 10 `IconButton` actions. It is the only `AppBar(actions:)` left in the app.
- **Tests that will break.** Nine tests find the recap text inline on the play screen without opening anything. One finds `recap-notice` inline. All are listed below.
- **#339.** Its worktree has **no code changes**: only an untracked research doc, and its branch is at `8a0ab6d`, behind main. Its research plans to move the `Scaffold`/`AppBar` to `OpenBook`, move the 10 actions into `actions:`, and put the panels (recap and recap notice included) on a facing page or in a narrow-layout "slip". It leaves open what opens that slip.

## Detailed Findings

### 1. How the recap is produced

- `client/lib/services/local_recap.dart`
  - `LocalRecap.empty = 'No turns have been played yet.'` (:10) is used when there are no turns. It is not stored.
  - `build(turns, label:, seed:)` (:23) makes `'$label: N turns recorded. <opener> "...". Along the way: ... Most recently: ...'`.
  - The label is `'Recap'` in direct mode and `'Offline recap'` in offline mode. This is the #387 fix: the label lives in the stored text only.
  - `LocalTurnStore(database, recapLabel: ...)` passes it in (many tests).
- `client/lib/services/conversation/conversation_controller.dart`
  - Fields `_recap = ''` (:63) and `_recapNotice` (:68).
  - Getters `recap` (:88) and `recapNotice` (:120). The notice doc reads "Set when the recap could not be loaded; play continues without it."
  - `reload()` (:161-260):
    - It loads turns, then calls `loadRecap` in its own try/catch (:178-183).
    - On success it sets `_recap` (:209). On failure the last recap is kept and `_recapNotice = 'The recap could not be loaded. You can keep playing.'` (:213-215). A successful load clears the notice.
    - It caches `recap` in `ConversationHistory` (:234-238).
    - When offline it restores `_recap = cached.recap` (:251).
  - When a turn stream finishes, `onDone` calls `await reload()` (:383). This is how the recap refreshes after each turn. A cancelled or failed turn does not reach `onDone`.
- `client/lib/services/conversation/conversation_cache.dart:46-116` persists `recap` in the cached history JSON (`"recap": ...`).
- The engine has its own "story so far" text: `client/lib/engine/src/turn_history.dart:59-73` (`[Story so far]`). It feeds the model prompt and is not the UI recap.

### 2. How the play screen shows it (`client/lib/screens/conversation_page.dart`, 753 lines)

- Imports `package:material_ui/material_ui.dart` (:1). This is the pub.dev Material library (v1.13.0, `pubspec.yaml:20`) that replaces `flutter/material.dart` and re-exports widgets. Its exports include `bottom_sheet.dart`, `drawer`, `badge.dart` and the other Material widgets.
- `build` (:300-429) is a `ListenableBuilder(listenable: _controller)` around a `Scaffold`.
  - **AppBar** (:305-368): `title: Text('Play')`, with actions in this order. Each is an `IconButton` with a tooltip, gated `if (widget.x case final x?)` and disabled while `controller.busy`.
    1. Campaign outline (`account_tree_outlined`)
    2. NPC state (`psychology_outlined`)
    3. Campaign NPCs (`groups_outlined`)
    4. Play style (`tune`, key `play-style`)
    5. Content limits (`shield_outlined`, key `content-limits`)
    6. Model (`smart_toy_outlined`, key `campaign-model`)
    7. Journal (`menu_book_outlined`)
    8. Places (`place_outlined`)
    9. Map (`map_outlined`)
    10. Reload campaign (`refresh`), always shown
  - **Body `Column`** (:369-426), in this order:
    1. `_SessionCostBar` (direct mode) or `_OfflineNotice`
    2. **recap** (:372-377), with a comment pointing at #387
    3. place `current-place`
    4. scene `current-scene`
    5. `characterStatus` rows
    6. `_PacingPrompt`
    7. **recap notice** (:407-410)
    8. `Expanded(_MessageList)`
    9. `stateOutcomes`
    10. `Status:` line
    11. Cancel
    12. `_ConnectBanner` or `_TurnErrorBanner`
    13. `_Composer`
- The page has no `GlobalKey<ScaffoldState>`, `endDrawer`, `LayoutBuilder` or width check today.
- Dialog pattern on this page: `showDialog` with `_PlayStyleDialog` (:207, :523-561), `_ContentLimitsDialog` (:233, :563-601; it wraps its content in `SingleChildScrollView`), and `CampaignModelDialog` (:258).
- Class doc (:32): "Plays one campaign: its history, recap and the turn being played."

### 3. Tests that touch the recap on the play screen

All paths are under `client/test/`. The fake provider is `support/fakes.dart:192-219` (`FakeTurnProvider({recap = ''})`, `loadRecap` returns `recap`).

| Test | Line(s) | What it asserts |
|---|---|---|
| `conversation_page_test.dart` "loads cached history read-only while offline" | 200, 210 | `find.text('Recap: Saved recap')` inline from the cache |
| `conversation_page_test.dart` (pending-turn test with `FakeTurnProvider(recap: 'Recap: Saved recap')`) | 273, 279 | `find.text('Recap: Saved recap')` |
| `conversation_page_test.dart` "recovers a persisted interrupted turn after widget restart" | 56-57, 314 | `find.text('Recap: Recovered recap')` |
| `conversation_page_test.dart` group "the recap line shows its label once (#387)" (direct, offline) | 328-358 | `tester.widget<Text>(find.byKey(Key('recap'))).data` equals the built recap |
| same group, "with no turns played" | 360-363 | `Key('recap')` text is `'No turns have been played yet.'` |
| `current_scene_test.dart` | 271, 292, 345 | `find.text('Recap: So far.')` inline (no-outline scene, scene load fails, place load fails) |
| `client_robustness_test.dart` "a recap failure shows a notice and leaves play enabled" | 197-212 (`_RecapFailingProvider` :30) | `find.byKey(Key('recap-notice')), findsOneWidget`. The recap is `''` here. |
| `resume_campaign_page_test.dart` "opens a cached campaign and history while offline" | 37, 52 | After the page pushes `ConversationPage`, `find.text('Recap: Earlier')` |

- These tests pump a plain `MaterialApp` with no storybook theme, at the default 800x600 test surface. That is wider than 720.
- Phone-width tests elsewhere use `tester.view.physicalSize` (`campaign_cast_test.dart:560, 593` with `Size(412, 915)`) or `tester.binding.setSurfaceSize` (`director_mode_test.dart:202`).
- Store and recap tests that do not touch the screen and are unaffected: `recap_storage_test.dart` and `campaign_portability_test.dart`. The many `LocalTurnStore(..., recapLabel: ...)` setups are also untouched.
- About 100 test lines use `find.byTooltip`. The play screen tests depend on tooltips such as Send, Journal, Places and Map.
- `integration_test/` (`first_launch_test.dart`, `relaunch_test.dart`) has no recap references.

### 4. Overlay, fly-out and theme patterns

- **The only overlays are dialogs.** `lib/` has about 45 `showDialog` sites with the default route, for example `outline_review_page.dart:200-329`, `places_page.dart:96,127,156` and `campaign_cast_page.dart:73,127`.
  - `screens/widgets/model_picker.dart:232` is a bare `Dialog` with `ConstrainedBox(maxWidth 640, maxHeight 680)` and `StorybookSpacing` padding.
  - `places_page.dart:127-139` is a non-dismissible progress dialog in `PopScope(canPop:false)`.
- **Not used anywhere in `lib/`:** `showModalBottomSheet`, `showBottomSheet`, `Drawer`, `endDrawer`, `NavigationDrawer`, `DraggableScrollableSheet`, `showGeneralDialog`, `Badge`.
- **Theme** (`client/lib/theme/storybook_theme.dart`):
  - Fonts: IM Fell English for headings (display, headline, `titleLarge`, :160-171). Spectral for the body. `textTheme.code` for monospace.
  - `StorybookSpacing` (:37): small 8, medium 12, page 16, large 24.
  - `StorybookRadii` (:48): 4, 8, 12.
  - `StorybookArt` extension (:56).
  - Color schemes: `storybookColors` by day (:185, parchment surface `0xFFF4E8CF`, oxblood primary `0xFF7B1E22`) and `candlelightColors` by night (:225).
  - `dialogTheme` (:95-101): `surfaceContainerLow` background, radius `StorybookRadii.medium`, `outlineVariant` border.
  - `bottomSheetTheme` (:102-108): same colors, top radius medium. The comment above them reads "Dialogs and sheets are parchment slips laid on the book (#335)."
  - Also themed: `snackBarTheme` (:138) and `bannerTheme` (:153).
  - **Not themed:** `drawerTheme`, `appBarTheme`, `popupMenuTheme`.
- **`docs/design/storybook-theme.md`:**
  - :32: the book is a spread at 720 px or more, a single page below; `OpenBook.layoutOf(context)`.
  - :34: put screen actions in `actions:` as small `IconButton`s with tooltips.
  - :35: `footer:` holds pinned status.
  - :40: dialogs and bottom sheets get the parchment-slip look from the theme; do not style them per screen.
  - :45-55: rules. Colors come from `colorScheme`, text styles from `textTheme`, spacing and radii from `StorybookSpacing` and `StorybookRadii`. New color pairs go in `storybook_theme_test.dart`.
  - :30: lists which screens use `OpenBook`. The play screen is **not** in the list.
- **`client/lib/theme/open_book.dart`:**
  - `OpenBook.pages/.canvas/.flow` (:166-244)
  - `layoutOf` (:240)
  - `BookGeometry.spreadWidth = 720` (:130), `maxBookWidth` 1440 (:133), `chromeHeight` 48 (:136)
  - `_Actions` strip (:669): right-aligned at the top of the last page
  - Ribbon Back/Close `IconButton` (:499) calls `Navigator.maybePop`
  - `footer:` slot pinned under the last page
  - It keeps its own `Scaffold`. The #339 research says it has no margin or side-note slot (339 research :248).

### 5. Responsive breakpoints

- 720: `open_book.dart:130` (spread versus single page).
- `closed_books.dart:47`: wide means width >= 720 and width >= height. `maxCardWidth` is 600 (:96).
- 440: two-column menu grid (`main.dart:283,289`).
- `LayoutBuilder` is used at `map_view.dart:265` and `open_book.dart:636`.
- No width-based `MediaQuery` checks, and no 600 or 840 constants. The #335 research mentions 840 as a candidate, but the code uses 720.

### 6. App bar action pattern

- The play screen is the only `AppBar(actions:)` (:305-368). The other screens pass `actions:` to `OpenBook`:
  - `journal_page.dart:109`
  - `map_page.dart:80`
  - `npc_state_page.dart:102`
  - `places_page.dart:192` (keys `places-build-from-story`, `places-add`)
  - `place_details_page.dart:207-250` (key `place-edit`, PopupMenu `place-more`)
- Keys are used on some actions only (`play-style`, `content-limits`, `campaign-model`).

### 7. #339 worktree state (read only)

- Path: `C:\Users\Matthew Houston\source\repos\AzeRPG.worktrees\feat-issue-339-play-screen-storybook`, branch `feat/issue-339-play-screen-storybook`, HEAD `8a0ab6d` ("Merge pull request #404"). That is behind main `00ad9dd`.
- `git status` shows only `?? thoughts/shared/research/2026-12-10-issue-339-play-screen-storybook-research.md`. There are **no committed or uncommitted changes to `conversation_page.dart`**, and no #339 plan yet.
- Direction in the #339 research:
  - :352: move the `Scaffold` and `AppBar` to `OpenBook`, and put the 10 actions in `actions:` with the same icon, tooltip, key and enabled rule (:386).
  - :353: put the panels on the facing page (spread) or in a slip (narrow). The panels are cost, offline, **recap**, place, scene and objective, status, pacing, **recap notice**, and status and outcomes.
  - :312: lists the keys it must keep, including `recap` and `recap-notice`.
  - Open questions :427 and :428:
    - Where do the 10 actions go (strip, facing page or overflow)?
    - Is the narrow-layout slip a bottom sheet, an expandable panel or a dialog, and what opens it?
- Areas where #419 and #339 will overlap in `conversation_page.dart`:
  - the `AppBar` actions block (:305-368)
  - the body `Column` lines (:372-377 and :407-410)
  - any new private widget at the end of the file
- Once #339 converts the page, an `AppBar` action becomes an `OpenBook` `actions:` entry. A `Scaffold.endDrawer` would also need a new home, because `OpenBook` owns its own `Scaffold`. A route-based overlay (`showDialog` or `showModalBottomSheet`) opened from an `IconButton` does not depend on the `Scaffold`.

## Code References

- `client/lib/screens/conversation_page.dart:300-429`: build, AppBar actions (:305-368), body column (:369-426)
- `client/lib/screens/conversation_page.dart:372-377`: inline recap, `Key('recap')`
- `client/lib/screens/conversation_page.dart:407-410`: inline recap notice, `Key('recap-notice')`
- `client/lib/screens/conversation_page.dart:207,233,258`: existing `showDialog` uses on the page
- `client/lib/services/conversation/conversation_controller.dart:63,68,88,120`: recap state and getters
- `client/lib/services/conversation/conversation_controller.dart:161-260`: `reload()`, recap load, notice, cache
- `client/lib/services/conversation/conversation_controller.dart:383`: reload after a finished turn
- `client/lib/services/local_recap.dart:10,23`: `empty` text and `build`
- `client/lib/theme/storybook_theme.dart:95-108`: dialog and bottom sheet themes
- `client/lib/theme/open_book.dart:130,240,499,669`: breakpoint, `layoutOf`, ribbon, actions strip
- `docs/design/storybook-theme.md:30-55`: OpenBook rules, slips, theme rules
- `client/test/support/fakes.dart:192-219`: `FakeTurnProvider` recap
- Tests in section 3

## Architecture Documentation

- Play-screen state is a `ChangeNotifier` controller. The page rebuilds through `ListenableBuilder`, so any widget built inside the builder (or a route that listens to the controller itself) sees recap updates. A route pushed by `showDialog` or `showModalBottomSheet` is built from its own builder. It does not rebuild when the page's `ListenableBuilder` rebuilds unless it listens to the controller.
- Optional page features are nullable services, and their buttons are hidden with `if (widget.x case final x?)`. Actions that depend on state use `onPressed: null` to disable.
- Look and feel comes from the theme only (`dialogTheme` and `bottomSheetTheme` as parchment slips). Screens do not set colors, shapes or fonts.
- Quality gate: `pwsh -NoProfile -File tools/check.ps1` runs pub get, `dart format`, `flutter analyze` and `flutter test`, with `APPDATA` sandboxed (#391).

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-387-recap-label-twice-research.md` and `thoughts/shared/plans/2026-12-10-issue-387-recap-label-twice-plan.md` cover moving the label into the stored text.
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`:
  - :27-34: spread versus single page.
  - :262: play screen structure.
  - :364: the #339 brief (panels in margins, on a facing page or in a slip).
- `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md`.
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md` and its plan cover the theme tokens and play-screen text styles.
- `thoughts/shared/research/2026-12-10-issue-340-support-and-messages-research.md`:
  - :260+: play-screen banners.
  - :309: list and detail on wide screens, push on narrow.
  - :502: notes that #339 owns `conversation_page.dart`.
- `docs/product/user-journeys.md:13,28` describe "continue later from a recap" and "read the latest recap".
- `docs/platform-support.md:48,593,733` cover saving the recap and smoke-testing it.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-339-play-screen-storybook-research.md`. It is untracked in the #339 worktree and not on main.
- The 332, 335, 340 and 387 research docs above.

## Open Questions

1. **Disabled versus hidden, and what counts as "no recap".**
   - `LocalRecap.empty` ("No turns have been played yet.") is non-empty. Should it enable the button, or should the screen treat it as empty?
   - When the first recap load fails, `recap == ''` and `recapNotice` is set. If the button is disabled for an empty recap, the notice inside the fly-out cannot be reached. Should the button stay enabled when there is a notice, or should the notice stay inline in that case? `client_robustness_test.dart:208` expects `recap-notice` without any tap.
2. **Fly-out form.** The options are a bottom sheet on phones with an end drawer on desktop, or one style everywhere.
   - The app has no drawers and no `drawerTheme`. `bottomSheetTheme` and `dialogTheme` already give the parchment slip, and the storybook doc names only dialogs and sheets.
   - An `endDrawer` ties the overlay to the `Scaffold` that #339 plans to replace with `OpenBook`.
3. **Button placement before #339 lands.** Should the button be an `AppBar` action now (next to Journal, Places and Map), moving later to `OpenBook` `actions:`? Or should it sit in the play area?
4. **Live updates.** A sheet or dialog does not rebuild with the page's `ListenableBuilder`. Must an open fly-out update live while a turn finishes, or is updating on reopen enough? The acceptance criterion reads "shows the updated text when the recap refreshes after a turn".
5. **The "changed" dot.** It is optional. The app has no `Badge` use yet. Is it in scope?
6. **Order with #339.** #339 has no code yet. Should #419 land first, with #339 rebasing onto it, or wait for #339?
