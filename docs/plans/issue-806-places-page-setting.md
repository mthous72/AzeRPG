# Issue #806: Places page suggestions, Skipped, and the New places setting (part 3 of #788)

Uses the part 1 service (#804) and the note under the turn (#805).

## Decisions

- **Suggested places** are the first section of the Places list: "Suggested places (N)", **Add all**
  / **Skip all**, and **Add** / **Skip** on each place. A place inside another suggested place
  says so; adding or skipping a place takes its suggested parent or children with it (#804), and
  the message counts them ("Skipped 2 places.").
- **Skipped places** is the last section, with **Add** on each. Both sections are absent when empty.
- **Where the setting lives per campaign:** the same `engine_rules.new_places` key (#804), read and
  written by `SuggestedPlaces.newPlaces` / `setNewPlaces`, which keep the campaign's other engine
  rules. The Engine rules editor is for D&D 5e checks and Story campaigns have none, so the setting
  has its own field (`NewPlacesField`): on the Places page (change it in play, from the next
  turn), on the new campaign page, and on the defaults page.
- **New campaigns ask.** `DefaultNewPlacesStore` (key `default_new_places`) holds the default;
  with nothing saved it is **Ask me**. Existing campaigns store nothing, so they keep adding
  automatically. A backup carries the default (value `ask` or `auto`).
- **Simple mode** (Advanced features off) hides the setting, the sections and the count, and
  creates campaigns that add places automatically.
- **The count in play:** `PlayAction.waiting`: the Places icon gets a badge and its label reads
  "Places (2 waiting)", re-read with the note (after a turn, a decision, Undo, and when the Places
  page closes).

## Tests

`test/new_places_setting_test.dart`: the sections and their count, Add, Skip, Add all, Skip all,
the Skipped list, the setting on the page (other rules kept), Simple mode, the count in play, the
default store, the defaults page, and the new campaign page. `default_engine_rules_test.dart` now
passes `Add automatically` as the default, since it is about the 5e rules.
