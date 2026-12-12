---
date: 2026-12-11T16:58:55-05:00
researcher: mhouston-motzengineering
git_commit: e03036e2ae1cfaac48382ba6b934d72ad66302bc
branch: feat/issue-471-last-prompt-view
repository: AzeRPG
topic: "Issue #471: show the last turn's prompt in director mode, copy it, and add a long fixture campaign"
tags: [research, codebase, device-turn-engine, turn-prompt, turn-history, conversation-controller, conversation-page, director-mode, fixtures, crash-reports, clipboard, issue-471, epic-476]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #471, last prompt view and long fixture campaign

**Date**: 2026-12-11T16:58:55-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: e03036e2ae1cfaac48382ba6b934d72ad66302bc
**Branch**: feat/issue-471-last-prompt-view (from dev/epic-476-context, same commit as main e03036e)
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

Issue #471 (part of epic #476): in director mode, show the messages the latest story turn sent (role, layers, approximate tokens per message and in total), copy the whole prompt as text, hold it in memory only (never saved, exported or put in crash reports), and add a fixture campaign of about 40 turns whose next prompt can be rebuilt without a model, with a baseline test of which early facts are and are not in it.

## Summary

- The story prompt is built in `DeviceTurnEngine.prompt` (`client/lib/services/turns/device_turn_engine.dart:145-256`) and returned as a `DeviceTurnPrompt` (`:1141-1147`, extends `TurnPrompt` in `client/lib/engine/src/context.dart:66-75`). `TurnPrompt.text` renders it as `<role>\ncontent` blocks joined by blank lines. `estimateTokens` (`context.dart:26-29`) is chars/4, at least 1.
- Its only production caller is `DirectTurnProvider.stream` (`client/lib/services/turns/direct_turn_provider.dart:201-210`). A new `DeviceTurnEngine` is created on every `stream` call (`:87`), so it does not survive between turns. The `DirectTurnProvider` lives inside the `TurnStreamClient` (`client/lib/services/turn_stream_client.dart:49-63`). The `ConversationController` (`client/lib/services/conversation/conversation_controller.dart`) holds per-session state and is fed by the `Stream<TurnEvent>` from `streamTurnEvents`. `TurnEvent` is a sealed class, and `TurnUsage` is an existing "not shown in the story" event that the controller handles before the story switch (`conversation_controller.dart:345-360`).
- Layer headings inside messages are the lowercase `PromptLayerName` values: `[engine]`, `[sx5]`, `[campaign]`, `[character]`, `[scene]`, `[rules]` and `[safety]` (`client/lib/engine/src/models.dart:72-86`, joined at `context.dart:91-94`). The history message uses `[Story so far]` and `[Recent turns]` (`client/lib/engine/src/turn_history.dart:72-75`). The issue text writes `[Campaign]`, `[Scene]`, but the actual text has lowercase engine layer names.
- "Director mode" today is a per-campaign device setting, `DirectorModeStore` (`client/lib/services/settings/director_mode_store.dart`), switched on the Journal, NPC state, Outline review and Places screens. The play screen (`client/lib/screens/conversation_page.dart`) has no director-mode switch and no `DirectorModeStore` of its own. It gates its extra rows only on `widget.advancedFeatures` (`:583-655`).
- Crash reports, turn events and the diagnostic logger keep no prompt, narration or player text (see below). Campaign bundles export only rows and two settings keys. Nothing today holds a prompt.
- No multi-turn campaign fixture exists. `fixtures/engine/*.json` are frozen Python-parity unit cases. The nearest model for a long campaign is the `_Game` harness in `client/test/simple_mode_memory_test.dart:149-267`, which plays an opening plus 10 scripted turns through `DirectTurnProvider` against a `MockClient` and reads back each request body.

## Detailed Findings

### 1. Where the turn prompt is built

`DeviceTurnEngine.prompt({campaign, existing, playerInput, sx5Instructions, defaults, trace, check, opening})`, at `device_turn_engine.dart:145-256`, builds it in these steps:
- It reads the outline position, narrative/relationship flags, user, primary NPC, cast (`_cast`), the place map (`_placeMap`), the current place (`latestPlaceId(existing)`) and the focus place (`:156-171`).
- It calls `loadCampaignContext(...)` (`context.dart:285-357`) with these arguments:
  - `mechanics`, the hit points and conditions (`:185-199`)
  - `campaignFacts: true`
  - `cast: castText(...)`
  - `storyDetails`
  - `knownFacts: knownFactsText(await _store.engineState.campaignFacts(...), names)` (`:213-215`)
  - `locations: true`
  - `currentPlace`, `knownPlaces`, `hiddenPlaces`, `scenePlace`
  - `continuity`, `narrative`, `relationship` and `contentLimits`
- `context.turnPrompt(...)` (`context.dart:198-208`) gives these messages:
  1. `system`: `assembly.protectedText`, holding `[engine]`, `[sx5]`, `[rules]` and `[safety]`. The engine layer has the hidden places (`hiddenPlacesText`) and the scene place, in the protected instructions (`context.dart:345-346`).
  2. `user`: `assembly.contextText`, holding `[campaign]`, `[character]` and `[scene]`. The scene layer joins the scene and beat, cast, story details, known facts, current place and known places (`context.dart:321-329`).
  3. `user`: `TurnHistory.text`, holding `[Story so far]` and `[Recent turns]`. It is left out when empty.
  4. `user`: `Player action: <input>`. For an opening, `openingInstruction(...)` replaces it (`device_turn_engine.dart:243-247`).
  5. An optional `system`: `checkResultInstruction(check)`, when a narrative check was rolled (`:252-253`).
- `trace.model` is set at `:233`. `DeviceTurnPrompt.beatId` names the active beat.

So one prompt is 3 to 5 messages. Hidden places appear in message 1, which is why the issue says the held prompt can hold hidden places.

The check-decision request (`decideCheck`, `:274-` via `checkDecisionMessages`) is a separate, smaller prompt sent before the story prompt when `narrativeChecks` is on. It is not a `DeviceTurnPrompt`.

### 2. What decides which early facts reach the prompt (baseline-relevant limits)

- **History.** `TurnHistory.fromTurns` (`turn_history.dart:30-66`) quotes at most `historyTurnLimit = 8` latest turns in full, within `historyTokenBudget = 3000` tokens. The rest becomes `[Story so far]`. That recap is `ContinuityGenerator.generate(...).summary` (`client/lib/engine/src/continuity.dart:21-51`): each older turn's narration, cut to `journalSummaryMaxLength = 2000` (`models.dart:21`), joined with spaces, over at most `recapTurnLimit = 50` turns. `_keepEnd` then cuts it to the remaining budget and keeps its end with a leading ellipsis (`turn_history.dart:82-87`). In a 40-turn campaign, the earliest turns' narration falls out of `[Story so far]` first.
- `_history` (`device_turn_engine.dart:1059-`) orders the stored turns by `sequence`. It reads the opening turn as `openingAction` and leaves out other turns with no input.
- **Known facts.** `knownFactsText` (`client/lib/engine/src/campaign_facts.dart:387-419`) groups facts into memory, relationship and world-fact lists. It keeps only player-visible facts and the latest `maxFactsInPrompt = 8` of each kind, sorted by `changedAt` and then `id`. Each fact is cut to `_promptLength`. An early fact is dropped once 8 newer facts of its kind exist. A model may add `maxFactsPerTurn = 5` facts per turn (`:33`).
- **Places.** `knownPlacesText` takes the first `maxKnownPlacesInPrompt = 12` player-visible places. `hiddenPlacesText` takes the first `maxHiddenPlacesInPrompt = 8` hidden ones. Both are ordered by `placesByRelevance` (`client/lib/engine/src/location_proposals.dart:1386-1442`, constants `:23-32`): the focus place, its ancestors, children and routes, then the rest by latest change.
- **Cast.** `castText` (`client/lib/engine/src/campaign_cast.dart:82`) includes at most `maxCampaignNpcs = 6` other NPCs (`:15`).
- **Primary NPC state.** The `[character]` layer includes the primary NPC's player-visible memories, relationships and world facts, with no count cap (`context.dart:152-182`).

### 3. Flow from the prompt to the play screen

- `TurnStreamClient` (`turn_stream_client.dart:30-80`) builds one `DirectTurnProvider` (direct mode) or one `OfflineTurnProvider` (offline mode) for its lifetime. `streamTurnEvents` (`:113-`) forwards provider events and logs one `turn_stream` diagnostic event. It logs counts and fixed words only, with no content (`:155-215`).
- `DirectTurnProvider.stream` (`direct_turn_provider.dart:66-260`):
  - A card-greeting opening returns early with no model call and no prompt (`:89-111`).
  - Otherwise it runs the optional check request (`:159-198`), then `engine.prompt(...)` (`:201-210`), then `route.client.streamChat(messages: prompt.messages...)` (`:220-228`). It may resend the same prompt once to a backup provider (`:233-244`).
- `OfflineTurnProvider` (`client/lib/services/turns/offline_turn_provider.dart:57`) builds no model prompt.
- `TurnEvent` (`client/lib/services/turns/turn_provider.dart:11-85`) is sealed, with `TurnNarration`, `TurnStateOutcome` and `TurnUsage`. `TurnUsage`'s doc says "Not shown in the story". The exports are listed at `turn_stream_client.dart:19-26`. Exhaustive `switch (event)` statements exist in `conversation_controller.dart:353-359`, `test/device_turn_engine_test.dart:110` and `test/nova_style_turns_test.dart:144`.
- `ConversationController._play` (`conversation_controller.dart:317-390`):
  - It handles `TurnUsage` first, even for a turn that is no longer current, by adding it to `_sessionCost` and calling `_notify()` (`:345-351`).
  - It ignores other events from a stale run (`run != _runVersion`).
  - Session-only state, such as `_sessionCost`, lives in fields and is never saved. `_cache.savePending` saves only `{turnId, input}` (`client/lib/services/conversation/conversation_cache.dart:40, 66-88`).
- `ConversationPage` (`conversation_page.dart`):
  - It gets the controller's state through a `ListenableBuilder` (`:577`).
  - With `advanced` on, it shows `_SessionCostBar`, place, scene, character status, state outcomes and the status line (`:594-655`).
  - App-bar actions are `_PlayAction` objects (`:702-718`), shown as icons when wide and as `_MoreActions` menu groups when compact (`:553-573`). In simple mode, only Recap and More are shown (`:544-551`).
  - `RecapButton` (`client/test/support/recap.dart` drives its fly-out) is the existing in-play "view" pattern.

### 4. Director mode and advanced features

- `DirectorModeSwitch` and `DirectorOnly` are in `client/lib/screens/widgets/director_mode.dart:5-75`. The switch says it shows spoilers "for the story's director" and "Applies to this campaign on this device". `DirectorOnly` puts "Director only:" before each item, in the tertiary color, with a `visibility_off_outlined` icon.
- `DirectorModeStore` (`director_mode_store.dart:14-38`) stores the key `director_mode:<campaignId>` in settings. Its doc says "A turn's prompt is the same either way". The key is deleted by `campaign_deleter.dart:24` and is not exported.
- The services that own a `directorMode` store are `JournalService` (`client/lib/services/journal/journal_service.dart:90-94`), `NpcStateService` (`npc_state_service.dart:164-167`), `OutlineService` (`outline_service.dart:88`) and `PlacesService`.
- These screens use the switch: `journal_page.dart:124`, `npc_state_page.dart:144`, `outline_review_page.dart:570` and `places_page.dart:219`. `map_page.dart` and `place_details_page.dart` only read the setting.
- Advanced features (ADR-013) is the app-wide `services.advancedFeatures` (`client/lib/main.dart:56, 185-189, 272, 303, 342, 366, 577`). The play page receives it as `advancedFeatures` (`conversation_page.dart:61, 123`).
- ADR-006 (`docs/decisions/ADR-006-layered-system-prompt.md:33`) says director mode "may show the assembled context, layer labels, approximate token usage, and prompt version history".

### 5. Crash reports, diagnostics and export (where the prompt must not go)

- **Crash reports** (`client/lib/services/crash/crash_reports.dart`) keep `time`, `kind`, `errorType`, `library` and `frames` (`:34-112`).
  - The error message is never kept, because "it may quote a prompt" (`:30-33`).
  - Frames are cleaned of file paths and redacted (`:126-129`).
  - At most 20 reports are kept in `LocalCacheStore` under `crash_reports` (`:139-181`).
  - `CrashReporter.install()` is called at `main.dart:52`.
- **Turn events** (`client/lib/services/crash/turn_events.dart:8-34, 103`) keep the last 100 `turn_stream`, `campaign_model_changed` and `outline_generated` events, "holding no content".
- **DiagnosticLogger** (`client/lib/services/diagnostic_logger.dart:26-27, 87, 93-118`) says never to pass prompts or player text. Its `_safe` and `redact` functions are the guard.
- **Screens.** `crash_reports_page.dart` and `turn_events_page.dart` are opened from the main menu (`main.dart:415`).
- **Export.** The campaign bundle (`client/lib/services/portable/campaign_bundle.dart:31-54, 420-427`, `campaign_porter.dart:121`) exports campaign, characters, turns, snapshots, recap and engine_state, plus two settings keys. It notes that conversation history and pending turns are never exported.
- No `lastPrompt` or held-prompt symbol exists in `client/lib`.

### 6. Clipboard pattern

Every copy calls `await Clipboard.setData(ClipboardData(text: ...))`, then `if (!mounted) return;`, then `context.showMessage('... copied.')`. `showMessage` is in `client/lib/screens/widgets/messages.dart:7`.
- `crash_reports_page.dart:34-38, 100-105` uses a `TextButton.icon` with `Icons.copy`, the label "Copy report" and the key `crash-report-copy-<i>`.
- `turn_events_page.dart:36-40, 94-99` uses an `IconButton` with the tooltip "Copy turn events" and the key `turn-events-copy`. It is disabled when empty.
- `providers_page.dart:112-117` is a link-copy fallback.

### 7. Tests and fixtures today

- **`client/test/device_turn_engine_test.dart:64-128`**:
  - Setup is `MemoryDatabase()`, `LocalTurnStore(database, recapLabel: 'Recap')` and `saveCampaignRows(database, 'c')`.
  - `direct(replies, ...)` builds a `DirectTurnProvider` with `Sx5Loader(sourceUrl: '')` and `OpenRouterClient(keyStore: FakeKeyStore(key: 'sk-test'), httpClient: MockClient.streaming(...))`. The mock records each decoded request and replies with `sseResponse([openRouterDelta(..), openRouterDone])`.
  - `play(provider, input)` drains `provider.stream(TurnTrace('r'), ...)`. `contents()` lists `requests.last['messages'][*]['content']`.
- **`client/test/simple_mode_memory_test.dart`**:
  - `_Game(shape)` (`:149-267`) puts `characters` rows (Ari plus NPCs) and calls `LocalCampaignStore.fromDatabase(db).createCampaign(...)` (`:165-200`).
  - `_scriptedTurns` (`:126`) holds an opening plus 10 replies, with proposals for a location, a move, a world fact, memories and an NPC goal (`:59-109`).
  - `playThrough(db, last)` is at `:236`, `prompt(i)` at `:245` and `storySoFar(i)` at `:251`. Assertions on `game.prompt(10)` are at `:371`, `:438` and `:568`.
  - This is the existing "facts introduced early, checked in a later prompt" pattern, at 10 turns.
- No test calls `DeviceTurnEngine.prompt` directly. All tests reach it through `DirectTurnProvider` and a mock HTTP client.
- **`client/test/support/`**:
  - `campaign_rows.dart` (`saveCampaignRows`: Ari, Edrin, "Ash Coast")
  - `memory_database.dart` (in-memory `LocalDatabaseApi`)
  - `fakes.dart` (`FakeKeyStore`, `FakeTurnProvider`, `seedLocalCampaign` at `:333`)
  - `sse.dart`
  - `turn_replies.dart` (canned "nova" replies)
  - `recap.dart` (`openRecap`)
  - `advanced_features.dart` (`withAdvancedFeatures`)
  - `app_storage.dart`, `turn_stream.dart`, `model_router.dart`, `outline_replies.dart`, `story_map_reply.dart`, `png_fixtures.dart` and `sheet_builder_driver.dart`
- **`fixtures/engine/*.json`** (README) are frozen parity cases from the retired Python backend.
  - Each file has the shape `{"cases":[{name, op, input, expected}]}`. They are loaded only by Dart: `test/engine/parity_test.dart` through `runCase` in `test/engine/support.dart:12`.
  - `history.json` has cases like "twelve turns: eight quoted, four in the recap".
  - The README (`:48-54`) says new behaviour gets its own tests, not new cases.
  - No multi-turn campaign fixture exists.

### 8. How campaign data is stored (for seeding a 40-turn fixture)

- Tables are in `client/lib/services/local_database_api.dart` and are written with `db.put(table, id, map)`:
  - `characters` and `campaigns`.
  - `turns`: one row per turn, with `sequence`, `player_input`, `narration`, `proposed_updates`, `applied_update_ids`, the place key and `created_at`. `created_at` is set with `DateTime.now()` in `client/lib/services/turns/local_turn_store.dart:88-111`.
  - `EngineTables`: `npc_states`, `campaign_facts` (`{id, campaign_id, kind, owner_id, record}`), `locations` (`{id: '<campaign>:<locId>', campaign_id, location}`), `journal_entries`, `outlines` and `mechanical_states`. The recap is in `recaps`, through `LocalRecapRepository`.
- `EngineStateStore` (`client/lib/services/engine_state_store.dart`) has `saveNpcState` (`:109`), `saveCampaignFact` (`:146`), `saveLocation` (`:174`), `saveJournalEntry` (`:133`), `campaignFacts`, `locations` and `npcState`.
- There are two ways to seed facts:
  - **Played turns.** Play turns through `DirectTurnProvider` with scripted replies whose `proposals` create facts, places and moves, as `_Game` does. The engine then sets fact times and IDs.
  - **Direct rows.** Write rows directly with `saveCampaignFact` and `saveLocation`, plus `turns` rows. Then `knownFactsText` orders by each fact's `changedAt`.
- The other NPCs come from `createCampaign(additionalNpcIds: ...)`. `campaign_cast_test.dart` seeds them through a `seeded(others: [npc(...)])` helper.

## Code References

- `client/lib/services/turns/device_turn_engine.dart:145-256` - `prompt()` builds the `DeviceTurnPrompt`
- `client/lib/services/turns/device_turn_engine.dart:1141-1147` - `DeviceTurnPrompt`
- `client/lib/services/turns/device_turn_engine.dart:1059` - `_history` turns for the prompt
- `client/lib/engine/src/context.dart:22-29` - `charsPerToken`, `estimateTokens`
- `client/lib/engine/src/context.dart:38-46, 66-95` - `ChatMessage`, `TurnPrompt.text`, `ContextAssembly` layer join
- `client/lib/engine/src/context.dart:198-208, 285-357` - `turnPrompt`, `loadCampaignContext`
- `client/lib/engine/src/turn_history.dart:17-21, 30-87` - history limits and `[Story so far]` / `[Recent turns]`
- `client/lib/engine/src/continuity.dart:11, 21-51` - recap summary
- `client/lib/engine/src/campaign_facts.dart:33-36, 387-419` - `maxFactsInPrompt`, `knownFactsText`
- `client/lib/engine/src/location_proposals.dart:23-32, 1386-1442` - place caps, relevance and known or hidden text
- `client/lib/engine/src/models.dart:72-86` - `PromptLayerName`
- `client/lib/services/turns/direct_turn_provider.dart:87, 201-260` - engine per call, prompt sent and resent to the backup
- `client/lib/services/turns/turn_provider.dart:11-85` - sealed `TurnEvent`, `TurnUsage`
- `client/lib/services/turn_stream_client.dart:19-26, 49-63, 113-215` - exports, provider built once, logging without content
- `client/lib/services/conversation/conversation_controller.dart:28-160, 317-390` - session state, `_play` event handling
- `client/lib/screens/conversation_page.dart:61, 123, 490-574, 577-697, 702-751` - advanced gating, app-bar actions, body rows
- `client/lib/screens/widgets/director_mode.dart:5-75` - `DirectorModeSwitch`, `DirectorOnly`
- `client/lib/services/settings/director_mode_store.dart:14-38` - per-campaign director mode
- `client/lib/services/crash/crash_reports.dart:30-33, 105-129` - no error message kept, redaction
- `client/lib/screens/crash_reports_page.dart:34-38`, `client/lib/screens/turn_events_page.dart:36-40, 94-99` - clipboard pattern
- `client/test/simple_mode_memory_test.dart:126-267` - `_Game` scripted-campaign harness
- `client/test/device_turn_engine_test.dart:64-128` - direct-provider test setup

## Architecture Documentation

- **Engine and services split.** `client/lib/engine/src/*` are pure ports of the Python engine, pinned by `fixtures/engine` parity cases. Device-only additions (facts, places, cast, narration style) are passed into `loadCampaignContext` as text. `DeviceTurnEngine` is the service-side glue.
- **Per-turn objects.** `DeviceTurnEngine` is created per call. The long-lived objects are `TurnStreamClient` with its provider, and the `ConversationController` (one per opened campaign page).
- **Events.** Data from the provider to the controller travels only as `TurnEvent`s. `TurnUsage` is the precedent for an event the story does not show.
- **Session-only data.** Session-only data lives in controller fields (`_sessionCost`). Persisted data goes through `ConversationCache` or the database.
- **Spoilers.** Spoiler content is marked with `DirectorOnly` and gated by the per-campaign `DirectorModeStore`. Advanced-only UI is gated by `advancedFeatures`.
- **Diagnostics.** Diagnostics hold counts and fixed words only. The rule is stated in the logger, crash report and turn event docs.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-11-issue-437-simple-mode-memory-research.md` covers the simple-mode memory work that produced the `_Game` harness.
- Location research and plans (`thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md` and `thoughts/shared/plans/2026-12-10-issue-347-current-location-plan.md`) document why hidden places go only in the protected engine layer.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-437-simple-mode-memory-research.md`
- `thoughts/shared/research/2026-12-10-issue-355-map-from-history-research.md`

## Open Questions

1. **Gate.** Does "director mode" mean the per-campaign `DirectorModeStore` switch, which the play screen has no switch or store for today, or only `advancedFeatures`? The issue says "In director mode (Advanced features on)".
2. **Where the prompt is held.** The engine is recreated per turn (`direct_turn_provider.dart:87`). The prompt must be kept on the provider or `TurnStreamClient`, or travel as a new `TurnEvent` subtype to the `ConversationController`. A new sealed subtype touches the exhaustive switches in the controller and two tests.
3. **Which prompt counts as "last".** The candidates are:
   - the story prompt only, or also the check-decision request
   - the prompt of a turn that failed or was cancelled
   - the prompt resent to a backup provider
   - a card-greeting opening, which sends no prompt
   - offline mode, which sends no prompt

   Should the view keep the last prompt when a turn fails?
4. **Layer display.** The text holds lowercase `[engine]`, `[campaign]` and so on, not `[Campaign]`. Should the view split each message on these headings to show per-layer tokens, or show the message text as is?
5. **Hidden places.** Should the view mark the hidden places in the system message as director-only, or show the whole prompt as one director-only block?
6. **Fixture form.** Should the 40-turn campaign be a Dart test-support builder (like `_Game`, played through a mocked provider) or a JSON file under `fixtures/`? The `fixtures/engine` README asks that new behaviour not be added as parity cases. It should also be decided whether the fixture uses played turns (engine-set times and IDs) or direct rows, which need fixed `changedAt` and `created_at` values for a stable baseline. `LocalTurnStore` uses `DateTime.now()`.
7. **Manual checks.** How should the fixture be loaded in the running app? An importable `.azerpg.json` bundle is one option, a debug-only seed is another.
8. **Token baseline.** Should the baseline test pin exact token counts, which break on any wording change, or only which facts are in or out of the prompt?
