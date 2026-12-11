---
date: 2026-12-11T12:07:45-05:00
researcher: mhouston-motzengineering
git_commit: 8ef692e5be1e2c89c7375fd0a5c175f13fc15ca9
branch: feat/issue-438-direct-mode-default
repository: mthous72/AzeRPG
topic: "Issue #438: release builds use direct mode by default — how the provider mode is chosen today"
tags: [research, codebase, provider-mode, release, check-ps1, build, tests, simple-mode, issue-438]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #438 — how the provider mode is chosen for builds, tests and releases

**Date**: 2026-12-11T12:07:45-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 8ef692e5be1e2c89c7375fd0a5c175f13fc15ca9 (main after #437, PR #456)
**Branch**: feat/issue-438-direct-mode-default
**Repository**: mthous72/AzeRPG

## Research Question

Issue #438 (epic #440, Simple mode): "A release build made with no extra flags runs in direct
mode", while "`flutter test` still runs offline" with no network. Document how the provider mode
is chosen today: `services/provider_mode.dart`, `main.dart`/`AppServices.configured`,
`tools/check.ps1` (quality gate and `-Release`), the other build paths (`tools/build_linux.sh`,
`.github/workflows/`, docs commands), how unit and integration tests select a mode, the test
isolation (decoy) setup, and the docs that describe the modes. Also note what the open epic #449
(free inference providers, #442–#448) plans to touch in the same area.

## Summary

- The mode is a compile-time define, `AZERPG_PROVIDER_MODE`, read once into
  `configuredProviderMode` with `defaultValue: 'offline'` (`client/lib/services/provider_mode.dart:20-23`).
  `ProviderMode.parse` maps `direct` (trimmed, case-insensitive) to `direct` and **everything
  else**, including the empty string, `backend` and typos, to `offline` (`provider_mode.dart:13-17`).
- The only reader is `AppServices.configured` (`client/lib/services/app_services.dart:49-53`),
  called by `startApp()` (`client/lib/main.dart:47`) and by `AzeRpgApp` when it is given only a
  `localDatabase` (`main.dart:116-117`).
- **Every build path that passes the define already passes `direct` for releases:**
  `tools/check.ps1 -Release` has `-ProviderMode` defaulting to `direct` and passes
  `--dart-define=AZERPG_PROVIDER_MODE=$ProviderMode` to the Windows, Android bundle and APK builds
  (`tools/check.ps1:57-58`, `:201`, `:262`, `:319`, `:325`) and to `tools/build_linux.sh`
  (`:355`; the script defaults its own mode argument to `direct`, `build_linux.sh:14`, `:46`).
- **Build paths with no define get offline:** a bare `flutter build windows|apk|appbundle|linux
  --release` (the commands in `docs/platform-support.md:768`, and the reference-only GitHub
  workflows `build-apk.yml:45`, `:79` and `desktop-builds.yml:120`, which are not run) and
  `flutter run` without the define. That is the gap #438 names.
- **Tests never pass the define.** `flutter test` (check.ps1 `:173`) and `flutter test
  integration_test -d windows` (`:299`) both run with the compile-time default. Most tests pick a
  mode explicitly through constructors that require one; seven unit-test sites and two
  integration-test sites pump `AzeRpgApp(localDatabase: ...)` and so take the default
  (`offline`) today.
- Nothing in `client/` uses `kReleaseMode`, `kProfileMode` or `kDebugMode`.
  `package:flutter/foundation.dart` is already imported in several `lib/` files.

## Detailed Findings

### The define and its parsing (`client/lib/services/provider_mode.dart`)

- `enum ProviderMode { offline, direct }` (`:4-9`). Doc comments: offline is "Local storage and
  deterministic offline turns. No network." (`:5`); direct is "turns stream straight from
  OpenRouter with the stored key" (`:8`). File comment: "Set at build time with
  `--dart-define=AZERPG_PROVIDER_MODE=<mode>`." (`:3`).
- `static ProviderMode parse(String value)` (`:13-17`): `'direct'` → direct, `_` → offline. Its
  comment says "offline for any other value. Every build keeps its campaigns on the device
  (ADR-010)." The old `backend` value maps to offline here (ADR-010 decision 4).
- `const configuredProviderMode = String.fromEnvironment('AZERPG_PROVIDER_MODE', defaultValue: 'offline');` (`:20-23`).
  This is a top-level `const String`; nothing else reads the environment for the mode.

### Startup (`client/lib/main.dart`, `client/lib/services/app_services.dart`)

- `main()` → `registerBundledLicenses()` → `startApp()` (`main.dart:27-31`).
- `startApp()` opens `LocalDatabase`, then `AppServices.configured(database: localDatabase)`
  (`main.dart:37-54`).
- `AzeRpgApp({this.services, this.localDatabase})` (`main.dart:105-106`): with no `services` it
  builds `AppServices.configured(database: widget.localDatabase!)` and closes it on dispose
  (`main.dart:115-123`).
- `AppServices({required this.mode, required this.database, keyStore, httpClient, timeouts})`
  (`app_services.dart:38-46`); `factory AppServices.configured({required LocalDatabaseApi database})`
  passes `mode: ProviderMode.parse(configuredProviderMode)` (`:49-53`). `keyStore` defaults to
  `FlutterSecureKeyStore()` and `httpClient` to `http.Client()`.
- Mode-dependent behaviour downstream of `services.mode`:
  - `modelCatalog` is null offline ("makes no network requests", `app_services.dart:106-110`).
  - New campaign key step: `services.mode == ProviderMode.direct && !await services.keyStore.hasOpenRouterKey()`
    shows **Connect OpenRouter** first (`main.dart:180-205`, #434). Offline never asks for a key.
  - Play screen: `_direct => widget.streamClient.mode == ProviderMode.direct`
    (`client/lib/screens/conversation_page.dart:159`); the "play needs OpenRouter" banner
    (`:881`) and the offline "placeholder" banner (`:940`, #323).
  - Outline review `_direct` (`client/lib/screens/outline_review_page.dart:67`).
- `configuredOpenRouterBaseUrl` (`client/lib/services/openrouter_client.dart:70`) is a second
  define, `AZERPG_OPENROUTER_BASE_URL`, read at `app_services.dart:102`.
- `AZERPG_BUILD` (`client/lib/services/app_build.dart:8`) is set by check.ps1 (`:203`) for the
  Credits screen; empty marks a development build.

### `tools/check.ps1`

- Help text: "Release builds play through OpenRouter (provider mode `direct`, #323).
  -ProviderMode offline builds the offline test build instead, whose turns are placeholder text;
  its files are named with `-offline`. The Windows integration tests always run in offline mode."
  (`:26-28`).
- Parameter: `[ValidateSet('direct','offline')] [string]$ProviderMode = 'direct'` (`:57-58`).
- Quality gate (no switches, `:147-196`): `flutter pub get`, `dart format`, `flutter analyze`,
  then `flutter test --reporter failures-only` (`:173`) with no `--dart-define`. The test step
  points `APPDATA` and `XDG_DATA_HOME` at a temp stand-in folder holding three decoy files where
  builds before #369 kept data (`com.example\AzeRPG\azerpg.sqlite3`,
  `com.example\AzeRPG\flutter_secure_storage.dat`, `com.example\azerpg_client\azerpg.sqlite3`),
  sets `FLUTTER_SUPPRESS_ANALYTICS`, and fails if any decoy moved or changed (`:153-188`, #391).
  On a clean tree that passes, it stamps the tree hash for the pre-push hook (`:133-135`, `:193-195`).
- `-Release` (`:198-359`):
  - `$modeDefine = "--dart-define=AZERPG_PROVIDER_MODE=$ProviderMode"` (`:201`);
    `$buildDefine = "--dart-define=AZERPG_BUILD=$short"` (`:203`); artifact tag `offline-<sha>`
    for offline, `<sha>` otherwise (`:205`).
  - Builds from `-Ref` (default `HEAD`) in a separate worktree `-BuildRoot` (`C:\azerpg-build`)
    (`:216-243`). A ref is checked out there; the script itself runs from the current checkout,
    so the define is applied to whatever ref is built (for example `origin/release/pilot`, or an
    older tag rebuilt for a rollback).
  - `flutter build windows --release $modeDefine $buildDefine` (`:262`), installer (`:272-298`),
    then `flutter test integration_test -d windows` (`:299`) with no define.
  - `flutter build appbundle --release $modeDefine $buildDefine $buildNumberArg` (`:319`) and
    `flutter build apk --release ...` (`:325`).
  - Linux: `wsl.exe ... bash -l tools/build_linux.sh linux-src.tar <out> $ProviderMode $short` (`:355`).

### Other build paths

- `tools/build_linux.sh`: `mode="${3:-direct}"` (`:14`);
  `flutter build linux --release "--dart-define=AZERPG_PROVIDER_MODE=$mode" "--dart-define=AZERPG_BUILD=$build"` (`:46`).
- `.github/workflows/` (kept for reference, not run; CI is off — README "Local checks"):
  - `build-apk.yml`: `flutter build apk --release` (`:45`) and `flutter build linux --release`
    (`:79`), no define.
  - `desktop-builds.yml`: `flutter build windows --release` (`:120`), then "Run desktop offline
    smoke" `flutter test integration_test -d windows` (`:121-122`).
  - `quality.yml`: `flutter test` (`:156`).
- `docs/platform-support.md` "Desktop builds" table: `flutter build windows --release` (`:768`),
  no define.
- `docs/operations/release-recovery-smoke.md:47`: `flutter run -d windows --release
  --dart-define=AZERPG_PROVIDER_MODE=direct --dart-define=AZERPG_OPENROUTER_BASE_URL=http://127.0.0.1:8765/api/v1`.
- `README.md:89`: `flutter run -d windows --dart-define=AZERPG_PROVIDER_MODE=direct`.

### How tests select the mode

Unit tests (`client/test/`) and integration tests (`client/integration_test/`) never pass
`--dart-define`.

- **Reads the default** (pump `AzeRpgApp(localDatabase: ...)` with no services, so
  `AppServices.configured` runs):
  - `client/test/advanced_features_test.dart:216`
  - `client/test/main_menu_test.dart:78`
  - `client/test/standalone_smoke_test.dart:8`, `:18`
  - `client/test/storybook_theme_test.dart:587`, `:598`
  - `client/integration_test/first_launch_test.dart:123` (checks the simple home: New campaign
    and Continue only, `:123-130`)
  - `client/integration_test/relaunch_test.dart:42`
  - No test calls `AppServices.configured`, `startApp()` or `main()` directly.
- **Explicit mode:** `AppServices(mode: ...)` in `app_services_test.dart:46` (`_services(ProviderMode)`
  helper), `advanced_features_test.dart:194`, `:304`, `crash_reports_test.dart:141`, `:293`,
  `key_before_campaign_test.dart:34`, `main_menu_test.dart:46` (direct), `network_timeouts_test.dart:40`,
  `turn_events_test.dart:185`, `:219`, `:361`. `TurnStreamClient({required ProviderMode mode})`
  (`turn_stream_client.dart:35-36`) and `OutlineService({required this.mode})`
  (`outline_service.dart:77`) require a mode; about 26 test files construct them. Both
  integration tests build `TurnStreamClient(mode: ProviderMode.offline, ...)`
  (`first_launch_test.dart:62`, `relaunch_test.dart:38`).
- **Default asserted?** No test asserts `configuredProviderMode`.
  `client/test/provider_modes_test.dart:20-27` ("provider mode parsing defaults to offline")
  asserts `parse(' Direct ') == direct`, `parse('offline')`, `parse('unknown')` and
  `parse('backend') == offline`, and `ProviderMode.values == [offline, direct]`.
- **Network in direct-mode tests:** `MockClient` / `MockClient.streaming` from
  `package:http/testing.dart` (e.g. `provider_modes_test.dart:47`, `main_menu_test.dart:50`),
  `InMemorySecureKeyStore`, `MemoryDatabase`, SSE helpers in `client/test/support/sse.dart`. No
  test uses `AZERPG_OPENROUTER_BASE_URL`.
- **Build mode of tests:** `flutter test` and `flutter test integration_test` (no `--profile`/
  `--release`) run debug builds. Nothing in `client/` branches on the Flutter build mode today.
- **Isolation:** `useIsolatedAppStorage()` (`client/test/support/app_storage.dart`) points
  `path_provider` at a temp folder per file (`docs/operations/testing-strategy.md:22-28`); the
  desktop smoke keeps its database and secure-storage entry in an `azerpg-desktop-smoke` folder
  (`client/integration_test/support/desktop_smoke.dart`, `docs/platform-support.md:838-843`);
  check.ps1's decoys guard `%APPDATA%` (above).

### Docs that describe the modes

- `README.md:117-126`: mode table with "`offline` (default) … For tests and development" and
  "`direct` … Release builds use it"; "`tools/check.ps1 -Release` builds in `direct` mode;
  `-ProviderMode offline` builds the offline test build …"; "any other mode name is read as
  `offline`" (`:126`).
- `docs/platform-support.md:12-31` "Provider modes": same table with "`offline` (default)",
  "Release builds from `tools/check.ps1 -Release` are `direct` (#323)", "The desktop integration
  tests run in `offline` mode", "Any other mode name, including the old `backend`, is read as
  `offline`". "Desktop builds" (`:761-797`) and "Desktop offline smoke" (`:818-848`).
- `docs/operations/release-and-rollback.md:22`: a report states "the provider mode (offline or
  direct)"; `:52-56` pilot builds via `pwsh tools/check.ps1 -Release -Ref origin/release/pilot`.
- `docs/operations/android-release.md:93-94`: upload `azerpg-android-<commit>.aab` "(never an
  `-offline-` bundle)".
- `docs/android-device-smoke.md:43-45`: the offline test build (`-ProviderMode offline`) skips
  the key step.
- `docs/operations/testing-strategy.md:19-21`: "The offline provider is deterministic and needs
  no key or network, so most turn and campaign tests use it."
- `docs/decisions/ADR-013-simple-mode.md`: decision 7 says Advanced features is independent of
  the provider mode (#438) (`:58-60`); follow-up list `:121` "#438: the provider mode." (no
  "(done)").
- `docs/decisions/ADR-010-standalone-distributions.md:25`: two provider modes.
- `docs/decisions/ADR-008-api-contracts.md:21`: "Direct BYOK remains the default provider mode"
  (from the backend era).

### Epic #449 (free inference providers) — the same area

- #442 "one chat client for any OpenAI-compatible provider" lists `provider_mode.dart` in its
  files and says direct mode should talk to any OpenAI-compatible provider; it also says "Write
  ADR-013, multiple inference providers", and #449 says "A key is sent only to its own provider
  (ADR-013 amends ADR-007)". `docs/decisions/ADR-013-simple-mode.md` already holds number 013.
- #443 bundles the catalog so it works offline (no run-time download). #444 moves the
  OpenRouter key into a per-provider store (`secure_key_store.dart`); #434's key step reads
  `keyStore.hasOpenRouterKey()`. #445 replaces/extends the OpenRouter settings page. #446 adds
  provider + model per campaign. #447 custom providers (Ollama). #448 rate limits / backup.
- None of #442–#448 mentions the build-time default, `AZERPG_PROVIDER_MODE`, `check.ps1` or the
  offline mode. Their docs changes will rewrite the `direct` rows ("Streamed from OpenRouter")
  in README and platform-support.

## Code References

- `client/lib/services/provider_mode.dart:4-23` — enum, `parse`, `configuredProviderMode` (default `'offline'`)
- `client/lib/services/app_services.dart:38-53` — constructor and `AppServices.configured`
- `client/lib/main.dart:37-54`, `:105-123` — `startApp`, `AzeRpgApp` building configured services
- `client/lib/main.dart:180-205` — direct-mode key step (#434)
- `tools/check.ps1:26-28`, `:57-58`, `:153-188`, `:201-205`, `:262`, `:299`, `:319`, `:325`, `:355`
- `tools/build_linux.sh:14`, `:46`
- `.github/workflows/build-apk.yml:45`, `:79`; `.github/workflows/desktop-builds.yml:120-122`
- `client/test/provider_modes_test.dart:20-27` — parse tests
- `client/test/{advanced_features,main_menu,standalone_smoke,storybook_theme}_test.dart` and
  `client/integration_test/{first_launch,relaunch}_test.dart` — `AzeRpgApp(localDatabase:)` sites
- `README.md:89`, `:117-126`; `docs/platform-support.md:12-31`, `:761-848`

## Architecture Documentation

- One compile-time define selects the mode for the whole app; one factory
  (`AppServices.configured`) turns it into services; every page reads `services.mode` or a
  service's `mode`. Tests bypass the define by constructing services with an explicit mode, except
  the few that pump the full app on a database.
- Release builds are made only by `tools/check.ps1 -Release` (CI is off), which always passes the
  define, so release artifacts are already `direct` unless `-ProviderMode offline` is chosen; the
  offline artifact names carry `-offline`.
- Unknown mode names fall back to `offline` by design (ADR-010, `backend` removal).

## Historical Context (from thoughts/)

- #323 (`0c15d7d`, "release builds play through OpenRouter") made `-ProviderMode direct` the
  check.ps1 default and added the offline placeholder / play-needs-OpenRouter banners.
- `thoughts/shared/research/2026-12-10-issue-368-android-internet-permission-research.md:334-337`
  and `thoughts/shared/plans/2026-12-10-issue-368-android-internet-permission-plan.md:538` record
  that "the default release APK is a `direct` build".
- `thoughts/shared/research/2026-12-11-issue-434-key-before-campaign-research.md:41`, `:91` and
  `2026-12-11-issue-389-openrouter-key-windows-research.md:51` record the `offline` define default.
- `thoughts/shared/plans/2026-12-11-issue-437-simple-mode-memory-plan.md:329`: "release plays
  direct (#438)".
- `thoughts/shared/research/2026-12-11-issue-407-nova-turn-places-research.md:67`: no
  release-only (`kReleaseMode`/`kDebugMode`) branches exist.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-434-key-before-campaign-research.md`
- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- `thoughts/shared/research/2026-12-10-issue-391-tests-delete-app-data-research.md`
- `thoughts/shared/research/2026-12-10-issue-251-android-release-signing-research.md`

## Open Questions

1. Mechanism: change the define's default by Flutter build mode (debug → offline,
   release/profile → direct), or only document/pass the define in scripts? (check.ps1 already
   passes `direct`, so the script-only route changes no build behaviour.)
2. Profile builds: direct like release, or offline like debug?
3. Should check.ps1 keep passing `AZERPG_PROVIDER_MODE` explicitly once the default changes
   (older refs such as `release/pilot` or a rollback tag still default to offline)?
4. Should the tests that pump `AzeRpgApp(localDatabase:)` and the integration tests pin
   `offline` explicitly, or rely on debug builds being offline?
5. Does an explicit but unknown value (typo) stay `offline`, or follow the new build default?
6. ADR numbering: #442 plans "ADR-013, multiple inference providers", but ADR-013 is Simple
   mode. Does #438 need its own ADR or an ADR-013 amendment?
7. Which wording for `direct` in docs, given #442 will make direct mean "any OpenAI-compatible
   provider", not only OpenRouter?
