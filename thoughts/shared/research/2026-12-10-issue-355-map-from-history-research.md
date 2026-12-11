---
date: 2026-12-10T18:14:42-05:00
researcher: mhouston-motzengineering
git_commit: 9b6231e065c4e3d24c61af4621376ed414279920
branch: feat/issue-355-map-from-history
repository: AzeRPG
topic: "Issue #355: build a map for an existing campaign (Build map from the story so far)"
tags: [research, codebase, locations, places, openrouter, journal, recap, restore]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #355, build a map for an existing campaign

**Date**: 2026-12-10T18:14:42-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 9b6231e
**Branch**: feat/issue-355-map-from-history
**Repository**: AzeRPG

## Research Question

Ticket #355 asks for a **Build map from the story so far** action on the Places list, in direct mode only. It works in five steps:

1. One model request reads the campaign's journal and recap. It proposes places, with links where the story gives them.
2. The player reviews the proposed places and chooses which to keep.
3. The kept places pass the engine's checks and are matched against existing places, so a second run does not duplicate them.
4. Journal entries are linked to their place where the request can tell.
5. The kept places are saved with `source: story`, and a restore never removes them.

**Done when:** a campaign with 50 turns and no places gets a map of its story's places that the player can review.

This document describes the code that exists today and could support that work. Paths are relative to `client/lib/` unless they start with `client/test/` or `docs/`.

## Summary

- **`story` exists but nothing uses it yet.** `LocationSource.story` is declared (`engine/src/locations.dart:63`) and documented (ADR-011 decision 6; `docs/architecture/data-model.md:85-93`). No code in `lib/` writes it or checks for it. The data-model doc already says a place kept from "Build map from the story so far" is never deleted by a restore.
- **A restore already keeps `story` places.** Only `play` places are snapshotted and rolled back:
  - `rollsBackWithSnapshots` (`locations.dart:283`) and `LocationRows.rollsBack` (`services/local_database_api.dart:131`) decide this.
  - The SQL delete is at `local_database_io.dart:408-411`, with the same behavior in `client/test/support/memory_database.dart:83`.
  - `repairedAfterRestore` then strips parents and links that point at removed places.
  - `client/test/engine_state_store_test.dart:520-557` covers non-play places surviving a restore.
- **No existing engine function takes a batch of model-proposed places and saves them as `story`.**
  - `applyLocationProposals` (`location_proposals.dart:207`) is bound to a `Turn`. It hard-codes `source: play` and `source_turn_id`, and caps each turn at 3 proposals.
  - `addLocation` (`location_edits.dart:124`) creates one `player` place with at most one route.
  - Parts that can be reused: name and alias matching (`LocationMap.find`), the name-resolution, alias-conflict and direction-contradiction rules inside `applyLocationProposals`, the `locationProblems` and `LocationMap` checks, and `layOutMap`.
- **The model request has a template to copy.** `OutlineService` (`services/outlines/outline_service.dart`, `engine/src/outline_reply.dart`, `client/test/outline_service_test.dart`) is the only one-off request that does all of these:
  - It splits the prompt into a system message and a user message (ADR-006).
  - It applies the campaign's model settings.
  - It returns a typed reply error with fixed text that never quotes the reply.
  - It saves nothing when the request fails.
  - It checks `ProviderMode` and guards with `directNotConfigured`.
- **The journal input is small.** A journal entry has a title of at most 200 characters and a summary of at most 2000 (the stripped narration). For 50 turns that is at most 110k characters, about 27.5k tokens. A typical campaign is about 16k tokens.
  - The recap is a deterministic string of about 300 characters (`services/local_recap.dart`). It is not a model summary.
  - Turns carry `location_id` and the journal reads it. Journal entries do not carry it.
  - No method sets `location_id` on an arbitrary turn.

## Detailed Findings

### 1. Places data and checks (engine)

- `Location` is at `engine/src/locations.dart:177`.
  - `source` is required and has no default (:206).
  - `visibility` defaults to `director` and `discovery` to `heard_of`.
  - `links` defaults to `[]` and `position` to null.
- `LocationSource` (:49) has the values play, card, lorebook, player and story.
- Helpers in the same file:
  - `locationKey(String)` (:303)
  - `locationProblems(Iterable<Location>)` (:381). Each problem has a code and IDs only and names no place, so it is safe to show for places that came from a model (ADR-011 decision 5).
  - `LocationMap(...)` (:495), which throws `LocationMapError`
  - `map.find(name)`, which matches a name or an alias
  - `routeBetween`
  - `withoutMissingReferences` (:445)
- `applyLocationProposals(Turn turn, {existing, env})` is at `engine/src/location_proposals.dart:207`. It does the following:
  - It reads `turn.proposedUpdates`.
  - It matches each proposal by `map.find(name)`. A match updates the place; anything else creates one with `source: play` and `source_turn_id` (:380).
  - It resolves `parent` and link `to` by name. It drops unknown names, aliases that another place owns, and links more than one compass step from the map.
  - It checks a `LocationMap` again after each proposal.
  - It caps each turn at `maxLocationsPerTurn = 3` (:22).
  - It ends by running `layOutMap` (:293).
- Prompt pieces in the same file:
  - `locationContract` (:54-66) describes the reply shape: `{"type":"location","updates":{name,aliases,kind,building_type,description,parent,links:[{to,direction,distance}],visibility,discovery},"reason"}`.
  - `knownPlacesText` (:644) and `hiddenPlacesText` (:661) list places for a prompt; hidden ones go under `hiddenPlacesHeading` (:69-73).
  - Field limits are `_placeNameLength = 100` and `_placeTextLength = 200`.
- ADR-011 decision 10 sets the rules for updating a place that is not from play. Such a place keeps its own kind and description; it can still gain aliases and links, be revealed and be marked visited. No proposal renames a place.
- `engine/src/location_edits.dart` holds the hand edits. Each returns a `LocationEdit`.
  - `addLocation(places, PlaceFields, {route})` (:124) creates a place that is `player`, player-visible and `heard_of`.
  - The private `_finish` (:554) refuses an edit only for problems the places did not already have, then runs `layOutMap`.
- `layOutMap(LocationMap)` (`engine/src/map_layout.dart:112`) is deterministic. It gives a position only to places that have none, and returns `MapLayout{map, placed}` (ADR-011 decision 9).

### 2. Storage, saving and restore

- `PlaceEditor` (`services/places/place_editor.dart`):
  - Its public methods are `add`, `edit`, `connect`, `disconnect`, `merge` and `remove`. Each goes through the private `_save(campaignId, LocationEdit Function(places))` (:88).
  - `_save` writes one `LocalChanges` through `LocalDatabaseApi.applyChanges`. That covers deleted rows, saved places, turn rows, outline rows and snapshot rows (taking touched places out of snapshots).
  - It has no batch method and no source parameter.
  - `_turnRows` (:141-158) only re-points or clears turns whose `location_id` is a key in `edit.turnPlaces`. It cannot give a `location_id` to a turn that has none.
- `LocalDatabaseApi.applyChanges(LocalChanges)` (`local_database_api.dart:31,38`; `local_database_io.dart:440-461`) is the atomic, batch-capable writer.
  - It takes `LocalRow(table, id, payload)` values that replace existing rows.
  - `LocationRows.of(campaignId, place)` builds a place row.
  - Turn rows are re-put with the whole payload. `placeKey = 'location_id'` is in `services/turns/current_place.dart:5`.
- Snapshots keep only `play` places (`services/engine_state_store.dart:227`).
- `restoreCampaignTo` (`local_database_io.dart:372-437`) does the following:
  - It deletes turns and snapshots with a sequence above the target.
  - It deletes the recap and any journal entries whose turn is gone.
  - It restores the engine state and the `play` places from the snapshot.
  - A turn row's `location_id` is restored only by deleting later turns. A rewrite of a surviving turn row is not undone by a restore.
- `EngineStateStore.locations(campaignId)` loads a campaign's places.
- `client/test/support/memory_database.dart` mirrors the database. `failNextChanges` (:13) makes the next write fail, for testing.

### 3. Journal, turns and recap (the request's input)

- A journal entry is a row in its own `journal_entries` table, one per turn (`local_database_api.dart:79`; `local_database_io.dart:108-115`).
  - The payload is `JournalEntry` (`engine/src/models.dart:1189-1218`): `id`, `campaign_id`, `turn_id`, `title` (max 200), `summary` (max 2000), `event_type`, `act_id`/`scene_id`/`beat_id`, `created_at`.
  - `turnJournalEntry` (`engine/src/journal.dart:48`) builds it. The title is `"Turn: <player_input>"` and the summary is the stripped narration.
  - It is written in the turn's own transaction (`services/turns/device_turn_engine.dart:433, 666-686`).
- A journal entry has no `location_id`.
  - `JournalService.load` (`services/journal/journal_service.dart:115-145`) joins each entry to its turn by `turn_id` and reads `turn['location_id']` (:158). This sets `placeId` (:172).
  - It sets `placeName` only when the place is `playerVisible`.
  - Turns with no journal entry (from before v4) are built from the turn row (:162-163, :200-213).
  - "Linking journal entries to their place" therefore means writing `location_id` on the turn rows.
  - Turns first get `location_id` at `device_turn_engine.dart:454`. ADR-011 decision 11 says a turn with no move copies the place of the turn before it.
- The recap is one row per campaign in the `recaps` table, whose `id` is the campaign id (`local_database_io.dart:117-119`).
  - Its payload is `{campaign_id, summary, through_sequence}`, rewritten every turn (`services/local_repositories.dart:132-136`).
  - `LocalRecap.build` (`services/local_recap.dart:23-65`) is deterministic and about 300 characters long. It names the turn count, the first action, up to 3 middle actions and the latest action.
  - `LocalTurnStore.loadRecap` (`services/turns/local_turn_store.dart:126`) rebuilds the recap when it is stale.
  - A separate summary, `ContinuityGenerator` (`engine/src/continuity.dart`, `recapTurnLimit = 50`), joins the per-turn summaries.
- Loaders:
  - `LocalDatabaseApi.listCampaignItems(table, campaignId)` (`local_database_io.dart:344-356`) returns rows ordered by sequence.
  - `EngineStateStore.journal(campaignId)` (`engine_state_store.dart:137-144`) returns the validated journal entries.
  - `JournalService.load` returns `JournalItem`s with `turnId`, `sequence`, `title`, `summary`, `placeName`, `placeId` and other fields.
- Budgets and truncation:
  - `TurnHistory` keeps `historyTurnLimit = 8` turns within `historyTokenBudget = 3000` tokens (`engine/src/turn_history.dart:18,21`). Its `_keepEnd` cut keeps the end of the text and adds a leading ellipsis (:82-87).
  - Tokens are estimated as characters divided by 4 (`engine/src/context.dart:22-28`).
  - `defaultMaxOutputTokens = 2048` (`models.dart:26`). A campaign's `max_output_tokens` may be 128 to 32768 (`models.dart:255`).
  - Turn narration has no length cap in the schema.
- Size of a 50-turn campaign, calculated from these constants, not measured:
  - Journal titles and summaries come to at most about 110k characters (about 27.5k tokens), and typically about 65k characters (about 16k tokens).

### 4. One-off model requests (template)

- **Mode.** `ProviderMode { offline, direct }` is in `services/provider_mode.dart:4-23`, set by `--dart-define=AZERPG_PROVIDER_MODE`.
  - The UI gates direct-mode actions in two ways:
    - A service is null in offline mode, and the UI shows the action only when the service exists. `characterGenerator` and `cardRepairer` work this way (`services/app_services.dart:158-167`; `screens/character_setup_page.dart:339-348`).
    - A service has a `mode` field. `OutlineService.mode` works this way (`outline_service.dart:419-430`; `outline_review_page.dart:62`).
  - `PlacesPage` today takes only `(campaignId, places)` and has no provider mode. Its `directorMode` switch (:46) controls hidden places and is not the provider mode.
- **Client.** `OpenRouterClient` is in `services/openrouter_client.dart`.
  - `generate({systemPrompt, userMessage})` (:141-174) makes one request and returns its text. It has no per-call model override.
  - `streamChat({messages, model, temperature, maxOutputTokens, onUsage})` (:208) takes per-call settings. It throws `provider_truncated` when the reply ends with `finish_reason == 'length'` (:279-284).
  - Nothing in `lib/` uses `response_format` or a JSON mode; JSON comes from the prompt text.
  - The timeout is 30 seconds (`services/network_timeouts.dart:4`).
  - There is no cancellation token.
  - Campaign model settings are applied through `effectiveModelSettings` (`engine/src/context.dart:209`; used at `outline_service.dart:431-438`).
- **Prompts.** ADR-006 (`docs/decisions/ADR-006-layered-system-prompt.md:45-58`) puts protected text in the system message and campaign data in the user message.
  - The outline request builds its system message with `outlineSystemPrompt(campaign, relationship:, contentLimits:)` (`outline_reply.dart:67-77`). That adds safety, content limits and the contract.
  - Its user message comes from `OutlineGenerator.buildPrompt` (`engine/src/outline.dart:35-51`).
  - `outlineOutputTokens` (`outline_reply.dart:81`) raises the output-token limit when the request needs more.
  - Card repair (`services/characters/card_repair.dart:63-115`) states an exact JSON shape with an "at most N" limit, and sends its data as `jsonEncode` in the user message.
  - Hidden places go only into protected instructions (ADR-011 decision 10, last bullet).
- **Parsing and errors.**
  - `stripCodeFence` (`engine/src/turn_output.dart:46`) removes a code fence around the reply.
  - `parseOutlineReply` (`outline_reply.dart:97-185`) is strict. It throws `OutlineReplyError` with code `outline_invalid_reply` and a fixed "Try again." message.
  - `parseCardRepair` (`card_repair.dart:125-162`) is lenient. It skips bad items, removes duplicates and caps the count.
  - `OpenRouterException` codes are mapped at `openrouter_client.dart:314-375`.
  - Each service has an exception with `{message, code}`: `OutlineException`, `PlacesException` (`places_service.dart:11`) and `JournalException`.
  - Pages show errors through `_describe` and `describeFailure` (`services/user_messages.dart:24`).
- **Logging.** `DiagnosticLogger.event(name, fields)` (`services/diagnostic_logger.dart:28-119`) redacts and caps every string. It must never log prompts or campaign text.
  - No one-off service logs today.
  - `docs/operations/observability.md:34-39` lists the turn's location counts: `places_created`, `places_updated`, `location_proposals_rejected`, `location_parts_dropped`, `location_contradictions`.
- **Tests.**
  - Model replies are written inline in the tests; there are no recorded fixture files.
  - Non-streaming requests use `MockClient` with a `{'choices':[{'message':{'content':reply}}]}` body (`client/test/card_repair_test.dart:188-217`).
  - Streaming requests use `MockClient.streaming` with `sseResponse` and `openRouterDelta` (`client/test/support/sse.dart:12-51`; `client/test/outline_service_test.dart:68-259`). Those tests also cover a bad reply that saves nothing, a retry, `provider_truncated`, a 401, and `directNotConfigured`.
  - Helpers: `FakeKeyStore` and `FakeOpenRouterClient` (`client/test/support/fakes.dart:81,124`), and `MemoryDatabase`.

### 5. Places UI

- `PlacesPage` (`screens/places_page.dart`) has app-bar actions at :119-131: `places-add` and reload.
  - `_add` (:90) shows how a dialog, a save and `PlaceEditException` fit together.
- The place dialogs are in `screens/widgets/place_edit_dialogs.dart`.
- The closest list-with-checkboxes pattern is `screens/widgets/randomize_settings_dialog.dart:115-140`. It uses `CheckboxListTile`, `ErrorText` and a typed result.
- Wiring:
  - `services/app_services.dart` builds `journalService` (:138), `placesService` (:141), `outlineService` (:106-110) and `openRouterClient` (:88-93).
  - `main.dart:157-221` passes the services to the pages.
- Tests: `client/test/places_page_test.dart`, `client/test/place_editing_page_test.dart`, `client/test/place_editor_test.dart`, `client/test/location_edits_test.dart`, `client/test/engine/location_proposals_test.dart` and `client/test/engine/locations_test.dart`.

## Code References

- `engine/src/locations.dart:49-63,177,206,283,303,381,445,495`: places, sources, checks and the restore rule
- `engine/src/location_proposals.dart:22,54-73,207,293,380,644,661`: proposal application and the prompt contract
- `engine/src/location_edits.dart:124,554`: `addLocation` and `_finish`
- `engine/src/map_layout.dart:112`: `layOutMap`
- `services/places/place_editor.dart:88,141-158`: transactional save and turn re-pointing
- `services/local_database_api.dart:31,38,131`; `services/local_database_io.dart:372-461`: `applyChanges` and `restoreCampaignTo`
- `services/journal/journal_service.dart:115-213`: how the journal reads `location_id`
- `services/local_recap.dart:23-65`; `services/turns/local_turn_store.dart:79-152`: the recap
- `services/outlines/outline_service.dart:11-41,419-464`; `engine/src/outline_reply.dart:19-185`: the template to copy
- `services/openrouter_client.dart:141-174,208,279-375`: the OpenRouter client
- `screens/places_page.dart:90,119-131`: where the action would go

## Architecture Documentation

- The engine is pure Dart (ADR-009). The services handle saving and the model.
- Model output is always checked by the engine before it is saved (ADR-003).
- Every multi-row change is one `applyChanges` transaction.
- In offline mode, model features are missing rather than shown as failing.
- Error messages are fixed text with stable codes and never quote the model's reply. Logs carry counts only.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-10-issue-346-location-proposals-plan.md:123` puts imports (#355 to #357) out of scope for #346.
- Related research: `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`, `...-issue-347-current-location-research.md`, `...-issue-349-places-pages-research.md`, `...-issue-350-map-view-research.md` and `...-issue-351-edit-places-research.md`.

## Related Research

See the list above, all in `thoughts/shared/research/`.

## Open Questions

1. **What counts as "the journal".** Is the input the journal entries (titles and summaries, at most about 27.5k tokens for 50 turns), or the full turn narration (no length cap)? Is the input capped or cut for long campaigns, and should the request run in chunks?
2. **The recap is not a model summary.** It is a deterministic string of about 300 characters. Should the request include it as is, use `ContinuityGenerator`'s summary, or leave it out?
3. **How to link journal entries.** Each place could come back with the turn numbers it appears in, or each turn with its place. Should a turn that already has a `location_id` be overwritten? Should places be filled forward to the following turns, as ADR-011 decision 11 does?
4. **Who owns the turn-row rewrites.** A restore does not undo a rewrite of a surviving turn row. Is that intended for `story` links?
5. **The engine function.** Should there be a new batch function (story places, links resolved by name, no 3-place cap), or should `applyLocationProposals` be generalized? What is the limit on places per request?
6. **Updating places that already exist.** When a proposal matches a place from another source by name or alias, may it only add aliases and links, as ADR-011 decision 10 allows? Should the review list show such matches as "already on the map"?
7. **Visibility of kept places.** Should they default to `director` and `heard_of` (ADR-011 decision 7), or to player-visible, since the player reviewed them? Should places the player saw in the story be `visited`?
8. **Getting the provider mode into PlacesPage.** By a nullable "map builder" service, or by a `mode` field?
9. **Which client call.** `generate()` has no per-campaign model settings; `streamChat` applies them. What output-token limit should the request use?
10. **Logging.** What event name and counts (proposed, kept, matched, refused)? Should `observability.md` get a new event row?
