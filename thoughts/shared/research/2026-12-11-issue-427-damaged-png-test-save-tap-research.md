---
date: 2026-12-11T07:56:43-05:00
researcher: mhouston-motzengineering
git_commit: e3749a1c476f017e443eee80cc2fc322d9f0a9af
branch: fix/issue-427-damaged-png-test-save-tap
repository: AzeRPG
topic: "Issue #427: 'shows a safe error for a damaged PNG and blocks saving' never taps Save changes"
tags: [research, tests, character_card_import_test, CharacterSetupPage, CharacterCardEditorView, widget-testing, hitTestWarningShouldBeFatal]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #427, the damaged-PNG test never taps Save changes

**Date**: 2026-12-11T07:56:43-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: e3749a1c476f017e443eee80cc2fc322d9f0a9af
**Branch**: fix/issue-427-damaged-png-test-save-tap
**Repository**: AzeRPG

## Research Question

In `client/test/character_card_import_test.dart`, the test "shows a safe error for a
damaged PNG and blocks saving" taps **Save changes**, but the tap misses. The test still
passes. Questions:
- Does the warning still appear?
- How does `pumpSetup` size the view?
- What does the UI show after Save changes for a card with source errors? Does Save
  succeed?
- Which assertion can only a real save satisfy?
- With the fix in place, would `WidgetController.hitTestWarningShouldBeFatal = true`
  keep the full suite green?

## Summary

- **The warning still appears at e3749a1.**
  - It reads `Offset(180.6, 2094.0) ... outside ... Size(800.0, 600.0)`.
  - All 4 tests in the file still pass.
- **`pumpSetup` does not set a view size.** The default 800×600 applies.
  - `pumpSetup` is at `character_card_import_test.dart:51-61`.
  - The test calls `ensureVisible` and then taps at once (lines 88-89).
  - `ensureVisible` does not pump, so the tap uses the layout from before the scroll.
    This is the same cause as #401.
- **Save succeeds for this card.**
  - Typing "Mara" fills the only required field. The source error does not block
    `save()`: it blocks only `checkAttach`.
  - After the save, the chip reads **"Changes saved"**.
  - The Source panel shows **"Repair status: repaired"**, because the damaged PNG preview
    has provenance (`Format: png`, `File: bad.png`).
  - The PNG error stays on screen.
  - Save changes becomes disabled.
- **Probe-verified fix:** use the #401 pattern.
  - Set an 800×2400 view and add `addTearDown(tester.view.reset)`.
  - Remove `ensureVisible`.
  - Before the tap, expect "Unsaved changes".
  - After the tap, expect "Changes saved" and "Repair status: repaired".
  - Result: no warning, and the test passes. With the tap removed, the test fails at the
    "Changes saved" expect.
- **Fatal hit-test warnings:**
  - No `client/test/flutter_test_config.dart` exists today, and nothing in `client/`
    references `hitTestWarningShouldBeFatal` or `testExecutable`.
  - A temporary config that set the flag, on top of the probe fix, gave a full
    `flutter test` result of **3372 passed, 1 skipped, all passed**.
  - With the flag on and the fix reverted, this test fails. That shows the config is
    picked up.

## Detailed Findings

### 1. The test (`client/test/character_card_import_test.dart:76-100`)
- The PNG is `PngBuilder()..tEXt('chara', 'not base64 !!!')` with no image chunk. It
  imports through the real `LocalCampaignStore` (`LocalDatabase` opened in `runAsync`)
  with role `CharacterRole.npc`.
- Steps:
  1. Expect the PNG error.
  2. Run `enterText` on Name with 'Mara', then `pump`.
  3. Call `ensureVisible(Save changes)` and tap it. **This tap misses.**
  4. Call `pumpAndSettle` and expect the PNG error again.
  5. Run `ensureVisible`, tap Attach character, then `pumpAndSettle`.
  6. Expect 'Correct the errors in the source card and import it again.'
- The test passes without a save for two reasons:
  - The error text comes from the import diagnostics, which an unsaved edit does not
    change.
  - `_attach()` saves dirty edits itself (`character_setup_page.dart:285-290`). The
    Attach-blocked message therefore appears whether or not Save was tapped.

### 2. Save path and what the UI shows
- `CharacterCardEditor.save()` (`client/lib/services/characters/character_card_editor.dart:468-497`):
  - It fails only when `!isValid`, that is, when `errors` (393-460) or `sheetErrors` are
    not empty. A name is the only requirement here.
  - When the character differs from `_original`, it sets
    `provenance.repair_status = 'repaired'`.
  - It keeps every original diagnostic that `_resolves` (685+) does not clear. The
    PNG-metadata diagnostic is kept.
- In `CharacterCardEditorView.form` (`client/lib/screens/character_card_editor_view.dart:244-336`):
  - the chip reads "Unsaved changes" when `isDirty`, and "Changes saved" when
    `hasSavedEdits`;
  - Save changes is enabled only when `isDirty`.
- The Source details (`character_card_editor_view.dart:536-549`) print
  `Repair status: <value>` when it is present.
- `CharacterImportService.checkAttach` (`client/lib/services/characters/character_import_service.dart:70-89`)
  returns the "Correct the errors in the source card..." block for diagnostics with
  `blocksAttach`.

### 3. Probe results (temporary file `test/zz_probe_427_test.dart`, deleted)

| Variant | After enterText | After the Save step | After Attach |
|---|---|---|---|
| 800×2400, tap | Save at y=2094, enabled; Unsaved=1 | Save at y=2046, disabled; Changes saved=1; repaired=1; PNG error=1 | blocked=1 |
| 800×2400, no tap | Save at y=2094, enabled; Unsaved=1 | Unsaved=1; Changes saved=0; repaired=0; PNG error=1 | blocked=1 |
| 800×600, pump + `scrollUntilVisible` on the page-0 Scrollable, settle, tap | Save at y=2094 | Save at y=374; Changes saved=1; repaired=1 | blocked=1 |

- Right after the import, Save is at y=1998 and disabled. The name field is empty, so
  no chip is shown.
- At 800×2400, Save at y=2094 leaves about 300 px of margin.

### 4. Probe fix and checks (all reverted)
- **Edit to the real test.** The tall view is set before `pumpSetup`, and `ensureVisible`
  is removed. These expects were added:

  ```dart
  expect(find.text('Unsaved changes'), findsOneWidget);
  await tester.tap(find.text('Save changes'));
  await tester.pumpAndSettle();
  expect(find.text('Changes saved'), findsOneWidget);
  expect(find.text('Repair status: repaired'), findsOneWidget);
  ```
- **Temporary `client/test/flutter_test_config.dart`:**

  ```dart
  Future<void> testExecutable(FutureOr<void> Function() testMain) async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    await testMain();
  }
  ```
- **Results:**

  | Run | Result |
  |---|---|
  | Full `flutter test` (fix + config) | `+3372 ~1: All tests passed!`, with no "would not hit" text in the output |
  | Config + original test (fix reverted) | the test fails with the 2094 warning, now fatal |
  | Fix + config, Save tap removed | fails at line 95: `Found 0 widgets with text "Changes saved"` |
- The worktree was restored afterward. `git status` is clean apart from this doc.

## Code References
- `client/test/character_card_import_test.dart:51-61`: `pumpSetup` (no view size)
- `client/test/character_card_import_test.dart:86-92`: the missed Save tap
- `client/test/character_onboarding_test.dart:93-121`: the merged #401 fix (800×2400
  view, Unsaved/Changes saved/Repair status expects)
- `client/lib/screens/character_setup_page.dart:285-302`: `_attach` saves dirty edits
  and then runs `checkAttach`
- `client/lib/services/characters/character_card_editor.dart:374-390, 464-497, 685-700`:
  `isDirty`, `hasSavedEdits`, `isValid`, `save()`, `_resolves`
- `client/lib/screens/character_card_editor_view.dart:244-263, 315-333, 536-549`: the
  chip, the buttons, and the Source lines
- `client/lib/services/characters/character_import_service.dart:83-87`: the
  source-error attach block

## Historical Context (from thoughts/)
- `thoughts/shared/research/2026-12-11-issue-401-repair-test-save-tap-research.md`:
  - same cause (`ensureVisible` does not pump);
  - the three verified fixes;
  - it named this test as the only other missed tap in the suite (§5).
- `thoughts/shared/plans/2026-12-11-issue-401-repair-test-save-tap-plan.md`: the sibling
  plan; PR #426 merged it.

## Related Research
- `thoughts/shared/research/2026-12-11-issue-401-repair-test-save-tap-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md`

## Open Questions
- Should the tall view be set inside this test only, or in `pumpSetup` for the whole
  group? The other two tests do not tap below the fold.
- Should `flutter_test_config.dart` with `hitTestWarningShouldBeFatal = true` be part of
  this PR, or a separate ticket? The ticket says "consider". The probe shows the full
  suite passes with it once this test is fixed.
- Should the test assert both "Changes saved" and "Repair status: repaired", or only one?
  Either one alone fails without the tap. #401 used both.
