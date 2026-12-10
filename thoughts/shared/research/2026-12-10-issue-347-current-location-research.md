---
date: 2026-12-10T14:34:05-05:00
researcher: mhouston-motzengineering
git_commit: 35fe877a1ceafd87c12c63e0717408b30c0404ba
branch: feat/issue-347-current-location
repository: mthous72/AzeRPG
topic: "Issue #347: track where the story is right now (current location on turns, journal, play screen, snapshots)"
tags: [research, codebase, locations, turns, journal, snapshots, play-screen, m8]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #347 — track where the story is right now

**Date**: 2026-12-10T14:34:05-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 35fe877a1ceafd87c12c63e0717408b30c0404ba
**Branch**: feat/issue-347-current-location
**Repository**: mthous72/AzeRPG

## Research Question

Ticket #347 asks for a `move` proposal that sets the campaign's current place (and marks it
`visited`), a location on each turn row and journal entry, the current place in the play screen's
scene header, and snapshot restore returning to the earlier place — with the place stored on the
turn row rather than the campaign row. This document maps what exists today for each of those:
turn rows and their storage/restore (and whether a new turn field needs a schema bump, bundle bump
or fixtures), journal entries, the play screen's scene header, snapshot restore, how #346 parses
location proposals from the reply, the offline turn path, logging counts, and M8 art direction.

All paths below are relative to the worktree root unless noted.

## Summary

- **Turn rows are one JSON payload.** The `turns` table has only `id, campaign_id, payload,
  updated_at` (`client/lib/services/local_database_io.dart:31`). The payload is
  `{...engineTurn, id, campaign_id, sequence, player_input, narration, recap}` built in
  `LocalTurnStore.saveTurn` (`client/lib/services/turns/local_turn_store.dart:79-122`), where
  `engineTurn` comes from `DeviceTurnEngine.save` (`client/lib/services/turns/device_turn_engine.dart:421-433`).
  Extra keys are already carried this way: `opening` was added by #325 (commit 35622c6) with no
  database schema bump, no bundle format bump and no new upgrade fixture. Bundles export and import
  turn payloads as raw maps, so extra keys pass through (`campaign_porter.dart:150`, `:321-325`).
- **The stored turn payload is not validated by the engine `Turn` schema**, which forbids extra
  fields (`client/lib/engine/src/schema.dart:709-714`) and is frozen against the retired backend by
  `client/test/engine/schema_parity_test.dart` + `fixtures/engine/schemas.json`. The same parity
  lock covers `JournalEntry` (`client/lib/engine/src/models.dart:1189-1218`). `Location` is
  deliberately outside `engineSchemas` (ADR-011 decision 1).
- **Restore deletes turns with `sequence > N`** and journal entries whose turn is gone, wipes and
  reinserts npc/mechanical/fact rows, and rolls back only `source: play` places
  (`local_database_io.dart:267-331`). Anything stored on turn rows therefore rolls back with no
  extra step, as the ticket describes. Places from other sources keep a later `visited` mark
  (ADR-011 consequences, `docs/decisions/ADR-011-locations-and-map.md:89-90`).
- **Location proposals** are filtered by `proposal.type == 'location'` from `turn.proposedUpdates`
  (`client/lib/engine/src/location_proposals.dart:207-325`), applied in `DeviceTurnEngine.save`
  via `_locations` (`device_turn_engine.dart:375`, `:499-515`), and saved as rows in the turn's
  transaction (`:418-419`). Proposal parsing is generic: `buildTurn` validates every proposal
  through `TurnProposal.schema` (`turn_resolution.dart:23-53`, `models.dart:1131-1167`); any `type`
  string is accepted and each feature filters by type. The prompt's location contract is
  `locationContract` (`location_proposals.dart:54-66`), appended in `context.dart:318`.
- **There is no scene header widget and no current-place concept yet.** The play screen shows an
  inline `Text` keyed `current-scene` ("Scene: <title>\nObjective: <obj>") from
  `ConversationController.scene` / `DeviceTurnEngine.currentScene`, which returns null with no
  approved outline. The prompt uses `latestChangedPlaceId` as an interim focus "until #347"
  (`location_proposals.dart:602-608`, `device_turn_engine.dart:154-157`).

## Detailed Findings

### 1. Turn rows: shape, write, read

- Table: `turns (id TEXT PRIMARY KEY, campaign_id TEXT NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)` — `client/lib/services/local_database_io.dart:31`. `LocalDatabase._row` (`:206`) JSON-encodes the payload; writes use `ConflictAlgorithm.replace`.
- Write path: `DeviceTurnEngine.save` (`device_turn_engine.dart:336-479`) builds `engineTurn`:
  `proposed_updates`, `applied_update_ids`, `created_at`, optional `rules_results`, `outcomes`,
  `opening` (`:421-433`), checks it is JSON-encodable (`:434-441`), then calls
  `LocalTurnStore.saveTurn` (`local_turn_store.dart:79-122`), which adds `id`, `campaign_id`,
  `sequence` (= `existing.length + 1`), `player_input`, `narration`, `recap`, builds the snapshot
  state with the pending engine rows (`:99-100`) and writes turn + engine rows + snapshot + recap
  in one `applyChanges` call (`:101-121`).
- Read paths:
  - `listCampaignItems` orders by `json_extract(payload,'$.sequence') ASC, updated_at ASC` (`local_database_io.dart:239`).
  - `TurnRecord.fromJson` / `toJson` (`client/lib/services/turns/turn_record.dart:17-31`, `:66`) — the UI-side record: id, player_input, narration, sequence, rules_results, outcomes; `toJson` emits only id/input/narration/sequence.
  - Engine history `_history` (`device_turn_engine.dart:926-949`) rebuilds `Turn`s from only id/player_input/narration (opening turns via `row[openingKey]`).
  - `LocalTurnStore.replay` (`local_turn_store.dart:56-68`) reads `opening` back off a saved row for the trace.
  - `JournalService.load` reads turn rows directly (`client/lib/services/journal/journal_service.dart:125-128`).
- Precedent for a new turn key: `openingKey = 'opening'` (`client/lib/services/turns/campaign_opening.dart:19`) is written at `device_turn_engine.dart:432` and read at `:941` and `local_turn_store.dart:64`. Commit 35622c6 (#325) touched neither `local_database_io.dart` versions, `campaign_bundle.dart` formatVersion, nor `fixtures/upgrade`.
- In-memory test DB: `client/test/support/memory_database.dart` (sorts turns by `sequence`, `:36-46`; `restoreCampaignTo` mirrors SQLite at `:56-102`). No web implementation exists.

### 2. Database schema and migrations

- `schemaVersion = 6` (`local_database_io.dart:95-98`); `onCreate` `:25-41`; `onUpgrade` has `if (oldVersion < N)` steps `:43-69`; v6 (#345) only runs `_createEngineTables` (`:66-69`, `:108-115`) for `EngineTables.all` (`client/lib/services/local_database_api.dart:62-89`).
- No `ALTER TABLE` exists anywhere; all per-row data lives in JSON payloads.
- `onDowngrade` throws `LocalDatabaseNewerException` (`:70-75`, #311): a newer-version database is refused, so an older build cannot drop unknown fields by re-saving.
- Tests asserting the version: `client/test/recap_storage_test.dart:57`, `client/test/newer_database_test.dart:36`, `client/test/campaign_portability_test.dart:943` (`CampaignPorter.databaseSchema == schemaVersion`).

### 3. Snapshots and restore

- Snapshot row: `{id: 'snapshot-<turnId>', campaign_id, sequence, created_at, state}` (`local_turn_store.dart:104-114`). `state` is `SnapshotState` (`local_database_api.dart:163-237`): outline, approved_outline, npc_states, mechanical_states, campaign_facts, locations. Built by `EngineStateStore.snapshotState` (`client/lib/services/engine_state_store.dart:198-232`); locations only where `LocationRows.rollsBack(row)` (source `play`, `:227-230`). The campaign row and journal entries are not in snapshots.
- Restore: `LocalDatabase.restoreCampaignTo` (`local_database_io.dart:267-331`), one transaction:
  1. delete `turns` and `snapshots` with `sequence > N` (`:278-283`);
  2. delete recaps (`:285-286`);
  3. delete journal entries whose `turn_id` is no longer in `turns` (`:287-290`);
  4. delete outlines newer than the snapshot's (`:291-293`);
  5. delete all npc/mechanical/fact rows (`:294-301`) and play-source places (`:303-306`);
  6. reinsert snapshot rows (`:307-318`);
  7. repair kept places' parents/links that point at removed places (`LocationRows.repairedAfterRestore`, `:319-330`).
- Entry point: `LocalCampaignStore.restoreSnapshot` (`client/lib/services/campaigns/local_campaign_store.dart:134`), called from `client/lib/screens/snapshot_restore_page.dart:58`.
- Consequences for a turn-held place: turn payload keys are never edited by restore; the surviving latest turn's key is what remains. A place created by a later turn (source `play`) is removed by restore, while the turns that named it are removed too. A non-play place a later turn marked `visited` stays `visited` (ADR-011:89-90).

### 4. Portable bundle (formatVersion 5)

- `client/lib/services/portable/campaign_bundle.dart`: `formatVersion = 5` (`:36`); `decode` refuses >5 and <1, checks checksum, then `upgrade` (`:83-126`, `:142-157`) which only converts legacy settings. Missing optional sections default to empty (e.g. `engine_state` null → empty `BundledEngineState`, `:265`).
- Turn validation on import checks only `id`, `campaign_id`, `sequence == index+1`, string `player_input`/`narration` (`:510-526`). Turns export as raw payloads (`client/lib/services/portable/campaign_porter.dart:150`) and import as `{...turn, id, campaign_id}` (`:321-325`).
- Format table: `docs/architecture/portable-bundle.md:88-94`.

### 5. Upgrade fixtures

- `fixtures/upgrade/client/` holds sqlite+json at schema v2–v5; `fixtures/upgrade/bundles/` holds format v1, v1, v2, v4. No v6 database or format-5 bundle fixture exists.
- `client/test/upgrade_fixtures_test.dart` opens each, checks version, load, engine state, a snapshot restore and continued play; it asserts `locations` is empty below db v6 (`:130-132`) and below bundle format 5 (`:217-219`).
- `client/test/upgrade_fixture_writer_test.dart` writes new fixtures when `FIXTURE_OUT` is set; `fixtures/upgrade/README.md:28-53` says never edit an existing fixture.

### 6. Journal entries

- Model: `JournalEntry` (`client/lib/engine/src/models.dart:1189-1218`): id, campaign_id, turn_id, title, summary, event_type, act_id, scene_id, beat_id, created_at. No location field. Its schema is in `engineSchemas` and parity-checked against `fixtures/engine/schemas.json` (`client/test/engine/schema_parity_test.dart:66-94`; the frozen file is described at `:1-4`). Unknown fields are rejected (`schema.dart:709-714`).
- Built per turn by `turnJournalEntry` (`client/lib/engine/src/journal.dart:48-79`), called from `DeviceTurnEngine._journalRow` (`device_turn_engine.dart:619-639`), saved as a separate `journal_entries` row in the turn's transaction (`:412-416`; `EngineStateStore.journalEntryRow`, read by `journal()` at `engine_state_store.dart:137-144`).
- Display: `JournalService.load` (`journal_service.dart:105-134`) joins entries to turn rows by `turn_id` and builds a `JournalItem` per turn (`:136-160`); a turn without an entry is worded from the turn row itself (`:149-150`, `:167-181`). `JournalItem` (`:27-68`) carries sceneId/act/scene/beat titles and director notes. Outline act/scene/beat lookups are in a private class named `_Places` (`:183-215`) — "places" there means outline positions, not `Location`s.
- Rendered by `client/lib/screens/journal_page.dart`: scene headings `Key('journal-scene-<id>')` (`:134-153`), a `ListTile` per entry (`:156`); opened from the play screen's book icon (`conversation_page.dart:328`).

### 7. Play screen scene header

- `client/lib/screens/conversation_page.dart` `ConversationPage` (`:31`) still uses `Scaffold` + `AppBar('Play')` (`:285`), not the `OpenBook` frame from #335.
- The "scene header" is an inline `Text` with `Key('current-scene')` (`:346-356`): `Scene: <title>` plus `\nObjective: <obj>` when non-empty, placed after the recap and before character status and `_PacingPrompt` (`:366`).
- Data: `ConversationController.scene` (`client/lib/services/conversation/conversation_controller.dart:64`, `:91`), type `CurrentScene` (`client/lib/services/turns/current_scene.dart:28-54`: title, objective, pacing). Loaded in `reload()` (`:157-250`, `loadScene` at `:183`, errors → null), and `reload()` runs when a turn's stream finishes (`:367-371`).
- Source: `TurnProvider.loadScene` (`turn_provider.dart:193`) → offline/direct providers (`offline_turn_provider.dart:122-125`, `direct_turn_provider.dart:245`) → `DeviceTurnEngine.currentScene` (`device_turn_engine.dart:865-883`), which returns null when there is no approved outline, every beat is finished, or the outline cannot be read. So today the header is absent for a campaign with no outline.
- Tests: `client/test/current_scene_test.dart:231-295` (text with/without objective, absent with no outline, reload updates it, load failure doesn't stop play); `client/test/pacing_prompt_test.dart` (keeps `current-scene` present). No widget test covers a location on the play screen or the journal.

### 8. #346 location proposals (pattern for a `move` proposal)

- Parsing: `parseProviderResponse(raw)` (`turn_output.dart`) gives narration + proposal maps; `buildTurn` validates each with `TurnProposal.schema` (`turn_resolution.dart:31-52`). `TurnProposal` (`models.dart:1131-1167`) normalizes `{"type","updates"}` (or legacy `data`) into `{type, payload}`; `type` is any 1–100 char string. A malformed proposal fails the whole turn (`invalidUpdate`, `turn_resolution.dart:43-44`); an unknown type is simply ignored by every applier.
- Applier: `applyLocationProposals(turn, existing:, env:)` (`location_proposals.dart:207-325`) filters `type == locationProposal` (`:19`, `:212-215`), resolves names via `map.find(name)` (name/alias normalized per ADR-011 decision 4), applies at most `maxLocationsPerTurn = 3` (`:22`, `:238-241`), and returns `LocationChanges` (`:130-182`): created, updated, revealedIds, rows, appliedIds, rejected, dropped, contradictions, warnings, map. Proposals are applied in order against a running `map`, so a later proposal in the same turn can find a place an earlier one created (`:262`). A `location` proposal can already set `discovery: visited` on any place (`:541-547`).
- Engine wiring: `_locations` (`device_turn_engine.dart:499-515`) loads stored places and calls the applier; failures to read stored places yield empty changes. `places.appliedIds` join `applied_update_ids` (`:394-400`); `places.rows` are saved as `EngineStateStore.locationRow` (`:418-419`); `places.warnings` become outcomes (`:388-393`); `places.summaries` go to the player (`:477`, `LocationChanges.summaries` at `:175-181`).
- Prompt: `locationContract` (`location_proposals.dart:54-66`) is added to the engine instructions when `locations: true` (`context.dart:318`); `knownPlacesText` ends the scene context (`context.dart:299-306`) and `hiddenPlacesText` follows the contract (`:319`). The scene context starts with `Scene: <title>\nObjective: <obj>` (`:300`). Both lists are ordered by `placesByRelevance(map, focusId:)` (`location_proposals.dart:621-638`), whose `focusId` today is `latestChangedPlaceId` (`device_turn_engine.dart:153-157`, comment "Until #347 stores where the player is").
- Pattern parallel: campaign facts — `factProposalTypes` (`client/lib/engine/src/campaign_facts.dart:26`), `applyFactProposals` (`:210`), `_facts` in the engine (`device_turn_engine.dart:523-551`).
- Tests: `client/test/engine/location_proposals_test.dart`, `client/test/engine/locations_test.dart`, `client/test/engine/map_layout_test.dart`, `client/test/location_turns_test.dart`.

### 9. Offline turn path

- `OfflineTurnProvider` (`client/lib/services/turns/offline_turn_provider.dart`). A player turn passes plain templated text as `raw` (`:83-94`), so `parseProviderResponse` yields no proposals; the opening passes `{"narration": ..., "proposals": []}` (`:71-81`). The class doc says offline turns carry no proposals and leave engine state as is (`:14-16`). It still goes through `DeviceTurnEngine.save`, so anything `save` writes onto `engineTurn` unconditionally also lands on offline turns.
- There is no separate "sample" campaign/turn path in `client/lib` (grep for `sample` finds none).

### 10. Logging counts

- `TurnTrace` (`client/lib/services/turns/turn_provider.dart:102-`) holds counters including `placesCreated` (`:129`) and `locationProposalsRejected` (`:135`); set in `save` (`device_turn_engine.dart:451-464`).
- Emitted in the `turn_stream` event (`client/lib/services/turn_stream_client.dart:154-189`), with a comment that location fields are counts only because names may come from the model (`:174-179`: `places_created`, `places_updated`, `location_proposals_rejected`, `location_parts_dropped`, `location_contradictions`).
- `docs/operations/observability.md` documents the `turn_stream` fields (e.g. `facts_recorded` at `:30`, `opening` at `:40`); the five location fields from #346 are not listed there.

### 11. M8 art direction and frame

- `docs/roadmap.md:49`: #347 changes the play screen and "follows #339"; #349/#350 need the open-book frame and theme. `docs/roadmap.md:39` lists "the current place" in the M8 MVP.
- `docs/art/m8/README.md`: art for the #350 map and #349 list — portrait concept, 11 glyphs at 24/48/72 px, names kept visible because inn and tavern are hard to tell apart at 24 px.
- `docs/design/storybook-theme.md:29-47`: `OpenBook` replaces `AppBar` with a heading; actions are small `IconButton`s; the book owns scrolling; colours from `colorScheme`, text from `textTheme`, spacing from `StorybookSpacing`; new colour pairs need a contrast test (4.5:1 text, 3:1 controls). Frame insets: `docs/art/README.md:16-20`.
- Nothing in `docs/` or `thoughts/` defines a "scene header" design.

## Code References

- `client/lib/services/local_database_io.dart:31` — turns table columns
- `client/lib/services/local_database_io.dart:43-75,95-115` — migrations, schemaVersion 6, downgrade refusal
- `client/lib/services/local_database_io.dart:267-331` — `restoreCampaignTo`
- `client/lib/services/turns/local_turn_store.dart:79-122` — `saveTurn` (turn + snapshot + recap, one transaction)
- `client/lib/services/turns/device_turn_engine.dart:153-157` — interim focus place (`latestChangedPlaceId`)
- `client/lib/services/turns/device_turn_engine.dart:336-479` — `save` (engineTurn, engine rows, trace counts)
- `client/lib/services/turns/device_turn_engine.dart:499-515` — `_locations`
- `client/lib/services/turns/device_turn_engine.dart:619-639` — `_journalRow`
- `client/lib/services/turns/device_turn_engine.dart:865-883` — `currentScene`
- `client/lib/services/turns/device_turn_engine.dart:926-949` — `_history`
- `client/lib/services/turns/campaign_opening.dart:19` — `openingKey`, precedent for a turn payload key
- `client/lib/engine/src/location_proposals.dart:19,54-66,207-325,602-638` — type, contract, applier, focus/relevance
- `client/lib/engine/src/models.dart:1131-1167,1189-1218,1244-1279` — TurnProposal, JournalEntry, Turn schemas
- `client/lib/engine/src/schema.dart:709-714` — extra fields forbidden
- `client/test/engine/schema_parity_test.dart` — parity lock on engine schemas
- `client/lib/engine/src/journal.dart:48-79` — `turnJournalEntry`
- `client/lib/services/journal/journal_service.dart:105-160` — journal items from entries + turn rows
- `client/lib/screens/conversation_page.dart:346-356` — `current-scene` text
- `client/lib/services/turns/current_scene.dart:28-54` — `CurrentScene`
- `client/lib/services/conversation/conversation_controller.dart:157-250,367-371` — reload after turn
- `client/lib/services/engine_state_store.dart:183-232` — `locations`, `snapshotState`
- `client/lib/services/portable/campaign_bundle.dart:36,83-157,510-526` — bundle format and turn checks
- `client/lib/services/portable/campaign_porter.dart:150,321-325` — turn export/import
- `client/lib/services/turns/offline_turn_provider.dart:71-94` — offline raw replies
- `client/lib/services/turn_stream_client.dart:154-189` — `turn_stream` log event
- `client/lib/engine/src/context.dart:299-319` — scene context and location contract placement

## Architecture Documentation

- Engine (pure Dart, ADR-009) decides; services store. Engine appliers (`applyLocationProposals`, `applyFactProposals`, `applyMechanicalProposals`) take a `Turn` plus stored state and return a changes object with applied IDs, rejected/dropped items and rows; `DeviceTurnEngine.save` collects rows and IDs and saves everything in one transaction with the turn and its snapshot.
- A bad proposal never blocks a turn: it is rejected/dropped and counted in the trace; model text never reaches logs.
- Turn rows are open-ended JSON; engine models with backend parity are closed (extra fields forbidden) and frozen. New engine-only features (journal building, locations) live outside the parity set or add fields only to device-side payloads.
- Rollback semantics come from where data lives: turn-row data and journal entries go with removed turns; snapshot-held tables are wiped and reinserted; non-play places persist.
- `docs/architecture/data-model.md:59-78` documents turn row keys and snapshot/restore behaviour; ADR-011 "Follow-up work" (`:100-101`) names #347 as replacing the interim focus.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md` — research for the #346 turn-side proposals this ticket builds on.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`

## Open Questions

1. **Turn key and carry-forward.** Should every turn record a place (copying the previous turn's place when it has no `move`), so "the latest turn's place" is the current one, or only turns that moved (current = latest turn with a place)? The ticket text ("each turn row records the location it ended at") reads as carry-forward; old turns and offline turns have none either way.
2. **Key name and shape on the turn row** (e.g. `location_id` vs `current_location_id`); a device-side payload key avoids the frozen `Turn` schema, as `opening` did.
3. **Journal location: new `JournalEntry` field or read from the turn row?** `JournalEntry` is parity-locked to `fixtures/engine/schemas.json` and forbids extra fields; `JournalService` already reads the turn rows, so it could take the place from there. Which is wanted?
4. **Schema/bundle bump.** Precedent (#325 `opening`) added a turn key with no db schema bump, bundle format bump or fixture. Is that acceptable here, given `onDowngrade` refuses only newer *schema* versions, so an older build opening a v6 database written by this build would not know the key?
5. **`move` semantics:** separate `{"type":"move","updates":{"name":...}}` type, or a field on `location`? Must a move to a place created in the same turn see that turn's created places (requires applying moves after `applyLocationProposals` against `LocationChanges.map`)? Should a move to a `director`-visibility place reveal it, be rejected, or move silently? More than one move in a turn: last wins or reject?
6. **`visited` on non-play places is not rolled back** by restore (ADR-011:89-90). Accept for #347?
7. **Header with no outline.** `currentScene` returns null with no approved outline, hiding the header. Should the place show without an outline, and should it live in `CurrentScene` or a separate value? Should the header wait for the #339 `OpenBook` play screen (roadmap says #347 follows #339, which has not landed)?
8. **Hidden current place.** If the current place is director-visible, what does the header/journal show to the player?
9. **Prompt focus.** Replace `latestChangedPlaceId` with the current place (ADR-011:100-101 says so); also tell the model the current place in the scene context?
10. **Logging:** add counts (e.g. `moved`, `move_proposals_rejected`) to `turn_stream`, and add the #346 location fields to `docs/operations/observability.md`, which currently omits them?
