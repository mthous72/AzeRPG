---
date: 2026-12-10T17:11:58-05:00
researcher: mhouston-motzengineering
git_commit: 2520eef55a4262b890688996d5943e865d12fceb
branch: feat/issue-340-setup-flow-into-book
repository: mthous72/AzeRPG
topic: "#340 batch: campaign setup flow (campaign creation, character setup + card editor, outline review) into the open book"
tags: [research, codebase, open-book, storybook-theme, campaign-creation, character-setup, character-card-editor, outline-review, director-mode, issue-340]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: #340 batch "campaign setup flow" into the open book

**Date**: 2026-12-10T17:11:58-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 2520eef (main after PR #395, the second #340 batch, and PR #394, the map view, merged)
**Branch**: feat/issue-340-setup-flow-into-book
**Repository**: mthous72/AzeRPG

All paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Research Question

Issue #340 ("move the remaining screens into the open book", M7 — Pretty UI), limited to the
batch the project owner chose, the **campaign setup flow**:

- Campaign creation (`lib/screens/campaign_creation_page.dart`)
- Character setup and the character card editor (`lib/screens/character_setup_page.dart`,
  `lib/screens/character_card_editor_view.dart`)
- Outline review (`lib/screens/outline_review_page.dart`): acts, scenes and beats as a table of
  contents

Out of scope: turn events, the startup error screen, credits/licenses, `widgets/messages.dart`
snack bars and banners, the play screen (#339), transitions (#338), map/places (#350, #351).

Also covered: the `OpenBook` API on main, how the earlier batches converted their screens, the
theme and which of this batch's form controls have no theme yet, every test that covers these
files, and how checks run locally.

Issue requirements that bear on this batch: every screen moves into `OpenBook` and uses the
theme; list + details use the two-page spread on wide screens; forms are restyled through the
theme, not rebuilt, keeping labels, validation and keyboard behaviour; director-mode content
keeps its distinct look; no screen loses a feature or action; widget tests are updated, not
removed.

## Summary

- All four files still use stock Material: `Scaffold` + `AppBar` with a title only (no app bar
  actions on any of the three pages), and a body `ListView`. `CharacterSetupPage` also uses
  `AppBar.bottom` (a busy `LinearProgressIndicator`) and a `bottomNavigationBar` (error text +
  "Attach character"/"Cancel"), and wraps everything in a `PopScope` unsaved-changes guard.
  `OutlineReviewPage` swaps its whole body between a spinner, an error + "Try again", a
  generation form, and the outline.
- `OpenBook` (`lib/theme/open_book.dart`) offers `.pages(title, left, right, actions, footer)`,
  `.flow(title, children, splitAt, actions, footer)` and `.canvas(...)`; its own `Scaffold`
  (snack bars, keyboard inset), ribbon back (`Back` tooltip, `maybePop`, so `PopScope` applies),
  Esc handling (first Esc only unfocuses a text field), and an actions strip. It has no
  `bottomNavigationBar`, FAB, `AppBar.bottom` or lazy builder. The `footer` slot (PR #395) is
  the existing counterpart for a pinned status/progress strip; the #335 plan (decision 5) named
  character setup's bottom bar as a case for it.
- The card editor's own wide layout breaks at **840 px of its own width**
  (`CharacterCardEditorView.wideLayout`, `character_card_editor_view.dart:27`). Inside the
  book a page's text area is at most ~635 px (book capped at 1440), and ~259 px at the 720 px
  spread break point, so the side-by-side layout is never reached in a page; form and details
  would stack unless they are split across the two pages. The test "a wide window puts the
  details beside the form" (1280×2400, asserts `Source` is >300 px right of `Name`) depends on
  this.
- Outline review shows hidden story content: director notes and per-outcome notes, rendered
  with `DirectorOnly` (green eye-off "Director only:" line) only while `DirectorModeSwitch` is
  on. Beat rows already have per-beat Edit (tooltip `Edit <beat>`) and a popup menu (tooltip
  `More for <beat>`). Several tests count texts (`find.text('Act 1')` findsOneWidget,
  `findsNWidgets(5)` `DirectorOnly`) and one reads all `ListTile` titles top to bottom
  (`outline_edits_test.dart:405-408`), so a table of contents that repeats act/scene/beat
  titles or adds `ListTile`s changes what those finders see.
- Form controls in this batch: `TextField`/`TextFormField` (themed, outlined), `SegmentedButton`
  (campaign type, play style, content limits explicitness/handling, outline mode),
  `SwitchListTile` (content limits romance), `Switch` (director mode), `DropdownButton<int>`
  (outline sizes; not `DropdownMenu`), `InputChip` and `Chip`, `ExpansionTile`,
  `PopupMenuButton`, `ListTile` radio-icon rows. No sliders, steppers, tabs, page views,
  checkboxes or FABs. Only `inputDecorationTheme` exists in the theme; switch, segmented
  button, dropdown, chip and expansion-tile themes do not.
- 15 test files cover the batch. None finds `AppBar` on these screens. Dependencies on the
  current structure: the 840 px editor layout test, the outline title text `Campaign outline`
  (`outline_review_page_test.dart:501`), `tester.pageBack()` from the outline
  (`:547`, works via the ribbon's `Back` tooltip), `find.byType(LinearProgressIndicator)`
  during busy (`character_card_editor_test.dart:533,538`), text counts and `ListTile` order in
  outline tests, and default 800×600 surfaces in several creation/onboarding tests that rely on
  lazily built `ListView` children being in reach.

## Detailed Findings

### 1. The `OpenBook` frame on main — `lib/theme/open_book.dart` (803 lines)

**Constructors**
- `OpenBook.pages({title, left, right = [], actions = [], footer, key})` (`:169-176`). In a
  spread `left` and `right` face each other; on one page `right` follows `left` (`:329-336`).
- `OpenBook.flow({title, children, splitAt, actions, footer, key})` (`:197-211`): one column
  split at `splitAt` (default half, rounded up, `:244-245`).
- `OpenBook.canvas({title, canvas, left, actions})` (`:185-192`): a non-scrolling page filler
  (map); no `footer`.
- `OpenBook.layoutOf(context)` (`:240-242`) returns `BookLayout.single`/`.spread` for content
  that must adapt; `single` outside a book.

**Geometry** (`BookGeometry.of`, `:78-127`)
- Spread when available width ≥ `spreadWidth = 720` (`:130`). Desk margin 16 (spread) / 8
  (single). Book width capped at `maxBookWidth = 1440` (`:133`). Frame: border 34 top/bottom,
  side 40, spine 26, page inset 8 (`BookArt`, `:48-57`). Text inset 16; chrome strip 48 at the
  top of each page when there is a back ribbon or actions (`:116`, `:136`).
- Derived text-area widths per page (computed from those constants):

  | Window width | Layout | Text width per page |
  |---|---|---|
  | 400 | single | ~342 |
  | 719 | single | ~605 |
  | 720 | spread | ~259 each |
  | 800 | spread | ~299 each |
  | 900 | spread | ~349 each |
  | 1280 | spread | ~539 each |
  | ≥1472 | spread (book capped) | ~635 each |

  So no page ever has 840 px of width.
- Height lost to the frame on a page: 16×2 desk margin (spread) + 34×2 border + 48 chrome +
  16 bottom inset ≈ 164 px, e.g. an 800×600 window leaves ~436 px of scrolling page.

**Structure** (`build`, `:304-428`)
- Builds its own `Scaffold(backgroundColor: desk, body: LayoutBuilder(...))` (`:315-317`), so
  `ScaffoldMessenger` snack bars and the keyboard inset keep working. No `appBar`,
  `bottomNavigationBar`, `floatingActionButton` or `bottomSheet` is passed through.
- Each page is a `_Page`: `FocusTraversalGroup` → transparent `Material` → `Scrollbar` →
  `ListView(children:)` with its own `ScrollController` (`:553-585`). Children are eager
  widgets in a non-builder `ListView` (built lazily only within the viewport + cache extent).
- `_PageHeading` (`:442-463`): title in `headlineMedium` (IM Fell English), first child of the
  first page, `Semantics(header, namesRoute)`; it scrolls with the page.
- `footer` (`:381-388`, `_Footer` `:590-608`): pinned under the **last** page's scroll view
  (the right page in a spread), key `open-book-footer`, at most a third of the page tall,
  scrolls on its own if taller. Used today by resume campaign's export/import progress bar
  (`resume_campaign_page.dart:286-289`).
- `actions` (`:392-406`, `_Actions` `:669-687`): right-aligned row in the last page's 48 px
  chrome strip; horizontally scrollable.
- Ribbon back (`_Ribbon`, `:468-510`): shown when `route.impliesAppBarDismissal`; tooltip from
  `MaterialLocalizations` (`Back`, or `Close` for `fullscreenDialog`); calls
  `Navigator.maybePop`, so `PopScope` guards apply. A direct `MaterialApp(home: ...)` pump has
  no ribbon (nothing to pop).
- Esc (`_handleKey`, `:279-297`): a `HardwareKeyboard` handler; only on the current route; with
  a text field (`EditableText`) focused the first Esc only unfocuses it; otherwise
  `maybePop`.
- **Not present**: lazy builder constructor, FAB slot, `bottomNavigationBar`, progress slot in
  the chrome (the `AppBar.bottom` counterpart is `footer` in resume campaign), selection/
  master-detail helpers.

**Docs**: `docs/design/storybook-theme.md:27-42` lists the frame rules (form buttons stay
labelled in page content; `actions:` only for small icon actions; `footer:` for status or a
progress bar; `PopScope` for guarding; `DirectorOnly`/`DirectorModeSwitch` never restyled per
screen; dialogs keep the theme's slip look; pass widgets, not a `ListView`).

### 2. Worked examples from the earlier batches

- **Settings batch (PR #386)** — `campaign_settings_page.dart:140-146`,
  `openrouter_settings_page.dart:88-98`: loading shows `OpenBook.pages(title, left: [spinner])`
  so one `OpenBook` state survives loading; form split as natural halves; form buttons stay
  labelled in page content; `actions:` unused. Added `inputDecorationTheme` app-wide. Plan
  decisions: `thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md:473-543`
  (dialogs stay dialogs, no unsaved-changes guard added, tests keep bare `MaterialApp` and view
  sizes, new `book` tests pump `storybookTheme()` incl. phone + text scale 2, overflows found
  that way are fixed in the PR).
- **Campaign views batch (PR #395)** — `campaign_cast_page.dart:168-215`: `AppBar` actions
  moved to `actions:` unchanged (tooltip `Reload NPCs`); intro on the left page, list on the
  right; rows keep their buttons, no selection step. `resume_campaign_page.dart:266-300`: three
  actions, `footer: LinearProgressIndicator(semanticsLabel: 'Exporting or importing')` while
  working, spinner inside the left page while loading. NPC state puts `DirectorModeSwitch` at
  the head of the right page above the director sections. Plan decisions:
  `thoughts/shared/plans/2026-12-10-issue-340-campaign-views-into-book-plan.md:692-757`
  (footer slot added, no lazy builder, spread per screen with no details pane added,
  minimal new wording, tests not edited unless a lazily built page drops a widget).

### 3. The theme — `lib/theme/storybook_theme.dart` (200 lines)

- `_theme` (`:67-96`): Material 3, storybook `ColorScheme`, body font Spectral, headings IM Fell
  English (`displayLarge`…`titleLarge`, `:101-109`), `dialogTheme` and `bottomSheetTheme`
  (parchment slips, `surfaceContainerLow`, `outlineVariant` side, radius 8), and
  `inputDecorationTheme` (`:89-94`): `OutlineInputBorder` radius 4, `alignLabelWithHint`, not
  filled. Tokens: `StorybookSpacing` small 8 / medium 12 / page 16 / large 24 (`:16-24`),
  `StorybookRadii` 4/8/12.
- Day and candlelight schemes (`:123-200`); `tertiary` (forest green) is the colour
  `DirectorOnly` uses.
- **No theme entry** for: `switchTheme`, `segmentedButtonTheme`, `dropdownMenuTheme`,
  `chipTheme`, `expansionTileTheme`, `listTileTheme`, `popupMenuTheme`, `sliderTheme`,
  `checkboxTheme`, buttons. These controls render Material 3 defaults over the storybook
  scheme. Controls this batch uses that fall in that list: `SegmentedButton` (4 uses + 2 in
  content limits), `Switch`/`SwitchListTile`, `DropdownButton<int>` (3), `InputChip`/`Chip`,
  `ExpansionTile`, `PopupMenuButton`. `DropdownButton` is styled by its own
  `style`/`underline` and the text theme, not by `dropdownMenuTheme` (which applies to
  `DropdownMenu`).
- The app uses `storybookTheme()` in `lib/main.dart:72,129`. Contrast pairs are tested in
  `test/storybook_theme_test.dart` (docs rule: add any new text/control colour pair there).

### 4. Campaign creation — `lib/screens/campaign_creation_page.dart` (237 lines)

- **Opened from** `CampaignsPage._openNewCampaign` (`lib/main.dart:154-168`) via
  `MaterialPageRoute` with `playStyles: true, contentLimits: true`, the character generator and
  card repairer. `onCreated` remembers the campaign in the list cache, pops this page and opens
  `ConversationPage`.
- **Structure** (`build`, `:173-236`): `Scaffold(appBar: AppBar(title: 'New campaign'))`, no
  actions; body `ListView(padding: 16)` with, in order:
  1. `TextField` "Campaign title" (`:176-178`), single line, no `onSubmitted`.
  2. `TextField` "Premise", `maxLines: 4` (`:179-182`).
  3. If `playStyles`: `CampaignTypeChoice` (`widgets/campaign_type_choice.dart`: label text,
     `SegmentedButton` key `campaign-type-choice` Adventure/Relationship, help line). Choosing
     Relationship also sets Narrative (`:192-197`).
  4. If `playStyles`: `PlayStyleChoice` (`widgets/play_style_choice.dart`: `SegmentedButton`
     key `play-style-choice` Rules/Narrative, help line).
  5. If `contentLimits`: `ExpansionTile` key `content-limits-section`, title "Content limits",
     subtitle "Not set"/"Set", containing `ContentLimitsEditor`
     (`widgets/content_limits_editor.dart`): `SwitchListTile` key `content-limits-romance`;
     when on, `SegmentedButton` key `content-limits-explicitness`; "Themes to avoid" `InputChip`s
     (keys `content-limits-theme-<i>`, delete), a `TextField` key `content-limits-theme`
     (`maxLength: 80`, `onSubmitted` adds) + `IconButton` tooltip `Add theme`; `SegmentedButton`
     key `content-limits-handling`; two help lines.
  6. One `ListTile` per `CharacterRole` (`:220-229`): title = role label, subtitle = character
     name or "Create or import a character", trailing `OutlinedButton` "Set up"/"Change"
     that pushes `CharacterSetupPage` (`_setup`, `:76-96`) and stores the returned
     `SavedCharacter`.
  7. Opening greeting choice (`_greetingChoice`, `:137-170`) when the NPC card has ≥2 non-blank
     greetings: `Column` key `opening-greeting`, "Opening greeting" label, explainer, one
     `ListTile` per greeting (key `opening-greeting-<i>`, radio-button icon leading, title
     "Greeting"/"Alternate <i>", 4-line subtitle with card macros filled, `selected`).
  8. `ErrorText` when `_error` is set (`widgets/messages.dart`).
  9. `FilledButton` "Create and play" / "Creating…", disabled until both characters are set
     (`:232-234`).
- **Validation**: on create, an empty title sets `_error = 'Enter a campaign title.'` (page
  error text, not the field's `errorText`) (`:105-108`); a store failure sets
  `describeFailure('Could not create the campaign', ...)`.
- **Busy**: `_saving` disables the type/style/limits controls, greeting rows, the Set up
  buttons and Create. No progress indicator besides the "Creating…" label.
- **No** `PopScope`, dialogs, snack bars, loading state or keyboard shortcuts.
- Content is one form with a natural split: campaign details (title, premise, type, style,
  limits) and the cast (two role rows, greeting choice, error, create).

### 5. Character setup — `lib/screens/character_setup_page.dart` (360 lines)

- **Opened from** three places, always via `MaterialPageRoute` returning `SavedCharacter?`:
  - `CampaignCreationPage._setup` (`campaign_creation_page.dart:77-85`): title = role label
    ("Player character"/"Primary NPC" per `CharacterRole.label`), attach label "Attach
    character", `narrative` from the play style.
  - `CampaignCastPage` add (`campaign_cast_page.dart:95-104`): title "New NPC", role label
    "NPC", attach "Add to campaign".
  - `CampaignCastPage._edit` (`:111-122`): `initial` = the NPC's JSON, title "Edit <name>",
    attach "Save character".
- **Structure** (`build`, `:513-596`): `ListenableBuilder(_editor)` → `PopScope` →
  `Scaffold`:
  - `AppBar(title: widget.title ?? role.label, bottom: busy ? LinearProgressIndicator(
    semanticsLabel: 'Working on the character') : null)` (`:524-533`). No actions.
  - `bottomNavigationBar` (`:535-563`): `SafeArea` → `Material(elevation: 3)` → column with
    the error (`ErrorText`) above a `Wrap` of `FilledButton` attach label / "Working…" and
    `TextButton` "Cancel" (`maybePop`). Comment: "The error and the actions stay in view
    while the form scrolls."
  - Body `SafeArea` → `ListView(padding: 16)` (`:564-591`): intro line "Create a character
    below or import a JSON, Markdown, or PNG card."; a `Wrap` of `OutlinedButton`s "Import
    character card", "Randomize", "Generate with LLM" (only with a generator), "Suggest fixes"
    (key `suggest-fixes`, only with a repairer); then `CharacterCardEditorView`.
- **Unsaved-changes guard**: `PopScope(canPop: !_editor.isDirty, onPopInvokedWithResult:
  ...)` (`:518-522`) → `_confirmLeave` (`:490-511`): `AlertDialog` "Discard unsaved changes?" /
  "Keep editing" / "Discard"; discard undoes edits and pops. Back arrow, Cancel, Android back
  and (after the move) the ribbon and Esc all go through `maybePop`.
- **Other dialogs**: `_confirmReplace` (`:331-350`) "Replace this character?" / "Keep editing"
  / "Replace" before Randomize or Generate overwrite edited fields (description excepted).
- **Snack bar**: "No fixes to suggest." (`:399-400`) via `ScaffoldMessenger`.
- **Busy/error**: `_busyWhile` (`:354-369`) sets `_busy`, clears and sets `_error` via
  `describeFailure`. Import errors: file too large (20 MB), unreadable file. Attach:
  `'Correct the highlighted fields before attaching.'` when the editor cannot save, or
  `AttachBlocked.message` from `CharacterImportService.checkAttach` (`:470-487`); success pops
  with the saved character.
- File picking via `FilePicker` (json, md, markdown, png) or the injected `pickFile`
  (`:430-438`).

### 6. Character card editor — `lib/screens/character_card_editor_view.dart` (405 lines)

- Used only by `CharacterSetupPage` (`character_setup_page.dart:350`).
- **Layout** (`:29-56`): `ListenableBuilder` → `LayoutBuilder`. If its own `maxWidth ≥ 840`
  (`wideLayout`, `:27`): `Row` of `Expanded(flex: 3, form)`, 24 px gap, `Expanded(flex: 2,
  details)`. Otherwise a `Column` of form, 24 px, details. In today's page (16 px ListView
  padding), 840 px of editor width needs a window ≥ 872 px.
- **Form** (`_EditorForm`, `:73-217`):
  - Heading "Character" (`_Heading`: `titleMedium`, semantic header) with a live-region `Chip`
    "Unsaved changes" (edit icon) / "Changes saved" (check icon).
  - `_Suggestions` card (`:221-287`) when a repair returned fixes: "Suggested fixes" heading,
    "Use all" (key `repair-use-all`), per fix a `ListTile` with "Use" (key
    `repair-use-<field>`) and a dismiss `IconButton` (tooltip `Dismiss`, key
    `repair-dismiss-<field>`).
  - `TextFormField` per `CardField` (`_field`, `:89-113`): key `<field>-<revision>` (a new
    revision resets fields), `labelText`, `errorText: editor.visibleError(field)`,
    `helperText` = warning or helper, `keyboardType` number/text/multiline, `onChanged`
    → `editor.setText`. Fields: Name; a role line `Role: <label>` (key `character-role`) and
    a role-change note (key `character-role-note`); Description, Aliases ("Separate with
    commas."), Goals and Personality ("One per line."). Long fields get 8 lines in
    narrative mode, 4 otherwise.
  - Narrative: Background, Speech style. Otherwise: "Mechanics" heading + numeric fields in a
    `Wrap` of 180 px boxes (`_numbers`, `:115-121`), "Ability scores" heading + six numeric
    fields.
  - Buttons: `FilledButton.tonal` "Save changes", `OutlinedButton` "Undo changes",
    `TextButton` "Restore original" (`:198-213`).
- **Details** (`_CardDetails`, `:291-405`): "Diagnostics" (`ListTile`s with
  error/warning/info icons, `semanticLabel` = severity, or "No problems found."); "Source"
  (provenance lines or "Created in AzeRPG."); "Preserved data" (extension and unedited
  mechanics entries, 200-char previews, or "No extra data.").
- **Fit in the book**: the details are a separate column already (form vs `_CardDetails`),
  i.e. a natural left/right page split. Inside a single book page the `LayoutBuilder` sees at
  most ~635 px (see §1), so the 840 px row never appears; at the 720 px break point each page
  is ~259 px wide, narrower than the 400 px "narrow window" test. The 180 px number boxes
  wrap one per line below ~372 px of width. The intro/button row and the editor's form live in
  one widget today (`CharacterCardEditorView` returns one `Row`/`Column`), so putting form
  and details on different pages means the view exposes them separately or the page builds
  `_EditorForm`/`_CardDetails` itself.
- No director/spoiler content.

### 7. Outline review — `lib/screens/outline_review_page.dart` (698 lines)

- **Opened from**:
  - `ConversationPage._openOutline` (`conversation_page.dart:175-180`): an app bar action with
    tooltip `Campaign outline`; reloads the play screen after return (approval changes the
    scene).
  - `ResumeCampaignPage._tile` (`resume_campaign_page.dart:323-330`): row `IconButton` tooltip
    `Outline of <title>`.
- **Structure** (`build`, `:325-345`): `Scaffold(appBar: AppBar(title: 'Campaign outline'))`,
  no actions. Body:
  - loading → `Center(CircularProgressIndicator())`;
  - no data → centred `ErrorText` + `FilledButton` "Try again" (`_load`);
  - no latest outline or `_formOpen` → `_form`;
  - else → `_outline`.
- **Generation form** (`_form`, `:366-437`): intro (key `outline-form-intro`, text differs
  when an outline exists); `TextField` "Brief" (key `outline-brief`, `maxLines: 4`,
  `maxLength: 10000`, helper); `SegmentedButton<String>` (key `outline-mode`) Guided /
  Freeform / Surprise me + help line; three `_sizeField` rows (`:347-364`), a `Text` label and
  `DropdownButton<int>` (keys `outline-acts` 1–6, `outline-scenes` 1–8, `outline-beats` 1–12);
  mode note (key `outline-mode-note`, direct vs offline wording); `ErrorText`; `FilledButton`
  "Generate outline" (label becomes `_working`), and "Cancel" when an outline exists.
  Validation: empty brief → page error "Describe the campaign you want in the brief."
  (`:141-144`). No director switch on the form.
- **Outline view** (`_outline`, `:466-545`): status line (key `outline-status`,
  `titleMedium`) e.g. "Version 1: draft, not yet approved"; play note (key
  `outline-play-note`); `DirectorModeSwitch` (`reveals: "this outline's director notes"`);
  "Brief: …"; then per act a semantic header in `titleLarge` + purpose, per scene a semantic
  header in `titleMedium` + "Objective: …" + scene director notes, per beat a `ListTile` (key
  `beat-<id>`, title = beat title, subtitle = status / player summary / objective + beat
  director notes, trailing `IconButton` tooltip `Edit <beat>` and the beat menu); finally
  `ErrorText` and a `Wrap` with `FilledButton` "Approve"/"Approving…" (hidden when accepted)
  and `OutlinedButton` "Regenerate" (opens the form prefilled, `_regenerate` `:165-178`).
- **Beat menu** (`_beatMenu`, `:301-322`): `PopupMenuButton` key `beat-menu-<id>`, tooltip
  `More for <beat>`, items Split / Replace / Move earlier / Move later per `beatEdits`.
- **Dialogs**: approve-over-play confirm "Replace the outline in play?" (`:183-200`);
  `_BeatEditDialog` "Edit beat" (keys `beat-title` max 200, `beat-summary`; title required,
  `:636-698`); `_NewBeatDialog` "Split beat"/"Replace beat" (keys `new-beat-note`,
  `new-beat-title`, `new-beat-objective`, `new-beat-summary`; title and objective required
  with field `errorText`, `:551-634`). All `AlertDialog`s, width 480.
- **Messages**: `context.showMessage(...)` (from `widgets/messages.dart`) after generate,
  approve and reshape ("Outline version N is ready to review.", "Outline approved. Play
  starts at …", "Beat split. Saved as version N; version M is kept.").
- **Busy**: `_working` label disables buttons, the switch, dropdowns and beat actions; an
  `OutlineException.outlineNotFound` reloads (`_run`, `:101-117`).
- **No** `PopScope`; leaving with the form open discards the brief. No keyboard shortcuts.
- **Director/spoiler content**: `_directorNotes` (`:130-138`) adds `DirectorOnly` lines for
  scene/beat director notes and each possible outcome's notes ("if "<label>": …") only when
  `_director` is on. `DirectorOnly` (`widgets/director_mode.dart:47-75`): eye-off icon +
  "Director only: <text>" in `colorScheme.tertiary`. `DirectorModeSwitch` (`:5-46`): title
  "Director mode", spoiler warning text, `Switch` key `director-mode`. State persists per
  campaign via `outlines.directorMode`.
- **Table-of-contents material**: acts → scenes → beats are already a three-level hierarchy
  rendered inline with semantic headers. There is no navigation index, anchor or scroll-to;
  the beat rows carry the detail (summary, objective, notes) and the actions.

### 8. Tests that cover these files

(No test names `CharacterCardEditorView`; it is reached through `CharacterSetupPage`.
Every direct pump is `MaterialApp(home: ...)` with no theme. No test finds `AppBar`,
`bottomNavigationBar`, `PopScope`, `BackButton`, `ExpansionTile` or a `Switch` by type on
these screens.)

| File | Screen | Pump / size | Finds by; structure dependencies |
|---|---|---|---|
| `test/character_card_editor_test.dart` (~11 unit + ~16 widget, 238-564) | CharacterSetupPage | Navigated from a TextButton "Open" (`pumpPage` 241-275); 800×3200 default; 1280×2400 (545); 400×4800 (556); direct pump at 343 | Text taps ("Import character card", "Save changes", "Attach character", "Cancel", "Randomize", "Keep editing", "Discard", "Replace"); `widgetWithText(TextField, label)`; key `character-role-note`; `find.byType(LinearProgressIndicator)` while busy (533, 538); dialog titles (468, 494); pop detected by `find.byType(CharacterSetupPage)` findsNothing (309, 474, 481); **positions** `getTopLeft(Name)` vs `getTopLeft('Source')` (548-550 wide: dx > +300; 559-562 narrow: dy below) |
| `test/app_services_test.dart` 73-101 | CharacterSetupPage | Direct; default 800×600 | "Generate with LLM", "Randomize", `widgetWithText(TextField, 'Description'/'Ilse')` |
| `test/card_repair_test.dart` 301-360 | CharacterSetupPage | Direct; 800×3200 | keys `suggest-fixes`, `repair-use-name`, `repair-dismiss-description` |
| `test/character_card_import_test.dart` 49-110 | CharacterSetupPage | Direct; default size; **`useIsolatedAppStorage()` (17) + real `LocalDatabase.open` in `runAsync` (52)** | `ensureVisible('Save changes')` (88), `ensureVisible('Attach character')` (93) |
| `test/character_onboarding_test.dart` | Creation (43-69) and setup (92-110) | Direct; default 800×600 | `widgetWithText(FilledButton,'Create and play').onPressed` null; `widgetWithText(TextField,'Campaign title')`; "Set up".first → setup → "Attach character"; `ensureVisible` |
| `test/opening_greeting_choice_test.dart` (3) | Creation | Direct; default size | `ensureVisible` + tap "Set up"/"Change", "Attach character", "Create and play", "Alternate 1"; keys `opening-greeting(-i)`; `widget<ListTile>.selected` (99, 108) |
| `test/narrative_campaign_characters_test.dart` (2) | Creation → setup | Direct `playStyles: true`; 800×3200 | Tap "Narrative", "Set up"; "Mechanics", `widgetWithText(TextField,'Background')` |
| `test/content_limits_test.dart` 368-388 | Creation | Direct; default | keys `content-limits-section`, `content-limits-romance` |
| `test/relationship_campaign_test.dart` 415-445 | Creation | Direct; default | key `campaign-type-choice`; "Relationship", "Rules" |
| `test/narrative_play_test.dart` 297-315 | Creation | Direct, re-pumped with `playStyles` | key `play-style-choice`; "Narrative" |
| `test/narrative_characters_test.dart` 266-312 | CharacterSetupPage | Direct; 800×3200 | "Mechanics", `widgetWithText(TextField,'Background')` |
| `test/outline_review_page_test.dart` (~6 unit, ~14 screen, 2 list, 2 play) | Outline | Direct `open` 155-163, `setSurfaceSize(900×2400)` "Tall enough that the whole outline and its buttons are built"; via `ResumeCampaignPage` (484-512) and `ConversationPage` (523-558) | keys `outline-brief/-status/-form-intro/-mode-note/-acts/-beats`, `beat-title`, `beat-summary`; tooltips `Edit Beat 1.1.1` (269, 294), `Outline of Ash Coast`, `Campaign outline`; **title text** `find.text('Campaign outline')` (501); **`tester.pageBack()`** (547); text counts `find.text('Act 1')` one, `'Objective: …'` ×2, `textContaining(...)` ×6 (209-216); `widget<DropdownButton<int>>` (323) |
| `test/outline_edits_test.dart` (~6, 410-504) | Outline | Direct; 900×2400 (386) | `byTooltip('More for $beat')`; split/replace/move dialogs; **`shown()` reads every `ListTile` title top to bottom** (405-408) |
| `test/director_mode_test.dart` 301-380 | Outline | Direct; 900×2400 | key `director-mode`; `DirectorOnly` counts (`findsNWidgets(2)` 332; `findsWidgets`); exact "Director only: …" texts; form has no switch (379) |
| `test/campaign_cast_test.dart` | Cast only | — | Does not reach CharacterSetupPage; asserts `find.byType(AppBar)` findsNothing for the cast page (583) |

Not reaching these screens: `main_menu_test.dart`, `standalone_smoke_test.dart`,
`storybook_theme_test.dart:427` (only assert the "New campaign" button text);
`integration_test/first_launch_test.dart`, `relaunch_test.dart` (never tap "New campaign",
"Set up" or "Campaign outline").

**What changes when the `AppBar` goes and pages split** (as observed from the finders):
- Title text: `OpenBook` writes the title as the heading, so `find.text('Campaign outline')`
  still finds one widget while no body text repeats it.
- Back: `pageBack()` finds the ribbon's `Back` tooltip when the route can pop (navigated
  pumps); direct `MaterialApp(home:)` pumps have no back control today either.
- `AppBar.bottom` progress: `find.byType(LinearProgressIndicator)` keeps working wherever the
  indicator is placed in the tree.
- `bottomNavigationBar` buttons: tests find "Attach character"/"Cancel" by text and
  `ensureVisible` them; a pinned `footer` is always built, page content is built only near
  the viewport.
- Page height: the book's scrolling page is ~164 px shorter than the window (≈436 px at
  800×600, vs ≈544 px under an `AppBar`); tests at the default 800×600 that find later
  children without scrolling (`app_services_test` "Description"; creation's role rows) rely
  on those children being inside viewport + cache extent. Tall-surface tests (3200, 2400)
  build everything either way.
- Card editor wide test: inside a page the 840 px row never appears (§6); with form and
  details on facing pages at 1280 px, `Source` would sit ~600 px right of `Name`.
- Outline: a table of contents that repeats act/scene/beat titles changes
  `findsOneWidget` counts (209-214) and `tap(find.text(...))` uniqueness; extra `ListTile`s
  change `outline_edits_test.dart` `shown()`.

### 9. Running checks locally

- `pwsh tools/check.ps1` runs, in `client/`, `flutter pub get`, `dart format --output=none
  --set-exit-if-changed .`, `flutter analyze`, `flutter test --reporter failures-only`
  (`tools/check.ps1:146-152`). GitHub Actions are disabled; this is the gate. `-Release` also
  builds and runs the Windows integration tests.
- Known flake: `test/local_cache_test.dart` can fail with "pumpAndSettle timed out"; rerun it
  alone (`cd client; flutter test test/local_cache_test.dart`) and then the gate.
- Since the #392 fix (merged), `LocalDatabase.open()` throws under `flutter test` when its
  folder is outside the temp folder; tests that open a real database must call
  `useIsolatedAppStorage(...)` (`test/support/app_storage.dart:72`), as
  `character_card_import_test.dart:17` does. Other tests in this batch use fakes,
  `MemoryStorage` or `MemoryDatabase`.

## Code References

- `lib/theme/open_book.dart:169-211` — `OpenBook.pages` / `.canvas` / `.flow`
- `lib/theme/open_book.dart:225-228,381-388,590-608` — `footer` slot
- `lib/theme/open_book.dart:279-297` — Esc handler
- `lib/theme/open_book.dart:315-317` — own `Scaffold`, no app bar / bottom bar / FAB
- `lib/theme/open_book.dart:468-510` — ribbon back, `maybePop`
- `lib/theme/open_book.dart:78-136` — geometry, 720 break point, 1440 cap
- `lib/theme/storybook_theme.dart:67-96` — theme; `:89-94` `inputDecorationTheme`
- `lib/screens/campaign_creation_page.dart:173-236` — creation page build
- `lib/screens/campaign_creation_page.dart:76-96` — pushes `CharacterSetupPage`
- `lib/screens/campaign_creation_page.dart:137-170` — opening greeting choice
- `lib/screens/character_setup_page.dart:513-596` — setup build: `PopScope`, `AppBar.bottom`, `bottomNavigationBar`
- `lib/screens/character_setup_page.dart:490-511` — discard dialog
- `lib/screens/character_card_editor_view.dart:27-56` — 840 px wide layout
- `lib/screens/character_card_editor_view.dart:73-217` — editor form
- `lib/screens/character_card_editor_view.dart:291-405` — diagnostics / source / preserved data
- `lib/screens/outline_review_page.dart:325-345` — outline page state switch
- `lib/screens/outline_review_page.dart:366-437` — generation form
- `lib/screens/outline_review_page.dart:466-545` — outline view (acts/scenes/beats)
- `lib/screens/outline_review_page.dart:130-138` — director notes
- `lib/screens/widgets/director_mode.dart` — `DirectorModeSwitch`, `DirectorOnly`
- `lib/screens/widgets/content_limits_editor.dart:58-160` — switch, segmented buttons, chips
- `lib/main.dart:154-168` — opens campaign creation
- `lib/screens/campaign_cast_page.dart:95-122` — opens character setup (new / edit NPC)
- `lib/screens/conversation_page.dart:175-180`, `lib/screens/resume_campaign_page.dart:323-330` — open outline review
- `docs/design/storybook-theme.md:27-52` — frame and theme rules

## Architecture Documentation

- Screens adopt the frame by swapping `Scaffold`+`AppBar` for one `OpenBook` widget; content
  moves from a body `ListView` to `left`/`right` lists (or `children` for `flow`). Loading
  and error states render inside the book with the heading visible.
- App bar actions become `actions:` icon buttons with the same tooltip; labelled form buttons
  stay in page content; pinned status/progress goes in `footer:`.
- Leaving is always `Navigator.maybePop` (ribbon, Esc, Android back, in-page Cancel), so a
  `PopScope` around `OpenBook` guards all exits.
- Dialogs and bottom sheets stay `showDialog` slips themed by `dialogTheme`.
- Director-only text is always `DirectorOnly`, gated by `DirectorModeSwitch`, styled in one
  place.
- Existing widget tests pump a bare `MaterialApp`; earlier batches kept them and their sizes,
  and added `book` groups with `storybookTheme()`, phone size and text scale 2.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`,
  `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md` — frame decisions:
  720 px break point chosen over 840 "the card editor's value" (decision 4, `:585-589`); own
  `Scaffold`, footer/bottom-sheet slots deferred "when #340 moves character setup (bottom
  bar)" (decision 5, `:590-593`); ribbon/Esc/`PopScope` (6); tests not edited, raise view
  sizes if tall tests lose children (7); lazy builder deferred to #340 (12).
- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`,
  `thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md` — first batch
  (PR #386): `inputDecorationTheme` added and noted as already affecting campaign creation,
  the card editor, outline review and content limits (decision 4); switch, dropdown, slider,
  segmented button and chip themes deferred to "the batches that use them".
- `thoughts/shared/research/2026-12-10-issue-340-campaign-views-into-book-research.md`,
  `thoughts/shared/plans/2026-12-10-issue-340-campaign-views-into-book-plan.md` — second
  batch (PR #395): `footer` slot added ("Revisit: if character setup's bottom bar … needs more
  than a pinned strip", decision 1); no lazy builder (2); spreads without details panes (3);
  director switch heads the right page in NPC state (4).

## Related Research

- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-campaign-views-into-book-research.md`

## Open Questions

1. **Character setup's bottom bar and progress.** Put the error + "Attach character"/"Cancel"
   in `footer:` (pinned under the right page in a spread, always built), and the busy
   `LinearProgressIndicator` there too, or does the bar need a new `OpenBook` slot (e.g.
   `bottomNavigationBar` passthrough) spanning both pages?
2. **Card editor in a spread.** Form on the left page and diagnostics/source/preserved data
   on the right (which changes `CharacterCardEditorView`'s single-widget API), or keep the
   view on one flow and accept the stacked layout? What becomes of `wideLayout = 840`, and
   should the "wide window" test assert facing pages instead of the 840 row? Where do the
   intro and Import/Randomize/Generate/Suggest buttons go?
3. **Campaign creation split.** Details (title, premise, type, style, limits) left and cast
   (role rows, greeting choice, error, Create) right? Is "Create and play" a page button or a
   pinned footer?
4. **Outline "table of contents".** Does the issue mean a TOC on the left page (acts → scenes
   → beats titles) with the selected scene/beat details and actions on the right (a selection
   step, and duplicated titles that change text-count finders and `shown()` in
   `outline_edits_test.dart`), or the existing outline flowed across the spread with TOC-like
   headings? Where do the status line, director switch, brief and Approve/Regenerate go?
5. **Outline generation form.** One page, or brief/mode left and sizes/note/Generate right?
   Should the dropdowns become `DropdownMenu` or stay `DropdownButton` (restyle, not rebuild)?
6. **Director content placement.** Keep notes inline under each scene/beat (as the journal
   does) with the switch above the outline, or give spoilers their own page as NPC state does?
7. **Themes for new controls.** Add `segmentedButtonTheme`, `switchTheme`, `chipTheme`,
   `expansionTileTheme` (and a `DropdownButton` style) in this batch, since these screens are
   their main users, or leave Material 3 defaults over the storybook scheme?
8. **Unsaved-change guards elsewhere.** Campaign creation and the outline form have no
   `PopScope`; Esc/ribbon discard their input as the `AppBar` back did. Add guards or keep
   behaviour as is?
9. **Tests on 800×600 surfaces.** If a book page drops a lazily built child in
   `app_services_test`, `character_onboarding_test`, `opening_greeting_choice_test`,
   `content_limits_test`, `relationship_campaign_test` or `narrative_play_test`, raise the
   view size (as #335 decision 7 allows) or scroll to it?
