---
date: 2026-12-10T16:05:20-05:00
researcher: mhouston-motzengineering
git_commit: 9ab69d7bedcb231e5556ccc16a00c3f72e1edfbb
branch: feat/issue-350-map-view
repository: AzeRPG
topic: "Issue #350: the map view (parchment map of discovered places, pan/zoom, tap to details)"
tags: [research, codebase, map, places, locations, map-layout, open-book, storybook-theme, m8]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #350 — the map view

**Date**: 2026-12-10T16:05:20-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 9ab69d7bedcb231e5556ccc16a00c3f72e1edfbb
**Branch**: feat/issue-350-map-view
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

Ticket #350: a map page beside the Places list (#349), drawn from the saved layout (#348). Places are
markers by kind with names; routes are lines; parchment canvas matching the storybook theme (#332);
pan/zoom with Flutter canvas + `InteractiveViewer` and no new dependency; opens fitted and centred
on the current place; current place marked, heard-of places faded, hidden places only in director
mode; tapping a marker opens its details page; semantic labels + minimum touch size; done when
discovered places appear as play adds them, tap opens details, and a 100-place map pans smoothly on
the Android test device.

Owner art direction: follow `docs/art/m8/portrait-map.png` (left spine, parchment page, ink-brown
line work); copy glyph PNGs (1x/2x/3x) to `client/assets/images/map/` and declare them in
`pubspec.yaml`; names, routes and discovery states are rendered by Flutter from campaign data;
prefer 32 logical px for building markers; names always visible; touch target stays at the minimum
size whatever the glyph size.

## Summary

- **Data source exists.** `PlacesService` (`client/lib/services/places/places_service.dart`) already
  applies fog-of-war (hidden places only when `director`), computes the current place
  (`latestPlaceId`), and owns `DirectorModeStore`. Its public `load()` returns `PlacesView` with
  `PlaceListItem{place, depth, parentName, current}` — each `place` is a full `Location` including
  `position`, `kind`, `buildingType`, `discovery`, `playerVisible`. It does **not** expose routes in
  the list view; routes are only on `details()` (`PlaceDetails.routes`). The private `_Places` holds
  the `LocationMap?` and the shown set, which is what a map would need for routes between shown
  places.
- **Layout is precomputed and saved.** `layOutMap` (`client/lib/engine/src/map_layout.dart:112`)
  positions every place (rooms/buildings too) in map units (x east, y south; link lengths near 4 /
  medium 7 / far 11; children on rings of radius `ring*1.25` around the parent). It runs only inside
  `applyLocationProposals` when a proposal sets `layOut` (`location_proposals.dart:293-297`), and
  the positions are persisted inside the `Location` JSON in the `locations` table by the device turn
  engine (`device_turn_engine.dart:439-440`). Read side: `EngineStateStore.locations(campaignId)`.
  The map only reads `Location.position`; there is no public bounds helper.
- **No canvas/pan-zoom code exists yet.** The only `CustomPainter` is `_RibbonPainter` in
  `open_book.dart:460`. No `InteractiveViewer`, `TransformationController`, `drawImage`, golden
  tests, `FrameTiming` or performance harness exist. `integration_test/` holds only desktop smoke
  tests.
- **Theme/frame.** `OpenBook.pages/flow` puts children into a per-page `ListView` (`_Page`,
  `open_book.dart:500-532`) — the book owns scrolling, so a pan/zoom canvas needs to fit inside that
  frame. Colours come from `ColorScheme` (parchment surfaces F4E8CF…, ink onSurface 2E1F12, outline
  755F44, outlineVariant C9B48C, primary oxblood 7B1E22); there is no dedicated faded/disabled
  colour. Night scheme `candlelightColors` exists.
- **Entry point.** The play screen (`conversation_page.dart`) has AppBar `IconButton`s; Places is at
  :346-351 (`Icons.place_outlined`, tooltip `Places`), pushing `PlacesPage` via `_openPlaces`
  (:281-285). The #349 plan explicitly reserved `Icons.map_outlined` for the map. The concept art
  shows a **Map | Places** segmented toggle at the top of the page.
- **Art.** 11 glyphs at 24/48/72 px in `docs/art/m8/glyphs/` (1x, `2.0x/`, `3.0x/`), matching the
  existing `assets/images/book/` resolution-variant layout and `book_art_test.dart` checks.

## Detailed Findings

### Location model (`client/lib/engine/src/locations.dart`)

- Fields (schema ~183-228): `id`, `schema_version`, `name`, `aliases`, `kind`, `building_type?`,
  `description`, `director_notes`, `parent_id?`, `visibility`, `discovery`, `position?`
  (`MapPosition{x,y}` doubles, 120-140), `links`, `source`, `source_turn_id`, `created_at`,
  `updated_at`.
- `kind`: region, settlement, building, room, wilderness, other (20-28). `building_type`: castle,
  manor, house, inn, tavern (32-39), valid only for kind=building.
- `discovery`: `visited`, `heard_of` (42-46). `visibility` default `director` (197);
  `playerVisible` true for `player` (262).
- Link `{to, direction?, distance?}` (155-159), held by one end only. Directions: 8 compass points
  (69-89); distance near/medium/far (102-107).
- `LocationMap(locations)` throws `LocationMapError` when places don't fit (495). API (511-577):
  `[id]`, `find(name)`, `parentOf`, `childrenOf`, `ancestorsOf`, `routesOf(id)` (both sides,
  direction reversed), `routeBetween`, `locations`, `isEmpty`. `LocationRoute{from,to,direction,
  distance,heldBy}` at 465.

### Map layout (`client/lib/engine/src/map_layout.dart`)

- `MapLayout layOutMap(LocationMap map)` (112). `MapLayout.map` = every place positioned;
  `MapLayout.placed` = only places positioned this run (57-66).
- Units: map units, x east, y south (8-9), rounded to 3 decimals (`_round`, 70).
- Constants (24-31): near 4, medium 7, far 11, default 4; min gap 1.0; child ring gap 1.25;
  cluster margin 6; 4 rows; cluster gap 2.
- Children go on rings around their parent (6*ring slots, radius ring*1.25, 172-190); a parent is
  placed before its children (194-200). Children with a directed sibling link go beside that sibling.
- Saved positions are never moved (113-122; test `map_layout_test.dart:323`). Deterministic.
- Bounds code exists only privately inside `unanchored()` (253-270).
- Only caller: `applyLocationProposals` (`location_proposals.dart:294`), only when `layOut` is set
  (a new place, or a place whose links changed — `location_proposals.dart:560`). So a place can have
  `position == null` if it was stored without passing through layout.

### Saved positions and current place

- `device_turn_engine.dart:439-440` writes `LocationChanges.rows` (created ∪ updated ∪ placed) with
  `EngineStateStore.locationRow` in the turn's save transaction.
- Stored in table `locations` (`EngineTables.locations`, `local_database_api.dart:80`), rows via
  `LocationRows.of/read` (95-110). Read with `EngineStateStore.locations(campaignId)`
  (`engine_state_store.dart:183`), sorted by `created_at` then id.
- `services/turns/current_place.dart`: `placeKey = 'location_id'` (5); `latestPlaceId(turns)`
  returns the last turn's `location_id` or null (11-16). Used by `places_service.dart:153,187`.

### PlacesService (`client/lib/services/places/places_service.dart`)

- `PlacesService(LocalDatabaseApi)` (129-133) builds `EngineStateStore`, `JournalService`, and
  public `directorMode` (`DirectorModeStore`, 137).
- `load(campaignId, {director})` (151-167) → `PlacesView{places, grouped, director}`;
  `PlaceListItem{place, depth, parentName, current}` (27-46). Depth-first tree order.
- `details(campaignId, placeId, {director})` (174-211) → `PlaceDetails` with `routes` (only to
  shown places, from `map.routesOf`), `inside`, `contains`, visits, journal entries. Returns null for
  unknown/hidden places.
- `_read` (214-240): throws `PlacesException` `campaign_not_found` / `campaign_invalid`; builds
  `LocationMap` and falls back to `map = null` on `LocationMapError` (the "ungrouped" case: no
  routes or parents). Shown = `director || place.playerVisible`.
- `_Places` (262-303) holds `map`, `shown`, `byId`, `shownAncestors`, `nearestParent`, `tree()`.
- Fog-of-war is defined as "a hidden place is never named… routes to it are left out" (124-127).
- The #349 plan (D7, `thoughts/shared/plans/2026-12-10-issue-349-places-pages-plan.md:583-590`)
  says the map should reuse `PlacesService` rather than add another service.

### Places pages and labels

- `PlacesPage({campaignId, places})` (`screens/places_page.dart:18`): loads director mode via
  `widget.places.directorMode.isOn` (42), then `load`; `OpenBook.pages(title: 'Places', actions:
  [refresh IconButton], left: [intro, DirectorModeSwitch, ungrouped note], right: [list])` (86-135).
  Tiles (138-161): `ExcludeSemantics(Icon(placeKindIcon))`, name, subtitle lines (kind label,
  `In <parent>`, `You are here`, `Heard of`), `DirectorOnly('Hidden from the player')`; `_open`
  pushes `PlaceDetailsPage` (75-81).
- `PlaceDetailsPage({campaignId, placeId, places})` (`screens/place_details_page.dart:22`); routes
  push further details pages (`_openPlace`, 74); entries push `JournalEntryPage` (82).
- `screens/widgets/place_labels.dart`: `placeKindLabel(kind, buildingType)` (8-23),
  `directionLabel`, `distanceLabel`, `routeLabel` (25-46), `placeKindIcon(kind)` (50-57). Plan D9/D11
  say #350 may swap `placeKindIcon` for glyphs and import these labels.
- `screens/widgets/director_mode.dart`: `DirectorModeSwitch` (uses `MergeSemantics`, :23) and
  `DirectorOnly`.

### Play-screen entry (`client/lib/screens/conversation_page.dart`)

- `final PlacesService? places` (:81, ctor :41); `main.dart:180,214` pass `services.placesService`
  (`app_services.dart:141`).
- AppBar actions (:298-356), each gated with `if (widget.x case final x?)` and disabled while
  `controller.busy`: Outline (:299), NPC state (:305), Campaign NPCs (:311), Play style (:316),
  Content limits (:324), Model (:332), Journal (:340), **Places (:346-351)**, Reload (:352).
- `_openPlaces` (:281-285) pushes `MaterialPageRoute(PlacesPage(...))`, not awaited.
- #339 (play-screen restyle) is not merged; play screen is still `Scaffold` + `AppBar`. #349 plan
  D15 (`...-349-places-pages-plan.md:649-656`): Places button "moves with the others if #339 moves
  page buttons into the book"; `Icons.map_outlined` reserved for the map. Minimal entry-point options
  visible in code: (a) another AppBar `IconButton` after Places using the same `places` service,
  (b) a Map/Places switch inside `PlacesPage`/the map page (as in the concept art), or both.

### Theme and open-book frame

- `client/lib/theme/storybook_theme.dart`: fonts IM Fell English (headings) / Spectral (body)
  (6-12, 101-109); `StorybookSpacing` small 8 / medium 12 / page 16 / large 24 (16-24);
  `StorybookRadii` 4/8/12 (27-31). Day `storybookColors` (123-160): surface F4E8CF, surfaceBright
  FBF3E0, surfaceDim DDCDAA, surfaceContainerLowest…Highest FFF9EA/F7EDD8/EFE2C6/E9DABB/E2D1AE;
  onSurface 2E1F12, onSurfaceVariant 4E3B27; outline 755F44, outlineVariant C9B48C; primary 7B1E22,
  secondary 6B4423, tertiary 2F5233; containers F0C9B8/E6CFA4/CFDDB9. Night `candlelightColors`
  (163-200). `StorybookArt` ThemeExtension with `deskTint`/`pageTint` (35-59).
- `docs/design/storybook-theme.md`: colours from `colorScheme`, no literals in screens (:43);
  text styles from `textTheme` (:44); spacing/radii constants (:45); art tints from `StorybookArt`
  (:47); new text/background pairs go into the contrast test, 4.5:1 text, 3:1 control outlines
  (:48); book owns page scrolling (:38); actions are small icon buttons with tooltips (:34).
- `client/lib/theme/open_book.dart`: `OpenBook.pages({title, left, right, actions})` (:169),
  `OpenBook.flow` (:180), `OpenBook.layoutOf(context)` (:208). `BookGeometry`: spread ≥ 720 wide
  (:130), spine 26 (:54), frame strips 34/40 (:48-51), chrome strip 48 (:136), content inset 16
  (:113-118). Each page body is a `ListView` with its own ScrollController + Scrollbar (`_Page`,
  :500-532). Frame drawn with `DecorationImage`/`Image.asset` widgets under a `RepaintBoundary`
  (:314, `_BookArt` :557-669). Only CustomPainter: `_RibbonPainter` (:438/:460).

### Assets

- `client/pubspec.yaml:32-73`: assets listed **one file per line** (fonts OFL, credits, and every
  `assets/images/book/*.webp`). No folder entries. Dependencies: flutter, flutter_secure_storage,
  http, file_picker, path, path_provider, sqflite, sqflite_common_ffi, material_ui, archive, crypto —
  no map/graph package. dev_dependencies: flutter_test, flutter_lints, integration_test,
  path_provider_platform_interface (:24-30).
- `client/assets/images/` currently has only `book/` (with `2.0x/` and `3.0x/` variant folders).
  `client/assets/credits/art.txt` is a declared credits file.
- Loading: `AssetImage` / `Image.asset` only (`open_book.dart:653,666`; `closed_books.dart:163,
  209,266`); `rootBundle` for licence text (`services/bundled_licenses.dart:24-26`). No
  `precacheImage`, no `ui.Image` decoding for canvas painting.
- `client/test/book_art_test.dart`: parses pubspec asset lines with `^\s*- (assets/\S+)\s*$` (:30);
  checks every `BookArt.all`/`ClosedBookArt.all` entry is declared and exists at 1x/2.0x/3.0x
  (:35-56); every declared `assets/images/book/` file exists (:58-64); size budget 3,000,000 bytes
  for `assets/images/book` (:12, :66-82).

### M8 art (`docs/art/m8/`)

- `README.md`: portrait concept, core and building glyph masters, 11 sliced glyphs, 24 px canvas
  with 24/48/72 px variants; 32 px review separates buildings better; keep names visible;
  `slice-glyphs.sh` rebuilds with ImageMagick; generated with OpenAI Image Generation (credit text
  at :13).
- Glyph files (each in `glyphs/`, `glyphs/2.0x/`, `glyphs/3.0x/`; RGBA PNG 24×24 / 48×48 / 72×72):
  `building.png`, `castle.png`, `house.png`, `inn.png`, `manor.png`, `other.png`, `region.png`,
  `room.png`, `settlement.png`, `tavern.png`, `wilderness.png`. Sizes 0.5–3.7 KB each (~50 KB total
  for all 33).
- Other references: `core-glyphs.png`, `building-glyphs.png`, `phone-markers-24px.png`,
  `phone-markers-32px.png`, `portrait-map.png`.
- `portrait-map.png` shows: left spine with brass studs, parchment page, a **Map | Places**
  segmented toggle at the top (Map selected, dark ink fill), markers with name labels in bordered
  parchment plaques, curved ink-brown route lines, current place drawn larger inside a circular frame
  with a dark "Current Place" tag, a heard-of place with italic "Heard of" under its label, and an
  unconnected place (no routes).
- Note: the glyphs are 24 logical px canvases; the owner prefers drawing building markers at 32
  logical px, which would scale the 1x/2x/3x images (72 px covers 32 px up to 2.25 dpr).

### Tests and patterns available to reuse

- `client/test/places_page_test.dart`: `MemoryDatabase`, `EngineStateStore`, `PlacesService`,
  `saveCampaignRows` setup (:36-47); `pump()` (:87) sets `tester.view.physicalSize` (wide 900×2400,
  narrow 400×2400, dpr 1) and wraps with `MaterialApp(theme: storybookTheme())`; `openList` (:96),
  `openDetails` (:100); semantics checks (:194-198, :265-292, :341-353); play-screen group
  (:412-454) builds `ConversationPage` with offline provider, finds `find.byTooltip('Places')`.
- `client/test/places_service_test.dart` covers the service.
- `client/test/engine/map_layout_test.dart`: `busyMap(count)` fixture (:60) used with 100 places
  (:279, :288) — a ready-made 100-place map; adding a place moves no other (:298); "layout file
  imports no Flutter" (:345).
- Semantics usage: `Semantics(` in `open_book.dart` (:310,328,347,364,399), `place_details_page.dart:
  233`, others; `ExcludeSemantics` for icons. Touch target constants: no `kMinInteractiveDimension`;
  literal 48 in `main.dart:307,334` and `open_book.dart:136`.
- `client/test/storybook_theme_test.dart`: WCAG `contrast()` helper (:14) over text colours and all
  surfaces in both schemes.
- No golden tests, no performance/frame-timing tests, `integration_test/` is desktop smoke only
  (`first_launch_test.dart`, `relaunch_test.dart`, `support/desktop_smoke.dart`).

### Docs

- ADR-011 (`docs/decisions/ADR-011-locations-and-map.md`): decisions 7 (director/heard_of
  default), 8 (kinds, building_type picks marker), 9 (layout deterministic, never moves placed),
  10 (turns propose places, layout before save), 11 (current place on turn rows; screens name it
  only when the player may know it). Follow-up list ends at #348; no #350 entry yet.
- `docs/design/future-map-and-avatar-ui.md`: fog of war without revealing director state (:33);
  MVP excludes map editing/generated maps (:72); future map layers (:21-31).
- `docs/platform-support.md`: Android arm64/armv7/x86_64 supported (:7); continuity warning text
  for map contradictions (:190-191). It has no "Places on the device" section yet (grep found none).

## Code References

- `client/lib/services/places/places_service.dart:151-167` - `load()`, list with current flag
- `client/lib/services/places/places_service.dart:174-211` - `details()`, routes to shown places
- `client/lib/services/places/places_service.dart:214-240` - `_read`, fog-of-war, LocationMap fallback
- `client/lib/services/places/places_service.dart:262-303` - private `_Places` (map, shown, byId)
- `client/lib/engine/src/map_layout.dart:24-31,57-66,112-122,172-200,253-270` - layout constants, result, entry, rings, private bounds
- `client/lib/engine/src/location_proposals.dart:292-307,560` - when layout runs and which rows save
- `client/lib/services/turns/device_turn_engine.dart:439-440,454` - saving places and turn `location_id`
- `client/lib/services/turns/current_place.dart:5-16` - `placeKey`, `latestPlaceId`
- `client/lib/services/engine_state_store.dart:174,183` - `saveLocation`, `locations`
- `client/lib/screens/places_page.dart:75-81,86-135,138-161` - navigation, book layout, tiles
- `client/lib/screens/place_details_page.dart:22,74,82` - details page ctor and pushes
- `client/lib/screens/widgets/place_labels.dart:8-57` - labels and kind icons
- `client/lib/screens/conversation_page.dart:41,81,281-285,298-356` - play-screen actions
- `client/lib/theme/open_book.dart:48-136,169-208,314,438-466,500-532,557-669` - book geometry, API, painter, pages, art
- `client/lib/theme/storybook_theme.dart:6-31,35-59,123-200` - fonts, spacing, extension, colours
- `client/pubspec.yaml:24-73` - dev deps and assets section
- `client/test/book_art_test.dart:12,30-82` - asset declaration/variant/budget checks
- `client/test/places_page_test.dart:36-47,87-100,412-454` - fixtures, pump helpers, play-screen entry test
- `client/test/engine/map_layout_test.dart:60,279,288` - `busyMap` 100-place fixture

## Architecture Documentation

- Engine (pure Dart, ADR-009) owns models, map checks and layout; services read the local database
  and apply player-visibility; screens render with `OpenBook` and `colorScheme`/`textTheme`.
- One service per feature; `PlacesService` is the single place deciding what a reader may see of
  places, including director mode.
- Play-screen pages open via AppBar `IconButton`s backed by optional services (null hides button).
- Assets: each file declared individually in pubspec, resolution variants in `2.0x/` and `3.0x/`
  subfolders, guarded by a test that checks declaration, variants and size budget; art credits in
  `assets/credits/art.txt`.
- Page content lives inside `OpenBook` per-page `ListView`s; the book handles scrolling, back/Esc,
  spread vs single page (720 px breakpoint).

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-10-issue-349-places-pages-plan.md:76-77` - #349 left the map, positions and glyph assets to #350.
- Same plan D7 (:583-590) - map reuses `PlacesService`; D9 (:601-606) - swap `placeKindIcon` for glyphs when #350 adds assets; D11 (:616-622) - map imports `place_labels.dart`; D14 (:641-647) - revisit director switch if details are opened from the map; D15 (:649-656) - `Icons.map_outlined` reserved for the map; buttons move with #339.
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md:364,373` - #339 puts the story on pages; map view needs the open-book frame.
- `thoughts/shared/research/2026-12-10-issue-349-places-pages-research.md:189,289` - asset declarations and `book_art_test` would need extending for M8 glyphs.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-349-places-pages-research.md`
- `thoughts/shared/research/2026-12-10-issue-347-current-location-research.md`
- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`

## Open Questions

1. **Routes in the list view.** `PlacesView` has no routes or `LocationMap`; the map needs routes
   between shown places. Add a map-shaped result to `PlacesService` (e.g. a `load` variant exposing
   shown routes), or call `details()` per place? Fog-of-war rules must stay in the service.
2. **Places with no position.** Layout runs only on proposals with `layOut`; how should the map
   treat a shown place whose `position` is null (skip, list "not on the map", or lay out in memory
   at read time without saving)? And the ungrouped case (`LocationMapError`): show no map, or
   markers without routes?
3. **Nesting on one plane.** Children sit on rings of radius 1.25 map units around their parent
   while links are 4–11 units, so rooms/buildings cluster tightly around settlements. Show all
   kinds at once, or hide children below a zoom level / inside a parent marker? What scale (logical
   px per map unit) and min/max zoom?
4. **Entry point while #339 is open.** Another AppBar `IconButton` (`Icons.map_outlined`, tooltip
   `Map`) beside Places, a Map | Places switch inside the book as in the concept art, or both? Which
   one opens by default?
5. **Pan/zoom inside OpenBook.** The book wraps page bodies in a scrolling `ListView`; the canvas
   needs a fixed-height or full-page area that is not inside a scroll view. Does the map page use
   `OpenBook` with a new non-scrolling page mode, or a custom page frame? Single page vs spread
   (e.g. details on the right page when wide)?
6. **Faded and current colours.** No faded/disabled colour exists in the theme; heard-of markers
   need an opacity or new scheme colour, and new text/background pairs must pass the contrast test
   (4.5:1). Night (candlelight) scheme on the map?
7. **Glyph scaling.** Glyphs are 24 px canvases (24/48/72); owner prefers 32 logical px for
   building markers. Draw all markers at 32, only buildings, or request 32-px re-slices? Do glyphs
   need tinting for the night scheme? Should `placeKindIcon` in the Places list switch to the
   glyphs (plan D9)?
8. **Image drawing on canvas.** No `ui.Image` decoding exists; draw glyphs via positioned widgets
   (`Image.asset` per marker, natural semantics/tap targets) or decode into a `CustomPainter`? This
   affects the 100-place performance target and accessibility.
9. **Performance verification.** "100-place map pans smoothly on the Android test device" has no
   existing harness (no `FrameTiming`/integration perf tests). Is a manual device check acceptable,
   or is an integration perf test wanted? `busyMap(100)` can supply data.
10. **Refresh while open.** Should the map reload after returning from a details page or when play
    adds places (Places page uses a manual reload button)?
11. **Art credits and budget.** Should the M8 glyphs be added to `assets/credits/art.txt`, and get
    their own size-budget/variant test like `book_art_test.dart`?
12. **Director switch on the map** (plan D14) and docs: add a "Places/Map" section to
    `docs/platform-support.md` and a #350 line in ADR-011 follow-up?
