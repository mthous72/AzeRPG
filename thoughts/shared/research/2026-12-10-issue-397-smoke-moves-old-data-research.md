---
date: 2026-12-10T18:09:00-05:00
researcher: mhouston-motzengineering
git_commit: 571024a818cfc802ff5e93d8d6b4f6eff1ee4a23
branch: fix/issue-397-smoke-moves-old-data
repository: AzeRPG
topic: "ISSUE-397: the Windows integration smoke can move data a build before #369 left behind"
tags: [research, codebase, local-database, legacy-migration, integration-tests, flutter-tools, flutter-test-env, dart-define, check-ps1, windows]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: ISSUE-397 — the Windows integration smoke can move data a build before #369 left behind

**Date**: 2026-12-10T18:09:00-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 571024a (origin/main, merge of PR #396)
**Branch**: fix/issue-397-smoke-moves-old-data
**Repository**: AzeRPG (mthous72/AzeRPG)

Repo paths are relative to the repository root; line numbers are at 571024a
(`https://github.com/mthous72/AzeRPG/blob/571024a818cfc802ff5e93d8d6b4f6eff1ee4a23/<path>#L<line>`).
Flutter SDK paths are relative to `C:\Users\Matthew Houston\flutter` (Flutter 3.50.2 stable,
framework 7ba05ddf9b, Dart 3.14.2). Pub-cache paths are relative to
`C:\Users\Matthew Houston\AppData\Local\Pub\Cache\hosted\pub.dev` (read-only).

Safety note: read-only research. No test, `tools/check.ps1`, `flutter run` or app was run; nothing
under the real `%APPDATA%` was read or listed. Only SDK and pub-cache source was read.

## Research Question

GitHub issue #397: does `FLUTTER_TEST=true` reach the app process launched by
`flutter test integration_test -d windows`? If not, the #369 start-up migration inside the smoke
moves `azerpg.sqlite3` (and possibly `flutter_secure_storage.dat`) from
`%APPDATA%\com.example\AzeRPG` / `...\azerpg_client` into `%TEMP%\azerpg-desktop-smoke`, which a
later smoke run deletes. Also: do `--dart-define` values reach integration-test apps, how does
`tools/check.ps1` run the integration step, and what does the current code on main look like.

## Summary

- **`FLUTTER_TEST` does NOT reach the integration-test app.** `flutter test` sets `FLUTTER_TEST`
  only in the environment of the `flutter_tester` process it starts for unit/widget tests
  (`packages/flutter_tools/lib/src/test/flutter_tester_device.dart:126-136`, and the isolate-spawner
  path `test/runner.dart:754-764`). For an integration test the tool uses
  `IntegrationTestTestDevice` instead (`test/flutter_platform.dart:479-488`), which calls
  `device.startApp(...)` (`test/integration_test_device.dart:59-65`). The desktop launch
  (`desktop_device.dart:121-127`) passes only `_computeEnvironment(...)` — engine switches
  `FLUTTER_ENGINE_SWITCH_<n>` / `FLUTTER_ENGINE_SWITCHES` (`desktop_device.dart:236-337`) — plus
  the parent environment (`base/error_handling_io.dart:1270-1284`, `includeParentEnvironment = true`).
  Nothing in that path adds `FLUTTER_TEST`; the Flutter launcher scripts in `bin/` do not set it,
  `tools/check.ps1` does not set it, and it was not set in this machine's shell. So in the smoke,
  `LocalDatabase._underTest` is false, `migrationSources` returns the real
  `legacySupportFolders`, and the migration runs against the real `%APPDATA%`, as the issue
  suspected. #393 does not cover the smoke.
- **`--dart-define` does reach the integration-test app.** `flutter test` registers the option
  (`commands/test.dart:86`), builds `BuildInfo` with it (`:459-463`, forced debug mode), and for
  integration tests the tool itself appends a define
  (`INTEGRATION_TEST_SHOULD_REPORT_RESULTS_TO_NATIVE=false`, `:665`) that
  `packages/integration_test/lib/integration_test.dart:39` reads with `bool.fromEnvironment`.
  `WindowsDevice.buildForDevice` → `buildWindows(..., buildInfo, ...)`
  (`windows/windows_device.dart:58-69`) → `...buildInfo.toEnvironmentConfig()`
  (`windows/build_windows.dart:285`) → `DART_DEFINES` (`build_info.dart:424`).
- **`tools/check.ps1 -Release` runs the smoke as** `Invoke-Native flutter test integration_test -d windows`
  (`tools/check.ps1:299`), from the build worktree's `client/` (`Push-Location $client`), with no
  `--dart-define`, no env changes, and no decoy check. The decoy check from PR #396 wraps only the
  quality-gate `flutter test` (`check.ps1:153-188`).
- **Concrete sequence in the smoke today** (from the code): `first_launch_test` `setUpAll` deletes
  the smoke folder (`first_launch_test.dart:26-32`); test 2 calls `useSmokeDirectory()` and writes
  the secure-storage probe, which creates `smoke/flutter_secure_storage.dat`
  (`:46-55`; plugin path via `path_provider`, `flutter_secure_storage_windows-3.1.2/lib/src/flutter_secure_storage_windows_ffi.dart:177-184`);
  test 3 calls `LocalDatabase.open()` (`:58-59`). `migrateLegacyFolder` then moves the
  `-wal`/`-shm`/`-journal` files and `azerpg.sqlite3` from the first old folder that has a database,
  but **not** the old `flutter_secure_storage.dat`, because a `.dat` already exists in the smoke
  folder (`local_database_io.dart:241-245`). The smoke then adds its own campaign to the player's
  moved database. `relaunch_test` expects exactly 2 characters (`relaunch_test.dart:49`); with
  player data present this would fail before the final `smokeDirectory.delete` (`:76`), and the
  next `first_launch_test` `setUpAll` deletes the folder (data lost then).
- **If `FLUTTER_TEST=true` were present in the smoke app**, `checkTestFolder` would pass for the
  smoke folder: both `smokeDirectory` (`desktop_smoke.dart:8-9`) and `tempRoot`
  (`local_database_io.dart:138`) come from `Directory.systemTemp.path` in the same process, so
  `path.isWithin(tempRoot, smoke)` holds. But the variable also has framework side effects in a
  debug app: `defaultTargetPlatform` becomes Android when `FLUTTER_TEST` is in the environment
  (`packages/flutter/lib/src/foundation/_platform_io.dart:30-35`, inside an `assert`), and
  `TestWidgetsFlutterBinding.ensureInitialized` chooses the automated binding
  (`packages/flutter_test/lib/src/_binding_io.dart:17-23`).

## Detailed Findings

### Current code on main (`client/lib/services/local_database_io.dart`)

- `_databaseFile()` (136-159): reads `Platform.environment` (137) and `Directory.systemTemp.path`
  (138). Desktop: `support`/`documents` from `path_provider` (145-146); `checkTestFolder` on both
  (147-149); create support (150); loop `migrationSources(os: Platform.operatingSystem, environment:)`
  calling `migrateLegacyFolder(from:, to: support.path)` until one moves (152-155); then the
  Documents → support `migrateLegacyDatabase` (156-157).
- `_underTest` (163-164): `environment['FLUTTER_TEST'] == 'true'`.
- `migrationSources` (173-178, `@visibleForTesting`): `const []` under test, else
  `legacySupportFolders`.
- `checkTestFolder` (186-195): no-op unless under test; passes when `folder` equals or is within
  `tempRoot`; else `StateError`.
- `legacySupportFolders` (204-223): Windows `APPDATA` + `com.example\AzeRPG`, `com.example\azerpg_client`;
  Linux `XDG_DATA_HOME` or `HOME/.local/share` + `com.example.azerpg_client`; else none. It reads
  `APPDATA` from the environment map, not the Windows known-folder API.
- `migrateLegacyFolder` (232-247): keys file moves only when the target has none (241-245);
  `migrateLegacyDatabase` (255-265) moves side files then the database; `_move` (269-276) renames,
  or copies then deletes.
- The 391 branch's `legacyFoldersOverride` hook was dropped in merge 74ec04d in favour of #393's
  `FLUTTER_TEST` check; `git grep legacyFoldersOverride` finds nothing on main. There is no other
  test hook on `LocalDatabase` today.
- `String.fromEnvironment` precedent in `client/lib`: `app_build.dart:10` (`AZERPG_BUILD`),
  `provider_mode.dart:20` (`AZERPG_PROVIDER_MODE`), `openrouter_client.dart:70`,
  `sx5/sx5_loader.dart:11,15`.
- Unit-test pin: `client/test/database_location_test.dart:232-280` (`under flutter test` group)
  asserts `Platform.environment['FLUTTER_TEST'] == 'true'` in `flutter test`, that
  `migrationSources` is empty under test and has 2 entries otherwise, and `checkTestFolder`
  behaviour.

### Integration smoke (`client/integration_test/`)

- `support/desktop_smoke.dart`: `smokeDirectory = <Directory.systemTemp>\azerpg-desktop-smoke` (8-9);
  probe key/value (20-21); `useSmokeDirectory()` sets `PathProviderPlatform.instance` to
  `_SmokePathProvider` returning the smoke folder for support, documents and temp (25-38). It does
  nothing about the migration.
- `first_launch_test.dart`: `IntegrationTestWidgetsFlutterBinding.ensureInitialized()` (24);
  `setUpAll` deletes an old smoke folder (26-32); test 1 reads the real
  `getApplicationSupportDirectory()` and, on Windows, expects it to start with
  `Platform.environment['APPDATA']` (34-44); test 2 `useSmokeDirectory()` + probe write/read
  (46-55); `testWidgets` `useSmokeDirectory()` then `LocalDatabase.open()` (57-59) and plays.
- `relaunch_test.dart`: probe read/delete after `useSmokeDirectory()` (19-28); `testWidgets`
  expects the smoke folder to exist (32-33), `useSmokeDirectory()`, `LocalDatabase.open()` (34-35),
  `characters` length 2 (49), turns `[1, 2]` (53), and finally closes and deletes the smoke folder
  (75-76). On relaunch `<smoke>/azerpg.sqlite3` already exists, so `migrateLegacyFolder` returns
  false there.
- `path_provider_windows` 2.3.0 returns the Roaming folder via the known-folder API
  (`path_provider_windows-2.3.0/lib/src/path_provider_windows_real.dart:119-120`,
  `WindowsKnownFolder.RoamingAppData`), not the `APPDATA` variable. So with a stand-in `APPDATA`
  around the integration step, `legacySupportFolders` would follow the stand-in, while test 1's
  real support path would not start with it (assertion at `first_launch_test.dart:38`).

### flutter_tools: how the integration app is launched (Flutter 3.50.2)

- `commands/test.dart:414` decides integration mode; `:659-665` finds the target device and adds
  the native-reporting define; `:752` passes `integrationTestDevice` into the test platform.
- `test/flutter_platform.dart:360` `_isIntegrationTest => integrationTestDevice != null`;
  `:479-488` returns `IntegrationTestTestDevice`, else `FlutterTesterTestDevice` (`:495`).
- `test/integration_test_device.dart:49-65`: gets the app package, `device.startApp(package,
  mainPath: entrypointPath, platformArgs: {}, debuggingOptions: ...)`.
- `desktop_device.dart:95-127`: `buildForDevice(buildInfo: debuggingOptions.buildInfo, mainPath:)`
  unless prebuilt; then `_processManager.start([executable, ...dartEntrypointArgs], environment:
  _computeEnvironment(...))`. `_computeEnvironment` (236-337) only sets engine-switch variables.
- `base/error_handling_io.dart:1270-1284`: `start` defaults `includeParentEnvironment = true`, so
  the app inherits the `flutter` tool's (i.e. `check.ps1`'s) environment, including the real
  `APPDATA`.
- `FLUTTER_TEST` occurrences in `flutter_tools/lib`: only `test/flutter_tester_device.dart:126-136`,
  `test/runner.dart:754-764` (both flutter_tester launches), and `tester/flutter_tester.dart:177`
  (the `flutter-tester` device used by `flutter run -d flutter-tester`). None on the desktop or
  integration path.
- `bin/` scripts: no `FLUTTER_TEST`.

### `--dart-define` for integration tests

- `commands/test.dart:86` `usesDartDefineOption()`; `:459-463` `getBuildInfo(forcedBuildMode:
  BuildMode.debug, ...)`; `:506` `DebuggingOptions.enabled(buildInfo, ...)`.
- `windows/windows_device.dart:58-69` → `windows/build_windows.dart:280-286` (environment includes
  `...buildInfo.toEnvironmentConfig()`) → `build_info.dart:422-424` `DART_DEFINES`.
- The smoke build is a debug build (forced), separate from the release build at
  `check.ps1:262`, which passes `$modeDefine $buildDefine`. The integration step passes none, so
  `configuredProviderMode` / `appBuild` take their defaults in the smoke app.

### `tools/check.ps1`

- Quality gate `flutter test` step with decoys (153-188): stand-in folder under
  `[IO.Path]::GetTempPath()`, decoys `com.example\AzeRPG\azerpg.sqlite3`,
  `com.example\AzeRPG\flutter_secure_storage.dat`, `com.example\azerpg_client\azerpg.sqlite3`
  (157-163); saves and sets `APPDATA`, `XDG_DATA_HOME`, `FLUTTER_SUPPRESS_ANALYTICS` (164-172); runs
  `flutter test --reporter failures-only` (173); restores, compares contents, removes stand-in
  (175-183); throws listing moved decoys (185-187).
- Release: build worktree from `$sha` (213-243); `Push-Location $client` (build worktree client);
  Windows release build (261-271); installer (272-296); **integration step** at 299 — plain
  `Invoke-Native flutter test integration_test -d windows`, real environment.
- Help text (`check.ps1:6-9`, `:15-16`, `:28`) describes the decoy check for the gate only and
  says the integration tests "always run in offline mode".
- Scoped env-change precedent: the gate step above, and `ANDROID_HOME` save/restore around the
  Android steps (from `:300` onward).
- Note: the build worktree is checked out at `$sha`, so the smoke runs the *committed* test code
  while `check.ps1` itself is the current checkout's script.

### Docs (`docs/platform-support.md`)

- Desktop offline smoke section 712-740. Lines 731-736 already state that the smoke "opens the
  database as the real app does, so on a computer that still has data from a build before #369 in
  `%APPDATA%\com.example`, that data can be moved into the smoke folder", and that opening an
  installed #369+ build once first moves that data. Line 736 runs that sentence and
  "The `tools/check.ps1 -Release` runs it after the Windows build..." together on one line.
- Line 9 and 25 mention the smoke in the platform table and offline-mode note.

## Code References

- `client/lib/services/local_database_io.dart:136-159` — `_databaseFile()`
- `client/lib/services/local_database_io.dart:163-195` — `_underTest`, `migrationSources`, `checkTestFolder`
- `client/lib/services/local_database_io.dart:204-276` — `legacySupportFolders`, migrate helpers, `_move`
- `client/integration_test/support/desktop_smoke.dart:8-38` — smoke folder, probe, `useSmokeDirectory`
- `client/integration_test/first_launch_test.dart:26-59` — setUpAll delete, real-path test, probe, open
- `client/integration_test/relaunch_test.dart:19-76` — probe, open, counts, final delete
- `client/test/database_location_test.dart:232-280` — #392 FLUTTER_TEST pins
- `tools/check.ps1:153-188` — gate decoy check (PR #396); `:299` — integration step
- `docs/platform-support.md:712-740` — smoke docs
- SDK `packages/flutter_tools/lib/src/test/flutter_tester_device.dart:126-136` — FLUTTER_TEST for flutter_tester only
- SDK `packages/flutter_tools/lib/src/test/runner.dart:754-764` — same, isolate-spawner path
- SDK `packages/flutter_tools/lib/src/test/flutter_platform.dart:479-488` — integration device selection
- SDK `packages/flutter_tools/lib/src/test/integration_test_device.dart:59-65` — `startApp`
- SDK `packages/flutter_tools/lib/src/desktop_device.dart:121-127,236-337` — launch env
- SDK `packages/flutter_tools/lib/src/base/error_handling_io.dart:1270-1284` — parent env inherited
- SDK `packages/flutter_tools/lib/src/commands/test.dart:86,459-463,659-665` — defines, debug, integration define
- SDK `packages/flutter_tools/lib/src/windows/build_windows.dart:285`, `build_info.dart:422-424` — DART_DEFINES
- SDK `packages/integration_test/lib/integration_test.dart:39` — reads a tool-supplied define
- SDK `packages/flutter/lib/src/foundation/_platform_io.dart:30-35`; `packages/flutter_test/lib/src/_binding_io.dart:17-23` — FLUTTER_TEST side effects
- Pub cache `path_provider_windows-2.3.0/lib/src/path_provider_windows_real.dart:119-120` — known-folder API
- Pub cache `flutter_secure_storage_windows-3.1.2/lib/src/flutter_secure_storage_windows_ffi.dart:177-184` — `.dat` via `path_provider`

## Architecture Documentation

- Test detection inside `client/lib` is environment-based (`FLUTTER_TEST`), which covers
  `flutter_tester` runs only. Integration runs are a normal debug app process; the only
  tool-to-app channels are the inherited parent environment, engine-switch variables (also used by
  `flutter run`), and compile-time `--dart-define`s.
- Smoke isolation is done at `PathProviderPlatform.instance`; the migration's source list is built
  from `Platform.environment['APPDATA']`, a separate input not covered by that swap.
- `check.ps1`'s guard pattern: stand-in `APPDATA` with decoys, scoped save/set/restore, content
  comparison afterwards.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-391-tests-delete-app-data-research.md` — mapped the
  same migration and the smoke exposure (before #393).
- `thoughts/shared/plans/2026-12-10-issue-391-tests-delete-app-data-plan.md` — Phase 4 planned a
  `LocalDatabase.legacyFoldersOverride` set by `useSmokeDirectory()`; decision 4 chose "no test
  detection inside `client/lib`". Merge 74ec04d took #393's `FLUTTER_TEST` approach instead and
  dropped the override, leaving the smoke uncovered (as the merge message and docs 731-736 say).
- No thoughts docs for #392/#393/#397.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-391-tests-delete-app-data-research.md`

## Open Questions

1. Which switch should the smoke use: a `--dart-define` passed only by `check.ps1:299` (reaches
   the app, per above, but a developer running the documented `flutter test integration_test -d
   windows` by hand would not pass it), or a `@visibleForTesting` setting that `useSmokeDirectory()`
   sets (covers manual runs too; reintroduces the hook dropped in 74ec04d)? Or both?
2. A decoy check around the integration step needs a stand-in `APPDATA`. That conflicts with
   `first_launch_test.dart:38` (real known-folder path vs `APPDATA`), and the step also runs a
   debug Windows build (CMake/MSBuild, possibly NuGet under `%APPDATA%`) with the stand-in — not
   verified. Should test 1 compare against the known folder instead, or should the step only set
   the stand-in for the app (not possible via env alone, since the tool and build share it)?
3. Setting `FLUTTER_TEST=true` around the integration step would reach the app (parent env) but
   flips `defaultTargetPlatform` to Android in debug and changes binding selection — presumably
   ruled out; confirm.
4. Should docs 731-736 be rewritten once fixed, and the run-together sentence at 736 split?
5. Not run (safety): an empirical check of `Platform.environment` inside the smoke app.
