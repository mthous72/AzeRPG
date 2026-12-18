# Issue 950: merge Map and Places into one play entry

Merge 1 of 7 under #938 (step 4 of #934).

## Approach

- `conversation_page.dart`: one `PlayAction` "Map and places" (key
  `open-places`, `Icons.explore_outlined`) replaces Places and Map in Advanced
  mode. The suggested-places count badge moves to it. Simple mode is
  unchanged (it never showed either).
- `_openPlaces` reads `PlacesService.lastView()` and opens `MapPage` (the
  default) or `PlacesPage`. `PlacesViewSwitch` records the view with
  `rememberView` when the player switches, so the entry reopens on it. The
  value is one device setting (`places_last_view`); a missing or unreadable
  value opens the map.
- Recap uses `Icons.summarize_outlined`; Send keeps the quill.
- New dot: `NewDotIds.mapAndPlaces`, listed under `newDots` in
  `whats_new.json` with a fifth line on the 0.3.0 card. `PlayAction` gains
  `firstUse`/`newDotId`: a badge on the icon, a `NewDot` on the More item and a
  dot on the More button while an item under it is new; opening clears it.

## Tests

- New `test/map_and_places_entry_test.dart`: one entry, last view,
  unreadable setting, dot clears, phone width, More dot, distinct icons.
- Updated for the merged label (`Map and places`): `play_screen_layout_test`,
  `places_page_test`, `characters_view_test`, `simple_mode_memory_test`,
  `travel_from_map_test`, `new_places_setting_test`, `whats_new_test`
  (Map and places keeps its dot when Starter quests is opened; dismiss button
  scrolled into view on the taller card).
