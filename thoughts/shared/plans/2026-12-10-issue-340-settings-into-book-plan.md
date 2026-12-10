---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#340 (part: settings and forms batch)
branch: feat/issue-340-settings-into-book
base_commit: 35fe877
research: thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md
status: ready
---

# #340 batch: settings and forms into the open book — Implementation Plan

## Overview

Move the two settings pages (campaign settings, OpenRouter settings) from stock
`Scaffold` + `AppBar` into the `OpenBook` frame from #335, and give the form controls of this
batch the storybook look through the theme. The three dialogs in the batch (randomize
settings, model picker, campaign model) stay parchment-slip dialogs and pick up the field
styling from the theme. No feature, action, label, validation message or keyboard behaviour
is lost. Existing widget tests are updated, not removed, and new tests cover the spread, the
single page at large text, the loading state and back.

This PR references #340 ("Part of #340") and does not close it. It completes these #340
checklist items:
- campaign settings and the randomize settings dialog
- OpenRouter settings
- model picker and campaign model dialog

and the text-field part of "forms restyled through the theme" (switches, dropdowns, sliders
and segmented buttons are restyled by the batches that move the screens using them).

All paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Current State Analysis

- `CampaignSettingsPage` (`lib/screens/campaign_settings_page.dart:135-232`) and
  `OpenRouterSettingsPage` (`lib/screens/openrouter_settings_page.dart:83-153`) each build a
  `Scaffold`+`AppBar` for loading and another for the loaded form, with one `ListView(padding:
  EdgeInsets.all(16))`. No app bar actions, no `PopScope`.
- `OpenBook` (`lib/theme/open_book.dart`) offers `OpenBook.pages(title, left, right, actions)`
  and `OpenBook.flow(...)`; owns its `Scaffold` (snack bars and keyboard inset keep working),
  one `ListView` per page with its own controller (keys `open-book-page-0/1`), a heading on
  page 0, a ribbon (tooltip `Back`) only on a route that can pop, Esc (first Esc in a text
  field only unfocuses), 720 px spread breakpoint. `CrashReportsPage`
  (`lib/screens/crash_reports_page.dart:61-109`) is the worked example: spinner inside the
  book while loading.
- `storybook_theme.dart:67-88` sets only `colorScheme`, fonts, `textTheme`, `dialogTheme`,
  `bottomSheetTheme` and the `StorybookArt` extension. Text fields are Material 3 default
  underlined fields. The play screen's input already sets `border: OutlineInputBorder()`
  explicitly (`lib/screens/conversation_page.dart:686`).
- Dialogs: `RandomizeSettingsDialog` (`AlertDialog`, content `SizedBox(width: 520)`,
  `randomize_settings_dialog.dart:112-199`), `ModelPickerDialog` (`Dialog`, 640×680 cap, lazy
  `ListView.builder`, `model_picker.dart:218-302`), `CampaignModelDialog` (`AlertDialog`,
  `campaign_model_dialog.dart:54-83`). All already get the slip look from `dialogTheme`.
- Shared widgets: `CampaignModelFields` (`widgets/campaign_model_fields.dart:21-57`) and its
  `ModelPickerField` (`widgets/model_picker.dart:106-162`) serve both the settings page and the
  play screen's model dialog.
- Tests (all pump a bare `MaterialApp(home: ...)`, no storybook theme, no route below):
  - `test/campaign_settings_page_test.dart:22` drags `find.byType(ListView)`; in a spread there
    are two page `ListView`s, so the finder throws. `:19`, `:46-47`, `:64`, `:68`, `:83`,
    `:88-89` use `find.byType(TextField).at(n)`.
  - `test/campaign_settings_randomizer_test.dart`, `test/model_picker_test.dart`,
    `test/openrouter_settings_page_test.dart`, `test/campaign_model_settings_test.dart` find by
    key, label and text; they should pass unedited at their current view sizes.
- Gate: `pwsh tools/check.ps1` (repo root) runs `flutter pub get`, `dart format
  --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test --reporter
  failures-only` in `client/` (`tools/check.ps1:135-149`). GitHub Actions is disabled.

## Desired End State

- `CampaignSettingsPage` and `OpenRouterSettingsPage` build exactly one `OpenBook.pages`
  (loading and loaded), no `Scaffold`, no `AppBar`. Titles "Campaign settings" and
  "OpenRouter settings" are the page headings.
- In a spread, campaign settings shows the intro, randomize row and the four prompt fields on
  the left page, and the model fields with Save / Preview / Reset on the right page;
  OpenRouter settings shows the key form on the left and the storage note on the right. On a
  single page the order is exactly today's.
- `storybookTheme()` and `candlelightTheme()` set an `inputDecorationTheme`: outlined fields
  with `StorybookRadii.small` corners and labels aligned to the top of multi-line fields. Colours
  come from the scheme defaults (`outline`, `primary` when focused, `error`).
- The five batch files and `campaign_model_fields.dart` take gaps from `StorybookSpacing`
  where a token equals the literal; no colour literals or font names.
- `pwsh tools/check.ps1` passes; no existing test removed.

### Key Discoveries:
- Only `campaign_settings_page_test.dart:22` breaks for certain (two `ListView`s); every other
  existing finder is key/label/text based or index-based with the same tree order (left page
  children precede right page children in the tree).
- `OpenBook` with the same type at the same tree position for loading and loaded keeps one
  `State`, so swapping the spinner for the form does not recreate scroll controllers.
- `InputDecorator` resolves border colours from Material 3 defaults when the theme's `border`
  is an `OutlineInputBorder` with the default side, so setting only the shape gives
  `outline`/`primary`/`error` colours already covered by the contrast tests
  (`test/storybook_theme_test.dart:129` "outlines meet 3:1").
- `material_ui` 1.13 takes `InputDecorationThemeData` for `ThemeData.inputDecorationTheme`
  (`material_ui-1.13.0/lib/src/theme_data.dart:1110`).
- No test outside `storybook_theme_test.dart` and `open_book_test.dart` pumps the storybook
  theme, so the field-theme change cannot move layouts in the other ~90 page tests. Integration
  tests (`flutter test integration_test -d windows`, only under `check.ps1 -Release`) run the
  real theme and find by text/key.
- `ListView` children are stretched to page width, as in today's `ListView`, so full-width
  buttons look the same inside the book.

## What We're NOT Doing

- Not moving any other #340 screen (campaign creation, character setup/card editor, NPCs,
  outline review, resume, journal, NPC state, snapshot restore, turn events,
  `StartupErrorApp`), credits (#371), snack bars/banners (`widgets/messages.dart`).
- Not touching the play screen (#339) beyond what the theme changes app-wide; not changing the
  main menu (#337) or transitions (#338).
- Not turning any dialog into a book page; no `OpenBook` builder/lazy constructor; no
  `ParchmentSlip` widget.
- Not adding switch, dropdown, slider, segmented button, chip, checkbox, list tile, button or
  snack bar themes.
- Not adding an unsaved-changes guard, new keys, new actions or a confirmation to Reset/Delete.
- Not changing the randomize dialog's 520 px width or the model picker's 640×680 cap.
- Not changing services (`CampaignSettingsForm`, `OpenRouterConnectionController`), routes or
  openers in `main.dart` / `conversation_page.dart`.
- Not commenting on, labelling or closing #340.

## Implementation Approach

Four phases, each passing `check.ps1` on its own: (1) the field theme, app-wide, with theme
tests and docs, before any screen moves, so its effect is reviewed alone; (2) campaign settings
and the randomize dialog; (3) OpenRouter settings; (4) the model picker and campaign model
dialog (theme-level only), dialog large-text tests, docs and the final gate.

---

## Phase 1: Text fields through the theme

### Overview
Give every text field and `InputDecorator` the storybook look from one place.

### Changes Required:

#### 1. Field theme
**File**: `lib/theme/storybook_theme.dart`, in `_theme(...)` after `bottomSheetTheme`:

```dart
      // Fields are inked boxes on the page (#340). Colours come from the
      // scheme: outline, primary when focused, error.
      inputDecorationTheme: const InputDecorationThemeData(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(StorybookRadii.small),
        ),
        alignLabelWithHint: true,
      ),
```

Leave `filled` at its default (false) so the parchment shows through. Buttons, checkboxes and
list tiles keep Material 3 defaults over the storybook scheme.

#### 2. Theme tests
**File**: `test/storybook_theme_test.dart` — add a `fields` group (change no existing case):
- For both themes: `inputDecorationTheme.border` is an `OutlineInputBorder` with
  `BorderRadius.all(StorybookRadii.small)`; `alignLabelWithHint` is true; `filled` is false.
- For both themes (`testWidgets`): a `Scaffold` with a single-line `TextField(decoration:
  InputDecoration(labelText: 'Name', errorText: 'Required'))`, a multi-line `TextField(maxLines:
  4)` and an `InputDecorator(decoration: InputDecoration(labelText: 'Model'), child: Text('x'))`
  pumps with no exception and shows "Name", "Required" and "Model". (The border itself is
  asserted on the theme data above; the widget test only proves the theme renders.)

#### 3. Docs
**File**: `docs/design/storybook-theme.md`, "Rules for later M7 work": add "Text fields are
outlined by the theme (`inputDecorationTheme`). Don't set `border` per field; give fields a
`labelText`." Under "Open-book frame" add: "Buttons that belong to a form (Save, Test, Reset)
stay labelled buttons in the page content; `actions:` is for small icon actions."

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/storybook_theme_test.dart` passes
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` fails with "pumpAndSettle
      timed out", rerun it alone (`cd client; flutter test test/local_cache_test.dart`) and then
      rerun the gate; it is a known flake unrelated to this change.

#### Manual Verification:
- [ ] Windows, `cd client; flutter run -d windows`: fields on not-yet-moved screens (campaign
      creation, character card editor, outline review, content limits, play input) show
      outlined fields with small corners and readable labels, by day and in dark mode; nothing
      overlaps or clips.

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual check before Phase 2.

---

## Phase 2: Campaign settings and the randomize dialog

### Overview
Swap the page's two `Scaffold`s for one `OpenBook.pages`, keeping every child, and update its
tests.

### Changes Required:

#### 1. Page
**File**: `lib/screens/campaign_settings_page.dart`
**Changes**: import `../theme/open_book.dart` and `../theme/storybook_theme.dart`. Replace
`build` with:

```dart
  @override
  Widget build(BuildContext context) {
    const title = 'Campaign settings';
    if (_loading) {
      return const OpenBook.pages(
        title: title,
        left: [Center(child: CircularProgressIndicator())],
      );
    }
    return OpenBook.pages(
      title: title,
      left: [
        Text(/* intro, unchanged */),
        if (!_canStore) ...[
          const SizedBox(height: StorybookSpacing.small),
          const ErrorText(_notStoredMessage, key: Key('settings-not-stored')),
        ],
        const SizedBox(height: StorybookSpacing.small),
        ListenableBuilder(/* randomize / undo Wrap, spacing: StorybookSpacing.small */),
        const SizedBox(height: StorybookSpacing.page),
        // the four prompt TextFields, unchanged, separated by
        // SizedBox(height: StorybookSpacing.medium)
      ],
      right: [
        CampaignModelFields(form: _form, catalog: widget.models),
        const SizedBox(height: StorybookSpacing.large),
        FilledButton.icon(/* Save settings, unchanged */),
        OutlinedButton(/* Preview director context, unchanged */),
        TextButton(/* Reset campaign settings, unchanged */),
      ],
    );
  }
```

On a single page `right` follows `left`, which reproduces today's order exactly (the
`SizedBox(height: 12)` between the last prompt field and the model fields becomes the gap
between `left` and `right`: end `left` with `SizedBox(height: StorybookSpacing.medium)` so
the single page keeps it). `_randomize`, `_preview` (the "Director prompt preview"
`AlertDialog`), `_save`, snack bars and messages are unchanged.

#### 2. Randomize dialog
**File**: `lib/screens/randomize_settings_dialog.dart`
**Changes**: `SizedBox` gaps 8/12/16 → `StorybookSpacing.small/medium/page`; the 520 width,
the `CheckboxListTile`s, seed validation, `digitsOnly`, `onSubmitted`, enabled states and
actions are unchanged. It picks up outlined fields from Phase 1.

#### 3. Shared model fields
**File**: `lib/screens/widgets/campaign_model_fields.dart`
**Changes**: the two `SizedBox(height: 12)` → `StorybookSpacing.medium`. Nothing else.

#### 4. Tests
**File**: `test/campaign_settings_page_test.dart` (update, remove nothing):
- `:19`: `find.byType(TextField).at(2)` → `find.widgetWithText(TextField, 'Custom system
  instructions')`.
- `:22-23`: delete the `drag(find.byType(ListView), ...)` and its `pump`; the following
  `ensureVisible(saveButton)` already scrolls the right page.
- `.at(0)` → `widgetWithText(TextField, 'Story and tone')`; `.at(5)` →
  `widgetWithText(TextField, CampaignSettingsForm.temperatureLabel)` (import
  `services/settings/campaign_settings_form.dart`); `.at(6)` → `widgetWithText(TextField,
  'Maximum output tokens')`.
- `_useTallView` doc comment: "The book's pages build lazily; a tall view builds every field."
- Add a `book` group:
  - **spread**: 1280×800, dpr 1: one `OpenBook`; the "Story and tone" field is a descendant of
    `Key('open-book-page-0')`; "Save settings", "Preview director context" and "Reset campaign
    settings" are descendants of `Key('open-book-page-1')`; `find.text('Campaign settings')`
    finds one widget; `find.byType(AppBar)` finds nothing.
  - **phone**: 412×915 under `storybookTheme()` with
    `tester.platformDispatcher.textScaleFactorTestValue = 2` (reset in `addTearDown`):
    `tester.takeException()` is null; `scrollUntilVisible(find.text('Reset campaign
    settings'), 200, scrollable: find.descendant(of: find.byKey(Key('open-book-page-0')),
    matching: find.byType(Scrollable)))` reaches it; only page 0 exists.
  - **loading**: a `DefaultPromptSettingsStore` over a repository whose read waits on a
    `Completer` (add a small fake in the test file if `support/fakes.dart` has none): the
    heading "Campaign settings" and a `CircularProgressIndicator` show inside the `OpenBook`;
    after completing, the fields appear.
  - **back**: push the page from a home route with a button; `tester.pageBack()` returns to
    home (ribbon tooltip `Back`).
  - **preview**: tapping "Preview director context" shows "Director prompt preview" and Close
    dismisses it (guards the director-context action).

**Files**: `test/campaign_settings_randomizer_test.dart`, `test/model_picker_test.dart` — no
edits expected. If a `findsOneWidget`/tap fails only because a widget sits on the unbuilt part
of a page, raise that test's view height (per #335 decision 7), do not delete the assertion.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/campaign_settings_page_test.dart test/campaign_settings_randomizer_test.dart test/model_picker_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/screens/campaign_settings_page.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart` as in Phase 1)

#### Manual Verification:
- [ ] Windows: home → Campaign settings: heading on the left page, prompt fields left, model
      fields and the three buttons right; ribbon and Esc go back (first Esc inside a field only
      leaves the field); Randomize opens the slip dialog with outlined Seed/Story/World fields,
      Enter in Seed applies the seed, Apply fills the fields and the "Undo" snack bar works;
      Save, Preview and Reset behave as before.
- [ ] Resize below 720 px: one page, same order as before the change; dark mode readable.

**Implementation Note**: pause for the human to confirm the manual checks before Phase 3.

---

## Phase 3: OpenRouter settings

### Overview
Same swap for the key page.

### Changes Required:

#### 1. Page
**File**: `lib/screens/openrouter_settings_page.dart`
**Changes**: import the theme files. `build`:

```dart
    const title = 'OpenRouter settings';
    if (!_loaded) {
      return const OpenBook.pages(
        title: title,
        left: [Center(child: CircularProgressIndicator())],
      );
    }
    ...
    return OpenBook.pages(
      title: title,
      left: [
        const Text(/* "Your key is stored ... sent only to OpenRouter." */),
        const SizedBox(height: StorybookSpacing.page),
        TextField(/* unchanged: obscureText, autocorrect, suggestions, label, reveal/hide */),
        const SizedBox(height: StorybookSpacing.medium),
        ValueListenableBuilder(/* Save key, unchanged */),
        OutlinedButton(/* Test connection with 18 px spinner, unchanged */),
        TextButton(/* Delete key, unchanged */),
        if (widget.controller.errorMessage case final error?) ErrorText(error),
        const SizedBox(height: StorybookSpacing.page),
      ],
      right: const [
        Text(/* "Browser storage provides weaker protection ..." */),
      ],
    );
```

On one page the order is today's. Snack bars and the controller are unchanged.

#### 2. Tests
**File**: `test/openrouter_settings_page_test.dart` — existing four tests unedited. Add a
`book` group:
- **spread** 1280×800: the key `TextField` and "Save key" under `open-book-page-0`; the
  "Browser storage" text under `open-book-page-1`; no `AppBar`; title found once.
- **phone** 412×915, `storybookTheme()`, text scale 2: no exception; `scrollUntilVisible` to
  the "Browser storage" text on page 0; the reveal button (tooltip "Reveal key") toggles to
  "Hide key".
- **loading**: a key store whose read waits on a `Completer` shows the heading and a spinner
  inside the book; completing shows the field.
- **back**: pushed with `pushNamed`-style `MaterialPageRoute` from a home route;
  `tester.pageBack()` returns home.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/openrouter_settings_page_test.dart test/play_connection_test.dart test/campaign_opening_page_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/screens/openrouter_settings_page.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart`)

#### Manual Verification:
- [ ] Windows: home → OpenRouter settings and play screen → settings icon: key form on the
      left, storage note on the right; reveal/hide, Save, Test (spinner while testing), Delete
      and their snack bars work; returning to the play screen still re-checks the connection.
- [ ] Android phone at the largest font: one page, field and buttons readable, keyboard does
      not cover the focused field (page scrolls), system back goes back.

**Implementation Note**: pause for the human to confirm the manual checks before Phase 4.

---

## Phase 4: Model picker and campaign model dialog; docs and final gate

### Overview
The dialogs stay dialogs; tidy their spacing to tokens, prove they hold up at large text on a
phone under the theme, and finish the docs.

### Changes Required:

#### 1. Model picker
**File**: `lib/screens/widgets/model_picker.dart`
**Changes**: `SizedBox` gaps 8/12 → `StorybookSpacing.small/medium`; dialog padding
`fromLTRB(16, 16, 16, 8)` → `fromLTRB(StorybookSpacing.page, StorybookSpacing.page,
StorybookSpacing.page, StorybookSpacing.small)`; `Padding(EdgeInsets.all(8))` →
`StorybookSpacing.small`. Keep the 4 px gaps, the 640×680 cap, the lazy `ListView.builder`,
keys, tags and colours (all from the scheme).

#### 2. Campaign model dialog
**File**: `lib/screens/widgets/campaign_model_dialog.dart`
**Changes**: `SizedBox(height: 12)` → `StorybookSpacing.medium`. Nothing else.

#### 3. Tests
**File**: `test/model_picker_test.dart` — add a `slip` test: at 360×640 under
`storybookTheme()` with text scale 2, open "Choose model" (scroll to it first), the dialog
shows "Choose a model", `scrollUntilVisible` reaches `model-anthropic/claude-opus` inside the
dialog's `ListView`, tapping it closes the dialog; `takeException()` is null throughout.
**File**: `test/campaign_settings_randomizer_test.dart` — add a `slip` test: the randomize
dialog at 360×640, `storybookTheme()`, text scale 2: no exception, Apply reachable by
`ensureVisible`.
**File**: `test/campaign_model_settings_test.dart` — no edits (play screen is #339's).

#### 4. Docs
**File**: `docs/design/storybook-theme.md`: in "Open-book frame", change "`CrashReportsPage`
is the first screen to use it" to list Crash reports, Campaign settings and OpenRouter
settings. No roadmap edit.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/model_picker_test.dart test/campaign_settings_randomizer_test.dart test/campaign_model_settings_test.dart` passes
- [x] `git diff --stat main -- client/test` shows edits only to the test files named in this
      plan, and `git diff main -- client/test | grep -c "^-.*testWidgets("` is 0 (no test
      removed). Checked against the branch base (`git diff --stat HEAD -- client/test`: 5 named files; 0 removed), because local `main` moved past base 35fe877.
- [x] `git grep -nE "Color\(0x|fontFamily" -- client/lib/screens/campaign_settings_page.dart client/lib/screens/openrouter_settings_page.dart client/lib/screens/randomize_settings_dialog.dart client/lib/screens/widgets/model_picker.dart client/lib/screens/widgets/campaign_model_dialog.dart client/lib/screens/widgets/campaign_model_fields.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` times out, rerun it alone
      and then the gate.

#### Manual Verification:
- [ ] Windows: Campaign settings → Choose model: the slip shows outlined search field, search
      filters, Free/Expensive tags readable, Refresh list works, Use the default model and
      Cancel work; dark mode readable.
- [ ] Play screen → Model icon: the campaign model dialog has outlined fields, validation
      message inline, Save shows "Model saved. Applies from the next turn."
- [ ] Android phone at the largest font: the model picker list scrolls and closes on a tap.

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual checks before opening the pull request. PR body: "Part of #340" (not "Closes"),
listing the three checklist items above.

---

## Testing Strategy

### Unit Tests:
- Theme: `inputDecorationTheme` shape, `alignLabelWithHint`, `filled` for both themes.

### Widget Tests:
- Campaign settings: existing tests with label finders; spread placement; phone at text scale
  2; loading spinner inside the book; `pageBack`; director preview open/close.
- OpenRouter settings: existing four unchanged; spread placement; phone at scale 2; loading;
  `pageBack`.
- Dialogs: randomize and model picker at 360×640, scale 2, under the theme; existing flows
  unchanged.

### Manual Testing Steps:
1. Windows by day and in dark mode: both pages across the 720 px breakpoint; all three dialogs.
2. Android phone, largest font: both pages, keyboard over fields, system back, model picker.
3. Fields on screens not yet moved still look right with the outlined theme.

Note: on Windows `flutter test --name "two words"` runs nothing; use one-word group names
(`book`, `slip`, `fields`).

## Performance Considerations

None material. The pages' children were already in a `ListView`; the book adds its art layer,
already measured in #335. The model picker keeps its lazy builder.

## Migration Notes

None. No stored data, routes or service APIs change. Not-yet-moved screens keep their
`AppBar`s and gain outlined fields.

## Decisions Made Autonomously

Each entry: the choice. Why. Revisit.

1. **Dialogs stay dialogs (research Q1, Q9).** Randomize, model picker, campaign model and the
   director preview stay `showDialog` slips, restyled only through the theme; no dialog becomes
   a book page, so no `OpenBook` builder constructor is needed. Why: each returns a result to
   its opener, the campaign model dialog opens over the play screen (#339), and the picker's
   "details" already sit in each tile. Revisit: if the owner wants the model picker as a
   list/detail spread, add a lazy builder constructor to `OpenBook` then.
2. **Form buttons stay in the page (Q2).** Save settings, Preview, Reset, Randomize, Save key,
   Test connection and Delete key stay labelled buttons in page content, unchanged;
   `actions:` stays unused here. Why: they are form actions with text, not small icon tools;
   moving them would change finders and hide labels. Revisit: if the empty chrome strip looks
   odd once #339 sets the action style.
3. **Page split and order (Q3).** Campaign settings uses `OpenBook.pages`: intro, randomize
   row and four prompt fields left; model fields and the three buttons right. OpenRouter:
   the key form left, the browser-storage note right. On one page the order is exactly today's.
   Why: natural halves, predictable for tests, nothing reordered on phones. Revisit: if the
   right OpenRouter page looks too empty, move the privacy note across.
4. **Form theme scope (Q4).** Add only `inputDecorationTheme` (outlined, `StorybookRadii.small`,
   `alignLabelWithHint`, not filled), app-wide. Checkbox, list tile and button themes keep
   Material 3 defaults over the storybook scheme; switch, dropdown, slider, segmented button and
   chip themes wait for the batches that use them. Effect on unmoved screens: every text field
   in campaign creation, the card editor, outline review, content limits and the play input
   becomes outlined (~8 px taller, 12 px inner inset), and the `DropdownMenu` field too; the play
   input already used an outline. Why: text fields are this batch's only restyled control, one
   theme entry covers all, and no non-theme test is affected. Revisit: if a screen's layout
   suffers, or when #339 styles the play input as a quill line.
5. **Director prompt preview (Q5).** Not director-mode content: it shows the player's own
   campaign settings and is not gated by director mode, so it keeps a plain slip dialog with no
   spoiler marking. Why: the distinct-look rule is for hidden story content
   (`widgets/director_mode.dart`). Revisit: if director mode later gates this preview.
6. **Loading states (Q6).** Spinner inside the book on the left page, heading visible, as crash
   reports does; the separate loading `Scaffold`s go. Why: one frame, no flash of an `AppBar`,
   same `OpenBook` state across loading. Revisit: none expected.
7. **No unsaved-changes guard (Q7).** Leaving still discards unsaved edits, as the `AppBar` back
   did; Esc first only unfocuses a field (#335). Why: a guard is a new feature, not a lost one.
   Revisit: if players lose edits by Esc or the ribbon, add a `PopScope` confirm.
8. **Test updates (Q8).** Rewrite the `ListView` drag and the index `TextField.at(n)` finders as
   label finders; keep existing tests on a bare `MaterialApp` and their view sizes; new tests
   pump `storybookTheme()` for phone/large-text, spread placement, loading, back and preview.
   Why: minimal edits, nothing removed, theme effects tested where they matter. Revisit: if a
   lazily built page drops a widget, raise that test's view height.
9. **Spacing tokens and fixed sizes.** Gaps that equal a token use `StorybookSpacing` in the five
   files and `campaign_model_fields.dart`; 4 px gaps, the randomize dialog's 520 px width and the
   picker's 640×680 cap stay. Material 3 type sizes and shapes (stadium buttons) stay (#332
   decision 12). Why: follows the theme rules without redesigning dialogs. Revisit: when art
   polish (#363) wants bigger or grainier slips.
10. **PR scope.** "Part of #340", completing campaign settings + randomize dialog, OpenRouter
    settings, and model picker + campaign model dialog, plus the text-field part of "forms
    restyled through the theme". Why: owner's batch choice; other items follow in later PRs.
    Revisit: tick the checklist on #340 by hand after merge.

11. **Model picker fits at large text (added during implementation, project owner, 2026-12-10).**
    The picker overflowed on a 360x640 phone at text scale 2 even before this batch: its fixed
    title, search field, note, Refresh row and Cancel were taller than the screen. Fix it in this
    PR: the title, search field, note and the count/Refresh row scroll together with the model
    list in one scroll view (the list stays lazy, for example a `CustomScrollView` with a
    `SliverList`), and the count/Refresh row wraps instead of overflowing sideways. Cancel stays
    reachable. The 640x680 cap stays for large windows. Existing picker tests keep passing, with
    finders updated, not removed. Revisit: if the search field should stay pinned at normal text
    sizes, pin it only when it fits.
    **Tags (same fix, 2026-12-10):** at text scale 2 the trailing "Expensive"/"Free" tag is wider
    than the row and `ListTile` throws. Move the tags out of the trailing slot into the row's
    subtitle, after the price line, in a `Wrap` so they flow onto a new line when needed. Every
    tag still shows with its icon and text; only its place in the row changes.
    At scale 2 the "Expensive" label is still wider than a line on its own, so the tag's label
    is also wrapped in `Flexible` and can break onto a second line. The icon and text are
    unchanged.

## References

- Issue: mthous72/AzeRPG#340 (M7). Related: #335, #332, #337, #338, #339, #363, #371.
- Research: `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`
- Prior plan (format, frame decisions): `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md`
- Frame: `client/lib/theme/open_book.dart:169-192`, `:247-265`, `:500-532`
- Worked example: `client/lib/screens/crash_reports_page.dart:61-109`
- Theme: `client/lib/theme/storybook_theme.dart:67-88`
- Pages: `client/lib/screens/campaign_settings_page.dart:135-232`, `client/lib/screens/openrouter_settings_page.dart:83-153`
- Dialogs: `client/lib/screens/randomize_settings_dialog.dart:112-199`, `client/lib/screens/widgets/model_picker.dart:218-302`, `client/lib/screens/widgets/campaign_model_dialog.dart:54-83`
- Tests: `client/test/campaign_settings_page_test.dart:19-26`, `client/test/storybook_theme_test.dart:129`
- Docs: `docs/design/storybook-theme.md:27-46`
- Gate: `tools/check.ps1:135-149`
