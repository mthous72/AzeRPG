---
date: 2026-12-10T18:52:11-05:00
researcher: mhouston-motzengineering
git_commit: b2124765806737a48243a60d068560c86ec5c22e
branch: feat/issue-352-outline-scene-locations
repository: AzeRPG (mthous72/AzeRPG)
topic: "Issue #352: outline scenes name their locations"
tags: [research, codebase, engine, outline, locations, map, scene, outline-review, story-map]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #352 — outline scenes name their locations

**Date**: 2026-12-10T18:52:11-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: b212476 (main after #355 / PR #403)
**Branch**: feat/issue-352-outline-scene-locations
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

Ticket #352 (M8 Interactive Map): outline generation should fill `Scene.location_id`. Each scene in
the model's reply names a place; the engine creates or matches a location (#344) and sets the
scene's `location_id`. These places stay director-only until play reaches or mentions them (#346),
so the outline does not spoil the map. The offline template outline names places too. The outline
review page shows each scene's place and lets the player change it. Done when a new outline's scenes
name their places and the map shows each one only once play gets there.

This document maps the code involved as it exists today.

## Summary

- **No Python backend exists in this repo.** All outline and location code is the Dart engine at
  `client/lib/engine/src/` (a port, per ADR-009), called from services under `client/lib/services/`.
  `outline.dart:1` still says "a port of `backend/app/engine/outline.py`". `outline_reply.dart`,
  `locations.dart` and `location_proposals.dart` have no backend counterpart and no parity fixtures.
- `Scene.location_id` exists (`models.dart:753`, getter `:776`). It is a nullable `RefType` string.
  Nothing sets it: not the model reply parser (`outline_reply.dart:125-129`), not the offline template
  (`outline.dart:81-85`), not the relationship template (`campaign_type.dart:197-202`). Nothing reads it
  in the turn path either (`outline_position`, `context.dart`, `outline_progress`, `outline_edits` have
  no reference). The only code that touches it is the place merge (`outlineWithPlaceMoved`,
  `location_edits.dart:464-482`). No code checks it against the stored places. The schema names a
  check `validate_scene_references` (`models.dart:760`), but it has no implementation.
- The outline contract (`outline_reply.dart:19-33`) has no place field. `OutlineService.generate`
  (`outline_service.dart:109-148`) saves only the outline row, through `EngineStateStore.saveOutline`.
  It writes no location rows and uses no transaction that spans tables.
- Places are created and matched by the shared `_change` machinery in `location_proposals.dart`.
  Two origins use it today: turns (`applyLocationProposals`, `:208`, source `play`, default visibility
  director) and the story map (`applyStoryPlaces`, `:423`, source `story`, always player-visible).
  Matching is by name or alias through `LocationMap.find` (`locationKey` normalising).
- A hidden place becomes player-visible in two ways. If play **mentions** it, a turn proposes the
  location again with `"visibility": "player"`, and `_change` sets `revealed` (`location_proposals.dart:925-934`).
  If play **reaches** it, a `move` proposal makes it the current place, player-visible and visited
  (`move_proposals.dart:132-150`). The map and Places list hide every place whose `visibility` is not
  `player`, except in director mode (`PlacesService._read`, `places_service.dart:336-364`).
- The outline review page (`outline_review_page.dart`) shows scene title, objective and director-only
  notes. It has no place display and no PlacesService. It offers no scene-level edits; all edits are
  per beat.

## Detailed Findings

### 1. Scene model and outline structure

- `Scene` schema (`client/lib/engine/src/models.dart:742-783`) has these fields: `id`, `schema_version`,
  `title`, `location_id` (nullable `_ref` = `RefType`, `:150`, `:753`), `objective`, `beat_ids`,
  `active_beat_id`, `director_notes` and `possible_outcomes`. Its `after` check covers beat uniqueness
  and the active beat only.
- `OutlineDraft` (`models.dart:898-1003`) holds the `acts`, `scenes` and `beats` lists. `_checkOutline`
  (`:926-961`) checks IDs and references between acts, scenes and beats, but not `location_id`.
  `copyWith` / `withChange` record changes in `change_history`.
- `Campaign` retired `location_ids` and `active_scene_id` (`models.dart:1022-1028`).
- Scene `location_id` is in the backend-written parity fixtures (`fixtures/engine/schemas.json`,
  `models.json`, `engines.json`), as part of the Scene schema shape.
- The outline edits (`outline_edits.dart:224-239`, `_scenes`) copy `...scene.json`. Split, replace
  and move therefore keep a scene's `location_id`.

### 2. Outline generation (direct mode)

- `outlineOutputContract` (`outline_reply.dart:19-33`) gives the JSON shape: acts → scenes
  (`title`, `objective`, `director_notes`, `beats`) → beats → possible outcomes, plus
  `generation_notes`. It has no place field. `outlineInstructions` (`:37-41`) is the protected system
  text. `outlineSystemPrompt` (`:67-77`) adds the relationship instructions and a `[safety]` section.
- The user prompt is `OutlineGenerator.buildPrompt` (`outline.dart:35-51`). It holds the campaign
  title, premise, mode, brief, counts and constraints. It lists no known places.
- `parseOutlineReply` (`outline_reply.dart:97-185`) builds the IDs itself. Each scene is
  `Scene.schema.validate({title, objective, director_notes})` (`:125-129`). The parser only reads the
  keys it knows, so an extra scene key such as `"location"` would be ignored silently today. It also
  refuses a player summary that repeats director notes (`_checkNoLeak`, `:205-214`). It throws
  `OutlineReplyError`, whose `problem` never quotes the reply.
- `outlineOutputTokens` (`:81-86`) estimates 120 tokens per scene.
- `ModelOutlineProvider` (`:218-228`) implements `OutlineProvider` (`outline.dart:9-11`).
- `OutlineGenerator.generate` (`outline.dart:20-33`) checks that the campaign ID, mode and brief match
  the request.
- `OutlineService.generate` (`client/lib/services/outlines/outline_service.dart:109-148`):
  1. It validates the request.
  2. It picks the provider in `_provider` (`:419-465`): direct mode gives `ModelOutlineProvider`
     streaming through OpenRouter (`:439-464`); offline mode gives `DeterministicOutlineProvider`,
     or `RelationshipOutlineProvider` for a relationship campaign (`:421-425`).
  3. It stamps version, `previous_version` and the reason (`:135-145`).
  4. It calls `_state.saveOutline(draft)` (`:146`), a single `_put` (`engine_state_store.dart:81`).
- `OutlineService` has no access to locations today. It holds `_database`, `_openRouter`, `_state`
  (`EngineStateStore`, which does have `locations()` and `locationRow`) and `directorMode`.
- Regenerating saves a new version. Earlier versions stay stored. Accepting a version uses `review`
  (`:367-395`), which calls `startOutline`.

### 3. Offline template outlines

- `DeterministicOutlineProvider.build` (`outline.dart:66-126`) writes scenes titled
  `Act N, Scene M` with fixed objective and notes, and no `location_id`. Its generation note is
  `'Generated by deterministic fixture provider.'`.
- `RelationshipOutlineProvider.build` (`client/lib/engine/src/campaign_type.dart:158+`) titles scenes
  `'<stage title>, scene N'` (`:197-202`), with arc stages (`_arc`). It sets no `location_id`.
- Neither template reads campaign data beyond the request, and neither receives the existing places.

### 4. How places are created and matched (#344 / #346 / #355)

- **The `Location` model** (`client/lib/engine/src/locations.dart`):
  - `LocationKind` (`:20-28`), `BuildingType` (`:32-39`) and `LocationDiscovery` (`:42-46`).
  - `LocationSource` (`:49-65`) is `play`, `card`, `lorebook`, `player` or `story`. It is a string
    constant class validated as `EnumType(LocationSource.values)` (`:206`). It has no `outline` source.
  - Visibility defaults to director and discovery defaults to `heard_of`. `source` is required.
  - `Location.playerVisible` is `visibility == player`.
  - `locationKey` handles normalisation, and `LocationMap.find(name)` looks a place up by name or alias.
  - `LocationMap(...)` throws `LocationMapError` on a `name_taken` clash.
- **`_change`** (`location_proposals.dart:732-959`) is the shared create-or-update step. An `_Origin`
  (`:683-713`) holds `source`, `sourceTurnId`, `changesPlayFields`, `holdsLinksOnPlay`, `usable`
  (which known places a name may resolve to) and `newVisibility`.
  - A name that matches a usable known place updates it. Otherwise a new `Location` is validated from
    the proposal fields (`:751-769`).
  - Aliases owned by another place are dropped. Parents and links that name no known place are dropped.
  - Visibility is one-way, director → player (`:930-934`).
  - A proposal that changes nothing throws `_unchanged`.
  - Allowed fields are `_proposalFields` (`:38-48`).
- **Turns** use `applyLocationProposals(turn, existing:, env:)` (`:208-333`). The origin is `play` with
  `sourceTurnId`, and the default visibility is director. At most `maxLocationsPerTurn = 3` proposals
  are applied. It runs `layOutMap` on new places and returns `LocationChanges`, which carries
  `created`, `updated`, `revealedIds`, `rows`, `appliedIds`, `rejected`, `dropped` and `warnings`.
  `summaries` never mention hidden places (`:176-182`).
- **The story map (#355)** uses `applyStoryPlaces(proposals, existing:, turns:, env:)` (`:423-662`).
  The origin is `story`, with `usable: playerVisible` and `newVisibility: player`.
  - A proposal that names a hidden place is skipped (`StoryPlaceOutcome.hidden`).
  - Proposals are ordered so a parent comes first, and links to later proposals are deferred.
  - There is no per-call cap.
  - It returns `outcomes`, one `(outcome, placeId)` per proposal in order. This per-item mapping of
    proposal to place ID is the shape a scene-to-place assignment needs.
- **The turn prompt** lists places. `knownPlacesText` (`:1036`, player-visible only, max 12) goes in
  the scene context. `hiddenPlacesText` (`:1053`, max 8, preceded by `hiddenPlacesHeading` at `:70-74`)
  goes in the protected engine layer, which tells the model to use hidden places rather than invent
  new ones. Both are ordered by `placesByRelevance` (`:1013`) from a focus place
  (`device_turn_engine.dart:156-203`). The current scene's `location_id` is not used as a focus.
- `promptPlaceName` and `_promptText` (`:1099-1108`) put stored text on one line and cut it to length,
  for safe use in prompts.

### 5. Visibility: "reached or mentioned"

- **Mentioned.** The turn contract (`locationContract`, `location_proposals.dart:55-67`) asks the model
  to propose a known place again with `"player"` visibility when the narration reveals it. `_change`
  then flips `visibility` and sets `revealed`, and the summary shows `Place revealed: <name>`.
- **Reached.** `applyMoveProposals` (`move_proposals.dart:83+`) names a known place, which may be
  hidden. The place becomes current (stored as turn payload key `location_id`,
  `services/turns/current_place.dart:5`), player-visible and visited (`:132-150`). `currentPlaceText`
  (`:176-180`) prints only a player-visible place.
- The engine never reveals a place on its own initiative, for example because the active scene's
  `location_id` points at it. Reveals only happen through these model proposals.
- **The map and Places list.** `PlacesService._read` (`client/lib/services/places/places_service.dart:336-364`)
  sets `shown = director || place.playerVisible`. `map()` (`:293-316`) lays out all places before
  filtering, so positions match. In director mode, `map_view.dart:411,429` labels hidden places
  "director only". Heard-of places draw at 0.45 opacity (`:410,422`). Director mode is stored per
  campaign by `DirectorModeStore`, and the outline review page uses the same store.

### 6. Place edits that touch scenes (#351)

- `PlaceEditor._save` (`client/lib/services/places/place_editor.dart:88+`) writes turn rows, outline
  rows (`:163`) and snapshot rows (`:197`) in one transaction.
- **Merge.** `mergeLocations` sets `turnPlaces {mergeId: keepId}`. `_outlineRows` (`:165-193`) then
  calls `outlineWithPlaceMoved` (`location_edits.dart:464-482`) on the **latest** and **approved**
  outlines only (`:172-175`). Older versions keep the old ID.
- **Remove.** `removeLocation` (`location_edits.dart:437-460`) sets `turnPlaces {id: null}`.
  `_outlineRows` ignores null moves, so scenes keep a `location_id` for a place that no longer exists.
  No test covers removing a place that an outline scene uses.
- ADR-011 records the merge behaviour (`docs/decisions/ADR-011-locations-and-map.md:103-105`).

### 7. Story map from history (#355, just merged)

- `StoryMapBuilder.propose` / `keep` (`client/lib/services/places/story_map_builder.dart:142-245`,
  `:286+`) sends `knownPlacesText(map)` (player-visible only) and the journal turns
  (`engine/src/story_map.dart:112-145`). It never reads outlines or scenes.
- A hidden place is never sent, shown or changed (`story_map_builder_test.dart:265`). A story proposal
  whose name matches a hidden place is left out, so a story-map run cannot reveal an outline's hidden
  place. It also cannot create a duplicate, because the hidden place keeps its name.

### 8. Storage, snapshot, restore, export

- **Tables.** `EngineTables.outlines` and `EngineTables.locations` (`local_database_api.dart:71,87`)
  are generic `(id, campaign_id, payload, updated_at)` tables (`local_database_io.dart:108-115`).
  Local `schemaVersion = 6` (`:98`): outlines arrived in v4 and locations in v6. A new scene field
  inside the outline payload needs no SQL migration, and neither does a new value inside the location
  payload. Adding a `LocationSource` value changes the `Location` schema enum, and older app versions
  would refuse to read such rows (`LocationRows.read` validates).
- **Snapshot.** `EngineStateStore.snapshotState` (`engine_state_store.dart:198-231`) keeps the latest
  outline, the approved outline (when it differs) and only places with source `play`
  (`LocationRows.rollsBack`, `local_database_api.dart:131`).
- **Restore.** `restoreCampaignTo` (`local_database_io.dart:464-529`) deletes outline versions above
  the snapshot's, deletes `play` places, re-inserts both, and repairs dangling place references
  (`repairedAfterRestore`). It does not check scene `location_id`. A place with any source other than
  `play` survives every restore. A place with source `play` and no `source_turn_id` would be deleted
  by a restore to a snapshot taken before it existed.
- **Export and import.** `campaign_porter.dart:193-200` exports both outlines and locations. Import
  (`:348-361`, `_withIds` at `:403-422`) rewrites every string that equals a renamed ID, so a scene's
  `location_id` follows its place's new ID. Bundle validation (`campaign_bundle.dart:297-305,352-359`)
  does not cross-check scenes against places.

### 9. Outline review page

All of this is in `client/lib/screens/outline_review_page.dart` (758 lines).

- **Constructor.** `OutlineReviewPage({required campaignId, required OutlineService outlines})`
  (`:19-23`). It is opened from `conversation_page.dart:175-180` and `resume_campaign_page.dart:326-330`.
- **Layout.** `_outline()` (`:487-532`) lays out two book pages. `_actBlock()` (`:537-604`) renders
  scenes inline (`:551-602`): the title (`:564-566`), `Objective: …` (`:567-568`) and `_directorNotes`
  (`:132-140`, `DirectorOnly` widgets shown only when `_director`).
- **Beats.** Beats are `ListTile`s keyed `beat-<id>`, each with an edit icon and the `_beatMenu`
  (`:303-324`) for split, replace and move.
- **Dialogs.** `_BeatEditDialog` (`:697-757`) and `_NewBeatDialog` (`:611-693`) are private
  `AlertDialog` wrappers.
- **After an edit.** Results replace `_data` directly (`_run` at `:103-119`, `_showReshaped` at
  `:236-244`). The page reloads only on `outlineNotFound`.
- **Missing pieces.** The page has no scene edit, no reject button, and no reference to places.
- **Edit API.** `OutlineService` has `editBeat` (an in-place edit of the same version) and
  `_reshape` (which saves the next version). It has no scene edit method.

### 10. Docs and roadmap

- ADR-011:
  - `:5`: "Starts M8 — Interactive Map".
  - `:9-10`: "Scenes already have a `location_id`, but no record exists behind it".
  - `:143-144`: "`Scene.location_id` is not yet checked against a campaign's locations. Outline scenes
    name their places in #352."
- `docs/roadmap.md:40` lists #352 under "After the MVP".
- `docs/architecture/data-model.md` does not mention `Scene.location_id`.
- The #346 and #347 plans (`thoughts/shared/plans/2026-12-10-issue-346-…-plan.md:123`, and the #347
  plan `:81`) defer `Scene.location_id` checks to #352.

## Code References

- `client/lib/engine/src/models.dart:742-783`: `Scene` with `location_id`
- `client/lib/engine/src/models.dart:898-1003`: `OutlineDraft`, `_checkOutline`, `withChange`
- `client/lib/engine/src/outline_reply.dart:19-41`: outline contract and instructions
- `client/lib/engine/src/outline_reply.dart:97-185`: `parseOutlineReply` (scene at `:125-129`)
- `client/lib/engine/src/outline.dart:35-51`: `buildPrompt`
- `client/lib/engine/src/outline.dart:66-126`: offline template
- `client/lib/engine/src/campaign_type.dart:158-…`: `RelationshipOutlineProvider` (scenes at `:197-202`)
- `client/lib/engine/src/outline_edits.dart:224-239`: scene copy keeps `location_id`
- `client/lib/services/outlines/outline_service.dart:109-148,419-465`: generate and provider choice
- `client/lib/engine/src/locations.dart:49-65,206`: `LocationSource` enum
- `client/lib/engine/src/location_proposals.dart:38-74`: proposal fields, contract, hidden heading
- `client/lib/engine/src/location_proposals.dart:208-333`: `applyLocationProposals`
- `client/lib/engine/src/location_proposals.dart:423-662`: `applyStoryPlaces` (outcomes per proposal)
- `client/lib/engine/src/location_proposals.dart:683-959`: `_Origin`, `_find`, `_change`
- `client/lib/engine/src/location_proposals.dart:1013-1064`: relevance order, known/hidden prompt text
- `client/lib/engine/src/move_proposals.dart:83-150,176-180`: move reveals and visits
- `client/lib/engine/src/location_edits.dart:437-482`: remove, `outlineWithPlaceMoved`
- `client/lib/services/places/places_service.dart:293-364`: visibility filter for map and list
- `client/lib/services/places/place_editor.dart:88-227`: one-transaction save incl. outline rows
- `client/lib/services/places/story_map_builder.dart:142-286`: #355 propose and keep
- `client/lib/services/turns/device_turn_engine.dart:156-203,388-454`: prompt places, save places and moves
- `client/lib/services/engine_state_store.dart:59-60,81-93,183-231`: rows, outlines, locations, snapshot
- `client/lib/services/local_database_api.dart:102-145`: `LocationRows` (`rollsBack` `:131`)
- `client/lib/services/local_database_io.dart:98,464-529`: schema version, restore
- `client/lib/screens/outline_review_page.dart:132-140,487-604`: scene rendering

## Tests (existing)

- **Outline reply.** `client/test/engine/outline_reply_test.dart` covers parsing (`:66-142`), the
  refused group (`:150-244`, including "the error never quotes the reply" at `:231`), the generator
  (`:254`) and prompt contents (`:282-304`).
- **Outline service and review page.**
  - `client/test/outline_service_test.dart` has the groups direct mode (`:101`), offline mode (`:262`)
    and a request that cannot start (`:285`). It uses `MemoryDatabase`, `saveCampaignRows`, and
    `MockClient.streaming` with `sseResponse` and `openRouterDelta`.
  - `client/test/outline_review_page_test.dart` uses a real offline `OutlineService` and seeds an
    outline of 1 act, 1 scene and 2 beats (`:34-40`). Its helpers are `open()` (`:175-184`) and the
    book-page helpers `on(page0/1)`. The direct-mode test is at `:421-495`.
  - `client/test/outline_edits_test.dart` covers the outline edits.
- **Places engine.** `client/test/engine/location_proposals_test.dart`, `locations_test.dart`,
  `map_layout_test.dart`, `story_places_test.dart`, `story_map_test.dart`, `location_replies_test.dart`
  and `move_proposals_test.dart`.
- **Turn integration.** `client/test/location_turns_test.dart` and
  `client/test/current_place_turns_test.dart`. The latter includes "to a hidden stored place reveals
  it and marks it visited" (`:136`), "is not shown when the player may not know it" (`:219`) and
  "lists a place once a later turn reveals it" (`location_turns_test.dart:317`).
- **Map and places UI.**
  - `client/test/map_page_test.dart:173` "a hidden place is drawn only in director mode".
  - `client/test/places_service_test.dart:107` "hidden places are listed only for the director".
  - `client/test/place_editor_test.dart:213` "a merge moves scenes in the latest outline and the one
    in play".
  - `client/test/story_map_builder_test.dart:265` "a hidden place is never sent, shown or changed".
- **Storage and upgrade.** `client/test/database_location_test.dart` and
  `client/test/engine_state_store_test.dart`. The upgrade fixtures under `fixtures/upgrade/` include a
  schema-v5 sqlite file and a format-v4 bundle.

## Architecture Documentation

- **Engine and service split.** Pure engine functions take the stored places and return the rows to
  save. Services do the reads and writes in one `applyChanges` transaction (see `PlaceEditor._save`,
  `LocalTurnStore.saveTurn`). `OutlineService.generate` is the exception: today it writes only the
  outline.
- **Place origins differ by `_Origin` only.** Each origin sets the source, what may be matched, the
  default visibility, and whether play fields may change. A new origin, such as an outline, would fit
  that pattern.
- **Who writes the text.** The model writes text, and the engine makes IDs and structure. Reply errors
  never quote model text. Hidden content never reaches player-facing strings.
- **Device-only features have no backend parity** (ADR-009).

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`: the proposal family
  pattern, prompt layers, and the owner decision that a clashing alias is dropped rather than the
  whole proposal.
- `thoughts/shared/research/2026-12-10-issue-347-current-location-research.md`: the current place,
  stored as turn key `location_id`.
- `thoughts/shared/research/2026-12-10-issue-350-map-view-research.md` and the `-plan.md`: the map
  view.
- `thoughts/shared/research/2026-12-10-issue-351-edit-places-research.md`: hand edits, merge and remove.
- `thoughts/shared/research/2026-12-10-issue-355-map-from-history-research.md` and the `-plan.md`:
  the story map.

## Related Research

See Historical Context above.

## Open Questions

1. **Source of outline places.** No `LocationSource` exists for an outline.
   - A new value (`outline`) changes the `Location` schema enum. Older apps and bundles would refuse
     those rows.
   - Reusing `story` or `player` avoids that, but blurs the meaning.
   - `play` would be rolled back by a restore, and with no `source_turn_id` the place could vanish
     while scenes still point at it.
   - Which source should be used, and should a restore keep outline places?
2. **Regenerated, rejected or unapproved drafts.** Should places be created when a draft is generated,
   or only when it is approved? Regenerating several times could leave hidden places that no scene in
   play uses. Should they be cleaned up, and when?
3. **Matching visible vs hidden places.** May an outline scene match a place the player already knows
   (giving no spoiler), a hidden place, or both? Should known places be listed in the outline prompt so
   the model reuses them? That would put campaign place text in the outline system or user message.
   Hidden places are now only in the turn's protected layer.
4. **How much of a place the reply gives.** Name only, or kind, building type, description, parent and
   links as in a turn proposal? Is there a cap, given that one place per scene can mean up to 48
   scenes? Several scenes may share one place.
5. **A bad place in a reply.** If a scene's place fails validation or clashes, should the whole
   outline be refused (`OutlineReplyError`, the current strict parser style), or should that scene be
   left with no place?
6. **Offline template names.** What names should the offline and relationship templates give, given
   that their text ignores the brief? Generic names such as "The crossroads" could clash with or match
   the player's own places.
7. **Review-page change semantics.**
   - Should changing a scene's place edit the version in place (like `editBeat`) or save the next
     version (like `_reshape`)?
   - May the player pick only existing places, or also type a new name that creates a place?
   - Should the picker list hidden places outside director mode? Listing them would spoil the map.
   - The page has no place display today, and the review page shares `DirectorModeStore` with the map.
8. **Revealing when a scene becomes active.** Should a scene's place be revealed or made current when
   play reaches that scene's beats? Or only by the model's `move` and `location` proposals ("reached or
   mentioned"), which is the only reveal path today? Should the active scene's `location_id` focus the
   turn prompt's place lists or hint the model?
9. **Removed places.** `removeLocation` leaves scenes pointing at a deleted place. Should #352 clear
   them, and should reads tolerate a dangling `location_id`?
10. **Older outline versions.** A merge moves only the latest and approved outlines. Is that enough
    once every outline carries place IDs?
