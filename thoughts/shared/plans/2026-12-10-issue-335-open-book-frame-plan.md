---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#335
branch: feat/issue-335-open-book-frame
base_commit: 4df17c1
research: thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md
status: ready
---

# Open-book page frame for menus and interfaces (#335) Implementation Plan

## Overview

Every screen is a stock `Scaffold` + `AppBar`. This plan adds one reusable widget,
`OpenBook` (`lib/theme/open_book.dart`), that draws the walnut desk and the #333 open-book
art, lays the screen's content on one page (narrow) or a two-page spread (wide), writes the
title as a page heading, and replaces the `AppBar` with a ribbon-bookmark back control and a
small action strip. Esc and Android back still go back. Dialogs and bottom sheets get a
parchment-slip look through the theme. The frame pieces are declared in `pubspec.yaml`, an
art-budget test guards the 3 MB budget, and widget tests cover the spread, the single page and
large text. One small screen (Crash reports) moves into the book as the pilot.

All paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Current State Analysis

- `lib/theme/storybook_theme.dart` has `StorybookSpacing` (8/12/16/24), `StorybookRadii`
  (4/8/12) and the `StorybookArt` extension (`deskTint`, `pageTint`; transparent by day,
  `0xB3140E0A` / `0xD91E1611` in candlelight). No component themes are set (`:62-73`).
- `client/assets/images/book/` holds 17 WebPs at 1x plus `2.0x/` and `3.0x/` (2,894,782
  bytes). `pubspec.yaml` declares only the two font `OFL.txt` assets. No Dart code loads an
  image (`Image.asset`, `AssetImage` absent from `lib/` and `test/`).
- The art recipe (`docs/art/README.md`, `tools/art/preview_storybook.py:34-51`): corners 40×34;
  north/south strips 34 high, west/east 40 wide, tiled on the long axis; spine 26 wide, tiled
  between 26×34 caps; `page-fill` (256 tile) inset 8 px inside the frame's outer edge;
  `desk-walnut` 512 tile. Spread spine at the book's horizontal centre minus 13. Portrait: spine
  and caps at the left edge, no west edge or west corners, north/south strips start 13 px in.
- 17 `AppBar(` call sites; none sets `leading:`. One `PopScope`
  (`lib/screens/character_setup_page.dart:281`). No `Shortcuts`/`LogicalKeyboardKey` in
  `lib/`, so Esc does nothing on pages (Flutter's `_DismissModalAction` only pops routes whose
  `barrierDismissible` is true, i.e. dialogs). One width breakpoint exists
  (`character_card_editor_view.dart:27`, 840 px, via `LayoutBuilder`).
- `CrashReportsPage` (`lib/screens/crash_reports_page.dart`, 109 lines): one `AppBar` action
  (key `crash-reports-clear`), a confirmation `AlertDialog`, a snack bar, a `ListView` of an
  intro text and `ExpansionTile` cards. Its tests (`test/crash_reports_test.dart:215-289`) pump
  it in a bare `MaterialApp` at the default 800×600 test size and find widgets by key and text.
- Tests size the view with `tester.view.physicalSize` + `devicePixelRatio = 1` or
  `tester.binding.setSurfaceSize`; none sets a text scale; `tester.pageBack()` (finds a widget
  with tooltip `Back`) is used at `npc_state_page_test.dart:363` and
  `outline_review_page_test.dart:547`. Most page tests use a bare `MaterialApp` without the
  storybook theme, so `StorybookArt` is absent there.
- Gate: `pwsh tools/check.ps1` runs `flutter pub get`, `dart format --output=none
  --set-exit-if-changed .`, `flutter analyze`, `flutter test --reporter failures-only` in
  `client/` (`tools/check.ps1:135-149`). GitHub Actions is disabled.

## Desired End State

- `lib/theme/open_book.dart` exports `OpenBook` (two constructors: `OpenBook.pages` with
  separate `left`/`right` page contents, and `OpenBook.flow` with one list of children split
  across the spread), `BookLayout` (`single`, `spread`), `OpenBook.layoutOf(context)`,
  `BookGeometry` (pure rect arithmetic) and `BookArt` (the asset paths).
- At an available width of 720 logical px or more the book is a spread; below it a single page.
- Pages scroll inside a fixed frame; text stays at least 16 px away from the frame and spine.
- The title is a page heading (`Semantics(header: true, namesRoute: true)`); a ribbon bookmark
  with tooltip `Back` (or `Close` for full-screen dialog routes) calls `Navigator.maybePop`;
  Esc on the current route and Android back go back, and `PopScope` guards still apply.
- Every `AlertDialog`, `SimpleDialog`, `Dialog` and bottom sheet uses a parchment-slip shape
  from `storybookTheme()` / `candlelightTheme()`.
- `pubspec.yaml` declares the 13 frame/desk pieces (Flutter picks up `2.0x/` and `3.0x/`).
- `CrashReportsPage` uses `OpenBook`; its existing tests pass unedited.
- New tests: geometry, spread at 1280×720, single page at 412×915, no overflow with large text
  at phone sizes, back/Esc/PopScope, dialog theme, asset declarations and the art budget.
  `pwsh tools/check.ps1` passes.

### Key Discoveries:
- `tester.pageBack()` looks for `find.byTooltip('Back')` first, so a back control whose tooltip
  is `MaterialLocalizations.backButtonTooltip` keeps both existing `pageBack()` tests working
  when #340 converts those screens.
- Esc cannot be caught with an `Actions`/`Shortcuts` widget inside the page without stealing
  focus: on push the primary focus is the route's `FocusScope`, which sits above the page.
  A `HardwareKeyboard` handler that acts only while `ModalRoute.of(context)!.isCurrent` works
  regardless of focus and leaves dialogs to their own `DismissIntent`.
- Two vertical scroll views in one route both inherit `PrimaryScrollController` on Android
  and iOS and throw ("attached to multiple scroll views"). Each page needs its own
  `ScrollController`, so `OpenBook` owns the page scroll views and takes page contents as
  `List<Widget>`.
- Flutter's default `ReadingOrderTraversalPolicy` walks focus row by row across both pages.
  A `FocusTraversalGroup` per page makes Tab finish the left page before the right.
- `ColorFilter.mode(tint, BlendMode.srcATop)` tints only the opaque pixels of its child, which
  is exactly "lay `deskTint` over the desk and border" for frame pieces with transparent margins.
- The measured `page-fill` average is `#F1E0BC` (std dev ~1), so a flat parchment colour is a
  faithful dialog "slip" without drawing the tile inside dialogs.
- Space (16 px desk margin, 40/34 frame, 26 spine, 16 content margin): each spread page has
  `(W − 32 − 80 − 26 − 64) / 2 = (W − 202) / 2` px of text width, so 720 px gives 259 px,
  about what a 360 px phone gets in portrait (360 − 16 − 26 − 40 − 32 = 246).

## What We're NOT Doing

- Not converting any screen except `CrashReportsPage` (the pilot). `StartupErrorApp`,
  campaign settings, the randomize dialog's content, turn events and every other screen stay
  as they are (#340); the play screen stays (#339); the main menu `CampaignsPage` keeps its
  `AppBar` (#337).
- Not changing routes, `MaterialPageRoute` calls or adding page-turn transitions (#338).
- Not changing, adding or regenerating art, and not adding an inner-spine piece (#363, #367).
  The ribbon is drawn with a `CustomPainter` in theme colours, not a new image.
- Not adding the credits/licenses screen (#371).
- Not restyling snack bars, `MaterialBanner`s or `widgets/messages.dart` (#340), and not
  changing the randomize dialog's fixed 520 px width or the model picker's size (#340).
- Not adding golden tests, real image decoding in tests, or any package.
- Not adding a two-column text flow that reflows one long column across both pages; `flow`
  splits a list of children at an index.
- Not declaring the covers and campaign books (`cover-*`, `campaign-*`); #337/#338 declare
  what they draw.

## Implementation Approach

Four phases, each passing `check.ps1` on its own: (1) assets, geometry and the art test, with
no visible change; (2) the `OpenBook` widget and its layout tests, still unused by the app;
(3) chrome and input (heading, ribbon, actions, Esc, back, focus order) plus the parchment
dialog theme; (4) the Crash reports pilot and the docs. The geometry is a pure class so the
"never runs into the spine" rule is unit-testable without pixels.

---

## Phase 1: Declare the frame art, the geometry, and the art-budget test

### Overview
Make the 13 frame/desk pieces part of the build, add the pure geometry, and test both.

### Changes Required:

#### 1. Asset declaration
**File**: `pubspec.yaml`
**Changes**: Under `flutter: assets:` add, after the font licenses:

```yaml
    # The open-book frame (#335). 2.0x/ and 3.0x/ variants are picked up
    # automatically. Placement: docs/art/README.md. Covers are declared by
    # the screens that draw them (#337, #338).
    - assets/images/book/desk-walnut.webp
    - assets/images/book/page-fill.webp
    - assets/images/book/frame-nw.webp
    - assets/images/book/frame-ne.webp
    - assets/images/book/frame-sw.webp
    - assets/images/book/frame-se.webp
    - assets/images/book/frame-north.webp
    - assets/images/book/frame-south.webp
    - assets/images/book/frame-west.webp
    - assets/images/book/frame-east.webp
    - assets/images/book/spine.webp
    - assets/images/book/spine-top.webp
    - assets/images/book/spine-bottom.webp
```

#### 2. Asset names and geometry
**File**: `lib/theme/open_book.dart` (new; Phase 2 adds the widget to the same file).
Imports `package:material_ui/material_ui.dart` and `storybook_theme.dart`.

```dart
/// The open-book art pieces (#333) and their logical sizes. See docs/art/README.md.
abstract final class BookArt {
  static const _dir = 'assets/images/book';
  static const desk = '$_dir/desk-walnut.webp';
  static const page = '$_dir/page-fill.webp';
  static const cornerNW = '$_dir/frame-nw.webp'; // and NE, SW, SE
  static const north = '$_dir/frame-north.webp'; // and south, west, east
  static const spine = '$_dir/spine.webp';
  static const spineTop = '$_dir/spine-top.webp';
  static const spineBottom = '$_dir/spine-bottom.webp';

  /// Every piece the frame draws (the art test checks each is declared).
  static const all = [desk, page, /* the other 11 */];

  static const double border = 34;    // top and bottom frame height
  static const double side = 40;      // outer frame width
  static const double spineWidth = 26;
  static const double pageInset = 8;  // page-fill inside the frame's outer edge
}

/// One page or a two-page spread.
enum BookLayout { single, spread }

/// The rects of the book, its pages and their text areas for a given size.
/// Pure arithmetic, so tests can check that text never meets the spine.
@immutable
class BookGeometry {
  factory BookGeometry.of(Rect available, {bool hasChrome = true});

  /// The available width at which the book becomes a spread.
  static const double spreadWidth = 720;
  /// The widest book; wider windows show more desk.
  static const double maxBookWidth = 1440;
  /// Height of the strip holding the ribbon and actions.
  static const double chromeHeight = 48;

  final BookLayout layout;
  final Rect book;        // centred in available, desk margin around it
  final Rect pageFill;    // book.deflate(BookArt.pageInset)
  final Rect spine;       // spread: centred; single: at book.left
  final List<Rect> pages; // 1 or 2 page areas inside the frame and spine
  final List<Rect> text;  // each page area minus StorybookSpacing.page on the
                          // left and right (and top/bottom when no chrome)
}
```

Rules: desk margin `StorybookSpacing.page` (16) for a spread, `StorybookSpacing.small` (8) for
a single page. Book width `min(available.width − 2·margin, maxBookWidth)`, height
`available.height − 2·margin`, both clamped at ≥ 0, left/top rounded to whole logical pixels
(so tiles don't seam). Spread: spine `x = (book.center.dx − 13).roundToDouble()`, pages
`[book.left + 40, spine.left]` and `[spine.right, book.right − 40]`; single: spine at
`book.left`, page `[book.left + 26, book.right − 40]`. Page areas run from `book.top + 34` to
`book.bottom − 34`. Every rect is clamped to non-negative size.

#### 3. Tests
**File**: `test/book_art_test.dart` (new, plain `test()`s with `dart:io`, like
`bundled_fonts_test.dart`).
- Every `BookArt.all` path is listed under `assets:` in `pubspec.yaml` (read as text) and exists
  at 1x, `2.0x/` and `3.0x/`.
- Every `assets/images/book/` path in `pubspec.yaml` exists (no stale declarations).
- All files under `assets/images/book/` total at most `3000000` bytes (the M7 art budget, which
  #363/#367 must also respect); the failure message lists the largest files.

**File**: `test/book_geometry_test.dart` (new).
- 719 wide → `single`, 720 → `spread`; a 412×915 phone → single; 915×412 landscape → spread.
- Spread at 1280×720: two pages; left page's right edge equals the spine's left; text rects
  stay ≥ 16 from the spine and ≥ 56 (40 + 16) from the book's outer sides; both pages have
  equal width (±1).
- Single at 412×915: one page starting at `book.left + 26`; text starts at `book.left + 42`.
- 2560 wide: book width 1440 and centred.
- 100×80: no negative widths or heights.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/book_art_test.dart test/book_geometry_test.dart` passes
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] None for this phase (nothing draws the art yet).

---

## Phase 2: The `OpenBook` widget: art, layouts and scrolling pages

### Overview
Draw the desk, book and pages from `BookGeometry`, put the content on the pages, and test
both layouts and large text. No screen uses it yet.

### Changes Required:

#### 1. Widget
**File**: `lib/theme/open_book.dart`

```dart
/// A screen laid on an open book on the desk (#335). Use it in place of a
/// Scaffold with an AppBar. See docs/design/storybook-theme.md.
class OpenBook extends StatefulWidget {
  /// Separate pages: [left] and [right] face each other in a spread; on a
  /// single page [right] follows [left].
  const OpenBook.pages({required this.title, required this.left,
      this.right = const [], this.actions = const [], super.key});

  /// One column that continues from the left page onto the right page,
  /// starting the right page at [splitAt] (default: half the children,
  /// rounded up). On a single page all children follow each other.
  OpenBook.flow({required String title, required List<Widget> children,
      int? splitAt, List<Widget> actions = const [], Key? key});

  final String title;
  final List<Widget> left, right;
  /// Small controls (usually IconButtons with tooltips) at the top of the last page.
  final List<Widget> actions;

  /// The layout of the nearest OpenBook, so page content can adapt.
  static BookLayout layoutOf(BuildContext context);
}
```

Structure of `build`:
- `Scaffold(backgroundColor: _deskFallback, body: LayoutBuilder(...))` with no `appBar`, so
  `ScaffoldMessenger` snack bars and `resizeToAvoidBottomInset` keep working (the book shrinks
  above the keyboard and the pages scroll). `_deskFallback = Color(0xFF422414)`, the measured
  walnut average, shows until the desk image decodes.
- Inside the `LayoutBuilder`: a `Stack` filling the screen. The desk fills edge to edge; the
  book uses `MediaQuery.paddingOf(context)` (notches, system bars) removed from the available
  rect before `BookGeometry.of`.
- Layer order (bottom to top), all art in one `RepaintBoundary` + `ExcludeSemantics`:
  1. Desk: `DecoratedBox` with `DecorationImage(AssetImage(BookArt.desk),
     repeat: ImageRepeat.repeat, alignment: Alignment.topLeft)`, then a `ColoredBox(deskTint)`
     when the tint is not transparent.
  2. Page fill at `geometry.pageFill`: same tiling of `BookArt.page` over a
     `ColoredBox(colorScheme.surface)` fallback, then `ColoredBox(pageTint)` when not transparent.
  3. Frame and spine, wrapped in `ColorFiltered(ColorFilter.mode(deskTint, BlendMode.srcATop))`
     when the tint is not transparent: corners as `Image.asset(width: 40, height: 34)`; edges and
     spine as `Positioned.fromRect` tiled `DecoratedBox`es (`ImageRepeat.repeatX` /
     `repeatY`). Single page omits the west edge and west corners and starts north/south at
     `book.left + 13`, exactly as `preview_storybook.py`.
  The tints come from `Theme.of(context).extension<StorybookArt>()`; when it is null (bare
  `MaterialApp` in tests), both are transparent.
- Each page: `Positioned.fromRect(page area)` > `FocusTraversalGroup` > `Scrollbar(controller)`
  > `ListView(controller: own ScrollController, padding: horizontal 16, top 16 or 0 below the
  chrome strip, bottom 16, children: ...)`. The state owns and disposes one controller per page.
  The first page's first child is the heading (Phase 3). A single page shows `left` then
  `right` in one list.
- An `_OpenBookScope` `InheritedWidget` carries the `BookLayout` for `layoutOf`.

#### 2. Tests
**File**: `test/open_book_test.dart` (new). Helper `pumpBook(tester, size, book, {theme,
textScale})` sets `tester.view.physicalSize`, `devicePixelRatio = 1`, optionally
`tester.platformDispatcher.textScaleFactorTestValue`, with `addTearDown` resets, and pumps
`MaterialApp(theme: theme ?? storybookTheme(), home: book)`. Pages use keys
`Key('open-book-page-0')` / `Key('open-book-page-1')`.
- **Spread** at 1280×720 with `OpenBook.pages(left: [Text('Left')], right: [Text('Right')])`:
  both page keys found; `layoutOf` is `spread`; `Left` lies wholly inside
  `geometry.text[0]` and `Right` inside `geometry.text[1]` (`tester.getRect`); neither overlaps
  `geometry.spine`.
- **Single** at 412×915: only `open-book-page-0`; `Right` is below `Left`; layout `single`.
- **Flow** at 1280×720 with six children and no `splitAt`: children 0–2 on page 0, 3–5 on page 1.
- **Large text**: at 360×640 and at 640×360 (single) and 800×400 (spread), text scale 2.0, a
  page of 30 paragraphs: `tester.takeException()` is null; `scrollUntilVisible` reaches the last
  paragraph; the frame (`find.byType(OpenBook)` rect and the spine image) has not moved after
  scrolling.
- **Tiny window** 320×200: no exception.
- **Candlelight**: pumps under `candlelightTheme()` with no exception, and a `ColorFiltered`
  is present; under `storybookTheme()` there is none (day tints are skipped).
- **No theme**: a bare `MaterialApp` (no `StorybookArt`) pumps without exception.
- **Snack bar**: `ScaffoldMessenger.of(context).showSnackBar` from page content shows it.

Images are not decoded in widget tests (asset loads never complete under fake async), which is
fine: the tests check layout, not pixels.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/open_book_test.dart test/book_geometry_test.dart test/book_art_test.dart` passes
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] None for this phase (no screen uses the frame yet; Phase 4 shows it).

---

## Phase 3: Book chrome, Esc and back, focus order, and parchment dialogs

### Overview
Replace what the `AppBar` gave: heading, back, actions, route semantics, and add Esc. Give
dialogs and sheets the slip look.

### Changes Required:

#### 1. Heading
**File**: `lib/theme/open_book.dart`
- `_PageHeading`: `Semantics(header: true, namesRoute: true, child: Text(title, style:
  textTheme.headlineMedium?.copyWith(color: colorScheme.onSurface)))` followed by
  `StorybookSpacing.page` of space. It is the first child of the first page and scrolls with
  the page, so at large text it never eats the scroll area.

#### 2. Chrome strip, ribbon and actions
- When there is a back control or any action, each page reserves `BookGeometry.chromeHeight`
  (48) at its top, so both pages' text starts at the same height (`hasChrome` in geometry).
- **Ribbon**: when `ModalRoute.of(context)?.impliesAppBarDismissal ?? false`, a `_Ribbon` sits at
  the top-left of the first page area. Visual: a `CustomPainter` bookmark in
  `colorScheme.primary`, 32 wide, from 4 px above `book.top` down to the strip's bottom plus
  12 px, with a V-notch tail; an `Icon(Icons.arrow_back)` (or `Icons.close` when the route is a
  `PageRoute` with `fullscreenDialog`) in `onPrimary`. Hit target: an `IconButton` 48×48 with
  tooltip `MaterialLocalizations.of(context).backButtonTooltip` (or `closeButtonTooltip`) and
  `onPressed: () => Navigator.maybePop(context)`, so `PopScope` guards apply.
- **Actions**: a `Row` of `actions`, right-aligned in the strip of the last page (the right page
  in a spread, the only page otherwise).
- Semantics order: wrap the stack in `Semantics(explicitChildNodes: true)` and give the ribbon
  `OrdinalSortKey(0)`, page 0 `OrdinalSortKey(1)`, page 1 `OrdinalSortKey(2)`, actions
  `OrdinalSortKey(1.5)` in a spread (after the left page heading, before the right page). The
  ribbon is painted last but read first.
- Contrast: the ribbon is `onPrimary` on `primary` (already ≥ 4.5 in the theme test).

#### 3. Esc
- `_OpenBookState` adds a `HardwareKeyboard.instance` handler in `initState` and removes it in
  `dispose`. On `KeyDownEvent` with `LogicalKeyboardKey.escape`, if
  `ModalRoute.of(context)?.isCurrent == true` and the route can pop
  (`impliesAppBarDismissal`): first, if `FocusManager.instance.primaryFocus` is inside an
  editable text field (its context has an `EditableText` ancestor), call `unfocus()` on it and
  return `true`, so the first Esc only leaves the field; otherwise call
  `Navigator.maybePop(context)` and return `true`. In every other case return `false`.
  (Approved by the project owner on 2026-12-10: Esc while typing clears the field's focus, and a
  second Esc leaves the page.) A dialog above the page makes the page route not current, so Esc closes only
  the dialog, as today. Android back already goes through the `Navigator` and `PopScope`.

#### 4. Parchment dialogs and sheets
**File**: `lib/theme/storybook_theme.dart`, in `_theme(...)`:

```dart
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(StorybookRadii.medium),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: StorybookRadii.medium),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
```

`surfaceContainerLow` is already in the contrast test's eight surfaces. Elevation and sizes
stay Material 3 defaults. Every existing dialog, including the randomize settings dialog and
the confirmations, picks this up with no screen edit.

#### 5. Theme contrast on the real page colour
**File**: `test/storybook_theme_test.dart` (add cases; change none):
- Day `onSurface`, `onSurfaceVariant`, `primary`, `secondary`, `tertiary`, `error` against the
  measured `page-fill` average `Color(0xFFF1E0BC)` at 4.5, and `outline` at 3.
- Candlelight: the same roles against `Color.alphaBlend(pageTint, Color(0xFFF1E0BC))`.
- Both themes: `dialogTheme.backgroundColor == surfaceContainerLow`, shape radius 8, and
  `bottomSheetTheme` likewise.

#### 6. Tests
**File**: `test/open_book_test.dart` (add a `chrome` group). Push the book from a home route
with a button so there is something to go back to.
- The title is found once, with `isHeader` and `namesRoute` in its semantics.
- The home route (nothing to pop) shows no ribbon; a pushed route shows one with tooltip `Back`;
  `tester.pageBack()` returns to home; a `fullscreenDialog: true` route shows tooltip `Close`.
- `tester.sendKeyEvent(LogicalKeyboardKey.escape)` pops the book; on the home route it does
  nothing; with a `showDialog` open, Esc closes the dialog and the book stays; with a
  `PopScope(canPop: false, onPopInvokedWithResult: ...)` around the book, Esc and the ribbon
  each call the callback and do not pop; with a `TextField` focused, the first Esc removes its focus and the book stays, and a second Esc pops the book.
- `tester.binding.handlePopRoute()` (Android back) pops the book.
- Actions: an `IconButton(tooltip: 'Refresh')` is found inside page 1's strip in a spread and
  inside page 0 on a single page.
- Focus order in a spread: two `TextField`s on the left and two on the right; pressing Tab from
  the first field visits left, left, right, right.
- A dialog shown from the book under `storybookTheme()` has the parchment shape (read the
  `Material` under `AlertDialog`).

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/open_book_test.dart test/storybook_theme_test.dart` passes
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (every existing dialog test still passes with the new shape)

#### Manual Verification:
- [ ] None until the pilot screen exists (Phase 4).

---

## Phase 4: Pilot screen (Crash reports) and docs

### Overview
Move one small, real screen into the book to prove the frame with actions, a confirmation
dialog, a snack bar and an existing test file; document the frame for #337/#338/#339/#340.

### Changes Required:

#### 1. Pilot
**File**: `lib/screens/crash_reports_page.dart`
**Changes**: Replace the `Scaffold(appBar: AppBar(...), body: ...)` with:

```dart
    return OpenBook.pages(
      title: 'Crash reports',
      actions: [/* the existing IconButton, key and tooltip unchanged */],
      left: const [Text(/* the existing intro paragraph */)],
      right: reports == null
          ? const [Center(child: CircularProgressIndicator())]
          : [
              if (reports.isEmpty) const Text('No crash reports.', key: Key('crash-reports-none')),
              for (final (index, report) in reports.indexed) Card(/* unchanged */),
            ],
    );
```

On a phone the intro is followed by the reports, as today. Keys, texts, the dialog and the
snack bar are unchanged. `test/crash_reports_test.dart` must pass without edits (its 800×600
default size is a spread, so the reports sit on the right page).

#### 2. Pilot tests
**File**: `test/crash_reports_test.dart` — no edits. **File**: `test/open_book_test.dart` —
one case pumps `CrashReportsPage` at 412×915 with text scale 2.0 and a long report list and
expects no exception.

#### 3. Docs
- `docs/design/storybook-theme.md`: add an "Open-book frame" section: use `OpenBook.pages` for
  list/details, `OpenBook.flow` for one column; the 720 px breakpoint; titles are headings (no
  `AppBar`); actions go in `actions:` with tooltips; the ribbon calls `maybePop` so guard
  leaving with `PopScope`; dialogs get the slip look from the theme, so don't style them per
  screen; the page owns scrolling, so pass widgets, not a `ListView`.
- `docs/art/README.md`: change "For #335, reserve…" to say the frame is drawn by
  `client/lib/theme/open_book.dart` (`BookGeometry` holds the insets) and that only the 13
  frame/desk pieces are declared; covers are declared by #337/#338. Leave Art credits as is.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/crash_reports_test.dart test/open_book_test.dart` passes
- [x] `git diff --stat HEAD -- client/test` shows no edited existing test file other than
      additions to `test/storybook_theme_test.dart`
- [x] `git grep -n "AppBar(" -- client/lib/screens/crash_reports_page.dart` prints nothing
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` fails with a timeout, rerun
      it alone (`cd client; flutter test test/local_cache_test.dart`) and then rerun the gate; it
      flaked during #332 and is unrelated to this change.

#### Manual Verification:
- [ ] Windows, `cd client; flutter run -d windows`, open Crash reports from the home screen: the
      walnut desk, the open book with brass corners and spine, the heading in IM Fell English on
      the left page, the intro on the left and reports on the right; no thin cream line around
      the book; no visible seams where tiles repeat (a faint 256 px grid is the known #367 art
      issue, not a frame bug).
- [ ] Resize the window below about 720 px wide: it switches to one page with the spine on the
      left; resize back: two pages. Nothing overflows while dragging.
- [ ] The ribbon goes back; Esc goes back; Esc with the Clear dialog open closes only the
      dialog. The dialog looks like a parchment slip.
- [ ] Windows dark mode: the desk and border darken (candlelight) and the page is dim
      parchment; text stays readable.
- [ ] Android phone portrait at the largest font size: one page, text clear of the spine and
      edges, page scrolls, frame stays put; landscape shows a spread; system back goes back.
- [ ] Windows Narrator or Android TalkBack: reads Back, then the heading, then the left page,
      then the right page.
- [ ] 3x pieces look acceptably sharp on a high-density phone (feeds #367).

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual checks before opening the pull request.

---

## Testing Strategy

### Unit Tests:
- `BookGeometry`: breakpoint, page and text rects, spine clearance, width cap, tiny sizes.
- Art: declarations match files and densities; the 3 MB budget.
- Theme: page-colour contrast, dialog and sheet themes.

### Widget Tests:
- Spread at 1280×720, single page at 412×915, flow split, large text (2.0) at 360×640, 640×360
  and 800×400, a tiny window, candlelight, no theme, snack bars.
- Chrome: heading semantics, ribbon presence and tooltip, `pageBack`, Esc, Android back,
  `PopScope`, dialogs over the book, actions placement, Tab order.
- Pilot: the unchanged `crash_reports_test.dart` plus a large-text phone case.

### Manual Testing Steps:
1. Windows: open Crash reports, resize across 720 px, use ribbon and Esc, open the Clear dialog.
2. Switch Windows to dark mode and repeat.
3. Android phone: portrait at the largest font, landscape, system back, TalkBack.

Note: on Windows `flutter test --name "two words"` runs nothing; use one-word group names such
as `chrome`.

## Performance Considerations

The art sits in a `RepaintBoundary`, so scrolling a page repaints only the page. Tiles are
`DecorationImage`s (one decoded image each, painted repeatedly). The desk at 3x is a
1536×1536 decode (about 9 MB of texture), the largest cost; `ImageCache` keeps it across
screens. Tints are skipped by day. The 13 declared pieces add about 1.2 MB to the bundle
(desk 1,152,758 bytes across densities; the rest a few KB each). #362 measures after M7.

## Migration Notes

None. No stored data changes. Screens adopt the frame one at a time (#337, #339, #340); a
screen not yet moved keeps its `AppBar` and still works.

## Decisions Made Autonomously

Each entry: the choice. Why. Revisit.

1. **Screens converted by #335.** The frame plus one pilot, `CrashReportsPage`. Why: a real
   screen proves actions, a confirmation dialog, a snack bar and an existing test file against
   the frame; it is the smallest screen with all three, and the change is a scaffold swap
   only. Campaign settings and the randomize dialog's content stay with #340. Revisit: if #340
   would rather own every screen, revert the pilot file; the frame tests stand alone.
2. **Dialog styling.** Global, through `dialogTheme` and `bottomSheetTheme` in the theme
   (`surfaceContainerLow`, 8 px corners, `outlineVariant` edge); no per-screen helper. Why: one
   place, every dialog (randomize, confirmations) gets the slip at once, and the flat colour
   matches the near-flat `page-fill`. Revisit: if #340 wants the paper grain inside dialogs,
   add a `ParchmentSlip` widget then.
3. **Portrait spine.** Use the README recipe now: spine and caps at the left edge, no west edge
   or west corners. No inner-spine piece. Why: it works with today's art; #363 owns new art.
   Revisit: when #363 delivers an inner-spine piece, change only the single-page branch of
   `BookGeometry` and the frame layer.
4. **Break point.** A spread at 720 logical px of available width or more; height never forces
   a single page. Why: 720 gives each page about 259 px of text, the same as a 360 px phone in
   portrait, and puts most phones in landscape on a spread as the issue asks; a single page in
   a short landscape window would make lines too long. Revisit: if landscape spreads feel
   cramped, raise it toward 840 (the card editor's value).
5. **Frame and `Scaffold`.** `OpenBook` builds its own `Scaffold` (no `AppBar`) and replaces the
   screen's `Scaffold`. Why: snack bars, keyboard insets and `bottomSheet` keep working, and
   screens swap one widget. Revisit: when #340 moves character setup (bottom bar) and snapshot
   restore (bottom sheet), add `bottomSheet`/footer slots to `OpenBook`.
6. **Back control and Esc.** A painted oxblood ribbon at the first page's top-left with a 48 px
   `IconButton`, tooltip `Back` (`Close` for full-screen dialogs), calling `maybePop`. Esc on the
   current route pops via a `HardwareKeyboard` handler; with a dialog open Esc closes only the
   dialog; `PopScope` guards apply to ribbon, Esc and Android back. Why: matches the issue and
   keeps `pageBack()` working. **Changed at approval (project owner, 2026-12-10):** with a text
   field focused, the first Esc only removes its focus and a second Esc leaves the page, so a
   stray Esc while typing does not throw away the screen. Revisit: if users expect one Esc to
   leave the page even while typing.
7. **Test impact.** The frame tolerates a missing `StorybookArt` (treated as transparent); the
   tooltip `Back` keeps `tester.pageBack()` working; existing tests are not edited. Why: about
   90 page tests use a bare `MaterialApp`. Revisit: if #340 finds tall-view tests losing
   children to the smaller page area, raise their view sizes there.
8. **Asset declaration.** Declare only the 13 pieces the frame draws, by file; add
   `test/book_art_test.dart` that checks declarations, densities and the 3,000,000-byte budget
   for the whole folder. Why: covers (1.68 MB) would ship unused until #337/#338. Revisit: when
   those issues declare covers, they add lines; the budget test already covers them.
9. **Contrast proxy.** Keep the existing tests on `surface` and add the same roles against the
   measured `page-fill` average `#F1E0BC` (and the candlelight tint over it). Why: text now sits
   on the art; both pass (day `outline` 4.6, candlelight `outline` 3.4). Revisit: when #367
   changes `page-fill`, re-measure and update the constant.
10. **Screen actions.** Small `IconButton`s right-aligned in a 48 px strip at the top of the last
    page (right page in a spread), level with the ribbon; the strip stays put while the page
    scrolls. Why: keeps tooltips and keys working and stays in reach. Revisit: #339 places the
    play screen's eight actions differently (margins or a facing page) and may add a slot.
11. **One-column flow.** `OpenBook.flow` splits a list of children at `splitAt` (default half,
    rounded up); each page scrolls on its own. Why: Flutter has no column reflow across two
    boxes, and a split is predictable and testable. Revisit: if screens need real reflow,
    measure children and split by height.
12. **Scrolling ownership.** `OpenBook` builds each page's `ListView` with its own
    `ScrollController`; screens pass widgets, not a scroll view. Why: two pages would otherwise
    fight over `PrimaryScrollController` on phones. Revisit: if a long list (journal) needs lazy
    building, add a builder constructor in #340.
13. **Book size and desk margin.** Book width capped at 1440 px and centred; desk margin 16 px
    for a spread, 8 px for a single page; system insets (`SafeArea`) kept outside the book.
    Why: very wide windows would make lines too long, and phones need every pixel. Revisit:
    after the Windows manual check.
14. **Heading.** `headlineMedium` in IM Fell English, first on the first page, scrolls with the
    page, `header` + `namesRoute` semantics. Why: the issue wants the title as a page heading,
    and a fixed heading would eat space at large text. Revisit: if the heading should stay put,
    move it into the chrome strip.
15. **Focus and reading order.** One `FocusTraversalGroup` per page; semantics ordered ribbon,
    left page, actions, right page. Why: the default order zigzags between pages. Revisit:
    after the Narrator/TalkBack manual check.

## References

- Issue: mthous72/AzeRPG#335 (M7 — Pretty UI). Related: #332, #333, #337, #338, #339, #340,
  #363, #367, #371.
- Research: `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`
- Prior plan (format and theme decisions): `thoughts/shared/plans/2026-12-10-issue-332-storybook-theme-plan.md`
- Theme: `client/lib/theme/storybook_theme.dart:16-96`
- Art recipe: `docs/art/README.md`, `tools/art/preview_storybook.py:34-51`
- Pilot: `client/lib/screens/crash_reports_page.dart`, `client/test/crash_reports_test.dart:215-289`
- Only `PopScope`: `client/lib/screens/character_setup_page.dart:281-285`
- Breakpoint precedent: `client/lib/screens/character_card_editor_view.dart:27-58`
- Art-test precedent: `client/test/bundled_fonts_test.dart`
- Gate: `tools/check.ps1:135-149`
