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

## Release recovery smoke

A release build in direct mode is run against `tools/fake_openrouter.py`, a fake OpenRouter that fails on purpose: timeouts, rejected keys, rate limits, malformed streams, disconnects, a retry and recovery. The procedure is in [release-recovery-smoke.md](release-recovery-smoke.md). The automated backend run it replaces was removed with the backend in #304.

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
| `AZERPG_PLAYTEST_PROVIDER` | `openrouter`, or a provider ID from `assets/providers/free-providers.json` | `openrouter` |
| `AZERPG_PLAYTEST_SETUP` | `field=value;field=value` for a catalog provider's setup fields | empty |
| `AZERPG_PLAYTEST_MODEL` | model ID | the app's default model |
| `AZERPG_PLAYTEST_CONFIRM` | `yes` to spend; otherwise print the estimate and skip | none |
| `AZERPG_PLAYTEST_LABEL` | label in the report name | the branch, or `detached-<short sha>` |
| `AZERPG_PLAYTEST_OUT` | report folder | `../thoughts/shared/playtests` (from `client/`) |
| `AZERPG_PLAYTEST_BASE_URL` | the provider's base URL, for a fake server | none |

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
turn: a dry run sends many more summary requests than a real one.

The file reads the provider's story summary members dynamically, so the same file still compiles
and runs at the fork point `e03036e`, whose provider has none: there it makes no summary requests.

Each run writes `YYYY-MM-DD-recall-<label>-<model>.md` to the report folder: the run's settings
and commit, one row per detail and the totals. It never holds request bodies, headers or the key.
Per detail, "kept as a fact" says whether the campaign recorded a keyword in a fact, place or NPC
state; "in prompt" where a keyword was in the question's prompt, leaving out the player's action
and any line already in the opening's prompt (fixed instructions, such as the rules' "dice"); and
"recalled" whether the answer named it. The verdicts: `recalled`; `model miss` (in the prompt, not in the answer: a model problem);
`context miss` (not in the prompt: a context selection problem, what epic #476 works on);
`recalled without the prompt`. Runs are not deterministic, so compare checkpoints with that in
mind. Keep the questions and keywords as they are, so reports stay comparable; they match the
long fixture's `recall` list.

## Definition of done

A change requires relevant tests, documented schema or format changes, error handling, and acceptance-criteria evidence in its pull request.
