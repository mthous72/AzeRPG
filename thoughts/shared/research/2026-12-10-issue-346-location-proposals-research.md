---
date: 2026-12-10T10:56:15-05:00
researcher: mhouston-motzengineering
git_commit: 00e4f52f3f191c5ea329e67a6a18976266662f10
branch: feat/issue-346-location-proposals
repository: AzeRPG
topic: "Issue #346: turns propose new and updated locations (direct mode)"
tags: [research, codebase, engine, locations, map-layout, campaign-facts, device-turn-engine, prompt, continuity-warnings]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: Issue #346 — turns propose new and updated locations

**Date**: 2026-12-10T10:56:15-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 00e4f52 (branch base is #345 / PR #376, not yet on main)
**Branch**: feat/issue-346-location-proposals
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

Map the existing path that #346 will follow: how direct-mode turns ask the model for campaign
fact proposals, list known facts, apply proposals, save rows in the turn's transaction, record
applied proposal IDs, and tell the player. Also: how protected (engine) instructions are
assembled, how continuity warnings are raised, how offline mode differs, which tests cover fact
proposals with recorded model replies, where `layOutMap` would run, and what `building_type`
means for a proposal. Record the owner's alias-clash decision and what "the current place" can
mean before #347.

## Summary

Campaign facts (`client/lib/engine/src/campaign_facts.dart`) are the full template. The path is:

1. `DeviceTurnEngine.prompt` calls `loadCampaignContext(campaignFacts: true, knownFacts: knownFactsText(...))`
   (`device_turn_engine.dart:152-191`). `loadCampaignContext` appends `campaignFactsContract` to the
   **engine** protected layer and `knownFacts` to the **end of the scene context** (`context.dart:287-307`).
2. The model replies `{"narration", "proposals": [...]}`; `buildTurn` validates each proposal into a
   `TurnProposal` with its own ID (`turn_resolution.dart:31-52`, `models.dart:1131-1167`). Unknown
   `type`s are kept untouched.
3. `DeviceTurnEngine.save` runs `applyTurn` (NPC proposals only), then one helper per proposal family:
   `_advance` (beats), `_facts` (`applyFactProposals`), `_mechanics`, `continuityWarnings`
   (`device_turn_engine.dart:331-364`).
4. It builds one `engineRows` list (`:381-398`, facts at `:397` via `EngineStateStore.campaignFactRow`),
   merges every family's applied IDs into `applied_update_ids` (`:375-380`), and calls
   `LocalTurnStore.saveTurn`, which writes engine rows + turn + snapshot + recap in **one**
   `applyChanges` transaction (`local_turn_store.dart:79-122`). The snapshot is computed with the
   pending rows (`snapshotState(pending: engineRows)`), and already keeps `play`-source location rows
   (`engine_state_store.dart:198-231`).
5. Player-facing text: `SavedTurn.summaries` (`device_turn_engine.dart:990-1000`) → the direct provider
   yields each as `TurnEvent.stateOutcome` (`direct_turn_provider.dart:223-225`). Facts the player may
   not know are excluded by `FactChanges.summaries` (`campaign_facts.dart:179-183`).
6. Diagnostics: counts only, on `TurnTrace` (`turn_provider.dart:102-153`), logged as the
   `turn_stream` event (`turn_stream_client.dart:154-183`). Rejection reasons never hold model text.

Locations already have the model, name normalising, whole-map checks (`LocationMap`), storage
(`EngineStateStore.saveLocation`/`locations`/`locationRow`) and a deterministic layout (`layOutMap`).
Nothing on this branch reads `Location` in the turn path yet: no location contract, no prompt text,
no proposal handler, no trace counters, no "current place".

## Detailed Findings

### 1. The fact proposal engine (template for `applyLocationProposals`)

`client/lib/engine/src/campaign_facts.dart`
- Proposal type constants and the set `factProposalTypes` (`:16-30`); `maxFactsPerTurn = 5` (`:33`),
  `maxFactsInPrompt = 8` (`:36`), prompt text cut to 300 chars (`:42`), summaries to 120 (`:39`).
- `campaignFactsContract` (`:54-62`): JSON shape of each proposal, "Use `player` visibility only for
  what the player character saw or was told", "Propose at most N a turn, and do not repeat a known fact".
- `RejectedFactProposal(proposal, problem)` — `problem` is "for logs: it never holds the model's own
  text" (`:152-159`).
- `FactChanges { recorded, appliedIds, rejected }` + `summaries(names)` (`:162-184`).
- `applyFactProposals(turn, characters:, existing:, env:)` (`:199-234`): loops `turn.proposedUpdates`,
  skips other types, rejects past the per-turn limit (`'more than $maxFactsPerTurn in a turn'`), keeps a
  running `known` list so later proposals in the same turn see earlier ones, catches its private
  `_Rejection` and `EngineValueError` ("not a valid change"). **Never throws** so the turn still saves.
- `_fact` (`:242-339`): rejects unknown payload fields (`allowed` set per type), resolves character
  references by ID or case-insensitive stripped name, defaults visibility to director by omission,
  stamps `source_turn_id: turn.id`, de-duplicates by normalised text (`_same`, `:343-344`), and
  **updates in place** for relationships by reusing the earlier record's `id` (`:309-323`).
- `knownFactsText(facts, names)` (`:392-419`): player-visible only, latest N per kind sorted by
  `changedAt` then id, sections titled `Known memories:` / `Known relationships:` / `Known world facts:`,
  `''` when none.

### 2. Prompt assembly (`client/lib/engine/src/context.dart`)

- `engineInstructions` = director line + `structuredOutputContract` (`:28-30`; contract at
  `turn_output.dart:25-33`, which still describes only `npc_state` proposals).
- `ContextAssembler.assemble` layer order (`:134-143`): engine (protected) → sx5 (protected) →
  campaign → character → scene → rules (protected) → safety (protected).
- `ContextAssembly.protectedText` / `contextText` (`:82-86`); `LoadedCampaignContext.turnPrompt`
  (`:192-202`) sends `protectedText` as the single `system` message and `contextText` as a `user`
  message (ADR-006 role separation).
- `loadCampaignContext` (`:260-315`):
  - Scene context (`:287-293`): `Scene:` / `Beat:` lines → `cast` → `storyDetails` → `knownFacts`.
    Issue #346's "places the player knows go after the known facts" means a new parameter appended
    after `knownFacts` here.
  - Engine layer (`:295-307`): `engineInstructions`, beat contracts, relationship contracts,
    `mechanics`, `campaignFactsContract`, then the continuity contract. Each optional part is gated by
    a parameter that defaults off.
  - Defaults matter: `campaign_facts_test.dart:406-430` ("is the backend prompt unless the device asks
    for facts") and the parity fixtures assume all device-only parts are off by default.
- **Precedent for campaign data inside the protected engine layer:** `mechanicsInstructions`
  (`turn_mechanics.dart:76-92`) puts character names and hit points in the engine layer;
  `relationshipScoreContract(npc.name, user.name)` likewise. Today **no director-only fact text** is
  in any prompt: `knownFactsText` filters on `playerVisible`, and `_characterLayer` lists only
  `Visibility.player` items (`context.dart:148-176`). Hidden places would be the first director-only
  campaign content in the prompt; the issue places it in the engine (protected/system) layer.

### 3. The direct-mode caller (`client/lib/services/turns/device_turn_engine.dart`)

- `prompt(...)` (`:132-220`): reads outline position, play style, characters, cast; passes
  `campaignFacts: true`, `knownFacts: knownFactsText(await _store.engineState.campaignFacts(...), names)`
  (`:171-184`), `continuity: true`. A location equivalent would read
  `_store.engineState.locations(campaign.id)` here.
- `save(...)` (`:319-451`):
  - `applyTurn` (`:333-346`) applies only `npc_state` proposals (`turn_resolution.dart:62-92`);
    other types pass through in `turn.proposedUpdates`.
  - `_facts(campaign, turn)` (`:453-487`): returns empty when the turn has no fact proposal; loads
    characters + cast; any read error → empty changes (turn still saves); calls `applyFactProposals`
    with `existing: campaignFacts(...)`.
  - `continuityWarnings(turn, player:, mechanics:)` (`:363-364`) — currently fed only player
    state and mechanics results.
  - `outcomes` (`:370-374`): rule-check outcomes + each warning's `outcome()` JSON.
  - `appliedIds` (`:375-380`): `npcIds`, beat, mechanics, `facts.appliedIds`, stored as
    `applied_update_ids` on the turn (`:403`) and given to the journal row (`:392-396`).
  - `engineRows` (`:381-398`): fact rows at `:397`. A location row would be
    `EngineStateStore.locationRow(campaign.id, location)` (`engine_state_store.dart:59-60`).
  - JSON-encodability check over `engineTurn` + every row payload (`:412-419`) → `model_invalid_update`.
  - `_store.saveTurn(... engineRows, engineTurn)` (`:420-428`).
  - Trace counters set after save (`:429-437`): `factsRecorded`, `factProposalsRejected`, etc.
  - `SavedTurn(... factSummaries: facts.summaries(names))` (`:438-450`).
- `SavedTurn.summaries` order (`:990-1000`): NPC state / relationship changes → mechanical changes →
  beat summary → fact summaries.
- The `save` doc comment (`:291-318`) describes each family's "left out, turn still saved" rule.

### 4. Transaction and snapshot (`local_turn_store.dart`, `engine_state_store.dart`)

- `LocalTurnStore.saveTurn` (`local_turn_store.dart:79-122`): computes `snapshotState(campaignId,
  pending: engineRows)` then one `_database.applyChanges(LocalChanges(rows: [...engineRows, turn,
  snapshot, recap]))`. Failure saves nothing (tested by "changes nothing when the turn cannot be saved",
  `campaign_facts_turns_test.dart:188-201`).
- `EngineStateStore.snapshotState` (`engine_state_store.dart:198-231`) merges pending rows by ID and
  keeps `locations` rows where `LocationRows.rollsBack(row)` (source `play`,
  `local_database_api.dart:124-125`). So location rows written by a turn with source `play` are kept
  in that turn's snapshot with no further change.
- `EngineStateStore.locations(campaignId)` (`:183-193`): unreadable rows dropped; sorted by
  `created_at` then ID (the order the layout places them); not checked against each other.
- Restore: deletes `play` locations, re-inserts snapshot rows, and repairs dangling parent/links via
  `LocationRows.repairedAfterRestore` / `withoutMissingReferences` (`local_database_io.dart:303-324`,
  `locations.dart:445-462`).

### 5. Location model pieces relevant to a proposal (`client/lib/engine/src/locations.dart`)

- Fields (`:183-228`): `id`, `name` (1-200), `aliases`, `kind` (default `other`), `building_type`
  (nullable), `description` (≤2000), `director_notes`, `parent_id`, `visibility` (default
  `director`), `discovery` (default `heard_of`), `position` (null until laid out), `links`, `source`
  (**required**), `source_turn_id`, `created_at`, `updated_at`.
- Self-checks in `after` (`:211-227`): building type only for `kind == building`; not own parent; no
  self-link; one link per target.
- `copyWith` (`:231-232`) is not validated.
- `LocationLink { to (UUID), direction?, distance? }` (`:149-169`); direction is from the holder to `to`.
  `CompassDirection.opposite` (`:91-98`).
- `locationKey(name)` (`:303-307`): trim, lowercase, collapse spaces, drop a leading the/a/an.
- `locationProblems` (`:381-437`) and `LocationMap(...)` (`:495-500`, throws `LocationMapError`
  listing every `LocationProblem`). Codes include `name_taken` (`:317`), raised when any name/alias
  key of one place equals one of another. `LocationProblem.message` names no place (`:337-351`).
- `LocationMap.find(name)` (`:522`) looks up by name **or alias** after `locationKey` — this is the
  matching that makes "the tavern" find "The Rusty Anchor" when that alias exists.
- `LocationMap.routesOf(id)` / `routeBetween(from, to)` (`:543-577`): links read from both sides with
  direction reversed for links held by the other place — the lookup a contradiction check needs
  ("already south of X").
- `childrenOf`, `ancestorsOf`, `parentOf` (`:525-538`) for neighbour/containment listing.
- `Location.playerVisible` (`:262`) is `visibility == player` only (no "private" status, unlike
  world facts).

**`building_type` in the proposal format:** one of `castle`, `manor`, `house`, `inn`, `tavern`
(`BuildingType`, `:32-39`); it picks the map marker (ADR-011 decision 8). The schema refuses a
building type on any kind other than `building` ("only a building has a building type"), so a
proposal giving `building_type` with another kind fails `Location.validate` (→ `EngineValueError`, the
"not a valid change" path in the facts pattern). It is optional and nullable even for a building.

### 6. Layout (`client/lib/engine/src/map_layout.dart`)

- `layOutMap(LocationMap map) → MapLayout { map, placed }` (`:112-310`); only places with
  `position == null` are placed; existing positions never move; deterministic, no randomness.
- `placed` = "the ones to save" (`:63-65`): copies with `position` set.
- `docs/architecture/data-model.md:137-141`: "A change that adds a place or a link (a turn, #346; ...)
  runs the layout before it saves, in the same transaction."
- **Where it would run in a turn:** after the turn's location proposals are applied and the combined
  `LocationMap` built (so it is checked), and before `engineRows` is assembled in
  `DeviceTurnEngine.save` (`device_turn_engine.dart:381-398`). The rows written for locations would be
  the union of the proposal-changed places and `layout.placed` (a newly created place is in both; a
  place whose position was set gets its updated copy). A place updated by a turn keeps its position,
  so only new places are laid out. Because `locations()` sorts by `created_at`, and `layOutMap` uses
  the map's order, the order in which new places are appended affects positions.

### 7. Continuity warnings (`client/lib/engine/src/continuity_warnings.dart`)

- `ContinuityWarning(message, source:)` with `WarningSource.engine` / `.model` (`:33-39`, `:59-87`);
  `.outcome()` builds a non-authoritative `TurnOutcome` of kind `continuity_warning` (`:69-74`).
- `continuityWarnings(turn, {player, mechanics})` (`:112-160`) builds engine warnings from inputs
  (0 HP acted; removed condition the character lacked, `:119-134`) then reads model
  `continuity_warning` proposals (limit 3, ≤300 chars, deduped).
- Engine warnings quote names the engine already knows (character names). The contract tells the model
  "The player reads the problem, so never put director-only information in it" (`:46`).
- Saved in turn `outcomes` (`device_turn_engine.dart:373`) and read back for display by
  `savedWarnings(outcomes)` (`:164-175`). A link contradiction warning would be an extra engine-source
  warning added here (new parameter or merged list); `trace.continuityWarnings` counts them.
- No existing warning concerns a hidden thing; a warning naming a director-only place would be shown
  to the player (see Open Questions).

### 8. Offline mode

- `OfflineTurnProvider.stream` (`offline_turn_provider.dart:40-103`) uses the same
  `DeviceTurnEngine.save`, but its `raw` is plain narration (or `{"narration", "proposals": []}` for
  openings), so no proposals exist and no fact/location handler does anything. It never calls
  `engine.prompt`. Location proposals therefore need no offline branch; the `save` changes are shared.
- Direct mode's card-greeting opening also saves with `proposals: []`
  (`direct_turn_provider.dart:83-93`).

### 9. "Current place" before #347

- Nothing stores a current place. `Scene.location_id` exists (`models.dart:753`, getter `:776`) but
  ADR-011 says it is not yet checked against locations (#352), and outlines generally do not set it.
- Candidate meanings available from stored data alone:
  - the place the most recent turn touched: the latest `source_turn_id` match, or more generally the
    location with the latest `updated_at` (a turn's created/updated places carry `updated_at` =
    `env.now()`), with its neighbours from `routesOf`, `parentOf` and `childrenOf`;
  - "the most recent few" = places sorted by `updated_at` (desc), capped.
- Proposal IDs are stored on the turn (`proposed_updates`, `applied_update_ids`), so the last turn's
  applied location proposals could also be recovered from the last turn row, as
  `_relationshipStatus` does for relationships (`device_turn_engine.dart:712-723`).

### 10. Tests and recorded model replies

- `client/test/campaign_facts_turns_test.dart`: end-to-end direct turns with a `MemoryDatabase`, a
  `DirectTurnProvider` whose `MockClient.streaming` returns successive canned replies via
  `sseResponse([openRouterDelta(reply), openRouterDone])` (`:108-126`); `reply(narration, proposals)`
  (`:86-87`); `play()` collects `TurnStateOutcome` summaries (`:128-137`); `message(i)` reads the last
  request's messages (`:142-143`). Covers: recorded with the turn + summaries + trace counts +
  snapshot (`:148-174`); director-only never told (`:176-186`); failed save changes nothing
  (`:188-201`); rejections leave the turn saved (`:204-246`); prompt contains the contract and lists
  only player-visible facts, and no message contains the secret (`:249-275`); restore (`:278`).
- `client/test/engine/campaign_facts_test.dart`: pure engine tests; helpers `remember/relate/establish`
  and `turn(proposals)` → `Turn.validate` (`:25-47`), `TestEnv` from `engine/support.dart`
  (fixed IDs/time). Includes "never puts the model text in the reason it was refused" (`:245`) and the
  default-prompt-is-backend test (`:406-430`).
- Location tests: `client/test/engine/locations_test.dart` (helpers `id(n)`, `place(...)`, `link(...)`,
  `codes(...)`; "imports no Flutter" check `:474`), `client/test/engine/map_layout_test.dart`
  (`layOut` helper `:31`), `client/test/engine_state_store_test.dart` (`place(n, ...)`, `placeRow`,
  `:64-84`, location store tests `:485-534`).
- "Recorded model replies" in this codebase are inline canned JSON strings in tests (the `reply`
  helper), not fixture files; parity fixtures under `fixtures/engine` are backend-written and do not
  apply to device-only features (ADR-009).

## Code References

- `client/lib/engine/src/campaign_facts.dart:54-62` — `campaignFactsContract`
- `client/lib/engine/src/campaign_facts.dart:199-234` — `applyFactProposals`
- `client/lib/engine/src/campaign_facts.dart:392-419` — `knownFactsText`
- `client/lib/engine/src/context.dart:260-315` — `loadCampaignContext` (scene context `:287-293`, engine layer `:295-307`)
- `client/lib/engine/src/turn_output.dart:25-33` — `structuredOutputContract`
- `client/lib/engine/src/turn_resolution.dart:62-92,107-138` — `applyNpcProposals`, `applyTurn`
- `client/lib/engine/src/models.dart:1131-1167` — `TurnProposal` (`updates` → `payload`, own `id`)
- `client/lib/engine/src/locations.dart:183-228,303-307,381-437,493-578` — `Location`, `locationKey`, `locationProblems`, `LocationMap`
- `client/lib/engine/src/map_layout.dart:112-310` — `layOutMap`
- `client/lib/engine/src/continuity_warnings.dart:112-160` — `continuityWarnings`
- `client/lib/services/turns/device_turn_engine.dart:132-220` — `prompt`
- `client/lib/services/turns/device_turn_engine.dart:319-451` — `save`
- `client/lib/services/turns/device_turn_engine.dart:453-487` — `_facts`
- `client/lib/services/turns/device_turn_engine.dart:952-1001` — `SavedTurn`
- `client/lib/services/turns/direct_turn_provider.dart:210-225` — save then yield summaries
- `client/lib/services/turns/offline_turn_provider.dart:57-95` — offline saves with no proposals
- `client/lib/services/turns/local_turn_store.dart:79-122` — one-transaction `saveTurn`
- `client/lib/services/engine_state_store.dart:59-60,174-193,198-231` — location rows, read, snapshot
- `client/lib/services/local_database_api.dart:95-145` — `LocationRows`
- `client/lib/services/turns/turn_provider.dart:102-153` — `TurnTrace`
- `client/lib/services/turn_stream_client.dart:154-183` — `turn_stream` diagnostic event
- `docs/decisions/ADR-011-locations-and-map.md:66-67` — alias-clash note left open for #346
- `docs/architecture/data-model.md:59-63,137-141` — applied IDs; layout in the same transaction

## Architecture Documentation

- **Proposal families are independent passes over `turn.proposedUpdates`**, each filtering by `type`,
  each returning `{changed records, appliedIds, rejected(problem)}`; `DeviceTurnEngine.save` merges them.
  Only `npc_state` failures abort the turn (`model_invalid_update`); every newer family drops bad
  proposals and saves the turn.
- **Device-only prompt parts are opt-in parameters** of `loadCampaignContext`, defaulting off so the
  default prompt stays equal to the backend parity fixtures.
- **Player-facing text never carries director-only content**: summaries filter by visibility; problem
  strings in logs/rejections never quote model text; `LocationProblem.message` names no place.
- **Engine state rows are built as `LocalRow`s by `EngineStateStore` static helpers** and written with
  the turn by `LocalTurnStore.saveTurn`; snapshots see pending rows.
- **Pure engine (ADR-009)**: `client/lib/engine/` has no Flutter imports, and tests assert it.

## Historical Context (from thoughts/)

- `thoughts/shared/` contains only issue #334's research and plan; nothing on locations.
- Decisions live in `docs/decisions/ADR-011-locations-and-map.md` (decisions 1-9; consequence at
  `:66-67` leaves the alias-clash choice to #346).
- **Owner decision recorded on #346 (2026-12-10):** an alias another place already has is **dropped,
  not the proposal**; the place keeps its other details, the clashing alias is left out, and the drop
  is logged without quoting model text. A clashing **name** still means the proposal is matched to the
  existing place or rejected. To be recorded in ADR-011 when built.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md` (unrelated area,
  same format).

## Open Questions

1. **Current place before #347.** Nothing stores one. Options: the place the latest turn created or
   updated (latest `updated_at` / `source_turn_id`, or the last turn row's applied location proposal
   IDs), or `Scene.location_id` when set. Which should "current place and its neighbours" use until
   #347, and what is listed when the campaign has places but no turn has touched one?
2. **Prompt limits.** The fixed cap for listed places (facts use 8 per kind, 300 chars) and the
   per-turn proposal cap (facts use 5) are not set. Does the cap apply separately to player-known and
   hidden lists?
3. **Proposal fields.** The issue lists name, kind, description, parent, visibility, links. Are
   `aliases`, `building_type`, `discovery` (visited / heard_of) and `director_notes` proposable? Are
   parents and link targets named by place name only (resolved with `LocationMap.find`), and may they
   refer to a place created earlier in the same proposal list?
4. **Updating places not from play.** A turn may update or reveal a place whose `source` is `card`,
   `lorebook`, `player` or `story`. The row keeps that source, so a snapshot restore does not roll the
   change back. Is that intended, and may a turn change such a place's description, or only reveal it
   and add links?
5. **Contradiction scope.** Is only an opposite direction a contradiction, or any differing direction
   (north vs north-east) and any differing distance? Is the whole proposal rejected or only the link?
   The warning message may need to name places; a warning about a hidden place would show director-only
   information to the player.
6. **Protected layer with imported text.** Hidden place names and descriptions (including #356 imports
   from cards/lorebooks, which are user-authored) would go into the `system` message. ADR-006 says
   user-authored text never shares a message with protected layers, though `mechanicsInstructions`
   already includes character names there. Should hidden place text be cut/labelled, and should
   ADR-006 note the exception?
7. **Reveal wording.** How the engine tells the player a place was revealed or added (summary lines
   like facts' "New fact: ..."), and whether a reveal counts as a "new place" in the summary.
8. **Visibility downgrade.** May a proposal change a `player` place back to `director`? The issue only
   describes hidden → player.
