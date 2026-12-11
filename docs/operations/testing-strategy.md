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

## Definition of done

A change requires relevant tests, documented schema or format changes, error handling, and acceptance-criteria evidence in its pull request.
