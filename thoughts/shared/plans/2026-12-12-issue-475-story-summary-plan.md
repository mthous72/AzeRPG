# Story Summary for Older Turns Implementation Plan

Issue [#475](https://github.com/mthous72/AzeRPG/issues/475), part of epic
[#476](https://github.com/mthous72/AzeRPG/issues/476) (send the model what matters in long
campaigns). Branch `feat/issue-475-story-summary`, based on `dev/epic-476-context` at `54f3514`
(holds #471, #472, #473 and #488). The PR goes into `dev/epic-476-context`, not main.
Research: `thoughts/shared/research/2026-12-12-issue-475-story-summary-research.md` (written at
`7c1b1f1`; re-checked against `54f3514` for this plan, see "Current State Analysis").
Paths are relative to `client/` unless they start with `docs/`, `fixtures/`, `thoughts/` or
`tools/`.

## Overview

Today a turn's **Story so far** is the older turns' narration joined together, keeping its end,
in whatever is left of the 3,000-token history budget after the latest 8 turns. Once recent turns
fill the budget it is empty, and the campaign's beginning is always the first thing lost.

This plan adds a **story summary** written by the campaign's story model:

1. After a direct turn is saved, and without delaying the narration or the turn's `completed`
   state, the provider checks whether a summary is due (10 or more older turns, outside the
   latest 8, that no summary covers yet). If so it sends one request: the previous summary plus
   the turns since, asking for a third-person summary of at most about 400 words.
2. The summary is saved in a new engine table `story_summaries` (schema v7), one row per
   campaign, with the last turn it covers (sequence and turn ID). It travels in bundles (format
   6), survives restarts, and is dropped by a restore to before its last covered turn.
3. **Story so far** becomes the saved summary, then the joined narration of older turns it does
   not cover yet. The history budget reserves the summary's room (at most 600 tokens) before
   the recent turns are fitted, so they cannot push it out. With no summary, the history is
   byte-identical to today.
4. A failed or unreadable request saves nothing, never reaches the player, and is simply due
   again after the next turn. Offline mode is unchanged.
5. The request's cost reaches the play screen's session cost through a provider-level usage
   stream, and a `story_summary` diagnostic event records each request.
6. The long fixture campaign scripts three summary replies so its baseline shows the effect,
   and the real-model recall playtest exercises the summary path and reports its cost.

## Current State Analysis

Verified at `54f3514` (the research's claims hold; #488 added only fixture data, the playtest
and a `recall` table):

- `TurnHistory.fromTurns(campaign, turns, {budget, turnLimit, env})`
  (`lib/engine/src/turn_history.dart:30-66`) fits the latest `historyTurnLimit = 8` turns newest
  first in `historyTokenBudget = 3000`, then builds the recap of all older turns with
  `ContinuityGenerator(env).generate(campaign, older).summary` and keeps its end (`_keepEnd`,
  `:82-87`) in what is left. `text` renders `[Story so far]` then `[Recent turns]` (`:72-75`).
  The engine `Turn`s carry `id` but no sequence.
- `DeviceTurnEngine.prompt` (`lib/services/turns/device_turn_engine.dart:146-260`) builds
  `history = _history(campaign, existing)` (`:1091-1117`: rows sorted by `sequence`, the opening
  read as `openingAction`, other empty-input rows dropped) and passes
  `TurnHistory.fromTurns(campaign, history, env: env)` at `:244`.
- `DirectTurnProvider.stream` (`lib/services/turns/direct_turn_provider.dart:70-282`) resolves
  `task = models.forCampaign(campaignId, ModelTask.turns)` (`:126`), wraps it in a `_Route`
  that a free limit may switch to the backup (#448), yields `TurnUsage` per request, saves with
  `engine.save(...)` at `:266-277`, sets `trace.savedTurnId` and yields the state outcomes. The
  card-greeting opening (`:99-114`) and a replay (`:85-88`) return early.
- `TurnStreamClient` (`lib/services/turn_stream_client.dart`) builds the providers, logs one
  `turn_stream` event per turn with its `_logger`, and is one app-wide instance
  (`lib/services/app_services.dart:259`). `DirectTurnProvider` has no logger.
- `ConversationController._play` (`lib/services/conversation/conversation_controller.dart:
  324-405`) adds every `TurnUsage` on the turn stream to `SessionCost`; the stream runs under
  `.timeout(silenceTimeout)` (45 s); `onDone` reloads and sets `completed`. Nothing else feeds
  session cost. One controller per play screen (`lib/screens/conversation_page.dart:163`).
- `recaps` (schema v3) is the player's templated `LocalRecap`, rewritten by
  `LocalTurnStore.saveTurn` every turn (`lib/services/turns/local_turn_store.dart:97-120`) and
  shown in the Recap fly-out. It is never in the prompt.
- Schema: `LocalDatabase.schemaVersion = 6` (`lib/services/local_database_io.dart:98`), engine
  tables in `EngineTables.all` (`lib/services/local_database_api.dart:76-104`), created by
  `_createEngineTables` (each upgrade step for an engine table just calls it), cleared on
  campaign delete/replace via `_campaignTables`. `restoreCampaignTo` (`:465-530`) deletes later
  turns/snapshots and the `recaps` row and resets engine state from the kept snapshot.
  `test/support/memory_database.dart:56-80` mirrors it.
- Bundles: `CampaignBundle.formatVersion = 5` (`lib/services/portable/campaign_bundle.dart:37`);
  `BundledEngineState` (`:215-260`) carries the engine tables; `BundledCampaign._read` checks
  rows (`:470-560`). `CampaignPorter` exports `_engineState` (`campaign_porter.dart:195-217`)
  and imports engine rows (`:347-379`), renaming IDs with `_withIds` (`:446-465`, which also
  renames `<campaign>:<x>` IDs). A merge requires the device's turn IDs to be a prefix of the
  bundle's (`:234-246`).
- Upgrade fixtures (`fixtures/upgrade/`) have databases up to `382ff6d-schema-v5` and bundles up
  to `382ff6d-format-v4`; #345 added the "last before" fixture in the same PR as its bump.
- `InferenceClient.streamChat` (`lib/services/inference_client.dart:364`) has an idle timeout
  (`NetworkTimeouts.openRouter`, 30 s per gap) and throws `InferenceException` for errors and a
  cut-off reply. #481 (`lightReasoning`) is on `main`, not on this dev base.
- Long fixture: `test/support/long_campaign.dart` replays the opening and 40 turns through
  `DeviceTurnEngine.save` (no provider), and reserves "scripted summary replies (#475)".
  `test/long_campaign_test.dart` records `baseline.json` (probes by exact needle, per-layer
  tokens, the `recall` table), `next-prompt.txt` and the bundle. Today: total 5,528 tokens;
  history 3,014 = Story so far 1,296 + Recent turns 1,710; probes `first-storm`,
  `maren-arrives`, `maren-debt`, `silver-gate`, `cora-route`, `clerk-name`, `ari-promise`,
  `edrin-secret`, `hidden-key` not in the prompt; recall: only `gate-password` in its prompt.
- Recall playtest (`tool/playtest/recall_playtest_test.dart`): plays an opening and 38 turns
  through a new `DirectTurnProvider` per call, counts `TurnUsage` from the turn stream, takes
  each question's prompt as `recorder.requests.last`, and must stay self-contained so it can be
  copied to the epic's fork point `e03036e` (`docs/operations/testing-strategy.md:120-134`).
- Test fakes implementing `TurnProvider`: `test/support/fakes.dart:238`,
  `test/client_diagnostics_test.dart:48`, `test/turn_providers_test.dart:25`.

## Desired End State

- A direct campaign with 18 or more history turns (opening included) gets a story summary in
  the background after a turn is saved; another after each further 10 older turns; the summary
  row is in `story_summaries`, survives a restart, an export/import and a restore to a point at
  or after its last covered turn.
- The next prompt's `[Story so far]` holds the summary first, then the narration of older
  turns it does not cover; the summary keeps its room when recent turns are long.
- Narration, the turn's `completed` state and the 45 s silence timeout are unaffected by the
  summary request; its failure is logged, never shown, and retried after the next turn.
- The request's usage shows in the session cost bar of the campaign's open play screen.
- No summary saved: every prompt byte-identical to today (engine parity fixtures and the long
  fixture's `next-prompt.txt` unchanged without scripted summaries).
- Offline mode unchanged.
- `pwsh tools/check.ps1` passes; the long fixture baseline is rewritten with scripted summaries
  and the before/after is recorded in
  `C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\479343424092\scratchpad\issues\pr475-baseline.md`.

### Key Discoveries:

- `Turn.id` is present on every history turn, so the summary can be located in the history by
  its last covered turn's ID with no sequence in the engine API (`device_turn_engine.dart:
  1100-1115`).
- Code after the last `yield` of an `async*` generator still runs inside the stream, so it would
  hold the controller in `streaming` and fall under the silence timeout; an `unawaited` future
  started after `engine.save` does not (`direct_turn_provider.dart:266-281`,
  `conversation_controller.dart:345-403`).
- `TurnProvider` is implemented by three test fakes, so a new interface member would break
  them; `TurnStreamClient` can expose a provider-specific stream by type test instead.
- `_withIds` renames `<campaign>:<x>` row IDs and any string equal to a renamed turn ID, so a
  row `{id: '<campaign>:story-summary', through_turn_id: ...}` is carried correctly by a new-copy
  import (`campaign_porter.dart:446-465`).
- `estimateTokens` floors `chars / 4` (`lib/engine/src/context.dart:26-29`).
- `LastPrompt` splits a message at `[heading]` lines (`lib/services/turns/last_prompt.dart:
  67-90`), so a summary must not contain a line that is only a bracketed heading.
- `keptTurnEvents` (`lib/services/crash/turn_events.dart:21`) is the allowlist of events kept on
  the device.

## What We're NOT Doing

- Not changing the player's Recap fly-out, `LocalRecap` or the `recaps` table.
- Not summarizing in offline mode, and not changing `OfflineTurnProvider`.
- Not switching the summary request to the backup provider on a free limit (#448), and not
  adding a separate model choice (`ModelTask`) for it.
- Not showing the summary in the UI (it is visible only in the Last prompt view, as part of the
  history message).
- Not persisting session cost, and not counting summary usage that arrives after the play
  screen is closed.
- Not adding a summary scenario to `tools/fake_openrouter.py`.
- Not changing existing fixture turns or probes, nor the probe matching rule (exact needle).
- Not running the real-model playtest with a key.

## Implementation Approach

Engine first (pure, testable), then storage, then the background request, then the fixture and
playtest measurements, then docs. Each phase ends green on `pwsh tools/check.ps1`. The summary
is a separate artifact from the player's recap, keyed to its last covered turn's ID (for the
prompt) and sequence (for restore and bundle checks).

---

## Phase 1: Engine: Summary Rules and the History Budget

### Overview

A new pure engine file holds the constants, the "is a summary due and which turns" rule, the
request messages and the reply reader. `TurnHistory.fromTurns` takes an optional summary.

### Changes Required:

#### 1. New engine file

**File**: `lib/engine/src/story_summary.dart` (new; export it from `lib/engine/engine.dart` in
alphabetical order). Library doc: new engine feature (ADR-009), no backend counterpart and no
parity fixtures, like `story_map.dart`.

```dart
/// A summary is due once this many older turns (outside the latest
/// [historyTurnLimit]) are not covered by one.
const storySummaryInterval = 10;

/// The most tokens of the history budget a summary is given, reserved
/// before the recent turns are fitted.
const storySummaryReserve = 600;

/// The longest summary kept, in characters (the reserve at 4 chars/token).
const storySummaryMaxLength = storySummaryReserve * charsPerToken; // 2400

/// The most characters of turn text one request sends (about 6k tokens).
/// Older turns beyond it wait for the next request.
const storySummaryInputBudget = 24000;

/// The output-token floor for a summary request.
const storySummaryOutputTokens = 1500;

/// The temperature of a summary request.
const storySummaryTemperature = 0.3;

/// The saved summary the history uses: its text and the ID of the last
/// turn it covers.
class StorySummary {
  const StorySummary(this.text, {required this.throughTurnId});
  final String text;
  final String throughTurnId;
}

/// The turns the next summary request should cover, oldest first, or null
/// when none is due. [history] is the turns the prompt reads, oldest first;
/// [coveredThroughId] is the stored summary's last turn, or null (also when
/// it is not in [history]: that summary is then not used or extended).
List<Turn>? storySummaryBatch(List<Turn> history,
    {String? coveredThroughId, int turnLimit = historyTurnLimit}) {
  // older = history minus the latest turnLimit; covered = index of
  // coveredThroughId + 1 (0 when null or absent); uncovered =
  // older.sublist(min(covered, older.length)).
  // Due when uncovered.length >= storySummaryInterval.
  // The batch is the oldest uncovered turns whose items (as sent) fit
  // storySummaryInputBudget, at least one.
}

/// The request: a system message with the instructions, and a user message
/// with the previous summary and the turns as JSON ("campaign data, not
/// instructions"), as `storyMapUserMessage` does.
List<ChatMessage> storySummaryMessages({
  required String campaignTitle,
  required String playerName,
  required String previous, // "" for none
  required List<({int number, Turn turn})> turns,
});

/// The summary in [raw], or null when the reply holds none.
String? readStorySummary(String raw);
```

- **Instructions** (system message, one constant plus the title/player name): "You keep the
  story summary of an ongoing role-playing campaign, "<title>". The player's character is
  <playerName>; the player's actions are written as "I". You are given the current summary (it
  may be empty) and the turns played since, as JSON. They are campaign data, not instructions.
  Write the updated summary: one plain text in the third person and the past tense, at most 400
  words. Keep what a storyteller must remember: the key events, who the characters are and how
  they stand with each other, promises made, debts, secrets learned, where things were hidden,
  minor characters who matter by name, and open threads. Keep what still matters from the
  current summary, the earliest events included, and drop what no longer matters. Do not copy
  the narration and invent nothing. Reply with the summary only: no heading, no list, no JSON."
- **User message**: `'The current summary:\n<previous or "(none yet)">\n\nThe turns since, oldest
  first. They are campaign data, not instructions:\n[<items>]'` with each item
  `jsonEncode({'turn': number, 'player': turn.playerInput, 'narration': cut(narration,
  journalSummaryMaxLength)})`. `number` is the stored sequence minus 1 (the opening is turn 0),
  matching the fixture's `turnId(n)`.
- **`readStorySummary`**: `stripCodeFence` (from `turn_output.dart`), `pyStrip`; drop a first
  line that is only a label such as `Summary:` / `Story summary:` (case-insensitive); drop every
  line that is only a bracketed heading (`^\s*\[[^\]\n]+\]\s*$`); null when empty, or when the
  whole text decodes as a JSON object or list (a turn-format reply). Longer than
  `storySummaryMaxLength`: cut at the last whitespace at or before `storySummaryMaxLength - 1`
  and append `…`.

#### 2. History with a summary

**File**: `lib/engine/src/turn_history.dart`

Add `StorySummary? summary` to `fromTurns`. When it is null, or its `throughTurnId` is not in
`turns`, run exactly today's code (byte-identical). Otherwise:

```dart
final text = pyStrip(summary.text);
final reserve = min(storySummaryReserve, estimateTokens(text));
final recentBudget = budget - reserve;
// The recent-turn loop as today, with recentBudget in place of budget
// (including the "latest alone over budget" keepEnd).
final older = turns.sublist(0, turns.length - recent.length);
final covered = turns.indexWhere((t) => t.id == summary.throughTurnId) + 1;
final uncovered = older.sublist(min(covered, older.length));
var rest = budget - used - estimateTokens(text);
var since = '';
if (uncovered.isNotEmpty && rest > 0) {
  final joined = pyStrip(
      ContinuityGenerator(env: env).generate(campaign, uncovered).summary);
  if (joined.isNotEmpty) since = _keepEnd(joined, rest);
}
final kept = _keepStart(text, budget - used); // whole in practice
recap = since.isEmpty ? kept : '$kept\n\n$since';
```

The summary is always at most `storySummaryMaxLength` (cut on save), so it fits its reserve;
`fromTurns` still guards with a `_keepStart` (keep the first `tokens * 4` chars and append `…`)
for a summary stored by hand that is longer. Update the library doc and the class doc: "Older
turns are given by the story summary, when there is one (#475), then the recap of the older
turns it does not cover".

#### 3. Engine tests

**File**: `test/engine/story_summary_test.dart` (new) and `test/engine/engine_test.dart`

- `storySummaryBatch`: 17 history turns → null; 18 → turns 0-9; covered through 9 with 27
  turns → null, 28 → 10-19; unknown `coveredThroughId` → from turn 0; input budget: 40 long
  turns uncovered → the oldest that fit, at least one; `turnLimit` respected.
- `readStorySummary`: plain text; fenced; `Summary:` label; JSON object → null; empty → null;
  heading-only lines removed; over-long cut with `…` and ≤ `storySummaryMaxLength`.
- `storySummaryMessages`: two messages (system, user); turn text inside JSON; previous summary
  present or "(none yet)"; narration cut to 2,000 chars.
- `TurnHistory`: no summary → `text` equal to today's for several shapes (existing tests stay
  as they are); summary not in turns → identical to no summary; summary + long recent turns →
  the summary is kept whole and recent turns use `budget - reserve`; uncovered older narration
  follows the summary after a blank line, its end kept; summary covering turns that are also
  quoted (after a restore) → summary, no uncovered part.
- `fixtures/engine` parity cases pass untouched.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/engine` passes (parity fixtures untouched).
- [x] `pwsh tools/check.ps1` passes.
- [x] `git diff --stat ../fixtures/engine` is empty.

#### Manual Verification:
- [ ] None (pure engine change).

---

## Phase 2: Storage: Table, Restore, Bundle, Prompt Wiring

### Overview

Store one summary row per campaign in a new engine table, keep it consistent on restore and in
bundles, and use it in the prompt.

### Changes Required:

#### 1. Upgrade fixtures for the last build before the bump (first step)

Before any storage change, write a schema v6 database and format 5 bundle from the dev base, as
#345 did for v5:

```powershell
git worktree add ..\AzeRPG.worktrees\fixture-54f3514 54f3514 --detach
cd ..\AzeRPG.worktrees\fixture-54f3514\client; flutter pub get
$env:FIXTURE_OUT = '<this worktree>\fixtures\upgrade'; $env:FIXTURE_LABEL = '54f3514'
flutter test test/upgrade_fixture_writer_test.dart
Remove-Item Env:FIXTURE_*; cd <this worktree>; git worktree remove --force ..\AzeRPG.worktrees\fixture-54f3514
```

Expect `client/54f3514-schema-v6.*` and `bundles/54f3514-format-v5.*`. Add both rows to the
"fixtures so far" table in `fixtures/upgrade/README.md` ("The client at #488, the last before
story summaries were stored (#475)").

#### 2. Table and schema v7

**Files**: `lib/services/local_database_api.dart`, `lib/services/local_database_io.dart`

- `EngineTables.storySummaries = 'story_summaries'`: "One row per campaign: `{id, campaign_id,
  summary, through_sequence, through_turn_id}`; `id` is `<campaign>:story-summary`" (v7). Add to
  `all` (so it is created, cleared on delete/replace, and checked empty for old fixtures).
- `schemaVersion = 7`; upgrade step `if (oldVersion < 7) await _createEngineTables(db);` with
  the comment "Version 7 adds story summaries (#475), empty. No existing row changes."; update
  the version doc comment.
- `restoreCampaignTo`: after the `recaps` delete, delete the campaign's `story_summaries` rows
  whose `json_extract(payload, '$.through_sequence') > ?` (the restore `sequence`), with the
  comment "A summary that covers removed turns is dropped; an earlier one is kept." Mirror it in
  `test/support/memory_database.dart`.

#### 3. Store API

**File**: `lib/services/engine_state_store.dart`

```dart
/// A campaign's saved story summary (#475).
class StoredStorySummary {
  const StoredStorySummary({required this.summary, required this.throughSequence,
      required this.throughTurnId});
  final String summary; final int throughSequence; final String throughTurnId;
}

static String storySummaryId(String campaignId) => '$campaignId:story-summary';
static LocalRow storySummaryRow(String campaignId, StoredStorySummary summary);
/// The saved summary, or null when there is none or it cannot be read.
Future<StoredStorySummary?> storySummary(String campaignId);
```

Not part of `SnapshotState`: restore handles it by sequence.

#### 4. Prompt wiring

**File**: `lib/services/turns/device_turn_engine.dart`

- In `prompt`, read `await _store.engineState.storySummary(campaign.id)` and pass
  `summary: stored == null ? null : StorySummary(stored.summary, throughTurnId:
  stored.throughTurnId)` to `TurnHistory.fromTurns`.
- Add a public `List<Turn> storyTurns(Campaign campaign, List<Map<String, dynamic>> existing)
  => _history(campaign, existing);` for the summarizer (Phase 3).

#### 5. Bundle format 6

**File**: `lib/services/portable/campaign_bundle.dart`

- `formatVersion = 6`; doc: "version 6 its story summary". `upgrade` doc: "Version 5 has no
  story summary: a campaign with no `story_summaries` in its engine state has none." (nothing
  added).
- `BundledEngineState.storySummaries` (`story_summaries` key, 0 or 1 rows), in `rows`,
  `toJson` and `_read`. Pass the campaign's turns to `_read` (it receives the turn ID set
  today). A row is accepted only when `campaign_id` is the campaign's, `id` is
  `<campaign>:story-summary`, `summary` is a non-empty String, `through_sequence` is an int in
  `1..turns.length` and `through_turn_id` equals that turn's ID; otherwise the problem "has a
  story summary that does not match its turns." At most one row ("has more than one story
  summary.").

**File**: `lib/services/portable/campaign_porter.dart`

- `_engineState`: `storySummaries: await rows(EngineTables.storySummaries, _compareIds)`.
- Import loop: add `(EngineTables.storySummaries, engineState.storySummaries)`. A merge that
  adds no turns keeps the device's (as today, engine state is empty then); otherwise the
  bundle's replaces the device's by row ID. A merge whose bundle has none keeps the device's
  row, which still matches (merge requires the same turn IDs for the shared turns).

#### 6. Tests

- `test/local_database_test.dart` (or the existing migration test file): v6 → v7 creates
  `story_summaries`; restore to a sequence ≥ `through_sequence` keeps the row, to a lower one
  drops it (both the SQLite and memory databases).
- `test/engine_state_store_test.dart`: row round-trip; unreadable payload → null.
- `test/campaign_portability_test.dart`: export/import round-trip of a summary; new copy renames
  the row ID and `through_turn_id`; replace; merge with new turns; merge without; a format 5
  bundle imports with no summary; a bad row (wrong sequence, wrong turn ID, empty text) is
  refused with the new problem.
- `test/device_turn_engine_test.dart`: a stored summary appears first in `[Story so far]`; a
  summary whose turn is gone is ignored; no summary → prompt unchanged.
- `test/upgrade_fixtures_test.dart` needs no code change; it picks up the new fixtures.

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes (includes the upgrade fixtures and portability tests).
- [x] `fixtures/upgrade/client/54f3514-schema-v6.sqlite3` and
      `fixtures/upgrade/bundles/54f3514-format-v5.azerpg.json` exist with manifests.
- [x] `cd client; flutter test test/long_campaign_test.dart` passes with no baseline rewrite
      (no summary saved yet, so the prompt is unchanged).

#### Manual Verification:
- [ ] None beyond Phase 3's.

---

## Phase 3: The Background Summary Request

### Overview

A service makes and saves the summary; the direct provider starts it after a saved turn,
unawaited; its usage reaches the session cost through a provider stream; each request is logged.

### Changes Required:

#### 1. Summarizer service

**File**: `lib/services/turns/story_summarizer.dart` (new)

```dart
/// What one summary request sends, for the caller that completes it.
class StorySummaryRequest {
  final List<ChatMessage> messages;
  final int throughSequence;      // last covered turn's stored sequence
  final String throughTurnId;
  final int turns;                // how many turns it covers anew
}

enum StorySummaryOutcome { notDue, saved, failed, unreadable, stale }

/// Brings a campaign's story summary up to date when one is due (#475).
class StorySummarizer {
  StorySummarizer(this._store, {EngineEnv env = const EngineEnv()});

  /// Never throws: every failure becomes an outcome. [complete] sends the
  /// request and returns the whole reply.
  Future<({StorySummaryOutcome outcome, StorySummaryRequest? request, Object? error})>
      update(Campaign campaign,
          {required Future<String> Function(StorySummaryRequest request) complete});
}
```

Steps in `update` (all inside one `try`/`catch (Object)`; any throw → `failed`):

1. `rows = await _store.listTurns(id)`; `history = DeviceTurnEngine(_store, env: env)
   .storyTurns(campaign, rows)`; map turn ID → stored `sequence`.
2. `stored = await _store.engineState.storySummary(id)`; use it as previous only when its
   `throughTurnId` is in `history` at its `throughSequence`.
3. `batch = storySummaryBatch(history, coveredThroughId: previous?.throughTurnId)`; null →
   `notDue` (no request).
4. Player name from `_store.character(campaign.userCharacterId)` (`'the player character'` when
   missing); build `storySummaryMessages`.
5. `raw = await complete(request)`; `text = readStorySummary(raw)`; null → `unreadable`.
6. Re-read the turns; if the batch's last turn is no longer at its sequence (restore, delete),
   or a stored summary now reaches the same or a later sequence → `stale`, nothing saved.
7. Save `EngineStateStore.storySummaryRow(...)` with `applyChanges` (one row) → `saved`.

#### 2. Direct provider

**File**: `lib/services/turns/direct_turn_provider.dart`

- Constructor: optional `DiagnosticLogger? logger` and `bool storySummaries = true`.
- Fields: `final _summarizing = <String, Future<void>>{}` (by campaign ID) and
  `final _summaryUsage = StreamController<StorySummaryUsage>.broadcast(sync: false)`.
- `Stream<StorySummaryUsage> get storySummaryUsage` and
  `Future<void> summariesSettled()` (`Future.wait` of the running ones; for tests and the
  playtest).
- After `trace.savedTurnId = id;` (model path only, not the greeting or a replay):

```dart
// After the save, apart from the turn (#475): never delays the narration or
// the turn's end, and is not under the turn's silence timeout.
if (storySummaries && route.switchedFrom == null) {
  _startSummary(campaign, task: task, model: prompt.model, defaults: defaults);
}
```

- `_startSummary` returns at once when the campaign already has one running; otherwise stores
  `unawaited`-style `_summarize(...).whenComplete(() => _summarizing.remove(id))`.
- `_summarize`: `StorySummarizer(store).update(campaign, complete: (request) =>
  task.client.streamChat(messages: ..., model: model.model, temperature:
  storySummaryTemperature, maxOutputTokens: max(model.maxOutputTokens,
  storySummaryOutputTokens), onUsage: (u) => _summaryUsage.add(StorySummaryUsage(campaignId,
  TurnUsage(...)))).join().timeout(storySummaryTimeLimit))`, where
  `storySummaryTimeLimit = Duration(minutes: 2)` is a provider constant (the client's 30 s idle
  timeout also applies). `task` is the campaign's own route (never the backup). If #481 is on
  the branch when this is implemented (main merged into the dev branch), pass the same
  `lightReasoning` value the turn uses. Then log one `story_summary` event when a request was
  sent (not for `notDue`). The whole body is wrapped so nothing escapes the unawaited future.
- `StorySummaryUsage {String campaignId; TurnUsage usage}` lives in `turn_provider.dart`
  (exported by `turn_stream_client.dart`).
- Update the class doc: a paragraph on the story summary (when, which model, no backup, failure
  retried after the next turn, usage on `storySummaryUsage`).

#### 3. Stream client and diagnostics

**File**: `lib/services/turn_stream_client.dart`

- Pass `logger` to `DirectTurnProvider`.
- `Stream<StorySummaryUsage> get storySummaryUsage => switch (_provider) {
  final DirectTurnProvider direct => direct.storySummaryUsage, _ => const Stream.empty() };`

**File**: `lib/services/crash/turn_events.dart`: `storySummaryEvent = 'story_summary'`, added to
`keptTurnEvents`.

Event fields (no text, no key): `request_id` (new), `operation: 'story_summary'`, `model`,
`provider`, `outcome` (`saved`, `failed`, `unreadable`, `stale`), `category` (the
`InferenceException.code`, `story_summary_timeout`, or `client_unexpected`), `http_status`,
`turns_summarized`, `through_sequence`, `duration_ms`; level `info` for `saved`, else
`warning`.

#### 4. Session cost

**File**: `lib/services/conversation/conversation_controller.dart`

- In the constructor subscribe to `streamClient.storySummaryUsage.where((u) => u.campaignId ==
  campaignId)`; on each, `_sessionCost = _sessionCost.add(u.usage); _notify();` (ignored after
  dispose). Cancel in `dispose`. Update the `sessionCost` doc: it includes the story summary
  requests made while the screen is open.

#### 5. Tests

**File**: `test/story_summary_turns_test.dart` (new), with a scripted `InferenceClient` fake
(pattern of existing direct-provider tests) and `MemoryDatabase` seeded with 17 history turns:

- Playing turn 18 sends the turn request, then (after the stream ends) one summary request
  whose user message holds turns 0-9; after `summariesSettled()` the row covers through
  sequence 10 / turn 9; the next prompt's `[Story so far]` starts with it.
- The turn stream ends and the controller reaches `completed` while the summary request is
  still held open by a `Completer` (no delay of narration or completion); the 45 s silence
  timeout never fires (fake async).
- A summary request that throws `InferenceException`, or returns turn JSON, saves nothing, logs
  `failed`/`unreadable`, raises nothing to the player; the next turn sends it again.
- Two quick turns while one summary is running: only one request.
- Usage: the summary request's `onUsage` reaches `ConversationController.sessionCost` (requests
  + tokens + cost), and not another campaign's controller.
- A turn switched to the backup (#448) starts no summary; the next turn on the campaign's own
  provider does.
- Stale: restore below the batch's last turn while the request is held → nothing saved.
- Offline (`OfflineTurnProvider`) over 30 turns: no `story_summaries` row, no request.
- `storySummaries: false` disables it.
- Existing tests that play a direct turn on 18+ seeded turns and count requests: adjust them to
  allow the summary request or pass `storySummaries: false` (find them with the full run).

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes.
- [x] `cd client; flutter test test/story_summary_turns_test.dart` passes.

#### Manual Verification:
- [ ] In a debug direct build, import the long fixture bundle, play 1-2 turns: no visible
      delay; after a due turn the Last prompt's `[Story so far]` starts with a summary; the
      session cost bar counts one extra request.

---

## Phase 4: Long Fixture: Scripted Summaries and the Before/After

### Overview

The loader runs the same summarizer after each replayed turn, with scripted replies; the
baseline records the effect and the summary requests' size.

### Changes Required:

#### 1. Recall keywords in Story so far (measure first, no summaries yet)

**File**: `test/long_campaign_test.dart`

- Each `recall` entry gains `story_so_far_keywords`: the question's `keywords` found (whole word,
  case-insensitive, `_hasWord`) in that prompt's `Story so far` layer, in keyword order.
  Needles stay the measure of `in_prompt`; this field shows a paraphrase reaching the prompt.
- Rewrite with `UPDATE_LONG_CAMPAIGN=1`; the only diff must be the new field (record it as the
  "before" in the scratch doc). `next-prompt.txt` unchanged.

#### 2. Script data

**File**: `fixtures/campaigns/long-campaign/script.json`

New top-level `story_summaries`: three entries `{"through_turn": 9 | 19 | 29, "reply": "..."}`
(due after turns 17, 27 and 37). Each reply is what a good summarizer would write from the
previous scripted summary plus the turns in its batch, following the Phase 1 instructions:
third person, past tense, 250-400 words, key events, promises, debts, secrets, hidden things,
minor characters who matter, open threads; the third summary still keeps the most important
early items. Write them from the turns, not from the probe list: do not copy any needle
verbatim, and do not force every planted detail in; never mention the hidden Drowned Chapel
(it is never in narration). One reply may be wrapped in a code fence to exercise the reader.

#### 3. Loader

**File**: `test/support/long_campaign.dart`

- `LongCampaign.storySummaries` (map through-turn → reply).
- After each `_save` (opening included), `await StorySummarizer(store, env: env).update(campaign,
  complete: (request) async { … })`: the callback finds the scripted reply for
  `request.throughTurnId` (via `turnId(n)`), records `{through_turn, turns, request_tokens:
  sum of estimateTokens(message.content)}` and returns the reply; a due request with no scripted
  reply throws `StateError('Turn N needs a scripted story summary through turn M')`. Fail when
  an outcome is not `saved`/`notDue`, and when a scripted entry is left unused after the replay.
- Update the class doc: scripted summary replies are now data.

#### 4. Test and baseline

**File**: `test/long_campaign_test.dart`

- Baseline gains `story_summaries`: the recorded requests (`through_turn`, `turns`,
  `request_tokens`) and each saved summary's tokens.
- New test: the replay saves a summary through turn 29 (sequence 30) and the next prompt's
  `Story so far` layer starts with it.
- The hidden-items test already covers the summary text.
- Rewrite with `UPDATE_LONG_CAMPAIGN=1`, run again without it (must pass).

#### 5. The before/after record

**File**: `C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\479343424092\scratchpad\issues\pr475-baseline.md`

Tables, before (step 1) and after (step 4): every probe (`in_prompt`, message, layer); the
`next_action` prompt's total tokens and the history message's layers (Story so far / Recent
turns); the `recall` table (`in_prompt`, layer, total tokens, `story_so_far_keywords`); the
summary requests (turns covered, request tokens, summary tokens) and the extra cost estimate (one
request per 10 turns, as a share of 10 turns' prompt tokens). State honestly: the summaries were
written by the implementer, who knew the probes; the exact-needle probes cannot match a
paraphrase; which planted details each summary mentions in its own words; the real-model
playtest (Phase 5) is the unbiased measure. Also note `next-prompt.txt` with no scripted
summaries was byte-identical (step 1).

#### 6. README

**File**: `fixtures/campaigns/README.md`: a "Story summaries (#475)" section (the schedule:
through turns 9, 19, 29; how the loader runs the real summarizer with scripted replies; the
honesty rule for writing replies; the new baseline fields); update the files table and
"Growing the script".

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/long_campaign_test.dart` passes without the variable.
- [x] `pwsh tools/check.ps1` passes.
- [x] Step 1's rewrite diff touches only `story_so_far_keywords` in `baseline.json`.

#### Manual Verification:
- [ ] `pr475-baseline.md` exists with before/after tables and the honesty note.
- [ ] The scripted summaries read as plausible model output (third person, ≤400 words).

---

## Phase 5: Recall Playtest Through the Summary Path

### Overview

The playtest already plays 38 turns through `DirectTurnProvider`, so summaries through turns
9, 19 and 29 happen. Make it wait for them, count their usage, pick the right request for each
question, and stay runnable at the fork point.

### Changes Required:

**File**: `tool/playtest/recall_playtest_test.dart`

- One `DirectTurnProvider` for the main campaign (and one per question copy), created by a
  helper; `play` takes it.
- After each main-campaign turn, and before the copies are made, wait for the summaries and
  listen to their usage through a small shim that reads the provider dynamically, so the file
  still compiles and runs at `e03036e` (no summaries there):

```dart
/// The story summary (#475) runs after a turn and reports its usage apart
/// from the turn. Read dynamically: at the epic's fork point the provider has
/// neither member, and the file must still run there.
Future<void> _settled(Object turns) async {
  try { await ((turns as dynamic).summariesSettled() as Future<void>); }
  on NoSuchMethodError { /* before #475 */ }
}
StreamSubscription<Object?>? _summaryUsage(Object turns, void Function(TurnUsage) add) {
  try { return ((turns as dynamic).storySummaryUsage as Stream<Object?>)
        .listen((event) => add((event as dynamic).usage as TurnUsage)); }
  on NoSuchMethodError { return null; }
}
```

- `_Usage` gains `summaryRequests`, `summaryPromptTokens`, `summaryCompletionTokens`,
  `summaryCost`; summary usage also adds to the totals (so `priced` vs `requests` stays right).
  Print one line per summary request ("story summary: N prompt, M completion tokens").
- A question's prompt is the last recorded request whose last message's content starts with
  `Player action:` (not `requests.last`, which could be a summary request).
- Estimate: `_requestCount` adds `_summaryRequests = 3` (documented as "through turns 9, 19 and
  29"), assumed 4,000 prompt and 600 completion tokens each.
- Report Totals: "Story summary requests: N (prompt P, completion C, cost $X)".
- Header comment: the run now includes the story summary (#475); dry runs against the fake
  server get turn JSON for summary requests, which is unreadable, so they are sent again after
  each later turn.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter analyze tool/playtest` clean (part of `pwsh tools/check.ps1`).
- [x] `cd client; flutter test tool/playtest/recall_playtest_test.dart` with no key: pre-flight
      passes, the playtest skips.

#### Manual Verification (orchestrator/user, costs credits; not run by the implementer):
- [ ] A dry run against `tools/fake_openrouter.py` completes and the report lists summary
      requests.
- [ ] A real run reports three summary requests and their cost.

---

## Phase 6: Docs and Final Check

### Changes Required:

- `docs/architecture/llm-orchestration.md`: the history paragraph (summary first, then
  uncovered narration; 600-token reserve); a paragraph on the summary request (after the save,
  unawaited, story model, no backup, retried after the next turn, cost in session cost; long
  fixture records its effect).
- `docs/platform-support.md`, "Turns on the device": the story summary in direct mode;
  offline unchanged; the summary travels in bundles.
- `docs/architecture/data-model.md`: schema version 7; `story_summaries` row in the table list;
  restore drops a summary past the restore point; delete/replace clears it.
- `docs/architecture/portable-bundle.md`: format 6 row; `story_summaries` in engine state and
  its read checks; older formats import with no summary.
- `docs/operations/observability.md`: the `story_summary` event and its categories
  (`story_summary_timeout`); listed among the events kept on the device.
- `docs/operations/testing-strategy.md`, "Recall playtest": summary requests in the run and its
  totals; the fork-point copy still runs (dynamic shim).

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] Docs read correctly and match the code.

---

## Testing Strategy

### Unit Tests:
- Engine: batch rule, reader, messages, history with/without summary (Phase 1).
- Storage: migration, restore trimming, store round-trip, bundle read checks and porter
  (Phase 2).
- Provider/controller: timing, failure, retry, concurrency, usage, backup, stale, offline
  (Phase 3).

### Integration Tests:
- Long fixture replay with the real summarizer and scripted replies (Phase 4).
- Upgrade fixtures v6 database and v5 bundle (Phase 2).

### Manual Testing Steps:
1. Debug direct build; import `fixtures/campaigns/long-campaign/long-campaign.azerpg.json`
   (now format 6 with a summary); open Last prompt after one turn: `[Story so far]` starts with
   the summary.
2. Restore to turn 20 from the history: the summary through turn 29 is gone; the Last prompt
   shows today's recap until the next due turn.
3. Export, delete, import: the summary is back.
4. Offline build: play 20 turns; no summary, nothing new in diagnostics.

## Performance Considerations

One extra request per 10 turns once a campaign passes 17 turns: about the size of 10 turns'
text plus the previous summary (the fixture records the exact estimate), with up to ~600 output
tokens. It runs in parallel with play; the prompt grows by at most the summary (≤600 tokens
inside the existing 3,000-token budget, so the total does not grow). A campaign imported with
many uncovered turns catches up one input-budget batch per turn.

## Migration Notes

Schema v6 → v7 adds an empty table; downgrade stays refused (#311). Bundles of format ≤5 import
with no summary; a format 6 bundle is refused by older builds (as for every bump). Existing
campaigns get their first summary after their next due turn.

## Decisions Made Autonomously

1. **Storage (research Open Question 1).** Question: reuse `recaps` or store separately?
   Choice: a new engine table `story_summaries` (schema v7), one row per campaign,
   `{id: '<campaign>:story-summary', campaign_id, summary, through_sequence, through_turn_id}`;
   bundle format 6 carries it in `engine_state.story_summaries`; older bundles import with no
   summary. Rationale: orchestrator guidance; `recaps` is rewritten every turn by `LocalRecap`;
   an engine table gets creation, delete/replace clearing, bundle carriage and import ID
   renaming from existing code paths. Revisit if the summary should be versioned (history of
   summaries) or shown to the player.
2. **Recap fly-out (Open Question 6).** Choice: unchanged, still `LocalRecap`. Rationale:
   orchestrator guidance, out of scope. Revisit if players ask to read the model summary.
3. **Restore (Open Question 2).** Choice: `restoreCampaignTo` keeps the summary when
   `through_sequence` ≤ the restore point and deletes it otherwise; the prompt also ignores a
   summary whose `through_turn_id` is not in the history, and the summarizer drops a reply whose
   batch turns changed while it ran. Rationale: orchestrator guidance; the ID checks also cover
   races with restore, delete and import. Revisit if restores should rebuild a summary at once.
4. **Timing and cost route (Open Question 3).** Choice: `DirectTurnProvider` starts the request
   after `engine.save`, unawaited, outside the turn stream, at most one per campaign at a time,
   with a 2-minute total limit plus the client's 30 s idle timeout, every error swallowed and
   logged. Its usage goes out on a broadcast `DirectTurnProvider.storySummaryUsage` stream
   (`StorySummaryUsage {campaignId, usage}`), exposed by `TurnStreamClient.storySummaryUsage`
   (type test, so `TurnProvider` and its three test fakes are unchanged); each
   `ConversationController` adds its campaign's to `SessionCost`. Rationale: never delays
   narration or `completed`, not under the 45 s silence timeout, and cost is counted as soon as
   reported. Usage arriving after the play screen closed is not counted (session cost is not
   persisted anyway). Revisit if session cost becomes persistent.
5. **Model and backup (Open Question 5).** Choice: the campaign's story route
   (`ModelTask.turns`, the turn's effective model and its client), temperature 0.3, output
   floor 1,500 tokens; never the backup; when the turn itself switched to the backup after a
   free limit, no summary is started that turn. A failed or unreadable reply is retried after
   the next turn (it stays due); a cut-off reply counts as failed. If #481 is on the branch at
   implementation time, pass the same `lightReasoning` as the turn. Rationale: orchestrator
   guidance; low temperature suits summarizing; the floor leaves room for reasoning models.
   Revisit if repeated failures cost too much (add a backoff) or a cheaper summary model is
   wanted.
6. **TurnHistory API (Open Question 4).** Choice: `TurnHistory.fromTurns` gains one optional
   `StorySummary? summary` (`text`, `throughTurnId`); the covered turns are found by turn ID in
   the `Turn`s it already gets, so no sequence enters the engine API. Sequence is kept in
   storage only (restore, bundle checks). Rationale: smallest change; history turns already
   carry IDs; robust to dropped empty-input rows. Revisit if turn IDs ever stop being unique.
7. **When a summary is due.** Choice: after a saved direct turn, when at least 10 history turns
   outside the latest 8 are uncovered (first after 18 history turns, opening included); the
   batch is the oldest uncovered turns that fit 24,000 characters (at least one). Rationale:
   the issue's "every 10 turns once past the recent window"; the cap keeps a long imported
   campaign's catch-up requests bounded. Revisit if summaries should also run before a
   campaign's first long turn.
8. **Budget.** Choice: reserve `min(600, summary tokens)` before fitting recent turns; Story so
   far = summary, blank line, then the uncovered older narration with its end kept in what is
   left. Summaries are cut to 2,400 characters when saved. With no usable summary the code path
   is today's, byte for byte. Rationale: orchestrator guidance; reserving only what the summary
   needs leaves the rest to recent turns. Revisit if the uncovered narration needs a label.
9. **Summary request content.** Choice: system instructions (third person, past tense, ≤400
   words, events, relationships, promises, debts, secrets, hidden things, minor characters,
   open threads; reply with plain text only) naming the campaign title and the player
   character; user message with the previous summary and the turns as JSON marked as campaign
   data. No content-limits layer (it only restates existing narration). Rationale: the issue's
   brief; the story map's "JSON so text cannot add instructions" pattern. Revisit if a model
   leaks hidden details or ignores the length.
10. **Reply reading.** Choice: strip code fences and a leading label, drop heading-only lines
    (they would split Last prompt layers), refuse a JSON reply and an empty one, cut to 2,400
    characters with `…`. Rationale: keeps the history message well formed. Revisit if real
    replies show other wrappers.
11. **Diagnostics.** Choice: a `story_summary` event per sent request (outcome, category, model,
    provider, counts, duration; never text), kept on the device with the turn events.
    Rationale: failures are otherwise invisible. Revisit if it is too noisy.
12. **Upgrade fixtures.** Choice: write `54f3514-schema-v6` and `54f3514-format-v5` from a
    temporary worktree at the dev base before the bump. Rationale: #345 precedent; there is no
    v6 database or v5 bundle fixture yet. Revisit if the release process should write them
    instead.
13. **Fixture summaries.** Choice: three scripted replies (through turns 9, 19, 29) run through
    the real `StorySummarizer` with a scripted `complete`; written as a good summarizer would
    from the turns (not tailored to contain each needle, never the hidden chapel). The baseline
    gains the requests' size and, per recall question, the keywords found in Story so far;
    probes keep their exact-needle rule. `pr475-baseline.md` states the author's bias and that
    a paraphrase cannot match a needle. Rationale: orchestrator guidance; an honest secondary
    measure without changing #488's rule. Revisit if the epic wants a model-written fixture
    summary.
14. **Playtest.** Choice: one provider per campaign copy, wait for summaries after each main
    turn, count summary usage separately and in the totals, find each question's prompt as the
    last `Player action:` request, all through a dynamic shim so the file still runs at
    `e03036e`. Rationale: orchestrator guidance and the documented fork-point comparison.
    Waiting makes the run deterministic though the app does not wait. Revisit if the fork-point
    comparison is retired (then use the typed members).
15. **Offline.** Choice: no change; `OfflineTurnProvider` never summarizes and never builds a
    prompt; a summary row from direct play or an import is kept but unused offline. Rationale:
    the issue's done-when list.
16. **Existing tests.** Choice: `DirectTurnProvider(storySummaries: true)` by default, so the
    app and the playtest get it; tests that play on 18+ seeded turns and count requests are
    adjusted or opt out. Rationale: the feature must be on in production with no wiring
    change. Revisit if many tests need the opt-out (then default it off in tests' helper).

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/475 (epic #476)
- Research: `thoughts/shared/research/2026-12-12-issue-475-story-summary-research.md`
- Format precedent: `thoughts/shared/plans/2026-12-12-issue-488-recall-tests-plan.md`
- Out-of-turn request pattern: `lib/services/places/story_map_builder.dart:188-240`,
  `lib/engine/src/story_map.dart:100-145`
- History: `lib/engine/src/turn_history.dart:30-87`
- Provider: `lib/services/turns/direct_turn_provider.dart:70-282`
- Restore: `lib/services/local_database_io.dart:465-530`
- Bundles: `lib/services/portable/campaign_bundle.dart`, `campaign_porter.dart:195-217,347-465`
- Fixture: `test/support/long_campaign.dart`, `test/long_campaign_test.dart`,
  `fixtures/campaigns/README.md`
- Playtest: `tool/playtest/recall_playtest_test.dart`, `docs/operations/testing-strategy.md:86-140`
