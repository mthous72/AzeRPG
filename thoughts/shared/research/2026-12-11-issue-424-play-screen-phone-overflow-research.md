---
date: 2026-12-11T07:44:39-05:00
researcher: mhouston-motzengineering
git_commit: e2376525cd149196497bcbea54fab3d38abd5eaf
branch: fix/issue-424-play-screen-phone-overflow
repository: mthous72/AzeRPG
topic: "Issue #424: play screen actions and rows overflow on phones"
tags: [research, codebase, conversation_page, app-bar, overflow, phone, text-scale, recap, story-text-size, open-book]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #424, play screen actions and rows overflow on phones

**Date**: 2026-12-11T07:44:39-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: e2376525cd149196497bcbea54fab3d38abd5eaf (main at #423)
**Branch**: fix/issue-424-play-screen-phone-overflow
**Repository**: mthous72/AzeRPG

## Research Question

On a phone, the play screen's app bar (11 actions) clips 3 or more actions with no warning. At 200% system text, the body column overflows. What exists today: every action, the body layout, existing overflow-menu and narrow-layout patterns, the tests that depend on the action tooltips, and measured overflow numbers at 412×915 and 320×568, system text 1.0 and 2.0.

## Summary

- `ConversationPage` is the **only** screen in the app that still uses `Scaffold` + `AppBar` (`client/lib/screens/conversation_page.dart:395`). Every other screen uses `OpenBook`. In production (`main.dart:168-184`, `resume_campaign_page.dart:388-402`) all services are non-null, so all **11** actions show. The exception is offline mode, where `campaignModelSettingsService` is null and there are 10 (`app_services.dart:128-133`).
- **Measured (probe, deleted afterwards).** The actions are 11 × 48 = 528 px wide. At 412 px, **8 of 11** are on screen; Places, Map and Reload campaign are off screen. At 320 px, **6 of 11** are on screen; Recap, Journal, Places, Map and Reload are off screen. The title "Play" is squeezed to **0 px** wide at both phone widths. In debug, the actions Row reports "overflowed by 116 / 208 pixels on the right". At 1280×800, all 11 fit, with no overflow.
- **The body overflows with no recap** (after #419), with the session cost bar, a scene, 2 status lines, a pacing prompt and an error banner shown: **561 px** at 412×915 ×2.0 (681 px with a Place line), **2508 px** at 320×568 ×2.0 (2628 px with a Place line). It also overflows at **320×568 ×1.0: 16 px** (56 px with Place). In every overflowing case the story list gets **0 px**. At 412×915 ×1.0 there is no overflow; the list gets 275 px (255 px with Place).
- The biggest row at 200% is `_PacingPrompt`: a Row of icon + `Expanded(Text)` + a "Dismiss" `TextButton`. At ×2.0 the Dismiss button takes most of the width, so the text wraps into a very tall column: **568 px** at 412 wide and **1928 px** at 320 wide.
- Patterns already in the repo: a `MenuAnchor` "Tools" menu (`main.dart:321-340`) and `PopupMenuButton` "More …" menus (`place_details_page.dart:212`, `outline_review_page.dart:375`). Width breakpoints use `LayoutBuilder` (`_MenuGrid` 440 px at `main.dart:285`; `OpenBook.spreadWidth = 720` at `open_book.dart:130`). The book caps content that sits above or below a flexible area: `_Footer` is at most 1/3 of the page and scrolls (`open_book.dart:587-607`), and the canvas page's `above` is at most 40% (`maxLeftShare = 0.4`, shrink-wrapped `ListView` + `Scrollbar`, `open_book.dart:632-662`). `OpenBook._Actions` scrolls sideways (`open_book.dart:668-686`).
- Tests: 7 tooltips are found by `find.byTooltip` in 9 files. Recap, Play style, Content limits and Model are found by `Key` in 6 files plus `test/support/recap.dart`. All of these tests run at the default 800×600 test surface, where all 11 actions fit.

## Detailed Findings

### 1. The AppBar actions (`conversation_page.dart:395-459`)

The actions go in `AppBar(title: Text('Play'), actions: [...])`. Flutter puts them in a `Row(mainAxisSize: min)` in the trailing slot of `NavigationToolbar`, which clips them with no error in release builds. Every action except Recap is disabled while `controller.busy`.

| # | Tooltip | Key | Icon | Shown when | Opens | Line |
|---|---|---|---|---|---|---|
| 1 | Campaign outline | — | account_tree_outlined | `outlines != null` | push `OutlineReviewPage`, then `reload()` (approving changes the scene) | :396-401, :265-270 |
| 2 | NPC state | — | psychology_outlined | `npcState != null` | push `NpcStatePage` | :402-407, :272-276 |
| 3 | Campaign NPCs | — | groups_outlined | `cast != null` | push `CampaignCastPage`, then `reload()` | :408-412, :280-285 |
| 4 | Play style | `play-style` | tune | `playStyle != null` | `_PlayStyleDialog`; on change `set` + `reload()`; SnackBar on error | :413-420, :289-311 |
| 5 | Content limits | `content-limits` | shield_outlined | `contentLimits != null` | `_ContentLimitsDialog`; SnackBar on error | :421-428, :315-336 |
| 6 | Model | `campaign-model` | smart_toy_outlined | `modelSettings != null` (null in offline mode) | `CampaignModelDialog`; SnackBar "Model saved…" | :429-436, :340-364 |
| 7 | Recap | `open-recap` | history_edu_outlined in a `Badge` (`recap-notice-dot`) | always | `showRecap` bottom sheet | :437; `widgets/recap_flyout.dart:9-40` |
| 8 | Journal | — | menu_book_outlined | `journal != null` | push `JournalPage` | :438-443, :366-370 |
| 9 | Places | — | place_outlined | `places != null` | push `PlacesPage` | :444-449, :372-376 |
| 10 | Map | — | map_outlined | `places != null` | push `MapPage` | :450-454, :378-382 |
| 11 | Reload campaign | — | refresh | always | `controller.reload` | :455-458 |

**How often each is likely used.** This is inferred from what each action does; there is no usage telemetry in the code.
- Used during play: Recap (it has a notice dot), Journal, Map/Places, Reload. Reload is also the recovery action after errors.
- Used rarely, as settings: Play style, Content limits, Model. The dialogs say "Applies from the next turn".
- Used occasionally, as reference or editing screens: Campaign outline, NPC state, Campaign NPCs.

**`RecapButton`** (`screens/widgets/recap_flyout.dart:9-32`) is a self-contained `ListenableBuilder` over the controller. Its doc comment says it was written to be put "in any action row (#339)".
- It is enabled when `recap.isNotEmpty || recapNotice != null`, and stays enabled while busy.
- Its `Badge(isLabelVisible: notice)` dot marks a recap notice.
- Inside a menu entry, the dot and the disabled state need their own representation. `MenuItemButton` takes `leadingIcon`, which can hold the same `Badge`.

**The Text size button (#418)** is not in the app bar. It is the first child of `_Composer`'s Row (`conversation_page.dart:808-835`).
- `StoryTextSizeButton` (`widgets/story_text_size.dart:57-77`) is a `MenuAnchor` around an `IconButton` with tooltip `Text size` and key `story-text-size`.
- Its panel (`StoryTextSizePanel`, :81) has plain buttons, so a tap does not close it.
- Only `_MessageList` and the `TextField` are wrapped in `StoryTextScale` (:494-497, :818-829). The app bar and the rows are not.

### 2. The body Column (`conversation_page.dart:460-517`)

The children, in order:
1. `_SessionCostBar` when direct (single line, ellipsised, :720-751), or `_OfflineNotice` (:754-768).
2. `Place: …` (`current-place`, :463-467).
3. `Scene: …\nObjective: …` (`current-scene`, :468-478).
4. One Row per `characterStatus` line (:479-487).
5. `_PacingPrompt` (icon + Expanded text + Dismiss TextButton, :840-859).
6. `Expanded(StoryTextScale(_MessageList))` (:494-497).
7. `stateOutcomes` Texts (:498).
8. The `Status: …` Text (:499-500).
9. The Cancel TextButton while `canCancel` (:501-503).
10. `_ConnectBanner` or `_TurnErrorBanner` (both are `MaterialBanner`, :504-507, :695-715, :771-789).
11. `_Composer` inside a `SafeArea` (:508-516).

Every row except 6 is unconstrained in height, and nothing scrolls except the list. The recap and recap notice left the column in #419.

### 3. Measurements (throwaway probe, now deleted)

**Probe setup:**
- `ConversationPage` with all 11 services and `textSize`, inside a bare `MaterialApp` (default theme, as the existing play tests use), `devicePixelRatio = 1`.
- `FakeTurnProvider` subclass with 3 long turns; scene with objective and pacing; 2 status lines (`Ari: 7/12 hit points · poisoned`, `Edrin: 10/10 hit points · frightened`); direct mode, so the session cost bar shows.
- One turn sent and failed with `TurnStreamException` to show the error banner. Overflows were collected through `FlutterError.onError`.

The Place line was measured with and without. Pushed (Back button) and home routes gave identical numbers.

**App bar:**

| Window | Actions on screen | Off screen (left x of the action) | Title width | Debug overflow |
|---|---|---|---|---|
| 412×915 (×1 and ×2) | 8/11 | Places@388, Map@436, Reload@484 | 0 px | 116 px right |
| 320×568 (×1 and ×2) | 6/11 | Recap@292, Journal@340, Places@388, Map@436, Reload@484 | 0 px | 208 px right |
| 1280×800 ×1 | 11/11 | — | 88 px | none |

At the phone widths the actions start at x = 4, one every 48 px. System text does not change this, because the icons do not scale. At 1280 the row spans 756–1280.

**Body (no recap; session cost + scene + 2 status + pacing + error banner; Cancel and outcomes not shown after the failure):**

| Window, text | Body max height | Bottom overflow | List height | With Place line |
|---|---|---|---|---|
| 412×915 ×1.0 | 859 | none | 275 | none, list 255 |
| 412×915 ×2.0 | 859 | **561** | 0 | **681**, list 0 |
| 320×568 ×1.0 | 512 | **16** | 0 | **56**, list 0 |
| 320×568 ×2.0 | 512 | **2508** | 0 | **2628**, list 0 |
| 1280×800 ×1.0 | 744 | none | 360 | none, list 340 |

**Height of each row (no Place), in px:**

| Row | 412 ×1 | 412 ×2 | 320 ×1 | 320 ×2 | 1280 ×1 |
|---|---|---|---|---|---|
| Session cost | 28 | 44 | 28 | 44 | 28 |
| Scene + objective | 80 | 280 | 100 | 360 | 40 |
| Status line 1 | 40 | 120 | 40 | 160 | 20 |
| Status line 2 | 40 | 120 | 40 | 200 | 20 |
| Pacing prompt | 88 | **568** | 148 | **1928** | 56 |
| Story list (Expanded) | 275 | 0 | 0 | 0 | 360 |
| Status: … | 20 | 40 | 20 | 80 | 20 |
| Error banner | 160 | 260 | 180 | 364 | 120 |
| Composer | 128 | 248 | 152 | 248 | 80 |

A Place line adds 20 px at ×1 and 120 px at ×2.

**Caveats:**
- Test text uses the flutter_test square-glyph font, which is wider than real fonts. Wrapped heights are pessimistic compared with a device.
- The probe used the default Material theme, not `storybookTheme()`.
- #418 reported 377 px / 884 px with a recap shown and a different set of rows. These numbers are not directly comparable: this probe adds the pacing prompt and the error banner.

### 4. Existing overflow menus and narrow-layout patterns

- **`MenuAnchor`** with `MenuItemButton`s: the "Tools" button on the home card (`main.dart:321-340`, `_ToolsMenu`), and the Text size panel (`story_text_size.dart:65`).
- **`PopupMenuButton<String>`:**
  - `place-more`, tooltip "More place actions", with keyed `PopupMenuItem`s `place-add-route` / `place-merge` / `place-remove` (`place_details_page.dart:212-240`). An Edit `IconButton` sits beside it in the actions list.
  - Per-row `trailing:` menu (`place_details_page.dart:341`).
  - `beat-menu-<id>`, tooltip "More for <beat>" (`outline_review_page.dart:375-386`).
- **Breakpoints:**
  - `_MenuGrid` switches between 1 and 2 columns at 440 px via `LayoutBuilder` (`main.dart:279-318`).
  - `OpenBook` switches between one page and a spread at `spreadWidth = 720` (`open_book.dart:130`, used through `BookGeometry.of` at :317-327).
  - `ClosedBooks` uses `LayoutBuilder` (`closed_books.dart:148`).
  - There is no `MediaQuery.sizeOf`-based breakpoint anywhere in `lib`.
- **Height-capping patterns in `OpenBook`:**
  - `_Footer`: `ConstrainedBox(maxHeight: page/3)` + `SingleChildScrollView` (:587-607).
  - `_CanvasPage`: `above` in `ConstrainedBox(maxHeight: 0.4 × height)` + shrink-wrapped `ListView` + `Scrollbar`, then `Expanded(canvas)` (:632-662).
- **`OpenBook._Actions`** (:668-686) is a right-aligned horizontal `SingleChildScrollView(reverse: true)` Row. It has scrolled sideways since #335 (`fc4912d`). The #339 research doc says the strip "does not scroll" (its :235); the current code does scroll.
- The #340 batches handled phone width by moving screens into `OpenBook` (one page below 720 px) and adding a `book` test per screen at 412×915 with `storybookTheme()` and text scale 2 (`plans/2026-12-10-issue-340-campaign-views-into-book-plan.md:350, :746-752`). None of them added an overflow menu.

### 5. Tests that depend on the play-screen actions

`find.byTooltip`, all at the default 800×600 surface:

| Tooltip | File:line (count) |
|---|---|
| Campaign outline | `outline_review_page_test.dart:966` tap, `:985` findsNothing (2) |
| NPC state | `npc_state_page_test.dart:451, :480` tap, `:492` findsNothing (3) |
| Campaign NPCs | `campaign_cast_test.dart:548` tap (1) |
| Journal | `journal_test.dart:844` tap, `:867` findsNothing (2) |
| Places / Map | `places_page_test.dart:464, :482` tap, `:498-499` findsNothing (4) |
| Reload campaign | `current_scene_test.dart:285`, `hit_points_test.dart:553`, `pacing_prompt_test.dart:244, :261`, `journal_test.dart:868`, `npc_state_page_test.dart:493`, `places_page_test.dart:500` (7) |
| Recap | `conversation_page_test.dart:393` findsOneWidget (1) |
| Text size (composer) | `story_text_size_test.dart` (6) |

By `Key`:
- `open-recap`: `support/recap.dart:9` (`openRecap()`, used 6× in `conversation_page_test`, 8× in `recap_flyout_test`, 3× in `current_scene_test`, 1× each in `client_robustness_test` and `resume_campaign_page_test`), `recap_flyout_test.dart:45, :52`, `conversation_page_test.dart:404`, `client_robustness_test.dart:219`.
- `play-style`: `narrative_play_test.dart:331, :355`.
- `content-limits`: `content_limits_test.dart:404, :427`.
- `campaign-model`: `campaign_model_settings_test.dart:224, :307`.
- `recap-notice-dot`: `client_robustness_test` (1), `recap_flyout_test` (2).

No finder uses `byIcon` for these icons. `integration_test/` has none of these finders.

The `findsNothing` assertions check that a null service hides the action. A closed overflow menu also has no item in the tree, so those assertions would pass whether or not the action is in a closed menu.

In 20 test files the default 800 px width fits all 11 actions (528 px + title). A split chosen by width below 800 px leaves those tests on the full row.

**Existing phone / text-scale patterns:**
- `story_text_size_test.dart:380-415` loops over `(Size(412,915),1.0)`, `(412,915,2.0)` and `(320,568,1.0)`. It uses `tester.view.physicalSize`, `devicePixelRatio = 1` and `platformDispatcher.textScaleFactorTestValue`, then expects `takeException()` to be null. It deliberately pumps without app-bar services and without scene, status or pacing rows. Its comment (:380-384) says the app bar and body overflow "are … left to #339".
- `main_menu_test.dart:22-40` has a `_sizes` map (phone, small phone, landscape, 800×600, 1920, 4K) and `_pumpMenu(textScale:)`.
- `recap_flyout_test.dart:141-160` checks that the fly-out fits at phone and desktop width.
- `client_robustness_test.dart:240+` has a `book` group with `sizeView(tester, size, textScale:)`.
- Tests that touch `LocalDatabase` must call `useIsolatedAppStorage()`. The play tests use `MemoryDatabase` and `SecureStorageCacheStore(MemoryStorage())`.

### 6. Overlap with #339 (on hold)

The #339 research doc is `AzeRPG.worktrees/feat-issue-339-play-screen-storybook/thoughts/shared/research/2026-12-10-issue-339-play-screen-storybook-research.md` (read-only).
- #339 plans to move the play screen from `Scaffold`/`AppBar` to `OpenBook` and put the actions in the book's actions strip (its :352, :386).
- Its open question 4 (:427) asks the same question as #424: strip, facing page, or overflow menu.
- Its open question 5 (:428) asks which panels stay always visible on a narrow layout.
- It counted 10 actions; #419 has since made Recap a button, so there are 11.
- `RecapButton` was written so it can move into any action row.

## Code References

- `client/lib/screens/conversation_page.dart:395-459`: AppBar and the 11 actions
- `client/lib/screens/conversation_page.dart:460-517`: body Column
- `client/lib/screens/conversation_page.dart:794-836`: `_Composer` with the Text size button
- `client/lib/screens/conversation_page.dart:840-859`: `_PacingPrompt` (tallest row at 200%)
- `client/lib/screens/conversation_page.dart:771-789`: `_TurnErrorBanner`
- `client/lib/screens/widgets/recap_flyout.dart:9-40`: `RecapButton`, `showRecap`
- `client/lib/screens/widgets/story_text_size.dart:57-77`: `StoryTextSizeButton` (`MenuAnchor`)
- `client/lib/main.dart:168-184`: production wiring (all services)
- `client/lib/services/app_services.dart:128-133`: Model service null in offline mode
- `client/lib/main.dart:279-340`: `_MenuGrid` 440 px breakpoint, `_ToolsMenu` `MenuAnchor`
- `client/lib/screens/place_details_page.dart:205-240`: Edit icon + "More place actions" `PopupMenuButton`
- `client/lib/theme/open_book.dart:130, :587-607, :632-662, :668-686`: spread width, footer cap, canvas `above` cap, scrolling actions strip
- `client/test/story_text_size_test.dart:380-415`: phone / text-scale loop
- `client/test/support/recap.dart:8-11`: `openRecap()` by key

## Architecture Documentation

- Actions are plain `IconButton`s with a tooltip. Some have a stable `Key`. The #340 convention keeps the icon, tooltip, key and enabled rule when actions move.
- A null service hides its action. Navigation actions `reload()` the controller on return when the target can change the scene or status.
- Responsive layout is done with `LayoutBuilder` and constant thresholds (440, 720). `MediaQuery` sizes are not used.
- Content above or below a flexible area is capped (as a fraction of the height) and scrolls inside the cap, in the book frame.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md:55-60, :129, :135, :175`: the 10-action table, no overflow menu, the test overflow pattern, and the #339 overlap.
- `thoughts/shared/plans/2026-12-11-issue-418-story-text-size-plan.md` and `-419-recap-flyout-plan.md`: #418 kept story scaling to `_MessageList` + input. #419 moved the recap into a button and bottom sheet.
- `thoughts/shared/plans/2026-12-10-issue-340-*-plan.md`: per-screen 412×915 text-scale-2 `book` tests. The play screen was left to #339 (support-and-messages plan :131, :724).

## Related Research

- `thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md`
- `thoughts/shared/research/2026-12-11-issue-419-recap-flyout-research.md`
- #339 research (other worktree, path above)

## Open Questions

1. Which actions stay as icons on a phone, and which go into a "More" menu? A usage-based split (Recap, Journal, Map, Reload as icons) has no telemetry behind it. 4 icons + More = 240 px, which fits 320 px with a short title.
2. Breakpoint: a fixed width (for example 720, to match `OpenBook.spreadWidth`), or measure how many fit? Any breakpoint below 800 px keeps all 20 existing play tests on the full row.
3. Inside the menu, how does Recap show its notice dot and its disabled state (no recap), and how is a busy-disabled item shown?
4. The rows above the story: cap them (for example at 40% as `OpenBook` does, or 1/3) and scroll, or collapse scene + status into one tappable line? Should the error banner, Status line and composer below the list be capped too? At 320×568 ×2.0 the banner + composer + Status line alone are 692 px, more than the whole 512 px body.
5. `_PacingPrompt` at 200%: should the Dismiss button go under the text when narrow? Its current Row gives 568 / 1928 px.
6. Should #424 also give "Play" a minimum width, since it gets 0 px at phone widths, or drop the title on phones?
7. Should #424 avoid work that #339 (moving to `OpenBook`) would redo, for example by building the menu as a reusable widget that `OpenBook.actions` can take?
8. Tests that check `findsNothing` on a tooltip to show that a null service hides the action: should they also open the menu, so the check covers the phone layout?
