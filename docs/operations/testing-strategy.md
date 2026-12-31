# Testing Strategy

## Required layers

- Unit tests for rules, validation, state transitions, and beat lifecycle.
- Parser tests for Markdown, JSON, and PNG cards.
- Repair tests for missing, conflicting, and ambiguous data.
- Context assembly tests.
- Deterministic offline-provider tests.
- Upgrade tests against data saved by earlier builds.
- Streaming and reconnect tests.
- Snapshot restore tests.
- Flutter widget and state tests.
- Engine parity tests: the device's engine against the frozen cases in `fixtures/engine`.
- End-to-end tests for setup, import, play, resume, adaptation, and recovery.

## Test support

The offline provider is deterministic and needs no key or network, so most turn and campaign
tests use it. Tests that need a model's reply use `FakeOpenRouterClient` or a `FakeTurnProvider`
(below), never the real OpenRouter.

`flutter test` is a debug build, so the app's configured provider mode is `offline` with no flag
(#438), also for a test that pumps the whole app; `client/test/provider_modes_test.dart` guards
it. Direct-mode tests construct their services with an explicit mode and a `MockClient`.

Client tests that touch the local database call `useIsolatedAppStorage()` from
`client/test/support/app_storage.dart` at the top of `main()`. It points `path_provider` at a new
temp folder for that file, then closes the shared `LocalDatabase` and deletes the folder.
`flutter test` runs files in parallel, so a file that used the shared system temp folder could
lock another file's SQLite database. Pass `perTest: true` for a fresh folder per test, and use
`pointPathProviderAt` when a test needs separate documents and app-support folders.

Test doubles that more than one client test file needs live in `client/test/support/fakes.dart`
(memory repositories and storage, `FakeKeyStore`, `FakeOpenRouterClient`, `FakeCampaignStore`, `FakeCharacterStore`,
`FakeTurnProvider`, `RecoveryProvider`), with `seedLocalCampaign` for a campaign saved on the
device. A test fakes turns with a `FakeTurnProvider` (or a subclass) and hands the page its
`client`: a real `TurnStreamClient` built with `withProvider`, so no test subclasses the client.
SSE bodies are built with `client/test/support/sse.dart`; only the SSE parser's own tests keep raw
strings. Test files import from `support/`, never from another test file.

The long fixture campaign (`fixtures/campaigns/long-campaign/`) also records, for six early
details, whether each reaches the prompt of a late question about it (its `recall` list, #488);
see `fixtures/campaigns/README.md`.

`client/test/same_dice_test.dart` plays every kind of roll and compares the results with
`fixtures/campaigns/same-dice.json`. A failure means the same turn now rolls differently. When that is
intended, run it with `UPDATE_SAME_DICE=1` and review the diff.

## Engine parity

The device's engine (`client/lib/engine`) was ported from the Python backend (ADR-009), which was
removed in #304 (ADR-010). `fixtures/engine` holds about 1,200 cases with the backend's answer to
each, and a description of every backend model; they are now frozen.
`client/test/engine/parity_test.dart` and `schema_parity_test.dart` check the engine against them.
New behaviour goes in device-only engine files with its own tests; a deliberate change to existing
behaviour edits the affected cases by hand. The format, the rules for changing it, and the few
places where the port differs on purpose are in
[fixtures/engine/README.md](../../fixtures/engine/README.md).

## Credential and transport boundaries

These tests prove the OpenRouter key goes only where it should: to OpenRouter, as an
`Authorization` header, from the device in direct mode.

| Suite | Covers |
|---|---|
| `client/test/credential_boundaries_test.dart` | The key stored trimmed in platform secure storage; an empty key refused; offline mode never reading the key or using the network; direct mode sending it only as the `Authorization` header and storing it nowhere; safe messages for failures that quote the key; a missing key failing before any request. |
| `client/test/client_diagnostics_test.dart` | Redaction and the log events themselves. |

The tests check the diagnostic output and the raw bytes of the local SQLite file and its side
files. They use an in-process fake of OpenRouter (`MockClient`), so no network or real key is
involved.

Run them on their own with:

```sh
cd client && flutter test test/credential_boundaries_test.dart
```

They produce no files to keep. `tools/check.ps1` runs them as part of `flutter test`; run it
before merging. It runs `flutter test` with `APPDATA` and `XDG_DATA_HOME` pointed at a stand-in
folder holding decoys of the data earlier builds kept, and fails if a test moved or changed one
(#391).
Only one `tools/check.ps1` gate runs at a time on a computer (#645): with several at once, the
tests that use a real SQLite database time out. A second gate waits for the first, saying every
minute which folder that one runs in; `-NoWait` makes it fail at once instead.

## Release recovery smoke

A release build in direct mode is run against `tools/fake_openrouter.py`, a fake OpenRouter that fails on purpose: timeouts, rejected keys, rate limits, malformed streams, disconnects, a retry and recovery. The procedure is in [release-recovery-smoke.md](release-recovery-smoke.md). The automated backend run it replaces was removed with the backend in #304.

## Paid playtests are stopped

By the owner's decision of 2026-12-22, don't spend money on playtest keys: don't run either
playtest below on a paid model. Dry runs against `tools/fake_openrouter.py` cost nothing. The
instructions stay for if the decision changes.

Exceptions, by the owner: `qwen/qwen4-35b-a3b` (2026-12-24) and `deepseek/deepseek-v4.1-flash-1214`
(2026-12-25) may be used for paid runs, for any issue. Any other paid run still needs the owner's
go-ahead. That includes the long-run playtest's simulated player (`AZERPG_PLAYTEST_PLAYER_MODEL`),
which is Qwen4 35B A3B unless another is named.

`client/tool/playtest/player_playtest_test.dart` has one Claude model play the user and another tell
the story, straight through the Anthropic API or through OpenRouter (owner, 2026-12-27). It refuses to send a request that
could pass its spending limit, $5 unless set. Its settings are at the top of the file.

Claude Haiku is not used in any test or playtest (owner, 2026-12-25). The playtest tools fall back to
the app's default model, DeepSeek V4.1 Flash 1214 since #1478, or name Qwen4 35B A3B themselves. Unit tests may name Haiku: they send nothing.

`client/tool/playtest/setup_features_playtest_test.dart` (#1192) counts how often the features around
a story work on a real model: the outline, a generated character, the card tools, campaign fill and
the story map. Run it before changing the default model.

## Recall playtest

`client/tool/playtest/recall_playtest_test.dart` (#488) measures whether a real model remembers
six details planted in turns 1-5 (a minor character's name, a promise, a password, a debt, an
NPC's secret, where a key was hidden) when asked about them 33-37 turns later, and whether each
answer was in the prompt sent. It plays an opening, 5 planting turns and 33 ordinary turns through
the real `DirectTurnProvider`, then asks each question on its own copy of the campaign: 45
turn requests, and the story summary requests (#475) the provider makes after due turns (three
with a model that writes them: through turns 9, 19 and 29). The playtest waits for each summary
before the next turn, and its report lists the summary requests, their tokens and cost apart in
**Totals** (they are also in the totals above them). Each question's "in prompt" check reads the
question's own turn request, not a summary request sent after it. **Totals** also counts the
facts the model pinned in the main campaign (#487), by kind and visibility, and how many
memories were pinned by their importance; the playtest pins nothing itself, and its "in prompt"
column names a `Pinned ...:` heading when the answer was a pinned fact. It costs credits, so it lives outside `client/test/`: `flutter test`, `tools/check.ps1`
and the pre-push hook never run it. It runs only by explicit path, and skips without a key.

| Variable | Meaning | Default |
|---|---|---|
| `AZERPG_PLAYTEST_KEY` | API key; without it the test is skipped | none |
| `AZERPG_PLAYTEST_PROVIDER` | `openrouter`, a built-in paid provider (`anthropic`, `openai` or `xai`, #508), or a provider ID from `assets/providers/free-providers.json` | `openrouter` |
| `AZERPG_PLAYTEST_SETUP` | `field=value;field=value` for a catalog provider's setup fields | empty |
| `AZERPG_PLAYTEST_MODEL` | model ID | the app's default model; for a paid provider, its default story model |
| `AZERPG_PLAYTEST_MAX_OUTPUT` | most output tokens per request, as a campaign's model settings can set it; raise it for reasoning models (every OpenRouter `:free` model reasons) | the app's default (2048) |
| `AZERPG_PLAYTEST_CONFIRM` | `yes` to spend; otherwise print the estimate and skip | none |
| `AZERPG_PLAYTEST_LABEL` | label in the report name | the branch, or `detached-<short sha>` |
| `AZERPG_PLAYTEST_OUT` | report folder | `../thoughts/shared/playtests` (from `client/`) |
| `AZERPG_PLAYTEST_BASE_URL` | the provider's base URL, for a fake server | none |
| `AZERPG_PLAYTEST_HISTORY` | the earlier turns' token budget and most turns to quote, as `tokens:turns` (such as `3000:16`), in place of the model's own (#1162) | the model's own |
| `AZERPG_PLAYTEST_PRESENCE` | the presence penalty on story turns, in place of the model's own (#1162) | the model's own |
| `AZERPG_PLAYTEST_REPLIES` | a file every story reply is added to as the model wrote it, one JSON line each, to see what breaks replies (#1162) | none |
| `AZERPG_PLAYTEST_REASONING` | `light`: OpenRouter is asked for minimal reasoning on story turns and story summaries, as the app does by default (#481, #499); `model`: the campaign's reasoning switch is on and the model reasons as it likes. Anything else fails the run before any request. Not supported at `e03036e`, where it is reported as unsupported and ignored | `light` |
| `AZERPG_PLAYTEST_BACKUP_PROVIDER` | a backup for story turns (#494): `openrouter`, a paid provider ID or a catalog provider ID | none (no backup) |
| `AZERPG_PLAYTEST_BACKUP_MODEL` | the backup's model ID | the backup provider's first catalog model (OpenRouter: the app's default; a paid provider: its default story model) |
| `AZERPG_PLAYTEST_BACKUP_KEY` | the backup's key; needed unless the backup is the main provider, whose key, setup and base URL it then uses | none |
| `AZERPG_PLAYTEST_BACKUP_SETUP` | `field=value;field=value` for the backup provider's setup fields | empty |
| `AZERPG_PLAYTEST_BACKUP_BASE_URL` | the backup provider's base URL, for a fake server | none |

The backup works as a campaign's backup does in the app (#448): when the main provider reports a
free limit before any narration has arrived, the turn switches once to the backup and sends the
request again there; a second limit, or a limit after narration began, fails the turn (the
playtest then tries the turn once more, on the main provider again). The switch is the app's own
code (`DirectTurnProvider` with `ModelRouter.backupOf`), with the keys from the environment in an
in-memory key store, never the device's. Story summaries (#475) never use the backup, and are
skipped after a turn that switched, as in the app. The report then names the backup, adds an
"Answered by" column to the details, a **Turns** table (every attempt's provider, model, limit and
what became of the backup), the number of switches, and each provider's requests, tokens and cost
in **Totals**. The estimate prices the backup too, as if every turn switched; only OpenRouter has
a price (its `:free` models price at $0), so other providers show tokens only.

Run it in two steps from `client/`: first without the confirm, which prints the request count,
an assumed token total and, for OpenRouter, a price from its public model list, and sends no chat
request; then with the confirm.

```powershell
$env:AZERPG_PLAYTEST_KEY = '<OpenRouter key>'
$env:AZERPG_PLAYTEST_LABEL = 'dev-epic-476'
flutter test tool/playtest/recall_playtest_test.dart      # prints the estimate, skips
$env:AZERPG_PLAYTEST_CONFIRM = 'yes'
flutter test tool/playtest/recall_playtest_test.dart      # plays and writes the report
Remove-Item Env:AZERPG_PLAYTEST_*
```

A free model with a backup: Gemma 4 31B, free on OpenRouter, backed by the same model on Google AI
Studio's free tier, with each key read from a file in the user folder:

```powershell
$env:AZERPG_PLAYTEST_KEY = (Get-Content "$env:USERPROFILE\.azerpg-playtest-key" -Raw).Trim()
$env:AZERPG_PLAYTEST_MODEL = 'google/gemma-4-31b-it:free'
$env:AZERPG_PLAYTEST_BACKUP_PROVIDER = 'google-ai-studio'
$env:AZERPG_PLAYTEST_BACKUP_MODEL = 'gemma-4-31b-it'
$env:AZERPG_PLAYTEST_BACKUP_KEY = (Get-Content "$env:USERPROFILE\.azerpg-playtest-backup-key" -Raw).Trim()
$env:AZERPG_PLAYTEST_LABEL = 'dev-epic-476-free-backup'
flutter test tool/playtest/recall_playtest_test.dart      # prints both estimates, skips
$env:AZERPG_PLAYTEST_CONFIRM = 'yes'
flutter test tool/playtest/recall_playtest_test.dart      # plays and writes the report
Remove-Item Env:AZERPG_PLAYTEST_*
```

To compare with the app before epic #476, run the same file at the epic's fork point `e03036e`
(v0.3.0) in a temporary worktree, from the repo root (`$repo`), with the key and confirm still set:

```powershell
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
```

A free dry run checks the whole flow against the fake server: start
`python tools/fake_openrouter.py --port 8765`, then set `AZERPG_PLAYTEST_KEY=sk-smoke-ok-dry`,
`AZERPG_PLAYTEST_BASE_URL=http://127.0.0.1:8765/api/v1`, `AZERPG_PLAYTEST_CONFIRM=yes` and an
`AZERPG_PLAYTEST_OUT` outside `thoughts/`. Its fixed reply recalls nothing, and it reports no
usage, so the report shows tokens only. Its reply to a story summary request is the turn's JSON,
which holds no summary, so nothing is saved and the summary is asked for again after every later
turn: a dry run sends many more summary requests than a real one. To see the backup switch, give
the main provider the key `sk-smoke-rate_limit-dry` (the fake server answers every request for it
with a 429, which is always a free limit) and a backup on the same server, for example
`AZERPG_PLAYTEST_BACKUP_PROVIDER=google-ai-studio`, `AZERPG_PLAYTEST_BACKUP_MODEL=gemma-4-31b-it`,
`AZERPG_PLAYTEST_BACKUP_KEY=sk-smoke-ok-backup` and
`AZERPG_PLAYTEST_BACKUP_BASE_URL=http://127.0.0.1:8765/api/v1`: every turn and question then
switches, and no story summary is asked for.

The file reads the provider's story summary members dynamically, so the same file still compiles
and runs at the fork point `e03036e`, whose provider has none: there it makes no summary requests.
It reads the campaign's reasoning setting (#481) the same way: the estimate and the report's
**Reasoning** row state `AZERPG_PLAYTEST_REASONING`, or that it is unsupported at that commit, and
**Totals** counts the story turn and summary requests whose body asked for light reasoning. Only
OpenRouter is asked, so requests to another provider, such as a backup's, never count.
The backup (#448) is older than the epic, so it works at the fork point too.

Each run writes `YYYY-MM-DD-recall-<label>-<model>.md` to the report folder: the run's settings
and commit, one row per detail and the totals. It never holds request bodies, headers or the key.
Per detail, "kept as a fact" says whether the campaign recorded a keyword in a fact, place or NPC
state; "in prompt" where a keyword was in the question's prompt, leaving out the player's action
and any line already in the opening's prompt (fixed instructions, such as the rules' "dice"); and
"recalled" whether the answer named it. The verdicts: `recalled`; `model miss` (in the prompt, not in the answer: a model problem);
`context miss` (not in the prompt: a context selection problem, what epic #476 works on);
`recalled without the prompt`. Runs are not deterministic, so compare checkpoints with that in
mind. Keep the questions and keywords as they are, so reports stay comparable; they match the
long fixture's `recall` list. Each question can be answered wherever the story has taken Ari and
whoever is with her (#494): Ari goes over it in her head, writes it down or tells whoever is near,
and asks no particular NPC, so a model that has moved the story away from Edrin is not scored a
miss for saying he is not there. The gate password's question still names the Silver Gate, as
the control. Reports made before #494 used the earlier wording (two questions were put to Edrin),
so compare them with that in mind.

## Campaign fill playtest

`client/tool/playtest/campaign_fill_playtest_test.dart` (#721, epic #714) runs the real
`CampaignFillGenerator`, the calls the new campaign page and the campaign settings page make,
against a real model. Scenario S1 is a one-character start: Fill in the rest from one short player
card, Expand on the filled premise, Expand on a short player-typed world rule, then Clear the
premise and fill again (only the cleared field may be refilled) and Undo. Scenario S2 is a long
card (a description of about 3,500 characters, three lorebook entries, three alternate greetings
and a first message) with ten planted details: Fill in the rest as the app sends it (since #735 the
description past the cut and the lorebook go in the card's `extra_context`), the same request with
the alternate greetings added as an `alternate_greetings` key (the recorder rewrites that one
request), and Regenerate from cards. The report scores objective
checks (fields present and valid, no protected keys, player text kept, each planted detail in the
sent prompt and in the output) and quotes every output in full for a reader to judge.

It is 7 requests (4 for S1, 3 for S2), at most 10 with the one automatic retry, about 4,000 prompt
and 600 completion tokens each: cents on a paid model, nothing on a `:free` model. Like the recall
playtest it lives outside `client/test/`, so `flutter test`, `tools/check.ps1` and the pre-push
hook never run it; it runs only by explicit path, and skips without a key or without
`AZERPG_PLAYTEST_CONFIRM=yes` (it then prints the estimate).

| Variable | Meaning | Default |
|---|---|---|
| `AZERPG_PLAYTEST_KEY` | OpenRouter key; without it the test is skipped | none |
| `AZERPG_PLAYTEST_MODEL` | model ID | the app's default model |
| `AZERPG_PLAYTEST_MAX_OUTPUT` | most output tokens per request; raise it (for example 4096) for reasoning models, every `:free` model reasons | the app's default (2048) |
| `AZERPG_PLAYTEST_CONFIRM` | `yes` to spend; otherwise print the estimate and skip | none |
| `AZERPG_PLAYTEST_OUT` | report folder | `../thoughts/shared/playtests` (from `client/`) |
| `AZERPG_PLAYTEST_BASE_URL` | OpenRouter's base URL, for a fake server | none |
| `AZERPG_PLAYTEST_ONLY` | comma-separated scenario IDs (`s1`, `s2`) | all |

From `client/` in PowerShell. The key stays in this shell's environment and is removed after:

```powershell
$env:AZERPG_PLAYTEST_KEY = (Get-Content "$env:USERPROFILE\.azerpg-playtest-key" -Raw).Trim()
flutter test tool/playtest/campaign_fill_playtest_test.dart   # prints the estimate, skips
$env:AZERPG_PLAYTEST_CONFIRM = 'yes'
flutter test tool/playtest/campaign_fill_playtest_test.dart   # paid default model
$env:AZERPG_PLAYTEST_MODEL = 'meta/muse-ember-1.1:free'
$env:AZERPG_PLAYTEST_MAX_OUTPUT = '4096'
flutter test tool/playtest/campaign_fill_playtest_test.dart   # a free model
Remove-Item Env:AZERPG_PLAYTEST_*
```

To try it without spending, run `python tools/fake_openrouter.py --port 8765` from the repo root
and set `AZERPG_PLAYTEST_KEY=sk-smoke-ok-dry`,
`AZERPG_PLAYTEST_BASE_URL=http://127.0.0.1:8765/api/v1` and a temporary `AZERPG_PLAYTEST_OUT`:
the fake's replies are not readable fills, and the report shows each as a reported failure.

Reports go to `thoughts/shared/playtests/<date>-campaign-fill-<model-slug>.md`, with a `-raw.md`
beside it holding every request and reply (no headers, key redacted). A run is one sample per
scenario, so treat it as an anecdote.

## Relationship playtest

`client/tool/playtest/relationship_playtest_test.dart` (#1141) plays a Relationship campaign for an
opening and 32 scripted turns: meeting, warmth, a slight, an argument, an apology, time apart and a
reconciliation. It reports, for each turn, the score the model proposed, the score the engine kept, the
band and the beat, and saves the raw replies for a reader to judge the rest. The settings are at the top
of the file; `AZERPG_PLAYTEST_PACE` plays another pace. `AZERPG_PLAYTEST_WARM=N` plays the script's
first two lines and then N lines meant only to warm, to count the turns to "warming" and "close"; its
reports are named `<date>-1141-relationship-<model>-<pace>-warm.md`. Results:
[2026-12-24](../../thoughts/shared/playtests/2026-12-24-1141-relationship.md) and
[2026-12-25](../../thoughts/shared/playtests/2026-12-25-1141-relationship-deepseek.md).

`client/tool/playtest/relationship_kind_playtest_test.dart` (#1146) plays short scripted scenes, with the same settings, and lists the relationship status each reply proposed beside
the one its line should bring. `AZERPG_PLAYTEST_JUDGE=yes` judges each turn as the app does (#1422), and
`AZERPG_PLAYTEST_SCENES` picks scenes: `early`, `romance` or
`friendship`; `family` and `rivalry` (#1439); `long-friendship` (#1437) gives two friends long enough to become best friends.
Results: [best friends](../../thoughts/shared/playtests/2026-12-30-1437-best-friends.md), [family and rivalry](../../thoughts/shared/playtests/2026-12-30-1439-family-rivalry-qwen4-35b.md).

`client/tool/playtest/arc_finish_playtest_test.dart` (#1436) plays a Relationship campaign with a
one-scene, two-beat outline until the finished arc offers its choice (#1156), then plays a new chapter
and open play, each on its own copy of the campaign. It takes the same settings, with the
outline judge on unless `AZERPG_PLAYTEST_JUDGE=no`. It reports whether each request told the model what
the choice calls for, and lists the new chapter's plan for a reader. Results:
[Qwen4 35B](../../thoughts/shared/playtests/2026-12-30-1436-arc-qwen-qwen4-35b-a3b.md) and
[DeepSeek V4.1 Flash](../../thoughts/shared/playtests/2026-12-30-1436-arc-deepseek-deepseek-v4.1-flash-1214.md).

`client/tool/playtest/commitments_playtest_test.dart` (#1152) plays a promise through seven turns to
its keeping, its breaking or silence, and separately asks, 41 turns after it was made, whether the
story still brings it up when its time comes. Results:
[2026-12-30](../../thoughts/shared/playtests/2026-12-30-1152-commitments.md).

## Definition of done

A change requires relevant tests, documented schema or format changes, error handling, and acceptance-criteria evidence in its pull request.
