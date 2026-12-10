---
date: 2026-12-10
author: mhouston-motzengineering
ticket: "GitHub #351 (mthous72/AzeRPG)"
branch: feat/issue-351-edit-places
research: thoughts/shared/research/2026-12-10-issue-351-edit-places-research.md
status: draft
---

# Correct the map by hand (#351) Implementation Plan

## Overview

The player can fix the places of a campaign by hand, from the Places pages (#349):
edit a place, merge two places, add a place, add or remove a route, and remove a place.
Every edit goes through the engine's place checks (#344). Hand edits must also survive
a snapshot restore (#345). That is the hard part, and most of this plan's design is about it.

"Done when" from the ticket: a player can fix a duplicated place by merging it, and an
offline campaign can build a map by hand.

## Current State Analysis

- All place rules are in `client/lib/engine/src/locations.dart`. Writers build a new
  `LocationMap` from the changed list (`location_proposals.dart:251-261`).
- `LocationSource.player` exists (`locations.dart:59-60`), but nothing creates it yet.
- Only `play` places roll back (`locations.dart:283`, `local_database_api.dart:124-127`).
- Snapshots are taken only after turns (`local_turn_store.dart:99-114`). A hand edit made
  between turns is in no snapshot.
- A restore deletes the play places, then reinserts the snapshot's place rows **by id with
  replace** (`local_database_io.dart:407-423`; `memory_database.dart:83-95`). So a snapshot
  copy of a place overwrites the current row with that id, whatever its source is now.
- So today, any restore (the latest one too) would undo a hand edit to a play place,
  bring back a removed or merged play place, and can cause a `name_taken` clash with a
  merge alias. A clash breaks every place reader (research, "What a failed name check does").
- `LocalChanges` (`local_database_api.dart:38-57`) can clear a campaign and put rows. It
  **cannot delete a row**. There is no delete API on `LocalDatabaseApi` at all.
- `PlacesService` (`services/places/places_service.dart`) is read-only. The pages
  (`screens/places_page.dart`, `screens/place_details_page.dart`) have only a Reload action.
- Turn payloads are plain maps. The place is `location_id` (`turns/current_place.dart:5`).
  Journal entries read their place from the turn, so re-pointing turns re-points the journal.
- Location proposals change kind, description and parent only on `play` places
  (`location_proposals.dart:383,417,517`). A non-play place keeps its own details; play
  may still add aliases and links, reveal it and mark it visited.
- `layOutMap` places only places with no position (`map_layout.dart:112`). A place added
  with no parent or route lands in a cluster east of the map and stays there.
- This worktree is at `9eaad2e`. `main` is at `2520eef` (#340 merged). #340 did not touch
  the Places pages, but it did change `campaign_cast_page.dart` and `open_book.dart`.

## Desired End State

- On a place's page the player can **Edit** it (name, other names, kind, building type,
  description, parent), **Add a route**, **Remove a route**, **Merge** another place into it
  and **Remove** it. On the Places page the player can **Add a place**.
- Each edit is checked by the engine and saved in one transaction.
- A place the player edits or adds becomes the player's (`source: player`). It is then
  never rolled back by a restore, and play no longer changes its kind, description or parent.
- A place that a hand edit removes, merges away or makes the player's is taken out of
  every snapshot of the campaign. So no restore, the latest included, can bring back an
  old copy of it. The restore code is not changed.
- A merge re-points turns (`location_id`), other places' parents and routes, and scenes in
  the latest outline and the outline in play. The merged place's name and other names become
  other names of the kept place.
- A remove clears `location_id` on the turns that ended there. Their text stays.
- New places and new routes are laid out and their positions saved in the same transaction.
- No database schema change, no bundle format change, no upgrade fixture.

Verify with `pwsh tools/check.ps1`, plus the manual steps under Testing Strategy.

### Key Discoveries

- `locationProblems` (`locations.dart:381-437`) gives `(code, locationId, otherId)` per
  problem. That makes a "no new problem" rule easy to check (D9).
- `withoutMissingReferences` (`locations.dart:445-462`) already does what Remove needs for
  other places' parents and links. It returns unchanged places as the same object.
- `routesOf(...).heldBy` (`locations.dart:487-489`) names the one record to change for a route.
- `SnapshotState` (`local_database_api.dart:163-238`) keeps place rows under
  `state.locations`, each with row id `<campaign>:<location id>`.
- Snapshot play places are always a subset of the current play places, by id, with the same
  or fewer names and aliases. Play never renames, never deletes a place and never drops an
  alias. So once hand-touched places are taken out of all snapshots, a restore cannot cause
  a name clash or a doubled link. This is why the restore code can stay as it is (D1).
- `engine_state_store_test.dart:92-97` runs the same cases on the device database and on
  `MemoryDatabase`. Use that pattern for parity.
- Edit dialog pattern: `outline_review_page.dart` `_edit` (`:216-230`) and
  `_BeatEditDialog` (`:638-698`). Confirm pattern: `campaign_cast_page.dart` `_remove`.
  Labels: `screens/widgets/place_labels.dart`.

## What We're NOT Doing

- Setting scene `location_id`s (#352). We only re-point ones that exist.
- Setting the current place by hand, offline or not (D7).
- Dragging places on the map, or any manual position edit (#353).
- Editing visibility, discovery or director notes (D8).
- Changing `restoreCampaignTo`, the snapshot format or the bundle format (D1, D12).
- Handling the bundle import "Merge" mode that can bring back a merged place (D11).
- Rewriting outline copies inside snapshots, or older outline versions (ticket text).
- Locking out a turn that is being played while an edit is saved (D13).
- Changes to the map page (`map_page.dart`, `map_view.dart`) beyond what reloading gives.

## Implementation Approach

1. A pure engine module does every edit on a list of places and says what changed.
2. The storage layer gets row deletes in `LocalChanges` (device database and test double).
3. A `PlaceEditor` service turns an engine result into one `applyChanges`: place rows,
   deleted place rows, rewritten turns, rewritten outlines and rewritten snapshots.
4. The pages call the service through `PlacesService.editor` and reload.
5. Docs: ADR-011 gets decision 12, and `data-model.md` gets the hand-edit rules.

---

## Phase 1: Engine edits (pure Dart)

### Overview

Sync with `main`, then add `client/lib/engine/src/location_edits.dart` with one function per
edit. No I/O. Export it from `client/lib/engine/engine.dart`.

### Changes Required

#### 0. Sync the branch

Merge `origin/main` into `feat/issue-351-edit-places` before any code change (use the
mthous72 token, see project memory). Run `pwsh tools/check.ps1` once to get a clean base.

#### 1. The result type

**File**: `client/lib/engine/src/location_edits.dart` (new)

```dart
/// What one hand edit changed (#351).
class LocationEdit {
  /// Every place after the edit, in stored order; removed places are gone.
  final List<Location> places;
  /// The places to write: changed, created or newly laid out.
  final List<Location> saved;
  /// The IDs of places the edit deleted.
  final Set<String> removedIds;
  /// The IDs to take out of every snapshot: removed places, and places
  /// that were from play and are now the player's.
  final Set<String> struckIds;
  /// Turn place changes: from a place ID to another, or to null (cleared).
  final Map<String, String?> turnPlaces;
  /// The ID of the place the edit is about (the new one, for add).
  final String placeId;
}
```

#### 2. The rules every edit follows

- **The player owns what they edit (D2).** A place whose own fields the player changes, a
  merge's kept place, and a route's holder when the route is added, changed or removed get
  `source: player` and a new `updated_at`. If it was `play`, its id goes in `struckIds`.
- **References repaired by the edit do not change ownership (D3).** When a remove or merge
  changes another place only to re-point or drop a parent or link, that place keeps its source.
- **No new problem (D9).** Compute `locationProblems` before and after. Throw a
  `LocationMapError` with only the new problems if the after-set has any problem
  `(code, locationId, otherId)` the before-set lacked. On a fitting map this is the same as
  "the result must fit". On a map that does not fit, it lets the player repair step by step.
- **Layout (D10).** When the result fits and the edit adds a place, a route or a parent, run
  `layOutMap` and add `layout.placed` to `saved`. Layout-only position changes do not change
  ownership. Before the layout, a place that the edit joins for the first time (it had no
  parent, no routes and nothing inside it) has its position cleared, so the layout puts it
  by its new parent or route. When both ends of a new route qualify, only the other end
  (not the page's place) is cleared.
- **Unknown IDs** throw `InvalidInputError('That place no longer exists.')`.
- Field values are validated by `Location.validate`. `EngineValueError` passes through.

#### 3. The edits

```dart
LocationEdit addLocation(List<Location> places, PlaceFields fields,
    {PlaceRouteFields? route, EngineEnv env});
LocationEdit editLocation(List<Location> places, String id, PlaceFields fields,
    {EngineEnv env});
LocationEdit connectLocations(List<Location> places, String fromId, String toId,
    {String? direction, String? distance, EngineEnv env});
LocationEdit disconnectLocations(List<Location> places, String fromId, String toId,
    {EngineEnv env});
LocationEdit mergeLocations(List<Location> places, String keepId, String mergeId,
    {EngineEnv env});
LocationEdit removeLocation(List<Location> places, String id, {EngineEnv env});
```

`PlaceFields` is `{name, aliases, kind, buildingType, description, parentId}`.
`PlaceRouteFields` is `{toId, direction, distance}`.

- **addLocation**: new `Location` with `source: player`, `visibility: player`,
  `discovery: heard_of` (D8), no `source_turn_id`. Optional first route, held by the new
  place. The add dialog offers parent and first route so a new place lands in the right
  spot (D10).
- **editLocation**: sets the given fields. `building_type` is cleared when kind is not
  building. When the name changes, the old name is added to other names unless a name or
  other name already has its `locationKey` (D5). Aliases are deduped by `locationKey`, and
  one equal to the name is dropped.
- **connectLocations**: if the two are not linked, add the link. Hold it on the end that is
  not from play, if one is not; else on `fromId` (D4). If they are linked, change the
  direction and distance on the holder (turned round when the holder is `toId`). Direction
  and distance may be null.
- **disconnectLocations**: remove the link from its holder (`routeBetween(...).heldBy`).
- **mergeLocations** (D6), K = keep, M = merge:
  - K keeps its name, kind, building type, position, `created_at` and `source_turn_id`.
  - K's other names: K's, then M's name, then M's other names, deduped by `locationKey`.
  - Description and director notes: K's, or M's when K's is blank.
  - Visibility `player` if either is. Discovery `visited` if either is.
  - Parent: K's. If K's parent is M, M's parent instead (null if that is K).
  - Links: K's links, then M's links re-held by K. Drop the K–M link. Drop a link to a place
    K is already linked with (K's route wins, whoever holds it).
  - Other places: parent M → K. Links to M → K; drop a link that now doubles one K has, or
    that would point at itself.
  - K becomes the player's (D2). M goes in `removedIds` and `struckIds`.
  - `turnPlaces = {M: K}`.
- **removeLocation**: drop the place, then `withoutMissingReferences` on the rest. Changed
  places go in `saved`, keeping their source (D3). Its children lose their parent.
  `removedIds = struckIds ⊇ {id}`, `turnPlaces = {id: null}`.

#### 4. Scene re-pointing (pure)

```dart
/// [outline] with every scene at [fromId] moved to [toId], or the same object
/// when no scene is there.
OutlineDraft outlineWithPlaceMoved(OutlineDraft outline, String fromId, String toId);
```

Rewrites `scenes[].location_id` and re-validates. Same version, no new version (D14).
Used only by merge.

### Success Criteria

#### Automated Verification
- [x] New `client/test/location_edits_test.dart` passes: `cd client; flutter test test/location_edits_test.dart`
- [x] Each edit: happy path, unknown id, a result that adds a problem is refused with only new problems, an unfit map can be repaired by remove and merge.
- [x] Ownership: edit, merge kept place and route holder become `player`; struck ids hold the ids that were `play`; re-pointed places keep their source.
- [x] Merge: aliases, description fallback, visibility and discovery, parent when K is inside M, links doubled and K–M link dropped, children moved, `turnPlaces`.
- [x] Rename keeps the old name as another name; renaming "The Mill" to "Mill" adds nothing.
- [x] Connect holds the link on the non-play end; changing an existing route edits its holder, direction turned round when needed.
- [x] Layout: a new place is saved with a position; a loose place joined by a new route moves next to its neighbour; a placed, joined place does not move.
- [x] `outlineWithPlaceMoved` rewrites only matching scenes and returns the same object when none match.
- [x] `pwsh tools/check.ps1` passes (fallback: `flutter test -j 2`).

#### Manual Verification
- [ ] None for this phase (no UI).

**Implementation Note**: after the automated checks pass, pause for the human before the next phase.

---

## Phase 2: Storage and the PlaceEditor service

### Overview

Add row deletes to `LocalChanges`, then a service that saves an engine edit and keeps the
turns, outlines and snapshots in step, in one transaction.

### Changes Required

#### 1. Row deletes (small shared-file edit)

**File**: `client/lib/services/local_database_api.dart`
Add to `LocalChanges`:

```dart
/// Rows to delete, after the cleared campaigns and before [rows].
final List<({String table, String id})> deletedRows;
```

and include it in `isEmpty`.

**File**: `client/lib/services/local_database_io.dart` `applyChanges`: `txn.delete(table,
where: 'id = ?', whereArgs: [id])` for each, between clearing and puts.

**File**: `client/test/support/memory_database.dart` `applyChanges`: `tables[table]?.remove(id)`
at the same point (parity).

No table changes, so no schema version bump and no upgrade fixture (D12).

#### 2. The service

**File**: `client/lib/services/places/place_editor.dart` (new)

```dart
class PlaceEditException implements Exception {
  // codes: campaign_not_found, campaign_invalid, place_not_found, not_valid
  const PlaceEditException(this.message, {required this.code});
}

class PlaceEditor {
  PlaceEditor(LocalDatabaseApi database);
  Future<String> add(String campaignId, PlaceFields fields, {PlaceRouteFields? route});
  Future<void> edit(String campaignId, String placeId, PlaceFields fields);
  Future<void> connect(String campaignId, String fromId, String toId, {String? direction, String? distance});
  Future<void> disconnect(String campaignId, String fromId, String toId);
  Future<void> merge(String campaignId, {required String keepId, required String mergeId});
  Future<void> remove(String campaignId, String placeId);
}
```

Each method:
1. Checks the campaign row exists (`campaign_not_found`, as `PlacesService._read` does).
2. Reads places with `EngineStateStore.locations` (`campaign_invalid` on read errors).
3. Calls the engine function. `LocationMapError` and `EngineValueError` become
   `not_valid` with the engine's message. `InvalidInputError` for unknown ids becomes
   `place_not_found`.
4. Builds one `LocalChanges`:
   - `rows`: `LocationRows.of` for every `saved` place.
   - `deletedRows`: the `locations` row of each `removedIds` place.
   - Turns: for each turn row whose `location_id` is a key of `turnPlaces`, the payload with
     the new id, or with the key removed when the value is null. Put back whole, same id.
   - Outlines (merge only): the latest outline and the outline in play (via
     `EngineStateStore.latestOutline` / `approvedOutline`), rewritten by
     `outlineWithPlaceMoved` when changed, saved with `EngineStateStore.outlineRow`.
   - Snapshots: for each snapshot row of the campaign (`listCampaignItems('snapshots', ...)`)
     whose `state.locations` holds a row id `<campaign>:<id>` for an id in `struckIds`, the
     payload with those rows taken out. Nothing else in the snapshot changes (D1).
5. Calls `applyChanges` once.

Put the snapshot helper next to `SnapshotState` as a small static,
`SnapshotState.withoutPlaces(Map<String, dynamic> snapshot, Set<String> rowIds)`, or keep it
private in `place_editor.dart` if a shared-file edit is unwanted at that point. Prefer the
private helper (keeps shared edits small).

#### 3. Wiring

**File**: `client/lib/services/places/places_service.dart`: add
`final PlaceEditor editor;` built in the constructor from the same database, as
`directorMode` is. No other change to the reader. This keeps page constructors as they are.

### Success Criteria

#### Automated Verification
- [x] New `client/test/place_editor_test.dart`, run on both the device database and `MemoryDatabase` (pattern of `engine_state_store_test.dart:92-97`): `flutter test test/place_editor_test.dart`
- [x] A `deletedRows` case in `engine_state_store_test.dart` (both databases).
- [x] Add, edit, connect, disconnect, merge, remove each write what the engine said, in one `applyChanges` (a failing `MemoryDatabase.failNextChanges` leaves everything as it was).
- [x] Merge re-points turns and the journal's `placeId`; visits move to the kept place.
- [x] Merge re-points scenes in the latest outline and the outline in play; older versions keep theirs.
- [x] Remove clears `location_id` on its turns; the latest turn then has no current place.
- [x] **Restore survival** (the core test, both databases): play two turns that create two play places A and A2 (a duplicate); merge A2 into A; then for both the latest snapshot and the first one, restore and check that A2 is not back, A keeps A2's name as another name, `LocationMap` builds, and turns point at A.
- [x] Same survival check for edit (rename of a play place), remove of a play place, and a route added between two play places.
- [x] Remove a play place, add a player place with its name, restore to the first snapshot: no clash.
- [x] Offline: with no turns, add three places with routes; positions are saved; `PlacesService.map` draws them with routes; a restore cannot run (no snapshot) and nothing changes.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification
- [ ] None for this phase.

**Implementation Note**: pause for the human after the automated checks pass.

---

## Phase 3: The pages

### Overview

Dialogs and actions on the Places page and a place's page. Follow
`docs/design/storybook-theme.md` and the existing pages. Keep edits to `places_page.dart`
and `place_details_page.dart`; put the dialogs in a new file.

### Changes Required

#### 1. Dialogs

**File**: `client/lib/screens/widgets/place_edit_dialogs.dart` (new). Pattern:
`_BeatEditDialog` (`outline_review_page.dart:638-698`): `AlertDialog`, `SizedBox(width: 480)`,
`TextEditingController`s, `InputDecoration.errorText`, Cancel (`TextButton`) and Save
(`FilledButton`), keyed fields.

- `PlaceEditDialog` (add and edit): Name; Other names (one per line); Kind (`DropdownButton`,
  labels from `place_labels.dart`); Building type (shown only for a building, with "No
  particular type"); Description (multi-line, max 2000); Inside (`DropdownButton` of the
  shown places, "Nowhere" first, the place itself and places inside it left out). Add mode
  also has an optional first route: To, Direction ("Not known" first), Distance ("Not known"
  first). Returns a record, or null on Cancel.
- `RouteDialog`: To (shown places, not this one), Direction, Distance. Used for both add and
  change; when changing, To is fixed and the current values are filled in.
- Merge picker: a `SimpleDialog` of the shown places except this one (pattern
  `campaign_cast_page.dart` picker), then a confirm dialog: "Merge <M> into <K>? <M>'s turns
  and routes move to <K>, and <M> becomes another name for it." Buttons: Cancel, Merge.
- Remove confirm: "Remove <name>? Turns played there keep their text." Buttons: Keep, Remove.

Errors from `PlaceEditException` show with `context.showMessage(...)`; an invalid name shows
in the Name field's `errorText` when the dialog itself can tell (blank, too long).

#### 2. A place's page

**File**: `client/lib/screens/place_details_page.dart`
- App-bar actions (via `OpenBook.pages(actions:)`): Edit (`Icons.edit`, "Edit place"), then a
  `PopupMenuButton` ("More place actions") with Add route, Merge another place into this
  one, Remove place. Disabled while loading or when `details == null`.
- Each route tile gets a trailing menu: Change route, Remove route (tooltip names the place).
- After a save: `_load()`. After Remove: `Navigator.pop(context, true)`.
- Shown places for pickers come from `widget.places.load(..., director: _director)`, so a
  hidden place is offered only in director mode (D8).

#### 3. The Places page

**File**: `client/lib/screens/places_page.dart`
- An Add place action (`Icons.add_location_alt`, "Add place"). After saving, reload and open
  the new place.
- `_open` awaits the pushed page and reloads after it returns, since edits may have changed
  the list.
- Empty text (#349 D10 revisit): "No places yet. Places are added as you play, or add one
  with Add place."
- The "do not fit together" text gains: "Remove or merge a place to fix this."

### Success Criteria

#### Automated Verification
- [x] New `client/test/place_editing_page_test.dart`: add from the Places page; edit name and kind; add and remove a route; merge from the picker and confirm; remove and return to the list; Cancel changes nothing; a refused edit shows its message.
- [x] `client/test/places_page_test.dart` updated for the new empty text.
- [x] Hidden places appear in pickers only in director mode.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification
- [ ] Offline build (default mode): new campaign, add Village, add Mill with a route north of Village, add Inn inside Village. The map shows Mill north of Village and Inn by Village, with routes.
- [ ] Merge a duplicate in a campaign with turns; its journal entries show under the kept place; play a turn; restore the latest and an earlier snapshot; the duplicate does not come back.
- [ ] Rename a place, restore the latest snapshot; the name stays.
- [ ] Dialogs fit on a phone-sized window and in the open book spread; keyboard and screen reader labels read sensibly.

**Implementation Note**: pause for the human after the automated checks pass.

---

## Phase 4: Docs

### Changes Required

- `docs/decisions/ADR-011-locations-and-map.md`: decision 12, "The player corrects the map by
  hand (#351)": the edits; the player owns what they edit; touched places leave every
  snapshot; merge re-points turns, places and scenes; remove clears turns; the "no new
  problem" rule; the loose-place relayout exception to decision 9. Add #351 to Follow-up work
  as done.
- `docs/architecture/data-model.md`: in the restore paragraph (`:85-92`), say that a hand edit
  takes its places out of every snapshot, so a restore never undoes it. In Locations, say that
  a hand edit makes the place `player`. Keep the layout paragraph (`:148-152`) in step with D10.
- Plain, short sentences. Keep each edit small (other sessions edit these files).

### Success Criteria

#### Automated Verification
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification
- [ ] The docs match the code and the decisions below.

---

## Testing Strategy

### Unit Tests
- `location_edits_test.dart`: each edit, the ownership rule, the "no new problem" rule, merge
  details, layout and loose-place relayout, `outlineWithPlaceMoved`.

### Integration Tests
- `place_editor_test.dart` on both databases: writes, turn and outline rewrites, snapshot
  strikes, one-transaction failure, restore survival for every edit, offline map building.
- `engine_state_store_test.dart`: `deletedRows` on both databases.

### Manual Testing Steps
1. Offline: build a three-place map by hand and view it on the map page.
2. Direct mode (if a key is at hand): let play create a duplicate, merge it, play on, restore.
3. Remove a place you are at; the play screen shows no current place; the journal keeps the text.

## Performance Considerations

- Merge and remove rewrite every snapshot that holds a struck place. A long campaign may have
  hundreds. This is a rare, explicit action in one transaction; accept it (D1). Only snapshots
  that hold a struck id are rewritten.
- Turn rewrites touch only turns at the merged or removed place.

## Migration Notes

None. No schema or bundle change. Existing places keep their sources. Snapshots taken before
this change are only rewritten when a hand edit strikes a place from them.

## Decisions Made Autonomously

**D1. Merge vs restore (the owner's question): option B in effect, done by taking places out
of the snapshots, not by option A and not by B1, B2 or B3 alone.**
- Choice: a merge makes the kept place K the player's (B3) and takes both M and K out of every
  snapshot of the campaign. Remove, edit and route edits take the places they touch out of
  every snapshot too. `restoreCampaignTo` is not changed.
- Rationale: snapshots are taken only after turns, so any rule inside the restore cannot
  protect an edit made since the last turn; restoring the latest snapshot would still undo
  it. Taking touched places out of the snapshots fixes every case at once: M never returns,
  K is never overwritten by an old copy, re-pointed turns never dangle (K is never deleted),
  and no alias or name clash can arise. It needs no new field (B1's schema change), no new
  table or setting (B2, which bundles would also have to carry), and no change to the two
  restore implementations, which are shared code. Snapshot rows are already carried in
  bundles, so the fix travels with them.
- Revisit if: rewriting snapshots proves too slow on long campaigns, or the owner wants a
  restore to undo hand edits ("time travel"). Then fall back to option A in
  `LocationRows.repairedAfterRestore` plus re-basing only the latest snapshot.

**D2. Source after a hand edit (research open question 2).**
- Choice: a place whose own fields the player changes, a merge's kept place, and a route's
  holder become `source: player`. A new place is `player`.
- Rationale: the ticket says a hand-added place is `player` and survives restores; the player
  expects the same of a corrected place. Play already refuses to change kind, description and
  parent on non-play places (ADR-011 decision 10), so play cannot overwrite the correction.
  Play can still add aliases and links, reveal and mark visited.
- Revisit if: the owner wants play to keep refining hand-edited places. Then keep `play` and
  rely on snapshot striking alone, accepting that edits are undone by restores to older points.

**D3. Places only re-pointed by a merge or remove keep their source.**
- Choice: when a merge or remove changes another place only to re-point or drop a parent or
  link, that place keeps its source and is not struck from snapshots.
- Rationale: a restore puts back its snapshot copy, and the existing repair drops references
  to struck places. The result fits. Making every neighbour the player's would spread
  ownership far beyond what the player touched.
- Revisit if: a restore after a merge losing a neighbour's route to the merged place is
  reported as a bug. Then re-point those references inside snapshot copies as well, with a
  duplicate-link check.

**D4. Which place holds a new route.**
- Choice: the end that is not from play, if one is not; otherwise the page's place, which
  becomes the player's (D2).
- Rationale: mirrors play's rule (a link is held where it rolls back correctly) and touches
  the fewest play places.
- Revisit if: users report routes moving ownership unexpectedly.

**D5. Other names in the editor (research open question 4).**
- Choice: the edit dialog edits other names (one per line), so the player can remove a bad
  one. A rename adds the old name to other names automatically, unless it is already there.
- Rationale: the model keeps using the old name; without the alias the next proposal would
  create the duplicate again. Editing other names is the only way to fix a wrong alias that
  blocks a name (`name_taken`).
- Revisit if: the owner wants renames not to keep the old name.

**D6. Merge details (research open question 5).**
- Choice: the page's place is kept (K) and the picked place is merged into it. K keeps its
  name, kind, building type, parent, position and dates. Description and director notes fall
  back to M's when K's are blank. Visibility is `player` and discovery `visited` if either
  had it. The K–M link is dropped. When both link to the same place, K's route wins. If K is
  inside M, K takes M's parent. Any result that adds a problem (for example a loop) is refused
  with the engine's message.
- Rationale: predictable, keeps the player's chosen place as it is, loses no knowledge the
  player already had.
- Revisit if: players want to choose field by field.

**D7. Offline current place (research open question 7).**
- Choice: not in #351. No hand-set current place.
- Rationale: not in the ticket's text; "done when" asks only for a map built by hand. It
  needs a turn-row write that has its own design questions.
- Revisit if: the owner wants it; open a follow-up issue.

**D8. Director mode and hidden places (research open question 9).**
- Choice: editing works in both modes. Pickers offer only the places the reader may see, so
  hidden places are offered only in director mode. A place added by hand is player-visible
  and `heard_of`. Visibility, discovery and director notes are not editable in #351.
- Rationale: matches the reader rule in `PlacesService`; the ticket lists only name, kind,
  description and parent; a place the player adds is one they know of.
- Revisit if: game masters want to prepare hidden places by hand.

**D9. Edits on a map that does not fit (#349 D8 follow-up).**
- Choice: an edit is refused only if it adds a problem the stored places did not already
  have. On a fitting map that equals "the result must fit".
- Rationale: lets the player repair an unfit map one edit at a time, which #349 left to #351,
  without a separate repair flow.
- Revisit if: users make an unfit map worse in ways the problem set does not catch.

**D10. Saving positions, and moving a loose place (research open question 8).**
- Choice: hand edits that add a place, route or parent run `layOutMap` and save the positions
  it gives, in the same transaction. A place the edit joins for the first time (no parent, no
  routes, nothing inside it) has its position cleared first, so it moves to where its new
  route or parent puts it. The add dialog offers a parent and a first route.
- Rationale: `data-model.md:148-150` already says a hand edit runs the layout. Without the
  loose-place rule, an offline player's second place stays in the east cluster after being
  connected, so a map built by hand would look wrong. ADR-011 decision 9 keeps play from
  reshuffling; this exception is for explicit hand edits only.
- Revisit if: #353 adds hand placement; then a hand-placed loose place should keep its spot.

**D11. Bundle import "Merge" mode (research open question 10).**
- Choice: out of scope.
- Rationale: it can bring back any deleted place, not just merged ones, and it is import code
  shared with other work. D9 lets the player clean up afterwards.
- Revisit if: it is seen in practice; open a follow-up against the import.

**D12. No schema, bundle or database version change.**
- Choice: add `deletedRows` to `LocalChanges` (an API change only); no new column, table,
  `Location` field or bundle field. No upgrade fixture.
- Rationale: the project asks to avoid bumps unless needed; D1 needs none.
- Revisit if: a later change needs a merge record that outlives snapshots.

**D13. A turn played while an edit is saved.**
- Choice: no locking.
- Rationale: edits are made from the Places pages, not while the play screen is saving a
  turn. Adding a lock touches the turn engine, which is shared.
- Revisit if: a turn is seen to bring back a merged place.

**D14. Scene re-pointing (research open question 6).**
- Choice: a merge rewrites `scenes[].location_id` in the latest outline and the outline in
  play, in place, keeping their versions. A remove leaves scenes as they are.
- Rationale: the ticket asks for it on merge, and says a scene whose place is gone reads as
  having none, which covers remove. No scene sets the id until #352, so the cost is small and
  the rule is ready.
- Revisit if: #352 needs a new outline version for such changes.

**D15. A name clash that no merge causes (research open question 3).**
- Choice: no restore-time handling.
- Rationale: with D1, every place a hand edit removes or renames is gone from all snapshots,
  and play never renames or deletes places, so a restored play place cannot share a name with
  a current place. Covered by a test in Phase 2.
- Revisit if: a new writer (an import, #356/#357) can delete or rename play places without
  striking them from snapshots.

**D16. Where the service lives.**
- Choice: a new `PlaceEditor` exposed as `PlacesService.editor`, built from the same database.
- Rationale: `PlacesService` stays the read-only gatekeeper of what a reader may see; pages
  need no new constructor argument; small edits to shared files.
- Revisit if: the app wants editing behind a permission later.

## References

- Ticket: GitHub mthous72/AzeRPG #351 and its #345 comment on merge vs restore.
- Research: `thoughts/shared/research/2026-12-10-issue-351-edit-places-research.md`
- Plans: `thoughts/shared/plans/2026-12-10-issue-349-places-pages-plan.md` (D8, D10, D11),
  `thoughts/shared/plans/2026-12-10-issue-347-current-location-plan.md:80,549-550`,
  `thoughts/shared/plans/2026-12-10-issue-346-location-proposals-plan.md`
- Code: `client/lib/engine/src/locations.dart`, `client/lib/engine/src/location_proposals.dart:207-299`,
  `client/lib/engine/src/map_layout.dart:112`, `client/lib/services/local_database_api.dart:38-238`,
  `client/lib/services/local_database_io.dart:372-458`, `client/test/support/memory_database.dart`,
  `client/lib/services/places/places_service.dart`, `client/lib/screens/place_details_page.dart`,
  `client/lib/screens/places_page.dart`, `client/lib/screens/outline_review_page.dart:216-230,638-698`
