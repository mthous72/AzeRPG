---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#340 (part: in-campaign views batch)
branch: feat/issue-340-campaign-views-into-book
base_commit: 3fa3e09
research: thoughts/shared/research/2026-12-10-issue-340-campaign-views-into-book-research.md
status: ready
---

# #340 batch: in-campaign views into the open book — Implementation Plan

## Overview

Move the five in-campaign views (Campaign NPCs, NPC state, Journal, Snapshot restore,
Resume campaign) from stock `Scaffold` + `AppBar` into the `OpenBook` frame from #335. Each
uses the two-page spread on wide screens and one page on phones. Director-mode content keeps
its green, eye-off, "Director only:" marking. Every app-bar action, tooltip, progress
indicator and message gets a new home. The journal reads as a diary (chapter headings by
scene, numbered entries), and snapshots read as bookmarks (a ribbon bookmark per turn and
a readable date).

To give snapshot restore's result message and resume's export/import progress a home,
`OpenBook` gains one optional, backwards-compatible `footer` slot: a strip pinned at the
bottom of the last page. #335 decision 5 deferred this slot to #340. No lazy builder is added.

Existing widget tests are updated, not removed. New tests cover the spread, a phone at text
scale 2 under the storybook theme, loading, back and the footer.

This PR references #340 ("Part of #340") and does not close it. It completes these #340
checklist items:
- Campaign NPCs
- NPC state
- Journal (diary-style)
- Snapshot restore (snapshots as bookmarks)
- Resume campaign

All paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Current State Analysis

- All five screens are pushed `MaterialPageRoute`s built as `Scaffold` + `AppBar(title,
  actions)` + one body scroll view. None has a `PopScope`, FAB, `leading`, `TabBar` or text
  field.
  - `CampaignCastPage` (`lib/screens/campaign_cast_page.dart:147-224`): Reload action
    (`Reload NPCs`); loading spinner; error `ErrorText` (`cast-error`) + "Try again"; one
    `ListView`: intro, `cast-empty` or `ListTile` per member (`cast-member-<id>`, trailing
    `Edit <name>` / `Remove <name>`), "Add an NPC" (`cast-add`), "at most 6" note. At most
    `maxCampaignNpcs = 6` members.
  - `NpcStatePage` (`lib/screens/npc_state_page.dart:79-207`): Reload action (`Reload NPC
    state`); loading/error (`npc-error`); one `ListView`: name (`npc-name`), intro line,
    `DirectorModeSwitch`, `npc-empty`, six player sections, then four director sections of
    `DirectorOnly` rows (`npc-private-notes`, `npc-director-relationships`,
    `npc-director-memories`, `npc-director-facts`).
  - `JournalPage` (`lib/screens/journal_page.dart:86-187`): Reload action (`Reload journal`);
    loading/error (`journal-error`); empty: switch + `journal-empty`; otherwise intro, switch,
    then per turn an optional scene heading (`journal-scene-<turnId>`, `titleMedium`), a
    `ListTile` (`journal-entry-<turnId>`, leading sequence, title, subtitle lines), and optional
    `DirectorOnly` notes (`journal-director-<turnId>`). Built eagerly (`ListView(children:)`).
    `JournalPage.eventLabel` (`:24-31`) is public static and used by
    `test/relationship_status_test.dart:222` and by the unmerged #349 work.
  - `SnapshotRestorePage` (`lib/screens/snapshot_restore_page.dart:78-131`): no actions;
    `FutureBuilder` over `listSnapshots`; spinner / centred error text / empty text /
    `ListView.builder` of `Card(ListTile('Turn N', createdAt.toLocal().toString(),
    FilledButton('Restore')))`; confirmation `AlertDialog` (`:31-51`); result `_message` in
    `Scaffold.bottomSheet` (`:120-130`), the only bottom sheet in the app's screens.
  - `ResumeCampaignPage` (`lib/screens/resume_campaign_page.dart:255-355`): actions `Import
    campaigns`, `Export all campaigns` (only with a porter), `Refresh campaigns`, all disabled
    unless idle; `AppBar.bottom` `LinearProgressIndicator(semanticsLabel: 'Exporting or
    importing')` while `_working`; offline line; empty text; `ListView.builder` of rows with up
    to four trailing icon buttons and `onTap` → play screen. `ImportConflictDialog`
    (`:358-445`) is an `AlertDialog`.
- `OpenBook` (`lib/theme/open_book.dart:169-192`) has `OpenBook.pages(title, left, right,
  actions)` and `OpenBook.flow(title, children, splitAt, actions)`. Its own `Scaffold`
  (`:283-285`) has only `backgroundColor` and `body`: no bottom sheet, footer, progress strip
  or lazy builder. Each page (`_Page`, `:500-532`) is a `ListView(children:)` with its own
  controller, keyed `open-book-page-0/1`, placed with `Positioned.fromRect` below the 48 px
  chrome strip (`:325-338`). Actions sit in the last page's chrome strip (`:339-353`).
- Worked examples on main: `CrashReportsPage` (`lib/screens/crash_reports_page.dart:61-109`,
  `actions:` + spinner inside the book), `CampaignSettingsPage`
  (`lib/screens/campaign_settings_page.dart:136-235`).
- Director marking (`lib/screens/widgets/director_mode.dart:5-75`) uses theme roles only
  (`tertiary`, `bodyMedium`, `titleSmall`, `bodySmall`); `tertiary` on every surface and on the
  tinted candlelight page is already in the contrast test (`test/storybook_theme_test.dart:37-44`,
  `:137-150`). The snapshot sheet's `onSurface`/`onSurfaceVariant` on `secondaryContainer` is
  too (`:108-120`), and so is `onSecondaryContainer` on `secondaryContainer` (`:78-83`).
- Tests pump a bare `MaterialApp(home: ...)`, at 900×2400 (NPC state, journal, director mode)
  or 800×600 (others): both are spreads. None finds an `AppBar`, a `ListView`, a
  `BottomSheet` or a position. What depends on the frame: action tooltips, `tester.pageBack()`
  (`test/npc_state_page_test.dart:363`), single-instance counts (`DirectorOnly` ×5 and "These
  are spoilers" once in `test/director_mode_test.dart:220-244`; `ListTile` order and single
  tile in `test/journal_test.dart:506-514,576,596`), `find.widgetWithText(FilledButton,
  'Restore').first/.last` (`test/snapshot_restore_page_test.dart:50-96`), exact
  `find.text('Import')` (`test/campaign_portability_page_test.dart`), and
  `find.textContaining('Offline')` finding nothing (`test/resume_campaign_page_test.dart:59`).
- Gate: `pwsh tools/check.ps1` (repo root) runs `flutter pub get`, `dart format
  --set-exit-if-changed`, `flutter analyze`, `flutter test --reporter failures-only` in
  `client/` (`tools/check.ps1:146-152`). GitHub Actions is disabled; this is the only gate.

## Desired End State

- The five screens build `OpenBook.pages` in every state (loading, error, empty, loaded); no
  `Scaffold`, no `AppBar`. Their titles ("Campaign NPCs", "NPC state", "Journal", "Restore
  snapshot", "Resume campaign") are the page headings.
- Every former `AppBar` action is in `actions:` with the same icon, tooltip and enabled rule.
  Resume's progress and snapshot restore's message are in the new `footer:`.
- Spreads (single page: `right` follows `left`):

  | Screen | Left page | Right page |
  |--------|-----------|------------|
  | Campaign NPCs | intro (primary NPC) | members or empty text, "Add an NPC", full note |
  | NPC state | name, intro line, empty text, Goals … World facts | director switch, director sections |
  | Journal | intro, director switch, first half of the entries | second half of the entries |
  | Snapshot restore | bookmark intro | bookmarks (or spinner / error / empty text) |
  | Resume campaign | intro, offline line | campaign rows (or empty text) |

  Loading spinners and error text + "Try again" show inside the book with the heading visible.
- `OpenBook.pages` and `OpenBook.flow` take an optional `footer`. With no footer, layout and
  behaviour are exactly today's; Crash reports, Campaign settings and OpenRouter settings are
  untouched.
- The journal's scene headings are chapter headings in the book face (`titleLarge`); entries
  stay numbered `ListTile`s with unchanged wording. `JournalPage.eventLabel` is unchanged.
- Each snapshot row is a `Card` with a ribbon bookmark icon in `colorScheme.primary`, "Turn
  N", and a readable local date and time ("Monday, December 7, 2026 · 7:00 AM").
- Gaps in the five files use `StorybookSpacing` where a token equals the literal; no colour
  literals or font names.
- `pwsh tools/check.ps1` passes; no existing test removed.

### Key Discoveries:
- Children of `left` precede children of `right` in the tree, so tree-order finders
  (`widgetList<ListTile>`, `.first/.last`) keep working across a spread.
- Swapping a page's `Positioned` child between `_Page` and a wrapper would recreate the page's
  `Scrollable` and lose its offset. The footer must not change the tree shape when it appears:
  wrap every page in the same `Column(Expanded(_Page), ...)` and add the footer as a trailing
  child (`open_book.dart:325-338`).
- `DefaultMaterialLocalizations.formatFullDate` and `formatTimeOfDay` give a readable date
  without adding `intl` (not in `pubspec.yaml`).
- No contrast pair is new: `primary` on surfaces and `onSecondaryContainer` on
  `secondaryContainer` are already tested.
- The 900×2400 tests lay out both pages fully. At 800×600 a page's text area is about 450 px
  tall, enough for the cast and resume test lists.

## What We're NOT Doing

- Not moving any other #340 screen (campaign creation, character setup and card editor,
  outline review, turn events, startup error), credits, or snack bars/banners
  (`widgets/messages.dart`).
- Not touching the play screen (#339), transitions (#338), the main menu, or the Places pages
  and `journal_entry_page.dart` of #349.
- Not adding an `OpenBook` lazy/builder constructor, FAB, bottom bar or bottom-sheet slot
  besides `footer`.
- Not changing `OpenBook.pages`/`.flow` existing parameters or their callers.
- Not turning a dialog into a page: Add an NPC, Remove, Restore snapshot?, and
  `ImportConflictDialog` stay slips styled by `dialogTheme`.
- Not adding a selection step or details pane to resume or snapshots; rows keep their buttons
  and `onTap`.
- Not changing journal entry wording, `JournalPage.eventLabel`, `DirectorModeSwitch`,
  `DirectorOnly`, services, routes or openers in `conversation_page.dart` / `main.dart`.
- Not adding a "Try again" to snapshot restore's load error, list tile/card/switch themes, or
  a `PopScope`.
- Not commenting on, labelling or closing #340.

## Implementation Approach

Five phases, each passing `check.ps1` on its own: (1) the `footer` slot in `OpenBook` with its
tests, before any screen uses it; (2) the two play-screen views without footers (Campaign NPCs,
NPC state); (3) the journal; (4) snapshot restore, the first footer user; (5) resume campaign,
docs and the final gate.

Shared rules for every screen:
- `build` returns `OpenBook.pages(title: ..., actions: [...], left: ..., right: ..., footer: ...)`
  in every state, so the book's `State` (scroll controllers, Esc handler) survives
  loading → loaded.
- Loading: `const Center(child: CircularProgressIndicator())` on the page where the content
  will be. Error: the existing `ErrorText` (same key) + `SizedBox(height:
  StorybookSpacing.medium)` + "Try again" `FilledButton`, in a `Column(mainAxisSize: min)` on
  the left page (the outer `Center`/`Padding(24)` go; the page margin replaces them).
- Actions: the existing `IconButton`s, unchanged, moved into `actions:`.
- Gaps: 8/12/16/24 → `StorybookSpacing.small/medium/page/large`; 2 and 4 stay.
- Imports: `../theme/open_book.dart`, `../theme/storybook_theme.dart`.

---

## Phase 1: A footer slot in `OpenBook`

### Overview
Add an optional strip pinned at the bottom of the last page, for a status message or a
progress bar, without changing any existing layout.

### Changes Required:

#### 1. Frame
**File**: `lib/theme/open_book.dart`
**Changes**:
- Constructors: add `this.footer` to `OpenBook.pages` and `Widget? footer` to `OpenBook.flow`
  (forwarded). Existing parameters and defaults unchanged.

```dart
  /// A strip pinned at the bottom of the last page, under its scrolling
  /// content: a status message or a progress bar. It does not scroll. Null
  /// for none.
  final Widget? footer;
```

- `build`: give every page the same shape so the footer can come and go without recreating
  the page's scroll view:

```dart
              for (final (index, page) in geometry.pages.indexed)
                Positioned.fromRect(
                  rect: _belowChrome(page, hasChrome),
                  child: Semantics(
                    container: true,
                    sortKey: OrdinalSortKey(index + 1.0),
                    // The same shape with or without a footer, so the page
                    // keeps its scroll position when one appears.
                    child: Column(children: [
                      Expanded(
                        child: _Page(
                          key: Key('open-book-page-$index'),
                          controller: _controllers[index],
                          hasChrome: hasChrome,
                          children: contents[index],
                        ),
                      ),
                      if (index == geometry.pages.length - 1 &&
                          widget.footer != null)
                        _Footer(
                          key: const Key('open-book-footer'),
                          maxHeight: _belowChrome(page, hasChrome).height / 3,
                          child: widget.footer!,
                        ),
                    ]),
                  ),
                ),
```

- New private widget:

```dart
/// The footer strip: page margins at the sides and bottom, at most a third
/// of the page tall, scrolling on its own if its content is taller (large
/// text).
class _Footer extends StatelessWidget {
  const _Footer({required this.maxHeight, required this.child, super.key});

  final double maxHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(StorybookSpacing.page,
            StorybookSpacing.small, StorybookSpacing.page, StorybookSpacing.page),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(primary: false, child: child),
        ),
      );
}
```

The footer is read after its page's content (it is inside the last page's semantics
container). `BookGeometry` does not change.

#### 2. Tests
**File**: `test/open_book_test.dart` — add a `footer` group (change no existing case):
- **spread** 1280×720: `OpenBook.pages(left: ..., right: ..., footer: Text('Status'))`; the
  footer (`Key('open-book-footer')`) lies within `geometryAt(size, hasChrome:
  false).pages[1]` horizontally, its top is at or below the bottom of `open-book-page-1`, and
  "Status" is not a descendant of either page key.
- **phone** 412×915: the footer sits under `open-book-page-0`.
- **pinned**: with `_paragraphs(60)` on the last page, `tester.getRect(find.text('Status'))`
  is the same before and after `drag(find.byKey(_page1), Offset(0, -400))`.
- **keeps scroll**: a `StatefulWidget` host toggles the footer; scroll page 1 down, add the
  footer, pump: the page's `ScrollPosition.pixels` is unchanged (find the `Scrollable` under
  `_page1`).
- **none**: without `footer`, `find.byKey(Key('open-book-footer'))` finds nothing and
  `open-book-page-1`'s rect is unchanged from today (bottom equals
  `geometry.pages[1].bottom`).
- **flow**: `OpenBook.flow(children: ..., footer: ...)` shows the footer.
- **large text**: 360×640, `storybookTheme()`, text scale 2, a footer of `_paragraphs(10)`:
  no exception; the footer's height is at most a third of the page area; the footer scrolls.

#### 3. Docs
**File**: `docs/design/storybook-theme.md`, "Open-book frame": add "Use `footer:` for a
status message or progress bar that must stay visible: it is pinned at the bottom of the last
page, at most a third of the page tall. Results of actions are otherwise snack bars."

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/open_book_test.dart test/crash_reports_test.dart test/campaign_settings_page_test.dart test/openrouter_settings_page_test.dart` passes (existing callers unchanged)
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` fails with "pumpAndSettle
      timed out", rerun it alone (`cd client; flutter test test/local_cache_test.dart`) and then
      rerun the gate; it is a known flake unrelated to this change.

#### Manual Verification:
- [ ] Windows, `cd client; flutter run -d windows`: Crash reports, Campaign settings and
      OpenRouter settings look exactly as before (no footer, no gap at the bottom).

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual check before Phase 2.

---

## Phase 2: Campaign NPCs and NPC state

### Overview
Move the two views opened from the play screen. Neither needs the footer.

### Changes Required:

#### 1. Campaign NPCs
**File**: `lib/screens/campaign_cast_page.dart`
**Changes**: `build` returns `OpenBook.pages(title: 'Campaign NPCs', actions: [Reload NPCs
IconButton, unchanged], ...)`:
- loading: `left: [spinner]`; error: `left: [ErrorText(key: cast-error), gap, Try again]`.
- loaded (`_cast` returns `(left, right)` lists, or two methods):
  - `left`: the intro `Text`, unchanged.
  - `right`: `cast-empty` text or the member `ListTile`s (keys, subtitle, trailing Edit/Remove
    unchanged), `SizedBox(height: StorybookSpacing.medium)`, the `Align` + "Add an NPC"
    (`cast-add`), the full note (`Padding(top: StorybookSpacing.small)`).
  - End `left` with `SizedBox(height: StorybookSpacing.medium)` so a single page keeps
    today's gap and order exactly.
- Dialogs, `CharacterSetupPage` pushes, snack bars unchanged.

#### 2. NPC state
**File**: `lib/screens/npc_state_page.dart`
**Changes**: `build` returns `OpenBook.pages(title: 'NPC state', actions: [Reload NPC state,
unchanged], ...)`; loading/error as above (`npc-error`). Loaded:
- `left`: name (`npc-name`, `headlineSmall`), gap 4, intro line, `npc-empty` text when empty,
  then Goals, Knowledge, Emotions, Relationships, Memories, World facts (`_texts`/`_scores`
  unchanged).
- `right`: `DirectorModeSwitch` (unchanged text and callback), then Private notes, Hidden
  relationships, Hidden memories, Hidden world facts (`_directorTexts` unchanged).
- The first `_section` on the right page starts with `SizedBox(height: StorybookSpacing.page)`
  as today; end `left` with `SizedBox(height: StorybookSpacing.page)` so the switch is set off
  from the sections above it on one page.
- `_section` gaps → tokens (16 → `page`; 4 stays).

On one page the switch now follows the player's sections instead of the intro line (see
Decision 4).

#### 3. Tests
**File**: `test/campaign_cast_test.dart` — existing four tests unedited. Add a `book` group:
- **spread** 1280×800: intro under `open-book-page-0`; `cast-member-cora` and `cast-add`
  under `open-book-page-1`; `find.byType(AppBar)` nothing; `find.text('Campaign NPCs')` one;
  tooltip `Reload NPCs` taps reload (the fake's load count goes up).
- **phone** 412×915, `storybookTheme()`, text scale 2, a full cast of 6: `takeException()`
  null; `scrollUntilVisible` reaches the "at most 6" note on page 0; `Remove <name>` tooltip
  still tappable after scrolling.
- **loading**: a cast service whose `load` waits on a `Completer`: heading and spinner inside
  the `OpenBook`; complete → members show.
- **back**: pushed from a home route; `tester.pageBack()` returns home.

**File**: `test/npc_state_page_test.dart` — existing tests unedited (including the
`pageBack` at `:363`). Add a `book` group:
- **spread** 1280×800, director mode on: `npc-goals` under page 0; `director-mode` switch and
  `npc-private-notes` under page 1; no `AppBar`.
- **phone** 412×915, `storybookTheme()`, text scale 2, director on: no exception;
  `scrollUntilVisible` reaches `npc-director-facts`; the relationship `LinearProgressIndicator`
  rows lay out.
- **loading**: spinner + heading inside the book.

**File**: `test/director_mode_test.dart` — no edits expected (counts stay: one switch, one
"These are spoilers", five `DirectorOnly`). Add one **candlelight** case: NPC state under
`candlelightTheme()` with director on: each `DirectorOnly`'s `Text` colour is
`candlelightColors.tertiary` (the marking survives the book and the night theme).

If a `findsOneWidget`/tap fails only because a widget sits on the unbuilt part of a page,
raise that test's view height (#335 decision 7); do not delete the assertion.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/campaign_cast_test.dart test/npc_state_page_test.dart test/director_mode_test.dart test/relationship_status_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/screens/campaign_cast_page.dart client/lib/screens/npc_state_page.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart` as in Phase 1)

#### Manual Verification:
- [ ] Windows: play screen → Campaign NPCs: intro left, members and "Add an NPC" right; Add
      (saved and new), Edit and Remove work and the list reloads; returning reloads the play
      screen; ribbon and Esc go back.
- [ ] Play screen → NPC state: player sections left; the director switch heads the right page;
      turning it on shows the green "Director only:" rows on the right page, by day and in dark
      mode; Reload works.
- [ ] Resize below 720 px: one page; the cast order is as before; NPC state shows the switch
      after the player sections.

**Implementation Note**: pause for the human to confirm the manual checks before Phase 3.

---

## Phase 3: The journal as a diary

### Overview
Move the journal into the book, split across the spread at entry boundaries, with scene
headings as chapter headings.

### Changes Required:

#### 1. Page
**File**: `lib/screens/journal_page.dart`
**Changes**:
- `build` returns `OpenBook.pages(title: 'Journal', actions: [Reload journal, unchanged],
  ...)`; loading/error as the shared rules (`journal-error`).
- Empty: `left: [directorSwitch, Padding(all: StorybookSpacing.large, child: journal-empty
  text)]`.
- Loaded: build `groups`, one `List<Widget>` per item: the optional scene heading, the entry
  `ListTile`, and the optional `journal-director-<turnId>` column, exactly as today's loop
  builds them (same keys, same subtitle lines and order, same `JournalPage.eventLabel` call).
  Split at `k = (groups.length + 1) ~/ 2`:

```dart
    return (
      left: [
        Text(/* intro, unchanged */, style: theme.textTheme.bodySmall),
        const SizedBox(height: StorybookSpacing.small),
        directorSwitch,
        for (final group in groups.take(k)) ...group,
      ],
      right: [for (final group in groups.skip(k)) ...group],
    );
```

  A scene heading always stays with its entry; on one page the order is exactly today's.
- Diary look: the scene heading `Text` uses `theme.textTheme.titleLarge` (the book face)
  instead of `titleMedium`, with `Padding(top: StorybookSpacing.large, bottom:
  StorybookSpacing.small)`; the `Semantics(header: true)` and key stay. Entries keep
  `ListTile` with `contentPadding: EdgeInsets.zero`, leading sequence in `titleMedium`.
- `JournalPage.eventLabel`: unchanged (public, static, same signature and output).

#### 2. Tests
**File**: `test/journal_test.dart` — existing `screen` and `ways in` tests unedited. Add a
`book` group:
- **spread** 1280×800 with four turns: the first two `journal-entry-*` under page 0, the last
  two under page 1; each `journal-scene-*` heading is under the same page as its entry; no
  `AppBar`; `Reload journal` tooltip found once.
- **diary**: a scene heading's `Text.style?.fontFamily` equals the theme's `titleLarge`
  family under `storybookTheme()` (IM Fell English).
- **phone** 412×915, `storybookTheme()`, text scale 2, three turns with director on: no
  exception; `scrollUntilVisible` reaches the last `journal-director-*`; the `DirectorOnly`
  text colour is `storybookColors.tertiary`.
- **loading**: spinner + heading inside the book.
- **back**: from a home route, `pageBack` returns.

`test/relationship_status_test.dart:222` (static `eventLabel`) must pass unedited.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/journal_test.dart test/relationship_status_test.dart test/director_mode_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/screens/journal_page.dart` prints nothing
- [x] `git diff main -- client/lib/screens/journal_page.dart` shows the `eventLabel` method
      unchanged
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart`)

#### Manual Verification:
- [ ] Windows: play screen → Journal and Resume → Journal of <campaign>: entries read oldest
      first from the left page onto the right; scene headings look like chapter headings; a
      heading never sits at the foot of the left page with its entry on the right; director
      mode adds green notes under entries; Reload works.
- [ ] Phone width and largest font: one page, readable, no overflow stripes.

**Implementation Note**: pause for the human to confirm the manual checks before Phase 4.

---

## Phase 4: Snapshot restore as bookmarks

### Overview
Move snapshot restore into the book, style each snapshot as a bookmark, and show the result
message in the footer.

### Changes Required:

#### 1. Page
**File**: `lib/screens/snapshot_restore_page.dart`
**Changes**:
- `build` returns a `FutureBuilder` whose builder always returns `OpenBook.pages(title:
  'Restore snapshot', left: [intro], right: <state>, footer: <message>)`. No actions (there
  were none).
- `left`: one new line, `bodyMedium`: "Every turn leaves a bookmark. Restoring one puts the
  campaign back as it was at that turn; the bookmarks after it are removed." End `left` with
  `SizedBox(height: StorybookSpacing.medium)`.
- `right`: waiting → spinner; error → the same `describeFailure('Unable to load snapshots',
  ...)` text; empty → "No snapshots have been created yet."; otherwise one `Card` per snapshot:

```dart
      Card(
        child: ListTile(
          leading: Icon(Icons.bookmark, color: colors.primary),
          title: Text('Turn ${item.sequence}'),
          subtitle: Text(_when(context, item.createdAt)),
          trailing: FilledButton(
            onPressed: _isRestoring ? null : () => _restore(item),
            child: const Text('Restore'),
          ),
        ),
      ),
```

```dart
  /// [time] in the reader's own words: "Monday, December 7, 2026 · 7:00 AM".
  static String _when(BuildContext context, DateTime time) {
    final local = time.toLocal();
    final words = MaterialLocalizations.of(context);
    final clock = words.formatTimeOfDay(TimeOfDay.fromDateTime(local),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
    return '${words.formatFullDate(local)} · $clock';
  }
```

- `footer`: null without a message; otherwise

```dart
      Semantics(
        liveRegion: true,
        child: Material(
          color: colors.secondaryContainer,
          borderRadius: const BorderRadius.all(StorybookRadii.small),
          child: Padding(
            padding: const EdgeInsets.all(StorybookSpacing.medium),
            child: Text(_message!,
                style: TextStyle(color: colors.onSecondaryContainer)),
          ),
        ),
      )
```

  Same text and persistence as the old bottom sheet (until the next restore).
- `_restore`, the confirmation dialog and the reload after restore are unchanged.

#### 2. Tests
**File**: `test/snapshot_restore_page_test.dart` — existing three tests unedited (the intro
adds no `FilledButton`, so `.first/.last` hold). Add a `book` group:
- **spread** 800×600: the intro under page 0; "Turn 3" and its `Restore` under page 1; no
  `AppBar`; a bookmark `Icon(Icons.bookmark)` per row.
- **date**: the subtitle equals `'${DefaultMaterialLocalizations().formatFullDate(t)} ·
  ${...formatTimeOfDay(TimeOfDay.fromDateTime(t))}'` for `t = createdAt.toLocal()`, and
  `find.textContaining('.000')` finds nothing.
- **footer**: after a restore, "Restored to turn 3." is a descendant of
  `Key('open-book-footer')` and not of either page; before a restore the footer is absent.
- **phone** 412×915, `storybookTheme()`, text scale 2, 20 snapshots: no exception;
  `scrollUntilVisible` reaches "Turn 1"; restore it: the message shows in the footer and the
  page does not throw.
- **back**: from a home route, `pageBack` returns.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/snapshot_restore_page_test.dart test/resume_campaign_page_test.dart test/outline_review_page_test.dart test/storybook_theme_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(\|bottomSheet" -- client/lib/screens/snapshot_restore_page.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart`)

#### Manual Verification:
- [ ] Windows: Resume → Restore snapshot: intro left, bookmarks right with oxblood ribbon
      icons and readable dates; Restore asks first; after restoring, the message stays at the
      bottom of the right page while the list scrolls, and later bookmarks are gone; dark mode
      readable.
- [ ] Phone width, largest font: one page; the message stays visible at the bottom; a
      screen reader announces it.

**Implementation Note**: pause for the human to confirm the manual checks before Phase 5.

---

## Phase 5: Resume campaign; docs and final gate

### Overview
Move the campaign list into the book, its three actions into the strip, its progress bar into
the footer; finish the docs.

### Changes Required:

#### 1. Page
**File**: `lib/screens/resume_campaign_page.dart`
**Changes**: `build` returns `OpenBook.pages`:
- `title: 'Resume campaign'`; `actions:` the three `IconButton`s exactly as today (Import /
  Export all only with a porter; all disabled unless idle; Export all also needs a campaign).
- `footer: _working ? const LinearProgressIndicator(semanticsLabel: 'Exporting or
  importing') : null`.
- loading: `left: [spinner]`.
- loaded:
  - `left`: one new line, `bodyMedium`: "Choose a campaign to continue where you left off."
    (no "Offline", no bare "Import"); the offline line, unchanged, when `_offline`; end with
    `SizedBox(height: StorybookSpacing.medium)`.
  - `right`: the empty text (same two variants) or `for (final c in _campaigns) _tile(c,
    idle)`. `_tile` is unchanged: title, up to four trailing buttons (`Export <title>`,
    `Outline of <title>`, `Journal of <title>`, `Restore snapshot`), `onTap` → play screen.
- `ImportConflictDialog`, file pick/save, snack bars and `CampaignListCache` unchanged;
  `SizedBox` gaps in the dialog → tokens (16/8; 4 stays).

#### 2. Tests
**Files**: `test/resume_campaign_page_test.dart`, `test/campaign_portability_page_test.dart`,
`test/outline_review_page_test.dart`, `test/local_cache_test.dart`,
`test/journal_test.dart` (`ways in`) — no edits expected. Add a `book` group to
`test/resume_campaign_page_test.dart`:
- **spread** 1280×800: the intro and offline line under page 0; the "Saved campaign" row
  under page 1; no `AppBar`; tooltips `Refresh campaigns` (and with a porter `Import
  campaigns`, `Export all campaigns`) found once each.
- **progress**: with a porter whose `export` waits on a `Completer`, tap `Export all
  campaigns`: a `LinearProgressIndicator` is a descendant of `Key('open-book-footer')`, the
  three actions are disabled; complete → footer gone, snack bar shows. (Fakes: reuse
  `campaign_portability_page_test.dart`'s porter setup or add a small one.)
- **phone** 412×915, `storybookTheme()`, text scale 2, porter + outlines + journal (all four
  row buttons), 8 campaigns with long titles: no exception; `scrollUntilVisible` reaches the
  last row; its `Restore snapshot` button is tappable.
- **back**: from a home route, `pageBack` returns.

`integration_test/first_launch_test.dart` and `relaunch_test.dart` tap the main menu's
"Resume campaign" and find a title on the list; they need no edit (run under `check.ps1
-Release`).

#### 3. Docs
**File**: `docs/design/storybook-theme.md`, "Open-book frame": the list of screens using the
book becomes Crash reports, Campaign settings, OpenRouter settings, Campaign NPCs, NPC state,
Journal, Restore snapshot and Resume campaign. Add: "Director-only content keeps
`DirectorOnly`/`DirectorModeSwitch` from `screens/widgets/director_mode.dart`; on a spread,
put it where the screen's plan says, never restyled per screen."

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/resume_campaign_page_test.dart test/campaign_portability_page_test.dart test/outline_review_page_test.dart test/journal_test.dart test/local_cache_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/screens/campaign_cast_page.dart client/lib/screens/npc_state_page.dart client/lib/screens/journal_page.dart client/lib/screens/snapshot_restore_page.dart client/lib/screens/resume_campaign_page.dart` prints nothing
- [x] `git grep -nE "Color\(0x|fontFamily" -- client/lib/screens/campaign_cast_page.dart client/lib/screens/npc_state_page.dart client/lib/screens/journal_page.dart client/lib/screens/snapshot_restore_page.dart client/lib/screens/resume_campaign_page.dart` prints nothing
- [x] `git diff --stat main -- client/test` shows edits only to test files named in this plan,
      and `git diff main -- client/test | grep -c "^-.*testWidgets("` is 0 (no test removed)
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` times out, rerun it alone
      and then the gate.
- [ ] Optional, on Windows before the PR: `pwsh tools/check.ps1 -Release` (builds and runs the
      integration tests).

#### Manual Verification:
- [ ] Windows: main menu → Resume campaign: intro left, campaigns right; tapping a row plays it;
      Export (row and all), Import (with and without conflicts), Refresh, Outline, Journal and
      Restore snapshot all work; the progress bar shows at the bottom of the right page while
      exporting/importing and the actions are disabled; snack bars show; offline line shows
      when the list comes from the cache.
- [ ] Android phone at the largest font: all five screens are one page, readable, no overflow
      stripes; system back goes back.

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual checks before opening the pull request. PR body: "Part of #340" (not "Closes"),
listing the five checklist items above.

---

## Testing Strategy

### Unit / frame tests:
- `OpenBook` footer: placement in spread and single page, pinned while scrolling, scroll
  offset kept when it appears, absent by default with unchanged page rects, forwarded by
  `flow`, capped and scrollable at text scale 2.

### Widget tests (per screen, `book` group):
- Spread placement (descendant of `open-book-page-0/1`), no `AppBar`, title once, action
  tooltips.
- Phone 412×915 under `storybookTheme()` at text scale 2: `takeException()` null and the last
  item reachable with `scrollUntilVisible` on page 0. Expect at least one existing overflow
  to surface here (the first batch found one); fix it in this PR (Decision 10).
- Loading inside the book; `pageBack`.
- Director marking: `tertiary` colour by day (journal) and by night (NPC state); counts
  unchanged.
- Snapshot date format and footer message; resume progress in the footer.

### Manual Testing Steps:
1. Windows by day and in dark mode: each screen across the 720 px breakpoint.
2. Android phone, largest font: each screen, system back.
3. Director mode on/off in NPC state and the journal: hidden text never shows while off.

Note: on Windows `flutter test --name "two words"` runs nothing; use one-word group names
(`book`, `footer`, `diary`, `candlelight`).

## Performance Considerations

`OpenBook` pages are `ListView(children:)`: every child widget is constructed but only visible
ones are built and laid out. The journal was already eager. Snapshots and campaigns move from
`ListView.builder` to eager construction: one `Card`/`ListTile` object per turn or campaign,
cheap at hundreds of items (Decision 2). The footer adds one `Column` per page.

## Migration Notes

None. No stored data, routes or service APIs change. `OpenBook`'s new parameter is optional.

## Decisions Made Autonomously

Each entry: the choice. Why. Revisit.

1. **A `footer` slot in `OpenBook` (research Q1, Q7).** Add one optional `footer:` to
   `OpenBook.pages`/`.flow`, pinned at the bottom of the last page (at most a third of it,
   scrolls if taller). Snapshot restore's result message and resume's export/import progress
   bar go there. Why: both must stay visible while the list scrolls; #335 decision 5 deferred
   this slot to #340; one slot serves both; existing callers unchanged. Revisit: if character
   setup's bottom bar (later #340 batch) needs more than a pinned strip.
2. **No lazy builder (Q2).** Journal, snapshots and campaign lists are eager page children.
   Why: the journal was already eager; `ListView(children:)` still builds and lays out only
   what is visible; a builder would need per-page item ranges and splitting rules for little
   gain. Revisit: if a campaign with ~1,000+ turns opens slowly, add `OpenBook.builder`.
3. **Spread per screen (Q3).** Cast: intro left, members + Add right. NPC state: player
   sections left, director page right. Journal: entries flow from left to right, split at the
   middle entry. Snapshots: intro left, bookmarks right. Resume: intro + offline line left,
   campaigns right. Rows keep their buttons and `onTap`; no selection step or details pane.
   Why: none of these screens has a details view today; a selection step would add taps and
   change behaviour; on one page the order stays as it is today, except NPC state (Decision 4)
   and the two new intro lines (Decision 7). Revisit:
   if the left pages look empty, give resume a selected-campaign details page.
4. **Director content and its switch (Q6).** NPC state: the `DirectorModeSwitch` heads the
   right page, above the four director sections, so spoilers have their own page; on a phone
   it follows the player sections. Journal: the switch stays above the entries and notes stay
   inline under each entry. `DirectorOnly`/`DirectorModeSwitch` are unchanged and keep the
   green eye-off "Director only:" marking. Why: shows clearly what is spoiler, keeps test counts
   (one switch, five `DirectorOnly`), and journal notes only make sense beside their entry.
   Revisit: if phone players can't find the NPC state switch, move it back under the intro.
5. **Diary-style journal (Q5).** Scene headings become chapter headings in the book face
   (`titleLarge`, more space above). Entries stay numbered `ListTile`s with unchanged wording.
   A heading never splits from its entry across the spread. Why: diary look through the theme
   and layout without rewriting the tests that read `ListTile` fields. Revisit: when #363 art
   polish wants drop caps or ruled lines.
6. **Snapshots as bookmarks (Q4).** Each row keeps its `Card` and gets a ribbon bookmark
   icon in `primary` (the colour of the back ribbon). The date becomes readable ("Monday,
   December 7, 2026 · 7:00 AM", from `MaterialLocalizations`, no new package). One intro line
   names them bookmarks. Why: a small, testable visual that matches the frame's ribbon;
   `DateTime.toString()` showed milliseconds. Revisit: if the owner wanted bookmark tabs at
   the page edge, that belongs with #363.
7. **New wording kept minimal.** Only two new lines: the snapshot intro and the resume intro
   ("Choose a campaign to continue where you left off."). Neither contains "Offline" or a
   bare "Import", which existing finders rely on. Why: the left pages need a lead-in; all other
   text is unchanged. Revisit: copy review before release.
8. **Interaction with #349 (Q8).** `JournalPage.eventLabel` stays public, static, same
   signature and output. Journal entry wording and `DirectorOnly` use are unchanged. `OpenBook`
   only gains an optional parameter. Why: the unmerged #349 work calls `eventLabel` and copies
   the tile wording; it will merge alongside this. Revisit: if #349 merges first and changes
   shared helpers, rebase and rerun `journal_test.dart`.
9. **Actions, loading and errors.** Every `AppBar` action moves to `actions:` unchanged
   (icon, tooltip, enabled rule). Spinners and error text with "Try again" show inside the
   book with the heading visible, so the book keeps one `State`. Dialogs stay slips. Snapshot
   restore's load error keeps no "Try again". Why: no lost action; same pattern as the first
   batch (decisions 1, 6). Revisit: none expected.
10. **Tests and overflows.** Existing tests stay on a bare `MaterialApp` and are not edited
    unless a lazily built page drops a widget (then raise that test's view height). New
    `book` tests use `storybookTheme()`, including a 412×915 text-scale-2 test per screen. If
    one finds an overflow (likely candidates: resume rows with four trailing buttons, the
    snapshot `Restore` button), fix the row in this PR, for example by moving trailing buttons
    into a `Wrap` in the subtitle, and add the fix to this list. Never weaken the test. Why:
    the first batch found the model picker overflow this way. Revisit: if a fix changes a
    tooltip or finder, update the finder, not the assertion.
11. **PR scope.** "Part of #340", completing Campaign NPCs, NPC state, Journal, Snapshot
    restore and Resume campaign, and the `footer` slot #335 deferred. Why: owner's batch
    choice. Revisit: tick these items on #340 by hand after merge.

## References

- Issue: mthous72/AzeRPG#340 (M7). Related: #335, #338, #339, #349, #363.
- Research: `thoughts/shared/research/2026-12-10-issue-340-campaign-views-into-book-research.md`
- Prior plans: `thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md`
  (decisions 1-11), `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md`
  (decisions 5, 7, 12)
- Frame: `client/lib/theme/open_book.dart:169-192`, `:283-375`, `:500-532`
- Screens: `client/lib/screens/campaign_cast_page.dart:147-224`,
  `client/lib/screens/npc_state_page.dart:79-207`, `client/lib/screens/journal_page.dart:24-31,86-187`,
  `client/lib/screens/snapshot_restore_page.dart:78-131`,
  `client/lib/screens/resume_campaign_page.dart:255-355`
- Director marking: `client/lib/screens/widgets/director_mode.dart:5-75`
- Tests: `client/test/open_book_test.dart`, `client/test/journal_test.dart:471-727`,
  `client/test/snapshot_restore_page_test.dart`, `client/test/director_mode_test.dart:147-269`,
  `client/test/storybook_theme_test.dart:37-44,108-120`
- Docs: `docs/design/storybook-theme.md:27-39`
- Gate: `tools/check.ps1:146-152`
