# Recap fly-out on the play screen (#419) Implementation Plan

## Overview

Take the recap out of the play screen's body and show it in a fly-out. A **Recap** button (`Key('open-recap')`, tooltip `Recap`) opens a modal bottom sheet. The sheet shows the recap text (`Key('recap')`) and the recap notice (`Key('recap-notice')`). It scrolls, closes cleanly and follows the controller as the recap changes. The button and the sheet live in one self-contained file, so #339 can move the button into `OpenBook` `actions:` without touching the sheet.

## Current State Analysis

- The recap is an inline `Text(controller.recap, key: Key('recap'))`, third in the body `Column` (`client/lib/screens/conversation_page.dart:372-377`). It shows whenever `controller.recap.isNotEmpty`.
- The recap notice is an inline `Text(notice, key: Key('recap-notice'))` lower in the same column (`conversation_page.dart:407-410`).
- `ConversationController.reload()` sets `recap`/`recapNotice` and runs after every finished turn (`conversation_controller.dart:161-260`, `:383`). If a reload fails, the controller keeps the last recap and sets the notice. If the first load fails, `recap == ''` and the notice is set.
- `LocalRecap.empty` (`'No turns have been played yet.'`, `local_recap.dart:10`) is not empty.
- The play screen is still a `Scaffold` + `AppBar` with 10 `IconButton` actions (`conversation_page.dart:305-368`). #339 will replace this with `OpenBook` but has no code yet.
- `lib/` has no bottom sheets or drawers. The theme already styles `bottomSheetTheme` as a parchment slip (`storybook_theme.dart:102-108`), and `docs/design/storybook-theme.md:40` says not to style sheets per screen. There is no `drawerTheme`.
- Nine tests find the recap inline and one finds `recap-notice` inline (research section 3).

## Desired End State

- The play screen body has no recap and no recap notice.
- The app bar has a Recap `IconButton` placed just before Journal. Its key is `open-recap` and its tooltip is `Recap`.
  - It is **disabled** when `recap.isEmpty && recapNotice == null`.
  - When `recapNotice != null` it shows a small `Badge` dot, so the player knows there is a notice to read.
  - It stays enabled while a turn is playing, because reading the recap changes nothing.
- Tapping the button opens a modal bottom sheet with:
  - the heading "The story so far" (`titleLarge`),
  - a close `IconButton` (`Key('close-recap')`, tooltip `Close`),
  - a scrollable body with the notice (if any) above the recap text (if any).
- The sheet closes with the close button, the Back button or Esc, or a tap on the barrier.
- The sheet rebuilds from the controller (`ListenableBuilder`). If a reload finishes while it is open, it shows the new text.
- Width is capped by the Material 3 default bottom-sheet max width (640). At phone width it fills the width, and at desktop width it is centred.
- `pwsh -NoProfile -File tools/check.ps1` passes.

### Key Discoveries:
- `conversation_page.dart:372-377` and `:407-410` are the only places the recap and notice are shown.
- `ConversationController` is a `ChangeNotifier`, so the sheet can listen to it directly and update live (`conversation_controller.dart:383`).
- `FakeTurnProvider.recap` is a mutable field (`test/support/fakes.dart:203`), so tests can change it between reloads. `play()` can change it during a turn, as `_MovingProvider` does with `place` (`current_scene_test.dart:375-387`).
- Phone-width tests use `tester.view.physicalSize` + `devicePixelRatio = 1` + `addTearDown(tester.view.reset)` (`campaign_cast_test.dart:560-562`).
- Tests that use the theme pump `MaterialApp(theme: storybookTheme(), ...)` (`package:azerpg_client/theme/storybook_theme.dart`, used in 16 test files).
- Spacing tokens: `StorybookSpacing.small/medium/page/large` (`storybook_theme.dart:37-44`).

## What We're NOT Doing

- No move of the play screen to `OpenBook`, and no rework of the app bar actions. Both belong to #339.
- No "recap changed since last opened" dot. The issue lists it as optional, and it would need per-campaign "last seen" state. The notice dot is a different thing and is in scope.
- No end drawer or side panel, and no new `drawerTheme`.
- No changes to how the recap is built, stored or cached (`local_recap.dart`, `conversation_controller.dart`, `conversation_cache.dart`).
- No new theme tokens or colour pairs. Text uses `textTheme` styles in their default colours, so `storybook_theme_test.dart` does not change.
- No fix for the crowded app bar at phone width. That problem already exists, and #339 owns it.

## Implementation Approach

Phase 1 builds a public, self-contained `RecapButton` widget in `client/lib/screens/widgets/recap_flyout.dart` and tests it on its own against a real `ConversationController`. Phase 2 adds it to the play screen, removes the two inline widgets and updates the existing tests so they open the fly-out. For #339 the hand-off is one line: `RecapButton(controller: controller)` moves from `AppBar.actions` to `OpenBook.actions`.

Implementers should read `docs/design/storybook-theme.md` (rules at :40 and :45-55) before writing the widget. See the SOP decision below.

---

## Phase 1: Self-contained recap button and fly-out

### Overview
Add the widget file and its own widget tests. The play screen does not change in this phase.

### Changes Required:

#### 1. New widget file
**File**: `client/lib/screens/widgets/recap_flyout.dart` (new)
**Changes**: A public `RecapButton` and the private sheet it opens. Sketch:

```dart
import 'package:material_ui/material_ui.dart';

import '../../services/conversation/conversation_controller.dart';
import '../../theme/storybook_theme.dart';

/// Opens the campaign recap and any recap notice in a fly-out (#419).
/// Disabled while there is neither. A dot marks a notice. Self-contained,
/// so the play screen can put it in any action row (#339).
class RecapButton extends StatelessWidget {
  const RecapButton({required this.controller, super.key});

  final ConversationController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final notice = controller.recapNotice != null;
          final available = controller.recap.isNotEmpty || notice;
          return IconButton(
              key: const Key('open-recap'),
              tooltip: 'Recap',
              onPressed: available ? () => showRecap(context, controller) : null,
              icon: Badge(
                  key: const Key('recap-notice-dot'),
                  isLabelVisible: notice,
                  child: const Icon(Icons.history_edu_outlined)));
        },
      );
}

/// Shows the recap in a bottom sheet that follows [controller].
Future<void> showRecap(BuildContext context, ConversationController controller) =>
    showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        builder: (context) => _RecapSheet(controller: controller));

class _RecapSheet extends StatelessWidget { ... }
```

Details of `_RecapSheet`:
- Wrap it in `ListenableBuilder(listenable: controller)` so it rebuilds while open.
- Layout is `Column(mainAxisSize: MainAxisSize.min)`:
  1. A header row with padding from `StorybookSpacing`. It holds `Expanded(Text('The story so far', style: textTheme.titleLarge))` and an `IconButton(key: Key('close-recap'), tooltip: 'Close', icon: Icon(Icons.close), onPressed: Navigator.of(context).pop)`.
  2. `Flexible(SingleChildScrollView(key: Key('recap-scroll'), padding: EdgeInsets.fromLTRB(page, 0, page, page), child: Column(crossAxisAlignment: start, children: [...])))`.
- Body children, in this order:
  - When the notice is set: `Row(Icon(Icons.info_outline, size: 18), SizedBox(width: small), Expanded(Text(notice, key: Key('recap-notice'), style: textTheme.bodySmall)))`, then `SizedBox(height: medium)`.
  - When the recap is not empty: `Text(recap, key: Key('recap'))`. Keep the #387 comment: the recap carries its own label.
  - When both are empty: `Text('No recap yet.', key: Key('recap-empty'))`. The button prevents this on open, so it only shows if state changes while the sheet is open.
- Do not set colours, shapes or fonts. `bottomSheetTheme` provides the parchment slip.
- Keep the default `isScrollControlled: false`. The sheet is then capped at 9/16 of the screen height, and longer recaps scroll inside the `Flexible`.

#### 2. Widget tests for the fly-out
**File**: `client/test/recap_flyout_test.dart` (new)
**Changes**: Pump `MaterialApp(theme: storybookTheme(), home: Scaffold(appBar: AppBar(actions: [RecapButton(controller: c)])))`. Build `c` as a real `ConversationController(campaignId: 'c', streamClient: provider.client, cache: ConversationCache(SecureStorageCacheStore(MemoryStorage()), 'c'))`. Call `await tester.runAsync(c.reload)`, then pump.
- **Empty state**: with `FakeTurnProvider()` (recap `''`, no notice), the `open-recap` button's `onPressed` is null. Tapping it opens nothing (`find.byKey(Key('recap'))` finds nothing).
- **Opens and shows the recap**: with `recap: 'Recap: So far.'`, tap `open-recap`. Expect `Key('recap')` text to equal `'Recap: So far.'` and `Key('recap-notice')` to find nothing.
- **Closes with the close button**: tap `close-recap`, settle, `Key('recap')` finds nothing.
- **Closes on barrier tap**: `tester.tapAt(const Offset(10, 10))`, settle, gone.
- **Closes with Back**: `await tester.pageBack()` or `Navigator.maybePop` via `tester.binding.handlePopRoute()`, settle, gone.
- **Live update**: open the sheet, set `provider.recap = 'Recap: Later.'`, run `c.reload()` in `runAsync`, pump. The sheet text is now `'Recap: Later.'`.
- **Notice only**: use a provider whose `loadRecap` throws (copy `_RecapFailingProvider` from `client_robustness_test.dart:30`, or add a small local subclass). The button is enabled and the badge is visible (`tester.widget<Badge>(find.byKey(Key('recap-notice-dot'))).isLabelVisible`). After tapping, `recap-notice` is shown and `recap` is not.
- **Long recap scrolls**: use a recap of about 200 lines (`List.filled(200, 'line').join('\n')`). After opening, `tester.drag(find.byKey(Key('recap-scroll')), Offset(0, -2000))` throws no overflow (`tester.takeException()` is null).
- **Phone and desktop widths**: for `Size(412, 915)` and `Size(1440, 900)` (physical size, DPR 1, `addTearDown(tester.view.reset)`), open the sheet with a long recap. Expect no exception, the close button can be hit, and the sheet width is at most 640 (`tester.getSize(find.byType(BottomSheet)).width <= 640`). At 412 the sheet is 412 wide.

### Success Criteria:

#### Automated Verification:
- [x] New tests pass: `cd client; flutter test test/recap_flyout_test.dart`
- [x] Full gate passes: `pwsh -NoProfile -File tools/check.ps1` (format, analyze, all tests)

#### Manual Verification:
- [ ] None in this phase. The widget is not on any screen yet.

**Implementation Note**: When the automated checks pass, go on to Phase 2. Phase 1 has no manual step.

---

## Phase 2: Put it on the play screen and update existing tests

### Overview
Remove the inline recap and notice, add `RecapButton` to the app bar, and change the existing tests to open the fly-out.

### Changes Required:

#### 1. Play screen
**File**: `client/lib/screens/conversation_page.dart`
**Changes**:
- Import `widgets/recap_flyout.dart`.
- In `AppBar.actions`, put `RecapButton(controller: controller)` just before the Journal button (`:347`). It is always added, with no service gate.
- Delete the inline recap block (`:372-377`) and the inline recap-notice block (`:407-410`).
- Leave place, scene, character status and `_PacingPrompt` as they are.
- The class doc at `:32` can stay as it is ("its history, recap and the turn being played"), because the page still shows the recap through the fly-out.

#### 2. Shared test helper
**File**: `client/test/support/fakes.dart` (or a new `client/test/support/recap.dart` if `fakes.dart` should stay free of widget-tester helpers. Choose whichever matches the existing support files.)
**Changes**: add
```dart
/// Opens the play screen's recap fly-out (#419).
Future<void> openRecap(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('open-recap')));
  await tester.pumpAndSettle();
}
```

#### 3. Update the existing recap tests
Each test below should call `await openRecap(tester)` before its recap assertion. Also add `expect(find.byKey(const Key('recap')), findsNothing)` before opening the fly-out in the first test of each file, so it proves the recap is not inline.

| File | Test | Change |
|---|---|---|
| `client/test/conversation_page_test.dart` | "loads cached history read-only while offline" (:210) | Assert the recap is not inline, open it, then find `'Recap: Saved recap'`. Close the fly-out (`close-recap`) before the `Retry` tap at :213, because the sheet's barrier would block the tap. |
| same | pending-turn reload test (:279) | Open, then assert. This is the last assertion that needs the recap. Put the open after the `TextField`/`Retry` asserts, or close the sheet before them. Moving the open to the end is simplest. |
| same | "recovers a persisted interrupted turn after widget restart" (:314) | Open, then assert, as the last step. |
| same | group "the recap line shows its label once (#387)" (:332-363) | In the group's `open` helper, call `openRecap(tester)` after `pumpAndSettle`. The assertions stay as they are. |
| `client/test/current_scene_test.dart` | :271, :292, :345 | Open, then assert, as the last step. Keep the `Status: ready` check at :293 and :346 before opening, or close the sheet first. Moving the recap assertion to the end is simplest. |
| `client/test/client_robustness_test.dart` | "a recap failure shows a notice and leaves play enabled" (:197-212) | Before opening: `recap-notice` finds nothing inline, the badge dot is visible, and `open-recap` is enabled. Keep the story/status/`TextField` asserts. Then open the fly-out and expect `recap-notice` to find one widget. |
| `client/test/resume_campaign_page_test.dart` | "opens a cached campaign and history while offline" (:52) | Move the recap assertion after the `TextField` assert, open the fly-out, then assert `'Recap: Earlier'`. |

#### 4. New play-screen tests
**File**: `client/test/conversation_page_test.dart` (new group `'the recap fly-out (#419)'`)
- **Not inline**: with `FakeTurnProvider(recap: 'Recap: So far.')`, `Key('recap')` finds nothing until `open-recap` is tapped.
- **Disabled with no recap**: with `FakeTurnProvider()`, `tester.widget<IconButton>(find.byKey(Key('open-recap'))).onPressed` is null.
- **Refreshes after a turn**: use a local provider subclass whose `play()` sets `recap = 'Recap: After the turn.'` and yields one narration, like `_MovingProvider`. Play a turn with the `enterText` / `Send` / `runAsync` pattern from `current_scene_test.dart:354-359`, then open the fly-out. Expect the new text.
- **Inline panels stay**: with `place` and `scene` set, `current-place` and `current-scene` are still found without opening anything.

### Success Criteria:

#### Automated Verification:
- [x] Updated and new tests pass: `cd client; flutter test test/conversation_page_test.dart test/current_scene_test.dart test/client_robustness_test.dart test/resume_campaign_page_test.dart test/recap_flyout_test.dart`
- [x] No inline recap remains: `Grep "Key\('recap'\)" client/lib` matches only `screens/widgets/recap_flyout.dart`
- [x] Full gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] Desktop (`flutter run -d windows`): open a campaign with turns. The recap is not inline. The Recap button sits before Journal, and its tooltip reads "Recap". The fly-out is a parchment slip that scrolls and closes with the X, Esc and an outside click.
- [ ] Phone width (narrow the window to about 400 px, or use an Android emulator): the sheet fills the width, scrolls, and the close button can be reached.
- [ ] Play a turn with the fly-out closed, then open it. The recap shows the new turn.
- [ ] A new campaign with no turns: the button is enabled and the sheet shows "No turns have been played yet."
- [ ] Night mode (candlelight theme): the sheet and text are readable.
- [ ] Place, Scene, character status and the pacing prompt still show inline.

**Implementation Note**: After the automated checks pass, pause so a person can confirm the manual checks before opening the PR.

---

## Testing Strategy

### Unit / widget tests:
- `recap_flyout_test.dart` tests the widget alone against a real `ConversationController`:
  - empty, open, three ways to close, live update, notice only, long scroll, two widths.
- `conversation_page_test.dart` tests the screen:
  - not inline, disabled, refresh after a turn, inline panels kept.
- The ten existing assertions are updated to open the fly-out first.

### Integration tests:
- None. `integration_test/` does not reference the recap.

### Manual Testing Steps:
See the Phase 2 manual checks.

## Performance Considerations

None. One more `ListenableBuilder` sits on the same controller, and its rebuild is a single icon. The sheet listens only while it is open.

## Migration Notes

None. No stored data changes.

## Decisions Made Autonomously

1. **Question:** What form should the fly-out take: an end drawer on desktop with a bottom sheet on phones, or one style everywhere?
   **Choice:** A modal bottom sheet (`showModalBottomSheet`) at every width.
   **Rationale:** `bottomSheetTheme` already styles it as a parchment slip (`storybook_theme.dart:102-108`), and the storybook doc names only dialogs and sheets (`storybook-theme.md:40`). There is no `drawerTheme`. An `endDrawer` would tie the fly-out to the `Scaffold` that #339 replaces with `OpenBook`, while a route-based sheet does not depend on the `Scaffold`. The M3 default width cap of 640 keeps it readable on desktop.
   **Revisit if:** desktop users find a bottom-anchored sheet awkward, or #339 adds a margin/side-note slot in `OpenBook`. Then swap `showRecap` for a side panel. The button API stays the same.

2. **Question:** Should the button be an `AppBar` action now, or sit in the play area?
   **Choice:** An `AppBar` action placed just before Journal.
   **Rationale:** The issue suggests "next to Journal, Places and Map". All screen actions in the app are icon buttons in the action row (`storybook-theme.md:35`), and #339 will move them all into `OpenBook.actions` together. Because `RecapButton` is self-contained, that move is one line.
   **Revisit if:** #339 puts reading panels on a facing page. The button could then sit with them, or be dropped on spreads where the recap is shown inline.

3. **Question:** Should the button be disabled or hidden when there is no recap?
   **Choice:** Disabled, with the tooltip still shown.
   **Rationale:** A stable action row avoids layout shift as the recap loads. Existing state-dependent actions disable with `onPressed: null` rather than hiding (research, Architecture section). The acceptance criterion only requires that an empty fly-out cannot open.
   **Revisit if:** design prefers hiding. Change the `available` check to omit the button.

4. **Question:** What counts as "no recap"?
   **Choice:** `recap.isEmpty && recapNotice == null`. `LocalRecap.empty` ("No turns have been played yet.") counts as a recap and enables the button.
   **Rationale:** It is real, user-facing text that the #387 test already asserts. Treating it as empty would need string matching on the label text.
   **Revisit if:** players find a fly-out that says only "No turns have been played yet." pointless. Then add an `isPlaceholder` signal from the controller, not string matching.

5. **Question:** How does the recap notice stay visible when the recap is empty (first load failed)?
   **Choice:** The button stays enabled whenever a notice exists, and shows a `Badge` dot. The notice is shown inside the fly-out, above the recap. It is no longer inline. `client_robustness_test.dart:208` is updated to check the dot, then open the fly-out and find `recap-notice`.
   **Rationale:** This follows the issue ("show the recap notice inside the fly-out"). The dot keeps the notice discoverable without using body space. The notice says play continues, so it is not urgent enough to stay inline.
   **Revisit if:** players miss the notice. Then show the notice inline as well. It is one line and the key would need care, because two `recap-notice` widgets could exist while the sheet is open.

6. **Question:** Must an open fly-out update live when a turn finishes, or is updating on reopen enough?
   **Choice:** Live. The sheet wraps its body in `ListenableBuilder(listenable: controller)`.
   **Rationale:** It costs almost nothing and meets the acceptance criterion in both readings. The modal barrier blocks Send, so in practice it matters for a turn that finishes after the sheet opens, or for a reload.
   **Revisit if:** nothing expected. Keep it.

7. **Question:** Is the optional "recap changed since last opened" dot in scope?
   **Choice:** No. The only dot is the notice dot (decision 5).
   **Rationale:** It is optional in the issue, and it needs "last seen" state per campaign, either in memory or persisted. Kept out to keep this a small UI change.
   **Revisit if:** the product wants it. Add a follow-up issue; the `Badge` is already in place.

8. **Question:** Should #419 land before #339, or wait for it?
   **Choice:** Land #419 first, on its own.
   **Rationale:** #339 has no code yet (its branch is at `8a0ab6d` with only a research doc). The #419 diff in `conversation_page.dart` is small: one action added and two blocks removed. The fly-out lives in its own file, so #339 rebases with one trivial conflict in the action list.
   **Revisit if:** #339 lands first. Then put `RecapButton` in `OpenBook.actions` and drop Phase 2's `AppBar` edit. Everything else stays the same.

9. **Question:** Should the fly-out have a heading, and what should it say?
   **Choice:** "The story so far" in `titleLarge`, not "Recap".
   **Rationale:** The recap text already begins with its own label ("Recap:" or "Offline recap:"). A "Recap" heading would bring back the label-twice look that #387 removed.
   **Revisit if:** design wants no heading. Drop the `Text` and keep the close button row.

10. **Question:** Which icon, and should the button stay enabled while a turn is playing?
    **Choice:** `Icons.history_edu_outlined`, enabled while busy.
    **Rationale:** A scroll and quill fits the storybook look, and `menu_book_outlined` is already used for Journal. Reading the recap changes no state, unlike the other actions, which disable while busy.
    **Revisit if:** the icon tests poorly, or reading mid-turn causes confusion.

11. **Question:** How should the notice look inside the sheet?
    **Choice:** `Icons.info_outline` plus `textTheme.bodySmall` in its default colour. No error colour.
    **Rationale:** `storybook-theme.md:55` requires adding a new colour pair to the contrast test. Default colours avoid a new pair, and the notice is informational ("You can keep playing").
    **Revisit if:** the notice should look like a warning. Then use `colorScheme.error` and add `error` on `surfaceContainerLow` to `storybook_theme_test.dart`.

12. **Question:** Should the Motz SOPs (`M:\Software Development\Docs\SOP\...`) be followed for this change?
    **Choice:** The plan follows the repo's own `docs/design/storybook-theme.md` rules and the `tools/check.ps1` gate. The SOP documents were not read during planning.
    **Rationale:** The SOPs target .NET/WPF desktop apps. This is a Flutter/Dart client whose look and conventions are set in-repo (#332, #335).
    **Revisit if:** the implementer finds an SOP rule that applies to Flutter UI work. The implementer should read `Development_Best_Practices.md` and `UI-Standards.md` before coding, as the global instructions require, and flag any conflict.

13. **Question:** Where should the shared `openRecap` test helper live?
    **Choice:** In `client/test/support/`, next to the existing fakes.
    **Rationale:** Five test files need it, and `support/` is already shared by them.
    **Revisit if:** the support files are meant to hold only fakes. Then use a small `support/recap.dart`.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/419
- Research: `thoughts/shared/research/2026-12-11-issue-419-recap-flyout-research.md`
- Related: #339 (play screen to `OpenBook`), #387 (recap label once; `thoughts/shared/plans/2026-12-10-issue-387-recap-label-twice-plan.md`)
- Similar patterns:
  - `current_scene_test.dart:349-387` (play a turn that changes provider state)
  - `campaign_cast_test.dart:560-562` (phone width)
  - `conversation_page.dart:207-209` (route-based overlay from an action)
