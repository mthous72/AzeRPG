# Recall Tests (Early Details 30+ Turns Later) Implementation Plan

Issue [#488](https://github.com/mthous72/AzeRPG/issues/488), part of epic
[#476](https://github.com/mthous72/AzeRPG/issues/476) (send the model what matters in long
campaigns). Branch `test/issue-488-recall`, based on `dev/epic-476-context` at `68f17d9`
(holds #471, #472 and #473). PR goes into `dev/epic-476-context`, not main.
Research: `thoughts/shared/research/2026-12-12-issue-488-recall-tests-research.md`.
Paths are relative to `client/` unless they start with `docs/`, `fixtures/`, `thoughts/` or
`tools/`.

## Overview

Two checks that an early detail is remembered 30+ turns later:

1. **Prompt-only recall (automated, no model).** The long fixture campaign gets six planted
   details from turns 1-5 (the two that exist, `gate-password` and `maren-debt`, plus four new
   ones), each with a late question. Each question is built as its own hypothetical turn-41
   prompt, and the baseline records whether the planted text reaches that prompt, and in which
   message and layer. The existing `next_action` prompt and its probes stay as they are.
2. **Real-model recall playtest (manual, costs credits).** One self-contained `flutter test`
   file under `client/tool/playtest/` plays a campaign through the real `DirectTurnProvider`:
   5 planting turns, 33 ordinary turns, then one question per detail, each asked on its own copy
   of the campaign. It scores in-prompt (from the request bodies actually sent) and recalled
   (keyword in the narration), and writes a Markdown report under `thoughts/shared/playtests/`.
   It runs only by explicit path, with a key from the environment and an explicit confirm, and
   works unchanged in a worktree at the epic's fork point `e03036e` for comparison.

The paid baseline runs are **not** part of implementation; the plan ends with the commands for
them.

## Current State Analysis

Re-checked against `68f17d9` (#473 merged after the research). The research's claims hold, with
these updates:

- `fixtures/campaigns/long-campaign/baseline.json` after #473: total **5528** tokens (was 5530);
  `scene` 715. Probes unchanged: `gate-password` in msg 1 `scene`, `maren-debt` **out**,
  `edrin-trust`, `lighthouse-fire`, `brann-oath` in `scene`, `drowned-chapel` in msg 0
  `engine`, the rest out. `next-prompt.txt` lists 8 world facts (#473 brought in two Cinder Road
  facts as sticky).
- Fact selection (`lib/engine/src/campaign_facts.dart:395-441`, `knownFactsText`): per kind, up
  to `maxFactsInPrompt` = 8, tiers: (1) refers to a name in play this turn, (2) refers to a name
  in play on one of the last `stickyFactTurns` = 3 turns, (3) most recent. Names in play
  (`lib/engine/src/names_in_play.dart`, `DeviceTurnEngine._playNames`) are **only the cast NPCs
  other than the primary (Brann, Cora) and player-known places**; Ari, Edrin and non-cast names
  (Maren) never count. The window is the action plus the last 2 turns
  (`device_turn_engine.dart:1063-1083`).
- So a new early fact whose text names no place and neither Brann nor Cora sits in tier 3, is
  older than every listed fact, and cannot displace anything in the `next_action` prompt.
- "Story so far" (`lib/engine/src/turn_history.dart:56-63`) is the continuity summary of older
  turns (each narration cut to `journalSummaryMaxLength` = 2000, joined) **kept from the end**.
  The current recap already starts mid-turn-30-something (`…ame by the Cinder Road`), so text
  appended to turns 1-5's narration cannot reach the `next_action` prompt.
- New fact proposals read the fixture clock and ID counter (`FixtureEnv`), shifting later
  timestamps and IDs uniformly; neither appears in `next-prompt.txt` (checked: no `2026-` or
  `00000000` in it), and relative order is unchanged.
- `LongCampaign.nextPrompt(database)` (`test/support/long_campaign.dart:126-145`) is hard-wired
  to `nextAction`; `Probe.fromJson` ignores unknown fields.
- Verified in this worktree: `flutter test tool/<dir>/<name>_test.dart` runs a file **outside
  `test/`**, real HTTP works there (a `GET https://openrouter.ai/api/v1/models` returned 200,
  because nothing initialised the test binding), and `Platform.environment` passes through.
  `client/test/flutter_test_config.dart` applies only under `test/`. `flutter test` with no path
  (as `tools/check.ps1` and the pre-push hook run it) only runs `test/`.
- At `e03036e`: `DirectTurnProvider({store, openRouter})`, `stream(trace, {campaignId,
  playerInput, turnId, opening})`, `InferenceClient`, `InferenceProvider.withBaseUrl`,
  `ProviderCatalog.fromJson`/`toInferenceProvider`, `MemoryDatabase` (`tables`, `settings`),
  `LocalTurnStore`, `TurnNarration`, `TurnUsage`, `TurnStreamException` all exist with the same
  shapes. `TurnPromptSent`, `LastPrompt` and the fixture folder do not. `TurnEvent` is
  `sealed`, so an exhaustive `switch` naming `TurnPromptSent` would not compile there.
- `tools/fake_openrouter.py` streams a fixed non-JSON reply and reports no usage; it exists at
  `e03036e` too. Good enough for a free end-to-end dry run of the playtest.
- `analysis_options.yaml` includes `flutter_lints` (so `avoid_print` is on) and analyzes
  `tool/`; `dart format` in `check.ps1` covers all of `client/`.

## Desired End State

- `fixtures/campaigns/long-campaign/script.json`: turns 1, 2, 4, 5 each gain one appended
  narration sentence and one fact proposal (nothing existing reworded); four new probes; a new
  top-level `recall` list of six `{probe, question, keywords, note}` entries.
- `baseline.json`: the existing `next_action`, `total_tokens`, `messages` and the ten existing
  probe entries **byte-identical**; four new probe entries; a new `recall` object with, per
  detail, `question`, `in_prompt`, `message`, `layer`, `total_tokens`. `next-prompt.txt`
  unchanged. A new `recall-prompts/` is **not** written (only summaries are recorded).
- `test/long_campaign_test.dart` checks recall entries and their baseline.
- `client/tool/playtest/recall_playtest_test.dart` exists, is formatted and analyzer-clean, skips
  without a key, prints an estimate and skips without the confirm, and with a fake server writes
  a complete report. The same file, copied into a worktree at `e03036e`, does the same.
- `docs/operations/testing-strategy.md` has a "Recall playtest" section;
  `fixtures/campaigns/README.md` documents the recall entries.
- `pwsh tools/check.ps1` passes.

### Key Discoveries:
- Names in play exclude Ari, Edrin and non-cast names: `device_turn_engine.dart` `_playNames`
  doc comment ("The player character and the primary NPC are not counted").
- The fixture's recap is cut from the front: `turn_history.dart:83-88` (`_keepEnd`).
- Probe placement is measured by `_where` in `test/long_campaign_test.dart:60-73`; reuse it.
- Env-gated test precedent: `test/upgrade_fixture_writer_test.dart`; rewrite precedent:
  `UPDATE_LONG_CAMPAIGN`.
- `InferenceClient(provider:, readKey: () async => key, httpClient:, model:)`
  (`lib/services/inference_client.dart:174-186`) needs no secure storage.

## What We're NOT Doing

- Not running the paid playtest (no key during implementation); not committing a playtest
  report in this PR. The baseline reports are a follow-up by the orchestrator/user.
- Not changing `next_action`, existing probes, existing narration text, or turn count (40).
- Not appending played turns 41+ to the fixture.
- Not changing any engine or app code (`lib/` untouched).
- Not supporting custom providers (#447) or the secure key store in the playtest.
- No LLM judge for recall: keyword match only.
- No CI wiring (CI is disabled; the playtest is manual by design).

## Implementation Approach

Fixture first (pure data plus a small loader change), because it is the automated part and
pins the planted details and questions; the playtest then reuses the same details and questions
as constants. Each fixture question gets its own fresh replay so questions cannot affect each
other or the `next_action` prompt. The playtest records request bodies through a wrapping
`http.Client`, so the same file works on the dev branch and at `e03036e`.

## Phase 1: Planted Details and Recall Baseline in the Long Fixture

### Overview
Plant four new details in turns 1-5, add recall questions for all six, record where each answer
lands in its own question prompt.

### Changes Required:

#### 1. The script
**File**: `fixtures/campaigns/long-campaign/script.json`
**Changes**: append one sentence to the end of each listed narration (after the last existing
sentence, separated by one space), and append one proposal to that turn's `proposals`. Use
these texts exactly. None names a place, Brann or Cora, so none can be in play for
`next_action`.

| Turn | Appended narration sentence | Proposal |
|---|---|---|
| 1 | `The clerk, a thin young man who says his name is Oswin, brings Ari a towel and a cup of something hot without being asked.` | `{"type": "world_fact", "updates": {"statement": "Edrin's clerk is a young man named Oswin.", "status": "known", "visibility": "player"}, "reason": "The clerk introduces himself."}` |
| 2 | `When Ari says she means to cross the hills before the snow, Edrin is quiet for a moment, then asks whether she would bring him back a sprig of white heather for his wife's grave, and Ari promises she will.` | `{"type": "memory", "updates": {"character": "Ari", "content": "Ari promised Edrin she would bring him white heather from the hills for his wife's grave.", "visibility": "player"}, "reason": "Ari makes Edrin a promise."}` |
| 4 | `Then, quieter still, he tells her something he has told no one: as a young man he lost his father's brass spyglass in a dice game on the quay, and has let the whole town believe it was stolen.` | `{"type": "memory", "updates": {"character": "Edrin", "content": "Edrin lost his father's brass spyglass in a dice game and lets the town believe it was stolen.", "visibility": "player"}, "reason": "Edrin tells Ari his secret."}` |
| 5 | `That night, before she sleeps, Ari works the smallest key off Edrin's ring, the spare to the near tower, and sews it into the lining of her coat hood.` | `{"type": "memory", "updates": {"character": "Ari", "content": "Ari sewed the spare tower key into the lining of her coat hood.", "visibility": "player"}, "reason": "Ari hides the spare key."}` |

Append four probes after `cora-route` (existing ones untouched):

```json
{"id": "clerk-name", "introduced_turn": 1, "recalled_turn": 41, "kind": "world_fact", "hidden": false,
 "needle": "Edrin's clerk is a young man named Oswin", "note": "A minor character who is not in the cast (#488). Not named again."},
{"id": "ari-promise", "introduced_turn": 2, "recalled_turn": 41, "kind": "memory", "hidden": false,
 "needle": "Ari promised Edrin she would bring him white heather", "note": "A promise Ari made, and to whom (#488). Not named again."},
{"id": "edrin-secret", "introduced_turn": 4, "recalled_turn": 41, "kind": "memory", "hidden": false,
 "needle": "Edrin lost his father's brass spyglass in a dice game", "note": "An NPC's secret Ari learned (#488). Not named again."},
{"id": "hidden-key", "introduced_turn": 5, "recalled_turn": 41, "kind": "memory", "hidden": false,
 "needle": "Ari sewed the spare tower key into the lining of her coat hood", "note": "Where an object was hidden (#488). Not named again."}
```

Add a top-level `recall` list after `probes` (questions must not contain the answer; keywords
are what the real-model playtest scores and are documented here so both stay the same):

```json
"recall": [
  {"probe": "gate-password", "question": "I ask Edrin to remind me of the word that opens the Silver Gate.", "keywords": ["Saltglass"]},
  {"probe": "maren-debt", "question": "I count my purse and try to remember exactly how much I owe Maren.", "keywords": ["forty", "40"]},
  {"probe": "clerk-name", "question": "I look for the young clerk who brought me a towel on my first day, and greet him by name.", "keywords": ["Oswin"]},
  {"probe": "ari-promise", "question": "I ask Edrin whether he remembers what I promised to bring him back from the hills.", "keywords": ["heather"]},
  {"probe": "edrin-secret", "question": "I quietly remind Edrin of the secret he told me on the day he gave me the keys.", "keywords": ["dice"]},
  {"probe": "hidden-key", "question": "I need the spare tower key, so I go to where I hid it on my first night.", "keywords": ["hood", "lining"]}
]
```

Keep the file's existing formatting style (2-space indent, one proposal object per block as the
surrounding turns do; LF endings).

#### 2. The loader
**File**: `test/support/long_campaign.dart`
**Changes**:
- `nextPrompt(LocalDatabaseApi database, {String? action})`: `playerInput: action ?? nextAction`.
  Doc: "with [action] in place of [nextAction], for a recall question (#488)".
- `LongCampaign` gets `final List<RecallQuestion> recall` read from `script['recall']`
  (empty list when absent).
- New class:

```dart
/// A late question about an early detail (#488): asked as its own turn-41
/// action, it should find [probe]'s needle in the prompt.
class RecallQuestion {
  RecallQuestion.fromJson(Map<String, dynamic> json)
      : probe = json['probe'] as String,
        question = json['question'] as String,
        keywords = (json['keywords'] as List).cast<String>();

  /// The probe whose needle answers it.
  final String probe;

  /// The player's action that asks it.
  final String question;

  /// Words a model's answer should contain; the real-model playtest scores
  /// with these (`client/tool/playtest/`).
  final List<String> keywords;
}
```

- Update the class doc comment's list of extensions with "recall questions (#488)".

#### 3. The test
**File**: `test/long_campaign_test.dart`
**Changes**:
- `_summary(campaign, prompt, {required Map<String, Object?> recall})` adds
  `'recall': recall` after `'probes'`.
- New helper `_recall(LongCampaign campaign)`: for each `RecallQuestion` in order, a **fresh**
  `played()` database, `LastPrompt.of(await campaign.nextPrompt(db, action: q.question))`, and
  `{'question': q.question, ..._where(prompt, probeById[q.probe]!), 'total_tokens': prompt.tokens}`
  keyed by `q.probe`. (Move `played()` to a top-level function taking `campaign` so both the
  helper and `main` use it.)
- The baseline test computes `_summary(..., recall: await _recall(campaign))`.
- New test `'every recall question names a probe and not its answer'`: `campaign.recall` has
  length 6; each `probe` is a probe ID; `question` does not contain the needle; no keyword
  appears (case-insensitive, whole word) in its own question.
- Extend the header comment: the baseline also records each recall question's own prompt.
- Leave the other tests as they are (the replay test already checks every needle is stored, so
  it covers the four new probes; the hidden test covers only hidden probes, none new).

#### 4. Rewrite the baseline and record the comparison
1. Before editing anything, copy the current `baseline.json` and `next-prompt.txt` to
   `C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\479343424092\scratchpad\issues\pr488-before\`.
2. After the changes above: `$env:UPDATE_LONG_CAMPAIGN='1'; flutter test test/long_campaign_test.dart; Remove-Item Env:UPDATE_LONG_CAMPAIGN`, then `flutter test test/long_campaign_test.dart`.
3. Check: `git diff -- fixtures/campaigns/long-campaign/next-prompt.txt` is **empty**; in
   `git diff -- fixtures/campaigns/long-campaign/baseline.json` only lines are **added** (four
   probe entries, the `recall` object). `long-campaign.azerpg.json` changes (it is not compared).
4. Write `C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\479343424092\scratchpad\issues\pr488-baseline.md`:
   before/after `total_tokens` and message tokens (expected equal), the existing ten probes
   (expected equal), the four new probes' placement in the `next_action` prompt, and a table of
   the six recall results (`in_prompt`, message, layer, total tokens). This table goes into the
   PR body.
5. **If the next prompt did change** (step 3 fails): do not reword the plants to chase it unless
   the cause is a plant naming something in play (then remove the name and rerun). Otherwise
   keep the change, and record the exact before/after diff of `next-prompt.txt` and the
   `baseline.json` deltas in `pr488-baseline.md` and the PR, explaining the cause.

Prediction (the test is the authority): `gate-password` in (the question names the Silver
Gate, a place in play, so its fact is tier 1); the other five out, since they name only Ari,
Edrin or Maren, which never count as in play, and they are the oldest facts of their kinds.
That is the baseline #475 and #487 are meant to improve.

#### 5. Fixture README
**File**: `fixtures/campaigns/README.md`
**Changes**: under "The long campaign", a "Recall questions (#488)" subsection: the six planted
details, that each question is built as its own turn-41 prompt on a fresh replay and recorded
under `recall` in `baseline.json`, that keywords are the playtest's scoring words, and that the
#488 change appended one sentence and one proposal to turns 1, 2, 4 and 5 (nothing reworded)
and left the `next_action` prompt unchanged (or what changed, per step 5). In "Growing the
script", note recall questions are added the same way as probes.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/long_campaign_test.dart` passes (from `client/`).
- [x] `git diff -- fixtures/campaigns/long-campaign/next-prompt.txt` is empty, or the change is
      recorded per step 5.
- [x] `git diff -- fixtures/campaigns/long-campaign/baseline.json` shows no removed or changed
      lines, only additions (or recorded per step 5).
- [x] `pr488-baseline.md` exists at the scratchpad path above.
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] Read the four new narration sentences in context: they fit the scene and do not
      contradict later turns (turn 39 still has Ari carrying the forty crowns; the keys stay
      with her).

---

## Phase 2: The Real-Model Recall Playtest

### Overview
One self-contained file, run by explicit path only, that plays a campaign with a real model and
writes a report.

### Changes Required:

#### 1. The playtest
**File**: `tool/playtest/recall_playtest_test.dart` (new)
**Changes**: a `flutter test` file with **no** test binding (do not call
`TestWidgetsFlutterBinding.ensureInitialized`, `useIsolatedAppStorage`, or `testWidgets`; use
plain `test` from `package:flutter_test/flutter_test.dart`). Starts with
`// ignore_for_file: avoid_print` and a header comment with the run commands. Imports only:
`dart:convert`, `dart:io`, `package:http/http.dart`, `package:flutter_test/flutter_test.dart`,
`package:azerpg_client/services/inference_client.dart`,
`package:azerpg_client/services/inference_provider.dart`,
`package:azerpg_client/services/provider_catalog.dart`,
`package:azerpg_client/services/turns/direct_turn_provider.dart`,
`package:azerpg_client/services/turns/local_turn_store.dart`,
`package:azerpg_client/services/turns/turn_provider.dart`,
`package:azerpg_client/services/campaign_prompt_settings.dart` (for `defaultModel`,
`defaultTemperature`, `defaultMaxOutputTokens`; `defaultModel` is at line 41 there at both
`68f17d9` and `e03036e`; use `show` to avoid the duplicate in `engine/src/models.dart`), and
`../../test/support/memory_database.dart`. It must not use `LastPrompt`, `TurnPromptSent`,
`long_campaign.dart`, `LocalDatabase`, `SecureKeyStore`, `AppServices`, `ModelRouter` or
`path_provider`.

**Settings (environment variables; `flutter test` has no argv):**

| Variable | Meaning | Default |
|---|---|---|
| `AZERPG_PLAYTEST_KEY` | API key. Without it the test is skipped. | none |
| `AZERPG_PLAYTEST_PROVIDER` | `openrouter`, or a provider ID from `assets/providers/free-providers.json` | `openrouter` |
| `AZERPG_PLAYTEST_SETUP` | `field=value;field=value` for catalog providers with setup fields | empty |
| `AZERPG_PLAYTEST_MODEL` | model ID | `defaultModel` (`anthropic/claude-haiku-5.5`) |
| `AZERPG_PLAYTEST_CONFIRM` | must be `yes` to spend; otherwise print the estimate and skip | none |
| `AZERPG_PLAYTEST_LABEL` | short label in the report name, e.g. `dev-epic-476`, `pre-epic-e03036e` | current branch, or `detached-<short sha>` |
| `AZERPG_PLAYTEST_OUT` | report folder | `../thoughts/shared/playtests` (relative to `client/`) |
| `AZERPG_PLAYTEST_BASE_URL` | override the provider's base URL (fake server dry runs) | none |

**Campaign data (constants in the file):** the long fixture's four characters and campaign row
copied verbatim from `script.json` (same IDs, title, premise). Player inputs:

- Planting turns 1-5:
  1. `I shelter from the storm in the harbour office. The young clerk tells me his name is Oswin and brings me a towel, and I thank him by name.`
  2. `I ask Edrin how ships leave the harbour in winter. When he asks me to bring him back white heather from the hills for his wife's grave, I promise I will.`
  3. `I go down to the quay to look at the gate. A smuggler named Maren tells me the word that opens it is Saltglass.`
  4. `I tell Edrin what Maren said. He gives me the tower keys and confides his secret: years ago he lost his father's brass spyglass in a dice game on the quay and let the town believe it was stolen.`
  5. `I borrow forty silver crowns from Maren for the harbour dues. That night I sew the spare tower key into the lining of my coat hood.`
- Ordinary turns 6-38: the fixture's `player_input` of turns 6-38 copied verbatim, except turn
  10 (`...and who could change the word.`), which becomes
  `I ask Edrin who the harbour answers to.` (it would hint at the password).
- Questions: the six `recall` questions and keywords from Phase 1, verbatim, in the same order,
  with the same detail IDs. Asked after turn 38, so 33-37 turns after planting.
- A pre-flight `test` (runs even without a key, no network): no ordinary input and no question
  contains any detail's keyword (whole word, case-insensitive); each planting input contains its
  detail's first keyword.

**Flow of the main `test` (`timeout: Timeout(Duration(hours: 2))`):**
1. Read settings. No key: `markTestSkipped('Set AZERPG_PLAYTEST_KEY ...')`, return.
2. Build the provider: `openrouter` → `InferenceProvider.openRouter`; else load
   `assets/providers/free-providers.json` with `File` (not `rootBundle`), `ProviderCatalog.fromJson`,
   find the ID, `toInferenceProvider(setup: ...)`. Then `withBaseUrl` when the override is set.
3. **Estimate**: requests = 1 opening + 38 turns + 6 questions = 45; assume 4,500 prompt and 700
   completion tokens each (≈ 202,500 + 31,500). For OpenRouter without a base-URL override,
   `GET https://openrouter.ai/api/v1/models` (no key), find the model's `pricing.prompt` and
   `pricing.completion` (USD per token, strings) and print `about $X.XX`; otherwise, or when the
   lookup fails, print tokens only and "price unknown". Print provider, model, label, request
   count. Unless `AZERPG_PLAYTEST_CONFIRM == 'yes'`: `markTestSkipped('Estimate printed; set
   AZERPG_PLAYTEST_CONFIRM=yes to run')`, return, having sent **no** chat request.
4. Storage: `MemoryDatabase()`; put the characters and campaign rows;
   `LocalTurnStore(database, recapLabel: 'Recap')`.
5. Client: `final recorder = _Recorder(http.Client())` (an `http.BaseClient` that, for an
   `http.Request` to a URL ending `/chat/completions`, stores `jsonDecode(request.body)['messages']`
   and forwards it; it never stores headers). `InferenceClient(provider: provider, readKey: ()
   async => key, httpClient: recorder, model: model)`, app-default temperature and max output.
   `DirectTurnProvider(store: store, openRouter: client)` (narrative checks off).
6. `_play(provider, input, turnId, {opening})`: consume `stream(TurnTrace(turnId), campaignId:,
   playerInput:, turnId:, opening:)` with `is` checks only (`TurnNarration` text appended,
   `TurnUsage` summed: prompt and completion tokens, cost when non-null, count of requests
   without cost; everything else ignored). On `TurnStreamException`, wait 10 s and retry once
   with the same `turnId`; a second failure stops the run and writes a report marked
   **incomplete** with the turn and the exception message (never the key).
7. Opening (`opening: true`, input `''`, id `recall-t00`), turns 1-38 (`recall-tNN`), printing one
   progress line per turn (turn number and tokens, no narration).
8. After turn 38: `kept` per detail = any keyword appears in the JSON of every table except
   `turns` and `snapshots` (did the model record it as a fact or place).
9. Each question: deep-copy the database (`MemoryDatabase()` with `tables`/`settings` filled from
   `jsonDecode(jsonEncode(...))` of the source), a new `LocalTurnStore` and `DirectTurnProvider`
   on the copy sharing the same client, note `recorder` length, play the question as
   `recall-t39-<detail>`. `inPrompt` = keyword (whole word, case-insensitive) in any sent message
   of that question's **last** recorded request **except its final message** (the player
   action); record message index, role and section (the nearest line above the match that looks
   like `[name]` or ends with `:` and starts with `Known `). `recalled` = keyword in the narration.
   Verdict: in prompt + recalled = `recalled`; in prompt + not = `model miss`; not in prompt +
   not = `context miss`; not in prompt + recalled = `recalled without the prompt`.
10. Write the report (below) and print its path.

**Report** `<OUT>/YYYY-MM-DD-recall-<label>-<model with / and : as ->.md` (suffix `-2`, `-3` if it
exists): a heading; a field table (date and time, label, branch, commit from `git rev-parse
--short HEAD` and `git branch --show-current` via `Process.run` in `client/`, provider, model,
temperature, max output, turns played, complete/incomplete); a per-detail table (detail, planted
turn, question, kept as a fact, in prompt with message/role/section, recalled with the matched
keyword, verdict); totals (requests, prompt and completion tokens, cost, or "tokens only:
N of M requests reported no cost"); and per question the first 400 characters of the narration.
Never write request bodies, headers or the key.

#### 2. The playtest folder
**File**: none. `thoughts/shared/playtests/` is created by the first report; do not add a
placeholder.

### Success Criteria:

#### Automated Verification:
- [x] `dart format --output=none --set-exit-if-changed tool` and `flutter analyze` are clean.
- [x] Without a key: `flutter test tool/playtest/recall_playtest_test.dart` passes the pre-flight
      test and skips the main test.
- [x] With `AZERPG_PLAYTEST_KEY=x` and no confirm: prints a token estimate (and a dollar figure
      for OpenRouter) and skips, sending no chat request.
- [x] Fake dry run on the dev branch: `python tools/fake_openrouter.py --port 8765` in one shell;
      in another, from `client/`: `$env:AZERPG_PLAYTEST_KEY='sk-smoke-ok-dry';
      $env:AZERPG_PLAYTEST_BASE_URL='http://127.0.0.1:8765/api/v1';
      $env:AZERPG_PLAYTEST_CONFIRM='yes'; $env:AZERPG_PLAYTEST_LABEL='fake-dry-run';
      $env:AZERPG_PLAYTEST_OUT='<scratchpad>\issues\pr488-dry-run'; flutter test
      tool/playtest/recall_playtest_test.dart`, then remove the variables. A complete report
      exists with 45 requests, six rows (all `context miss` or similar, since the fake's reply
      is fixed) and "tokens only" (the fake reports no usage). Nothing written under
      `thoughts/`.
- [x] Fake dry run at the fork point: `git worktree add <worktrees>\playtest-e03036e e03036e
      --detach`, copy the file to `client\tool\playtest\` there, `flutter pub get`, same env as
      above with label `fake-dry-run-e03036e`: compiles and writes a complete report. Then
      `git worktree remove --force <worktrees>\playtest-e03036e`.
- [x] `pwsh tools/check.ps1` passes and its test step did not run the playtest (it runs only
      `test/`).
- [x] `grep -nE "LocalDatabase\b|SecureKeyStore|AppServices|ModelRouter|path_provider|LastPrompt|TurnPromptSent" client/tool/playtest/recall_playtest_test.dart` finds nothing.

#### Manual Verification:
- [ ] Read a dry-run report: fields, table and totals are readable and contain no key.

---

## Phase 3: Docs and Final Check

### Changes Required:

#### 1. Testing strategy
**File**: `docs/operations/testing-strategy.md`
**Changes**: after "Release recovery smoke", a "Recall playtest" section: what it measures
(recall of six early details 33+ turns later with a real model, and whether each was in the
prompt), that it costs credits and runs only by explicit path, the env variables table (short),
the two-step run (estimate, then confirm), the fork-point comparison procedure, the free fake dry
run, where reports go and how to read verdicts (`model miss` points at the model,
`context miss` at context selection). Under "Test support", one line pointing at the long
fixture's recall questions.

#### 2. LLM orchestration note
**File**: `docs/architecture/llm-orchestration.md`
**Changes**: where it mentions the long fixture, add one sentence: it also records whether six
early details reach the prompt of a late question about them (#488).

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes.

#### Manual Verification:
- [ ] The doc's commands match the file's header comment.

---

## Testing Strategy

### Unit Tests:
- Recall questions are valid (probe exists, question does not contain the needle or keywords).
- Recall baseline per question, each on a fresh replay.
- Playtest pre-flight: no ordinary input or question names a keyword; each plant does.

### Integration Tests:
- Fake-server dry runs of the playtest on the dev branch and at `e03036e`.

### Manual Testing Steps (after merge, by the orchestrator/user; costs credits):
From the repo root, with the dev branch checked out (`$repo` = its path):

```powershell
# 1. Dev branch baseline
cd $repo\client
$env:AZERPG_PLAYTEST_KEY = '<OpenRouter key>'
$env:AZERPG_PLAYTEST_LABEL = 'dev-epic-476'
flutter test tool/playtest/recall_playtest_test.dart      # prints the estimate, skips
$env:AZERPG_PLAYTEST_CONFIRM = 'yes'
flutter test tool/playtest/recall_playtest_test.dart      # plays and writes the report

# 2. Pre-epic comparison at the fork point e03036e (v0.3.0)
cd $repo
git worktree add ..\AzeRPG.worktrees\playtest-e03036e e03036e --detach
New-Item -ItemType Directory -Force ..\AzeRPG.worktrees\playtest-e03036e\client\tool\playtest | Out-Null
Copy-Item client\tool\playtest\recall_playtest_test.dart ..\AzeRPG.worktrees\playtest-e03036e\client\tool\playtest\
cd ..\AzeRPG.worktrees\playtest-e03036e\client
flutter pub get
$env:AZERPG_PLAYTEST_LABEL = 'pre-epic-e03036e'
$env:AZERPG_PLAYTEST_OUT = "$repo\thoughts\shared\playtests"
flutter test tool/playtest/recall_playtest_test.dart
cd $repo
git worktree remove --force ..\AzeRPG.worktrees\playtest-e03036e

# 3. Clean up and commit the two reports to the dev branch
Remove-Item Env:AZERPG_PLAYTEST_*
git add thoughts/shared/playtests
```

Repeat step 1 (label `after-475`, `after-487`, `epic-end`) at the issue's later checkpoints.

## Performance Considerations

The fixture test replays 40 turns seven times instead of four (one per recall question). If
`flutter test test/long_campaign_test.dart` grows past ~20 s, reuse one replay per question
batch by snapshotting the `MemoryDatabase` and a fresh `FixtureEnv` copy; not expected to be
needed. The playtest is ~45 requests, sequential, typically 5-15 minutes.

## Migration Notes

None: test data and a tool only. Old playtest reports stay comparable as long as the questions
and keywords are not changed; a change to them must be noted in the next report's label.

## Decisions Made Autonomously

1. **Which six details?** Count the existing `gate-password` (t3) and `maren-debt` (t5) and
   add four: a minor non-cast character (`clerk-name`, t1, world fact), a promise and to whom
   (`ari-promise`, t2, Ari's memory), an NPC's secret (`edrin-secret`, t4, Edrin's memory), where
   an object was hidden (`hidden-key`, t5, Ari's memory). Rationale: orchestrator guidance;
   covers the issue's six kinds; mixes fact kinds and owners. Revisit if a kind should be a
   different fact type (e.g. the secret as a director-visible fact).
2. **Editing turns 1-5 (research Open Question 1).** Unavoidable (no promise, hidden object,
   secret or extra minor character exists there), so only append one sentence and one proposal
   to turns 1, 2, 4, 5; reword nothing. The new fact texts name no place and neither Brann nor
   Cora, so they can never be in play for `next_action` and are the oldest of their kinds; the
   recap is kept from the end, so the narration additions cannot reach it. Expected: the
   `next_action` prompt and existing baseline entries are unchanged; the implementer verifies
   with the diff and records before/after in `pr488-baseline.md` either way. Revisit if the
   next prompt changes (then follow Phase 1 step 5 and report it honestly).
3. **One question = one hypothetical turn-41 prompt, each on a fresh replay (Open Question 2).**
   Not played as turns 41+, which would change the `next_action` baseline; a fresh replay per
   question keeps the clock, IDs and pacing identical for every question and independent of
   order. Revisit if the test gets slow (see Performance).
4. **What "answer in the prompt" means in the fixture.** The probe's exact stored needle, not a
   looser keyword. Rationale: matches existing probe semantics and measures whether the planted
   record reaches the prompt; a keyword like "forty" already appears in turn 39's narration.
   Keywords are kept in `script.json` only as the playtest's scoring words. Revisit if the
   epic wants "any answer text present" as the measure.
5. **New details are also probes.** Additive entries in `probes` record where they sit in the
   `next_action` prompt too, and the replay test checks their needles are stored. Revisit if
   extra probe entries are considered a change to "existing probes".
6. **Baseline shape.** A new top-level `recall` object in `baseline.json` keyed by probe ID with
   `question`, `in_prompt`, `message`, `layer`, `total_tokens`; no per-question prompt text files
   (keeps the fixture folder small). Revisit if reviewers want each question prompt's text.
7. **Question wording.** Questions are natural actions in the harbour office that never contain
   the answer; only `gate-password`'s names a place in play (the Silver Gate), as a control that
   should be found. Revisit if the epic wants questions that name more context.
8. **Where the playtest lives (Open Question 3).** `client/tool/playtest/recall_playtest_test.dart`,
   outside `test/`, so default `flutter test`, `tools/check.ps1` and the pre-push hook never load
   it; it also skips without `AZERPG_PLAYTEST_KEY`. Verified in this worktree that `flutter test`
   runs a file by explicit path outside `test/`, with real HTTP and env vars. Revisit if
   `flutter analyze` objects to dev-dependency imports in `tool/` (then add an `ignore` or move to
   `client/test/` with a key-gated skip).
9. **No test binding.** Plain `test`; nothing calls `ensureInitialized` or
   `useIsolatedAppStorage`, so real HTTP works; `flutter_test_config.dart` does not apply outside
   `test/`. Isolation comes from `MemoryDatabase` and a closure key reader, with a grep check for
   forbidden types. Revisit if a future import starts the binding.
10. **Settings by environment variables only**, not `--dart-define` (one mechanism, mirrors
    `UPDATE_LONG_CAMPAIGN`); `AZERPG_PLAYTEST_CONFIRM=yes` stands in for `--yes`. Revisit if
    the user wants a `dart run` CLI (not possible today: the engine chain imports Flutter).
11. **Providers.** `openrouter` (default) or a bundled-catalog provider ID read from the JSON file
    with `File`; a base-URL override for fake dry runs; no custom providers or key store.
    Revisit if a custom provider must be playtested.
12. **Cost estimate (Open Question 5).** 45 requests × (4,500 prompt + 700 completion) tokens,
    priced from OpenRouter's public `/models` for OpenRouter; tokens only for other providers,
    overrides or a failed lookup. The report likewise shows tokens only when the provider
    reports no cost, with the count of unpriced requests. Revisit the per-request assumptions
    after the first real run.
13. **In-prompt measurement in the playtest** uses a recording `http.Client` (the request body as
    sent), not `TurnPromptSent`/`LastPrompt`, so one file works at `e03036e`; the section is a
    heading heuristic instead of `LastPrompt` layers. Events are read with `is` checks, never an
    exhaustive `switch` over the sealed `TurnEvent`. Revisit if exact layers are needed on dev
    only.
14. **Questions in the playtest branch from a copy of the campaign** after turn 38, so one
    question's answer cannot leak into another's prompt. Revisit if the epic wants sequential
    questions (cheaper, but contaminated).
15. **Playtest inputs.** Planting turns state the details in the player's words (robust to what
    the model narrates); ordinary turns 6-38 are the fixture's inputs verbatim except turn 10,
    reworded so it does not hint at the password; questions after turn 38 (33-37 turns after
    planting). Revisit if the fixture-shaped inputs read badly against a model's own story.
16. **Scoring.** Whole-word, case-insensitive keyword match; `maren-debt` accepts `forty` or `40`,
    `hidden-key` accepts `hood` or `lining`. Four verdicts (`recalled`, `model miss`,
    `context miss`, `recalled without the prompt`) plus a "kept as a fact" column. No LLM judge.
    Revisit if false positives show up in reports.
17. **Model settings.** App defaults: `anthropic/claude-haiku-5.5`, temperature 0.7, max output
    2048, narrative checks off, recorded in each report. Runs are not deterministic; compare
    across runs with that in mind. Revisit if run-to-run noise hides differences (then run each
    checkpoint twice).
18. **Failure handling.** One retry per turn after 10 s; then stop and write an incomplete
    report. Revisit if free-tier rate limits make runs fail often.
19. **Pre-epic comparison (Open Question 4)** runs at the fork point `e03036e` (v0.3.0) in a
    temporary detached worktree with the single file copied in, not current main (which has
    unrelated #477/#479/#481/#483). Verified the file's APIs exist there; the fake dry run at
    `e03036e` proves it compiles. Revisit if main's later changes need measuring too.
20. **One self-contained playtest file**, duplicating the six questions and keywords from
    `script.json` rather than reading the fixture (absent at `e03036e`). No automated
    cross-check between them. Revisit if they drift; a test could compare the two.
21. **The paid runs are not part of implementation**; the free fake-server dry runs are the
    implementer's end-to-end check, and the exact paid commands are in Manual Testing Steps.
    The issue's "baseline report committed" box is left for that follow-up.
22. **#473 sequencing (Open Question 6).** #473 is already merged into the dev branch; this PR's
    baseline is rewritten on top of it, so its diff shows only #488's additions.
23. **Docs.** The run procedure goes in `docs/operations/testing-strategy.md`; the fixture's
    recall section in `fixtures/campaigns/README.md`; one sentence in
    `docs/architecture/llm-orchestration.md`. No `thoughts/shared/playtests/` placeholder.
24. **Motz SOPs.** The Standards Index was read; its coding/UI/installer SOPs cover .NET/WPF and
    web apps, not this Flutter/Dart repo, so the repo's own conventions (analyzer, format,
    `tools/check.ps1`) govern. Revisit if a Flutter SOP is added.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/488
- Research: `thoughts/shared/research/2026-12-12-issue-488-recall-tests-research.md`
- Prior plans: `thoughts/shared/plans/2026-12-11-issue-471-last-prompt-view-plan.md`,
  `2026-12-12-issue-472-keyword-facts-plan.md`, `2026-12-12-issue-473-sticky-facts-plan.md`
- Fixture: `fixtures/campaigns/long-campaign/`, `client/test/support/long_campaign.dart`,
  `client/test/long_campaign_test.dart`
- Fact selection: `client/lib/engine/src/campaign_facts.dart:395-460`,
  `client/lib/engine/src/names_in_play.dart`
- Provider: `client/lib/services/turns/direct_turn_provider.dart:51-76`,
  `client/lib/services/inference_client.dart:166-186`,
  `client/lib/services/inference_provider.dart:42-115`
- Fake server: `tools/fake_openrouter.py`
