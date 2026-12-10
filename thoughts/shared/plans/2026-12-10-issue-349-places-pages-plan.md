---
date: 2026-12-10
ticket: "GitHub #349 (mthous72/AzeRPG)"
branch: feat/issue-349-places-pages
research: thoughts/shared/research/2026-12-10-issue-349-places-pages-research.md
status: draft
---

# Places List and Place Details Pages (#349) Implementation Plan

## Overview

Add a Places page and a place details page, opened from the play screen and laid in the open-book
frame (#335). The list shows the places the player knows, grouped under their parent, with the
current place marked. The details page shows what is known of one place, its routes and the
journal entries played there. Director mode also shows hidden places and director notes.

## Current State Analysis

Everything the pages need is stored. Nothing reads it for a reader yet.

- `EngineStateStore.locations(campaignId)` returns the campaign's places, oldest first
  (`client/lib/services/engine_state_store.dart:183-193`).
- `LocationMap` checks the places together and answers `parentOf`, `childrenOf`, `ancestorsOf`,
  `routesOf` and `routeBetween` (`client/lib/engine/src/locations.dart:493-578`). Building one
  throws `LocationMapError` when the stored places do not fit.
- `Location.playerVisible` is the fog-of-war test (`locations.dart:262`). `discovery` is
  `visited` or `heard_of`. `directorNotes` is its own field.
- Each turn row saved with a current place holds it under `placeKey` (`location_id`,
  `client/lib/services/turns/current_place.dart:5`). `latestPlaceId(turns)` gives the current
  place. Turn rows hold an integer `sequence`.
- `JournalService.load` builds one `JournalItem` per turn and already reads `turn[placeKey]`
  (`client/lib/services/journal/journal_service.dart:110-169`). `JournalItem` does not keep the
  place ID.
- Director mode is one setting per campaign, read through a `DirectorModeStore` that each feature
  service owns (`journal_service.dart:85-89`). Pages show `DirectorModeSwitch` and mark director
  text with `DirectorOnly` (`client/lib/screens/widgets/director_mode.dart`).
- `OpenBook.pages(title:, left:, right:, actions:)` replaces Scaffold+AppBar
  (`client/lib/theme/open_book.dart:166-192`). Only `CrashReportsPage` uses it
  (`client/lib/screens/crash_reports_page.dart:61-109`).
- The play screen opens pages from AppBar `IconButton`s, each backed by an optional service
  field; a null service hides the button (`client/lib/screens/conversation_page.dart:31-86,
  269-273, 328-333`). `ConversationPage` is built in `client/lib/main.dart:171-189` and in
  `client/lib/screens/resume_campaign_page.dart:341-355`. `ResumeCampaignPage` gets its services
  from `main.dart:203-221`.

## Desired End State

- The play screen has a `Places` button (tooltip `Places`). It opens the Places page.
- The Places page lists the places the player knows, in a tree: each place under its nearest
  shown parent. The current place says `You are here`. A heard-of place says `Heard of`.
- With no places, the page says how places are added.
- Director mode on the Places page also lists hidden places, marked as director only.
- Tapping a place (or Enter on it) opens its details: kind, description, what it is inside, what
  it contains, its routes, its first and last visit, and the journal entries played there.
- A route, a parent, or a contained place opens that place's details. A journal entry opens a
  page with that entry.
- Every place, route and entry is a focusable tile with a full spoken label.
- `pwsh tools/check.ps1` passes.

### Key Discoveries:
- `LocationMap.ancestorsOf` gives ancestors nearest first (`locations.dart:535`), which is what
  "nearest shown parent" needs.
- `LocationMap.routesOf` already turns round the direction of links held by the other place
  (`locations.dart:543-568`), so routes read the right way from either end.
- `JournalService._item` reads `places[turn[placeKey]]` (`journal_service.dart:153`). Adding the
  raw ID to `JournalItem` is one line.
- `JournalPage.eventLabel` is public and static (`client/lib/screens/journal_page.dart:24`), so a
  new entry page can reuse it without editing the journal page.
- Test patterns: `journal_test.dart` (setUp :75-82, `oldTurn` :111-118, `savePlace` :394-421),
  `npc_state_page_test.dart:342-403` (open from the play screen, button absent when null),
  `open_book_test.dart` (`pumpBook`, header semantics, Tab order).

## What We're NOT Doing

- The map view (#350). No map, no positions drawn, no "show on map".
- The M8 glyph images, and adding them to `pubspec.yaml` (#350 / #335 leftovers).
- Restyling the play screen (#339) or the journal and other screens (#340). The play screen gets
  one button, one field and one push helper; `JournalPage` is not edited.
- Hand editing places (#351), travel from the map (#354), card/lorebook places (#356, #357).
- A director-mode switch on the details page. It is on the Places page only.
- Any engine (`client/lib/engine/`) change. ADR-009 keeps it pure Dart, and the pages need none.
- Named routes. Pages are pushed with `MaterialPageRoute`, like the journal.

## Implementation Approach

A new `PlacesService` (in `client/lib/services/places/`) is the one place that decides what a
reader may see of the places. It reads places, turn rows and the journal, applies fog of war and
director mode, and returns plain view objects. The screens only render those objects. This
follows `JournalService` and `NpcStateService`.

Three new screens, all in `OpenBook`: `PlacesPage`, `PlaceDetailsPage` and `JournalEntryPage`.
Display labels for kinds, building types, directions and distances live in a new screen helper.
The play screen gets one optional `places` field and one button, wired through `AppServices`,
`main.dart` and `ResumeCampaignPage`.

Phase order: service first (testable without widgets), then pages, then the play-screen entry
point and docs. The entry point is last so the parallel #339/#340 work sees the smallest, latest
diff to `conversation_page.dart`.

---

## Phase 1: Places service

### Overview
Build the read model: the shown places as a tree, the current place, and one place's details with
visits and journal entries. Add the place ID to `JournalItem`.

### Changes Required:

#### 1. Journal item keeps the place ID
**File**: `client/lib/services/journal/journal_service.dart`
**Changes**: Add `final String? placeId;` to `JournalItem` (optional constructor arg). Set it in
`_item` from the turn row. It is an ID, never shown, so it is set whatever the place's
visibility. `placeName` keeps its fog-of-war rule.

```dart
  /// The ID of the place the turn ended at, or null. Never shown: use
  /// [placeName] for what the player may read.
  final String? placeId;
...
      placeId: switch (turn[placeKey]) {
        final String id when id.isNotEmpty => id,
        _ => null,
      },
```

#### 2. Places service and its view objects
**File**: `client/lib/services/places/places_service.dart` (new)
**Changes**:

```dart
/// A campaign's places could not be shown. [message] is safe to show.
class PlacesException implements Exception {
  const PlacesException(this.message, {required this.code});
  static const campaignNotFound = 'campaign_not_found';
  static const campaignInvalid = 'campaign_invalid';
  final String message;
  final String code;
}

/// One place in the list, at its depth in the tree.
class PlaceListItem {
  const PlaceListItem({required this.place, required this.depth,
      required this.parentName, required this.current});
  final Location place;
  final int depth;           // 0 at the top level
  final String? parentName;  // the nearest shown parent, for the spoken label
  final bool current;
}

/// The Places list of a campaign.
class PlacesView {
  const PlacesView({required this.places, required this.grouped,
      required this.director});
  final List<PlaceListItem> places; // depth-first, each level oldest first
  /// False when the stored places do not fit together (LocationMapError):
  /// the list is flat and details have no parents, contents or routes.
  final bool grouped;
  final bool director;
}

/// A route from a place, with the place at the other end.
class PlaceRoute {
  const PlaceRoute({required this.to, this.direction, this.distance});
  final Location to;
  final String? direction; // CompassDirection value, read from this place
  final String? distance;  // LinkDistance value
}

/// What a reader may know of one place.
class PlaceDetails {
  final Location place;
  final bool current;
  final bool grouped;
  final List<Location> inside;    // shown ancestors, nearest first
  final List<Location> contains;  // shown places whose nearest shown parent is this one
  final List<PlaceRoute> routes;  // only to shown places
  final int? firstVisit;          // turn sequence, or null
  final int? lastVisit;
  final List<JournalItem> entries; // turns that ended here, oldest first
}

class PlacesService {
  PlacesService(LocalDatabaseApi database)
      : _database = database,
        _state = EngineStateStore(database),
        _journal = JournalService(database),
        directorMode = DirectorModeStore(database);

  /// Each campaign's director mode: whether the Places pages also show
  /// hidden places and director notes.
  final DirectorModeStore directorMode;

  Future<PlacesView> load(String campaignId, {bool director = false});

  /// Null when the place is gone, or hidden and [director] is not set.
  Future<PlaceDetails?> details(String campaignId, String placeId,
      {bool director = false});
}
```

Rules inside the service (each one a private helper, each one tested):

- **Campaign**: `_database.get('campaigns', id) == null` throws `campaignNotFound`, as the
  journal does. Places that cannot be read (`EngineValueError`/`TypeError` from
  `_state.locations`) throw `campaignInvalid` with the message "This campaign's places could not
  be read."
- **Shown set**: every place when `director`, else those with `playerVisible`.
- **Map**: `try { LocationMap(all) } on LocationMapError { map = null }`. With no map, `grouped`
  is false: the list is the shown places, oldest first, depth 0; details have empty `inside`,
  `contains` and `routes`.
- **Nearest shown parent**: the first of `map.ancestorsOf(place)` that is shown, else none
  (top level). `inside` is every shown ancestor, nearest first.
- **Tree order**: top-level places in stored order, each followed depth-first by the places whose
  nearest shown parent it is, in stored order.
- **Routes**: `map.routesOf(id)`, kept only when the other end is shown, mapped to `PlaceRoute`
  with `map[route.to]!`.
- **Turns**: `listCampaignItems('turns', campaignId)`, keep rows with a String `id` and int
  `sequence`, sort by `sequence` (as `journal_service.dart:131-134`).
- **Current place**: `latestPlaceId(turns)`; `current` is true only for that place, and only when
  it is shown.
- **Visits**: `firstVisit`/`lastVisit` are the smallest and largest `sequence` of turns whose
  `turn[placeKey] == placeId`.
- **Entries**: `_journal.load(campaignId, director: director)`, filtered on `item.placeId ==
  placeId`. A `JournalException` here gives no entries (entries are extra, like outlines in the
  journal).
- **Hidden place asked for in player mode**: `details` returns null; the page says the place is
  not known.

#### 3. Display labels
**File**: `client/lib/screens/widgets/place_labels.dart` (new)
**Changes**: Pure functions from wire values to short English, with a fallback for unknown
values. Not in the engine.

```dart
/// What a place is: its building type when it has one, else its kind.
String placeKindLabel(String kind, String? buildingType) => switch (buildingType) {
      BuildingType.castle => 'Castle', BuildingType.manor => 'Manor',
      BuildingType.house => 'House', BuildingType.inn => 'Inn',
      BuildingType.tavern => 'Tavern',
      _ => switch (kind) {
          LocationKind.region => 'Region', LocationKind.settlement => 'Settlement',
          LocationKind.building => 'Building', LocationKind.room => 'Room',
          LocationKind.wilderness => 'Wilderness', _ => 'Place',
        },
    };

/// "north-east" for `north_east`.
String directionLabel(String direction) => direction.replaceAll('_', '-');

String distanceLabel(String distance) => switch (distance) {
      LinkDistance.near => 'near', LinkDistance.medium => 'a fair way',
      LinkDistance.far => 'far', _ => distance,
    };

/// One line for a route: "North-east, near", "Far", or "Direction not known".
String routeLabel(String? direction, String? distance);

/// A Material icon per kind, so the list reads at a glance. The name is
/// always shown beside it.
IconData placeKindIcon(String kind);
```

Icons: region `Icons.public`, settlement `Icons.location_city`, building `Icons.home_work_outlined`,
room `Icons.meeting_room_outlined`, wilderness `Icons.forest_outlined`, other `Icons.place_outlined`.

### Success Criteria:

#### Automated Verification:
- [x] New `client/test/places_service_test.dart` passes: `cd client; flutter test test/places_service_test.dart`
- [x] `client/test/journal_test.dart` still passes unchanged.
- [x] `pwsh tools/check.ps1` passes (fallback: `cd client; flutter test -j 2`).
- [x] No import of `package:flutter` or `services/` under `client/lib/engine/` (unchanged; engine not touched).

#### Manual Verification:
- [ ] None for this phase (no UI).

**Implementation Note**: After this phase passes its automated checks, continue to Phase 2.

---

## Phase 2: Places pages in the open book

### Overview
Three screens that render the service's objects in `OpenBook`.

### Changes Required:

#### 1. Places list
**File**: `client/lib/screens/places_page.dart` (new)
**Changes**: `PlacesPage({required campaignId, required PlacesService places})`. State loads
`directorMode.isOn` then `places.load`, as `JournalPage._load` does
(`journal_page.dart:49-84`), with the same error handling (`PlacesException.message`, else
`describeFailure`).

```dart
OpenBook.pages(
  title: 'Places',
  actions: [IconButton(tooltip: 'Reload places', icon: Icon(Icons.refresh), ...)],
  left: [
    Text('The places your story has reached or heard of. Open one to read '
        'about it, its routes and the turns played there.'),
    SizedBox(height: StorybookSpacing.medium),
    DirectorModeSwitch(value: _director, onChanged: _setDirector,
        reveals: 'places hidden from the player and their director notes'),
    if (!view.grouped)
      Text('Some places do not fit together, so they are listed without '
          'grouping or routes.', key: Key('places-ungrouped')),
  ],
  right: [ loading / error / empty / tiles ],
)
```

- **Empty** (`Key('places-empty')`): "No places yet. Places are added as you play: when the
  story names a place or moves to one, it appears here."
- **Tile** per `PlaceListItem`: `ListTile(key: Key('place-${id}'))`, indented by
  `depth * StorybookSpacing.page` (left content padding), leading `ExcludeSemantics(Icon(placeKindIcon))`,
  title the name, subtitle lines joined with `\n`:
  `placeKindLabel(...)`, `In <parentName>` when depth > 0, `You are here` when current,
  `Heard of` when `discovery == heard_of`. When hidden (director mode only), a
  `DirectorOnly('Hidden from the player')` below the subtitle. `onTap` pushes
  `PlaceDetailsPage`.
- ListTile is focusable and activates on Enter/Space, so keyboard and screen readers reach each
  place. The "In <parent>" line gives screen readers the grouping that indentation shows.

#### 2. Place details
**File**: `client/lib/screens/place_details_page.dart` (new)
**Changes**: `PlaceDetailsPage({required campaignId, required placeId, required PlacesService places})`.
Loads `directorMode.isOn` and `places.details`. Title is the place name once loaded (`Place`
while loading or when not found).

- **Left page**: kind line; status lines (`You are here`, `Heard of` or `Visited`); description
  (or "Nothing is written about this place yet."); director notes in `DirectorOnly` when director
  and non-empty; `Hidden from the player` in `DirectorOnly` when hidden; section `Inside` (tiles
  for each `inside` place, nearest first) and section `Contains` (tiles); section `Visits`:
  `First visit: turn N` and `Last visit: turn M`, or `Not visited yet` for a heard-of place with
  no turn, or `No turn on record ends here` for a visited place with no turn.
- **Right page**: section `Routes`: a tile per route, key `place-route-<toId>`, title the other
  place's name, subtitle `routeLabel(direction, distance)`, spoken as
  "Route to <name>, <route label>". Empty: "No known routes." Section `Journal`: a tile per
  entry, key `place-entry-<turnId>`, leading the turn number, title the entry title. Empty: "No
  turns have been played here yet."
- Section headings are `Semantics(header: true)` with `titleMedium`, as the journal's scene
  headings.
- Tapping an inside/contains/route tile pushes another `PlaceDetailsPage`. Tapping an entry pushes
  `JournalEntryPage`.
- When `details` returns null: `Text('This place is not known to the player.', key:
  Key('place-unknown'))`.

#### 3. One journal entry
**File**: `client/lib/screens/journal_entry_page.dart` (new)
**Changes**: `JournalEntryPage({required JournalItem item})`, no service.
`OpenBook.flow(title: 'Turn ${item.sequence}', children: [...])`: the title, `Place: ...`,
`Act · Scene`, `Beat: ...`, `JournalPage.eventLabel(...)`, the summary, and each director note in
`DirectorOnly`. Same wording as the journal tile (`journal_page.dart:156-176`).

#### 4. Styling rules
All colors from `Theme.of(context).colorScheme`, text styles from `textTheme`, gaps from
`StorybookSpacing` (`docs/design/storybook-theme.md:40-46`). Only existing color pairs are used
(`onSurface`, `onSurfaceVariant`, `tertiary` on the page), so the contrast test needs no new
pair. If a new pair is used, add it to `client/test/storybook_theme_test.dart`.

#### 5. Widget tests
**File**: `client/test/places_page_test.dart` (new). Pump pages with `storybookTheme()` at 900x2400
(spread) and 400x2400 (single page), as `open_book_test.dart:20-33`.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/places_page_test.dart` passes.
- [x] `pwsh tools/check.ps1` passes (fallback: `flutter test -j 2`).
- [x] `flutter analyze` reports nothing new; `dart format` leaves no diff.

#### Manual Verification:
- [ ] On Windows at a wide window, the list and details show as a two-page spread; at a narrow
      window, as one page.
- [ ] Tab moves through every place tile; Enter opens it; Esc and the ribbon go back.
- [ ] Narrator (or TalkBack) reads each place with its kind, parent and status, and each route as
      "Route to ...".
- [ ] Candlelight (dark) theme text is readable on every new line.

**Implementation Note**: After this phase passes its automated checks, pause for manual
confirmation before Phase 3.

---

## Phase 3: Play-screen entry point, wiring and docs

### Overview
Open the Places page from the play screen. Keep the play-screen diff to one field, one helper and
one button.

### Changes Required:

#### 1. App services
**File**: `client/lib/services/app_services.dart`
**Changes**: beside `journalService` (:137):

```dart
  /// Reads each campaign's places.
  late final PlacesService placesService = PlacesService(database);
```

#### 2. Play screen
**File**: `client/lib/screens/conversation_page.dart`
**Changes**: only these three additions.

```dart
  /// Opens the campaign's places. Null hides it.
  final PlacesService? places;   // + `this.places,` in the constructor

  void _openPlaces(PlacesService places) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            PlacesPage(campaignId: widget.campaignId, places: places)));
  }

              // right after the Journal button
              if (widget.places case final places?)
                IconButton(
                    onPressed: controller.busy ? null : () => _openPlaces(places),
                    tooltip: 'Places',
                    icon: const Icon(Icons.place_outlined)),
```

#### 3. Constructors that build the play screen
**Files**: `client/lib/main.dart` (`_openConversation` :171-189 and `_openResume` :203-221),
`client/lib/screens/resume_campaign_page.dart` (new optional `places` field beside `journal`
:63-65, passed on at :341-355).
**Changes**: pass `places: services.placesService` / `places: widget.places`.

#### 4. Tests
**File**: `client/test/places_page_test.dart`: add a `play screen` group modeled on
`npc_state_page_test.dart:342-403`: tap `find.byTooltip('Places')`, see the page, `pageBack`;
with no service, `find.byTooltip('Places')` finds nothing.
If `client/test/app_services_test.dart` or `page_services_test.dart` lists services per page,
add `placesService` there too.

#### 5. Docs
**File**: `docs/platform-support.md`, after the current-place paragraph (:122-128). Plain, short
sentences:

> The Places page lists the places the player knows, each under the nearest place it is inside
> that the player also knows. It marks the current place and places only heard of. A place's
> page shows its kind, description, what it is inside and contains, its routes to known places,
> its first and last visit as turn numbers, and the turns that ended there. Director mode also
> shows hidden places and their director notes. When the stored places do not fit together, the
> list is flat and has no routes.

**File**: `docs/design/storybook-theme.md:29`: name the Places pages beside `CrashReportsPage` as
users of `OpenBook`.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes (fallback: `cd client; flutter test -j 2`).
- [x] `git diff main -- client/lib/screens/conversation_page.dart` shows only the import, field,
      constructor arg, `_openPlaces` and the button.
- [x] `git diff main -- client/lib/screens/journal_page.dart` is empty.

#### Manual Verification:
- [ ] In a direct-mode campaign, play a turn that names and moves to a place; open Places from the
      play screen; the place shows with `You are here`.
- [ ] Open the place; its journal entry is listed; open the entry; go back twice to the list.
- [ ] Turn director mode on in Places; a hidden place appears marked; the journal and NPC state
      pages also show director mode on (shared setting).
- [ ] A new campaign shows the empty text.

---

## Testing Strategy

### Unit Tests (`places_service_test.dart`):
Seed with `MemoryDatabase`, `saveCampaignRows`, `EngineStateStore.saveLocation` (a `savePlace`
helper like `journal_test.dart:394-421` with `visible`, `discovery`, `parent`, `links`) and turn
rows written directly (`oldTurn`-style, with `location_id`).
- Unknown campaign throws `PlacesException.campaignNotFound`.
- No places gives an empty view.
- Player mode hides `director` places; director mode shows them.
- A visible room in a hidden building in a visible town lists under the town (depth 1, parent
  name the town). With no shown ancestor it is top level.
- Tree order: parents before children, siblings oldest first.
- Current place: the latest turn's `location_id`; not marked when hidden in player mode.
- Routes: held and reverse links both appear, direction turned round; routes to hidden places
  are left out in player mode and kept in director mode.
- Visits: first/last from `sequence`; null when no turn names the place (visited by proposal or
  pre-#347 turns).
- Entries: only turns whose `location_id` is the place, oldest first; `JournalItem.placeId` is
  set.
- `details` of a hidden place in player mode is null; of an unknown ID is null.
- Unfit places (two places sharing a name, saved directly) give `grouped: false`, a flat list,
  and details with no routes.

### Widget Tests (`places_page_test.dart`):
- Empty state text (`places-empty`).
- Tiles in tree order; current and heard-of lines; hidden marked with `DirectorOnly` only in
  director mode.
- Director switch (`Key('director-mode')`) saves and reloads (as `journal_test.dart:535-563`).
- Tap place opens details; tap route opens the other place; tap entry opens `JournalEntryPage`.
- Title semantics: `isSemantics(isHeader: true, namesRoute: true)` on `Places` and the place name.
- Section headings are headers. Route tile semantics label contains "Route to".
- Tab reaches every place tile in order (pattern in `open_book_test.dart:421-457`).
- Single-page layout at 400 px still shows the list after the intro.
- Ungrouped note shows when places are unfit.
- Play screen: `Places` button opens the page; absent when the service is null.

### Manual Testing Steps:
1. Windows release build, direct mode: play until two places exist and a move happens.
2. Open Places, check grouping, `You are here`, `Heard of`.
3. Keyboard only: Tab, Enter, Esc through list, details, route, entry.
4. Narrator on: listen to one place tile, one route, one entry.
5. Toggle director mode; check hidden places and notes appear and are marked.

## Performance Considerations

`details` reads all places, all turn rows and the journal for one place. A campaign has at most a
few hundred turns, and the journal page already reads the same rows, so this is acceptable. No
caching.

## Migration Notes

None. No schema change, no stored data change. `JournalItem.placeId` is an in-memory field.

## Decisions Made Autonomously

**D1. Hidden parent of a visible place.**
- Question: In player mode, where does a visible place go when its parent is hidden? Does
  "inside" skip hidden ancestors?
- Choice: It lists under its nearest shown ancestor, or at the top level when none is shown. The
  "Inside" section lists only shown ancestors, nearest first.
- Rationale: Fog of war never names a hidden place. Grouping under the nearest known place keeps
  the tree as useful as possible without leaking anything.
- Revisit if: players find a room listed under a town confusing; then show an unnamed "somewhere
  in <town>" step instead.

**D2. Routes to hidden places.**
- Question: In player mode, is a route whose other end is hidden shown?
- Choice: Left out entirely. Director mode shows it.
- Rationale: A route to an unnamed place still tells the player a hidden place exists. That is
  the plain reading of fog of war, and it matches how hidden places are never mentioned in turns.
- Revisit if: the design wants "a path leads north to somewhere unknown" as a hook.

**D3. "Heard of" places.**
- Question: Are heard-of places openable, and do their routes show?
- Choice: Yes. They are listed with `Heard of`, open like any place, and show routes to shown
  places. Visits say `Not visited yet`.
- Rationale: Visibility, not discovery, is the fog-of-war rule in the model. The player was told
  about the place, so what was told is theirs to read.
- Revisit if: heard-of places should show only their name; then filter description and routes on
  `discovery` in the service.

**D4. First and last visit.**
- Question: Turn numbers or dates? What if a visited place has no turn row naming it?
- Choice: Turn numbers (`First visit: turn N`), from the min and max `sequence` of turn rows whose
  `location_id` is the place. A visited place with none says `No turn on record ends here`; a
  heard-of place with none says `Not visited yet`.
- Rationale: The journal numbers turns the same way, so the numbers match the entries listed
  below them. Dates of a few minutes apart add nothing. The `location_id` rows are the only
  record of where the story was.
- Revisit if: campaigns span many sessions and players want dates; `created_at` is on the rows.

**D5. Following a journal entry.**
- Question: List entries inline, open the journal at the entry, or open a filtered journal?
- Choice: List the entries on the details page (from `JournalService`, via a new
  `JournalItem.placeId`). Tapping one opens a new `JournalEntryPage` that shows that entry in
  full.
- Rationale: Opening the journal at an entry needs scroll-to support in `JournalPage`, which
  #340 is restyling in parallel. A small entry page gives a real "follow" with no edit to the
  journal page.
- Revisit if: #340 lands with a way to open the journal at a turn; then point entry taps there
  and drop `JournalEntryPage`.

**D6. Frame mismatch.**
- Question: Is it fine that the new pages use `OpenBook` while the play screen and journal are
  still Scaffold screens?
- Choice: Yes. The new pages use `OpenBook.pages` / `OpenBook.flow`.
- Rationale: The design doc says new list/details screens use the book, and #339/#340 will move
  the others. Building them on Scaffold now would only be rewritten later.
- Revisit if: the mixed look is judged too jarring before #339/#340 land.

**D7. New service or extend the journal.**
- Question: Add a `PlacesService`, or extend `JournalService`?
- Choice: A new `PlacesService` in `client/lib/services/places/`, with its own
  `DirectorModeStore` and an internal `JournalService` for entries. `JournalService` only gains
  `JournalItem.placeId`.
- Rationale: Matches the one-service-per-feature pattern (journal, NPC state, outlines), keeps
  fog-of-war rules for places in one place, and keeps the journal file diff to two lines.
- Revisit if: #350's map needs the same view; then the map reuses `PlacesService` rather than
  adding another.

**D8. Unfit stored places.**
- Question: When `LocationMap` throws, show an error or the raw list?
- Choice: Show the shown places as a flat list, with a note that they are listed without
  grouping or routes. Details show their own fields, visits and entries, with no Inside,
  Contains or Routes.
- Rationale: The ticket's goal is that a player can read any place. A flat list still allows
  that, while parent and link data that does not check out is not trusted.
- Revisit if: unfit places turn out to need a repair flow; that belongs with hand editing (#351).

**D9. Glyphs.**
- Question: Use the M8 kind/building glyphs?
- Choice: No. Use one Material icon per kind, always beside the name and kind text.
- Rationale: The glyphs are not client assets yet, and adding them belongs to #350 / #335
  leftovers. The art README itself says to keep names visible.
- Revisit if: #350 adds the glyph assets; then swap `placeKindIcon` for them.

**D10. Empty-state text.**
- Question: How does the empty state say places are added?
- Choice: "No places yet. Places are added as you play: when the story names a place or moves to
  one, it appears here."
- Rationale: Turns are the only way places are added today (#346). It does not promise imports
  or hand editing, which are not built.
- Revisit if: #351, #356 or #357 land; then mention adding by hand or by import.

**D11. Display labels.**
- Question: Where do display labels for kinds, building types, directions and distances live?
- Choice: In a new client helper, `client/lib/screens/widgets/place_labels.dart`, with a fallback
  for unknown values. The engine keeps wire values.
- Rationale: Labels are presentation. ADR-009 keeps the engine pure and the wire values are
  shared with prompts and storage.
- Revisit if: the map (#350) or editor (#351) need the same labels; they import this file.

**D12. How the list shows grouping.**
- Question: A separate spread with list on the left and details on the right, or a list that
  pushes a details page?
- Choice: The list page has the intro and director switch on the left and the list on the right.
  Details is its own pushed page. Following a route pushes another details page.
- Rationale: Pushing works the same on one page and two, keeps back/Esc behaviour simple, and
  matches how the app already opens pages. A master-detail spread would need two layouts.
- Revisit if: the spread feels empty on wide screens; then show the selected place on the right
  page when `OpenBook.layoutOf(context)` is a spread.

**D13. Spoken grouping.**
- Question: How does a screen reader learn the grouping that indentation shows?
- Choice: Each nested tile's subtitle has `In <nearest shown parent>`.
- Rationale: Indentation is not announced. A text line is read by every screen reader with no
  custom semantics.
- Revisit if: users find the line redundant on screen; then move it into a `Semantics` label only.

**D14. Director mode on the details page.**
- Question: Should the details page have its own director switch?
- Choice: No. It reads the campaign's director mode when it opens. The switch is on the Places
  page.
- Rationale: One switch per feature keeps the details page short. The setting is shared, so a
  details page always agrees with the list it came from.
- Revisit if: players open details from elsewhere (for example the map) and need the switch there.

**D15. Play-screen entry point.**
- Question: What button, and where?
- Choice: An AppBar `IconButton`, tooltip `Places`, `Icons.place_outlined`, right after
  `Journal`, disabled while a turn is playing. It is backed by an optional `places` field; null
  hides it. Not added to `ResumeCampaignPage`'s own row.
- Rationale: Same convention as every other play-screen page, and the smallest diff while #339
  restyles the screen. `Icons.map_outlined` is left for the map (#350).
- Revisit if: #339 moves page buttons into the book; then the Places button moves with them.

**D16. Hidden places in director mode.**
- Question: How are hidden places marked?
- Choice: A `DirectorOnly('Hidden from the player')` line on the tile and the details page;
  director notes in `DirectorOnly` too.
- Rationale: Uses the existing marker, so it reads like every other director-only text.
- Revisit if: the design adds a distinct hidden-place style.

**D17. Read errors.**
- Question: What if the places or the journal cannot be read?
- Choice: An unknown campaign or unreadable places throw `PlacesException`, shown with a Try
  again button like the journal. A journal that cannot be read gives no entries; the place still
  shows.
- Rationale: Places are the point of these pages, so failing to read them is an error. Entries
  are extra.
- Revisit if: `locations()` starts throwing for a single bad row (today it drops it).

## References

- Ticket: GitHub mthous72/AzeRPG #349
- Research: `thoughts/shared/research/2026-12-10-issue-349-places-pages-research.md`
- Related plans: `thoughts/shared/plans/2026-12-10-issue-347-current-location-plan.md`,
  `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md`,
  `thoughts/shared/plans/2026-12-10-issue-346-location-proposals-plan.md`
- ADR: `docs/decisions/ADR-011-locations-and-map.md`, `docs/decisions/ADR-009-engine-on-device.md`
- Patterns: `client/lib/screens/crash_reports_page.dart:61-109` (OpenBook),
  `client/lib/screens/journal_page.dart:49-187` (load, director switch, tiles),
  `client/lib/services/journal/journal_service.dart:81-183` (service shape),
  `client/test/npc_state_page_test.dart:342-403` (open from play screen)
