# Issue #427: make the damaged-PNG test's Save changes tap land, and make missed taps fatal

## Overview

In `client/test/character_card_import_test.dart`, the test "shows a safe error for a
damaged PNG and blocks saving" taps **Save changes**, but the tap misses
(`Offset(180.6, 2094.0)` in an 800×600 view). The test still passes, because the PNG
error comes from import diagnostics and `_attach()` saves dirty edits itself. This plan
makes the tap land and adds assertions that only a successful Save can satisfy (Phase 1).
Then it makes every missed tap in `client/test/` fail its test, through
`WidgetController.hitTestWarningShouldBeFatal` in a new `flutter_test_config.dart`
(Phase 2). Test code only.

## Current State Analysis

- `pumpSetup` (`character_card_import_test.dart:51-61`) sets no view size, so the
  default 800×600 applies.
- The test (76-100) runs `enterText` on Name, `pump`, `ensureVisible(Save changes)`,
  `tap`, `pumpAndSettle`. `ensureVisible` does not pump, so the tap uses the layout from
  before the scroll. This is the same cause as #401.
- For this card, Save succeeds: the name is the only required field, and the source error
  blocks only `checkAttach`
  (`client/lib/services/characters/character_import_service.dart:83-87`). After Save the
  chip reads "Changes saved", the Source panel shows "Repair status: repaired"
  (`client/lib/screens/character_card_editor_view.dart:244-263, 536-549`), and the PNG
  error stays.
- No `client/test/flutter_test_config.dart` exists. Nothing in `client/` references
  `hitTestWarningShouldBeFatal` or `testExecutable`.

## Desired End State

- The damaged-PNG test taps Save changes with no "would not hit test" warning, and fails
  if the tap is removed or misses.
- Every widget test under `client/test/` fails on a missed tap instead of printing a
  warning.
- The full suite stays green (research: `+3372 ~1: All tests passed!` with both changes).

### Key Discoveries

- Probe-verified fix (research §4): 800×2400 view, no `ensureVisible`, expect "Unsaved
  changes" before the tap and "Changes saved" plus "Repair status: repaired" after it.
  Save sits at y=2094, about 300 px inside the view.
- The #401 fix (`client/test/character_onboarding_test.dart:93-121`) uses the same
  pattern: `tester.view..physicalSize = ..; ..devicePixelRatio = 1;` plus
  `addTearDown(tester.view.reset)`.
- With the flag on and the Phase 1 fix reverted, this test fails. That proves Flutter
  picks up the config file (research §4).

## What We're NOT Doing

- No app code changes.
- Not changing `pumpSetup` or the other two tests in the group.
- Not using `warnIfMissed: false` anywhere.
- Not adding a config for `client/integration_test/`. `flutter_test_config.dart` applies
  only to tests in its directory and below.
- Not writing separate docs for test config. A comment in the new file covers it.

## Implementation Approach

Phase 1 mirrors the #401 plan for this one test. Phase 2 adds a three-line test config
that makes the missed-tap warning a failure, so this class of bug cannot return silently.
Phase 2 depends on Phase 1: without it, this test fails under the flag.

## Phase 1: Fix the damaged-PNG test's Save tap and assert its effect

### Changes Required

#### 1. `client/test/character_card_import_test.dart`

At the top of the test body (before line 78), add:

```dart
      // Save changes sits at the bottom of a long form (#427). A tall view
      // keeps it on screen, so the tap lands without scrolling.
      tester.view
        ..physicalSize = const Size(800, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
```

Replace lines 86-92 with:

```dart
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Mara');
      await tester.pump();
      expect(find.text('Unsaved changes'), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      // Only Save changes produces these; Attach would save too (#427).
      expect(find.text('Changes saved'), findsOneWidget);
      expect(find.text('Repair status: repaired'), findsOneWidget);
      expect(find.text('PNG has no embedded JSON character metadata'),
          findsOneWidget);
```

Keep the existing comment at 84-85. Leave the Attach steps (93-99) as they are.
`Size` comes from `package:material_ui/material_ui.dart`, already imported (the #401 fix
uses it with the same import).

### Success Criteria

#### Automated Verification
- [x] Targeted test passes with no missed-tap warning. From PowerShell, in `client/`:
      `flutter test "test/character_card_import_test.dart" --reporter expanded 2>&1 | Tee-Object -FilePath ..\import.log`,
      then `(Select-String -Path ..\import.log -Pattern 'would not hit test').Count`
      prints `0`. Delete `import.log` afterward.
- [x] Mutation check: temporarily delete `await tester.tap(find.text('Save changes'));`
      and run
      `flutter test "test/character_card_import_test.dart" --plain-name "shows a safe error for a damaged PNG"`.
      It must FAIL on `expect(find.text('Changes saved'), findsOneWidget)`. Restore the
      line, rerun, confirm it passes.

#### Manual Verification
- [ ] Read the diff. Only this test changed; `pumpSetup` and the other tests are
      untouched.

---

## Phase 2: Make missed taps fatal for all widget tests

### Changes Required

#### 1. New file `client/test/flutter_test_config.dart`

```dart
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Test configuration for every test under client/test/ (#427).
///
/// Flutter runs [testExecutable] around each test file in this directory and
/// below. It does not apply to client/integration_test/.
///
/// A tap that misses its widget fails the test, instead of only printing a
/// "would not hit test" warning. Missed taps let #401 and #427 pass without
/// doing what they claimed. To tap a widget that is off screen, size the view
/// (see character_card_import_test.dart) or scroll and pump first.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  WidgetController.hitTestWarningShouldBeFatal = true;
  await testMain();
}
```

### Success Criteria

#### Automated Verification
- [x] Full local checks pass: `pwsh -NoProfile -File tools/check.ps1` from the worktree
      root (format, analyze, full `flutter test`).
- [x] Fatal-flag check: temporarily revert Phase 1 in the damaged-PNG test (remove the
      tall view, restore the original lines 86-92 with `ensureVisible`), and run
      `flutter test "test/character_card_import_test.dart"` from `client/`. It must FAIL
      with a "would not hit test" error at the Save tap. Restore Phase 1, rerun, confirm
      it passes.
- [x] `git diff` and `git status` show only the Phase 1 test edit and the new config
      file.

#### Manual Verification
- [ ] Read the config comment; it says where test config lives and what it covers.

---

## Testing Strategy

- "Unsaved changes" before the tap confirms the edit made the editor dirty.
- "Changes saved" and "Repair status: repaired" after the tap appear only after a real
  Save. The kept PNG-error expect still checks that saving does not clear the source
  error.
- The Phase 1 mutation check proves the new assertions depend on the tap; the Phase 2
  check proves a missed tap now fails the run.

## Performance Considerations

None.

## Migration Notes

None. Future tests that tap off-screen widgets will fail fast; the config comment says
how to fix them.

## References

- Issue: GitHub mthous72/AzeRPG #427
- Research: `thoughts/shared/research/2026-12-11-issue-427-damaged-png-test-save-tap-research.md`
- Sibling plan: `thoughts/shared/plans/2026-12-11-issue-401-repair-test-save-tap-plan.md`
- #401 fix: `client/test/character_onboarding_test.dart:93-121`

## Decisions Made Autonomously

1. **How should the Save tap be made to land?**
   - Choice: an 800×2400 view, no `ensureVisible`, as in #401.
   - Rationale: probe-verified in the research (no warning, test passes, fails without
     the tap). Same pattern as the merged #401 fix. `scrollUntilVisible` also worked
     (probe row 3) but depends on scroll and focus timing.
   - Revisit if: the form grows past 2400 px. Phase 2 would then fail the test loudly.
2. **Tall view in this test only, or in `pumpSetup` for the group?** (research open
   question)
   - Choice: this test only.
   - Rationale: the other two tests do not tap below the fold; keeping them at 800×600
     keeps the diff small and their coverage unchanged.
   - Revisit if: another test in the group starts tapping form buttons. Then move the
     sizing into `pumpSetup`.
3. **Which assertions prove Save happened?** (research open question)
   - Choice: "Unsaved changes" before the tap; "Changes saved" and "Repair status:
     repaired" after it; keep the PNG-error expect.
   - Rationale: each post-tap text alone fails without the tap; asserting both matches
     #401. The pre-tap check stops the post-tap checks passing for the wrong reason.
   - Revisit if: the chip or Source wording in `character_card_editor_view.dart`
     changes.
4. **Should `hitTestWarningShouldBeFatal` be in this PR?** (research open question)
   - Choice: yes, as Phase 2 in a new `client/test/flutter_test_config.dart`.
   - Rationale: the ticket invites it once this test is fixed; the #401 plan deferred it
     until exactly this point; research showed the full suite passes with it (3372
     passed) and that the config is picked up. It is the guard that stops this bug class
     recurring. No concrete reason against it was found.
   - Revisit if: a later Flutter upgrade or new test makes legitimate off-screen taps
     common. Fix those tests rather than removing the flag; `warnIfMissed: false` on a
     single tap is the escape hatch for a deliberate miss.
5. **Where should the test config be documented?**
   - Choice: a doc comment in `flutter_test_config.dart` only.
   - Rationale: the orchestrator said a comment suffices; no existing test-docs file was
     found to extend.
   - Revisit if: a testing guide is added under `docs/`.
6. **Should the config also cover `client/integration_test/`?**
   - Choice: no.
   - Rationale: out of scope for #427, and the research did not verify integration tests
     under the flag. They run only in `check.ps1 -Release`.
   - Revisit if: a missed tap is found in an integration test.
7. **Should the plan follow the Motz .NET SOPs?**
   - Choice: no SOP-driven changes (same as #401).
   - Rationale: AzeRPG is Flutter/Dart; the SOPs cover .NET desktop apps, and this change
     is test-only.
   - Revisit if: an SOP covers Flutter or test conventions.
8. **How should verification prove there are no warnings?**
   - Choice: PowerShell `Tee-Object` + `Select-String` count for "would not hit test" on
     the targeted run, plus the two mutation checks; run `flutter test` from PowerShell
     with quoted args.
   - Rationale: per the orchestrator, Git Bash mangles the args. After Phase 2 the grep
     is redundant but cheap, and it guards Phase 1 on its own.
   - Revisit if: Phase 2 is dropped or reverted; then the grep is the only guard.
