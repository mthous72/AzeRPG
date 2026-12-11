---
date: 2026-12-11T11:52:25-05:00
researcher: mhouston-motzengineering
git_commit: e049fe70718c9532723fab3300ace3e630c5844e
branch: feat/issue-437-simple-mode-memory
repository: AzeRPG
topic: "Issue #437: memory and database keep working in simple mode"
tags: [research, codebase, simple-mode, device-turn-engine, recap, journal, places, campaign-facts, npc-state, local-database, tests]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #437 — memory and database keep working in simple mode

**Date**: 2026-12-11T11:52:25-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: e049fe70718c9532723fab3300ace3e630c5844e
**Branch**: feat/issue-437-simple-mode-memory
**Repository**: AzeRPG (GitHub `mthous72/AzeRPG`)

Paths are relative to `client/` unless they start with `docs/` or `thoughts/`.

## Research Question

Issue [#437](https://github.com/mthous72/AzeRPG/issues/437) (epic #440, ADR-013 point 5): prove
that a simple-mode campaign (adventure, narrative play style, 0, 1 or several NPCs) still saves
and uses the recap, journal, places from proposals, campaign facts and NPC state on every turn,
that this survives closing and reopening the database, that turning **Advanced features** on
afterwards shows the data on the Journal, Places, Map and NPC state screens, and that turning it
off again loses nothing. Find any background step that only runs when its hidden screen opens.
Document the existing test harnesses that such tests can follow.

## Summary

- **Every memory write happens in the turn's save, never on a screen.** `DeviceTurnEngine.save`
  (`lib/services/turns/device_turn_engine.dart:381-556`) builds the NPC state, outline, mechanical
  state, journal entry, campaign fact and location rows and hands them to
  `LocalTurnStore.saveTurn` (`lib/services/turns/local_turn_store.dart:79-122`), which writes them
  with the turn, its snapshot and the stored recap in one transaction.
- **The Advanced switch never reaches the turn path.** `advancedFeatures` appears only in
  `main.dart` and the screens (campaign creation, character setup, campaign cast, conversation,
  resume). `ConversationController`, the turn providers, the engine and the services have no
  reference to it. The play screen hides Journal, Places, Map and NPC state only in its app-bar
  action list (`lib/screens/conversation_page.dart:485-492`). `main.dart:224-245` and `:259-281`
  pass every service to the play and resume pages in both modes.
- **No screen writes memory on open.** Journal, Places, Map and NPC state only read. Map
  positions for unplaced places are worked out in memory and are not saved
  (`lib/services/places/places_service.dart:288-298`). The one open-time write is the stored
  recap's rebuild in `LocalTurnStore.loadRecap` (`local_turn_store.dart:126-152`), which runs when
  the play screen loads (`conversation_controller.dart:180`), in both modes, and only when the
  stored recap is behind the latest turn. "Build from story" on the Places page is a model call on
  a button press, not on open.
- **Two different recaps.** The stored recap (`LocalRecap.build`, `lib/services/local_recap.dart:23`)
  is template text written each turn and shown in the Recap flyout, which simple mode keeps. The
  prompt's `[Story so far]` comes from `TurnHistory.fromTurns` + `ContinuityGenerator`
  (`lib/engine/src/turn_history.dart:30-75`) over turns older than the latest
  `historyTurnLimit` = 8 (or cut by the 3000-token budget). A test must play at least 9 player
  turns (or one over-budget turn) to see `[Story so far]` in a prompt.
- **NPC state is the primary NPC's only.** `applyTurn` skips every `npc_state` proposal when the
  campaign has no primary NPC (`lib/engine/src/turn_resolution.dart:126-131`), without an error.
  With a primary NPC it is applied in narrative play as in rules play. Cast NPCs have no NPC state;
  they are valid characters for memory and relationship facts (`device_turn_engine.dart:631-639`).
- **Play style gates only mechanics, checks and continuity.** Narrative skips continuity warnings
  and mechanical proposals (`device_turn_engine.dart:431-437`) and asks no check
  (`:284-285`), so a narrative direct turn sends one request. Facts, places, moves and the journal
  do not depend on play style, campaign type, outline or a primary NPC.
- **Screens with no main NPC.** `NpcStateService.load` throws `noMainNpc` ("This campaign has no
  main NPC.") for a campaign without `primary_npc_id`
  (`lib/services/npc_state/npc_state_service.dart:174-175,199-201`); the page shows that sentence.
  The NPC state page is the only screen that shows campaign facts, and only those of the primary
  NPC (memories, relationships) plus every world fact (`withCampaignFacts`). A 0-NPC campaign's
  facts, and memories of cast NPCs, are saved and sent in prompts but shown on no screen.

## Detailed Findings

### What one turn saves (`DeviceTurnEngine.save`)

- Reads the reply with `readTurnReply` (`device_turn_engine.dart:395`), then `applyTurn`
  (`:403-417`) applies NPC state proposals to the primary NPC.
- `_advance` (beat, outline only), `_facts`, `_locations`, `_move` run on every turn
  (`:427-430`); each returns an empty result when the turn has no proposal of its type.
- Narrative: `continuity` and `mechanics` are null (`:433-435`).
- Rows saved (`:463-482`): NPC state when `npcIds` is not empty (`:464-466`), outline, mechanical
  state, the journal entry (`_journalRow`, `:720-740`, always built; the outline only supplies act,
  scene and beat), campaign facts, locations (a move's version of a place wins, `:459-462`).
- The turn row carries `proposed_updates`, `applied_update_ids`, `outcomes` (only check results
  and shown warnings), `opening` and the current place under `placeKey` (`:483-496`).
- `LocalTurnStore.saveTurn` writes the turn (with its `recap`), the snapshot (`snapshot-<id>`,
  engine state after the turn) and the `recaps` row (`StoredRecap(summary, throughSequence)`) in
  one `applyChanges` (`local_turn_store.dart:97-121`).

### The prompt (what "uses" the memory)

`DeviceTurnEngine.prompt` (`device_turn_engine.dart:145-255`) puts in:
- `knownFacts` from `engineState.campaignFacts` (`:212-214`),
- `currentPlace`, `knownPlaces`, `hiddenPlaces` from the stored locations and the latest turn's
  place (`:163-171`, `:216-218`),
- the cast (`_cast`, `:162`, `:200-203`) and the primary NPC (none for a 0-NPC campaign),
- `TurnHistory.fromTurns(campaign, _history(...))` (`:236-237`): up to 8 latest turns quoted under
  `[Recent turns]`, older ones summarised under `[Story so far]` (`turn_history.dart:72-75`). The
  opening turn is read as `openingAction` (`device_turn_engine.dart:1058-1081`).
- Narrative: `mechanics: ''` and the narrative instructions (`:184-187`, `narrative: narrative`).

### Opening turns

`DirectTurnProvider.stream(opening: true)` (`lib/services/turns/direct_turn_provider.dart:72-98`):
with a primary NPC card greeting, it saves the greeting through `engine.save` with
`opening: OpeningSource.card` and no model call; with no NPC (or no greeting) it asks the model and
saves `OpeningSource.generated` (`:221`). An opening has an empty `player_input`.

### Facts, places and NPC state per cast shape

- Proposal JSON: `{"narration": "...", "proposals": [{"type", "updates", "reason"}]}`
  (`lib/engine/src/turn_reply.dart:205-299`, `models.dart:1137-1166`). Examples in tests:
  memory/relationship/world_fact/npc_state at `test/campaign_facts_turns_test.dart:26-87`;
  location and move at `test/current_place_turns_test.dart:29-52`; `test/support/turn_replies.dart`.
- Memory uses `character`, relationship `from`/`to`; each must match the player, the primary NPC
  or a cast NPC by ID or name, case-insensitive (`lib/engine/src/campaign_facts.dart:264-275`).
  A name matching nobody is rejected (`not a character of the campaign`); world facts need no
  character.
- 0 NPCs: `npc_state` skipped, `npc_states` table stays empty, `applied_update_ids` empty
  (proved for one turn in `test/device_turn_engine_test.dart:820-866`).
- 1 or several NPCs: `npc_state` applied to the primary NPC (`turn_resolution.dart:132-158`).
- Several NPCs: cast NPCs appear in the prompt's cast and may be named by facts; they get no NPC
  state.

### Screens and the switch

| Screen | File | Reads | Writes on open | No main NPC | Narrative |
|---|---|---|---|---|---|
| Recap flyout (kept in simple mode) | `screens/widgets/recap_flyout.dart` | `ConversationController.recap` ← `loadRecap` | stored recap rebuilt only when behind | works | works |
| Journal | `screens/journal_page.dart` | `JournalService.load` (`services/journal/journal_service.dart:115`) | no | works | rule entries shown as `narrative` (`:122-123,164`) |
| Places | `screens/places_page.dart` | `PlacesService.load` (`places_service.dart:219`) | no | works | no branch |
| Map | `screens/map_page.dart` | `PlacesService.map` (`places_service.dart:293-333`) | no (layout in memory) | works | no branch |
| NPC state | `screens/npc_state_page.dart:48-68` | `NpcStateService.load` (`npc_state_service.dart:193`) | no (director toggle on tap only) | "This campaign has no main NPC." | no branch |

- Play screen actions: `conversation_page.dart:431-515`. Simple mode returns Recap plus More with
  Campaign NPCs and Reload (`:485-492`). Advanced wide: every action as an icon (`:494-503`);
  Advanced compact: Recap, Journal and Map as icons, Places and NPC state under More (`:505-514`).
- `ResumeCampaignPage` adds a per-campaign Journal icon only with Advanced on
  (`resume_campaign_page.dart:381-388`).
- `ConversationPage.advancedFeatures` is read once when the page is pushed
  (`main.dart:242`, `:278`); the switch lives under Tools on the home (`main.dart:156-161`, `:295-300`).
- `AdvancedFeaturesStore` (`lib/services/settings/advanced_features_store.dart`) writes only the
  `advanced_features` setting with `putSetting`; it touches no campaign row. Its tests:
  `test/advanced_features_test.dart` (restart, deletion keeps it, whole-app toggling).

### Creating a simple-mode campaign in a test

- `LocalCampaignStore.createCampaign({title, premise, userCharacterId, String? primaryNpcId,
  List<String> additionalNpcIds = const [], playStyle = PlayStyle.rules, campaignType =
  CampaignType.adventure, contentLimits, openingGreeting})`
  (`lib/services/campaigns/local_campaign_store.dart:61`). It refuses additional NPCs without a
  primary and more than `maxCampaignNpcs - 1` additional NPCs. It writes one `campaigns` row.
- Construction in tests: `LocalCampaignStore(campaigns: LocalCampaignRepository(db), characters:
  LocalCharacterRepository(db), snapshots: LocalSnapshotRepository(db), settings:
  LocalSettingsRepository(db))` (`test/campaign_from_cards_test.dart:24-31`). The simple creation
  page calls it with `playStyle: PlayStyle.narrative` (asserted at `:186-262`).
- `saveCampaignRows(db, id, {campaign})` (`test/support/campaign_rows.dart:9`) writes `user-<id>`
  (Ari), `npc-<id>` (Edrin) and a campaign row; tests then edit or remove `primary_npc_id`.

## Code References

- `lib/services/turns/device_turn_engine.dart:145-255` — turn prompt (facts, places, cast, history).
- `lib/services/turns/device_turn_engine.dart:381-556` — `save`: every memory row.
- `lib/services/turns/device_turn_engine.dart:431-437` — narrative skips continuity and mechanics.
- `lib/services/turns/local_turn_store.dart:79-152` — one-transaction save; `loadRecap`.
- `lib/engine/src/turn_history.dart:18-75` — `historyTurnLimit`, budget, `[Story so far]`.
- `lib/engine/src/turn_resolution.dart:126-158` — `npc_state` skipped with no primary NPC.
- `lib/services/turns/direct_turn_provider.dart:72-98,135,221` — opening paths; checks only when
  `narrativeChecks && !opening` (and the engine asks none for narrative).
- `lib/services/turn_stream_client.dart:35-67` — direct mode recap label `'Recap'`.
- `lib/services/app_services.dart:169-177` — the app's turn stream uses `narrativeChecks: true`.
- `lib/services/npc_state/npc_state_service.dart:174-175,193-232` — `noMainNpc`, `withCampaignFacts`.
- `lib/services/places/places_service.dart:219,288-333` — list and map, positions not saved.
- `lib/services/journal/journal_service.dart:115-164` — journal join, narrative event type.
- `lib/screens/conversation_page.dart:307-419,431-515` — openers and the gated action list.
- `lib/main.dart:224-281` — services passed to play/resume in both modes.

## Architecture Documentation (test harnesses)

- **Direct-turn harness** (`test/hit_points_test.dart:274-331`; copies in
  `campaign_facts_turns_test.dart:94-145`, `current_place_turns_test.dart:61-112`,
  `narrative_play_test.dart:100-129`, `device_turn_engine_test.dart`):
  `MemoryDatabase()`, `LocalTurnStore(database, recapLabel: 'Recap')`, `EngineStateStore(database)`,
  and `DirectTurnProvider(store:, sx5: Sx5Loader(sourceUrl: ''), narrativeChecks:, openRouter:
  OpenRouterClient(keyStore: FakeKeyStore(key: 'sk-test'), httpClient: MockClient.streaming(...)))`.
  The mock decodes each request body into `requests` and returns
  `sseResponse([openRouterDelta(replies[next++]), openRouterDone])` (`test/support/sse.dart`).
  `play(provider, input, {turnId})` drains `provider.stream(TurnTrace('r'), ...)`. Prompts are read
  from `requests[i]['messages']`.
- **On-disk database** (`test/recap_storage_test.dart:23-122`, `newer_database_test.dart`,
  `engine_state_store_test.dart:673,719`, `campaign_deleter_test.dart`):
  `TestWidgetsFlutterBinding.ensureInitialized()`, `useIsolatedAppStorage(perTest: true, prefix:)`
  (`test/support/app_storage.dart:95`) mocks `path_provider` to a fresh temp folder, refuses a
  folder under real app data (#389/#391), closes and deletes it on teardown. Reopen with
  `await database.close(); database = await LocalDatabase.open();`. These run as plain `test()`.
- **Page tests**: `MaterialApp(home: JournalPage(...))` (`test/journal_test.dart:480`),
  `PlacesPage` (`places_page_test.dart:105`), `MapPage` with `MapMarker` finders
  (`map_page_test.dart:84-178`), `NpcStatePage` (`npc_state_page_test.dart:233,370`), each over a
  `MemoryDatabase` and the real service.
- **Advanced switch**: `withAdvancedFeatures([db])` (`test/support/advanced_features.dart:8`);
  `AdvancedFeaturesStore(db).set(on:)`.
- **Gate**: `pwsh -NoProfile -File tools/check.ps1` runs pub get, format, analyze and tests with
  APPDATA/XDG_DATA_HOME pointed at decoys and fails if a decoy moved (#391).

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-11-issue-432-campaign-from-cards-research.md` and its plan —
  optional primary NPC, narrative default.
- `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md` and its plan —
  hiding by the action list only.
- `thoughts/shared/plans/2026-12-11-issue-436-add-npc-cards-plan.md` — cast NPCs added during play
  join the cast, never become main NPC.
- `thoughts/shared/research/2026-12-10-issue-391-tests-delete-app-data-research.md` — isolated
  storage for tests.
- `docs/decisions/ADR-013-simple-mode.md` — point 5 (memory keeps running), consequences for
  campaigns with no primary NPC.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- `thoughts/shared/research/2026-12-11-issue-435-simple-home-research.md`
- `thoughts/shared/research/2026-12-11-issue-419-recap-flyout-research.md`

## Open Questions

1. Should the new tests drive the whole app (home → play screen → Tools) or the providers and
   pages directly?
2. Should the tests run through `TurnStreamClient`/`DirectTurnProvider` with `narrativeChecks: true`
   as the app does, or call `DeviceTurnEngine` directly?
3. Should the reopen test use widget pages on the on-disk database (which needs `runAsync`) or
   services only?
4. How many turns, and what proposal script, prove "the recap goes into the prompt"?
5. A 0-NPC campaign's facts, and memories of cast NPCs, are saved and used but shown on no screen.
   Is that in scope?
6. Is the stored recap's rebuild in `loadRecap` a "background step that only runs when its screen
   opens"?
7. Should "several NPCs" include an NPC added during play (#436)?
8. Is there any product bug to fix?
