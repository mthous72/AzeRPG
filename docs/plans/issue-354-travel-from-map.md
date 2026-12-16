# Issue #354: travel from the map

A player picks a known place on the map and starts travelling there in two taps: tap the place,
then **Go here**. Play comes back with "I travel to {place}." in the action field, for the player
to edit or send. Nothing is sent and nothing moves until the turn is played; the narrator decides
what the journey involves.

## Decisions

- **Where Go here lives:** on the place's details page (#349), under its status. Tapping a map
  marker (#350) already opens that page, so map → place → Go here is two taps. No separate button
  on the marker itself: a marker has room only for its glyph and name, and a second tap target
  there would be small on a phone.
- **Only from play.** The map, the Places list and place details are also reached outside play,
  where there is no action field. They take an optional `onTravel` callback (`TravelTo`), which
  the play screen passes; without it Go here is hidden. It is passed on through the `Map | Places`
  switch and to places opened from a place's own page.
- **Not shown** for the place the player is at ("You are here"), or for a place hidden from the
  player (shown only in director mode): travelling there would reveal it.
- **Heard-of places** can be travelled to: going to a place one has only heard of is natural.
- **The action:** `I travel to {name}.`, first person like the player's other actions. It
  replaces anything already typed, since the player has just chosen where to go, with the cursor
  at its end.
- **Back to play:** `Navigator.popUntil` the play screen's own route, so the map and any place
  pages opened from it close.
- **Pre-fill for #749:** the play screen's `_prefillAction` is the one place the field is filled
  this way; #749 can reuse it.
- The map's hint says "Tap a place to read about it, or to go there" when opened from play.

## Change

- `place_details_page.dart`: `TravelTo` typedef, `onTravel`, the Go here button
  (`Key('place-go-here')`).
- `map_page.dart`, `places_page.dart`, `widgets/places_view_switch.dart`: take and pass on
  `onTravel`.
- `conversation_page.dart`: opens Map and Places with `onTravel: _travelTo`; `_travelTo` and
  `_prefillAction`.

## Tests (`test/travel_from_map_test.dart`)

- From play: Map, the place's marker, Go here. Play shows again with
  "I travel to Rusty Anchor." in the field, cursor at the end, and no turn sent.
- Go here replaces an action already typed.
- Go here shows on a place opened from play, and after switching to the Places list. It is not
  shown when the page is opened elsewhere, for the current place, or for a hidden place.

## Done when

- [x] A player can pick a known place on the map and start travelling there in two taps.
