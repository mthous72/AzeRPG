# Play screen fits on phones (#424) Implementation Plan

## Overview

On a phone the play screen's app bar clips 3 to 5 of its 11 actions, and at 200% system text the body column overflows by up to 2.5k px, leaving the story list 0 px tall. This plan:
- splits the app bar by width: below 720 px, 3 icons plus a "More actions" menu;
- caps the rows above and below the story list at a share of the body height, and makes those rows scroll;
- stops the composer and the pacing prompt from growing very tall on narrow screens.

Everything stays in `client/lib/screens/conversation_page.dart`. Most of the work is in the tests.

## Current State Analysis

From the research doc (`thoughts/shared/research/2026-12-11-issue-424-play-screen-phone-overflow-research.md`):
- `ConversationPage` is the only screen that still uses `Scaffold` + `AppBar` (`conversation_page.dart:394-459`). There are 11 `IconButton`/`RecapButton` actions, 48 px each (528 px in all). At 412 px only 8 are on screen, and at 320 px only 6. The title "Play" gets 0 px.
- The body is a plain `Column` (`:460-517`). Only `Expanded(_MessageList)` is flexible. Measured at 200% with a scene, 2 status lines, a pacing prompt and an error banner, the overflow is 561 px at 412×915 and 2508 px at 320×568. It is also 16 px at 320×568 ×1.0. The list gets 0 px in each case.
- `_PacingPrompt` (`:840-859`) is the tallest row at 200% (568 / 1928 px). Its Row gives most of the width to the Dismiss button.
- All 20 test files that pump the play screen run at 800 px wide or more, where all 11 actions fit.

### New findings from this planning session (prototype + probe, both reverted and deleted)

I applied the design below as a throwaway prototype and measured it with a throwaway probe: all 11 services, 3 long turns, a scene with objective and pacing, 2 status lines, direct mode, one failed turn for the error banner, `storybookTheme()` and the default theme, `devicePixelRatio = 1`. Afterwards I ran the existing play-screen tests against the prototype.

- **The composer causes about half of the 200% overflow.** The hint "Describe an action or dialogue" wraps, because `hintMaxLines` defaults to the field's `maxLines` (4). That makes `_Composer` 248 px tall at ×2 (152 px at 320 ×1). With `hintMaxLines: 1` it is 104 px at ×2 and 80 px at ×1. Without that fix, 320×568 ×2 left the list 8 px even with every other cap in place.
- **Results with the full design** (caps 0.3 above / 0.2 below on compact; `hintMaxLines: 1`; input capped at 0.25 of the body). No overflow anywhere, with either theme:

| Window, text | Above (cap) | List | Below (cap) | Composer |
|---|---|---|---|---|
| 412×915 ×1.0 | 258 | 350 | 172 | 80 |
| 412×915 ×2.0 | 258 | 326 | 172 | 104 |
| 320×568 ×1.0 | 154 | 176 | 102 | 80 |
| 320×568 ×2.0 | 154 | 152 | 102 | 104 |
| 800×600 ×1.0 (wide caps 0.4 / ⅓) | 204 (natural) | 120 | 140 (natural) | 80 |
| 1280×800 ×1.0 | 184 (natural) | 360 | 120 (natural) | 80 |

- **Worst case.** System text 200%, story text 200% and 5 typed lines at 320×568 overflowed by 162 px before the input height cap. With the cap at 0.25 of the body there was no overflow, and the list kept 126 px.
- **Phone app bar.** Recap, Journal and Map plus More fit at both widths, and "Play" gets 88 px (96–118 px at ×2). The `MenuAnchor` menu fits at 320×568 ×2: 8 items × 48 px, from y = 60 to y = 444.
- **Shares that break existing tests.** Applying the compact shares at desktop width failed 3 existing tests: `conversation_page_test` "shows disconnected state and allows dismissal", and two `campaign_opening_page_test` retry tests. At 800×600 the error banner's Retry/Dismiss buttons were scrolled out of the 0.2 bottom cap. With the wide shares (0.4 / ⅓), all 387 tests in the 19 play-screen test files passed with no hit-test warnings.
- **Caveat.** The probe's Place line did not render (setting `FakeTurnProvider.place` alone did not show it). A Place line adds 20 px at ×1 and 120 px at ×2, inside the capped region, so it changes the scroll extent but not the list height.

## Desired End State

- At widths of 720 px and up, the app bar is exactly as it is now: the same 11 actions in the same order, with the same tooltips, keys and icons.
- Below 720 px the app bar shows Recap, Journal and Map as icons, then a `more_vert` "More actions" button. The button opens a `MenuAnchor` with the other actions. Each menu item has the action's icon as its `leadingIcon`, the tooltip text as its label, and the same `Key`. It is disabled under the same busy rule.
- The rows above the list sit in a region capped at 30% of the body height (40% at 720 px and up), which scrolls when its content is taller. The rows below the list (outcomes, Status, Cancel, banners) are capped at 20% (⅓ at 720 px and up). The composer stays fully visible. Its hint is one line, and its input is capped at 25% of the body height, after which it scrolls inside.
- Below 720 px, `_PacingPrompt` puts Dismiss under the text, right-aligned.
- #418 still holds: only `_MessageList` and the input `TextField` are wrapped in `StoryTextScale`.
- A new widget test file checks 412×915 and 320×568 at system text 1.0 and 2.0: no overflow, the story list keeps a usable height, and every action can be found and opened, directly or through More.

### Key Discoveries:
- Actions and their open handlers: `conversation_page.dart:265-382` (handlers), `:395-459` (actions).
- `RecapButton` already handles its notice dot and enabled state (`widgets/recap_flyout.dart:9-32`). Keeping Recap as an icon on every layout means the menu never has to show them.
- Menu pattern to copy: `_ToolsMenu` `MenuAnchor` + `MenuItemButton` (`main.dart:321-340`).
- Width breakpoint pattern: `LayoutBuilder` + a constant (`_MenuGrid._twoColumnsWidth = 440`, `main.dart:285`; `OpenBook.spreadWidth = 720`, `open_book.dart:130`).
- Height-cap pattern: `_Footer`, `ConstrainedBox(maxHeight)` + `SingleChildScrollView(primary: false)` (`open_book.dart:587-607`). The shares come from `OpenBook.maxLeftShare = 0.4` and the footer's ⅓.
- Phone test pattern: `story_text_size_test.dart:380-415` (`tester.view.physicalSize`, `devicePixelRatio = 1`, `platformDispatcher.textScaleFactorTestValue`, `takeException()` null).
- Wiring all 11 services in a test (as the probe did): `OutlineService(database: db, mode: ProviderMode.offline)`, `NpcStateService(db)`, `JournalService(db)`, `PlacesService(db)`, `CampaignCastService(db, characters: LocalCampaignStore(campaigns: LocalCampaignRepository(db), characters: LocalCharacterRepository(db)))` (see `campaign_cast_test.dart:80-85`), `PlayStyleService(db)`, `ContentLimitsService(db)`, `CampaignModelSettingsService(db)`, `StoryTextSizeStore(db)`, all with `db = MemoryDatabase()`.
- Error banner in a test: a `FakeTurnProvider` subclass whose `play()` returns `Stream.error(const TurnStreamException('…'))` (as `client_diagnostics_test.dart:217`). Send one action.

## What We're NOT Doing

- Moving the play screen into `OpenBook`, or any storybook restyle (#339).
- Changing which text `StoryTextScale` scales (#418).
- Collapsing the scene and status lines into one tappable summary.
- Guaranteeing no overflow at wide-but-short windows (for example landscape phone, 915×412) at extreme text plus story size. The wide caps make this much better, but the AC covers portrait phones only.
- Changing the existing `findsNothing` tooltip tests, or any existing test that opens actions by tooltip. They run at 800 px or more and keep the full row.
- Adding a `Scrollbar` to the capped regions (`_Footer` has none either).
- Editing or commenting on GitHub issue #424.

## Implementation Approach

Two code phases plus a test phase. Each phase is small, and `pwsh tools/check.ps1` passes after each one. The width decision is made once, in a `LayoutBuilder` around the `Scaffold`, and passed down as `compact`. The app bar, the body caps and the pacing prompt all use it, so there is one breakpoint, not three.

## Phase 1: Phone app bar with a "More actions" menu

### Overview
Describe each action once, then render the list as icons (wide) or as icons plus menu items (compact).

### Changes Required:

#### 1. Action descriptors and the split
**File**: `client/lib/screens/conversation_page.dart`
**Changes**:
- Add `static const double _compactWidth = 720;` to `_ConversationPageState`. Doc comment: below it, the app bar shows Recap, Journal and Map with the rest under More, and the body uses the tighter caps (#424). The value matches `OpenBook.spreadWidth`.
- Add a private `_PlayAction` class (label, icon, `VoidCallback? onPressed`, optional `Key`) with `asIcon()` and `asMenuItem()`:

```dart
/// A play-screen action, shown as an icon or as an item in the More
/// menu (#424). The label is the icon's tooltip and the item's text, so
/// it reads the same either way.
class _PlayAction {
  const _PlayAction(this.label, this.icon, this.onPressed, {this.key});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Key? key;

  Widget asIcon() => IconButton(
      key: key, onPressed: onPressed, tooltip: label, icon: Icon(icon));

  Widget asMenuItem() => MenuItemButton(
      key: key,
      onPressed: onPressed,
      leadingIcon: Icon(icon),
      child: Text(label));
}
```

- Replace the inline `actions: [...]` (`:395-459`) with `_appBarActions(controller, compact: compact)`. It builds named, nullable descriptors that keep each `if (widget.x case final x?)` rule, the tooltip, the key and the `controller.busy ? null : …` rule exactly as now:
  - **Wide:** outline, NPC state, cast, play style, content limits, model, `RecapButton`, journal, places, map, reload. This is today's order.
  - **Compact:** `RecapButton`, journal, map, then `_MoreActions` with places, reload, a `Divider`, outline, NPC state, cast, a `Divider`, play style, content limits, model. Leave out a divider when the group next to it is empty.
- Add `_MoreActions` (StatelessWidget), copying `_ToolsMenu`: a `MenuAnchor` whose builder is `IconButton(key: Key('play-more'), tooltip: 'More actions', icon: Icon(Icons.more_vert), onPressed: toggle)`. The button is always enabled; its items carry the busy rule.
- Wrap the `Scaffold` in `LayoutBuilder` (inside the existing `ListenableBuilder`) and compute `final compact = constraints.maxWidth < _compactWidth;`.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes from the worktree root (format, `flutter analyze` with no deprecated-member infos, all tests).
- [x] New tests in `client/test/play_screen_layout_test.dart` (Phase 3 can grow the file; create it now with the app-bar group):
  - At 1280×800 and 800×600: all 11 tooltips are found, each icon lies within the window, and `play-more` is absent.
  - At 412×915 and 320×568: `Recap`, `Journal` and `Map` are icons within the window. `play-more` opens a menu with the other 8 labels, and every item rect is within the window.
  - With `modelSettings: null` (as in offline mode) the menu has no `Model` item.
  - While busy (send on a provider whose stream never ends), the menu items are disabled (`onPressed == null`) and Recap is not.

#### Manual Verification:
- [ ] On a phone-width window (resize the Windows build below 720 px, or use an Android phone), the app bar shows Play, Recap, Journal, Map and ⋮. Each menu item opens its screen or dialog.
- [ ] At desktop width the bar looks unchanged.

**Implementation Note**: After automated verification passes, pause for human confirmation of the manual checks before Phase 2.

---

## Phase 2: Body rows capped and scrolling; compact composer and pacing prompt

### Overview
Keep the story list a usable height at phone sizes and 200% text, without changing what any row shows.

### Changes Required:

#### 1. Capped regions
**File**: `client/lib/screens/conversation_page.dart`
**Changes**:
- Add a private `_CappedRows` widget, copying `_Footer`. It returns `SizedBox.shrink()` when `children` is empty. Otherwise it returns `ConstrainedBox(BoxConstraints(maxHeight: maxHeight))` around `SingleChildScrollView(primary: false, child: Column(mainAxisSize: MainAxisSize.min, children: children))`. Keep the default cross-axis alignment, so rows line up as they do now.
- Wrap the body `Column` in a `LayoutBuilder` and use these shares, as named constants with doc comments:
  - Rows above the list: `compact ? 0.3 : 0.4`. The 0.4 matches `OpenBook.maxLeftShare`.
  - Rows below the list: `compact ? 0.2 : 1 / 3`. The ⅓ matches `_Footer`.
  - Composer input: 0.25 on both layouts.

```dart
body: LayoutBuilder(builder: (context, box) => Column(children: [
  _CappedRows(maxHeight: box.maxHeight * (compact ? _aboveShareCompact : _aboveShare), children: [
    /* session cost or offline notice, Place, Scene, status lines, _PacingPrompt — unchanged */
  ]),
  Expanded(child: StoryTextScale(percent: _textPercent, child: _MessageList(controller: controller))),
  _CappedRows(maxHeight: box.maxHeight * (compact ? _belowShareCompact : _belowShare), children: [
    /* stateOutcomes, Status, Cancel, _ConnectBanner / _TurnErrorBanner — unchanged */
  ]),
  _Composer(..., maxInputHeight: box.maxHeight * _inputShare),
])),
```

- Keep the `// Always wrapped … (#418)` comment on the `Expanded(StoryTextScale(...))`.

#### 2. Composer
**File**: `client/lib/screens/conversation_page.dart` (`_Composer`, `:794-836`)
**Changes**:
- Add `hintMaxLines: 1` to the `InputDecoration`. The hint is then ellipsised, not wrapped.
- Add a `maxInputHeight` parameter (default `double.infinity`) and wrap the field in `ConstrainedBox(constraints: BoxConstraints(maxHeight: maxInputHeight), child: StoryTextScale(...))`. The field keeps `minLines: 1, maxLines: 4` and scrolls inside past the cap.
- Leave `StoryTextScale` where it is: only the field is scaled. Update the class doc comment to mention the cap.

#### 3. Pacing prompt
**File**: `client/lib/screens/conversation_page.dart` (`_PacingPrompt`, `:840-859`)
**Changes**: Add a `compact` flag passed from the page, rather than another `LayoutBuilder`, so the screen has one breakpoint.
- Wide: today's Row.
- Compact: `Row(crossAxisAlignment: start, [Icon, gap, Expanded(Column(crossAxisAlignment: start, [Text('Suggestion: …'), Align(centerRight, Dismiss)]))])`.
- Keep the keys `pacing-prompt` and `pacing-dismiss`.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes. This covers the 19 existing play-screen test files: the prototype passed all 387 tests with these shares.
- [x] New tests in `play_screen_layout_test.dart`, at 412×915 and 320×568 × system text 1.0 and 2.0, with a scene with objective and pacing, 2 status lines and an error banner shown:
  - `tester.takeException()` is null.
  - The `_MessageList` area (find `ListView` under the `Expanded`) is at least 25% of the body height. Measured: at least 152 px of 512 at 320×568 ×2.
  - `pacing-dismiss` and the banner's `Retry` can be reached by `tester.ensureVisible` and then tapped. They scroll into view inside their capped region.
  - Composer: at 320×568 ×2 with story text 200% and 5 typed lines, there is no exception.
  - `story_text_size_test`: the 3-case phone loop still passes. Update its comment at `:380-384`, which says app-bar and body overflow are "left to #339", to point at `play_screen_layout_test.dart` (#424).

#### Manual Verification:
- [ ] On a phone at the largest system font, with a stalled scene and a failed turn, the story is readable. The rows above and below scroll, and Dismiss and Retry can be reached.
- [ ] At desktop size with normal text, the rows look as before. The caps do not bind.

**Implementation Note**: Pause for human confirmation before Phase 3.

---

## Phase 3: Every action opens from a phone, and cleanup

### Overview
Meet the AC that every action "can be found and opened" at both phone sizes and both text scales, and leave the tree clean.

### Changes Required:

#### 1. Open-each-action test
**File**: `client/test/play_screen_layout_test.dart`
**Changes**:
- Write a `_pumpAllServices(tester, {size, textScale, Size? ...})` helper with all 11 services on one `MemoryDatabase`, as in Key Discoveries, plus `theme: storybookTheme()`. Seed the campaign rows with `saveCampaignRows(database, campaignId)` from `support/campaign_rows.dart`, as `content_limits_test.dart:392` does, so the dialogs load.
- For each of the 4 phone configs and each of the 11 labels:
  - If the label is an icon, tap it. Otherwise tap `play-more`, then `find.widgetWithText(MenuItemButton, label)`.
  - Expect the target: `OutlineReviewPage`, `NpcStatePage`, `CampaignCastPage`, `JournalPage`, `PlacesPage` or `MapPage` pushed; an `AlertDialog` / `CampaignModelDialog` for Play style, Content limits and Model; the recap sheet for Recap (with a recap set, via `support/recap.dart`); and `provider` reloaded for Reload campaign.
  - Close the target with `pageBack()` or the dialog's Cancel.
  - After a push, use `pump()` + `pump(const Duration(seconds: 1))` rather than `pumpAndSettle()`. In the planning probe, `pumpAndSettle` hung after some of the pushed pages.
- Probe lesson: one menu tap failed its hit test after a page push that was not undone. Assert each target and pop it before opening the next action, so a failure points at the action rather than cascading.
- No `LocalDatabase` is used. Add the standard comment that `useIsolatedAppStorage()` must be called if a test ever opens one.

#### 2. Cleanup
- Make sure no probe file (`client/test/zz_probe_*`) is left.
- Check the `ConversationPage` class doc and `RecapButton`'s doc (#339 note) for any wording that is now out of date.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes.
- [x] `git status` shows only `conversation_page.dart`, `play_screen_layout_test.dart`, `story_text_size_test.dart` (comment) and the thoughts docs.

**Implementation note (deviation):** the open-each-action test found that `_PlayStyleDialog` (in `conversation_page.dart`) overflowed at 412×915 ×2 and at 320×568 ×1/×2: its content was a plain `Column`. Its content is now wrapped in `SingleChildScrollView`, as `_ContentLimitsDialog` already was. Also: menu-item pushes land a frame after the menu closes, so the test pumps 15 × 100 ms frames rather than `pump(1s)` once.

#### Manual Verification:
- [ ] On an Android phone (or a narrow Windows window) at 100% and 200% system text, every action opens from the bar or from More, and the back button returns to play.

---

## Testing Strategy

### Widget tests (`client/test/play_screen_layout_test.dart`, new):
- App bar split at 1280×800, 800×600, 412×915 and 320×568. Offline mode hides Model. Busy disables the menu items.
- Body: no overflow and list ≥ 25% of the body at 412×915 / 320×568 × 1.0 / 2.0 with every row shown. Worst-case composer.
- Every action opens at the 4 phone configs.
- Follow `story_text_size_test.dart:380-415` for view sizing. Use `storybookTheme()` as the #340 `book` tests do.

### Existing tests:
- No changes expected apart from the comment in `story_text_size_test.dart`. All 20 play-screen test files run at 800 px or more and keep the full row. The wide caps do not bind at 800×600 for their content (verified by prototype).

### Manual Testing Steps:
1. Windows build: narrow the window below 720 px, check the bar and the menu, and open each action.
2. Android phone at the largest font: stalled scene and failed turn. Scroll the top and bottom regions, Dismiss, Retry, type a long multi-line action.
3. Desktop at normal size: compare with the current release; there should be no visible change.

## Performance Considerations

Two `LayoutBuilder`s and two shrink-wrapped `SingleChildScrollView`s with a handful of children each. This is negligible. The `ListenableBuilder` already rebuilds the whole page on each controller change.

## Migration Notes

None. There is no data or settings change.

## Decisions Made Autonomously

1. **Which actions stay as icons on a phone (issue open question 1; research OQ1).**
   - Choice: Recap, Journal and Map, plus a ⋮ "More actions" button. More holds Places, Reload campaign | Campaign outline, NPC state, Campaign NPCs | Play style, Content limits, Model.
   - Rationale: these are the actions used during play. Recap has a notice dot, which a menu would hide. 4 × 48 px still gives "Play" 88 px at 320 px (measured). Reload goes in the menu because the error banner already offers Retry (or reload when offline). Map is the more visual of Map/Places.
   - Revisit if: players miss Reload on phones (swap it with Map), or telemetry shows other habits.
2. **Collapse vs. scroll for the rows above the story (issue open question 2; research OQ4).**
   - Choice: cap and scroll, with no collapsing. Every row stays as it is, and the tree keeps every key and text, so existing tests are unaffected.
   - Rationale: this follows OpenBook's cap-and-scroll pattern and is the smaller change. A collapsed summary is a design choice better made in #339.
   - Revisit if: phone players find the scrolling header awkward. Do the tappable summary in #339.
3. **Breakpoint (research OQ2).**
   - Choice: a fixed 720 px through `LayoutBuilder` (`_compactWidth`, equal to `OpenBook.spreadWidth`). It is not measure-to-fit.
   - Rationale: it is the repo's pattern, simple to test, and keeps the existing 800 px tests on the full row. The full row needs about 672 px with a back button.
   - Revisit if: tablets between 600 and 720 px should get the full row.
4. **Menu widget.**
   - Choice: `MenuAnchor` + `MenuItemButton` (as `_ToolsMenu` and `StoryTextSizeButton`), with the action's icon as `leadingIcon` and the tooltip text as the label. Items reuse the action's `Key` (`play-style`, `content-limits`, `campaign-model`).
   - Rationale: the labels and keys read the same in both layouts (AC "tooltips and screen-reader labels stay the same"). A finder by key works after opening the menu.
   - Revisit if: screen readers announce items differently from the icons. Add `Semantics` or a `Tooltip` to the item.
5. **Recap's notice dot and disabled state in the menu; busy-disabled items (research OQ3).**
   - Choice: Recap is never in the menu. Busy-disabled items use `onPressed: null` (the same rule as the icons). The More button itself stays enabled.
   - Rationale: no new representation is needed, and the player can still see what exists while a turn plays.
   - Revisit if: Recap ever moves into the menu. Use `leadingIcon: Badge(...)` and a disabled item.
6. **More button identity.**
   - Choice: tooltip "More actions", key `play-more`, `Icons.more_vert`.
   - Rationale: follows "More place actions" / `place-more`, shortened because the screen is already "Play".
   - Revisit if: the copy guide prefers "More play actions".
7. **Cap shares.**
   - Choice: compact 0.3 above / 0.2 below; wide 0.4 / ⅓ (OpenBook's own shares); caps on both layouts.
   - Rationale: compact shares measured a list of at least 152 px at 320×568 ×2. Compact shares at 800×600 hid the banner's Retry/Dismiss and failed 3 existing tests, while the wide shares passed all 387.
   - Revisit if: a phone needs more story height (lower the above share) or banners are hard to reach (raise the below share).
8. **The rows below the list are capped too (research OQ4, second part).**
   - Choice: outcomes, Status, Cancel and the banners share one scrolling region.
   - Rationale: at 320×568 ×2 the banner, composer and Status alone (692 px) exceed the body (512 px).
   - Revisit if: Retry gets missed. Pin the banner's actions outside the scroll.
9. **Composer.**
   - Choice: `hintMaxLines: 1`, and the input capped at 25% of the body height (it scrolls inside).
   - Rationale: the wrapped hint alone made the composer 248 px at ×2. Without the cap, 5 typed lines at system 200% and story 200% overflowed by 162 px. Neither changes what `StoryTextScale` scales (#418).
   - Revisit if: the ellipsised hint is unclear on phones. Use a shorter hint.
10. **Pacing prompt (research OQ5).**
    - Choice: on compact, Dismiss goes under the text, right-aligned; wide is unchanged. The page passes `compact` in.
    - Rationale: the prompt was 1928 px at 320 ×2. With this change it is 336 px, inside the scroll region.
    - Revisit if: the layout should follow text scale rather than width.
11. **Title (research OQ6).**
    - Choice: keep "Play" with no minimum width.
    - Rationale: with 4 actions it gets 88 px or more (measured), and AppBar ellipsises it.
    - Revisit if: a back button plus 200% text squeezes it badly. Drop the title on compact.
12. **#339 overlap (research OQ7).**
    - Choice: the `_PlayAction` descriptor list (icon or menu item) stays private in `conversation_page.dart`, and nothing moves to `OpenBook`.
    - Rationale: #339 can feed the same list to `OpenBook.actions`, so nothing is built twice and the scope stays small.
    - Revisit if: #339 starts. Promote `_PlayAction` / `_MoreActions` to `screens/widgets/`.
13. **Existing `findsNothing` tooltip tests (research OQ8).**
    - Choice: leave them. The new file adds one compact-layout check that a null service (Model) is absent from the menu.
    - Rationale: they run on the wide layout, where they are still valid. One compact check covers the menu path.
    - Revisit if: more services become optional on phones.
14. **No `Scrollbar` on the capped regions.**
    - Choice: `SingleChildScrollView(primary: false)` only, as `_Footer` does.
    - Rationale: a `Scrollbar` would need its own `ScrollController`s to avoid clashing with the primary controller.
    - Revisit if: desktop users don't notice that the header scrolls. Add controllers and `Scrollbar`s.
15. **Wide-but-short windows (landscape phone) at extreme text.**
    - Choice: not guaranteed. The shares add up to about 0.98 plus the composer padding on the wide layout.
    - Rationale: the AC is for portrait phones, and this case is rare.
    - Revisit if: landscape phone overflow is reported. Switch the shares by height as well as width.
16. **Test theme and placement.**
    - Choice: one new file, `play_screen_layout_test.dart`, with `storybookTheme()`.
    - Rationale: this follows the #340 `book` tests and keeps the phone grid in one place instead of spread over 20 files.
    - Revisit if: reviewers want the tests in `conversation_page_test.dart`.

## References

- Issue: mthous72/AzeRPG#424
- Research: `thoughts/shared/research/2026-12-11-issue-424-play-screen-phone-overflow-research.md`
- Related plans: `thoughts/shared/plans/2026-12-11-issue-418-story-text-size-plan.md`, `thoughts/shared/plans/2026-12-11-issue-419-recap-flyout-plan.md`
- Patterns: `client/lib/main.dart:279-340` (`_MenuGrid`, `_ToolsMenu`), `client/lib/theme/open_book.dart:130, :587-607, :632-662`, `client/test/story_text_size_test.dart:380-415`
