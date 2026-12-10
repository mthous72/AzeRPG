---
date: 2026-12-10T15:43:01-05:00
researcher: mhouston-motzengineering
git_commit: 3fa3e09efedd8b2049c42e2c4dd2363822138077
branch: feat/issue-340-campaign-views-into-book
repository: mthous72/AzeRPG
topic: "#340 batch: in-campaign views (campaign NPCs, NPC state, journal, snapshot restore, resume campaign) into the open book"
tags: [research, codebase, open-book, storybook-theme, campaign-cast, npc-state, journal, snapshot-restore, resume-campaign, director-mode, issue-340]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: #340 batch "in-campaign views" into the open book

**Date**: 2026-12-10T15:43:01-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 3fa3e09 (main after PR #386, the first #340 batch, merged)
**Branch**: feat/issue-340-campaign-views-into-book
**Repository**: mthous72/AzeRPG

All paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Research Question

Issue #340 (M7, Pretty UI) moves every remaining stock Material screen into the `OpenBook`
frame from #335. This document covers the second batch, picked by the project owner:

- Campaign NPCs (`lib/screens/campaign_cast_page.dart`)
- NPC state (`lib/screens/npc_state_page.dart`)
- Journal (`lib/screens/journal_page.dart`), a diary-style journal
- Snapshot restore (`lib/screens/snapshot_restore_page.dart`), snapshots as bookmarks
- Resume campaign (`lib/screens/resume_campaign_page.dart`)

Out of scope: campaign creation, character setup and the card editor, outline review, turn
events, the startup error screen, snack bars and banners (`widgets/messages.dart`), credits, the
play screen (#339), transitions (#338), and the Places pages being built for #349.

Issue requirements that apply here: each screen moves into `OpenBook` and uses the theme; list +
details use the two-page spread on wide screens; director-mode content keeps its distinct look
(spoilers stay clearly marked); no screen loses a feature or action; widget tests are updated,
not removed.

## Summary

- All five screens are pushed `MaterialPageRoute`s built as `Scaffold` + `AppBar(title, actions)`
  + one body scroll view. None has a `PopScope`, a FAB, a `leading`, a `TabBar` or text input.
  Four have a single "Reload/Refresh" `IconButton` in the `AppBar` (snapshot restore has no
  actions). Resume campaign has three `AppBar` actions (Import, Export all, Refresh) and an
  `AppBar.bottom` `LinearProgressIndicator` while exporting/importing. Snapshot restore is the
  only screen with a `Scaffold.bottomSheet` (its result message) and the only one using a
  lazy `ListView.builder` besides resume campaign.
- `OpenBook` (`lib/theme/open_book.dart`) offers `OpenBook.pages(title, left, right, actions)`
  and `OpenBook.flow(title, children, splitAt, actions)`. It builds its own `Scaffold` with
  only `backgroundColor` and `body`: there is no `bottomSheet`, footer, FAB, `AppBar.bottom`
  equivalent, or lazy builder. Each page is a plain (eagerly constructed, lazily laid out)
  `ListView(children:)` with its own `ScrollController`. #335 deferred a `bottomSheet`/footer
  slot (decision 5, naming snapshot restore) and a builder constructor (decision 12, naming the
  journal) to #340; PR #386 did not add them.
- Lengths: cast members are capped at `maxCampaignNpcs = 6` (`lib/engine/src/campaign_cast.dart:15`);
  NPC state sections are short lists; journal entries (one per turn), snapshots (one per turn)
  and campaigns are unbounded. Journal builds every entry eagerly today (`ListView(children:)`),
  so moving it to `OpenBook`'s eager children list matches today's construction cost. Snapshot
  restore and resume use `ListView.builder` today.
- Director-mode content appears in NPC state and the journal (and outline review, out of scope),
  through `widgets/director_mode.dart`: `DirectorModeSwitch` (key `director-mode`, explanatory
  text "... These are spoilers ...") and `DirectorOnly` (eye-off icon + "Director only: " prefix,
  in `colorScheme.tertiary`, forest green by day). The cast page shows NPC status but no
  director content. The look comes from theme roles only, so it carries into the book unchanged.
- No test for these screens finds an `AppBar`, a `ListView`, a position, or uses a drag. What
  depends on the frame: action tooltips (`Reload NPC state`, `Reload journal`, `Import campaigns`,
  `Export all campaigns`, row tooltips), `tester.pageBack()` after NPC state
  (`test/npc_state_page_test.dart:363`, works with the ribbon's `Back` tooltip), single-instance
  counts (`ListTile`, `TextField`, `DirectorOnly` x5, "These are spoilers" once, `Switch` by key),
  and `find.widgetWithText(FilledButton, 'Restore').first/.last` ordering in snapshot tests.
  Test views are 900x2400 (NPC state, journal, director mode) or the default 800x600; both are
  at least 720 wide, so every existing test would see a spread.

## Detailed Findings

### 1. The `OpenBook` frame on main

`lib/theme/open_book.dart`:

- **Constructors** (`:169-192`): `OpenBook.pages({title, left, right = const [], actions = const []})`
  and `OpenBook.flow({title, children, splitAt, actions})`. `flow` splits `children` at
  `splitAt` (default half, rounded up, `:212-213`). There is no unnamed constructor.
- **Layout** (`:78-127`, `:283-375`): spread when available width >= 720 (`BookGeometry.spreadWidth`,
  `:130`), else one page with the spine at the left; book capped at 1440 wide (`:133`). On one
  page, `right` follows `left` in the same scroll view (`:301-303`). `OpenBook.layoutOf(context)`
  exposes the layout (`:208-210`).
- **Heading** (`:387-410`): the title is a `Text` in `headlineMedium` (IM Fell English), a
  semantic header with `namesRoute`, first child of page 0; it scrolls with the page.
- **Ribbon/back** (`:412-457`, placed `:355-369`): shown when `route.impliesAppBarDismissal`;
  an `IconButton` with tooltip `MaterialLocalizations.backButtonTooltip` ("Back") or
  `closeButtonTooltip` for full-screen dialogs, calling `Navigator.maybePop`.
  `tester.pageBack()` works with it (`test/open_book_test.dart:292-294`).
- **Actions strip** (`:339-353`, `:534-553`): `actions` sit right-aligned in a 48 px chrome strip
  at the top of the last page (right page in a spread), in a horizontally scrollable `Row`.
  The strip does not scroll with the page. Crash reports is the existing example with an
  action (`lib/screens/crash_reports_page.dart:63-73`).
- **Esc / `PopScope`** (`:227-269`): a `HardwareKeyboard` handler pops via `Navigator.maybePop`
  while the route is current; dialogs above block it; with a text field focused the first Esc
  only unfocuses. `PopScope` guards apply to ribbon, Esc and Android back alike.
- **Own `Scaffold`** (`:283-285`): `Scaffold(backgroundColor: _deskFallback, body: LayoutBuilder(...))`.
  `ScaffoldMessenger` snack bars and keyboard insets keep working.
- **Pages** (`:498-532`): `_Page` = `FocusTraversalGroup` > transparent `Material` > `Scrollbar` >
  `ListView(controller, primary: false, children:)`, keyed `open-book-page-0` / `-1` (`:332`).
- **Slots it lacks**: `bottomSheet`, footer/bottom bar, FAB, a progress strip like
  `AppBar.bottom`, and a lazy/builder constructor. #335 plan decision 5
  (`thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md:589-593`): "when #340
  moves character setup (bottom bar) and snapshot restore (bottom sheet), add
  `bottomSheet`/footer slots". Decision 12 (`:621-625`): "if a long list (journal) needs lazy
  building, add a builder constructor in #340". The first #340 batch plan, "What We're NOT
  Doing" and decision 1, left both out
  (`thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md:111-112`, `:474-479`).

Needs of this batch against those slots (descriptive):
- Bottom sheet: only `SnapshotRestorePage` (`:120-130`) uses `Scaffold.bottomSheet`, a
  `secondaryContainer` `Material` with `SafeArea` holding `_message` ("Restored to turn N." or
  "Restore failed: ..."). Tests find the message by text only (`test/snapshot_restore_page_test.dart:62,80,100`),
  not by `BottomSheet` type.
- Progress strip: `ResumeCampaignPage` puts a `LinearProgressIndicator(semanticsLabel:
  'Exporting or importing')` in `AppBar.bottom` while `_working` (`:262-267`). No test checks it.
- Lazy list: journal today is eager (`ListView(children:)`, `:178-186`); snapshot restore
  (`:101-117`) and resume (`:300-304`) are `ListView.builder`. `OpenBook`'s pages are
  `ListView(children:)`, which constructs every child widget but lays out only visible ones.

### 2. Worked examples from the first batch (PR #386)

- `lib/screens/campaign_settings_page.dart:136-235`: loading returns
  `const OpenBook.pages(title: title, left: [Center(child: CircularProgressIndicator())])`
  (`:139-144`); loaded returns `OpenBook.pages` with intro text, randomize row and four
  `TextField`s on `left`, model fields and Save/Preview/Reset buttons on `right`. A trailing
  `SizedBox` on `left` separates the halves when they share one page (`:212-213`). Gaps use
  `StorybookSpacing`. No `actions:`; form buttons stay in the content.
- `lib/screens/openrouter_settings_page.dart:85-153`: same loading pattern (`:87-93`), key form
  on `left`, the browser-storage note on `right`.
- `lib/screens/crash_reports_page.dart:61-109` (#335 pilot): `actions:` with a keyed
  `IconButton` (`crash-reports-clear`, tooltip `Clear crash reports`), intro on `left`, list of
  `Card(ExpansionTile)` on `right`, spinner on `right` while loading.
- Decisions recorded in the first batch plan (`...-settings-into-book-plan.md:470-535`): loading
  spinner inside the book with the heading visible (6); tests stay on a bare `MaterialApp`, new
  tests pump `storybookTheme()` for phone/large-text, spread placement (descendant of
  `open-book-page-0/1`), loading, back via `pageBack`, and `find.byType(AppBar)` finds nothing (8);
  raise a test's view height when a lazily laid-out page drops a widget rather than delete an
  assertion (8, and #335 decision 7).

### 3. The theme as it stands

`lib/theme/storybook_theme.dart`:
- `ThemeData(useMaterial3, colorScheme, fontFamily: Spectral, textTheme: headings in IM Fell English)`
  (`:67-71`, `:98-109`).
- `dialogTheme` and `bottomSheetTheme`: `surfaceContainerLow` with an `outlineVariant` border,
  `StorybookRadii.medium` (`:72-86`). These cover the `SimpleDialog`/`AlertDialog`s in this batch.
- `inputDecorationTheme` (PR #386): `OutlineInputBorder(StorybookRadii.small)`,
  `alignLabelWithHint: true` (`:87-94`). No screen in this batch has a text field.
- `StorybookArt` extension (desk/page tints, `:33-59`). Day `tertiary` is `0xFF2F5233` (forest
  green), candlelight `0xFFA9C99A` (`:133`, `:173`): the colour `DirectorOnly` uses.
- No `ListTile`, `Card`, `Switch`, `SnackBar`, `LinearProgressIndicator` or button themes;
  `docs/design/storybook-theme.md:27-50` lists the frame rules (actions as small `IconButton`s
  with tooltips; pass widgets not a `ListView`; colours from `colorScheme`, spacing from
  `StorybookSpacing`; add new colour pairs to the contrast test).

### 4. Campaign NPCs — `lib/screens/campaign_cast_page.dart`

- **Opened from**: the play screen only, `ConversationPage._openCast` (`lib/screens/conversation_page.dart:182-187`),
  `AppBar` action tooltip `Campaign NPCs` (`:299-303`). Awaits the route, then reloads the play
  screen. Shown only when a `CampaignCastService` is passed.
- **Frame** (`:147-172`): `AppBar(title: 'Campaign NPCs', actions: [IconButton(refresh, tooltip
  'Reload NPCs', disabled while loading)])`.
- **States**: loading `Center(CircularProgressIndicator)`; error = `Center` > `Column` with
  `ErrorText` (key `cast-error`) and `FilledButton('Try again')` (`:157-169`).
- **Body** (`:174-224`): one `ListView(padding 16)`: intro text naming the primary NPC; empty
  text (key `cast-empty`) or one `ListTile` per member (key `cast-member-<id>`, title name,
  subtitle status e.g. "3/8 hit points · prone", trailing `IconButton`s tooltips `Edit <name>`,
  `Remove <name>`); `FilledButton.icon` "Add an NPC" (key `cast-add`, disabled when full);
  "at most 6 other NPCs" note when full.
- **Length**: at most 6 members (`maxCampaignNpcs`). No details panel: each row carries its
  status and actions; editing opens another page.
- **Dialogs/routes**: `SimpleDialog('Add an NPC')` with `SimpleDialogOption`s
  `cast-candidate-<id>` and `cast-new` (`:70-89`); "Create a new NPC" pushes `CharacterSetupPage`
  (title `New NPC`, `:93-102`); Edit pushes `CharacterSetupPage` (title `Edit <name>`, `:108-122`);
  Remove opens `AlertDialog('Remove <name>?')` with Keep/Remove (`:124-145`).
- **Snack bars**: `context.showMessage` on failed changes (`:63`).
- **Director content**: none. `PopScope`: none. Keyboard: no special handling.

### 5. NPC state — `lib/screens/npc_state_page.dart`

- **Opened from**: play screen only, `ConversationPage._openNpcState` (`conversation_page.dart:175-179`),
  tooltip `NPC state` (`:294-298`). Not awaited.
- **Frame** (`:79-105`): `AppBar(title: 'NPC state', actions: [IconButton(refresh, tooltip
  'Reload NPC state')])`. Loading/error as the cast page (`ErrorText` key `npc-error`, "Try again").
- **Body** (`:107-147`): one `ListView(padding 16)`: NPC name (`headlineSmall`, key `npc-name`),
  "What you know of <name> ..." line, `DirectorModeSwitch` (reveals "<name>'s private notes, and
  the memories, relationships and world facts hidden from you"), empty text (key `npc-empty`),
  then titled sections via `_section` (`:149-160`: header `Semantics`, `titleMedium`, keyed
  `Column`): Goals `npc-goals`, Knowledge `npc-knowledge` (bullets), Emotions `npc-emotions`,
  Relationships `npc-relationships` (score text + `LinearProgressIndicator` per row,
  `:185-206`), Memories `npc-memories`, World facts `npc-facts`; then director sections, each a
  list of `DirectorOnly`: Private notes `npc-private-notes`, Hidden relationships
  `npc-director-relationships`, Hidden memories `npc-director-memories`, Hidden world facts
  `npc-director-facts` (`:136-145`). Sections with no items are left out.
- **Director toggle** (`:68-77`): writes `npcState.directorMode.set(...)`, then reloads; failure
  shows a snack bar. The view's `director` flag decides whether the service returns hidden layers.
- **Shape**: one NPC (the primary), a single long column of sections; no list/detail.
- **Length**: section lists come from engine state; no explicit cap seen in the page.

### 6. Journal — `lib/screens/journal_page.dart`

- **Opened from**: play screen `ConversationPage._openJournal` (`conversation_page.dart:269-273`,
  tooltip `Journal` `:328-332`) and the resume list row action `Journal of <title>`
  (`resume_campaign_page.dart:325-332`). Shown only when a `JournalService` exists.
- **Frame** (`:86-111`): `AppBar(title: 'Journal', actions: [IconButton(refresh, tooltip
  'Reload journal')])`. Loading/error as above (key `journal-error`).
- **Body** (`:113-187`): empty: `ListView` with the director switch and "Nothing has happened
  yet..." (key `journal-empty`). Otherwise `ListView(padding 16)`: intro ("The campaign so far,
  oldest turn first. To go back to an earlier turn, restore its snapshot from the campaign
  list."), `DirectorModeSwitch` (reveals "the director's notes on each entry's scene and beat"),
  then for each item: a scene heading where the scene changes ("<act> · <scene>" or "Not in a
  scene of the outline", key `journal-scene-<turnId>`, header semantics), a `ListTile` (key
  `journal-entry-<turnId>`, leading sequence number, title, subtitle lines "Place: ...",
  "Beat: ...", event label from `JournalPage.eventLabel` (`:24-31`), summary), and when present a
  `Column` of `DirectorOnly` notes (key `journal-director-<turnId>`).
- **Director toggle** (`:75-84`): `journal.directorMode.set`, then reload; `_load` reads
  `directorMode.isOn` and loads with `director:` (`:49-73`).
- **Shape**: a chronological list grouped by scene; each entry is self-contained (no separate
  details view). Scenes are natural "chapter" breaks.
- **Length**: one entry per turn, unbounded; built eagerly today.
- `JournalPage.eventLabel` is used statically by `test/relationship_status_test.dart:222`.

### 7. Snapshot restore — `lib/screens/snapshot_restore_page.dart`

- **Opened from**: resume list row action, tooltip `Restore snapshot`, icon `history`
  (`resume_campaign_page.dart:333-339`). Not from the play screen.
- **Frame** (`:78-131`): `AppBar(title: 'Restore snapshot')`, no actions.
- **Body**: `FutureBuilder` over `campaignStore.listSnapshots` (`:28`, `:82-118`): waiting =
  `Center(CircularProgressIndicator)`; error = centred `describeFailure('Unable to load
  snapshots', ...)` text (no Try again); empty = "No snapshots have been created yet.";
  otherwise `ListView.builder(padding 16)` of `Card(ListTile(title 'Turn N', subtitle
  createdAt.toLocal().toString(), trailing FilledButton('Restore')))`, button disabled while
  restoring.
- **Dialog** (`:31-51`): `AlertDialog('Restore snapshot?')`, content "This will replace the
  current campaign state with the state at turn N.", `TextButton('Cancel')`,
  `FilledButton('Restore')`.
- **After restore** (`:52-75`): sets `_message` and reloads the list (later snapshots are gone).
- **Bottom sheet** (`:120-130`): `_message` in `Scaffold.bottomSheet` (`secondaryContainer`,
  `SafeArea`, padding 12). Persistent until the next restore.
- **Shape**: a flat list of turns; no detail view. No keys on anything. Length: one snapshot per
  turn (`LocalTurnStore` saves a snapshot with each turn, `lib/services/turns/local_turn_store.dart:70-77`),
  unbounded. `PopScope`: none. Snack bars: none.

### 8. Resume campaign — `lib/screens/resume_campaign_page.dart`

- **Opened from**: the main menu's "Resume campaign" entry (`lib/main.dart:240-244`,
  `_openResume` `:203-221`), passing every service. Integration tests tap that text
  (`integration_test/relaunch_test.dart:40`).
- **Frame** (`:255-307`): `AppBar(title: 'Resume campaign', bottom: progress while _working,
  actions: [if porter: IconButton(file_open, tooltip 'Import campaigns'), IconButton(save_alt,
  tooltip 'Export all campaigns', disabled when list empty); IconButton(refresh, tooltip
  'Refresh campaigns')])`. All disabled unless idle.
- **Body**: loading spinner; else `Column`: offline line "Could not load campaigns from this
  device — showing the last saved list" (`:290-292`), then `Expanded` empty text ("No saved
  campaigns found. Import one to continue it here." / "No saved campaigns found.") or
  `ListView.builder` of `_tile`s.
- **Row** (`:309-355`): `ListTile(title: campaign title, trailing: [Export <title> (if porter),
  Outline of <title> (if outlines) -> OutlineReviewPage, Journal of <title> (if journal) ->
  JournalPage, Restore snapshot -> SnapshotRestorePage], onTap -> ConversationPage(playOpening: true))`.
  Rows show only a title; up to four trailing icon buttons.
- **Dialogs**: `ImportConflictDialog` (`:358-445`), an `AlertDialog` "Campaigns already on this
  device", 520 wide, `SegmentedButton<ImportChoice>` per conflict (key `import-choice-<id>`),
  Cancel / Import. File pick/save go through `file_picker` (`:159-176`).
- **Snack bars**: export/import results and errors via `_show` → `context.showMessage` (`:139`).
- **Cache**: `CampaignListCache` saves/loads the list for offline (`:110-137`).
- **Shape**: a list of campaigns whose per-campaign actions sit on the row; no details pane
  today. `PopScope`: none.

### 9. Director-mode and spoiler content

- `lib/screens/widgets/director_mode.dart`:
  - `DirectorModeSwitch` (`:5-46`): `MergeSemantics` > `Row` of a `Column` ("Director mode" in
    `titleSmall`; "Shows <reveals>. These are spoilers: they are written for the story's
    director, not for the player. Applies to this campaign on this device." in `bodySmall`) and a
    `Switch` keyed `director-mode`. Deliberately not a `ListTile` (comment `:24`).
  - `DirectorOnly` (`:50-75`): `Icon(visibility_off_outlined, 16, tertiary)` + `Text('Director only: <text>')`
    in `bodyMedium` coloured `colorScheme.tertiary`. `DirectorOnly.label = 'Director only'`.
- Users: `npc_state_page.dart:115,180`; `journal_page.dart:115,173`; `outline_review_page.dart:132,135,478`
  (out of scope). The cast page and resume list have none; snapshot restore none.
- Hidden facts are never in the widget tree while director mode is off: the services return
  them only with `director: true` (journal) or `view.director` (NPC state). Tests assert hidden
  strings are absent (`test/npc_state_page_test.dart:241-250`, `test/director_mode_test.dart:215-257`).
- The marking depends on theme roles only (`tertiary`, `bodyMedium`, `titleSmall`, `bodySmall`),
  so inside the book it takes the storybook green. `tertiary` is already in the contrast test's
  text colours on surfaces (`test/storybook_theme_test.dart:37-44`) and on the tinted candlelight
  page (`:137-150`), at 4.5:1.

### 10. Tests that cover these files

No test pumps `storybookTheme()`; all wrap in a bare `MaterialApp(home: ...)`.
No test uses `find.byType(AppBar)`, `ListView`, `BottomSheet`, positions, `scrollUntilVisible`
or drags on these screens.

| File | Screen(s), view | What it finds by | Frame-sensitive |
|------|-----------------|------------------|-----------------|
| `test/campaign_cast_test.dart:467-550` | Cast, default 800x600; also from `ConversationPage` | text `Bram`, status text, keys `cast-empty`, `cast-add`, `cast-candidate-cora`, `cast-member-cora`; tooltip `Remove Cora`; dialog text `Remove`; `ButtonStyleButton.onPressed` null on `cast-add`; play tooltip `Campaign NPCs` (`:545`) | none on `AppBar`; taps rely on widgets being laid out at 800x600 |
| `test/npc_state_page_test.dart:208-405` | NPC state, 900x2400; from play screen 900x2400 | key `npc-name` Text data, section keys, `find.descendant(byKey, textContaining)`, hidden strings absent, `Try again`, tooltip `Reload NPC state` (`:323`), play tooltips `NPC state`, `Reload campaign` | tooltip `Reload NPC state` must stay; `tester.pageBack()` (`:363`) needs a `Back` tooltip |
| `test/director_mode_test.dart:147-269` | NPC state, 900x2400 | `Switch` by key `director-mode` value (`:209`), "These are spoilers" findsOneWidget (`:220`), `find.byType(DirectorOnly)` none / exactly 5 (`:224`, `:244`), regex `^Director only: .*` per hidden text, director section keys | duplicates (switch or text on both pages) would break counts |
| `test/journal_test.dart:472-728` | Journal, 900x2400; from play screen and resume list at 800x600 | keys `journal-empty/-error/-scene-*/-entry-*/-director-*`, `director-mode`; `tester.widgetList<ListTile>` order (`:506-514`), single `ListTile` (`:576`, `:596`), tile title/leading/subtitle `Text.data`; `Director only` text; tooltips `Reload journal` (`:655`), `Journal`, `Journal of Ash Coast`, `Restore snapshot`, `Reload campaign` | entries must stay `ListTile`s in one tree order; subtitle string format; tooltip `Reload journal` |
| `test/snapshot_restore_page_test.dart:35-119` | Snapshot restore, 800x600 | text `Turn 3`/`Turn 2`; `find.widgetWithText(FilledButton, 'Restore').first` (row) and `.last` (dialog); dialog `Restore snapshot?`, `Cancel`; message texts; load-error text | `.first/.last` ordering: an extra `Restore` `FilledButton` on the page changes it; message found by text only |
| `test/resume_campaign_page_test.dart:21-85` | Resume, 800x600 | offline text, `Saved campaign` tap → play screen single `TextField`; `textContaining('Offline')` none (`:59`); tooltip `Restore snapshot`; `SnapshotRestorePage.campaignId` | new text containing "Offline" would break `:59` |
| `test/campaign_portability_page_test.dart:48-184` | Resume, 800x600 | tooltips `Export Marsh Lights`, `Export all campaigns`, `Import campaigns`; snack texts; `find.byType(SnackBar)` / `AlertDialog` none; dialog `Campaigns already on this device`, `Replace`, exact `Import`, `Merge`, `Cancel` | the two `AppBar` action tooltips must stay; exact `find.text('Import')` must stay unique |
| `test/outline_review_page_test.dart:478-512` | Resume list, 800x600 | tooltips `Outline of Ash Coast`, `Restore snapshot` | row tooltips |
| `test/local_cache_test.dart:63-83` | Resume, 800x600 | text `Ash Coast` | none (known flake, below) |
| `test/relationship_status_test.dart:222` | none (static `JournalPage.eventLabel`) | — | none |
| `integration_test/first_launch_test.dart:114-116`, `relaunch_test.dart:38-42` | main menu → Resume, real theme | text `Resume campaign` (main menu entry, must be unique on the menu), campaign title `Desktop smoke campaign` on the list | the page heading "Resume campaign" appears only after navigation, so the menu tap is unaffected |

Effects of the frame that tests would meet (descriptive): the title moves from `AppBar` to page
0 as a `Text` (no test asserts any of the five titles); actions keep their tooltips if passed to
`actions:`; the ribbon's tooltip is `Back`, as `pageBack` expects; both existing view sizes are
spreads, so content split across `left`/`right` lands in two `ListView`s, and children built in
both are found in tree order (left before right); content laid out past a page's visible area
may not be built (the first batch raised view heights for this, decision 8).

### 11. Running checks locally

- `pwsh tools/check.ps1` runs `flutter pub get`, `dart format --set-exit-if-changed`,
  `flutter analyze`, `flutter test --reporter failures-only` in `client/` (`tools/check.ps1:146-152`).
  GitHub Actions are disabled; this is the gate.
- `-Release` also builds and runs the Windows integration tests (`integration_test/`), offline mode.
- Known flake: `test/local_cache_test.dart` can fail with "pumpAndSettle timed out"; rerun it
  alone (`cd client; flutter test test/local_cache_test.dart`) and then the gate
  (`thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md:175`).

## Code References

- `client/lib/theme/open_book.dart:169-192` — `OpenBook.pages` / `OpenBook.flow`
- `client/lib/theme/open_book.dart:247-265` — Esc handler
- `client/lib/theme/open_book.dart:283-375` — own `Scaffold`, pages, actions strip, ribbon
- `client/lib/theme/open_book.dart:500-532` — `_Page` (`ListView(children:)`, keys `open-book-page-N`)
- `client/lib/theme/storybook_theme.dart:67-96` — theme incl. dialog/bottom-sheet/input themes
- `client/lib/screens/campaign_settings_page.dart:136-235` — worked example (loading + pages)
- `client/lib/screens/crash_reports_page.dart:61-109` — worked example with `actions:`
- `client/lib/screens/campaign_cast_page.dart:147-224` — cast frame and body
- `client/lib/screens/npc_state_page.dart:79-207` — NPC state frame, sections, director sections
- `client/lib/screens/journal_page.dart:86-187` — journal frame and timeline
- `client/lib/screens/snapshot_restore_page.dart:78-131` — snapshot list and `bottomSheet`
- `client/lib/screens/resume_campaign_page.dart:255-355` — resume frame, actions, rows
- `client/lib/screens/resume_campaign_page.dart:358-445` — `ImportConflictDialog`
- `client/lib/screens/widgets/director_mode.dart:5-75` — `DirectorModeSwitch`, `DirectorOnly`
- `client/lib/screens/conversation_page.dart:175-187,269-273,288-337` — play-screen openers
- `client/lib/main.dart:203-244` — main menu opener for resume
- `client/lib/screens/widgets/messages.dart` — `showMessage`, `ErrorText`
- `docs/design/storybook-theme.md:27-50` — frame and theme rules

## Architecture Documentation

- Every in-scope screen follows the same state pattern: `_loading`, nullable view, `_error`,
  `_load()` in `initState`, a Reload `IconButton` in the `AppBar` disabled while loading, and an
  error column with `ErrorText` + "Try again" (cast, NPC state, journal). Snapshot restore uses a
  `FutureBuilder` instead; resume uses `_loading`/`_offline`/`_working`.
- Navigation is plain `Navigator.push(MaterialPageRoute)`; none of the pages returns a result.
  The play screen awaits the cast page and reloads after.
- Results of actions show as snack bars through `context.showMessage`, except snapshot restore,
  which uses its persistent `bottomSheet`.
- Converted screens on main (crash reports, campaign settings, OpenRouter settings) return
  `OpenBook` for every state, so the `OpenBook` `State` survives loading → loaded.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md:264,278-279` —
  inventory listing snapshot restore's `bottomSheet` as the only sheet in the app's screens.
- `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md:589-593` (decision 5) —
  bottom sheet/footer slots deferred to #340; `:621-625` (decision 12) — builder constructor
  deferred to #340 for the journal; `:602-605` (decision 7) — raise test view heights when needed.
- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md` — first batch;
  same format.
- `thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md:470-535` — decisions
  1-11 (dialogs stay dialogs, form buttons in page, page split, field theme, loading inside the
  book, test strategy).

## Related Research

- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`

## Open Questions

1. **Snapshot restore's message.** Add a `bottomSheet`/footer slot to `OpenBook` (as #335
   decision 5 foresaw), or show the result inside the page (for example as text under the
   heading) or as a snack bar? Tests find it by text only.
2. **Lazy builder.** Journal is eager today; snapshots and campaigns use `ListView.builder`.
   Is an `OpenBook` builder constructor wanted in this batch, or are eager page children
   accepted for unbounded journals, snapshot lists and campaign lists?
3. **Two-page spread per screen.** None of the five has a details pane today. Which split
   does the owner want: e.g. resume = campaign list left, selected campaign's actions/details
   right (adds a selection step; rows would keep their buttons?); snapshots = list left,
   selected bookmark's confirmation right; journal = flow across both pages by scene, or
   entries left and an entry's details right; NPC state = player-known sections left,
   director sections right; cast = intro left, members right?
4. **Snapshots "as bookmarks".** What visual is meant (ribbon/bookmark styling of each row,
   or just the book frame)? Does the human-readable timestamp format change
   (`DateTime.toLocal().toString()` today)?
5. **Journal "diary-style".** Beyond the frame, does the diary look change entry styling
   (`ListTile` with leading sequence number)? `journal_test.dart` reads `ListTile` fields
   directly, so replacing `ListTile` would rewrite those assertions.
6. **Director switch placement.** Keep `DirectorModeSwitch` in page content (first page), or
   move it near the actions? Director content on a separate (right) page vs inline per entry?
7. **Resume's export/import progress.** `AppBar.bottom` has no counterpart in `OpenBook`;
   where should the `LinearProgressIndicator` go?
8. **Interaction with #349.** The Places pages are being built in another worktree; do any of
   them open from or sit beside these screens (for example from the play screen next to NPC
   state), which might affect shared helpers?
