# Testing Strategy

## Required layers

- Unit tests for rules, validation, state transitions, and beat lifecycle.
- Parser tests for Markdown, JSON, and PNG cards.
- Repair tests for missing, conflicting, and ambiguous data.
- Context assembly tests.
- Deterministic mock-LLM tests.
- API integration tests.
- Migration tests.
- Streaming and reconnect tests.
- Snapshot restore tests.
- Flutter widget and state tests.
- Engine parity tests: the device's engine against the backend's, on shared cases.
- End-to-end tests for setup, import, play, resume, adaptation, and recovery.

## Offline provider double

`app.providers.mock.MockLLMProvider` requires no API key or network access. Its default word
chunking is repeatable; tests can use `chunk_size` for fixed chunks, `fail_after_chunks` for a
mid-stream provider failure, `timeout=True` for timeout behavior, and `delay_seconds` for pacing.
Use it by assigning an instance to `app.state.llm_provider` in API tests. This keeps provider
behavior reproducible in local, web, and CI test runs.

It is also the default. An autouse fixture in `backend/tests/conftest.py` sets
`AZERPG_PROVIDER_MODE=mock` and an empty `AZERPG_OPENROUTER_API_KEY` for every test. Environment
variables take precedence over `.env`, so a real key in a developer's `.env` never reaches a test
or the network. A test that needs another mode sets the variable itself and calls
`get_settings.cache_clear()`.

Shared pytest fixtures live in `backend/tests/conftest.py`. They provide a campaign, user/NPC
characters, NPC continuity state, a versioned outline, an authoritative turn, an integrity-checked
snapshot, a mock provider, and an isolated FastAPI client. Prefer these fixtures for integration
tests so IDs, visibility, and authority relationships stay consistent across test cases.

Route tests build their setup with `backend/tests/factories.py` instead of repeating it:

- `campaign_api(provider, **fields)` creates an app, saves a player character and primary NPC, and
  creates a campaign through the API. It returns `api.app`, `api.client` and `api.id`, plus
  `api.stream_turn(...)` and `api.saved_turns()`. `make_app`, `save_characters` and
  `create_campaign` are the separate steps, for tests that need only some of them.
- `ScriptedProvider(*chunks, error=...)` replies with fixed chunks, optionally fails afterwards, and
  records every prompt. `BarrierProvider` makes concurrent requests overlap for certain.
- `parse_sse`, `streamed_narration` and `completed_turn_id` read the turn stream;
  `openrouter_delta`/`openrouter_stream` build OpenRouter replies; `png_chunk`/`png_file` build PNG
  cards.

The tools in `backend/tools/` run as standalone scripts and keep their own copies of the SSE
helpers.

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

## Engine parity

The device's engine (`client/lib/engine`) is a port of the backend's, and the backend is the
reference. `fixtures/engine` holds about 1,200 cases with the backend's answer to each, and a
description of every backend model. `backend/tests/test_engine_fixtures.py` checks that the files
are what the backend gives today; `client/test/engine/parity_test.dart` and
`schema_parity_test.dart` check the port against them. A change to engine behaviour or to a
model therefore starts in the backend: change it, run `python tools/engine_fixtures.py` from
`backend/`, and change the port until its tests pass. The format, and the few places where the port
differs on purpose, are in [fixtures/engine/README.md](../../fixtures/engine/README.md).

## Credential and transport boundaries

These tests prove the OpenRouter key goes only where it should: to OpenRouter, as an
`Authorization` header, from the server in backend mode or from the device in direct mode.

| Suite | Covers |
|---|---|
| `backend/tests/test_credential_boundaries.py` | Backend mode: missing, blank and malformed keys (rejected before any request, never echoed); TLS required in production; OpenRouter errors and transport exceptions that quote the key; timeouts and retries; two players' keys used at the same time; replaying a finished turn without a key; the mock provider as a deterministic default. |
| `client/test/credential_boundaries_test.dart` | The key stored trimmed in platform secure storage; backend mode sending it only over HTTPS or to this machine; no key header when none is stored; offline mode never reading the key or using the network; direct mode sending it only as the `Authorization` header; safe messages for failures that quote the key; a missing key failing before any request. |
| `backend/tests/test_provider_observability.py`, `client/test/client_diagnostics_test.dart` | Redaction and the log events themselves. |

Each backend test checks that the key is absent from response bodies and headers, a dump of the
database, and every log line at every level. The client tests check the diagnostic output and the
raw bytes of the local SQLite file and its side files. They use an in-process fake of OpenRouter
(`httpx.MockTransport` and `MockClient`), so no network or real key is involved.

Run them with the rest of the suites:

```sh
cd backend && python -m pytest -q tests/test_credential_boundaries.py
cd client && flutter test test/credential_boundaries_test.dart
```

They produce no files to keep. The `quality` workflow runs them as part of `pytest` and
`flutter test`. While GitHub Actions is turned off, run those two commands locally before merging.

## Release recovery smoke

`backend/tools/release_smoke.py` runs the backend in its own process against a fake OpenRouter. It covers timeouts, rejected keys, rate limits, malformed streams, disconnects, a retry, recovery, and a restart in the middle of a turn. `tests/test_release_recovery_smoke.py` runs it under `pytest`. The client-side procedure, run on the web build, is in [release-recovery-smoke.md](release-recovery-smoke.md).

## Definition of done

A change requires relevant tests, documented API or schema changes, error handling, and acceptance-criteria evidence in its pull request.
