# Simple Mode Keeps Its Memory (#437) Implementation Plan

## Overview

Issue [#437](https://github.com/mthous72/AzeRPG/issues/437) (epic #440, ADR-013 point 5) asks
for proof that hiding screens does not stop the background systems. We add one test file. It
plays simple-mode campaigns (adventure, narrative, with 0, 1 or several NPCs) against a fake
model. It then checks the recap, journal, places, campaign facts and NPC state in the database
and in the next prompt, across a database restart, and on the Advanced screens after the switch
is turned on and off. Research found no screen-gated background step, so no product code
changes unless a test exposes one.

Research: `thoughts/shared/research/2026-12-11-issue-437-simple-mode-memory-research.md`.

## Current State Analysis

- Every memory row is built in `DeviceTurnEngine.save`
  (`client/lib/services/turns/device_turn_engine.dart:381-556`). `LocalTurnStore.saveTurn`
  (`client/lib/services/turns/local_turn_store.dart:79-122`) writes those rows, the turn, its
  snapshot and the stored recap in one transaction.
- The Advanced switch is read only by `main.dart` and the screens. Turn providers, the engine,
  `ConversationController` and the services never see it. The play screen hides Journal, Places,
  Map and NPC state only in its action list (`client/lib/screens/conversation_page.dart:485-492`).
- No screen writes memory on open. The map lays out unplaced places in memory and does not save
  them (`client/lib/services/places/places_service.dart:288-298`). `loadRecap` rebuilds a stale
  stored recap when the play screen loads, in both modes (`local_turn_store.dart:126-152`).
- The prompt's `[Story so far]` covers only turns older than the latest 8
  (`client/lib/engine/src/turn_history.dart:18-75`). The stored recap (`LocalRecap`) feeds the
  Recap flyout.
- `npc_state` proposals are skipped with no primary NPC
  (`client/lib/engine/src/turn_resolution.dart:126-131`). Cast NPCs have no NPC state but may be
  named in facts. Narrative turns skip continuity, mechanics and the check request
  (`device_turn_engine.dart:284-285,431-437`).
- Existing coverage is one-turn and spread across files. Examples: `device_turn_engine_test.dart`
  :820-866 for no primary NPC, `narrative_play_test.dart` for narrative, and
  `recap_storage_test.dart` for an offline recap across a restart. No test plays a simple-mode
  campaign over many turns, or checks it across a restart or the Advanced switch.

## Desired End State

`client/test/simple_mode_memory_test.dart` exists and passes in `tools/check.ps1`. It proves the
following for each cast shape (0, 1 and 3 NPCs; campaigns made by
`LocalCampaignStore.createCampaign(playStyle: narrative, campaignType: adventure)`):

1. Each turn stores a recap row covering it. After 9 player turns, the next prompt carries
   `[Story so far]` with the first turn's narration.
2. Each turn writes a journal entry.
3. Location proposals create places, and a move sets the current place. The next prompt names
   the place.
4. World and memory facts are recorded and appear in the next prompt's known facts.
   `npc_state` is applied for 1 and 3 NPCs and skipped for 0. A memory of a cast NPC is
   accepted for 3 NPCs.
5. Narrative play sends one request per turn and records no continuity or mechanical outcome.
6. On an on-disk database, everything above is still there after `close()` and
   `LocalDatabase.open()`, and the next turn's prompt still uses it.
7. With Advanced on, the Journal, Places, Map and NPC state pages show that play's data. The
   simple play screen lacks those actions, and the Advanced one has them. Turning Advanced off
   and on again leaves every campaign table byte-for-byte unchanged.

These checks never build a screen or a screen service before the stored rows are asserted. That
proves no background step needs its screen.

### Key Discoveries:
- Harness to copy: `client/test/hit_points_test.dart:274-331`. It uses `MockClient.streaming`
  with `sseResponse([openRouterDelta(...), openRouterDone])`, `FakeKeyStore(key: 'sk-test')`,
  `Sx5Loader(sourceUrl: '')`, and reads prompts from `requests[i]['messages']`.
- The app's turn stream uses `narrativeChecks: true` (`client/lib/services/app_services.dart:169`).
  Direct mode's recap label is `'Recap'` (`client/lib/services/turn_stream_client.dart:48`).
- On-disk pattern: `useIsolatedAppStorage(perTest: true, prefix: ...)`
  (`client/test/support/app_storage.dart:95`), then `LocalDatabase.open()`, `close()`, and
  `open()` again (`client/test/recap_storage_test.dart:106-122`). This keeps tests off real app
  data (#389/#391/#392).
- Proposal shapes: `client/test/campaign_facts_turns_test.dart:26-87` (memory, world_fact,
  npc_state) and `client/test/current_place_turns_test.dart:29-52` (location, move).
- Page harnesses: `journal_test.dart:480`, `places_page_test.dart:105`,
  `map_page_test.dart:84-178` (`MapMarker`), and `npc_state_page_test.dart:233`.

## What We're NOT Doing

- No new screen, no change to what simple mode shows, and no change to ADR-013's rules.
- No screen for a 0-NPC campaign's facts or for cast NPCs' memories. They are saved and
  prompted, and the gap is recorded below.
- No change to `loadRecap`, the map layout, or to NPC state for cast NPCs.
- No whole-app drive through home → Tools → play. The #430–#436 tests already cover that.
- No GitHub CI (it is disabled) and no release build.

## Implementation Approach

Before editing, read the Motz Standards Index and `Development_Best_Practices.md`, as CLAUDE.md
requires. Follow the repo's Dart and test conventions; record in the PR any conflict with the
SOP.

Write one test file with a small in-file harness. A `_Shape` record gives the NPC ids and
names. A `_scriptedTurns(shape)` builds the replies. `play` and `open` drain
`DirectTurnProvider.stream`. The same script runs against a `MemoryDatabase` (fast, and used by
the widget checks) and against an on-disk `LocalDatabase` (the restart). Fix product code only
if a test fails for a product reason.

## Phase 1: Simple-mode play stores and uses memory

### Overview
Play the opening and 9 scripted player turns of a simple-mode campaign for each cast shape, on a
`MemoryDatabase`. Assert the stored rows and the prompts.

### Changes Required:

#### 1. New test file
**File**: `client/test/simple_mode_memory_test.dart`
**Changes**:
- Header comment: #437, ADR-013 point 5.
- Seed the characters with `database.put('characters', ...)`:
  - `user-c`: Ari, role user.
  - `npc-1`: Edrin, the main NPC.
  - `npc-2`: Brann, and `npc-3`: Cora, both role npc, with no greetings.
- Make each campaign with `LocalCampaignStore(...).createCampaign(...)`:
  - `title`: the #432 card-title rule's output, for example `"Ari's story"`.
  - `premise: ''`.
  - `primaryNpcId`: null, `npc-1`, or `npc-1` with `additionalNpcIds: ['npc-2', 'npc-3']`.
  - `playStyle: PlayStyle.narrative`, `campaignType: CampaignType.adventure`.
- Provider: `DirectTurnProvider(store: LocalTurnStore(db, recapLabel: 'Recap'), sx5:
  Sx5Loader(sourceUrl: ''), narrativeChecks: true, openRouter: OpenRouterClient(keyStore:
  FakeKeyStore(key: 'sk-test'), httpClient: MockClient.streaming(...)))`. The mock records each
  decoded body in `requests`.
- Script (`reply(narration, proposals)` as in `current_place_turns_test.dart`):
  - opening `o1`: generated, plain narration "Rain lashes the quay."
  - `t1`: location "The Rusty Anchor" (visibility player) and `move('The Rusty Anchor')`.
  - `t2`: world_fact "The harbour closes at dusk." and a memory about Ari.
  - `t3`: npc_state `{"goals": ["Keep the gate shut"]}`. For 3 NPCs, also a memory with
    `character: 'Brann'`.
  - `t4`–`t9`: plain narrations "Beat 4." to "Beat 9.". `t1`'s narration is the distinctive
    "The first night at sea."
  - Player inputs: `t1` is "look around", and `t2`–`t10` are "act 2" to "act 10".
  - `t10`: a plain turn whose request is inspected.
- `group('a simple-mode campaign plays and remembers')`, with one `test` per shape. Assert:
  - `requests.length == 11`: one per turn, no check request.
  - `recaps` row `throughSequence == 11`. `LocalTurnStore.loadRecap` names the first action and
    is unchanged by the call: it was already current.
  - `EngineTables.journalEntries`: one entry per turn, 11 in all.
  - `EngineStateStore.locations`: The Rusty Anchor, visible. Turn `t1` and later carry its id
    under `placeKey`.
  - `campaignFacts`: the world fact and the Ari memory. For 3 NPCs, also the Brann memory.
  - `npc_states`: one row for 1 and 3 NPCs with goal "Keep the gate shut", and empty for 0.
    `t3`'s `applied_update_ids` then holds only the fact ids.
  - No turn has `outcomes`: narrative play makes no continuity warning or check.
  - `t10`'s request contains:
    - `[Story so far]` with "The first night at sea."
    - "The harbour closes at dusk."
    - "The Rusty Anchor".
    - "Brann" in the cast for 3 NPCs.
    - No "Primary NPC" line for 0 NPCs.
- Assert the stored rows with `MemoryDatabase.tables` and `EngineStateStore` only. Build no page
  or page service before these checks.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/simple_mode_memory_test.dart` passes.
- [x] `pwsh -NoProfile -File tools/check.ps1` passes: format, analyze, all tests, decoy check.

#### Manual Verification:
- [ ] None. This phase is test-only.

---

## Phase 2: The memory survives a restart

### Overview
Run the same script on an on-disk database in an isolated temp folder. Close it, reopen it, and
show that the data is intact and still used.

### Changes Required:

#### 1. Restart group
**File**: `client/test/simple_mode_memory_test.dart`
**Changes**:
- Call `TestWidgetsFlutterBinding.ensureInitialized()` at the top of `main`.
- In the group, `final storage = useIsolatedAppStorage(perTest: true, prefix:
  'azerpg-simple-memory');`.
- `group('after closing and reopening the database')`, one `test` for 0 NPCs and one for 3 NPCs.
  1. `var db = await LocalDatabase.open();` then seed, create and play `o1`–`t9`.
  2. Capture the expected values with services that read only:
     - `LocalTurnStore.loadRecap`.
     - `JournalService.load` count.
     - `PlacesService.load` names.
     - `EngineStateStore.campaignFacts` statements.
     - For 3 NPCs, `NpcStateService.load` goals.
  3. `await db.close(); db = await LocalDatabase.open();`.
  4. Assert each value equals what step 2 captured. The `recaps` row's `throughSequence` is 10.
  5. Play `t10` with a new provider on the reopened database. Its prompt has `[Story so far]`,
     the world fact and The Rusty Anchor. The recap's `throughSequence` becomes 11.
- These tests use plain `test()`, as `recap_storage_test.dart` does, not `testWidgets`. They
  never use `MemoryDatabase`.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/simple_mode_memory_test.dart` passes.
- [x] `pwsh -NoProfile -File tools/check.ps1` passes, with no decoy moved or changed (#391).

#### Manual Verification:
- [ ] None.

---

## Phase 3: Advanced on shows it; off loses nothing

### Overview
After simple play on a `MemoryDatabase`, turn Advanced on. Check the Advanced pages show that
play, and check the play screen's actions follow the switch. Then turn Advanced off and on again
and show nothing changed.

### Changes Required:

#### 1. Switch group
**File**: `client/test/simple_mode_memory_test.dart`
**Changes**:
- `group('turning Advanced features on and off')`. Use the 1-NPC shape, with 0 NPCs for the NPC
  state sentence.
- Set the view size the way existing page tests do (`tester.view.physicalSize`, reset in
  teardown).
- Play `o1`–`t9` inside `tester.runAsync` before the first pump. The provider's stream and
  `MockClient` then run outside the fake clock.
- Snapshot all tables except `settings` with `jsonEncode(database.tables)` (`before`).
- `final store = AdvancedFeaturesStore(database); await store.load(); await store.set(on:
  true);`. Assert `store.isOn`.
- Pump each page in `MaterialApp(theme: storybookTheme(), home: ...)` with the real service over
  the same database:
  - `JournalPage`: finds "Turn: look around" (t1's action) and "The first night at sea."
  - `PlacesPage`: finds "The Rusty Anchor".
  - `MapPage`: one `MapMarker` with "The Rusty Anchor", marked "You are here".
  - `NpcStatePage` (1 NPC): finds "Keep the gate shut" and "The harbour closes at dusk."
  - `NpcStatePage` (0 NPCs): finds "This campaign has no main NPC."
- Pump `ConversationPage` with all services and a fake stream client from
  `test/support/fakes.dart`, using the same setup as the #431 tests in
  `play_screen_layout_test.dart`:
  - `advancedFeatures: store.isOn` (true): the Journal, Places, Map and NPC state actions are
    present. Tap Journal and the `JournalPage` opens with the play's entries.
  - `advancedFeatures: false`: those actions are absent, and Recap is present.
- `await store.set(on: false);` then `await store.set(on: true);`. After each,
  `jsonEncode(tables minus settings)` equals `before`, and the Journal page still shows its
  entries.
- With Advanced off again, play `t10`. Its prompt still has the world fact and The Rusty Anchor.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/simple_mode_memory_test.dart` passes.
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.

#### Manual Verification:
- [ ] On a Windows debug build with a real key:
  1. Make a simple campaign from cards, play a few turns, then tick Tools › Advanced features.
  2. Continue the campaign. Journal, Places, Map and NPC state show those turns.
  3. Untick Advanced features. Continue still plays, and Recap still reflects the turns.

---

## Phase 4: Record it

### Overview
Close the ADR follow-up and note the facts gap. This changes docs only.

### Changes Required:

#### 1. ADR-013
**File**: `docs/decisions/ADR-013-simple-mode.md`
**Changes**:
- Mark the #437 follow-up as done, with: "proved by `client/test/simple_mode_memory_test.dart`;
  every memory row is written by the turn's save, and no screen writes on open".
- Add one Consequences bullet: "A campaign with no main NPC keeps its campaign facts and uses
  them in prompts, but no screen lists them: NPC state shows only that it has no main NPC.
  Memories of cast NPCs are likewise saved and prompted but not listed (#437)."
- If a product fix was needed in Phases 1–3, add a sentence naming it.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh -NoProfile -File tools/check.ps1` passes.

#### Manual Verification:
- [ ] The ADR wording reads plainly, in the style of the surrounding bullets.

---

## Testing Strategy

### Unit Tests:
- None new. The engine functions already have unit tests under `client/test/engine/`.

### Integration Tests:
- Phase 1: 3 shapes × 11 turns on `MemoryDatabase`. Each test stores rows and checks prompts.
- Phase 2: 2 shapes on an isolated on-disk database, with a restart and a turn after it.
- Phase 3: Advanced pages, play-screen actions, and an unchanged database across off → on → off.
- Edge cases:
  - 0 NPCs: `npc_state` skipped, no "Primary NPC" line, and the NPC state sentence.
  - 3 NPCs: a cast NPC named in a fact.
  - A narrative turn sends one request.

### Manual Testing Steps:
1. See the Phase 3 manual steps.

## Performance Considerations

About 70 fake turns in all, with no network. The on-disk tests are the slowest part, at about a
second each as in `recap_storage_test.dart`.

## Migration Notes

None. No schema or stored-format change.

## References

- Issue #437, epic #440.
- Research: `thoughts/shared/research/2026-12-11-issue-437-simple-mode-memory-research.md`.
- ADR: `docs/decisions/ADR-013-simple-mode.md`.
- Harnesses:
  - `client/test/hit_points_test.dart:274-331`
  - `client/test/campaign_facts_turns_test.dart:26-145`
  - `client/test/current_place_turns_test.dart:29-112`
  - `client/test/recap_storage_test.dart:23-122`
  - `client/test/device_turn_engine_test.dart:820-866`

## Decisions Made Autonomously

1. **Whole app or providers and pages?** Providers, services and pages directly, plus one
   `ConversationPage` actions check. Why: deterministic, and #430–#436 cover home → Tools → play.
   Revisit if: a bug lives only in `main.dart` wiring.
2. **Turn path?** `DirectTurnProvider`, `narrativeChecks: true`, recap label `'Recap'`, as the
   app builds it. Why: release plays direct (#438). Revisit if: offline becomes the pilot default.
3. **Pages on the on-disk database?** No. Restart tests are plain `test()` over read-only
   services. Why: sqflite in `testWidgets` needs `runAsync` and is flaky. Revisit if: a page reads
   something `MemoryDatabase` stores differently.
4. **Proving the recap reaches the prompt?** 9 player turns after the opening, then `t10`'s
   prompt has `[Story so far]` with `t1`'s narration, plus the stored recap row per turn. Why:
   only turns older than the latest 8 are summarised. Revisit if: `historyTurnLimit` changes.
5. **0-NPC facts and cast-NPC memories are on no screen: fix?** No. Tested as saved and
   prompted, and noted in ADR-013. Why: new UI belongs to #439. Revisit if: pilot players ask.
6. **Is `loadRecap`'s rebuild screen-gated?** No. `saveTurn` stores the recap every turn, and the
   rebuild runs on play-screen load in both modes. Revisit if: a path saves a turn without it.
7. **Include an NPC added during play (#436)?** No. Use 3 NPCs at creation. Why: same
   `additional_npc_ids` path, and #436 has tests. Revisit if: #436 changes storage.
8. **Product bug?** None found: the switch never reaches the turn path, and no page writes memory
   on open. A test failing for a product reason gets a minimal turn-path fix, noted in the ADR and
   PR. Revisit if: any assertion fails on unchanged code.
9. **A source-scan test for `advancedFeatures` in services?** No. The behavioural tests assert
   rows before any screen exists. Revisit if: a service takes the switch.
