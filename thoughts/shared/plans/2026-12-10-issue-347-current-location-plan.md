# Issue #347: Track Where the Story Is Right Now — Implementation Plan

## Overview

A turn can now say where the scene is. A new `move` proposal names a known place. The engine
checks the place, marks it visited and makes it the current place. Each turn row records the
place it ended at, so the current place is the latest turn's. The play screen shows it, each
journal entry shows it, and a snapshot restore puts the earlier place back with no extra step.

GitHub issue: mthous72/AzeRPG#347. Depends on #346 (merged).

## Current State Analysis

- Turns are one JSON payload per row. Extra keys need no schema change. `opening` (#325) set the
  precedent: no database bump, no bundle bump, no fixture
  (`client/lib/services/turns/campaign_opening.dart:19`,
  `client/lib/services/turns/device_turn_engine.dart:421-433`).
- `DeviceTurnEngine.save` applies location proposals through `_locations`
  (`device_turn_engine.dart:375`, `:499-515`) and saves the place rows in the turn's transaction
  (`:418-419`). `applyLocationProposals` returns `LocationChanges.map`, the places after the turn
  (`client/lib/engine/src/location_proposals.dart:168-170`, `:323`).
- No current place exists. The prompt orders its place lists by `latestChangedPlaceId`, with a
  comment "Until #347 stores where the player is" (`device_turn_engine.dart:153-157`,
  `location_proposals.dart:602-608`).
- Restore deletes turns with `sequence > N`, rolls back only `source: play` places, and repairs
  kept places (`client/lib/services/local_database_io.dart:267-331`). Turn-row keys roll back
  with their turns.
- The play screen's "scene header" is an inline `Text` keyed `current-scene`, shown only with an
  approved outline (`client/lib/screens/conversation_page.dart:346-356`). It is fed by
  `TurnProvider.loadScene` → `ConversationController.scene`
  (`client/lib/services/turns/turn_provider.dart:193`,
  `client/lib/services/conversation/conversation_controller.dart:180-199`).
- The play screen is still `Scaffold` + `AppBar`. The `OpenBook` play screen is #339, not landed.
- `JournalEntry` is parity-locked and forbids extra fields
  (`client/lib/engine/src/models.dart:1189-1218`, `client/test/engine/schema_parity_test.dart`).
  `JournalService.load` already reads the turn rows (`journal/journal_service.dart:125-133`).
- `TurnProvider` is an `abstract interface class` with five implementers: two real providers and
  three test fakes (`test/support/fakes.dart:195`, `test/client_diagnostics_test.dart:47`,
  `test/turn_providers_test.dart:25`).
- `turn_stream` logs five location counts from #346 (`client/lib/services/turn_stream_client.dart:174-179`).
  `docs/operations/observability.md` does not list them.

## Desired End State

- A direct turn whose reply holds `{"type": "move", "updates": {"name": "The Rusty Anchor"}}`
  makes that place current, marks it `visited`, and reveals it if hidden. The place may be one
  the same turn created.
- Every turn saved after this change carries `location_id` when the campaign has a current place.
  A turn with no move copies the previous turn's place. Offline turns copy it too.
- The play screen shows `Place: <name>` (key `current-place`) whenever a current place the player
  may know exists, with or without an outline.
- Each journal entry shows `Place: <name>` for the place its turn ended at.
- Restoring a snapshot shows the place that turn ended at.
- The prompt names the current place and orders its place lists around it.
- `turn_stream` logs `moved` and `move_proposals_rejected`.
- `pwsh tools/check.ps1` passes.

### Key Discoveries

- `applyLocationProposals` applies proposals against a running map, so a move run after it, on
  `LocationChanges.map`, can find a place the same turn created (`location_proposals.dart:262`, `:299-323`).
- A non-play place may be revealed and marked visited by any turn, and restore does not undo it
  (ADR-011 decision 10 and consequences, `docs/decisions/ADR-011-locations-and-map.md:65`, `:89-90`).
- `listCampaignItems('turns', …)` returns turns oldest first, so `existing.last` is the latest turn
  (`local_database_io.dart:239`).
- `loadCampaignContext` adds place text only when `locations: true` (`client/lib/engine/src/context.dart:305`, `:318-319`).
  Parity fixtures use the backend prompt, which has `locations: false`, so new place text there is safe.
- Bundles carry turn payloads as raw maps (`portable/campaign_porter.dart:150`, `:321-325`), so the
  new key survives export and import.

## What We're NOT Doing

- No map screen (#350) and no Places list (#349).
- No `OpenBook` play screen (#339). The place line goes into today's layout; #339 restyles it.
- No change to the `JournalEntry` or `Turn` engine models or their parity fixtures.
- No database schema bump, bundle format bump or new upgrade fixture.
- No backfill of a place for turns saved before this change.
- No undo of `visited` or a reveal on non-play places at restore (ADR-011 already accepts this).
- No move in offline mode: offline replies carry no proposals.
- No hand-set current place from the UI (#351 owns hand correction).
- No change to `Scene.location_id` (#352).

## Implementation Approach

Engine first, as with #346: a pure-Dart applier that takes the turn, the places after its
location proposals, and the place carried from the last turn, and returns what changed. The
device engine wires it into `save`, writes the turn key, and feeds the prompt. Then the read
side: providers, controller, play screen and journal. Docs last.

---

## Phase 1: Engine — the `move` proposal

### Overview

Add `client/lib/engine/src/move_proposals.dart`. Pure Dart, no Flutter import (ADR-009). No
parity fixture (ADR-009: new engine features live only here).

### Changes Required

#### 1. New file `client/lib/engine/src/move_proposals.dart`

```dart
/// The proposal type that says where the scene is now (#347).
const moveProposal = 'move';

/// Added to the engine's instructions after `locationContract`.
const moveContract =
    'When the scene moves to another place, add a proposal: '
    '{"type": "move", "updates": {"name": "<the place\'s name>"}, "reason": "<why>"}\n'
    'Name a known place, or one this turn proposes. Propose at most one move a turn: '
    'the place the turn ends at.';

/// What a turn's move proposals did.
class MoveChanges {
  const MoveChanges({
    this.placeId,
    this.previousId,
    this.place,
    this.appliedIds = const [],
    this.rejected = const [],
    this.map,
  });

  /// The current place after the turn, or null when there is none.
  final String? placeId;

  /// The current place before the turn, if it still exists.
  final String? previousId;

  /// The place as it is to be saved, when the move changed it (visited,
  /// revealed). Null when nothing about the place changed.
  final Location? place;

  final List<String> appliedIds;

  /// Reuses `RejectedLocationProposal`: same shape, problem never holds model text.
  final List<RejectedLocationProposal> rejected;

  /// The places after the move.
  final LocationMap? map;

  bool get moved => placeId != null && placeId != previousId;

  /// `Now at: <name>` when the turn moved to a place the player may know.
  List<String> get summaries => [
        if (moved && map?[placeId!] case final here? when here.playerVisible)
          'Now at: ${here.name}',
      ];
}

/// [turn]'s move proposals, checked against [map] (the places after the
/// turn's location proposals). [currentId] is the place the last turn
/// ended at; it is dropped when [map] no longer has it.
MoveChanges applyMoveProposals(
  Turn turn, {
  LocationMap? map,
  String? currentId,
  EngineEnv env = const EngineEnv(),
});
```

Rules for `applyMoveProposals`:

- Read only proposals with `type == moveProposal`. Ignore other types.
- `previousId` = `currentId` when `map?[currentId] != null`, else null.
- A proposal is rejected when its payload has any key other than `name` ("it has fields a move
  does not"), `name` is not a non-blank string ("it names no place"), or `map?.find(name)` is
  null ("no known place has that name").
- When several are valid, the last one wins. Earlier valid ones are rejected ("a later move
  replaced it"). Ordering matches "the place the turn ended at".
- With no valid move, return `placeId: previousId`, no `place`, and the rejections.
- With a valid move to place P: build P with `discovery: visited` and `visibility: player`. If that
  equals P apart from time, `place` is null. Otherwise set `updated_at: env.now()`,
  `Location.validate`, and rebuild `LocationMap` with P replaced. A move to the current place is
  applied, not rejected; it may still mark the place visited.
- Never throw for a bad proposal. Catch `EngineValueError` and `LocationMapError` per proposal and
  reject ("not a valid move").
- Use `locationKey`/`map.find` only; no new name rules.

#### 2. Export

**File**: `client/lib/engine/engine.dart` — add `export 'src/move_proposals.dart';`.

#### 3. Update the interim-focus comment

**File**: `client/lib/engine/src/location_proposals.dart:602-608` — reword `latestChangedPlaceId`
doc: "The place changed most recently. The prompt uses it only when the campaign has no current
place (#347)."

#### 4. Tests

**File**: `client/test/engine/move_proposals_test.dart` (new)

- A move to a known place sets `placeId`, marks visited, gives `Now at: <name>`.
- A move to a hidden place reveals it and marks it visited.
- A move to a place created by the same turn's location proposal (use `applyLocationProposals`
  then pass its `map`).
- Unknown name, blank name, extra field, non-string name: rejected, `placeId` stays `previousId`.
- Two valid moves: last wins, first rejected as replaced.
- Move to the current, already visited, visible place: applied, `place` null, `moved` false, no summary.
- `currentId` not in the map: `previousId` null.
- No move proposals: `placeId == previousId`, nothing applied.
- Rejection `problem` strings never contain the proposed name.

### Success Criteria

#### Automated Verification

- [x] `cd client && flutter test test/engine/move_proposals_test.dart` passes.
- [x] `cd client && flutter analyze` reports no issues.
- [x] No Flutter import under `client/lib/engine/` (existing engine purity test still passes).

#### Manual Verification

- [ ] None for this phase.

---

## Phase 2: Device engine — save the place on the turn, use it in the prompt

### Overview

Wire the applier into `DeviceTurnEngine.save`. Write `location_id` on every turn that has a
current place. Feed the prompt. Count it in the log.

### Changes Required

#### 1. Turn key and reader

**File**: `client/lib/services/turns/current_place.dart` (new)

```dart
/// The turn payload key that holds the ID of the place the turn ended at (#347).
const placeKey = 'location_id';

/// The place the latest of [turns] (oldest first) ended at, or null.
String? latestPlaceId(List<Map<String, dynamic>> turns) =>
    turns.isEmpty ? null : switch (turns.last[placeKey]) {
      final String id when id.isNotEmpty => id,
      _ => null,
    };
```

Only the latest turn counts. Every new turn carries the place forward, so an older turn's key is
never newer than the latest's.

#### 2. `DeviceTurnEngine.save`

**File**: `client/lib/services/turns/device_turn_engine.dart`

- After `final places = await _locations(campaign, turn);` add
  `final move = await _move(campaign, turn, existing, places);`.
- New private `_move`: map = `places.map` if not null, else `LocationMap(await _store.engineState.locations(campaign.id))`
  (null when empty). Call `applyMoveProposals(turn, map: map, currentId: latestPlaceId(existing), env: env)`.
  On `EngineValueError` / `TypeError` return `MoveChanges(placeId: null)` with every move proposal
  left unapplied. The turn is saved either way.
- `appliedIds` gets `...move.appliedIds`.
- Place rows: merge so the move's version wins:

```dart
final placeRows = {
  for (final place in places.rows) place.id: place,
  if (move.place case final place?) place.id: place,
};
...
for (final place in placeRows.values)
  EngineStateStore.locationRow(campaign.id, place),
```

- `engineTurn` gets `if (move.placeId case final id?) placeKey: id,`.
- Trace: `trace.moved = move.moved; trace.moveProposalsRejected = move.rejected.length;`.
- `SavedTurn.placeSummaries`: `[...places.summaries, ...move.summaries]`.
- Update the `save` doc comment: one sentence on move proposals and the carried place.

#### 3. Prompt

**File**: `client/lib/services/turns/device_turn_engine.dart:153-157` (`prompt`)

- Replace the interim focus:

```dart
final current = latestPlaceId(existing);
final focus = places == null
    ? null
    : (places[current] != null ? current : latestChangedPlaceId(places.locations));
```

- Pass `currentPlace: currentPlaceText(places, current)` to `loadCampaignContext`.

**File**: `client/lib/engine/src/move_proposals.dart`

- Add `String currentPlaceText(LocationMap? map, String? id)`: `Current place: <name>` (name cut as
  `_placeLine` cuts it, 100 characters, one line) when the place exists and is player-visible;
  `''` otherwise. Reuse the trimming helper by moving `_promptText` to a shared private-to-library
  spot or exposing it as `promptPlaceName` in `location_proposals.dart`.

**File**: `client/lib/engine/src/context.dart` (`loadCampaignContext`)

- New parameter `String currentPlace = ''`.
- Scene context: `if (locations && currentPlace.isNotEmpty) currentPlace,` right before
  `knownPlaces`.
- Engine instructions: `if (locations) moveContract,` right after `locationContract`.

#### 4. Trace and log

**File**: `client/lib/services/turns/turn_provider.dart` (`TurnTrace`)

- `bool moved = false;` — whether the turn changed the current place.
- `int moveProposalsRejected = 0;` — how many move proposals the engine refused.

**File**: `client/lib/services/turn_stream_client.dart:174-179`

- Add `'moved': trace.moved,` and `'move_proposals_rejected': trace.moveProposalsRejected,`
  under the existing "Counts only" comment. No place name or ID goes in the log.

#### 5. Tests

**File**: `client/test/current_place_turns_test.dart` (new). Model it on
`client/test/location_turns_test.dart` (direct provider with scripted SSE replies, `MemoryDatabase`).

- A turn that creates "The Rusty Anchor" and moves there: the turn row has `location_id` = its ID;
  the place is `visited`; outcomes include `Now at: The Rusty Anchor`.
- A move to a hidden stored place reveals it; the saved row is `player` + `visited`.
- A move to an unknown name: turn saved, no `location_id` change, trace counts one rejection.
- Carry-forward: a direct turn with no move copies the previous `location_id`; an offline turn
  (`OfflineTurnProvider`) copies it too.
- A campaign with no current place: no `location_id` key on the turn.
- The prompt after a move: scene context holds `Current place: The Rusty Anchor` before
  `Known places:`; the known list starts with it; engine instructions hold `moveContract`.
- A hidden current place (stored row set to `director` by hand) gives no `Current place:` line.
- Restore: play move-to-A, then move-to-B; `restoreCampaignTo(campaignId, 1)`; `latestPlaceId`
  of the stored turns is A's ID.
- `turn_stream` event carries `moved: true` and `move_proposals_rejected` counts
  (extend `client/test/client_diagnostics_test.dart` or assert via the logger fake used there).

**File**: `client/test/campaign_portability_test.dart`

- Export then import a campaign whose turns carry `location_id`: the key survives.

### Success Criteria

#### Automated Verification

- [x] `cd client && flutter test test/current_place_turns_test.dart test/location_turns_test.dart test/campaign_portability_test.dart test/client_diagnostics_test.dart` passes.
- [x] `cd client && flutter test test/engine/schema_parity_test.dart` still passes (no engine schema change).
- [x] `cd client && flutter test test/upgrade_fixtures_test.dart` still passes (no fixture change).
- [x] `cd client && flutter analyze` reports no issues.

#### Manual Verification

- [ ] None for this phase; Phase 3 covers play.

---

## Phase 3: Read side — play screen header and journal

### Overview

Show the current place on the play screen and the turn's place in the journal.

### Changes Required

#### 1. Provider interface

**File**: `client/lib/services/turns/turn_provider.dart`

```dart
/// The name of the place the campaign is at, when the player may know it,
/// or null when there is none or the provider does not track it.
Future<String?> loadPlace(String campaignId);
```

**Files**: `offline_turn_provider.dart`, `direct_turn_provider.dart` — implement as
`loadScene` is: `final store? => DeviceTurnEngine(store).currentPlace(campaignId), null => null`.

**File**: `client/lib/services/turns/device_turn_engine.dart` — new `currentPlace(campaignId)`:
read turns, `latestPlaceId`, look it up in stored places; return its name when it exists and is
player-visible; return null on `EngineValueError` / `TypeError` (extra, like `currentScene`).

**File**: `client/lib/services/turn_stream_client.dart` — `Future<String?> loadPlace(String campaignId) => _provider.loadPlace(campaignId);`

**Test fakes** (implement the new method):
- `client/test/support/fakes.dart` — `String? place;` and `loadPlace` returns it.
- `client/test/client_diagnostics_test.dart:47` and `client/test/turn_providers_test.dart:25` — return null.

#### 2. Controller

**File**: `client/lib/services/conversation/conversation_controller.dart`

- `String? _place;` and getter `place` ("The place the campaign is at, or null").
- In `reload()`, after the scene: load the place in its own `try`/`catch` → null ("extra as
  well"). Set `_place = place;` with `_scene`.

#### 3. Play screen

**File**: `client/lib/screens/conversation_page.dart:346`

Right before the `current-scene` block:

```dart
if (controller.place case final place?)
  Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Text('Place: $place', key: const Key('current-place')),
  ),
```

Shown with or without an outline. Style stays default text, as `current-scene` is; #339 restyles both.

#### 4. Journal

**File**: `client/lib/services/journal/journal_service.dart`

- `JournalItem` gains `final String? placeName;` ("The place the turn ended at, when the player may
  know it").
- `load` reads the campaign's places once (`_state.locations(campaignId)`; on `EngineValueError` /
  `TypeError` use none, as `_places` does for outlines) into a map by ID.
- `_item` sets `placeName` from `turn[placeKey]` when the place exists and is player-visible.
- Rename the private outline class `_Places` to `_Outline` (and `_places` to `_outline`) so
  "place" means a `Location` in this file.

**File**: `client/lib/screens/journal_page.dart:161-165`

- Subtitle gains `if (item.placeName case final place?) 'Place: $place',` as its first line.

#### 5. Tests

**File**: `client/test/current_scene_test.dart` (or new `client/test/current_place_page_test.dart`)

- With `FakeTurnProvider.place = 'The Rusty Anchor'` and no scene: `current-place` shows
  `Place: The Rusty Anchor`; `current-scene` is absent.
- With both: both show, place first.
- A `loadPlace` that throws: play still loads, no `current-place`.
- After a played turn the controller reloads and the place updates.

**File**: `client/test/current_place_turns_test.dart` (from Phase 2)

- `DirectTurnProvider.loadPlace` after a move returns the name; after restore returns the earlier
  name; with a hidden current place returns null.

**File**: `client/test/journal_test.dart`

- Turns with `location_id` give items with `placeName`; a hidden place or a missing place gives
  null; a turn with no key gives null.
- Journal page shows `Place: <name>` in the entry's subtitle.

### Success Criteria

#### Automated Verification

- [x] `cd client && flutter test test/current_scene_test.dart test/pacing_prompt_test.dart test/journal_test.dart test/current_place_turns_test.dart` passes.
- [x] `pwsh tools/check.ps1` passes (fallback: `cd client && flutter test -j 2`).

#### Manual Verification

- [ ] In direct mode, a turn that moves to a new place shows `Place: <name>` under the recap.
- [ ] A later move updates the line after the turn finishes.
- [ ] The journal shows each entry's place.
- [ ] Restoring an earlier snapshot, then opening play, shows that turn's place.
- [ ] A campaign with no outline still shows the place line.

**Implementation Note**: After this phase passes automated checks, pause for the human to
confirm the manual checks before Phase 4.

---

## Phase 4: Docs

### Changes Required

- `docs/decisions/ADR-011-locations-and-map.md`: add decision 11, "The current place is on the
  turn (#347)": the `move` proposal and its rules, `location_id` carried forward, restore needs no
  step, a move reveals and marks visited. Mark the #347 follow-up line done.
- `docs/architecture/data-model.md:59-63`: a turn row may hold `location_id`, the place it ended
  at; restore rolls it back with the turn. No schema or bundle change.
- `docs/platform-support.md:98-118`: one short paragraph on `move`, `Now at: <name>`, the
  `Current place:` prompt line, and that offline turns keep the place. Add one sentence to
  "Journal on the device" (`:451-462`): the journal shows the place from the turn row.
- `docs/operations/observability.md`: add rows for `places_created`, `places_updated`,
  `location_proposals_rejected`, `location_parts_dropped`, `location_contradictions` (from #346),
  `moved` and `move_proposals_rejected`. Each "Always 0/false in offline mode" where true.
- Docs use plain, short sentences.

### Success Criteria

#### Automated Verification

- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification

- [ ] Docs read clearly and match the code.

---

## Testing Strategy

### Unit Tests

- `applyMoveProposals`: every accept and reject path, last-wins, same-turn creation, reveal,
  no-op move, stale `currentId`.
- `currentPlaceText`: visible, hidden, missing, long name cut.
- `latestPlaceId`: empty list, missing key, non-string key.

### Integration Tests

- Direct turns end to end through `DirectTurnProvider` with `MemoryDatabase`: save, carry
  forward, prompt, restore, log counts.
- Offline turn carries the place.
- Bundle round trip keeps `location_id`.

### Manual Testing Steps

1. Direct mode, new campaign. Play a turn whose reply moves to a new place. See `Place: <name>`.
2. Play a turn that moves elsewhere. The line changes. Open the journal: both entries show their place.
3. Restore the first turn's snapshot. Open play. The first place shows.
4. Switch to offline mode and play a turn. The place stays.

## Performance Considerations

`currentPlace` and the journal read the places table once per load. `save` already reads stored
places for location proposals; `_move` reuses `places.map` and reads the table only when the turn
proposed no location. All are small per-campaign reads.

## Migration Notes

- No database schema bump (stays 6). No bundle format bump (stays 5). No new upgrade fixture.
- Turns saved before this change have no `location_id`; the campaign has no current place until
  a turn moves.
- A turn played by an older build has no key, so the current place clears until the next move.

## Decisions Made Autonomously

**D1. Every turn records a place (carry-forward), or only turns that moved?**
Choice: carry-forward. Each new turn writes `location_id` when the campaign has a current place;
a turn with no move copies the previous turn's.
Rationale: the ticket says "each turn row records the location it ended at" and "the campaign's
current place is the latest turn's". Carry-forward makes "latest turn" literally true and keeps
the read to one row.
Revisit if: a need appears to tell "moved this turn" from "stayed" on the row itself; then add a
flag or read `proposed_updates`.

**D2. Key name and shape on the turn row.**
Choice: `location_id`, a plain string ID, device-side payload key (constant `placeKey` in
`client/lib/services/turns/current_place.dart`). Written only when non-null.
Rationale: matches `Scene.location_id` naming; follows the `opening` precedent; avoids the frozen
`Turn` schema. IDs, not names, because names can gain aliases and the journal looks the name up.
Revisit if: #351 merging places needs turns repointed; then merge must rewrite turn keys or keep
an ID redirect.

**D3. Journal location: new `JournalEntry` field or read from the turn row?**
Choice: read from the turn row. `JournalItem` gains `placeName`; `JournalEntry` is unchanged.
Rationale: `JournalEntry` is parity-locked and forbids extra fields; `JournalService` already
joins turn rows. One source of truth, and restore needs no step.
Revisit if: the journal must work without turn rows (e.g. a journal-only export); then add an
engine-side field outside the parity set.

**D4. Schema or bundle bump?**
Choice: no database schema bump, no bundle format bump, no new upgrade fixture.
Rationale: turn payloads are open JSON and bundles pass them through raw; #325 added `opening`
the same way. An older build simply ignores the key.
Revisit if: an older build in the field writes turns that clear the place often enough to matter;
then bump the schema so `onDowngrade` refuses older builds.

**D5. `move` semantics.**
Choice: a separate proposal type `{"type": "move", "updates": {"name": ...}}` with `name` as its
only field. Moves run after location proposals, against `LocationChanges.map`, so a place created
in the same turn can be the target. A move to a hidden place reveals it and marks it visited.
With several valid moves, the last wins and earlier ones are rejected ("a later move replaced
it"). An unknown name, blank name or extra field is rejected; the turn is still saved and the
place stays. A move to the current place is applied with no change.
Rationale: the ticket names a `move` proposal; a separate type keeps `location` proposals
unchanged. Being at a place means the player saw it, which is ADR-011's rule for "player"
visibility. Last-wins matches "the place it ended at".
Revisit if: models often send a move plus a matching location proposal with `discovery`, or
send several moves for journeys; then allow a short path, or reject all but one.

**D6. `visited` on non-play places is not rolled back by restore.**
Choice: accept. A restore puts the current place back (turn rows roll back) but a card,
lorebook or player place keeps a later `visited` mark or reveal.
Rationale: ADR-011 consequences already accept this for location proposals. Changing it would
mean snapshots hold non-play places, which ADR-011 decision 6 rules out.
Revisit if: players notice revealed places surviving a restore; then snapshot visibility and
discovery of non-play places separately.

**D7. Header with no outline, and whether to wait for #339.**
Choice: the place is a separate value (`TurnProvider.loadPlace` → `ConversationController.place`),
shown as its own line `Place: <name>` (key `current-place`) above `current-scene`, with or without
an outline. Do not wait for #339; use today's play screen layout.
Rationale: `CurrentScene` is about the outline and is null without one; putting the place there
would hide it in campaigns with no outline. The ticket's "Done when" needs the header now; #339
restyles the whole screen later and can move one `Text`.
Revisit if: #339 wants one combined header widget; then fold place and scene into one model there.

**D8. Hidden current place.**
Choice: the play screen, journal and prompt scene context show a place only when it is
player-visible. A hidden current place shows nothing to the player. Normal play cannot produce
one, since a move reveals its place.
Rationale: hidden places never reach what the player reads (ADR-011, ADR-006).
Revisit if: a director view wants to show it; then pass a director flag as the journal does.

**D9. Prompt focus.**
Choice: the current place replaces `latestChangedPlaceId` as the focus for both place lists,
falling back to it when there is no current place. The scene context also gains
`Current place: <name>` before `Known places:` when the place is player-visible. The engine
instructions gain `moveContract` after `locationContract`.
Rationale: ADR-011 follow-up says #347 replaces the interim focus. The model needs to know where
the scene is to keep narration and moves consistent.
Revisit if: prompt size or model behaviour suffers; then drop the scene-context line and keep only
the ordering.

**D10. Logging.**
Choice: add `moved` (bool) and `move_proposals_rejected` (int) to `turn_stream`, counts only,
no names or IDs. Document them and the five #346 location fields in
`docs/operations/observability.md`.
Rationale: matches #346's counts-only rule; the doc gap is small and in the same table.
Revisit if: debugging needs the place ID; IDs are safe but were left out to keep the rule simple.

**D11. Player-facing message for a move.**
Choice: `Now at: <name>` in the turn's place summaries when the current place changed to a
player-visible place. No message when it stays the same.
Rationale: mirrors `New place:` / `Place revealed:` from #346, and tells the player why the
header changed.
Revisit if: it duplicates the header too much; then drop it.

**D12. Journal "played at" vs "ended at".**
Choice: the journal shows the place the turn ended at (the turn row's `location_id`).
Rationale: the ticket stores "the location it ended at" on the turn, and the journal reads the
turn. For most turns the two are the same.
Revisit if: players want "from A to B"; then also read the previous turn's place.

**D13. Name clash in `JournalService`.**
Choice: rename the private outline lookup `_Places` / `_places` to `_Outline` / `_outline`.
Rationale: the file now handles real places; the old name would confuse readers. Private, so no
API change.
Revisit if: never; cosmetic.

**D14. SOP applicability.**
Choice: follow the project's own docs (ADR-009, `docs/design/storybook-theme.md`) for code and UI.
The Motz SOPs on the network share target .NET/WPF and were not applied to this Flutter repo.
Rationale: the project's docs are the binding standards for this codebase.
Revisit if: the owner wants the Motz SOPs applied to AzeRPG.

## References

- Issue: mthous72/AzeRPG#347
- Research: `thoughts/shared/research/2026-12-10-issue-347-current-location-research.md`
- Prior plan: `thoughts/shared/plans/2026-12-10-issue-346-location-proposals-plan.md`
- Pattern to follow: `client/lib/engine/src/location_proposals.dart:207-325`,
  `client/lib/services/turns/device_turn_engine.dart:336-515`, `client/test/location_turns_test.dart`
- ADR: `docs/decisions/ADR-011-locations-and-map.md`
