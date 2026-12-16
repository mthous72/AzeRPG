# Issue #804: suggested and skipped places, and the New places setting (part 1 of #788)

Model, engine, setting and service operations. No screens (#805, #806).

## Decisions

- **Storage is the existing `locations` row.** A place gets an optional `suggestion`
  (`suggested` | `skipped`), left out of the stored form while null, so places on the map are
  unchanged and no schema or bundle version changes. Suggested places are `source: play`, so
  Undo, Regenerate and snapshot restore roll them back with their turn like other play places, and
  export and import carry them. ADR-011 decision 14 records this.
- **"Not there" is one filter.** `EngineStateStore.locations` returns only places on the map, so
  every reader (map, Places list, prompt, outline, route checks, layout, editors, lorebook import,
  journal) ignores the rest with no further change. `suggestedLocations` returns them.
- **The setting is an engine rule**, `EngineRules.newPlaces` (`auto` | `ask`), stored on the
  campaign row as `engine_rules.new_places` only when `ask`. Existing and new campaigns are Auto,
  so nothing changes until #806 sets the default for new campaigns. It is read when a turn is
  applied. Engine rules also give defaults, export and restore for free.
- **Simple mode:** the engine has no notion of it, so a turn asks only when the device setting
  `advanced_features` is on (`LocalTurnStore.advancedFeaturesOn`); with it off the map is hidden and
  places are added as before.
- **`applyLocationProposals(ask:, pending:)`.** In Ask me a *new, player-visible* place is marked
  suggested, keeps its proposed parent and routes, gets no position, and is returned in
  `LocationChanges.suggested` (and `rows`). The working map holds the pending places so a name or
  a parent finds them; they leave it before the layout, and a place on the map that refers to one
  loses that reference (a hidden child of a suggested parent loses its parent). A proposal naming a
  skipped place is rejected ("the player skipped that place"); one naming a suggested place waits
  ("has not decided").
- **`applyMoveProposals(pending:)`:** a move to a suggested place adds it (with suggested parents,
  laid out, in `MoveChanges.added`); a move to a skipped place is rejected and the turn is saved.
- **`addSuggested` / `skipSuggested`** (engine, `location_suggestions.dart`) do the adding and
  skipping for both moves and `SuggestedPlaces` (service, reached as `PlacesService.suggestions`):
  add, add skipped, skip, add all, skip all, each one transaction. Add brings suggested parents,
  drops a skipped or missing parent and routes to places not on the map. Skip also skips suggested
  places inside it.
- **A decision is not kept across a restore.** A snapshot holds suggested places as they were, so
  restoring to after the turn that found a place makes an added place suggested again. Striking
  them from snapshots (as hand edits are) would delete the place on a restore instead.

## Tests

`test/engine/suggested_places_test.dart` (model, rules, Ask me, moves, add and skip),
`test/suggested_places_flow_test.dart` (turns through the provider, service, Undo and
Regenerate, restore, export and import).
