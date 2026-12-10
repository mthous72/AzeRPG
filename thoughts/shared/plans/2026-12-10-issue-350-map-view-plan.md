---
date: 2026-12-10
ticket: "GitHub #350 (mthous72/AzeRPG)"
branch: feat/issue-350-map-view
research: thoughts/shared/research/2026-12-10-issue-350-map-view-research.md
status: draft
---

# The Map View (#350) Implementation Plan

## Overview

Add a map page beside the Places list (#349). It draws the places the reader may know at their
saved layout positions (#348), with a marker glyph and a name for each, and route lines between
them. It pans and zooms with `InteractiveViewer` and opens fitted and centred on the current
place. Tapping a marker opens its details page. No new package.

## Current State Analysis

- `PlacesService` (`client/lib/services/places/places_service.dart`) is the one place that decides
  what a reader may see of the places. `load()` gives the list with the current flag (:151-167).
  `details()` gives one place's routes (:174-211). Neither gives a whole-map view: routes between
  all shown places and positions. `_read` (:214-240) builds `LocationMap` and falls back to
  `map = null` when places do not fit.
- `layOutMap` (`client/lib/engine/src/map_layout.dart:112`) is pure and deterministic. It keeps
  saved positions and places the rest. It runs only when a proposal sets `layOut`, so an older or
  directly saved place can have `position == null`. Units: x east, y south; near link 4, medium 7,
  far 11; children on rings of radius 1.25 around the parent.
- `OpenBook` (`client/lib/theme/open_book.dart`) puts each page's content in a `ListView`
  (`_Page`, :500-532). There is no page mode for a widget that fills a page and does its own
  gestures.
- No `InteractiveViewer`, no map painter, no glyph assets in the client. The 11 glyphs are in
  `docs/art/m8/glyphs/` at 24/48/72 px (1x, `2.0x/`, `3.0x/`).
- The play screen opens pages from AppBar `IconButton`s (`conversation_page.dart:298-356`). Places
  is at :346-351, pushed by `_openPlaces` (:281-285). The #349 plan kept `Icons.map_outlined` for
  the map.
- Asset rules are tested: `book_art_test.dart` (declared, every density, budget) and
  `bundled_licenses_test.dart:36-43` (every folder under `assets/images` is named in
  `assets/credits/art.txt`).
- Contrast pairs already tested (`storybook_theme_test.dart`): every text role on every surface,
  `onInverseSurface` on `inverseSurface`, `outline` 3:1 on every surface.

## Desired End State

- The play screen has a `Map` button (`Icons.map_outlined`) after `Places`. It opens the map.
- The map page and the Places page both show a `Map | Places` switch at the top, as in
  `docs/art/m8/portrait-map.png`. It swaps one page for the other.
- The map draws each shown place at its position: its glyph at 32 logical px and its name on a
  parchment plaque, always shown. Routes are ink-brown lines between shown places.
- The current place has a ring and a `You are here` tag. Heard-of places have a faded glyph and an
  italic `Heard of` line. In director mode hidden places show, with a `Hidden` director tag.
- It opens fitted to the page and centred on the current place. Pinch, drag, mouse wheel and the
  `Zoom in`, `Zoom out` and `Reset view` actions move it. Markers keep their size at every zoom,
  so each tap target stays at least 48 × 48.
- Tapping a marker (or Enter on it) opens the place's details. Coming back reloads the map and
  keeps the view.
- Each marker has a spoken label: name, kind, and its state.
- A 100-place map pans without rebuilding its markers (widget test), and pans smoothly on the
  Android test device (manual).
- `pwsh tools/check.ps1` passes.

### Key Discoveries:
- `_Places` already holds `map` and `shown` (`places_service.dart:262-303`); a map view needs
  only those plus `layOutMap` and the current place ID.
- A link is held by one end only (`locations.dart:149`, `Location.links` :272), so iterating each
  shown place's own links lists every route once.
- `Location.buildingType` exists (`locations.dart:247`), so the owner's open point for #344
  (which building glyph) is answered: building type when set, else kind.
- `placeKindLabel` (`place_labels.dart:8-23`) gives the spoken kind for markers.
- `busyMap(count)` (`test/engine/map_layout_test.dart:60-79`) is a ready 100-place fixture shape.
- `debugOnRebuildDirtyWidget` (Flutter debug hook) can count marker rebuilds in a widget test.
- Flutter's `androidTapTargetGuideline` / `labeledTapTargetGuideline` check touch size and labels.

## What We're NOT Doing

- Restyling the play screen (#339). It gets one field-free button and one push helper only.
- Place merging or hand editing (#351, #353). No map editing, no drag to move a place.
- Travel from the map (#354), map layers (fog shading, terrain), avatars.
- Any engine change (ADR-009). `layOutMap` is called, not changed. Positions laid out at read
  time are never saved.
- Swapping the Places list's Material icons for the glyphs (see D10).
- New glyph art or 32-px re-slices (see D8).
- New theme colours (see D7).
- An integration (on-device) performance test (see D12).
- A director-mode switch on the map page (see D15).

## Implementation Approach

The service gains one read method that returns everything the map draws, with fog of war applied
there. The glyphs become client assets with a constants class and tests, like `BookArt`. `OpenBook`
gains a canvas page mode, so a pan-and-zoom widget can fill a page outside any scroll view. The
map itself is one widget: an `InteractiveViewer` over a fixed-size "world" that holds a route
painter and one positioned widget per marker. Markers are counter-scaled so they stay the same
size on screen; only a change of zoom rebuilds their positions, never a pan. The play-screen
button and the Places-page switch come last, so parallel #339 and #351 work sees the smallest and
latest diff.

---

## Phase 1: Map data in PlacesService

### Overview
One read method for the map: shown places with positions, routes between shown places, the
current place, and what could not be placed.

### Changes Required:

#### 1. Map view objects and `map()`
**File**: `client/lib/services/places/places_service.dart`
**Changes**: Add view classes and a method. Reuse `_read` and `_turns`.

```dart
/// One place on the map, at its position in map units.
class MapPlace {
  const MapPlace({required this.place, required this.x, required this.y,
      required this.current});
  final Location place;
  /// Map units: x grows east, y grows south.
  final double x;
  final double y;
  final bool current;
}

/// A route drawn between two shown places, as one line.
class MapRoute {
  const MapRoute({required this.from, required this.to});
  final String from;
  final String to;
}

/// What the map draws.
class PlacesMap {
  const PlacesMap({required this.places, required this.routes,
      required this.unplaced, required this.grouped, required this.director});
  /// Shown places with a position, in stored order.
  final List<MapPlace> places;
  /// Routes whose two ends are both in [places].
  final List<MapRoute> routes;
  /// Shown places with no position (only when not [grouped]).
  final int unplaced;
  final bool grouped;
  final bool director;
}

  /// The places of [campaignId] the reader may know, laid out for the map.
  /// Places with no saved position are laid out now with [layOutMap], from
  /// all places, and not saved. Throws a [PlacesException], as [load] does.
  Future<PlacesMap> map(String campaignId, {bool director = false}) async {
    final read = await _read(campaignId, director: director);
    final current = latestPlaceId(await _turns(campaignId));
    final laidOut = read.map == null ? null : layOutMap(read.map!).map;
    final placed = <MapPlace>[];
    var unplaced = 0;
    for (final shown in read.shown) {
      final place = laidOut?[shown.id] ?? shown;
      final position = place.position;
      if (position == null) { unplaced++; continue; }
      placed.add(MapPlace(place: place, x: position.x, y: position.y,
          current: place.id == current));
    }
    final onMap = {for (final p in placed) p.place.id};
    return PlacesMap(
      places: placed,
      routes: read.map == null ? const [] : [
        for (final p in placed)
          for (final link in p.place.links)
            if (onMap.contains(link.to)) MapRoute(from: p.place.id, to: link.to),
      ],
      unplaced: unplaced,
      grouped: read.map != null,
      director: director,
    );
  }
```

Notes: layout runs over all places (hidden included) so positions match what the next turn would
save; hidden places are filtered after, so nothing about them is named or drawn. Check the
`LocationLink.to` getter name when writing it. Update the class doc comment to mention the map.

#### 2. Tests
**File**: `client/test/places_service_test.dart` (new `group('map', …)`)
- Unknown campaign throws `campaign_not_found`; no places gives empty lists.
- Saved positions are returned as saved; a place with no position gets one (and the database row
  is unchanged afterwards: still no position).
- Player mode leaves out hidden places and any route to them; director mode keeps both.
- Each route appears once, whichever end holds the link.
- `current` is set only for the latest turn's place, and not in player mode when it is hidden.
- Unfit places (two sharing a name): `grouped: false`, no routes, places with saved positions
  drawn, the rest counted in `unplaced`.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/places_service_test.dart` passes.
- [x] `pwsh tools/check.ps1` passes (fallback: `cd client; flutter test -j 2`).
- [x] `git diff main -- client/lib/engine` is empty.

#### Manual Verification:
- [ ] None for this phase.

---

## Phase 2: Marker art as client assets

### Overview
Copy the 11 glyphs into the client, declare them, credit them and test them.

### Changes Required:

#### 1. Files
Copy `docs/art/m8/glyphs/*.png`, `glyphs/2.0x/*.png` and `glyphs/3.0x/*.png` to
`client/assets/images/map/`, `map/2.0x/`, `map/3.0x/` (33 files, about 50 KB). Byte-for-byte
copies; the docs copies stay as design references.

#### 2. Declarations
**File**: `client/pubspec.yaml`
**Changes**: Under `assets:`, after the book entries, a comment and one line per 1x file:

```yaml
    # Map markers (#350), from docs/art/m8/glyphs. 2.0x/ and 3.0x/ variants
    # are picked up automatically.
    - assets/images/map/building.png
    - assets/images/map/castle.png
    # ... house, inn, manor, other, region, room, settlement, tavern, wilderness
```

#### 3. Constants and glyph choice
**File**: `client/lib/theme/map_art.dart` (new)

```dart
/// The map marker glyphs (#350). See docs/art/m8/README.md.
abstract final class MapArt {
  static const _dir = 'assets/images/map';
  static const region = '$_dir/region.png';
  // settlement, building, room, wilderness, other,
  // castle, manor, house, inn, tavern
  static const all = [/* the 11 */];

  /// The glyph's logical size on the map. The art is a 24 px canvas; the
  /// owner asked for 32 so building silhouettes separate.
  static const double glyphSize = 32;

  /// The glyph for a place: its building type when it has one, else its
  /// kind. Unknown values get `other`.
  static String glyphFor(String kind, String? buildingType) => ...;
}
```

#### 4. Credits
**File**: `client/assets/credits/art.txt`: add a paragraph naming `assets/images/map` (the
map marker glyphs, every density), generated December 10, 2026 with OpenAI Image Generation in
Codex, sliced and resized with ImageMagick. Keeps `bundled_licenses_test.dart:36-43` passing.
**File**: `docs/art/README.md` (Art credits, :52-61): one sentence that the M8 glyphs ship in
`client/assets/images/map/` and are credited in `docs/art/m8/README.md`.

#### 5. Tests
**File**: `client/test/map_art_test.dart` (new, same shape as `book_art_test.dart`; reuse its
regex and density helper by copying, they are private there)
- `MapArt.all` has 11 entries; each is declared and exists at 1x, `2.0x/`, `3.0x/`.
- Every declared `assets/images/map/` file exists.
- `assets/images/map` totals at most 200,000 bytes.
- `glyphFor`: each of the six kinds; each building type wins over kind `building`; an unknown
  kind gives `other`.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/map_art_test.dart test/bundled_licenses_test.dart test/book_art_test.dart` passes.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None for this phase.

---

## Phase 3: A canvas page in the open book

### Overview
Let a screen give `OpenBook` one widget that fills a page and is not inside a scroll view.

### Changes Required:

#### 1. `OpenBook.canvas`
**File**: `client/lib/theme/open_book.dart`
**Changes**: A new constructor and field. `pages`/`flow` behave as before.

```dart
  /// A page that holds [canvas], a widget that fills it and handles its own
  /// gestures (such as a map), outside any scroll view.
  ///
  /// In a spread, the left page scrolls as usual with the heading and
  /// [left], and [canvas] fills the right page. On one page, the heading
  /// and [left] sit above [canvas]; [left] scrolls on its own when it is
  /// taller than [maxLeftShare] of the page.
  const OpenBook.canvas({
    required this.title,
    required Widget this.canvas,
    this.left = const [],
    this.actions = const [],
    super.key,
  }) : right = const [];

  final Widget? canvas;
  static const double maxLeftShare = 0.4;
```

In `_OpenBookState.build`, when `widget.canvas != null`:
- Spread: page 0 is the usual `_Page` with `[heading, ...left]`; page 1 is a new `_CanvasPage`.
- Single: page 0 is a `_CanvasPage` with `above: [heading, ...left]`.

`_CanvasPage` keeps `FocusTraversalGroup` and `Material(type: transparency)` like `_Page`, and
pads by `StorybookSpacing.page` (top 0 under chrome, as `_Page` does). Single page:
`Column[ConstrainedBox(maxHeight: page height * maxLeftShare, child: ListView(shrinkWrap: true,
controller: _controllers[0], children: above)), SizedBox(height: StorybookSpacing.small),
Expanded(child: canvas)]`. The canvas gets `ClipRect`. Semantics sort keys stay as they are.

#### 2. Docs
**File**: `docs/design/storybook-theme.md` (Open-book frame list, after :31): one bullet: use
`OpenBook.canvas(canvas: ..., left: ...)` for a page that pans or zooms; the canvas is never put in
a scroll view. Name the map page among `OpenBook` users at :29.

#### 3. Tests
**File**: `client/test/open_book_test.dart` (new tests next to "a flow splits…")
- Spread (1280 × 720): the canvas is on page 1, not inside a `Scrollable`; `left` is on page 0
  under the heading.
- Phone (412 × 915): heading, then `left`, then the canvas, which gets at least 55% of the page
  height.
- Phone with tall `left` (many paragraphs): `left` scrolls, the canvas keeps its share.
- The title is still a header that names the route.
- A tiny window does not throw.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/open_book_test.dart` passes.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] None for this phase (checked with the map in Phase 4).

---

## Phase 4: The map view and the map page

### Overview
The pan-and-zoom map widget, its markers and routes, and the page that loads and shows it.

### Changes Required:

#### 1. Geometry (pure, testable)
**File**: `client/lib/screens/widgets/map_view.dart` (new)

```dart
/// Logical pixels per map unit at zoom 1. A child ring (1.25 units) is
/// 60 px apart; a near link (4 units) 192 px.
const mapUnitPixels = 48.0;

/// Space kept round the outermost places, so their markers fit.
const mapWorldPadding = 96.0;

/// The zoom a map never opens below (it can still be zoomed out to fit).
const mapOpeningFloor = 0.5;
const mapMaxScale = 4.0;

/// Where every place is in the world (the InteractiveViewer child), and
/// the world's size.
class MapWorld {
  factory MapWorld.of(List<MapPlace> places); // min x/y → origin + padding
  final Size size;
  Offset at(MapPlace place);
}

/// The view a map opens at: the scale that fits [world] in [viewport]
/// (at most 1, at least [mapOpeningFloor]), centred on [focus] (the
/// current place, else the world centre). Also gives minScale: the fit
/// scale, or less, so the whole map can always be seen.
({Matrix4 matrix, double minScale}) openingView(
    Size world, Size viewport, Offset? focus);
```

#### 2. The map widget
**File**: `client/lib/screens/widgets/map_view.dart`

`MapView({required PlacesMap map, required ValueChanged<String> onOpen, Key? key})`, a
`StatefulWidget` with public `zoomIn()`, `zoomOut()` (×1.5 / ÷1.5 about the viewport centre,
clamped) and `resetView()`, called by the page through a `GlobalKey<MapViewState>`.

- Owns a `TransformationController` and a `ValueNotifier<double> _scale`. The controller listener
  updates `_scale` only when the scale changes (more than 0.001), so a pan never notifies it.
- `LayoutBuilder` gives the viewport. The opening view is set in a post-frame callback on the
  first layout and when the viewport size changes; until it is set the world is not painted, so
  there is no unfitted flash.
- `InteractiveViewer(transformationController:, constrained: false, minScale:, maxScale:
  mapMaxScale, boundaryMargin: EdgeInsets.all(viewport.longestSide), child: RepaintBoundary(key:
  Key('map-world'), child: SizedBox.fromSize(size: world.size, child: ValueListenableBuilder(
  _scale, ...))))`.
- Inside the builder: a `Stack` of `CustomPaint(painter: _RoutesPainter(...))` and one
  `Positioned(left: p.dx - MapMarker.anchor.dx / s, top: p.dy - MapMarker.anchor.dy / s, child:
  Transform.scale(scale: 1 / s, alignment: Alignment.topLeft, child: _markers[i]))` per place.
  `_markers` is built once per `PlacesMap` and theme, so on a zoom only the `Positioned` and
  `Transform` change and the marker subtrees are not rebuilt.
- Stacking order: stored order, then heard-of under visited, then the current place last (on
  top).
- Outer `Semantics(container: true, label: 'Map of N places. The Places list has the same
  places.')`.

`_RoutesPainter`: for each route a gentle quadratic curve between the two world points, the
control point offset sideways by 8% of the length (the side picked by comparing the two IDs, so it
is stable). Stroke `colorScheme.outline`, width `2 / s`, round caps. A route with a heard-of end
uses `outline` at 50% alpha. Repaints when routes, colour or scale change.

#### 3. Markers
**File**: `client/lib/screens/widgets/map_view.dart` (`MapMarker`, public for tests)

- A fixed 128-px-wide column, anchored so the glyph centre is on the place: `anchor =
  Offset(64, 24)`.
- Tappable part: an `InkWell` (focusable, Enter opens) round a `ConstrainedBox(minWidth: 48,
  minHeight: 48)` column, centred in the 128 px:
  1. A 48 × 48 box with the glyph (`Image.asset(MapArt.glyphFor(...), width: 32, height: 32)`).
     The current place draws a 46 px circle ring (`colorScheme.onSurface`, 2 px) round it.
     Heard-of glyphs are wrapped in `Opacity(0.45)`. In the candlelight scheme the glyph is drawn
     with `color: colorScheme.onSurface, colorBlendMode: BlendMode.srcIn` (D9).
  2. The name on a plaque: `surfaceContainerLowest` fill, 1 px `outline` border,
     `StorybookRadii.small`, `labelLarge` in `onSurface`, centred, wrapping, no `maxLines`, no
     ellipsis.
  3. Current place: a tag `You are here`, `inverseSurface` fill, `onInverseSurface` italic
     `labelMedium`.
  4. Heard of: italic `Heard of` in `onSurfaceVariant`, `labelMedium`.
  5. Hidden (only reaches here in director mode): `visibility_off_outlined` 14 px + `Hidden` in
     `tertiary`.
- `Semantics(button: true, label: [name, placeKindLabel(kind, buildingType), if current 'you are
  here', if heard of 'heard of', if hidden 'director only: hidden from the player'].join(', '))`
  over `ExcludeSemantics` children.
- `Key('map-place-<id>')`.

All colours come from the scheme; every text/background pair above is already in
`storybook_theme_test.dart` (D7).

#### 4. The page
**File**: `client/lib/screens/map_page.dart` (new)

`MapPage({required String campaignId, required PlacesService places})`, state like
`PlacesPage`: `_load()` reads `directorMode.isOn` then `places.map(...)`; errors as in
`PlacesPage._load` (`PlacesException.message`, else `describeFailure`).

```dart
OpenBook.canvas(
  title: 'Map',
  actions: [
    IconButton(tooltip: 'Zoom in', icon: Icon(Icons.zoom_in), ...),
    IconButton(tooltip: 'Zoom out', icon: Icon(Icons.zoom_out), ...),
    IconButton(tooltip: 'Reset view', icon: Icon(Icons.center_focus_strong_outlined), ...),
    IconButton(tooltip: 'Reload map', icon: Icon(Icons.refresh), ...),
  ],
  left: [
    PlacesViewSwitch(selected: PlacesViewKind.map, ...),   // item 5 below; Phase 5 adds it to PlacesPage
    Text('Tap a place to read about it. Pinch or use the zoom buttons to look closer.'),
    if (director) DirectorOnly('Hidden places are shown.'),
    if (!grouped) Text('Some places do not fit together, so the map has no routes.',
        key: Key('map-ungrouped')),
    if (unplaced > 0) Text('$unplaced places are not on the map yet. The Places list has '
        'them all.', key: Key('map-unplaced')),
  ],
  canvas: loading ? progress : error ? error + Try again
      : map.places.isEmpty ? Text(<the Places empty text>, key: Key('map-empty'))
      : MapView(key: _mapKey, map: map, onOpen: _open),
)
```

- `_open(id)`: `await Navigator.push(PlaceDetailsPage(...))`, then `_load()`.
- On reload, `MapView` keeps the current view when `MapWorld` size and origin are unchanged, and
  resets to the opening view when they changed (a new place moved the edge).
- Zoom and reset buttons are disabled while loading or when the map is empty.

#### 5. `Map | Places` switch
**File**: `client/lib/screens/widgets/places_view_switch.dart` (new; built in this phase so the map
page has it)

```dart
enum PlacesViewKind { map, places }

/// The Map | Places switch at the top of both pages (docs/art/m8/portrait-map.png).
/// Choosing the other page replaces this one, with no transition.
class PlacesViewSwitch extends StatelessWidget {
  const PlacesViewSwitch({required this.selected, required this.campaignId,
      required this.places, super.key});
  ...
  // SegmentedButton<PlacesViewKind>(segments: [
  //   ButtonSegment(value: map, label: Text('Map'), icon: Icon(Icons.map_outlined)),
  //   ButtonSegment(value: places, label: Text('Places'), icon: Icon(Icons.signpost_outlined))],
  //   selected: {selected}, showSelectedIcon: false,
  //   style: SegmentedButton.styleFrom(selectedBackgroundColor: colors.inverseSurface,
  //       selectedForegroundColor: colors.onInverseSurface),
  //   onSelectionChanged: (s) => Navigator.pushReplacement(context, PageRouteBuilder(
  //       transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero,
  //       pageBuilder: (_, __, ___) => s.first == map ? MapPage(...) : PlacesPage(...))))
}
```

`Key('places-view-switch')`. Full width on one page; at most 360 px in a spread.

#### 6. Tests
**File**: `client/test/map_view_test.dart` (new, pure geometry)
- `MapWorld.of`: the leftmost/topmost place sits at `mapWorldPadding`; size spans all places plus
  padding on both sides; one place gives a `2 × padding` square.
- `openingView`: a small map opens at scale 1 (not above); a large map opens at the fit scale but
  not below `mapOpeningFloor`; `minScale` ≤ the fit scale; the focus lands at the viewport centre.

**File**: `client/test/map_page_test.dart` (new; fixtures copied from `places_page_test.dart`:
`savePlace` with an `at:` position and `buildingType`, `turn`, `pump`)
- Empty campaign shows `map-empty` and no `MapMarker`.
- Three places with positions and a link: three markers with their names; one route painted
  (`find.byType(CustomPaint)` with `_RoutesPainter` via a public `debugRoutes` count, or check the
  painter's `routes.length` through `tester.widget<CustomPaint>`).
- The current place shows `You are here`; a heard-of place shows `Heard of` and its glyph is
  under an `Opacity` of 0.45.
- A hidden place is absent in player mode; present with `Hidden` after director mode is set on
  (set through `places.directorMode.set` before pumping).
- Tapping a marker opens `PlaceDetailsPage` for it; going back shows the map again, reloaded
  (a place saved while details were open appears).
- Spoken label: `tester.getSemantics(find.byKey(Key('map-place-<id>')))` matches
  `isSemantics(isButton: true, label: 'Harbour, Settlement, you are here')`.
- Touch size: `expectLater(tester, meetsGuideline(androidTapTargetGuideline))` and
  `labeledTapTargetGuideline` on a small (non-overlapping) map, at the opening view and after
  two `Zoom out` taps (markers keep their size).
- `Zoom in` raises the controller scale; `Reset view` returns to the opening matrix.
- Opening view: with the current place far from the others, its marker centre is within 1 px of
  the canvas centre.
- Unfit places: `map-ungrouped` shows; `map-unplaced` shows when a shown place has no position.
- Phone (412 × 915) and spread (1280 × 720) both build without exceptions; candlelight theme
  builds and the glyph `Image` has `color == candlelightColors.onSurface`.
- The `Places` segment replaces the map with `PlacesPage` (back then goes to the page under).
- **100 places (cheap performance guard):** build 100 places with the `busyMap` link pattern,
  run `layOutMap`, save them visible; pump the page at 412 × 915; set
  `debugOnRebuildDirtyWidget` to count rebuilt `MapMarker` elements (restore it in `addTearDown`);
  `tester.drag(find.byKey(Key('map-world')), Offset(-200, -150))` over several pumps; expect the
  controller translation to change, the scale to stay the same, zero `MapMarker` rebuilds, and
  no exceptions. Then one `Zoom in`: markers are not rebuilt either (only `Positioned`/
  `Transform`), and all 100 markers are still in the tree.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/map_view_test.dart test/map_page_test.dart test/open_book_test.dart` passes.
- [x] `pwsh tools/check.ps1` passes (fallback: `cd client; flutter test -j 2`).
- [x] `git diff main --stat -- client/pubspec.yaml` shows only asset lines (no new dependency).

#### Manual Verification:
- [ ] Windows: the map opens fitted and centred on the current place; drag, wheel zoom, zoom
      buttons and reset work; names stay readable at every zoom.
- [ ] The look matches `docs/art/m8/portrait-map.png`: parchment page, ink-brown routes, plaques,
      ring and tag on the current place, faded heard-of place.
- [ ] Night (system dark mode): glyphs are visible on the candlelight page.
- [ ] Narrator: Tab through markers; each reads name, kind and state; Enter opens details.

**Implementation Note**: After this phase passes automated checks, pause for the owner's look at
the map on Windows before Phase 5.

---

## Phase 5: Ways in, and docs

### Overview
The play-screen button, the switch on the Places page, and the docs.

### Changes Required:

#### 1. Play screen (one entry point)
**File**: `client/lib/screens/conversation_page.dart`
**Changes**: Import `map_page.dart`; add `_openMap(PlacesService places)` beside `_openPlaces`
(:281-285); add one button after Places (:346-351), using the same `places` field:

```dart
              if (widget.places case final places?)
                IconButton(
                    onPressed: controller.busy ? null : () => _openMap(places),
                    tooltip: 'Map',
                    icon: const Icon(Icons.map_outlined)),
```

No other edit to the file, so #339 can move the button with the others.

#### 2. Places page switch
**File**: `client/lib/screens/places_page.dart`
**Changes**: One import and, as the first item of `left` (:94), `PlacesViewSwitch(selected:
PlacesViewKind.places, campaignId: widget.campaignId, places: widget.places)` followed by
`SizedBox(height: StorybookSpacing.medium)`. Nothing else, to keep clear of #351.

#### 3. Tests
**File**: `client/test/places_page_test.dart` (play-screen group, :412-454)
- The `Map` button opens `MapPage`; back returns to the play screen.
- Without a places service there is no `Map` button.
- The `Map` segment on the Places page replaces it with `MapPage`.

#### 4. Docs
**File**: `docs/platform-support.md`, after the Places paragraph (:130-135):

> The map shows the same places at their laid-out positions, each with its marker and name, and
> the routes between them. It opens fitted to the page and centred on the current place. Drag
> to move it, and pinch, scroll or use the zoom buttons to zoom. The current place has a ring and
> `You are here`. Places only heard of are faded. Director mode also shows hidden places. Tap a
> place to open its page. Open the map from the play screen's `Map` button or the `Map | Places`
> switch.

**File**: `docs/decisions/ADR-011-locations-and-map.md` (Follow-up work, :109-116): add
`- #349: the Places list and place pages.` and `- #350: the map view. Done: it reads positions
saved by #348 and lays out unsaved places in memory, never saving them.` Plain, short sentences.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes (fallback: `cd client; flutter test -j 2`).
- [x] `git diff main -- client/lib/screens/conversation_page.dart` shows only the import,
      `_openMap` and the button.
- [x] `git diff main -- client/lib/screens/places_page.dart` shows only the import and the switch
      lines.

#### Manual Verification:
- [ ] Direct-mode campaign on Windows: play a turn that names and moves to a new place; open the
      map; the new place is there and is the current place.
- [ ] Switch Map → Places → Map; back goes to the play screen.
- [ ] **Android test device:** a campaign with 100 places (seed with the 100-place layout used in
      the widget test, or a long play session) pans and zooms smoothly; check with the Flutter
      performance overlay in profile mode that frames stay under 16 ms while panning.
- [ ] Android: every marker is easy to tap at the opening view and zoomed out.

---

## Testing Strategy

### Unit Tests:
- `places_service_test.dart` (map group): fog of war, routes once, current place, in-memory
  layout not saved, unfit places.
- `map_art_test.dart`: assets declared, densities, budget, glyph choice.
- `map_view_test.dart`: world and opening-view arithmetic.

### Widget Tests:
- `open_book_test.dart`: canvas page in spread and single page.
- `map_page_test.dart`: drawing, states, tap, semantics, touch-size guidelines, zoom/reset,
  switch, candlelight, the 100-place pan guard.
- `places_page_test.dart`: the `Map` button and the switch.

### Manual Testing Steps:
1. Windows release build, direct mode: play until a few places and a move exist; open the map.
2. Check fit, centring, the current ring and tag, heard-of fading, names at every zoom.
3. Turn director mode on in Places; switch to Map; hidden places show with `Hidden`.
4. Keyboard only: Tab to a marker, Enter, Esc back.
5. Narrator on: listen to two markers.
6. Android device: the 100-place pan check above.

## Performance Considerations

- Panning only changes the `InteractiveViewer` transform. The world is under a
  `RepaintBoundary`, and the scale notifier ignores pans, so markers and routes are neither
  rebuilt nor repainted. The 100-place widget test guards this.
- Zooming rebuilds only the `Positioned`/`Transform` wrappers (the marker widgets are cached), and
  repaints the routes for the new stroke width.
- `layOutMap` runs at read time only for places with no position; normally none.
- Glyph images are tiny and shared; Flutter's image cache decodes each once.

## Migration Notes

None. No schema or stored-data change. Positions laid out at read time are not saved.

## Decisions Made Autonomously

**D1. How the map gets routes (research Q1).**
- Question: Add a map-shaped read to `PlacesService`, or call `details()` for each place?
- Choice: A new `PlacesService.map()` returning `PlacesMap` (places with positions and the current
  flag, routes between shown places, an unplaced count). Each route is listed once, from the
  links each shown place holds.
- Rationale: Fog of war stays in the one service (#349 D7). One read instead of N; `details()`
  per place would reread every table each time.
- Revisit if: the map needs more than this (travel, #354); extend `PlacesMap` rather than adding a
  service.

**D2. Places with no position, and unfit places (Q2).**
- Question: Skip, list, or lay out unpositioned places? What does the map do when places do not
  fit (`LocationMapError`)?
- Choice: When places fit, run `layOutMap` over all places at read time and use the result
  without saving it. When they do not fit, draw the places that have saved positions, with no
  routes, and say how many are not on the map and that the Places list has them all.
- Rationale: The layout is pure and deterministic, so in-memory positions match what the next
  turn would save, and older campaigns still get a full map. The engine is not touched and
  nothing is written on a read. Unfit data is not trusted for routes, as in #349 D8.
- Revisit if: in-memory positions visibly jump when the next turn saves different ones; then
  save them on read through the turn engine's save path.

**D3. Nesting, scale and zoom (Q3).**
- Question: Show all kinds at once or hide children by zoom? What scale and zoom range?
- Choice: All shown places at once, none hidden by zoom. 48 logical px per map unit at zoom 1.
  Zoom range from below the fit scale up to 4. Markers are counter-scaled, so they stay 32 px
  glyphs with full names at every zoom, and zoom only spreads or gathers them.
- Rationale: The owner said names are never hidden to save room. With counter-scaled markers,
  zooming in always separates a crowded cluster (child rings are 60 px apart at zoom 1 and 240 px
  at zoom 4), and touch targets never shrink.
- Revisit if: crowded maps are unreadable even zoomed in; then consider drawing children inside
  their parent's marker until zoomed in (a design change the owner must approve).

**D4. "Fitted" and "centred on the current place" together.**
- Question: If the whole map does not fit legibly, which wins?
- Choice: Open at the scale that fits the whole map, but never above 1 and never below 0.5, and
  centre the current place (or the map's centre when there is none or it is hidden). The user
  can zoom out further, to see everything.
- Rationale: For small maps this is exactly "fitted". For large maps a full fit would pile every
  label on top of each other, so the floor keeps the area round the player readable, and
  centring on them makes that the part shown.
- Revisit if: the owner wants a strict full fit on open; set `mapOpeningFloor` to 0.

**D5. Entry points (Q4).**
- Question: An AppBar button, a Map | Places switch, or both? Which opens by default?
- Choice: Both. The play screen gets one `Map` button (`Icons.map_outlined`, tooltip `Map`) after
  `Places`, backed by the same `places` service. Both pages get a `Map | Places` segmented switch
  at the top, as in the concept art; choosing the other page replaces the current one with no
  transition. Each button opens its own page.
- Rationale: One small play-screen edit (the brief's limit) while #339 is open, and the switch
  follows the binding concept art. Replacing the route keeps back going to the play screen.
- Revisit if: #339 moves page buttons into the book (move the `Map` button with them), or the
  owner wants one combined button.

**D6. Pan and zoom inside the book (Q5).**
- Question: A new non-scrolling `OpenBook` mode, or a custom frame? Single page vs spread?
- Choice: `OpenBook.canvas(title, left, canvas, actions)`. Spread: heading and notes scroll on the
  left page, the map fills the right page. One page: heading and notes on top (scrolling on their
  own past 40% of the page), the map below filling the rest.
- Rationale: The map keeps the book frame, ribbon, Esc and actions without a second frame
  implementation, and an `InteractiveViewer` inside a `ListView` would fight it for drags.
- Revisit if: other canvases need a full-spread canvas across the spine; add that as another
  option then.

**D7. Faded, current and hidden styling, and colours (Q6).**
- Question: How to fade heard-of places without a new colour, and is the night scheme covered?
- Choice: No new colours. Heard-of: glyph at 45% opacity, routes to it at 50% alpha, an italic
  `Heard of` line; the name stays full ink. Current: a ring round the glyph and a `You are here`
  tag in `onInverseSurface` on `inverseSurface`. Hidden: `Hidden` in `tertiary` with the
  visibility-off icon. Plaques are `surfaceContainerLowest` with an `outline` border. Both
  schemes use the same roles.
- Rationale: Every text pair used is already in `storybook_theme_test.dart`, so text keeps 4.5:1
  in both schemes; only decoration is faded.
- Revisit if: the faded glyph is too faint on the device; raise the opacity, never fade the name.

**D8. Glyph size (Q7a).**
- Question: Draw all markers at 32, only buildings, or ask for 32 px re-slices?
- Choice: Every marker's glyph at 32 logical px in a 48 × 48 tap box, from the existing 24/48/72
  px images. No new art.
- Rationale: The owner asked for 32 px for buildings; one size for all keeps markers even and the
  code simple. The 72 px image covers 32 px up to 2.25 device pixel ratio; above that it is
  slightly upscaled.
- Revisit if: glyphs look soft on the Android device; ask for 32-px-canvas re-slices (32/64/96)
  and replace the files, with no code change.

**D9. Glyphs at night (Q7b).**
- Question: Do glyphs need tinting for the candlelight scheme?
- Choice: By day, draw the glyph art as is. In the candlelight scheme, draw it with
  `color: onSurface, colorBlendMode: srcIn`.
- Rationale: The glyphs are dark ink on transparent, which would vanish on the dark page. By day
  the owner reviewed them untinted.
- Revisit if: tinting floods inner detail (opaque light pixels inside a glyph); then draw a light
  halo behind the untinted glyph instead.

**D10. Places list icons (Q7c, #349 D9).**
- Question: Swap `placeKindIcon` in the Places list for the glyphs?
- Choice: No. The Places list keeps its Material icons in this issue.
- Rationale: Keeps `places_page.dart` edits to the switch only, clear of #351, and the glyphs
  are designed for the map at 32 px, not 24 px list icons.
- Revisit if: the owner wants the list to match the map; a small follow-up can use
  `MapArt.glyphFor` in `_tile`.

**D11. Widgets or painter for markers (Q8).**
- Question: Positioned widgets per marker, or decode images into a `CustomPainter`?
- Choice: Widgets for markers (`Image.asset`, `Text`, `InkWell`, `Semantics`), a `CustomPainter`
  for routes only.
- Rationale: Widgets give semantics, focus, Enter and real tap targets for free, and text layout
  for wrapping names. With the world under a `RepaintBoundary` and markers cached, 100 widgets
  cost nothing while panning.
- Revisit if: the device check shows jank at 100 places; then paint glyphs and names in one
  painter and keep invisible semantic tap boxes.

**D12. Performance verification (Q9).**
- Question: Manual device check only, or an automated perf test?
- Choice: A widget test that builds a 100-place map, pans and zooms, and asserts no marker
  rebuilds, plus the manual device check with the performance overlay. No integration perf test.
- Rationale: The rebuild check catches the regressions that would make panning slow, runs in the
  normal gate, and needs no device. `integration_test/` is desktop smoke only today.
- Revisit if: a device regression slips past the widget test; then add a profile-mode
  integration test with `FrameTiming` on Android.

**D13. Refresh while open (Q10).**
- Question: Reload after details, or when play adds places?
- Choice: Load on open, reload after returning from a details page, and a `Reload map` action.
  The view is kept on reload unless the map's extent changed.
- Rationale: Turns cannot be played while the map is open (it is a pushed route), so a load on
  open shows everything play has added. Reloading after details is cheap.
- Revisit if: #339 puts the map beside live play; then reload when a turn ends.

**D14. Credits and asset tests (Q11).**
- Question: Credit the glyphs in `art.txt`, and test them like the book art?
- Choice: Yes. A paragraph in `assets/credits/art.txt` naming `assets/images/map` (required by
  `bundled_licenses_test.dart`), a line in `docs/art/README.md`, and a new `map_art_test.dart`
  with declaration, density and a 200,000-byte budget.
- Rationale: Matches the existing asset rules; the files are about 50 KB.
- Revisit if: map art grows (terrain, layers); raise the budget then.

**D15. Director switch on the map (Q12, #349 D14).**
- Question: Does the map get its own director-mode switch?
- Choice: No. The map reads the campaign's director mode on load and shows a `DirectorOnly`
  note when it is on. The switch stays on the Places page, one tap away through the
  `Map | Places` switch, which reloads the map.
- Rationale: Keeps the map's notes short on a phone, where they share the page with the canvas.
- Revisit if: directors switch often from the map; add `DirectorModeSwitch` to the map's `left`.

**D16. Docs (Q12).**
- Question: Which docs change?
- Choice: A map paragraph in `docs/platform-support.md` after the Places paragraph; #349 and #350
  lines in ADR-011's follow-up list; an `OpenBook.canvas` bullet in
  `docs/design/storybook-theme.md`.
- Rationale: These are where #349 recorded the same kind of change.
- Revisit if: the owner prefers a separate map design doc.

**D17. Route lines.**
- Question: Straight or curved lines?
- Choice: Gentle quadratic curves, bent 8% of their length to a side fixed by the two IDs.
- Rationale: The concept art's routes curve; a small fixed bend still reads in the right
  direction and does not change between loads.
- Revisit if: curves cross markers in busy maps; use straight lines.

**D18. Current-place wording.**
- Question: The concept says `Current Place`; the Places list says `You are here`.
- Choice: `You are here` on the map too.
- Rationale: One phrase across both pages and the spoken labels.
- Revisit if: the owner wants the concept's wording; change both pages together.

**D19. A single-pointer way to zoom.**
- Question: Pinch is a multi-finger gesture; what do others use?
- Choice: `Zoom in`, `Zoom out` and `Reset view` icon actions in the book's action strip, plus
  mouse-wheel zoom from `InteractiveViewer`. The Places list remains the full non-canvas
  alternative.
- Rationale: WCAG 2.5.1 asks for a single-pointer alternative; actions follow the book's
  small-icon-button rule.
- Revisit if: the action strip gets crowded after #339; move zoom buttons onto the canvas corner.

**D20. Overlap and stacking.**
- Question: What is on top when markers overlap at low zoom?
- Choice: Stored order, heard-of under visited, the current place last (on top). No label
  dodging.
- Rationale: The current place must always be readable and tappable; label dodging would move
  names off their places.
- Revisit if: overlap at the opening view is common in real campaigns; consider raising
  `mapOpeningFloor`.

**D21. Where the glyph rule and constants live.**
- Question: Where do the asset names and the kind-to-glyph rule go?
- Choice: `client/lib/theme/map_art.dart` (`MapArt`, like `BookArt`), with `glyphFor(kind,
  buildingType)`: the building type when set, else the kind, else `other`.
- Rationale: Matches the existing art constants and their test pattern. The owner's open point
  for #344 is already answered by `Location.buildingType`.
- Revisit if: more map art arrives; keep it in this class.

**D22. Empty map.**
- Question: What does the map show with no places?
- Choice: The same text as the Places list's empty state, in place of the canvas, and the zoom
  actions disabled.
- Rationale: An empty canvas says nothing; one wording across both pages.
- Revisit if: #351/#356/#357 add other ways to add places; update both texts together.

## References

- Ticket: GitHub mthous72/AzeRPG #350 (with the owner's art-direction comment)
- Research: `thoughts/shared/research/2026-12-10-issue-350-map-view-research.md`
- Related plan: `thoughts/shared/plans/2026-12-10-issue-349-places-pages-plan.md` (D7, D9, D11,
  D14, D15)
- Concept: `docs/art/m8/portrait-map.png`; glyphs `docs/art/m8/glyphs/`; `docs/art/m8/README.md`
- ADRs: `docs/decisions/ADR-011-locations-and-map.md`, `docs/decisions/ADR-009-engine-on-device.md`
- Patterns: `client/lib/screens/places_page.dart:39-81` (load, open), `client/lib/theme/open_book.dart:500-532`
  (`_Page`), `client/test/book_art_test.dart` (asset tests), `client/test/places_page_test.dart:49-100,412-454`
  (fixtures, play screen), `client/test/engine/map_layout_test.dart:60-79` (`busyMap`)
