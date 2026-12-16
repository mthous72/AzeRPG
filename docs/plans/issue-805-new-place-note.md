# Issue #805: a note under the turn to add a new place or skip it (part 2 of #788)

Uses the part 1 service operations (#804). The Places page and the setting screens are #806.

## Decisions

- **Which places get a note:** the places the **latest turn** suggested that are still undecided
  (`SuggestedPlaces.ofLatestTurn`: suggested, `source_turn_id` equal to the latest turn's id).
  Earlier undecided places have no note, so ignoring them does not pile notes up; they stay
  suggested and wait for the Places page (#806).
- **Where:** `NewPlaceNote`, a `PlayNote` (the style of the level-up note), in the rows under the
  story, one per place, in the order the turn found them.
- **A parent only suggested:** the note reads "It is inside The Old Oak, which is added too", and
  the message after adding names the parents ("Added The Hollow to the map, with The Old Oak.").
- **Buttons:** **Add to map** and **Skip** call `suggestions.add` / `suggestions.skip`. They are
  disabled while a turn plays, like the level-up note, so the places do not change under it; they
  never block the next turn. Each has a semantic label naming the place.
- **When the note goes:** it is re-read after a turn ends, after Undo, after a Places page opened
  from play closes, and after a decision. Undo and Regenerate remove the turn's suggestions (#804),
  so its note goes with it.
- **Advanced features off:** no note (the map is hidden and turns add places themselves).
- A failure shows the message and leaves the place suggested.

## Tests

`test/play_new_place_note_test.dart` (note, add, skip, parent, earlier turns, skipped, Advanced
off, a phone at large text) and two service tests in `test/suggested_places_flow_test.dart`.
