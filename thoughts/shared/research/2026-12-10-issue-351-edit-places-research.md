---
date: 2026-12-10T17:07:25-05:00
researcher: mhouston-motzengineering
git_commit: 9eaad2e27766152b21d8f713bb8b68a690df86a7
branch: feat/issue-351-edit-places
repository: AzeRPG
topic: "Issue #351: correct the map by hand (edit, merge, add, connect, remove places), and the merge-vs-restore alias decision"
tags: [research, codebase, locations, places, map, snapshot-restore, outlines, turns, journal, ui]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #351, correct the map by hand

**Date**: 2026-12-10T17:07:25-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 9eaad2e27766152b21d8f713bb8b68a690df86a7
**Branch**: feat/issue-351-edit-places
**Repository**: AzeRPG

## Research Question

Ticket #351 adds hand editing of places from the place details page (#349):
- Rename and edit a place's name, kind, description and parent.
- Merge two places. Turns, journal entries, links and scenes in the latest outline and the outline in play are re-pointed, and the other name becomes an alias.
- Add a place, with `source: player`.
- Connect: add or remove a route, with an optional direction and distance.
- Remove a place.

Edits must pass the engine's checks (#344). A place from `player` survives a restore (#345).

The owner asks for a decision. A merge deletes a place and gives its name to the kept place as an alias. If the deleted place came from play and an earlier snapshot holds it, a restore brings it back, and its name then clashes with the alias. There are two ways out:
- **A.** The restore drops the clashing alias.
- **B.** The merge marks the kept place so that a restore does not bring the merged place back.

The question is what code each option touches, what happens to the re-pointed turns, and how the kept place's own source and rollback behave.

## Summary

- **Engine and checks.**
  - All place rules live in `client/lib/engine/src/locations.dart`: the `Location` schema with its `after:` checks, `locationKey`, `locationProblems`, `LocationMap` and `withoutMissingReferences`.
  - Every writer builds a new `LocationMap` from the changed list. A `LocationMapError` lists every problem, and its messages name no place.
  - `LocationSource.player` exists (`locations.dart:59-60`), but **no code creates a `player` place yet**.
  - `rollsBackWithSnapshots` is true only for `play` (`:283`).
- **Storage.**
  - Each place is one row `{id: "<campaign>:<loc>", campaign_id, location}` (`local_database_api.dart:95-104`).
  - `EngineStateStore.saveLocation` (`engine_state_store.dart:174`) is a single put. Several rows in one transaction go through `LocalDatabaseApi.applyChanges` (`local_database_io.dart:440`).
  - There is **no delete-place API**. Nothing in `services/places/` writes.
- **Snapshots are taken after every turn**, inside the turn's transaction (`local_turn_store.dart:99-114`).
  - A snapshot holds the play places, the latest outline and the outline in play.
  - A hand edit made between turns is therefore in **no** snapshot.
  - Restoring any snapshot, the latest included, rolls play places back to their pre-edit state. This brings back a removed or merged play place and reverts a renamed play place that kept `source: play`.
- **References to a place id**:
  - turn payloads (`location_id`, key `placeKey`)
  - other places' `parent_id` and `links[].to`
  - outline scenes' `location_id`, which nothing sets or reads today
  - Journal entries do not store a place. `JournalItem.placeId` is read from the turn at load time, so re-pointing turns re-points the journal.
- **Merge vs restore.**
  - The alias clash happens only when the kept place is **not** from play.
  - When the kept place is from play, the restore replaces or deletes it too, so the alias disappears with it.
  - Under a clash, `LocationMap` throws on every read. The Places list goes flat, the map loses its routes, the prompt lists no places, every location proposal is rejected, and a bundle of the campaign is refused on import.
  - Full comparison below.

## Detailed Findings

### 1. Engine: the Location model and its checks (`client/lib/engine/src/locations.dart`)

- **Kinds and sources.**
  - Kinds are listed at `:20-28`, building types at `:32-39` and discovery at `:42-46`.
  - `LocationSource` (`:49-66`) is `play`, `card`, `lorebook`, `player` or `story`. `player` is documented as "The player added it by hand."
- **Links.**
  - `CompassDirection` has 8 points and an `opposite()` (`:69-99`). `LinkDistance` is near, medium or far (`:102-107`).
  - `LocationLink` is `{to, direction?, distance?}` (`:149-169`).
- **`Location.schema`** (`:183-228`):
  - `name` is 1-200 characters, and `aliases` is a list of names.
  - `kind` defaults to `other`. `building_type` may be null, and `description` and `director_notes` are at most 2000 characters.
  - `parent_id` may be null. `visibility` defaults to director and `discovery` to heard_of. `position` may be null, and `links` is a list.
  - `source` is **required**. `source_turn_id`, `created_at` and `updated_at` complete the fields.
  - The `after:` check (`:211-227`) enforces four rules: only a building has a building type, a place is not its own parent, a place does not link to itself, and a place links to a given target at most once.
- **Fields outside the schema are refused.** The schema runner reports `extra_forbidden` (`schema.dart:711`). Adding a field to `Location`, as option B1 below would, is therefore a schema change: it affects bundles and older builds that read the new field.
- **Helpers on a place.**
  - `copyWith(changes)` (`:231`) makes a changed copy without validating it.
  - `rollsBackWithSnapshots` (`:283`) is `source == play`.
- **`locationKey`** (`:303-307`): trims, lower-cases, runs spaces together and drops a leading "the", "a" or "an".
- **`locationProblems`** (`:381-437`) reports these codes: `duplicate_id`, `parent_missing`, `containment_loop`, `link_target_missing`, `link_to_self`, `link_duplicate` (in either direction) and `name_taken` (any name or alias against any other place's).
  - Problem messages name no place (`:337-351`).
  - `LocationMapError` is a subclass of `InvalidInputError`, so it is also an `EngineValueError` (`:360-367`).
- **`withoutMissingReferences`** (`:445-462`) removes parents and links that point at absent ids. It returns the same object for an unchanged place, so `identical` shows which places changed. Only restore uses it.
- **`LocationMap`** (`:493-578`):
  - `find(name)` looks a place up by name or alias.
  - `parentOf`, `childrenOf` and `ancestorsOf` walk containment.
  - `routesOf(id)` lists links held by the place and links held by others, with their direction reversed. Each route has a `heldBy` field: "the one record to change when the route changes" (`:487-489`). `routeBetween(from, to)` finds one route (`:572`).
- **Writers that already follow the pattern of building a new LocationMap from the changed list:**
  - `applyLocationProposals` (`location_proposals.dart:207-299`). It refuses everything when the stored map does not fit (`:217-227`) and rebuilds the map per proposal (`:251-261`).
  - `move_proposals.dart:148`
  - `layOutMap` (`map_layout.dart:112`, `:305`)
- **ADR-011 decision 10** (`docs/decisions/ADR-011-locations-and-map.md:59-76`) and the Consequences section (`:100-105`) say three things relevant here:
  - A proposal never renames a place.
  - An alias that another place already has is dropped.
  - A turn that changes a non-play place keeps that place's source.
- **ADR-011 decision 9** (`:54-57`): the layout never moves a placed location, and "a map that play has drawn badly is corrected by hand (#351, #353)".

### 2. Storage of places and restore

- **Rows.** `LocationRows.of` and `read` (`local_database_api.dart:97-120`) store `{id: '<campaign>:<loc>', campaign_id, location}`. `read` returns null for an unreadable row.
- **Rollback rule.** `LocationRows.rollsBack(row)` (`:124-127`) is true when `location.source == play`.
- **Restore repair.** `LocationRows.repairedAfterRestore(rows)` (`:133-145`) runs `withoutMissingReferences` and returns rows only for the places it changed.
- **`SnapshotState`** (`:163-238`) holds:
  - `outline` (the latest outline) and `approvedOutline` (the outline in play, when it differs from the latest)
  - `npcStates`, `mechanicalStates` and `campaignFacts`
  - `locations`, which holds play places only
- **`EngineStateStore`.**
  - `saveLocation` (`engine_state_store.dart:174`) is a single put.
  - `locations()` (`:183-193`) returns readable places, oldest first, and does **not** check them against each other.
  - `snapshotState(..., pending:)` (`:198-232`) keeps only rows that pass `rollsBack` (`:227-230`).
- **When snapshots are taken.** `LocalTurnStore.saveTurn` (`local_turn_store.dart:79-122`) writes the turn, its engine rows, a snapshot `snapshot-<turnId>` with `sequence` equal to the turn's, and the recap, all in one `applyChanges`.
  - So the snapshot for turn N holds the state after turn N.
  - A hand edit made after turn N is in no snapshot until turn N+1 is saved.
  - The restore page lists every snapshot, the latest included (`snapshot_restore_page.dart:101-116`).
- **`restoreCampaignTo`** (`local_database_io.dart:372-437`) runs in one transaction:
  1. Read the snapshot at `sequence`.
  2. Delete turns and snapshots after it (`:383-388`), the recap, and journal entries whose turn is gone (`:392-395`).
  3. Delete outline versions above the snapshot's outline version (`:396-398`).
  4. Delete all NPC states, mechanical states and facts.
  5. Delete only the **play** places (`:408-411`).
  6. Reinsert the snapshot's rows, outlines and places included, replacing by id (`:412-423`).
  7. Re-read all places of the campaign and write the rows `repairedAfterRestore` returns (`:424-435`).
  - **Turns that are kept are not touched**, and neither are non-play places, apart from the parent and link repair.
- **The test fake mirrors this** in `client/test/support/memory_database.dart:56-102`. Any change to restore must be made in both.
- **Bundles.**
  - Export carries every place (`campaign_porter.dart:200`).
  - Import refuses unreadable places, and places that fail `locationProblems` with "has places that do not fit together." (`campaign_bundle.dart:350-361`).
  - The import "Merge" mode (`docs/architecture/portable-bundle.md:146`; `campaign_porter.dart:348-357`) puts the imported engine rows over the device's by id. It does not delete device-only places.
- **Docs.** `docs/architecture/data-model.md:85-92` describes the restore rule. `:128-131` covers the source kept on update, and `:148-152` says that "a hand edit, #351 ... runs the layout before it saves, in the same transaction."

### 3. Things that reference a place id

| Reference | Where stored | Written / read | Missing-place behaviour |
|---|---|---|---|
| Turn's current place | Turn payload key `location_id` (`placeKey`, `services/turns/current_place.dart:5`); no column. The `turns` table is `(id, campaign_id, payload, updated_at)` (`local_database_io.dart:31`) | Written in `device_turn_engine.dart:454` from `move.placeId`. A turn without a move copies the previous place. Read by `latestPlaceId` (`current_place.dart:11-16`), `places_service.dart:212,244,249,286` and `device_turn_engine.dart:937` (`currentPlace`) | `currentPlace` returns null (`device_turn_engine.dart:939-942`). The journal's `placeName` is null but `placeId` keeps the raw id (`journal_service.dart:158,171-175`). Visits count only an exact id match (`places_service.dart:242-245`) |
| Journal entry's place | **Not stored.** `JournalItem.placeId` is read from the turn at load time (`journal_service.dart:172-175`) | | Same as the turn |
| Parent / links | Inside the other `Location` rows | `LocationMap` | `parent_missing` / `link_target_missing`. Restore repairs these with `withoutMissingReferences` |
| Scene `location_id` | Inside the outline JSON blob (`engine/src/models.dart:753`, getter `:776`, `RefType` with no existence check) | **Never set** (`outline.dart:81` and `outline_reply.dart` omit it) and **never read**. ADR-011:106 says scenes name their places in #352 | Nothing reads it, so it is effectively "none" |
| Move proposals | Transient (`move_proposals.dart:28`) | Applied at save | n/a |

- No bulk SQL rewrites turn payloads. The only bulk turn SQL is the restore delete (`local_database_io.dart:383-388`).
- Re-pointing turns means rewriting each affected turn row's payload and putting it with `applyChanges`.
- The #347 plan foresaw this: "Revisit if: #351 merging places needs turns repointed; then merge must rewrite turn keys or keep an ID redirect" (`thoughts/shared/plans/2026-12-10-issue-347-current-location-plan.md:549-550`).

### 4. Outlines: the latest outline and the outline in play

These findings come from a sub-agent report. The line numbers are as it gave them.

- **Table.** The `outlines` table is `(id, campaign_id, payload, updated_at)` (`local_database_io.dart:108-114`). Each row is `{id: "<campaign>:<version>", campaign_id, version, outline: <OutlineDraft json>}` (`engine_state_store.dart:19-32`).
- **Saving.** `saveOutline` (`:81`) replaces the row of that version.
- **Which outline is which.**
  - `latestOutline` (`:93`) is the highest version.
  - `approvedOutline` (`:101-107`) is the highest version with `review_status == accepted`. This is the "outline in play". No campaign field points at it.
- **In-place updates** that keep the version:
  - `editBeat` (`outline_service.dart:177-217`)
  - `review` (`:367-395`)
  - the turn advance (`device_turn_engine.dart:427`)
- **New versions** come from `generate` (`:135-146`) and `_reshape` (`:303-331`). These set `previous_version` to the version before, and `models.dart:932` checks it.
- **Snapshots** copy only the latest outline and the outline in play (`local_database_api.dart:159-162`, `:209-212`). A restore reinserts those copies by id, so a restore puts back whatever scene `location_id`s the snapshot held.
- **No code rewrites ids inside outline JSON.** The outline edit helpers (`outline_edits.dart`, `outline_progress.dart:175`, `outline_position.dart:82`) rebuild `scenes` lists only.
- **Scene check.** `Scene.after` (`models.dart:761-770`) checks only `beat_ids` and `active_beat_id`.

### 5. Offline campaigns

- `ProviderMode { offline, direct }` (`services/provider_mode.dart:4-23`) is set for the whole app at build time with `--dart-define=AZERPG_PROVIDER_MODE`, and **defaults to offline**. It is not a setting per campaign.
- `AppServices.mode` (`app_services.dart:97`) exposes it, and `TurnStreamClient` picks `OfflineTurnProvider` in offline mode (`turn_stream_client.dart:59`).
- `OfflineTurnProvider` (`services/turns/offline_turn_provider.dart:21,77,84,91`) saves turns with `proposals: []`. Offline play therefore never creates places and never moves.
  - Every offline turn copies the last turn's `location_id`, which stays null.
  - An offline campaign has no current place unless a hand edit sets one. #347 left "hand-set current place" out of scope (`plans/...-issue-347-...:80`), and #351's ticket text does not mention setting it.
- **Positions.**
  - `layOutMap` (`map_layout.dart:112`) places only the places that have no position.
  - Turns save layout positions only when they apply location proposals (`location_proposals.dart:292-297`).
  - `PlacesService.map` lays out unplaced places in memory and never saves them (`places_service.dart:276-324`).
  - The data model says a hand edit "runs the layout before it saves, in the same transaction" (`data-model.md:148-150`).
  - Without that, an offline campaign's hand-added places would be laid out again in memory on every map view, and never saved.

### 6. UI today and patterns to reuse

- **`PlacesService`** (`services/places/places_service.dart:186-376`) is **read-only**: `load` (`:210`), `details` (`:233`), `map` (`:284`) and `_read` (`:327`).
  - When the stored places do not fit, `_read` sets `map = null` (`:342-347`), and the pages show a flat list with no grouping or routes (#349 D8).
  - The #349 plan says "unfit places turn out to need a repair flow; that belongs with hand editing (#351)" (`plans/...-issue-349-...:599`).
  - The service throws `PlacesException` with codes `campaign_not_found` and `campaign_invalid`.
- **`PlaceDetailsPage`** (`screens/place_details_page.dart`):
  - It is a StatefulWidget. `_load` (`:49-72`) calls `places.details(..., director:)`.
  - Its only app-bar action is Refresh (`:90-95`).
  - `_about` (`:126`) shows the kind, description, hidden state, director notes and visits. `_routesAndEntries` (`:176`) shows the routes and journal entries.
  - It has no edit action today.
- **`PlacesPage`** (`screens/places_page.dart`):
  - `_load` (`:40-63`), with Refresh as the only action (`:89-94`).
  - It pushes `PlaceDetailsPage` with no reload when the page returns. The director switch is handled in `_setDirector` (`:65-74`).
  - Its empty text, "Places are added as you play", is #349 D10, and the plan says "Revisit if #351 ... land" (`plans/...-issue-349-...:608-614`).
- **Map.** `screens/map_page.dart` and `screens/widgets/map_view.dart` read `PlacesService.map`.
- **Labels.** `screens/widgets/place_labels.dart` holds the labels for kinds, building types, directions and distances (#349 D11, "editor (#351) ... import this file").
- **Director mode.**
  - `DirectorModeStore` (`services/settings/director_mode_store.dart:14-37`) has `isOn` and `set` per campaign, and `PlacesService.directorMode` exposes it (`places_service.dart:195`).
  - The widgets `DirectorModeSwitch` and `DirectorOnly` are in `screens/widgets/director_mode.dart:5,50`.
  - Only `PlacesPage` and `NpcStatePage` show the switch.
- **Edit dialog pattern.** `screens/outline_review_page.dart`:
  - `_edit` (`:216-230`) calls `showDialog<record>`, then `_run('Saving…', ...)`, then `setState`.
  - `_BeatEditDialog` (`:638-698`) holds `TextEditingController`s and an `AlertDialog` with `SizedBox(width: 480)`. Errors go in `InputDecoration.errorText`. It has Cancel (TextButton), Save (FilledButton) and keyed fields.
  - `_NewBeatDialog` (`:593`) is the version with several fields.
- **Change then reload.** `campaign_cast_page.dart` has `_change` (`:59-67`) and `_describe` (`:54`), which uses `describeFailure` from `services/user_messages.dart:24`. `context.showMessage` and `ErrorText` are in `screens/widgets/messages.dart:7`.
- **Confirm dialog.** `campaign_cast_page.dart:124-145` (`_remove`, with Keep and Remove buttons). Others are at `outline_review_page.dart:183-200`, `snapshot_restore_page.dart:32` and `character_setup_page.dart:96,254`.
- **Pickers.**
  - `campaign_cast_page.dart:70-89` uses a `SimpleDialog` of `SimpleDialogOption`s.
  - `outline_review_page.dart:351` uses a `DropdownButton`.
  - `SegmentedButton` appears in `places_view_switch.dart:51` and elsewhere.
  - No `Autocomplete` or `DropdownMenu` is used.
- **`OpenBook`** (`theme/open_book.dart:169`, `OpenBook.pages(title, actions, left, right)`) is the two-page layout shell from #335 and #340. It is a layout, not a form.

## The owner's decision: merge vs restore, concretely

Setup:
- **M** is the merged place, which is deleted. It has `source: play` and is held in an earlier snapshot S at sequence N.
- **K** is the kept place. It gains M's name, and M's aliases, as aliases.
- The merge also rewrites turn rows whose `location_id` is M to K, re-points other places' parents and links from M to K, moves M's own links and children onto K, and rewrites scenes in the latest outline and the outline in play.

**What a restore to S does today, by K's source** (from `local_database_io.dart:372-437`):

| K | Restore result | Name check | Turns rewritten M→K, sequence ≤ N (kept) |
|---|---|---|---|
| `play`, held in S | K is replaced by S's copy, which is before the merge and has no alias. M is reinserted from S. | **Passes.** The alias goes with K's rollback. | Still say K, because turn rows are not restored. M comes back with no visits, and those visits show on K. |
| `play`, created after S | K is deleted. M is reinserted. | Passes | Point at K, which is now missing. The journal place name is null. If the latest turn is one of them, there is no current place. |
| `player` / `card` / `lorebook` / `story` | K is kept with M's name as an alias. M is reinserted. | **Fails: `name_taken`.** | Still say K. M has no visits. |

**What a failed name check does across the app** (every reader builds `LocationMap`):

| Area | Effect |
|---|---|
| Places list | Flat list, no grouping (`places_service.dart:342-347`) |
| Place details | No Inside, Contains or Routes |
| Map | Only places with a saved position are drawn, and there are no routes (`places_service.dart:281-282`, `:289`) |
| Turn prompt | Lists no places (`device_turn_engine.dart:531-541`) |
| Location proposals | Every one is rejected (`location_proposals.dart:217-227`) |
| Move proposals | Every one is dropped (`device_turn_engine.dart:510-526`) |
| Bundle | An export of the campaign is refused on import (`campaign_bundle.dart:359-360`) |

The clash is also not limited to merge:
- If a play place is **removed** by hand and a place with the same name is then **added** by hand (`player`), a restore to before the removal brings the play place back. Its *name*, not an alias, then clashes.
- The bundle import "Merge" mode can reinsert M over a device where M was merged away, when K is device-only (`campaign_porter.dart:348-357`).

Because snapshots are taken only after turns, restoring the **latest** snapshot also undoes any hand edit to play places made since the last turn.

### Option A: the restore drops the clashing alias

- **Code it touches:**
  - A new pure engine function next to `withoutMissingReferences` in `locations.dart:445`. It would remove from non-play places the aliases whose `locationKey` matches a name or alias of a play place. It returns changed copies only, so `identical` still works.
  - `LocationRows.repairedAfterRestore` (`local_database_api.dart:133-145`) would apply it as well.
  - The two restore implementations need no change in shape. `local_database_io.dart:424-435` and `memory_database.dart:96-101` already write whatever `repairedAfterRestore` returns.
  - Docs: `data-model.md:85-92` and ADR-011 (#345 follow-up).
  - The function also needs to know which places roll back. The rows carry `source`, so `Location.rollsBackWithSnapshots` is enough.
- **Turns re-pointed by the merge (sequence ≤ N):** they keep pointing at K. M comes back as a separate place with no visits and no journal entries, and with its own snapshot links and parent. The player sees two places again, which is the pre-merge duplicate. The visits that once belonged to M stay on K.
- **Scenes:** S's outline copies are reinserted. A scene that named M before the merge names M again, and M exists. No scene sets `location_id` today, so this has no visible effect.
- **Kept place's own source:** K keeps its source.
  - If K is from play, its own rollback already removes the alias, and A changes nothing.
  - If K is not from play, only the alias is dropped. Every other edit the merge made to K survives the restore: links moved from M, children re-pointed, and description changes.
- **Not covered by A as stated:** a *name* clash, where a hand-added place has a restored play place's name. Extending A to names would require choosing which place loses the name, and a place's `name` cannot be dropped the way an alias can.

### Option B: the merge marks things so a restore does not bring M back

- **B1. Marker on K** (for example a `merged_ids: [M.id]` field on `Location`):
  - **Code it touches:**
    - The `Location.schema` field list (`locations.dart:183-210`). Extra fields are refused (`schema.dart:711`), so older builds reject such rows. That raises the bundle format and `schema_version` question (`portable-bundle.md:94-107`).
    - The restore insert loop in both implementations (`local_database_io.dart:412-423`; `memory_database.dart:85-95`), which would skip `state.locations` rows whose location id appears in a surviving place's `merged_ids`.
    - `repairedAfterRestore`, unchanged, then drops the snapshot places' links to the skipped M.
    - Possibly `locationProblems`, if it should reject a place listed as merged that still exists.
  - **The marker survives only when K is not from play.** When K is from play and held in S, the restore replaces K with S's copy, which has no marker, and M comes back, as in case 1 of the table. When K is from play and created after S, K is deleted and M comes back.
- **B2. Campaign-level record of merged ids** (a setting key or a new table), filtered at restore:
  - **Code it touches:** the same restore loops plus the new storage. It needs no `Location` schema change. The record must also be considered for bundles and the Replace and Keep both import modes.
  - It survives K's rollback. But when K is from play and created after S, a restore deletes K and skips M. Both are then gone, and kept turns that were rewritten to K point at nothing.
- **B3. The merge changes K's source to `player`**, alone or with B1:
  - **Code it touches:** only the merge itself. `source` is already an enum with `player` in it.
  - K then never rolls back, so with B1 its marker always survives.
  - Without a marker, B3 alone turns every merge into the clash case of the table.
  - It also means that a restore no longer undoes later play changes to K. Per `data-model.md:128-131`, a turn that changes a non-play place keeps its source.
- **Turns re-pointed by the merge (sequence ≤ N):** they keep pointing at K, and K exists unless it is the case noted under B2. The journal and visits stay consistent. M never returns, so the merge holds across restores.
- **Scenes:** S's outline copies are reinserted with scenes that may name M. M is absent, so they read as having no place, which the ticket already accepts: "a scene whose place no longer exists is read as having none". Nothing reads them today.
- **Other play places restored from S** may hold links to M or name it as their parent. `repairedAfterRestore` removes those references. Links that the merge had moved onto K stay only if K survives the restore, which requires K to be non-play or held in S.

### Shared facts for either option

- Turn rows are never restored, only deleted after N. A merge's rewrite of turns at or before N is therefore permanent under both options.
- A hand edit to a play place that keeps `source: play` is undone by any restore, including a restore to the latest snapshot, because snapshots are taken only after turns.
- Both options add logic to the restore transaction, or to the repair step it calls, and the in-memory fake (`test/support/memory_database.dart`) must mirror it.

## Code References

- `client/lib/engine/src/locations.dart:49-66` - LocationSource, including `player`
- `client/lib/engine/src/locations.dart:183-228` - Location schema and `after:` checks
- `client/lib/engine/src/locations.dart:283` - `rollsBackWithSnapshots`
- `client/lib/engine/src/locations.dart:303-307` - `locationKey`
- `client/lib/engine/src/locations.dart:381-437` - `locationProblems`
- `client/lib/engine/src/locations.dart:445-462` - `withoutMissingReferences`
- `client/lib/engine/src/locations.dart:543-577` - `routesOf` / `routeBetween` (`heldBy`)
- `client/lib/engine/src/location_proposals.dart:207-299` - proposal application pattern and layout run
- `client/lib/engine/src/map_layout.dart:112` - `layOutMap`
- `client/lib/services/local_database_api.dart:95-145` - LocationRows (`of`, `read`, `rollsBack`, `repairedAfterRestore`)
- `client/lib/services/local_database_api.dart:163-238` - SnapshotState
- `client/lib/services/local_database_io.dart:372-437` - `restoreCampaignTo`
- `client/lib/services/local_database_io.dart:440` - `applyChanges` (multi-row transaction)
- `client/test/support/memory_database.dart:56-102` - fake restore
- `client/lib/services/engine_state_store.dart:174-232` - saveLocation, locations, snapshotState
- `client/lib/services/turns/local_turn_store.dart:79-122` - turn + snapshot per turn
- `client/lib/services/turns/current_place.dart:5-16` - `placeKey`, `latestPlaceId`
- `client/lib/services/turns/device_turn_engine.dart:418-455,510-541` - place rows and `location_id` on save; map reads
- `client/lib/services/journal/journal_service.dart:158,171-175` - `placeId` and `placeName` from the turn
- `client/lib/services/places/places_service.dart:186-376` - read-only PlacesService
- `client/lib/services/portable/campaign_bundle.dart:350-361` - bundle place check
- `client/lib/services/portable/campaign_porter.dart:348-357` - import writes engine rows
- `client/lib/services/provider_mode.dart:4-23`, `client/lib/services/turns/offline_turn_provider.dart:21-91` - offline mode
- `client/lib/screens/place_details_page.dart:49-95,126,176` - details page
- `client/lib/screens/places_page.dart:40-104` - list page
- `client/lib/screens/outline_review_page.dart:216-230,593,638-698` - edit dialog pattern
- `client/lib/screens/campaign_cast_page.dart:54-67,70-89,124-145` - change, reload, picker and confirm patterns

## Architecture Documentation

- The engine is pure Dart (ADR-009), and rules are checked only by building a `LocationMap` over the full changed list. Services do the I/O, and pages call services.
- A link is stored once, on one place, and `routesOf` and `heldBy` identify the holder. Removing a route means editing the holder's `links`.
- Restore semantics depend on `source`. Only `play` rolls back, and the restore then repairs references that dangle.
- A turn and its snapshot are written in one transaction. Hand edits would be the first writes to places outside a turn.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-10-issue-347-current-location-plan.md:80,549-550`: hand-set current place deferred to #351; a merge must rewrite turn keys or keep an id redirect.
- `thoughts/shared/plans/2026-12-10-issue-349-places-pages-plan.md:592-622`: D8 (an unfit map lists flat, repair belongs to #351), D10 (empty text to revisit), D11 (labels file to reuse).
- `thoughts/shared/plans/2026-12-10-issue-346-location-proposals-plan.md:121,915,942,965`: hand hide, relayout and repair of an unfit map are deferred to #351.
- `thoughts/shared/plans/2026-12-10-issue-350-map-view-plan.md:77,95,587,764,864`: the map view stays clear of #351 and its edits.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`
- `thoughts/shared/research/2026-12-10-issue-349-places-pages-research.md`
- `thoughts/shared/research/2026-12-10-issue-350-map-view-research.md`

## Open Questions

1. **Owner's decision.** Is it Option A (the restore drops the clashing alias) or Option B? If B, which variant: B1 (marker on K), B2 (a campaign-level record of merged ids) or B3 (K becomes `player`)?
   - Note: the clash arises only when K is non-play.
   - B1's marker is lost when K is from play.
   - B2 can leave rewritten turns dangling when K is from play and created after S.
2. **Source after a hand edit of a play place.**
   - Does an edit (rename, kind, parent, links) keep `source: play`? If so, any restore, the latest snapshot included, undoes it.
   - Or does a hand edit turn the place into `player`, so that later restores keep it?
   - The same question applies to Remove of a play place: a restore brings it back.
3. **A name clash that no merge causes.** Should a restore handle the case where a hand-added place has the name of a play place the restore brings back? Option A as stated covers aliases only.
4. **Dropping an alias.** Must Rename and edit also allow the player to remove an alias? The ticket lists name, kind, description and parent only.
5. **Merge details.**
   - Which place's description, discovery, visibility, position and director notes win?
   - Is a link between K and M dropped?
   - When both K and M link to the same place, which link is kept (`link_duplicate`)?
   - Does a merge that would create a containment loop get refused?
6. **Scene re-pointing.** No scene sets `location_id` until #352. Is a rewrite of the outline JSON still wanted now, in place on the latest and in-play version rows, without a new version?
7. **Offline current place.** Offline campaigns never set `location_id`. Should #351 let the player set the current place by hand? It is not in the ticket text, and #347 deferred it to #351.
8. **Saving positions.** Should hand edits run `layOutMap` and save the positions it assigns, as `data-model.md:148-150` says? The map view today lays out unsaved places in memory only.
9. **Director mode.** Should editing be available only in director mode? Hidden places can only be seen and picked there, for example as a parent or merge target.
10. **Bundle import "Merge" mode.** It can reinsert a merged-away place. Is that in scope?
