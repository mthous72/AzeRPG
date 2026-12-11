---
date: 2026-12-11T07:24:28-05:00
researcher: mhouston-motzengineering
git_commit: 18e41e7f0e9decaf1a5f1e3f7d7f455d427b14d4
branch: fix/issue-401-repair-test-save-tap
repository: AzeRPG
topic: "Issue #401: 'import review handles repair' never taps Save changes"
tags: [research, tests, character_onboarding_test, CharacterSetupPage, CharacterCardEditorView, OpenBook, widget-testing]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #401, "import review handles repair" never taps Save changes

**Date**: 2026-12-11T07:24:28-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 18e41e7f0e9decaf1a5f1e3f7d7f455d427b14d4
**Branch**: fix/issue-401-repair-test-save-tap
**Repository**: AzeRPG

## Research Question

In `client/test/character_onboarding_test.dart`, the `repair` case of
`testWidgets('import review handles $scenario')` taps **Save changes**, but the tap
misses. The test still passes. Questions:
- Why does the tap miss?
- How do other tests size the view or scroll?
- Which state can only Save changes produce, so that a new assertion fails if the tap is removed?
- Do the other scenarios, or other tests, also miss taps?

## Summary

- **The warning still appears at this commit (18e41e7).** Only the `repair` scenario
  warns: `Offset(180.6, 1966.0)` (y = 1966, as #401 reports after #400). The
  `invalid`, `mismatch` and `skip` scenarios print no warnings.
- **Why it misses: `tester.ensureVisible` scrolls but does not pump.** In flutter_test,
  `controller.dart:2387` is just `Scrollable.ensureVisible(element(finder))`, with no
  pump. The test taps at once, using the pre-scroll layout, so the tap lands at y = 1966
  in an 800×600 view. A second effect: the Description field still has focus from
  `enterText`, so the next frames scroll the page back to that field (probe B below).
- **Why the test passes anyway.** `_attach()` saves any dirty edits itself
  (`character_setup_page.dart:286`). The saved description ("Revised") and
  `repair_status: repaired` therefore come from **Attach character** alone.
- **State that only Save changes produces (before Attach):**
  - the status chip reads **"Changes saved"**, not "Unsaved changes";
  - the Source details show **"Repair status: repaired"**.
  
  The probe confirmed that neither appears when the tap is skipped.
- **Ways to make the tap land, each verified by a probe (§3):**
  - an 800×2400 view, so no scrolling is needed;
  - unfocus, pump, `ensureVisible`, `pumpAndSettle`;
  - pump, then `scrollUntilVisible` on the page-0 Scrollable.
- **One other test in the repo has the same warning** (out of scope):
  `character_card_import_test.dart` "character setup screen shows a safe error for a
  damaged PNG and blocks saving" (line 88–89, `Offset(180.6, 2094.0)`). It uses the
  same `ensureVisible` then `tap` pattern.

## Detailed Findings

### 1. The test (`client/test/character_onboarding_test.dart:72-131`)
- It loops over `['invalid', 'mismatch', 'skip', 'repair']` and pumps
  `MaterialApp(home: CharacterSetupPage(...))` directly. It does not set a view size, so
  the default 800×600 applies.
- `FakeCharacterStore(card: {'character': ..., 'diagnostics': ...})` supplies the card.
  Its provenance is `{source_format: json, source_name: card.json}`, with no
  `repair_status`.
- Steps:
  - Tap "Import character card", then `pumpAndSettle` (103-104).
  - Repair only (105-111): `enterText(widgetWithText(TextField,'Description'),'Revised')`,
    then `ensureVisible(text('Save changes'))`, `tap`, `pumpAndSettle`.
  - All scenarios (112-114): `ensureVisible` + tap "Attach character" + `pumpAndSettle`.
  - Assertions (115-129): the invalid error text, the role for mismatch, the
    `client.saved` length, and for repair: description, `repair_status == 'repaired'`
    and `source_name`.
- The `book` group in the same file (lines 136-140) already has a helper,
  `useSize(tester, size)`. It sets `tester.view.physicalSize` and `devicePixelRatio = 1`,
  and calls `addTearDown(tester.view.reset)`. The helper is scoped to that group, so the
  scenario loop cannot call it as written.

### 2. The widgets involved
- **`CharacterSetupPage`** (`client/lib/screens/character_setup_page.dart`)
  - `build` (328-418) wraps everything in `OpenBook.pages`:
    - left page: the intro, the import/randomize buttons, and
      `CharacterCardEditorView.form`;
    - right page: `CharacterCardEditorView.details`;
    - `footer`: the error text plus "Attach character" / "Cancel". The footer is pinned
      and always visible, which is why the Attach tap never misses.
  - `_attach()` (284-302): `if ((_editor.isDirty || !_editor.isValid) && !_editor.save())`.
    Attach saves dirty edits before `checkAttach` and `saveCharacter`.
- **`CharacterCardEditorView.form`** (`client/lib/screens/character_card_editor_view.dart:239-336`)
  - Status chip (244-263):
    - "Unsaved changes" when `editor.isDirty`;
    - "Changes saved" when `editor.hasSavedEdits`;
    - no chip otherwise.
  - Buttons (315-333):
    - "Save changes" (`FilledButton.tonal`) is enabled only when `isDirty`;
    - "Undo changes" is enabled only when `isDirty`;
    - "Restore original" is enabled when `isDirty || hasSavedEdits`.
  - The button row is the last child of the long form Column, so it sits at the bottom
    of the left page.
- **Details panel** (`character_card_editor_view.dart:536-549`): under "Source" it lists
  `Repair status: <value>` from the saved card's provenance, only when that value is
  present.
- **`CharacterCardEditor.save()`** (`client/lib/services/characters/character_card_editor.dart:468-497`)
  - When the character differs from the original, it sets
    `provenance.repair_status = 'repaired'` (477-480).
  - It replaces `_saved` and reloads the draft, so `isDirty` becomes false.
  - `hasSavedEdits` (390) becomes true.
- **`OpenBook`** (`client/lib/theme/open_book.dart`)
  - At width ≥ `spreadWidth` (720, line 130) it lays out a spread, so 800×600 is a
    spread.
  - Each page is a `_Page` (553-585): a `ListView(primary: false)` keyed
    `open-book-page-$index`.
  - The footer is a `_Footer` (590-608): a `SingleChildScrollView`, at most a third of
    the page tall.

### 3. Probe results (temporary test file, deleted afterward)
The probe pumped the same page and card at the default size unless noted. "pixels/max"
is the page-0 scroll position and its maximum extent. "chip" counts the "Unsaved
changes" and "Changes saved" texts. "repaired" counts "Repair status: repaired".

| Probe | Steps | Result |
|---|---|---|
| A | no edit; `ensureVisible` | right after `ensureVisible`, pixels go 0 → 1906 but the Save center is still y=1966 (layout not pumped). After `pumpAndSettle`, Save is at y=374 (visible). |
| B | `enterText` Description, `ensureVisible`, `pumpAndSettle` | after settling, pixels=564 and Save is at y=1498 (off screen). The focused field pulled the page back. Chip "Unsaved changes", repaired=0. |
| C | 800×2400 view, `enterText`, pump, tap Save, `pumpAndSettle` | Save at y≈2062 with no scrolling (max=0). After the tap: chip "Changes saved", repaired=1. **No warning.** |
| D | `enterText`, `primaryFocus?.unfocus()`, pump, `ensureVisible`, `pumpAndSettle`, tap | Save at y=374. After the tap: "Changes saved", repaired=1. No warning. |
| E | `enterText`, pump, `scrollUntilVisible(text('Save changes'), 200, scrollable: page-0 Scrollable)`, `pumpAndSettle`, tap | Save at y=374. After the tap: "Changes saved", repaired=1. No warning. |

Before Save (probes B and C0), the chip reads "Unsaved changes" and "Repair status:
repaired" is absent. Either `expect(find.text('Changes saved'), findsOneWidget)` or
`expect(find.text('Repair status: repaired'), findsOneWidget)`, placed after the Save tap
and before Attach, fails if the Save tap is removed or misses.

### 4. How other tests size and scroll
- **Fixed tall view with teardown:**
  - `character_card_editor_test.dart:245-253` uses `pumpPage`, which defaults to
    `Size(800, 3200)`. The same file also uses 1280×2400 and 400×4800.
  - `card_repair_test.dart:286-288` uses 800×3200.
  - `narrative_characters_test.dart:266-268` uses 800×3200.
  - `support/sheet_builder_driver.dart:23-25` uses 1600×16000.
  - All of them set `tester.view..physicalSize = ..; ..devicePixelRatio = 1;` and call
    `addTearDown(tester.view.reset)`.
- **`scrollUntilVisible` with an explicit scrollable:**
  - `character_onboarding_test.dart:186-200` uses
    `on(page0, find.byType(Scrollable)).first` with `maxScrolls: 200`.
  - `character_card_editor_test.dart:699, 717` does the same.
- **Save-related assertions already in the repo:**
  - `character_card_editor_test.dart:426-427`: tap "Save changes", then expect
    "Repair status: repaired".
  - `character_card_editor_test.dart:450-451`: tap "Save changes", then expect
    "Changes saved".
  - These tests use a `tapText` helper (288-291) that taps and then calls
    `pumpAndSettle`, in an 800×3200 view.

### 5. Missed-tap warnings across the client suite
A full `flutter test --reporter expanded` run at 18e41e7 gave 3312 passed and 1 skipped.
It printed exactly two "would not hit test" warnings:
1. `test/character_onboarding_test.dart` "import review handles repair": Save changes,
   `Offset(180.6, 1966.0)` (this ticket).
2. `test/character_card_import_test.dart` "character setup screen shows a safe error for a
   damaged PNG and blocks saving" (lines 86-90): Save changes, `Offset(180.6, 2094.0)`.
   It uses the same `ensureVisible`-then-`tap` pattern in the default 800×600 view
   (out of scope for #401).

## Code References
- `client/test/character_onboarding_test.dart:72-131`: the scenario loop
- `client/test/character_onboarding_test.dart:105-111`: the missed Save tap
- `client/test/character_onboarding_test.dart:136-140`: `useSize` helper (in the `book` group only)
- `client/lib/screens/character_setup_page.dart:284-302`: `_attach` saves dirty edits
- `client/lib/screens/character_setup_page.dart:338-415`: OpenBook pages and the pinned footer
- `client/lib/screens/character_card_editor_view.dart:244-263`: status chip text
- `client/lib/screens/character_card_editor_view.dart:315-333`: the Save/Undo/Restore buttons
- `client/lib/screens/character_card_editor_view.dart:536-549`: Source / "Repair status:" lines
- `client/lib/services/characters/character_card_editor.dart:390, 468-497`: `hasSavedEdits`, `save()`
- `client/lib/theme/open_book.dart:130, 553-608`: spread width, `_Page` ListView, `_Footer`
- flutter SDK `packages/flutter_test/lib/src/controller.dart:2387-2388`: `ensureVisible` has no pump
- `client/test/character_card_import_test.dart:86-90`: the second missed Save tap

## Historical Context (from thoughts/)
- `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md`
  (lines ~382-387) lists the tests that drive the setup page:
  - `character_onboarding_test` and `character_card_import_test` use the default size
    with `ensureVisible`;
  - `character_card_editor_test` uses 800×3200.
  
  #400 moved character setup into `OpenBook`. That move changed the miss offset from
  y=1096 to y=1966.

## Related Research
- `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md`

## Open Questions
- Which way should the tap be made to land?
  - A tall view, such as 800×2400, is simplest; probe C verified it.
  - Unfocus + `ensureVisible` + settle, or pump + `scrollUntilVisible`, keeps the
    800×600 view; probes D and E verified these.
  - pump + `ensureVisible` + pump without unfocusing was not probed. Probe B suggests
    that the focused field may pull the page back.
- Should the size apply to the whole loop or only to `repair`? A larger view does not
  change the other three scenarios: their taps are on the pinned footer.
- Should the `useSize` helper be lifted out of the `book` group so the loop can reuse it?
- Should the same fix go to `character_card_import_test.dart:86-90` in this PR or a
  follow-up? It has the same missed Save tap.
- Should the suite set `WidgetController.hitTestWarningShouldBeFatal = true`, for
  example in `flutter_test_config.dart`? That would make future missed taps fail.
  The ticket does not ask for it.
