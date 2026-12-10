---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#340 (part: campaign setup flow batch)
branch: feat/issue-340-setup-flow-into-book
base_commit: 2520eef
research: thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md
status: ready
---

# #340 batch: campaign setup flow into the open book — Implementation Plan

## Overview

Move the campaign setup flow from stock `Scaffold` + `AppBar` into the `OpenBook` frame
(#335): campaign creation, character setup with the character card editor, and outline
review. Each screen uses the two-page spread on wide screens and one page on phones. Forms are
restyled through the theme, not rebuilt: labels, validation, keys and keyboard behaviour stay.
Outline review reads as a table of contents (acts as chapter headings, scenes and beats set in
beneath them) without a selection step. Director-only outline notes keep their green, eye-off
"Director only:" marking.

No new `OpenBook` API: character setup's pinned error and Attach/Cancel bar, and its busy
progress bar, use the existing `footer` slot (PR #395). The theme gains two component themes
this batch's forms use: `segmentedButtonTheme` and `chipTheme`.

Existing widget tests are updated, not removed. New `book` tests cover the spread, a 412×915
phone at text scale 2 under `storybookTheme()`, loading, back and the unsaved-changes guard
through the ribbon and Esc.

This PR references #340 ("Part of #340") and does not close it. It completes these #340
checklist items:
- Campaign creation
- Character setup and card editor
- Outline review (table of contents)

All paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Current State Analysis

- **Campaign creation** (`lib/screens/campaign_creation_page.dart:172-236`): `Scaffold(appBar:
  AppBar(title: 'New campaign'))`, no actions; one `ListView(padding: 16)`: Campaign title,
  Premise, `CampaignTypeChoice`, `PlayStyleChoice` (both if `playStyles`), the
  `content-limits-section` `ExpansionTile` with `ContentLimitsEditor` (if `contentLimits`),
  one `ListTile` per `CharacterRole` with a trailing "Set up"/"Change" `OutlinedButton`, the
  opening-greeting choice (`:137-170`), `ErrorText`, and "Create and play"/"Creating…". No
  `PopScope`, dialogs, snack bars or loading state.
- **Character setup** (`lib/screens/character_setup_page.dart:276-359`; the research doc's
  `:513-596` references for this file are wrong, the file is 360 lines):
  `ListenableBuilder(_editor)` → `PopScope(canPop: !_editor.isDirty)` (`:281-285`, discard
  dialog `_confirmLeave` `:252-274`) → `Scaffold` with
  - `AppBar(title: widget.title ?? role.label, bottom: busy ? LinearProgressIndicator(
    semanticsLabel: 'Working on the character') : null)` (`:287-296`);
  - `bottomNavigationBar` (`:297-326`): `SafeArea` → `Material(elevation: 3)` → error above a
    `Wrap` of `FilledButton` attach label/"Working…" and `TextButton` "Cancel" (`maybePop`);
  - body `SafeArea` → `ListView(padding: 16)` (`:327-354`): intro line, `Wrap` of Import /
    Randomize / Generate with LLM / Suggest fixes (`suggest-fixes`), then
    `CharacterCardEditorView`.
  Other dialogs: "Replace this character?" (`:94-113`); snack bar "No fixes to suggest."
  (`:162`).
- **Card editor** (`lib/screens/character_card_editor_view.dart:29-56`): one widget; a
  `LayoutBuilder` puts `_EditorForm` (`:73-217`) beside `_CardDetails` (`:291-405`) when its
  own width ≥ `wideLayout = 840` (`:27`), else stacks them with a 24 px gap. Used only by
  character setup (`character_setup_page.dart:350`).
- **Outline review** (`lib/screens/outline_review_page.dart:324-345`): `Scaffold(appBar:
  AppBar(title: 'Campaign outline'))`, no actions; body switches between a spinner, error +
  "Try again", the generation form (`_form`, `:366-437`, with `_sizeField` `DropdownButton<int>`
  rows `:347-364`) and the outline (`_outline`, `:466-545`: status, play note,
  `DirectorModeSwitch`, brief, then per act a `titleLarge` header + purpose, per scene a
  `titleMedium` header + objective + `DirectorOnly` notes, per beat a `ListTile` with
  `Edit <beat>` and the `More for <beat>` menu; then `ErrorText` and Approve/Regenerate).
- **Frame** (`lib/theme/open_book.dart:169-245`): `OpenBook.pages(title, left, right, actions,
  footer)`, `.flow(...)`, `.canvas(...)`. Own `Scaffold` (snack bars, keyboard inset); ribbon
  back and Esc call `Navigator.maybePop`, so a `PopScope` around the book guards them; with a
  text field focused the first Esc only unfocuses it. `footer` is pinned under the last page,
  key `open-book-footer`, at most a third of the page tall, scrolls if taller. Pages are
  `ListView(children:)` keyed `open-book-page-0/1`. Page text width is at most ~635 px, so the
  editor's 840 px row is never reached inside a page.
- **Theme** (`lib/theme/storybook_theme.dart:67-96`): only `dialogTheme`, `bottomSheetTheme`
  and `inputDecorationTheme` as component themes. `SegmentedButton` (8 uses: 6 in this batch,
  plus `resume_campaign_page.dart:424` import choice and `widgets/places_view_switch.dart:51`)
  and `Chip`/`InputChip` (only in this batch: editor status chip, content-limit theme chips)
  render Material 3 defaults (stadium pills) beside the boxed, radius-4 fields.
- **Tests**: 15 files cover the batch (research §8). All pump a bare `MaterialApp`. Structure
  dependencies: the editor's wide/narrow position tests
  (`test/character_card_editor_test.dart:542-563`), `find.byType(LinearProgressIndicator)`
  while busy (`:533,538`), `find.text('Campaign outline')` once
  (`test/outline_review_page_test.dart:501`), `tester.pageBack()` from the outline (`:547`),
  text counts (`:209-216`), `ListTile` title order (`test/outline_edits_test.dart:404-407`),
  `DirectorOnly` counts (`test/director_mode_test.dart:300-380`), and default 800×600 surfaces
  in several creation/setup tests.
- **Gate**: `pwsh tools/check.ps1` (repo root) runs `flutter pub get`, `dart format
  --output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test --reporter
  failures-only` in `client/` (`tools/check.ps1:146-152`). GitHub Actions is disabled; this
  is the only gate.

## Desired End State

- The three pages build `OpenBook.pages` in every state; no `Scaffold`, no `AppBar`. Titles
  ("New campaign", the role label / `widget.title`, "Campaign outline") are the page headings.
- Spreads (single page: `right` follows `left`, which keeps today's order on phones):

  | Screen | Left page | Right page | Footer |
  |--------|-----------|------------|--------|
  | Campaign creation | title, premise, type, play style, content limits | role rows, greeting choice, error, "Create and play" | none |
  | Character setup | intro, Import/Randomize/Generate/Suggest row, editor form (heading, suggestions, fields, Save/Undo/Restore) | Diagnostics, Source, Preserved data | progress bar while busy, error, Attach / Cancel |
  | Outline form | intro, brief, mode + help | Acts/Scenes/Beats rows, mode note, error, Generate / Cancel | none |
  | Outline view | status, play note, director switch, brief, first half of the acts | remaining acts, error, Approve / Regenerate | none |
  | Outline loading / error | spinner, or error + "Try again" | — | none |

- `CharacterCardEditorView` has two named constructors, `.form(...)` and `.details(...)`;
  `wideLayout` and the 840 px `Row` are gone. On one page form and details stack with the same
  24 px (`StorybookSpacing.large`) gap as today.
- Character setup's `PopScope` wraps the `OpenBook`; ribbon, Esc (second press with a field
  focused), Android back and Cancel all reach "Discard unsaved changes?" when the editor is
  dirty.
- The outline reads as a table of contents: each act heading (`titleLarge`, book face) has a
  hairline rule under it, and its scenes and beats are set in by `StorybookSpacing.page`. No
  title is repeated, no `ListTile` is added, no selection step.
- `segmentedButtonTheme` and `chipTheme` give segmented buttons and chips the field's
  `StorybookRadii.small` corners app-wide. Colours stay from the scheme.
- Gaps in the four files use `StorybookSpacing` where a token equals the literal; no colour
  literals or font names.
- `pwsh tools/check.ps1` passes; no existing test removed or weakened.

### Key Discoveries:
- Children of `left` precede `right` in the tree, so tree-order finders (`shown()` in
  `outline_edits_test.dart`, `.first`/`.last`) keep working across a spread.
- The editor position tests pass unedited with form left / details right: at 1280 px
  `Source` sits ~600 px right of `Name` (> 300), at 400 px it is below.
- `find.byType(LinearProgressIndicator)` finds the indicator in the footer as well as in the
  app bar.
- The footer is always built (not lazily), so tests that `ensureVisible('Attach character')`
  still find it; `Scrollable.ensureVisible` scrolls the footer's own scroll view if needed.
- `places_view_switch.dart:65` already sets colours with `SegmentedButton.styleFrom`; a theme
  `shape` still applies to it (the style only overrides what it sets).
- `outline_review_page_test.dart` uses `MemoryDatabase`; character setup tests use
  `FakeCampaignStore`. Only `test/character_card_import_test.dart` opens a real database and
  already calls `useIsolatedAppStorage()` (`:17`).

## What We're NOT Doing

- Not moving any other #340 screen: turn events, the startup error screen, credits/licenses,
  snack bars and banners (`widgets/messages.dart`). Not touching the play screen (#339),
  transitions (#338), or the map/places work (#350, #351).
- Not adding `OpenBook` API (no `bottomNavigationBar` passthrough, no lazy builder, no
  selection/master-detail helper). Not changing `footer` behaviour or its doc'd cap.
- Not adding unsaved-change guards to campaign creation or the outline form.
- Not turning any dialog into a page: Replace this character?, Discard unsaved changes?, Edit
  beat, Split/Replace beat and Replace the outline in play? stay slips styled by `dialogTheme`.
- Not replacing `DropdownButton<int>` with `DropdownMenu`, `SegmentedButton` with other
  controls, or `ExpansionTile` with a custom section.
- Not adding `switchTheme`, `expansionTileTheme`, `listTileTheme`, `popupMenuTheme` or button
  themes. Not restyling `DirectorOnly`/`DirectorModeSwitch`.
- Not changing any wording, key, tooltip, service, route or opener (`main.dart`,
  `campaign_cast_page.dart`, `conversation_page.dart`, `resume_campaign_page.dart`).
- Not adding a TOC index with anchors/scroll-to, or numbering beats.
- Not commenting on, labelling or closing #340.

## Implementation Approach

Four phases, each passing `check.ps1` on its own: (1) the two component themes and their
tests, before any screen relies on them; (2) campaign creation, the simplest form; (3)
character setup with the split editor and the footer bar; (4) outline review (form and table
of contents), docs and the final gate.

Shared rules for every screen:
- `build` returns `OpenBook.pages(title: ..., left: ..., right: ..., footer: ...)` in every
  state, so the book's `State` (scroll controllers, Esc handler) survives state changes.
- Remove the outer `ListView`/`SafeArea`/`Center`/`Padding(16 or 24)`; the page margin
  replaces them. Keep every child widget, key, label and callback as is.
- Form buttons stay labelled buttons in page content (or, for character setup, in the footer
  where they were pinned before); `actions:` stays unused (none of these pages had app-bar
  actions).
- Gaps: 8/12/16/24 → `StorybookSpacing.small/medium/page/large`; 4 stays; the editor's 180 px
  number boxes stay.
- Imports: `../theme/open_book.dart`, `../theme/storybook_theme.dart`.
- Any new test that opens a real `LocalDatabase` calls `useIsolatedAppStorage(...)`
  (`test/support/app_storage.dart:72`); since #392 `LocalDatabase.open()` throws under
  `flutter test` outside the temp folder. The plan's new tests use fakes and `MemoryDatabase`.
- Group names are one word (`book`, `shapes`): on Windows `flutter test --name "two words"`
  runs nothing.

---

## Phase 1: Segmented button and chip themes

### Overview
Give segmented buttons and chips the same squared, inked-box corners as the outlined fields,
app-wide, before the screens move.

### Changes Required:

#### 1. Theme
**File**: `lib/theme/storybook_theme.dart` (`_theme`, after `inputDecorationTheme`)
**Changes**:

```dart
      // Segmented choices and chips are boxes like the fields (#340), not
      // pills. Colours come from the scheme.
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(StorybookRadii.small),
          ),
          side: BorderSide(color: colors.outline),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(StorybookRadii.small),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
```

If `SegmentedButton.styleFrom` does not take `side` in this Flutter version, use
`ButtonStyle(shape: WidgetStatePropertyAll(...), side: WidgetStatePropertyAll(...))`. No
colour overrides: selected segments stay `secondaryContainer`/`onSecondaryContainer`.

#### 2. Tests
**File**: `test/storybook_theme_test.dart` — add a `shapes` group (change no existing case):
- Under both `storybookTheme()` and `candlelightTheme()`: `segmentedButtonTheme.style!.shape`
  resolves to a `RoundedRectangleBorder` with `StorybookRadii.small` corners; `chipTheme.shape`
  likewise; the chip side colour is the scheme's `outlineVariant`.
- Contrast: confirm the pairs these controls draw are already in the contrast table —
  `onSecondaryContainer` on `secondaryContainer` (selected segment), `onSurface` on
  `surface` (unselected segment, chip label), `outline` on `surface` (segment border, 3:1).
  Add any missing pair for both schemes; do not change thresholds.

#### 3. Docs
**File**: `docs/design/storybook-theme.md`, "Rules for later M7 work": after the text-field
rule add "Segmented buttons and chips are shaped by the theme (`segmentedButtonTheme`,
`chipTheme`). Don't set their shape per screen."

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/storybook_theme_test.dart test/content_limits_test.dart test/relationship_campaign_test.dart test/campaign_portability_page_test.dart` passes
- [x] `cd client; flutter test` passes for the Places tests (`git grep -l PlacesViewSwitch -- client/test` lists them)
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` fails with "pumpAndSettle
      timed out", rerun it alone (`cd client; flutter test test/local_cache_test.dart`) and
      then rerun the gate; it is a known flake unrelated to this change.

#### Manual Verification:
- [ ] Windows, `cd client; flutter run -d windows`: the Places map/list switch and the import
      conflict dialog's choices have squared corners and the same colours as before; nothing
      else changed on Places, Resume campaign or Crash reports.

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual check before Phase 2.

---

## Phase 2: Campaign creation

### Overview
Move the new-campaign form into the book: campaign details on the left page, the cast and
Create on the right.

### Changes Required:

#### 1. Page
**File**: `lib/screens/campaign_creation_page.dart`
**Changes**: `build` returns

```dart
  @override
  Widget build(BuildContext context) => OpenBook.pages(
        title: 'New campaign',
        left: [
          TextField(/* Campaign title, unchanged */),
          TextField(/* Premise, unchanged */),
          if (widget.playStyles) Padding(/* CampaignTypeChoice, unchanged */),
          if (widget.playStyles) Padding(/* PlayStyleChoice, unchanged */),
          if (widget.contentLimits) ExpansionTile(/* unchanged */),
        ],
        right: [
          for (final role in CharacterRole.values) ListTile(/* unchanged */),
          if (_greetingChoice() case final choice?) choice,
          if (_error case final error?) ErrorText(error),
          FilledButton(/* Create and play, unchanged */),
        ],
      );
```

- Padding literals 12 → `StorybookSpacing.medium` (here and in `_greetingChoice`).
- "Create and play" stays a page button at the end of the right page.
- `_setup`, `_create`, validation ("Enter a campaign title." as page error text) unchanged.

#### 2. Tests
Existing creation tests (`character_onboarding_test.dart`, `opening_greeting_choice_test.dart`,
`narrative_campaign_characters_test.dart`, `content_limits_test.dart`,
`relationship_campaign_test.dart`, `narrative_play_test.dart`) are not edited unless a child
on the unbuilt part of a page is no longer found at the default 800×600; then raise that
test's view height (Decision 9). Never delete or loosen an assertion.

**File**: `test/character_onboarding_test.dart` — add a `book` group for the creation page:
- **spread** 1280×800, `playStyles: true, contentLimits: true`: `Campaign title`,
  `campaign-type-choice` and `content-limits-section` under `open-book-page-0`; "Player
  character", "Primary NPC" rows and "Create and play" under `open-book-page-1`;
  `find.byType(AppBar)` nothing; `find.text('New campaign')` one, inside `OpenBook`.
- **phone** 412×915, `storybookTheme()`, text scale 2, `playStyles` + `contentLimits`, content
  limits expanded with romance on: `takeException()` null; `open-book-page-1` absent;
  `scrollUntilVisible` (on page 0's `Scrollable`) reaches "Create and play"; "Set up" on the
  NPC row is tappable and opens `CharacterSetupPage`.
- **back**: pushed from a home route; `tester.pageBack()` returns home (no guard, as today).

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/character_onboarding_test.dart test/opening_greeting_choice_test.dart test/narrative_campaign_characters_test.dart test/content_limits_test.dart test/relationship_campaign_test.dart test/narrative_play_test.dart test/main_menu_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/screens/campaign_creation_page.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart` as in Phase 1)

#### Manual Verification:
- [ ] Windows: main menu → New campaign: details left, cast and Create right; the type, play
      style and content-limits controls work (Relationship still picks Narrative); Set up /
      Change open character setup and return the name; the greeting choice appears for a
      card with alternates; an empty title shows "Enter a campaign title."; Create opens play.
- [ ] Ribbon and Esc go back (the first Esc in a field only leaves the field).
- [ ] Below 720 px: one page, same order as before.

**Implementation Note**: pause for the human to confirm the manual checks before Phase 3.

---

## Phase 3: Character setup and the card editor

### Overview
Split the editor across the spread (form left, card details right), and move the pinned
error/Attach/Cancel bar and the busy progress bar into the book's footer. Keep the
unsaved-changes guard on every way out.

### Changes Required:

#### 1. Editor view
**File**: `lib/screens/character_card_editor_view.dart`
**Changes**: replace the single `build` with two named constructors on the same class:

```dart
/// One part of the form for a [CharacterCardEditor]: the form itself, or
/// the card's diagnostics, source and preserved data. Character setup puts
/// them on facing pages of the book; on one page the details follow the
/// form. A narrative editor shows no game statistics.
class CharacterCardEditorView extends StatelessWidget {
  const CharacterCardEditorView.form(
      {required this.editor, this.enabled = true, this.roleLabel, super.key})
      : _details = false;

  const CharacterCardEditorView.details({required this.editor, super.key})
      : enabled = true,
        roleLabel = null,
        _details = true;

  final CharacterCardEditor editor;
  final String? roleLabel;
  final bool enabled;
  final bool _details;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: editor,
        builder: (context, _) => _details
            ? _CardDetails(
                card: editor.card,
                diagnostics: editor.diagnostics,
                narrative: editor.narrative)
            : _EditorForm(
                editor: editor,
                enabled: enabled,
                roleLabel: roleLabel ?? editor.slot.label),
      );
}
```

- Remove `wideLayout` and the `LayoutBuilder`/`Row` (unreachable inside a book page; no other
  reference: `git grep wideLayout` finds only this file).
- `_EditorForm`, `_Suggestions`, `_SuggestionTile`, `_CardDetails` unchanged except gap
  literals → tokens (16/8/12; 4 and the 180 px boxes stay).

#### 2. Page
**File**: `lib/screens/character_setup_page.dart` (`build`, `:276-359`)
**Changes**:

```dart
    return ListenableBuilder(
      listenable: _editor,
      builder: (context, _) => PopScope(
        canPop: !_editor.isDirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmLeave();
        },
        child: OpenBook.pages(
          title: widget.title ?? widget.role.label,
          left: [
            const Text(
                'Create a character below or import a JSON, Markdown, or PNG card.'),
            const SizedBox(height: StorybookSpacing.small),
            Wrap(/* Import / Randomize / Generate with LLM / Suggest fixes, unchanged */),
            CharacterCardEditorView.form(
                editor: _editor, enabled: !_busy, roleLabel: widget.roleLabel),
            // Sets the details off from the form when they follow it on one page.
            const SizedBox(height: StorybookSpacing.large),
          ],
          right: [CharacterCardEditorView.details(editor: _editor)],
          // The error and the actions stay in view while the form scrolls.
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(bottom: StorybookSpacing.small),
                  child: LinearProgressIndicator(
                      semanticsLabel: 'Working on the character'),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
                  child: ErrorText(error),
                ),
              Wrap(spacing: StorybookSpacing.small, runSpacing: StorybookSpacing.small,
                  children: [/* attach FilledButton and Cancel TextButton, unchanged */]),
            ],
          ),
        ),
      ),
    );
```

- The `AppBar`, `bottom`, `bottomNavigationBar`, the two `SafeArea`s and the elevated
  `Material` go. The footer is always present, so the page keeps one tree shape.
- `_confirmLeave`, `_confirmReplace`, the snack bar, `_busyWhile`, `_attach`, file picking
  unchanged. Cancel still calls `Navigator.maybePop`, so the guard applies.

#### 3. Tests
Existing tests are not edited unless a lazily built child is missing at the default size
(then raise the view height, Decision 9). In particular these must pass unedited:
`character_card_editor_test.dart` wide (1280×2400, `Source` > 300 px right of `Name`) and
narrow (400×4800) tests, the `LinearProgressIndicator` busy test, the discard/replace dialog
tests; `card_repair_test.dart`; `character_card_import_test.dart` (keeps
`useIsolatedAppStorage()`); `app_services_test.dart`; `narrative_characters_test.dart`.

**File**: `test/character_card_editor_test.dart` — add a `book` group:
- **spread** 1280×900: "Import character card" and the `Name` field under `open-book-page-0`;
  "Diagnostics", "Source", "Preserved data" under `open-book-page-1`; "Attach character" and
  "Cancel" under `Key('open-book-footer')`; no `AppBar`; the title text once.
- **busy**: with a `preview` that waits on a `Completer`, tap Import: the
  `LinearProgressIndicator` is a descendant of the footer; "Working…" shows; complete with an
  error → the error text is in the footer and the indicator is gone.
- **guard**: pushed from a home route, edit `Name`: tapping the ribbon (`find.byTooltip('Back')`)
  shows "Discard unsaved changes?"; "Keep editing" stays on the page. Then with the field
  focused, send Esc twice (`tester.sendKeyEvent(LogicalKeyboardKey.escape)`): the first only
  unfocuses, the second shows the dialog; "Discard" pops back home. With no edits,
  `pageBack()` pops directly.
- **phone** 412×915, `storybookTheme()`, text scale 2, rules mode (mechanics and ability
  boxes), an imported card with diagnostics and a suggestion list (reuse
  `card_repair_test.dart`'s repairer fake or `pumpPage`'s preview): `takeException()` null;
  `open-book-page-1` absent; `scrollUntilVisible` on page 0 reaches "Preserved data"; "Attach
  character" is visible in the footer without scrolling the page.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/character_card_editor_test.dart test/app_services_test.dart test/card_repair_test.dart test/character_card_import_test.dart test/character_onboarding_test.dart test/narrative_characters_test.dart test/narrative_campaign_characters_test.dart test/campaign_cast_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(\|bottomNavigationBar\|wideLayout" -- client/lib/screens/character_setup_page.dart client/lib/screens/character_card_editor_view.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart`)

#### Manual Verification:
- [ ] Windows: New campaign → Set up: form on the left page, Diagnostics/Source/Preserved data
      on the right; the error and Attach/Cancel stay at the bottom of the right page while the
      form scrolls; the progress bar shows there during Import, Generate and Suggest fixes.
- [ ] With unsaved edits, ribbon, Esc (twice from a field), Cancel and Android back each ask
      "Discard unsaved changes?"; Keep editing and Discard behave as before.
- [ ] Campaign NPCs → Add an NPC and Edit <name> open the same page with "New NPC"/"Edit
      <name>" headings and "Add to campaign"/"Save character" buttons.
- [ ] Phone, largest font: one page; details follow the form; the footer buttons stay
      visible and clear of the system navigation bar; no overflow stripes.

**Implementation Note**: pause for the human to confirm the manual checks before Phase 4.

---

## Phase 4: Outline review as a table of contents; docs and final gate

### Overview
Move outline review into the book. The outline flows across the spread at act boundaries and
reads as a table of contents; the generation form is split into natural halves.

### Changes Required:

#### 1. Page states
**File**: `lib/screens/outline_review_page.dart` (`build`, `:324-345`)
**Changes**: `build` returns `OpenBook.pages(title: 'Campaign outline', left: ..., right:
...)` for every state:
- loading: `left: [const Center(child: CircularProgressIndicator())]`;
- no data: `left: [Column(mainAxisSize: min, children: [ErrorText(...), SizedBox(height:
  StorybookSpacing.medium), FilledButton('Try again')])]`;
- form or outline: `_form`/`_outline` return `({List<Widget> left, List<Widget> right})`.

#### 2. Generation form
**File**: same (`_form`, `:366-437`)
- `left`: intro (`outline-form-intro`), gap, Brief `TextField` (`outline-brief`), gap,
  `SegmentedButton` (`outline-mode`), gap 4, mode help.
- `right`: the three `_sizeField` rows (unchanged `DropdownButton<int>`), gap, mode note
  (`outline-mode-note`), gap, `ErrorText`, the Generate/Cancel `Row`.
- End `left` with `SizedBox(height: StorybookSpacing.medium)` so one page keeps today's gap.

#### 3. Outline view as contents
**File**: same (`_outline`, `:466-545`)
- Build one block per act, as today's loop builds it, then split:

```dart
    final blocks = [for (final act in outline.acts) _actBlock(act, scenes, beats, outline, busy)];
    final k = (blocks.length + 1) ~/ 2;
    return (
      left: [
        /* status (outline-status), play note, gap, DirectorModeSwitch, Brief: — unchanged */
        for (final block in blocks.take(k)) ...block,
      ],
      right: [
        for (final block in blocks.skip(k)) ...block,
        const SizedBox(height: StorybookSpacing.medium),
        if (_error case final error?) ErrorText(error),
        Wrap(/* Approve / Regenerate, unchanged */),
      ],
    );
```

- `_actBlock` returns:

```dart
      [
        const SizedBox(height: StorybookSpacing.page),
        Semantics(
            header: true,
            child: Text(act.title, style: theme.textTheme.titleLarge)),
        // A contents rule under each chapter.
        Divider(height: StorybookSpacing.small, color: theme.colorScheme.outlineVariant),
        if (act.purpose.trim().isNotEmpty) Text(act.purpose),
        for (final scene in actScenes)
          Padding(
            // Scenes and their beats are set in under the act, as in a
            // table of contents.
            padding: const EdgeInsets.only(left: StorybookSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: StorybookSpacing.medium),
                Semantics(header: true, child: Text(scene.title, style: theme.textTheme.titleMedium)),
                if (scene.objective.trim().isNotEmpty) Text('Objective: ${scene.objective}'),
                ..._directorNotes(scene.directorNotes, scene.possibleOutcomes),
                for (final beat in sceneBeats) ListTile(/* key, title, subtitle, trailing unchanged */),
              ],
            ),
          ),
      ]
```

- A scene never splits from its act and a beat never splits from its scene across the spread.
  `_directorNotes`, `DirectorOnly`, `DirectorModeSwitch`, `_beatMenu`, dialogs and messages
  unchanged. No text is repeated and no `ListTile` is added, so text counts, `shown()` and
  `DirectorOnly` counts stay.

#### 4. Tests
Existing outline tests (`outline_review_page_test.dart`, `outline_edits_test.dart`,
`director_mode_test.dart`) are not edited: they run at 900×2400 (a spread; both pages fully
built), and `find.text('Campaign outline')` and `pageBack()` hold. If one fails only because a
widget sits on the unbuilt part of a page, raise its view height.

**File**: `test/outline_review_page_test.dart` — add a `book` group (use the file's
`MemoryDatabase` service; no real database):
- **spread form** 1280×900, no outline: `outline-brief` and `outline-mode` under
  `open-book-page-0`; `outline-acts`, `outline-mode-note` and "Generate outline" under
  `open-book-page-1`; no `AppBar`; "Campaign outline" once, inside `OpenBook`.
- **spread outline** 1280×2400, generated with 3 acts: `outline-status` and `director-mode`
  under page 0; the "Act 1" and "Act 2" headings under page 0, "Act 3" under page 1; each
  scene heading under the same page as its act; "Approve" and "Regenerate" under page 1.
- **contents**: a scene heading's left edge is `StorybookSpacing.page` right of its act
  heading's left edge.
- **loading**: an outline service whose load waits on a `Completer`: spinner and heading inside
  the book; complete → the form shows.
- **error**: a failing load: the error text and "Try again" inside the book; "Try again"
  reloads.
- **phone form** 412×915, `storybookTheme()`, text scale 2: `takeException()` null;
  `scrollUntilVisible` reaches "Generate outline"; the `outline-beats` dropdown opens.
- **phone outline** 412×915, `storybookTheme()`, text scale 2, director mode on: no exception;
  `scrollUntilVisible` reaches "Regenerate"; the last beat's `Edit <beat>` and `More for
  <beat>` tooltips are tappable; each `DirectorOnly` text colour is `storybookColors.tertiary`.

#### 5. Docs
**File**: `docs/design/storybook-theme.md`, "Open-book frame":
- The list of screens using the book adds campaign creation (`CampaignCreationPage`),
  character setup (`CharacterSetupPage`) and outline review (`OutlineReviewPage`).
- The `footer:` rule becomes: "Use `footer:` for a status message, a progress bar, or a form's
  pinned error and buttons (character setup) that must stay visible: ..." (rest unchanged).

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/outline_review_page_test.dart test/outline_edits_test.dart test/director_mode_test.dart test/resume_campaign_page_test.dart test/storybook_theme_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/screens/campaign_creation_page.dart client/lib/screens/character_setup_page.dart client/lib/screens/character_card_editor_view.dart client/lib/screens/outline_review_page.dart` prints nothing
- [x] `git grep -nE "Color\(0x|fontFamily" -- client/lib/screens/campaign_creation_page.dart client/lib/screens/character_setup_page.dart client/lib/screens/character_card_editor_view.dart client/lib/screens/outline_review_page.dart` prints nothing
- [x] `git diff --stat main -- client/test` shows edits only to test files named in this plan,
      and `git diff main -- client/test | grep -c "^-.*testWidgets("` is 0 (no test removed)
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` times out, rerun it alone
      and then the gate.
- [ ] Optional, on Windows before the PR: `pwsh tools/check.ps1 -Release` (builds and runs the
      integration tests; they never open these screens).

#### Manual Verification:
- [ ] Windows: play screen → Campaign outline, and Resume → Outline of <campaign>: with no
      outline the form is split brief/mode left, sizes/Generate right; Generate (offline and
      direct) shows the outline; acts read as chapters with a rule, scenes and beats set in;
      the outline continues from the left page onto the right; Edit, Split, Replace, Move,
      Approve (with the in-play confirm) and Regenerate work; returning to play shows the
      approved scene.
- [ ] Director mode on: green "Director only:" notes under scenes and beats, by day and in dark
      mode; off: none.
- [ ] Phone, largest font: one page per screen, readable, no overflow stripes; system back
      goes back.

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual checks before opening the pull request. PR body: "Part of #340" (not "Closes"),
listing the three checklist items above.

---

## Testing Strategy

### Theme tests:
- Segmented button and chip shapes under both themes; contrast pairs present.

### Widget tests (per screen, `book` group):
- Spread placement (descendant of `open-book-page-0/1` or `open-book-footer`), no `AppBar`,
  title once.
- Phone 412×915 under `storybookTheme()` at text scale 2, one test per screen (creation,
  setup, outline form, outline view): `takeException()` null and the last control reachable
  with `scrollUntilVisible` on page 0.
- Character setup: busy indicator and error in the footer; guard through ribbon and Esc.
- Outline: loading and error inside the book; act-boundary split; contents indent; director
  colour.

### Large-text overflows (binding rule for the implementer)
If a phone test finds an overflow, fix it in this PR **only if** the fix re-arranges or wraps
content (for example a `Wrap` instead of a `Row`, moving a trailing button into the subtitle,
`Flexible` around a label) and keeps every action, tooltip, key and text unchanged. Record the
fix as an addendum to Decision 10 (date, what overflowed, what moved). Anything bigger — a
control replaced, an action hidden or removed, wording changed, new `OpenBook` API — stops
implementation for the owner. Likely candidates: creation's role rows (trailing
`OutlinedButton`), the outline's `_sizeField` rows, the beat rows' trailing `Row` of two
icon buttons, the content-limits `SegmentedButton`s, the suggestion tiles' trailing `Wrap`.

### Manual Testing Steps:
1. Windows by day and in dark mode: each screen across the 720 px breakpoint.
2. Android phone, largest font: each screen, system back, the setup guard.
3. Director mode on/off in the outline: hidden text never shows while off.

## Performance Considerations

None material. The pages' children were already in `ListView`s. The editor rebuilds on each
keystroke through `ListenableBuilder`, as today; the book keeps its `State` because the widget
type and position do not change. A 6×8×12 outline (576 beats) is eager page children, as the
outline `ListView(children:)` already was.

## Migration Notes

None. No stored data, routes or service APIs change. `CharacterCardEditorView`'s constructor
changes, but its only caller is character setup.

## Decisions Made Autonomously

Each entry: the choice. Why. Revisit.

1. **Character setup's bottom bar goes in `footer:` (research Q1).** The busy
   `LinearProgressIndicator` (same semantics label), the error and Attach/Cancel sit in the
   existing footer, pinned under the last page (the right page in a spread). No new `OpenBook`
   slot. Why: it is what #335 decision 5 and the #395 footer were for; keeps them in view
   while the form scrolls; finders keep working. Revisit: if the bar under only the right page
   reads oddly, or at large text the one-third cap makes the footer scroll too often, add a
   full-width bottom slot to `OpenBook`.
2. **Card editor split across the spread (Q2).** `CharacterCardEditorView` gets `.form` and
   `.details` constructors; intro, Import/Randomize/Generate/Suggest and the form go on the
   left page, Diagnostics/Source/Preserved data on the right. `wideLayout` (840) and its `Row`
   are removed, since no book page is that wide. The wide/narrow tests stay unedited and still
   pass. Why: the two parts were already separate columns; facing pages restore side by side,
   which the 840 px row can never give inside a page. Revisit: if a future caller wants the
   combined widget outside a book, add a stacked constructor back.
3. **Campaign creation split (Q3).** Details (title, premise, type, play style, content
   limits) on the left; role rows, greeting choice, error and "Create and play" on the right.
   Create stays a page button. Why: natural halves; form buttons stay in the page (settings
   decision 2); creation has no progress to pin. Revisit: if Create is hard to find on tall
   phones, consider the footer.
4. **Outline as a table of contents, without a selection step (Q4, Q6).** The overview (status,
   play note, director switch, brief) leads the left page; acts flow across the spread, split
   at act boundaries (first half, rounded up, on the left); error and Approve/Regenerate end
   the right page. Contents look: act headings get a hairline rule; scenes and beats are set in
   by 16 px. Director notes stay inline under their scene/beat with `DirectorOnly`, unchanged.
   Why: meets the look without repeating titles or adding `ListTile`s, so text counts,
   `shown()` and `DirectorOnly` counts are unchanged; no extra tap. Revisit: if the owner
   wants a real index (titles left, details right), that is a selection step and needs finder
   changes; a one-act outline leaves only the buttons on the right page.
5. **Outline generation form (Q5).** Intro, brief and mode on the left; sizes, mode note,
   error and Generate/Cancel on the right. The sizes stay `DropdownButton<int>`. Why: restyle,
   don't rebuild; `widget<DropdownButton<int>>` finders stay. Revisit: if dropdowns look out of
   place next to the boxed fields, move them to `DropdownMenu` in the art polish (#363).
6. **Component themes (Q7).** Add `segmentedButtonTheme` and `chipTheme` (radius-4 boxes,
   scheme colours) app-wide. Leave switch, expansion tile, dropdown, popup menu and list tile
   on Material 3 defaults over the storybook scheme. Effect outside this batch: the Places
   map/list switch and the import-conflict choice in Resume campaign get squared corners,
   colours unchanged; chips appear only in this batch. Why: these screens hold 6 of the 8
   segmented buttons and all chips, and pills clashed with the boxed fields; the other
   controls already take scheme colours. Revisit: when #363 polishes controls.
7. **No new unsaved-change guards (Q8).** Campaign creation and the outline form still discard
   input when left, as the `AppBar` back did. Character setup's `PopScope` wraps the book and
   is tested through the ribbon and Esc. Why: a guard is a new feature (settings decision 7).
   Revisit: if players lose a long brief or a half-made campaign by Esc.
8. **No new wording.** Every label, heading, key and tooltip is unchanged; no intro lines are
   added. Why: every left page already has a natural lead-in. Revisit: copy review.
9. **Existing tests and view sizes (Q9).** Existing tests keep their bare `MaterialApp` and
   are not edited. If one at 800×600 no longer finds a lazily built child, raise that test's
   view height (#335 decision 7) rather than adding scrolls; never weaken an assertion. New
   tests use `storybookTheme()`, fakes or `MemoryDatabase`, and `useIsolatedAppStorage` if
   they open a real database. Why: smallest change that keeps intent. Revisit: if many tests
   need taller views, add a shared helper.
10. **Large-text overflows.** One 412×915, text-scale-2 test per screen. An overflow found
    there is fixed in this PR only by re-arranging or wrapping content, keeping every action,
    tooltip, key and text; the fix is recorded here as an addendum. Anything bigger stops
    implementation. Why: the first batch found an overflow this way. Revisit: if the fix would
    replace a control (for example a `SegmentedButton` too wide at scale 2).
    - *Addendum 2026-12-10 (implementation):* the outline generation form's Generate / Cancel
      `Row` overflowed on the right page: by 45 px at 900×2400 in the existing "regenerating
      makes the next version" test (right page 349 px wide, both buttons), and by 176 px in the
      new 412×915 text-scale-2 phone form test (Generate alone). The `Row` became a `Wrap`
      (`spacing: StorybookSpacing.medium`, `runSpacing: StorybookSpacing.small`; the 12 px
      `SizedBox` gap went into `spacing`), so Cancel moves under Generate on a narrow page.
      Same buttons, labels, callbacks and order; no test changed.
11. **PR scope.** "Part of #340", completing Campaign creation, Character setup and card
    editor, and Outline review (table of contents); the issue stays open. Why: owner's batch
    choice. Revisit: tick these items on #340 by hand after merge.

## References

- Issue: mthous72/AzeRPG#340 (M7). Related: #335, #338, #339, #350, #351, #363, #392.
- Research: `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md`
- Prior plans: `thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md`
  (decisions 2, 4, 7, 8), `thoughts/shared/plans/2026-12-10-issue-340-campaign-views-into-book-plan.md`
  (decisions 1, 2, 4, 10), `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md`
  (decisions 4, 5, 7)
- Frame: `client/lib/theme/open_book.dart:169-245`
- Theme: `client/lib/theme/storybook_theme.dart:67-96`
- Screens: `client/lib/screens/campaign_creation_page.dart:137-236`,
  `client/lib/screens/character_setup_page.dart:252-359`,
  `client/lib/screens/character_card_editor_view.dart:13-57,73-217,291-405`,
  `client/lib/screens/outline_review_page.dart:324-545`
- Director marking: `client/lib/screens/widgets/director_mode.dart`
- Tests: `client/test/character_card_editor_test.dart:241-275,525-563`,
  `client/test/outline_review_page_test.dart:155-216,495-558`,
  `client/test/outline_edits_test.dart:385-407`, `client/test/director_mode_test.dart:300-380`,
  `client/test/campaign_cast_test.dart:559-640` (book test pattern)
- Docs: `docs/design/storybook-theme.md` ("Open-book frame", "Rules for later M7 work")
- Gate: `tools/check.ps1:146-152`
