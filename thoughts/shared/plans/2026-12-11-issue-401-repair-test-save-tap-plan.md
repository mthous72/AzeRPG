# Issue #401: make the repair test's Save changes tap land, and prove it did

## Overview

In `client/test/character_onboarding_test.dart`, the `repair` case of
`import review handles $scenario` taps **Save changes**, but the tap misses
(`Offset(180.6, 1966.0)` in an 800×600 view). The test still passes, because
`_attach()` saves dirty edits itself. This plan makes the tap land and adds an
assertion that only a successful Save can satisfy. It changes test code only.

## Current State Analysis

- The scenario loop (`client/test/character_onboarding_test.dart:72-131`) uses the
  default 800×600 view. The repair branch (105-111) runs `enterText` on Description,
  `ensureVisible(Save changes)`, `tap`, then `pumpAndSettle`.
- `tester.ensureVisible` scrolls but does not pump. The tap uses the stale layout and
  lands at y=1966. Even after a settle, the focused Description field pulls the page
  back (research probe B).
- `CharacterSetupPage._attach()` (`client/lib/screens/character_setup_page.dart:284-302`)
  calls `_editor.save()` when the editor is dirty. That is why the final assertions
  on `client.saved` pass without the Save tap.
- The "Attach character" button is in the pinned `OpenBook` footer, so its tap never
  misses in any scenario.

## Desired End State

- The repair scenario taps Save changes with no "would not hit test" warning.
- Between the Save tap and the Attach tap, the test asserts state that only Save
  changes produces: the status chip reads "Changes saved", and the Source details show
  "Repair status: repaired".
- If the Save tap is removed, or misses, the test fails.
- The other three scenarios behave exactly as before.

### Key Discoveries

- Status chip text: `client/lib/screens/character_card_editor_view.dart:244-263`
  ("Unsaved changes" when dirty, "Changes saved" when `hasSavedEdits`).
- "Repair status: <value>" appears only when the saved provenance has it:
  `character_card_editor_view.dart:536-549`. `save()` sets it:
  `client/lib/services/characters/character_card_editor.dart:477-480`.
- Probe C in the research showed that an 800×2400 view needs no scrolling (max
  extent 0). The tap then lands and produces "Changes saved" and "Repair status:
  repaired".
- The repo convention for tall views is
  `tester.view..physicalSize = ..; ..devicePixelRatio = 1;` plus
  `addTearDown(tester.view.reset)`. See `character_card_editor_test.dart:245-253`,
  `card_repair_test.dart:286-288`, and `useSize` in this file (136-140).
- `character_card_editor_test.dart:426-427, 450-451` already assert the same two
  texts after a Save tap.

## What We're NOT Doing

- No app code changes.
- No change to `character_card_import_test.dart:86-90`. It has the same missed Save
  tap, but it gets a follow-up issue (see Decisions).
- Not setting `WidgetController.hitTestWarningShouldBeFatal` suite-wide.
- Not using `warnIfMissed: false`.
- Not moving the `useSize` helper out of the `book` group.

## Implementation Approach

Give the repair scenario a tall view, 800×2400, so the Save button is on screen
without scrolling. Drop the `ensureVisible` call before Save. Then assert the
post-Save state before tapping Attach. Keep the existing final assertions on
`client.saved`.

## Phase 1: Fix the repair scenario's Save tap and assert its effect

### Changes Required

#### 1. `client/test/character_onboarding_test.dart`

Before `pumpWidget` (line 94), add a tall view for the repair scenario only:

```dart
      if (scenario == 'repair') {
        // The Save button sits at the bottom of a long form (#401). A tall
        // view keeps it on screen, so the tap lands without scrolling.
        tester.view
          ..physicalSize = const Size(800, 2400)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }
```

Replace the repair branch (lines 105-111) with:

```dart
      if (scenario == 'repair') {
        await tester.enterText(
            find.widgetWithText(TextField, 'Description'), 'Revised');
        await tester.pump();
        expect(find.text('Unsaved changes'), findsOneWidget);
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        // Only Save changes produces these; Attach would save too (#401).
        expect(find.text('Changes saved'), findsOneWidget);
        expect(find.text('Repair status: repaired'), findsOneWidget);
      }
```

If `Size` is not already in scope from `package:material_ui/material_ui.dart`, it is.
The `book` group already uses `Size` with the same imports.

Leave the Attach tap (112-114) and the final assertions (115-129) as they are.

### Success Criteria

#### Automated Verification
- [x] The targeted test passes with no missed-tap warning:
      `cd client && flutter test test/character_onboarding_test.dart --reporter expanded 2>&1 | tee ../onboarding.log`,
      then `grep -c "would not hit test" ../onboarding.log` prints `0`.
      Delete `onboarding.log` afterward.
- [x] Full local checks pass: `pwsh -NoProfile -File tools/check.ps1` from the
      worktree root.
- [x] Mutation check: temporarily delete the line
      `await tester.tap(find.text('Save changes'));` and run
      `cd client && flutter test test/character_onboarding_test.dart --plain-name "import review handles repair"`.
      It must FAIL on `expect(find.text('Changes saved'), findsOneWidget)`.
      Restore the line, rerun, and confirm it passes. `git diff` must then show only the
      intended changes.

#### Manual Verification
- [ ] Read the diff. The `invalid`, `mismatch` and `skip` scenarios are unchanged and
      still use the default 800×600 view.

---

## Testing Strategy

- The repair scenario now checks the editor state after Save ("Changes saved",
  "Repair status: repaired") as well as the saved card after Attach.
- The "Unsaved changes" check before the tap confirms that the edit made the editor
  dirty. It stops the post-Save assertions from passing for the wrong reason.
- The mutation check in Phase 1 shows that the new assertions depend on the Save tap.

## Performance Considerations

None. The change touches one test case.

## Migration Notes

None.

## References

- Issue: GitHub mthous72/AzeRPG #401
- Research: `thoughts/shared/research/2026-12-11-issue-401-repair-test-save-tap-research.md`
- Similar assertions: `client/test/character_card_editor_test.dart:426-427, 450-451`
- Tall-view pattern: `client/test/character_card_editor_test.dart:245-253`

## Decisions Made Autonomously

1. **How should the Save tap be made to land?**
   - Choice: a tall 800×2400 view for the repair scenario. No scrolling.
   - Rationale: research probe C verified it. It matches the repo's convention for
     editor tests (800×3200 in `character_card_editor_test.dart` and
     `card_repair_test.dart`). It does not depend on focus or scroll timing, which is
     what broke the current tap. The alternatives (unfocus + `ensureVisible` + settle,
     or `scrollUntilVisible`) also worked in probes D and E, but they add test-only
     focus handling and stay sensitive to layout changes.
   - Revisit if: someone wants this test to cover scrolling at 800×600. Then use probe
     E (`pump`, then `scrollUntilVisible` on the page-0 Scrollable, then
     `pumpAndSettle`, then tap). If the form grows past 2400 px, the warning would
     return. The mutation check and the warning grep would catch that.
2. **Should the size apply to the whole loop or only to `repair`?**
   - Choice: only to `repair`.
   - Rationale: the other scenarios tap only the pinned footer, which never misses. Only
     repair needs the change, so the diff stays small and the other scenarios keep
     their 800×600 coverage.
   - Revisit if: another scenario starts tapping form buttons.
3. **Should `useSize` be lifted out of the `book` group?**
   - Choice: no. Write the three-line view setup inline in the repair branch.
   - Rationale: the setup has one new caller. Moving the helper would touch the `book`
     group's tests, which is beyond what this ticket needs.
   - Revisit if: more tests at the top level of this file need a custom size. Then
     lift `useSize` into `main()` and use it in both places.
4. **Which assertion proves that Save happened?**
   - Choice: assert both "Changes saved" and "Repair status: repaired" after the Save
     tap and before Attach. Also assert "Unsaved changes" before the tap.
   - Rationale: the research showed that neither text appears without a successful
     Save. Attach saves dirty edits itself, so assertions after Attach cannot prove
     the Save tap. The check before the tap confirms that the edit took effect.
   - Revisit if: the chip or Source wording changes in
     `character_card_editor_view.dart`. Update the strings to match.
5. **Should `character_card_import_test.dart:86-90` be fixed in this PR?**
   - Choice: no. Leave it for a follow-up issue, which the orchestrator or user can file
     (this run does not post to GitHub).
   - Rationale: the ticket covers only the onboarding repair test. The task says to keep
     this plan small and test-only. That test needs its own analysis of which state
     proves its Save tap.
   - Revisit if: the reviewer wants both missed taps fixed together. The same tall-view
     approach applies.
6. **Should missed taps be fatal suite-wide (`hitTestWarningShouldBeFatal`)?**
   - Choice: no.
   - Rationale: #401 does not ask for it. It would fail
     `character_card_import_test.dart` right away, until that test is fixed.
   - Revisit if: the follow-up for `character_card_import_test.dart` lands. Then
     setting the flag in `flutter_test_config.dart` would stop this class of bug from
     coming back.
7. **Should the plan follow the Motz .NET SOPs?**
   - Choice: no SOP-driven changes.
   - Rationale: AzeRPG is a Flutter/Dart project. The SOPs on `M:\` cover .NET desktop
     apps, and the change is one Dart test case.
   - Revisit if: an SOP covers Flutter or test conventions.
8. **How should automated verification prove there are no warnings?**
   - Choice: capture the targeted test run with `--reporter expanded` and grep for
     "would not hit test". Add a manual mutation step that removes the tap and
     confirms the test fails.
   - Rationale: the task requires both. The warning is printed, not raised as a
     failure, so only a grep catches it.
   - Revisit if: `hitTestWarningShouldBeFatal` is turned on later. Then the grep is
     redundant.
