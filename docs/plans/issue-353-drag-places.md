# Issue #353: drag places to rearrange the map

A player moves a place on the map and it stays there. A moved place is **pinned**: the layout
leaves it where it is and arranges new places around it. A pinned place can be returned to the
automatic layout.

## Decisions

- **Pinned is a stored flag (`pinned`, default false) on the place.** A saved position alone
  cannot tell a dragged place from a laid-out one, and unpinning needs the difference. The field
  has a default, so older campaigns and exports read as unpinned and no schema version changes.
- **The layout already keeps saved positions**, so a pinned place needs no special layout case.
  The one place that cleared positions on purpose is `_finish`'s `loose` set (a place joined to
  nothing, then joined): it now skips pinned places.
- **A move lays out the whole map first**, saving places that had no position, so none shifts
  when a neighbour is pinned.
- **A drop on another place goes to the nearest free spot** (`nearestFreeSpot`, one map unit
  apart), so markers never sit on top of each other.
- **A moved place becomes the player's** (`source: player`), as every hand edit does, and is
  struck from snapshots, so no restore puts it back.
- **Dragging is touch-and-hold, then drag** on a marker. A plain drag still pans the map, so the
  two never fight over the gesture. The map's hint says so.
- **Moving without dragging:** the place page's menu has **Move on the map**, with four arrows
  (two map units a press) and, for a pinned place, **Return to the automatic layout**. The
  Places list opens that page.

## Change

- `engine/src/locations.dart`: `pinned` field and getter.
- `engine/src/map_layout.dart`: `nearestFreeSpot`.
- `engine/src/location_edits.dart`: `moveLocation` (absolute or `relative`), `unpinLocation`;
  `_finish` leaves pinned places in place.
- `services/places/place_editor.dart`: `move`, `nudge`, `unpin`.
- `screens/widgets/map_view.dart`, `screens/map_page.dart`: the drag and saving it.
- `screens/place_details_page.dart`, `screens/widgets/place_move_dialog.dart`: Move on the map.

## Tests

- `test/place_pinning_test.dart`: the engine edits, then saved across new places, a nudge and an
  unpin, and an export and import.
- `test/map_page_test.dart`: drag a marker and it is pinned; a hold with no drag moves nothing;
  move and return from the place page.

## Done when

- [x] A dragged place stays where it was put across turns, restarts and export.
