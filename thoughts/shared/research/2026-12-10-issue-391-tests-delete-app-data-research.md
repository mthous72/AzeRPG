---
date: 2026-12-10T16:19:17-05:00
researcher: mhouston-motzengineering
git_commit: 7157b2e0cc15fc9c12cdb11b8257714a91f6782e
branch: fix/issue-391-tests-delete-app-data
repository: AzeRPG
topic: "ISSUE-391: running the tests on Windows moves and deletes the real app's data"
tags: [research, codebase, local-database, legacy-migration, app-storage, tests, integration-tests, secure-storage, check-ps1, windows, linux]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: ISSUE-391 — running the tests on Windows moves and deletes the real app's data

**Date**: 2026-12-10T16:19:17-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 7157b2e (origin/main, merge of PR #390)
**Branch**: fix/issue-391-tests-delete-app-data
**Repository**: AzeRPG (mthous72/AzeRPG)

Paths are relative to the repository root. Every line number is at commit 7157b2e, which is on
`origin/main`, so `https://github.com/mthous72/AzeRPG/blob/7157b2e0cc15fc9c12cdb11b8257714a91f6782e/<path>#L<line>`
is a permalink for any of them.

Safety note: this research was read-only. No test, `tools/check.ps1`, or app was run, and nothing
under the real `%APPDATA%` / `%LOCALAPPDATA%` was read or listed (that includes the pub cache, so
the `flutter_secure_storage_windows` source was not read; see Open Questions).

## Research Question

GitHub issue #391: `flutter test` (or `tools/check.ps1`) on a Windows PC with AzeRPG installed moves
the app's real database and `flutter_secure_storage.dat` from `%APPDATA%\com.example\AzeRPG` into a
test's temp folder, which the test then deletes. Map `LocalDatabase.open` / `_databaseFile`,
`legacySupportFolders`, `migrateLegacyFolder` / `migrateLegacyDatabase` (#369, 671600c); every other
code path that reads the real environment or real user folders; `AppStorage` and every test that
opens the database; `database_location_test.dart`; the integration tests; Linux/macOS exposure; how
`tools/check.ps1` runs tests; and whether this plausibly explains #389 (OpenRouter key not staying
saved on Windows).

## Summary

- `LocalDatabase._databaseFile()` (`client/lib/services/local_database_io.dart:136-152`) gets the
  support folder from `path_provider` (mocked in tests) but builds the legacy-folder list from
  `Platform.operatingSystem` and `Platform.environment` (line 144-145), i.e. the real process
  environment. On Windows that is `%APPDATA%\com.example\AzeRPG` then `%APPDATA%\com.example\azerpg_client`
  (lines 165-171). `migrateLegacyFolder` moves `flutter_secure_storage.dat` first, then the
  `-wal`/`-shm`/`-journal` side files, then `azerpg.sqlite3` into the (temp) support folder
  (lines 190-222). This is the only place in `client/lib` that reads `Platform.environment`.
- `AppStorage` (`client/test/support/app_storage.dart`) mocks only the `path_provider` method
  channel and deletes its temp folder in `tearDown`/`tearDownAll` (lines 52-64). It does not touch
  the environment, so every `LocalDatabase.open()` under it runs the legacy step against the real
  `%APPDATA%`. 19 test files call `LocalDatabase.open()` (all under `useIsolatedAppStorage`),
  10 of them with `perTest: true` (this count includes `database_location_test.dart`, whose two
  end-to-end tests call `open()`).
- The Windows desktop integration smoke (`client/integration_test/*`, run only by
  `check.ps1 -Release`) has the same exposure: `useSmokeDirectory()` replaces `path_provider` but
  the legacy list still comes from the real environment, and `relaunch_test.dart:73` /
  `first_launch_test.dart:47-49` delete the smoke folder.
- Linux has the same code path (`XDG_DATA_HOME` or `$HOME/.local/share`, one folder
  `com.example.azerpg_client`, lines 172-177) if tests run on a Linux machine with that folder;
  `check.ps1` runs no tests in WSL (`tools/build_linux.sh` only builds). macOS returns an empty
  list (line 179). The Documents-to-support migration (lines 148-150) uses `path_provider` only.
- #389: the issue's real file is in `com.example\AzeRPG`, the support folder of a pre-#369 build.
  For such an installed build, every test run (including every pre-push hook run) moves its key
  file and database away, which would make the saved key disappear. For a post-#369 build
  (`io.github.mthous72\AzeRPG`), the tests do not touch its folder, so #389 would need another
  cause there.

## Detailed Findings

### The database location and the #369 move step

- `LocalDatabase.open()` (`local_database_io.dart:18-93`) calls `_databaseFile()` (line 23) before
  opening; on desktop it first switches `databaseFactory` to FFI (19-22).
- `_databaseFile()` (136-152):
  - Android/iOS: `getApplicationDocumentsDirectory()` + `azerpg.sqlite3` (137-140); no legacy step.
  - Desktop: `support = getApplicationSupportDirectory()`, created (141-142).
  - Loop over `legacySupportFolders(os: Platform.operatingSystem, environment: Platform.environment)`
    (144-147), calling `migrateLegacyFolder(from: folder, to: support.path)` and stopping at the first
    that moves something.
  - Then `migrateLegacyDatabase(from: <documents>/azerpg.sqlite3, to: file)` (148-150), using
    `path_provider`'s documents folder.
- `legacySupportFolders` (161-180, `@visibleForTesting`, takes `os` and `environment` as
  parameters): `windows` → `APPDATA` joined with `com.example\AzeRPG`, `com.example\azerpg_client`;
  empty/missing `APPDATA` → `[]`. `linux` → `XDG_DATA_HOME` ?? `$HOME/.local/share`, joined with
  `com.example.azerpg_client`. Anything else → `[]`.
- `migrateLegacyFolder` (189-204): returns false when `from == to`, when `<to>/azerpg.sqlite3`
  exists, or when `<from>/azerpg.sqlite3` does not exist. Otherwise moves
  `flutter_secure_storage.dat` (`_keysFileName`, 129) if the target has none (198-202), then calls
  `migrateLegacyDatabase`.
- `migrateLegacyDatabase` (212-222): returns false when `from == to`, `to` exists, or `from` is
  missing; moves `-wal`, `-shm`, `-journal`, then the database (217-220).
- `_move` (226-233): `rename`, and on `FileSystemException` falls back to `copy` then `delete`.
- Consequence of the guards, as read from the code: in a test file whose temp folder is shared
  (`setUpAll`), only the first open moves anything (afterwards `<temp>/azerpg.sqlite3` exists); with
  `perTest: true`, every test starts with an empty folder and re-runs the step, but once the real
  file is gone there is nothing left to move.
- Locked-file path (inferred from the code, consistent with the issue's errno 32): the keys file is
  normally not held open, so it is renamed first and leaves the real folder even when the
  database later fails. A held `-wal`/`-shm`/db fails `rename` → `copy` succeeds into the temp folder
  → `delete` throws `PathAccessException` (errno 32), which propagates out of `LocalDatabase.open()`.
  So a run with the app open can still lose `flutter_secure_storage.dat`, and leaves partial
  copies in temp folders.

### Other code that reads the real environment or user folders

- `Platform.environment` in `client/lib`: only `local_database_io.dart:145`.
- `path_provider` in `client/lib`: only `local_database_io.dart` (138, 141, 148).
- No other `File(`/`Directory(` use in `client/lib`. Crash reports are kept in the database cache,
  not in files (`client/lib/services/app_services.dart:79-80`, `CrashReportStore(cache)`).
  Exports/imports go through `file_picker` dialogs chosen by the user
  (`client/lib/screens/resume_campaign_page.dart:168`, `:179`;
  `client/lib/screens/character_setup_page.dart:195`).
- Secure key store: `FlutterSecureKeyStore` wraps `const FlutterSecureStorage()`
  (`client/lib/services/secure_key_store.dart:11-37`); built by `AppServices`
  (`app_services.dart:40`). The repo states the Windows file is `flutter_secure_storage.dat` in
  the app-support folder (`local_database_io.dart:126-129`, `docs/platform-support.md:600-602`).
  Package versions: `flutter_secure_storage` 9.2.4, `flutter_secure_storage_windows` 3.1.2,
  `path_provider` 2.1.5 (`client/pubspec.lock`).
- Unit tests that touch secure storage use `FlutterSecureStorage.setMockInitialValues({})`
  (`client/test/credential_boundaries_test.dart:33`) or `MemoryStorage` / `InMemorySecureKeyStore`
  (`client/test/support/fakes.dart:51`).
- Tests that read the environment: `upgrade_fixture_writer_test.dart:25-26`
  (`FIXTURE_OUT`, `FIXTURE_LABEL`, test-only variables). No `flutter_test_config.dart` exists.

### `AppStorage` (`client/test/support/app_storage.dart`)

- Mocks the `plugins.flutter.io/path_provider` method channel (7, 27-30) to return one temp folder
  for every directory (`_create`, 32-35; `Directory.systemTemp.createTemp(prefix)`).
- `pointPathProviderAt` lets a test answer per method (27-30).
- `_dispose` (52-64): closes `*.sqlite3` files under the folder (41-50), clears the mock, and
  `delete(recursive: true)` the folder, ignoring `FileSystemException`.
- `useIsolatedAppStorage({perTest, prefix})` (72-87): `setUp`/`tearDown` per test, or
  `setUpAll`/`tearDownAll` per file. Nothing in it reads or overrides `Platform.environment`, and
  `LocalDatabase` has no injection point for the legacy list.

### Tests that open the database

All call `LocalDatabase.open()` with `useIsolatedAppStorage` at the top of `main()` (or a group):

| File | AppStorage call | `LocalDatabase.open` calls |
|---|---|---|
| `campaign_portability_test.dart` | `:955` perTest | 3 |
| `character_card_import_test.dart` | `:17` per file | 3 |
| `client_diagnostics_test.dart` | `:82` per file | 1 |
| `client_robustness_test.dart` | `:46` per file | 1 |
| `credential_boundaries_test.dart` | `:30` per file | 2 |
| `database_location_test.dart` | `:12` perTest | 3 (2 run `open()`) |
| `device_turn_engine_test.dart` | `:802` perTest | 1 |
| `engine_state_store_test.dart` | `:89` perTest | 3 |
| `local_cache_test.dart` | `:21` perTest | 2 |
| `local_turn_store_test.dart` | `:111` perTest | 2 |
| `newer_database_test.dart` | `:29` perTest | 4 |
| `offline_turn_stream_test.dart` | `:15` per file | 5 |
| `provider_modes_test.dart` | `:18` per file | 1 |
| `recap_storage_test.dart` | `:26` perTest | 6 |
| `sx5_loader_test.dart` | `:50` per file | 1 |
| `turn_events_test.dart` | `:39` perTest | 2 |
| `turn_providers_test.dart` | `:60` per file | 2 |
| `upgrade_fixture_writer_test.dart` | `:27` per file | 1 |
| `upgrade_fixtures_test.dart` | `:62` perTest | 3 |

`campaign_stores_test.dart:17` also uses AppStorage (perTest) but has no direct `LocalDatabase.open`.
Widget tests that pump `AzeRpgApp` use `MemoryDatabase()` or prebuilt `services`
(`main_menu_test.dart:36`, `standalone_smoke_test.dart:8,18`, `storybook_theme_test.dart:409,420`,
`app_services_test.dart:67`), not `startApp()` (`client/lib/main.dart:32-48`, the only lib caller
of `LocalDatabase.open`, line 35). `flutter test` runs files in parallel, so several files can race
for the same real file (the AppStorage doc comment, app_storage.dart:11-13, notes the parallelism).

### `client/test/database_location_test.dart`

- `useIsolatedAppStorage(perTest: true, prefix: 'azerpg-location')` (11-12); setUp makes
  `<temp>/Documents` and points support at `<temp>/Support/AzeRPG` (17-29).
- The two end-to-end tests call the real `LocalDatabase.open()` (31-37, 39-59), so they also run
  the legacy step with the real environment.
- `legacySupportFolders` is tested as a pure function with fake environments
  (`{'APPDATA': r'C:\Users\p\AppData\Roaming'}`, `XDG_DATA_HOME`, `HOME`, empty, macOS) (61-94).
- `migrateLegacyFolder` / `migrateLegacyDatabase` are tested by calling them directly with folders
  inside the temp root (`<temp>/Roaming/com.example/AzeRPG`, 96-171; 173-230). Nothing fakes
  `Platform.environment` for `open()`.

### Integration tests (`client/integration_test/`)

- Run only by `check.ps1 -Release`, in the build worktree, as
  `flutter test integration_test -d windows` (`tools/check.ps1:263`), i.e. inside a real Windows
  app process whose runner was configured with company `io.github.mthous72`
  (`client/tool/configure_windows_runner.ps1:23`).
- `first_launch_test.dart:26-36` reads the real `getApplicationSupportDirectory()` (read-only,
  asserts it starts with `APPDATA`).
- `first_launch_test.dart:38-44` and `relaunch_test.dart:19-25` write/read/delete a probe key
  (`azerpg_desktop_smoke_probe`) in the real platform secure storage — the real store of an exe
  with the app's identity (`integration_test/support/desktop_smoke.dart:17-20`).
- `useSmokeDirectory()` (`desktop_smoke.dart:23-35`) swaps `PathProviderPlatform.instance` to
  `%TEMP%\azerpg-desktop-smoke`; `LocalDatabase.open()` (`first_launch_test.dart:51`,
  `relaunch_test.dart:32`) still scans the real `%APPDATA%\com.example\...` folders.
  `first_launch_test.dart:47-49` deletes any old smoke folder; `relaunch_test.dart:73` deletes it at
  the end. `docs/platform-support.md:724-725` states the smoke "never touches a player's campaigns
  or saved OpenRouter key".

### Linux and macOS

- Linux: `legacySupportFolders` reads `XDG_DATA_HOME`, else `HOME/.local/share`
  (`local_database_io.dart:172-177`). A `flutter test` run on Linux with
  `~/.local/share/com.example.azerpg_client/azerpg.sqlite3` present would move it the same way (no
  keys file is moved there unless one named `flutter_secure_storage.dat` exists). `check.ps1`'s
  WSL step only builds (`tools/build_linux.sh:45-46`); no tests run on Linux in the repo's tooling.
- macOS: legacy list is `[]` (line 179); only the `path_provider`-based Documents step runs.

### `tools/check.ps1` and the pre-push hook

- Quality gate: `flutter pub get`, `dart format`, `flutter analyze`,
  `flutter test --reporter failures-only` from `client/` via `Invoke-Native` (`check.ps1:147-152`).
  No environment variables are set for the test step; the script only removes `GIT_DIR` etc.
  (`:71-74`) and temporarily changes `ANDROID_HOME` for Android steps (`:269-279`, restored at
  `:296`), a pattern for scoped env changes.
- `tools/git-hooks/pre-push` runs `check.ps1 -FromHook` on every push (skipped when the same tree
  already passed); `core.hooksPath` is `tools/git-hooks` in this clone. So every push from an
  unchecked tree runs `flutter test`.
- `-Release` also runs the integration tests (`:263`) after the Windows build.

### Relation to #389 (OpenRouter key not staying saved on Windows)

- The key is stored only through `FlutterSecureKeyStore` (`secure_key_store.dart`), file
  `flutter_secure_storage.dat` in the app-support folder per repo docs.
- The issue reports the real database at `%APPDATA%\com.example\AzeRPG`, the support folder of
  builds between #321 and #369. For that installed build, its live folder is the first entry of
  `legacySupportFolders`; any test run that opens the database moves its `.dat` (and database)
  into a temp folder that is then deleted. The key would then be missing at the next app start —
  consistent with #389 if tests ran between saves and starts on that PC.
- For an installed post-#369 build (`%APPDATA%\io.github.mthous72\AzeRPG`), unit tests do not touch
  its folder. The app's own first start moves keys only together with a database
  (`migrateLegacyFolder` returns before moving keys when there is no source database, 195-197), so
  a keys file alone in `com.example\AzeRPG` stays behind. The integration smoke writes a probe
  entry into that build's real store (read-modify-write of the same file).

## Code References

- `client/lib/services/local_database_io.dart:18-23` — `open()` calls `_databaseFile()`
- `client/lib/services/local_database_io.dart:121-129` — file name, side suffixes, keys file name
- `client/lib/services/local_database_io.dart:136-152` — `_databaseFile()`; real env at 144-145
- `client/lib/services/local_database_io.dart:161-180` — `legacySupportFolders`
- `client/lib/services/local_database_io.dart:189-233` — `migrateLegacyFolder`, `migrateLegacyDatabase`, `_move`
- `client/lib/main.dart:32-48` — `startApp()`, the only lib caller of `LocalDatabase.open`
- `client/lib/services/secure_key_store.dart:11-37` — `FlutterSecureKeyStore`
- `client/test/support/app_storage.dart:14-87` — `AppStorage`, `useIsolatedAppStorage`
- `client/test/database_location_test.dart:31-59` — end-to-end opens; `:61-230` — pure/direct tests
- `client/integration_test/support/desktop_smoke.dart:8-35` — smoke folder, probe key, path provider swap
- `client/integration_test/first_launch_test.dart:26-51`, `relaunch_test.dart:19-32,72-73`
- `tools/check.ps1:147-152` — quality gate; `:263` — integration tests; `:269-296` — scoped env pattern
- `tools/git-hooks/pre-push` — runs `check.ps1 -FromHook`
- `client/tool/configure_windows_runner.ps1:23` — company `io.github.mthous72`
- `docs/platform-support.md:600-612,684-685,724-725` — documented folders and smoke claims

## Architecture Documentation

- Storage location is resolved lazily inside `LocalDatabase.open()`; there is no constructor or
  parameter for the folder, the environment, or the legacy list. The pure helpers are
  `@visibleForTesting` statics that take everything as parameters.
- Test isolation is done at the `path_provider` channel (unit tests) or `PathProviderPlatform.instance`
  (integration tests), not at the environment.
- The #369 move step is "move once, never overwrite": guarded by target-exists / source-missing, keys
  before database, database last.

## Historical Context (from thoughts/)

- No research or plan doc exists for #369 or #389. `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`
  and `...-issue-349-places-pages-research.md` mention `flutter_secure_storage.dat` / the app-support
  folder in passing.
- Commit 671600c (#369) message: the move is from the newest earlier folder that has a database,
  `com.example\AzeRPG` then `com.example\azerpg_client`, and on Linux
  `~/.local/share/com.example.azerpg_client`.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-387-recap-label-twice-research.md` (format reference only).

## Open Questions

1. Where should tests get their legacy list: an injectable static/override on `LocalDatabase`, a
   parameter to `open()`, or derived from `path_provider` (e.g. sibling folders of the support
   folder)? The issue allows either; the app's own behaviour must not change.
2. Should `AppStorage` set the override automatically (so all 19 files are covered), and should
   the integration smoke's `useSmokeDirectory()` do the same?
3. What guard counts as "done": a test that asserts the legacy list is empty/inside temp under
   AppStorage, a fake-`APPDATA` env set by `check.ps1` for `flutter test`, or both? Note that
   changing `APPDATA` for the whole `flutter` process may also move the Flutter tool's own settings
   (e.g. `flutter config` values), which was not verified.
4. Not verified (pub cache is under `%LOCALAPPDATA%`, off-limits here): whether
   `flutter_secure_storage_windows` 3.1.2 finds its `.dat` via `path_provider` in Dart or via native
   code, and whether it is ever loaded in `flutter test` VM runs.
5. Which build is installed on the PC where #389 was seen (pre- or post-#369)? That decides whether
   #391 explains #389 or #389 needs separate research.
6. Should the docs claim at `docs/platform-support.md:724-725` (smoke never touches player data) be
   revised alongside the fix, given the legacy scan and the real-store probe key?
7. Is data lost on 2026-12-10 recoverable (temp folders not deleted after a locked-file failure,
   since `_dispose` ignores `FileSystemException`)? That would require looking under the real
   `%TEMP%`, which was out of scope.
