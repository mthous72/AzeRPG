---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#391
branch: fix/issue-391-tests-delete-app-data
base_commit: 7157b2e
research: thoughts/shared/research/2026-12-10-issue-391-tests-delete-app-data-research.md
status: ready
---

# Tests never move the real app's data (#391) Implementation Plan

## Overview

On Windows, `flutter test` (and `tools/check.ps1`, and so the pre-push hook) moves the real
`azerpg.sqlite3` and `flutter_secure_storage.dat` out of `%APPDATA%\com.example\AzeRPG` (and
`...\com.example\azerpg_client`) into a test's temp folder, which the test then deletes. The
cause is the #369 legacy-folder step in `LocalDatabase._databaseFile()`: `path_provider` is mocked
in tests, but the list of earlier folders is built from the real `Platform.environment`.

This plan:

1. proves, with decoy files in a stand-in `APPDATA`, that the current code moves them (Phase 1);
2. gives `LocalDatabase` a test-only override for that list, which `AppStorage` sets to "none",
   so no unit test can reach a real folder (Phase 2);
3. makes `tools/check.ps1` run `flutter test` with a stand-in `APPDATA`/`XDG_DATA_HOME` full of
   decoys and fail if any decoy changes, a permanent regression guard (Phase 3);
4. keeps the Windows desktop smoke (integration tests) out of the real folders too, including its
   secure-storage probe, and corrects the docs (Phase 4).

The app's own behaviour does not change: in the app the override is never set.

Paths are relative to the repository root. The working root is the worktree
`C:\Users\Matthew Houston\source\repos\AzeRPG.worktrees\fix-issue-391-tests-delete-app-data`.
Never change the main checkout `C:\Users\Matthew Houston\source\repos\AzeRPG`.

The implementer does not commit, stage, push, open a pull request, or post to GitHub.

## SAFETY RULES FOR THE IMPLEMENTER (read first)

- **Never run `flutter test`, `tools/check.ps1`, or any test except through the decoy guard
  script below** (`Invoke-DecoyGuard.ps1`). That includes the unfixed-code demonstration in
  Phase 1. The guard points `APPDATA` and `XDG_DATA_HOME` at a new scratch folder, refuses to run
  if that folder is inside the real Roaming AppData folder, and checks the override reached the
  child process.
- Never run `flutter run`, `flutter test integration_test`, or `tools/check.ps1 -Release`. The
  desktop integration tests run inside a real app process whose `path_provider_windows` asks
  Windows for the real Roaming folder (`SHGetKnownFolderPath`), ignoring `APPDATA`; they are a
  manual step for the user (Phase 4).
- Never read, list, copy, or write anything under the real `%APPDATA%` or `%LOCALAPPDATA%`
  (the pub cache is only read by the Flutter tool itself).
- `flutter pub get`, `dart format`, and `flutter analyze` open no database and may run directly
  from `client/`.

### The decoy guard script

Write this file **outside the repository** (for example in your session scratch folder) as
`Invoke-DecoyGuard.ps1`. Do not add it to the repo. Always run it in a fresh process:
`pwsh -NoProfile -File <path>\Invoke-DecoyGuard.ps1 ...`, so the environment change cannot leak
into your shell.

```powershell
<#
Runs a command with APPDATA and XDG_DATA_HOME pointed at a new scratch folder that holds decoys
where AzeRPG builds before #369 kept their data, then reports whether any decoy changed.
  -Scratch      a NEW folder (must not exist), outside the real Roaming AppData folder
  -WorkDir      folder to run the command in (client\ or the repo root)
  -Command      the command line as ONE string, split on spaces (no spaces inside arguments),
                e.g. "flutter test test/database_location_test.dart"
  -Lock         hold the com.example\AzeRPG decoy database open the way SQLite does while the
                command runs (share read/write, no delete), like a running app
  -ExpectMoved  the Phase 1 demonstration: succeed only if a decoy WAS moved or changed
#>
param(
    [Parameter(Mandatory)][string]$Scratch,
    [Parameter(Mandatory)][string]$WorkDir,
    [Parameter(Mandatory)][string]$Command,
    [switch]$Lock,
    [switch]$ExpectMoved
)
$ErrorActionPreference = 'Stop'
# The real Roaming folder from Windows itself (SHGetKnownFolderPath), not from the APPDATA variable.
$realAppData = [IO.Path]::GetFullPath([Environment]::GetFolderPath('ApplicationData')).TrimEnd('\')
$Scratch = [IO.Path]::GetFullPath($Scratch).TrimEnd('\')
if ($Scratch.StartsWith($realAppData, 'OrdinalIgnoreCase') -or
    $realAppData.StartsWith($Scratch, 'OrdinalIgnoreCase')) {
    throw "Scratch $Scratch overlaps the real AppData folder $realAppData"
}
if (Test-Path $Scratch) { throw "Scratch $Scratch already exists; give a new folder" }
$decoys = @(
    'com.example\AzeRPG\azerpg.sqlite3'
    'com.example\AzeRPG\flutter_secure_storage.dat'
    'com.example\azerpg_client\azerpg.sqlite3'
)
$hashes = @{}
foreach ($decoy in $decoys) {
    $file = Join-Path $Scratch $decoy
    New-Item -ItemType Directory -Force (Split-Path $file) | Out-Null
    [IO.File]::WriteAllText($file, "azerpg #391 decoy $decoy $([guid]::NewGuid())")
    $hashes[$decoy] = (Get-FileHash $file).Hash
}
$env:APPDATA = $Scratch
$env:XDG_DATA_HOME = $Scratch
# The Flutter tool keeps its settings and analytics state under APPDATA; the scratch has none.
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
# Lets the Phase 1 probe test check the override reached the test process.
$env:AZERPG_391_SCRATCH = $Scratch
if ($env:APPDATA -ne $Scratch) { throw 'APPDATA override did not take' }
$handle = $null
$code = -1
try {
    if ($Lock) {
        $handle = [IO.File]::Open((Join-Path $Scratch $decoys[0]), 'Open', 'ReadWrite', 'ReadWrite')
    }
    Push-Location $WorkDir
    try {
        $parts = $Command.Split(' ', [StringSplitOptions]::RemoveEmptyEntries)
        & $parts[0] @($parts | Select-Object -Skip 1)
        $code = $LASTEXITCODE
    }
    finally { Pop-Location }
}
finally {
    if ($handle) { $handle.Dispose() }
}
$changed = @($decoys | Where-Object {
        $file = Join-Path $Scratch $_
        -not (Test-Path $file) -or (Get-FileHash $file).Hash -ne $hashes[$_]
    })
Write-Host "Command exit code: $code"
Write-Host "Decoys moved or changed: $(if ($changed) { $changed -join ', ' } else { 'none' })"
if ($ExpectMoved) { if ($changed) { exit 0 } else { exit 1 } }
if ($code -ne 0) { exit $code }
if ($changed) { exit 2 }
exit 0
```

Use a new scratch folder for every run, for example
`$env:TEMP\azerpg-391-guard-<n>` (`%TEMP%` is under Local AppData, not Roaming, and holds no app
data). Example (from any folder):

```powershell
pwsh -NoProfile -File C:\<scratch>\Invoke-DecoyGuard.ps1 `
  -Scratch "$env:TEMP\azerpg-391-guard-1" `
  -WorkDir 'C:\Users\Matthew Houston\source\repos\AzeRPG.worktrees\fix-issue-391-tests-delete-app-data\client' `
  -Command 'flutter test test/database_location_test.dart'
```

In the success criteria below, **"guarded: `<command>`"** means exactly this invocation with a
new `-Scratch` folder, `-WorkDir` as given, and the command as the `-Command` string.
(`-Command` is one string because `pwsh -File` passes arguments as plain strings.)

## Current State Analysis

- `LocalDatabase._databaseFile()` (`client/lib/services/local_database_io.dart:136-152`) gets the
  support folder from `path_provider`, then loops over
  `legacySupportFolders(os: Platform.operatingSystem, environment: Platform.environment)`
  (lines 144-147) and calls `migrateLegacyFolder` for each until one moves something. This is the
  only read of `Platform.environment` in `client/lib`.
- `legacySupportFolders` (161-180) gives, on Windows, `%APPDATA%\com.example\AzeRPG` and
  `%APPDATA%\com.example\azerpg_client`; on Linux `$XDG_DATA_HOME` (or `~/.local/share`)
  `/com.example.azerpg_client`; elsewhere nothing.
- `migrateLegacyFolder` (189-204) moves `flutter_secure_storage.dat` first, then
  `migrateLegacyDatabase` (212-222) moves the `-wal`/`-shm`/`-journal` files and the database.
  `_move` (226-233) renames, or copies then deletes. With the source database held open by a
  running app, the keys file has already moved, the copy succeeds, and the delete throws
  (errno 32), so a run while the app is open still loses the keys file.
- `AppStorage` (`client/test/support/app_storage.dart`) mocks only the `path_provider` channel
  (lines 7, 27-35) and deletes its temp folder afterwards (52-64). 19 test files call
  `LocalDatabase.open()` under it (research table). It is the only file in `client/test` that
  mocks `plugins.flutter.io/path_provider`. A test that calls `open()` without a `path_provider`
  mock fails at `getApplicationSupportDirectory()` (line 141) before the legacy step.
- `tools/check.ps1:152` runs `flutter test --reporter failures-only` with the real environment;
  the pre-push hook runs `check.ps1 -FromHook`. `check.ps1:269-296` shows the repo's pattern for
  a scoped environment change (save, set, restore in `finally`).
- Desktop smoke: `useSmokeDirectory()` (`client/integration_test/support/desktop_smoke.dart:23-25`)
  swaps `PathProviderPlatform.instance` only. `first_launch_test.dart:51` and
  `relaunch_test.dart:32` call `LocalDatabase.open()`, which still scans the real
  `%APPDATA%\com.example\...`. The secure-storage probe tests (`first_launch_test.dart:38-44`,
  `relaunch_test.dart:19-25`) run before `useSmokeDirectory()`, so they read-modify-write the
  real `%APPDATA%\io.github.mthous72\AzeRPG\flutter_secure_storage.dat` of an installed build.
  `first_launch_test.dart:47-49` deletes any old smoke folder inside the `testWidgets`.
- `flutter_secure_storage_windows` 3.1.2 (read in the pub cache): the Windows store is the Dart
  FFI class `FlutterSecureStorageWindows` (`dartPluginClass`), whose `DpapiJsonFileMapStorage`
  keeps `flutter_secure_storage.dat` at `path_provider`'s `getApplicationSupportDirectory()`
  (`lib/src/flutter_secure_storage_windows_ffi.dart:177-192`) and creates it with
  `create(recursive: true)` (line 363). The native C++ part only serves the legacy method channel.
  `flutter_secure_storage` 9.2.4's `WindowsOptions` defaults `useBackwardCompatibility` to
  `false`. `path_provider_windows` 2.3.0 finds the Roaming folder with the known-folder API, not
  the `APPDATA` variable.
- Flutter 3.50.2's tool reads its settings from `%APPDATA%\.flutter_settings`
  (`packages/flutter_tools/lib/src/base/config.dart:190-198`) and `unified_analytics` 8.0.18
  keeps its state under `AppData` (`lib/src/utils.dart:127-142`).
  `FLUTTER_SUPPRESS_ANALYTICS=true` turns analytics off
  (`flutter_tools/lib/src/reporting/unified_analytics.dart:32`). `sqlite3` is 2.9.4 (no build
  hooks needing tool settings).

## Desired End State

- No `flutter test` run, in any environment, reads the folders earlier builds used:
  `AppStorage` sets `LocalDatabase.legacyFoldersOverride = const []` for every test file that uses
  it, and `LocalDatabase.legacyFolders` (the list `open()` uses) is empty under it.
- The desktop smoke sets the same override and keeps its secure-storage probe in its own
  `azerpg-desktop-smoke` folder; the only real-folder access left is test 1's read-only check of
  the app-support path.
- `pwsh tools/check.ps1` runs `flutter test` with `APPDATA`/`XDG_DATA_HOME` pointed at a fresh
  stand-in folder holding three decoys, and the `flutter test` step fails if any decoy moved or
  changed.
- In the app nothing changes: `legacyFoldersOverride` is null, so `open()` scans the same real
  folders as before (#369).
- Verified: on the unfixed code a guarded run moves the decoys; on the fixed code full guarded
  runs (also with the decoy database held open like a running app) leave all decoys byte-identical.

### Key Discoveries:
- The leak is one line: `Platform.environment` at `local_database_io.dart:145`; everything else
  in tests is behind the `path_provider` mock.
- `migrateLegacyFolder`'s keys-first order means a locked database still loses the keys file
  (`local_database_io.dart:198-203`, `226-233`), so "while the app has it open" needs its own
  check (`-Lock`).
- `APPDATA` in a test process affects only `legacySupportFolders`: unit tests mock
  `path_provider`, and secure storage in tests is `setMockInitialValues` / in-memory fakes
  (`client/test/credential_boundaries_test.dart:33`, `client/test/support/fakes.dart:51`).
- A real Windows app ignores `APPDATA` for `path_provider` (known-folder API), so an `APPDATA`
  override cannot make the integration tests safe; only code changes can.

## What We're NOT Doing

- Not changing the app's #369 move: not its folder list, order, keys-first ordering, or its
  behaviour when the old folder is locked by a running older build.
- Not adding a parameter to `LocalDatabase.open()` and not deriving legacy folders from
  `path_provider` (see decisions).
- Not detecting tests from inside `client/lib` (no `FLUTTER_TEST` checks).
- Not running the desktop integration tests, `flutter run`, or `check.ps1 -Release`.
- Not fixing or researching #389 further, not finding out which build is installed on the
  affected PC, and not recovering data lost on 2026-12-10 from temp folders.
- Not running tests on Linux or macOS.
- Not committing the decoy guard script to the repo.
- Not committing, staging, pushing, opening a pull request, or posting to GitHub.

## Implementation Approach

Fix it at the source with an injection point the app never uses, set it centrally in the two test
harnesses (`AppStorage`, `useSmokeDirectory`), pin it with Dart tests, and add an
environment-level decoy check to the gate so a future regression that reads the real environment
fails the gate instead of deleting data. Phase 1 runs before any edit, to prove the decoy check
catches the bug.

---

## Phase 1: Prove the decoy check catches the bug (no code changes)

### Overview
Before editing anything, show on the unfixed code (worktree at `7157b2e`, clean except
`thoughts/`) that the guard reaches the test process and that a guarded run moves the decoys.

### Steps:

1. Write `Invoke-DecoyGuard.ps1` outside the repo (see Safety Rules).
2. Create the temporary probe test `client/test/zz_issue391_env_probe_test.dart` (deleted in
   step 5, never committed):

   ```dart
   import 'dart:io';

   import 'package:flutter_test/flutter_test.dart';

   void main() {
     test('the test process sees the stand-in APPDATA (#391 guard)', () {
       final scratch = Platform.environment['AZERPG_391_SCRATCH'];
       expect(scratch, isNotNull);
       expect(Platform.environment['APPDATA'], scratch);
       expect(Platform.environment['XDG_DATA_HOME'], scratch);
     });
   }
   ```
3. Guarded: `flutter test test/zz_issue391_env_probe_test.dart` (WorkDir `client`). It must pass
   with "Decoys moved or changed: none". This also settles whether the Flutter tool runs with a
   stand-in `APPDATA`. **If it fails for any reason, stop: do not run step 4.** If it fails
   because the Flutter tool itself breaks (not the expectation), see decision 6's fallback.
4. Only after step 3 passed, the demonstration, guarded with `-ExpectMoved`:
   `flutter test test/database_location_test.dart` (WorkDir `client`). Expected: the script
   exits 0 and reports at least `com.example\AzeRPG\azerpg.sqlite3` and
   `com.example\AzeRPG\flutter_secure_storage.dat` as moved (the decoys are not SQLite, so the
   moved copy is set aside as corrupt and the tests themselves may still pass). Record the output
   in your report.
5. Delete `client/test/zz_issue391_env_probe_test.dart`. Delete the scratch folders.

### Success Criteria:

#### Automated Verification:
- [x] Step 3 guarded probe run passes and reports no decoy changed
- [x] Step 4 guarded `-ExpectMoved` run exits 0 and lists the `com.example\AzeRPG` decoys
- [x] `git status --porcelain --untracked-files=all` shows only `thoughts/` files

#### Manual Verification:
- None.

---

## Phase 2: Unit tests never scan the real folders

### Overview
`LocalDatabase` gets a test-only override for the earlier-folder list; `AppStorage` sets it to
none; tests pin both the guard and the `open()` wiring.

### Changes Required:

#### 1. The override in `LocalDatabase`
**File**: `client/lib/services/local_database_io.dart`
**Changes**: add the override and the effective list beside `legacySupportFolders`, and use the
list in `_databaseFile()` (replace lines 144-145).

```dart
  /// The earlier app-support folders [open] moves data from, instead of
  /// the real ones. Null in the app. Tests set it, because `path_provider`
  /// is mocked there but the real folders come from the process
  /// environment, so a test run would move a player's data (#391).
  @visibleForTesting
  static List<String>? legacyFoldersOverride;

  /// The folders [open] moves data from: [legacyFoldersOverride], or the
  /// real ones from [legacySupportFolders].
  @visibleForTesting
  static List<String> get legacyFolders =>
      legacyFoldersOverride ??
      legacySupportFolders(
          os: Platform.operatingSystem, environment: Platform.environment);
```

```dart
    for (final folder in legacyFolders) {
      if (await migrateLegacyFolder(from: folder, to: support.path)) break;
    }
```

#### 2. `AppStorage` sets it
**File**: `client/test/support/app_storage.dart`
**Changes**: import `package:azerpg_client/services/local_database_io.dart` (show
`LocalDatabase`); in `_create`, after `pointPathProviderAt`, set the override. Do not reset it in
`_dispose` (a test file is its own isolate; leaving it empty is the safe state). Update the class
and `useIsolatedAppStorage` doc comments to say it also stops `LocalDatabase.open()` looking in
the folders earlier builds used.

```dart
  Future<void> _create(String prefix) async {
    _dir = await Directory.systemTemp.createTemp(prefix);
    pointPathProviderAt((call) async => dir.path);
    // path_provider is mocked, but the folders earlier builds used come from
    // the real environment: a test would move a player's data (#391).
    LocalDatabase.legacyFoldersOverride = const [];
  }
```

#### 3. Tests
**File**: `client/test/database_location_test.dart`
**Changes**: add a group (adapt to the file's `root`/`documents`/`support` setup; run
`dart format`):

```dart
  group('the folders open() moves data from (#391)', () {
    test('are none under AppStorage, so a test never reads the real ones',
        () {
      expect(LocalDatabase.legacyFoldersOverride, isNotNull);
      expect(LocalDatabase.legacyFolders, isEmpty);
    });

    test('open() moves the database and saved keys from a folder it is given',
        () async {
      final old = Directory('${root.path}/Roaming/com.example/AzeRPG')
        ..createSync(recursive: true);
      // An older build saved a campaign and a key in its own folder.
      storage.pointPathProviderAt((call) async => old.path);
      final before = await LocalDatabase.open();
      await before.put('campaigns', 'c1', {'id': 'c1', 'title': 'Ash Coast'});
      await before.close();
      File('${old.path}/flutter_secure_storage.dat').writeAsStringSync('keys');

      LocalDatabase.legacyFoldersOverride = [old.path];
      addTearDown(() => LocalDatabase.legacyFoldersOverride = const []);
      storage.pointPathProviderAt((call) async =>
          call.method == 'getApplicationSupportDirectory'
              ? support.path
              : documents.path);
      final migrated = await LocalDatabase.open();

      expect(await migrated.list('campaigns'), [
        {'id': 'c1', 'title': 'Ash Coast'}
      ]);
      expect(
          File('${support.path}/flutter_secure_storage.dat').readAsStringSync(),
          'keys');
      expect(File('${old.path}/azerpg.sqlite3').existsSync(), isFalse);
    });
  });
```

The existing `legacySupportFolders` pure tests stay unchanged (they pin the app's real list).

**File**: `docs/operations/testing-strategy.md` (lines 23-27)
**Changes**: one sentence after the `useIsolatedAppStorage()` paragraph's first sentence: it also
sets `LocalDatabase.legacyFoldersOverride` to none, so `LocalDatabase.open()` never looks in the
real folders earlier builds used (#391); a test that mocks `path_provider` itself must do the same.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; dart format --output=none --set-exit-if-changed .` and `flutter analyze` pass
- [x] Guarded: `flutter test test/database_location_test.dart` (WorkDir `client`) passes, no decoy changed
- [x] Guarded: `flutter test` (WorkDir `client`, all files) passes, no decoy changed
- [x] Guarded with `-Lock`: `flutter test` (WorkDir `client`) passes, no decoy changed (a
      running app holding its database open is not touched)
- [x] Sabotage check: comment out the `legacyFoldersOverride = const []` line in `AppStorage._create`;
      guarded with `-ExpectMoved`: `flutter test test/database_location_test.dart` exits 0 (decoys
      moved) and the "are none under AppStorage" test fails; restore the line
- [x] `git grep -n "plugins.flutter.io/path_provider" -- client/test` lists only
      `client/test/support/app_storage.dart`
- [x] `git grep -n "Platform.environment" -- client/lib` lists only the `legacyFolders` getter

#### Manual Verification:
- [ ] None beyond Phase 3/4 (the app path is unchanged; `legacyFoldersOverride` is never set in
      `client/lib`).

**Implementation Note**: continue to Phase 3 once automated verification passes.

---

## Phase 3: The quality gate checks decoys

### Overview
`tools/check.ps1` runs `flutter test` with a stand-in `APPDATA`/`XDG_DATA_HOME` holding decoys
and fails the step if any changed. This protects the real folders and turns a regression into a
gate failure.

### Changes Required:

#### 1. The `flutter test` step
**File**: `tools/check.ps1` (line 152)
**Changes**: replace the one-line step with:

```powershell
        Invoke-Step 'flutter test' {
            # Tests run with APPDATA and XDG_DATA_HOME pointed at a stand-in folder holding
            # decoys where builds before #369 kept their data. A test that read the real
            # folders would move a player's data; here it moves a decoy and the step fails (#391).
            $standIn = Join-Path ([IO.Path]::GetTempPath()) "azerpg-check-appdata-$([guid]::NewGuid().ToString('N'))"
            $decoys = 'com.example\AzeRPG\azerpg.sqlite3', 'com.example\AzeRPG\flutter_secure_storage.dat', 'com.example\azerpg_client\azerpg.sqlite3'
            foreach ($decoy in $decoys) {
                $file = Join-Path $standIn $decoy
                New-Item -ItemType Directory -Force (Split-Path $file) | Out-Null
                Set-Content -Path $file -Value "azerpg check decoy: $decoy" -NoNewline
            }
            $savedAppData = $env:APPDATA
            $savedDataHome = $env:XDG_DATA_HOME
            $savedSuppress = $env:FLUTTER_SUPPRESS_ANALYTICS
            $moved = @()
            try {
                $env:APPDATA = $standIn
                $env:XDG_DATA_HOME = $standIn
                # Flutter keeps its settings and analytics state under APPDATA; the stand-in has none.
                $env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
                Invoke-Native flutter test --reporter failures-only
            }
            finally {
                $env:APPDATA = $savedAppData
                $env:XDG_DATA_HOME = $savedDataHome
                $env:FLUTTER_SUPPRESS_ANALYTICS = $savedSuppress
                $moved = @($decoys | Where-Object {
                        $file = Join-Path $standIn $_
                        -not (Test-Path $file) -or (Get-Content $file -Raw) -ne "azerpg check decoy: $_"
                    })
                Remove-Item $standIn -Recurse -Force -ErrorAction SilentlyContinue
            }
            if ($moved) {
                throw "flutter test moved or changed files in the folders earlier builds used: $($moved -join ', ') (#391)"
            }
        }
```

Also add one sentence to the script's `.DESCRIPTION` (after "flutter test.") saying the tests run
with a stand-in `APPDATA` holding decoys and the step fails if a test moved one (#391).

#### 2. Docs
**File**: `README.md` (Local checks section, near line 98) or
`docs/operations/testing-strategy.md` (near line 69): one sentence that `tools/check.ps1` runs
`flutter test` with a stand-in `APPDATA`/`XDG_DATA_HOME` and fails if a test touched the decoys.
Pick `testing-strategy.md` if README has no natural place.

### Success Criteria:

#### Automated Verification:
- [x] Guarded: `pwsh -NoProfile -File tools/check.ps1` (WorkDir = worktree root) passes, and the
      outer guard reports no decoy changed
- [x] Gate sabotage check: comment out the `legacyFoldersOverride = const []` line in
      `AppStorage._create`; guarded: `pwsh -NoProfile -File tools/check.ps1` exits non-zero with
      the `flutter test` step FAIL (either the new #391 throw or the "are none under AppStorage"
      test), and the outer guard reports no outer decoy changed (the gate used its own stand-in);
      restore the line
- [x] No `azerpg-check-appdata-*` folder is left in `%TEMP%` after either run
      (`Get-ChildItem $env:TEMP -Filter 'azerpg-check-appdata-*'` is empty)

#### Manual Verification:
- [ ] The user's next normal `git push` (pre-push hook) passes the gate.

---

## Phase 4: The desktop smoke stays in its own folder

### Overview
The integration tests stop scanning earlier folders and stop writing their probe key into the
installed app's real key file. Docs are corrected.

### Changes Required:

#### 1. `useSmokeDirectory`
**File**: `client/integration_test/support/desktop_smoke.dart`
**Changes**: import `package:azerpg_client/services/local_database.dart`; set the override; update
doc comments (the probe entry is kept in the smoke folder's `flutter_secure_storage.dat`).

```dart
/// Points every `path_provider` folder at [smokeDirectory], so the database
/// and the secure-storage file are kept there, and stops
/// [LocalDatabase.open] looking in the folders earlier builds used (#391).
void useSmokeDirectory() {
  PathProviderPlatform.instance = _SmokePathProvider();
  LocalDatabase.legacyFoldersOverride = const [];
}
```

#### 2. First launch
**File**: `client/integration_test/first_launch_test.dart`
**Changes**:
- Add `setUpAll` that deletes any old `smokeDirectory` (moved from lines 47-49). It must not call
  `useSmokeDirectory()`: test 1 still reads the real app-support path (read-only, unchanged).
- Secure-storage test (38-44): call `useSmokeDirectory()` first, with a comment that the probe is
  kept in the smoke folder so the player's key file is never rewritten (#391).
- `testWidgets` (46-51): remove the delete; keep `useSmokeDirectory()`.

#### 3. Relaunch
**File**: `client/integration_test/relaunch_test.dart`
**Changes**: the secure-storage test (19-25) calls `useSmokeDirectory()` first. The final
`smokeDirectory.delete` (73) now also removes the probe file.

#### 4. Docs
**File**: `docs/platform-support.md` (lines 714-726)
**Changes**: `first_launch_test.dart` "writes a value to secure storage in the smoke folder";
replace the claim at 724-725 with: the smoke keeps its database and its secure-storage entry in
a temporary `azerpg-desktop-smoke` folder and does not look in the folders earlier builds used,
so it never touches a player's campaigns or saved OpenRouter key; its only look at the real
app-support folder is reading the folder's path.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; dart format --output=none --set-exit-if-changed .` and `flutter analyze` pass
      (analyze covers `integration_test/`; an `invalid_use_of_visible_for_testing_member` there
      is handled by decision 15)
- [x] `git grep -n "useSmokeDirectory()" -- client/integration_test` shows it before every
      `FlutterSecureStorage` use and every `LocalDatabase.open()` in both files
- [x] Guarded: `pwsh -NoProfile -File tools/check.ps1` (worktree root) passes, no decoy changed
- [x] `git status --porcelain --untracked-files=all` lists only:
      `client/lib/services/local_database_io.dart`, `client/test/support/app_storage.dart`,
      `client/test/database_location_test.dart`, `tools/check.ps1`,
      `client/integration_test/support/desktop_smoke.dart`,
      `client/integration_test/first_launch_test.dart`,
      `client/integration_test/relaunch_test.dart`, `docs/platform-support.md`,
      `docs/operations/testing-strategy.md` (and `README.md` if used), and the two
      `thoughts/shared/` documents for #391

#### Manual Verification (user, not the implementer):
- [ ] Before the next release, `pwsh tools/check.ps1 -Release` (or
      `cd client; flutter test integration_test -d windows`) passes. This runs a real app process
      and its test 1 reads the real app-support path; with this plan nothing else touches real
      folders. Optional extra assurance: note the size and time of
      `%APPDATA%\io.github.mthous72\AzeRPG\flutter_secure_storage.dat` before and after; they
      must not change.
- [ ] The installed app still opens with its campaigns and saved OpenRouter key after a
      `pwsh tools/check.ps1` run.

---

## Testing Strategy

### Unit Tests:
- `database_location_test.dart`: under `AppStorage` the effective legacy list is empty and the
  override is set; `open()` moves a real database and the keys file from a folder given through
  the override (first end-to-end test of that wiring). Existing pure tests of
  `legacySupportFolders`, `migrateLegacyFolder`, `migrateLegacyDatabase` stay.

### Environment-level checks:
- Decoy guard (implementer only): unfixed code moves decoys (Phase 1); fixed code leaves them
  byte-identical in full runs, also with the decoy database held open with SQLite's share mode.
- Gate (permanent): `check.ps1` runs `flutter test` with its own stand-in and decoys.

### Manual Testing Steps:
1. Run the release smoke once before the next release (Phase 4 manual).
2. After a gate run, open the installed app; campaigns and key are still there.

## Performance Considerations

None: three tiny files written and hashed per gate run.

## Migration Notes

None. The app's behaviour and data locations are unchanged. Rollback is reverting the commit.

## Decisions Made Autonomously

1. **Where tests get their legacy list (research Q1).** Question: injectable static, a parameter
   to `open()`, or derived from `path_provider`? Choice: a `@visibleForTesting static
   List<String>? legacyFoldersOverride` on `LocalDatabase`, read through a `legacyFolders` getter
   that `_databaseFile()` uses; null (the app) means the real list as today. Rationale: one
   injection point, no change to the app's call (`startApp` → `open()`), no edits to 19 test
   files. Deriving from `path_provider` was rejected: under `AppStorage` the support folder is
   `%TEMP%\azerpg-test-*`, whose grandparent is `%LOCALAPPDATA%`, a real user folder, and it
   would change the app's logic. Revisit: if more test-only seams pile up on `LocalDatabase`,
   move them to an options object passed to `open()`.
2. **Does `AppStorage` set it automatically (research Q2, unit tests).** Choice: yes, to
   `const []` in `_create`, and it is never reset to null (each test file is its own isolate; the
   empty list is the safe state). Rationale: covers all 19 files and any future file that uses
   `AppStorage`; a test that calls `open()` with no `path_provider` mock fails before the legacy
   step. Revisit: if a test mocks `path_provider` without `AppStorage` (the Phase 2 grep check
   guards this).
3. **Empty list vs. temp folders in `AppStorage`.** Choice: empty. The move logic is covered by
   direct tests plus one new end-to-end test that passes temp folders through the override.
   Revisit: never, unless the move logic grows.
4. **No test detection inside `client/lib`.** Question: also make the app default safe when
   `FLUTTER_TEST` is set? Choice: no. Rationale: test hooks in production code paths are a smell
   and the gate's decoy check already catches regressions. Revisit: if a future regression slips
   past both the Dart test and the gate.
5. **What guard counts as done (research Q3).** Choice: both a Dart-level test (legacy list empty
   under `AppStorage`) and an environment-level decoy check, the latter both as an
   implementer-only guard script and permanently in `check.ps1`. Rationale: the Dart test proves
   the seam; the decoy check proves the observable outcome and catches any future code that reads
   the real environment. Revisit: drop the gate check if it ever causes Flutter tool trouble.
6. **Does overriding `APPDATA` break the Flutter tool (research Q3).** Finding: Flutter 3.50.2
   reads `.flutter_settings` from `%APPDATA%` and `unified_analytics` keeps its state under
   `AppData`; with a stand-in the tool runs with default settings and would show first-run
   analytics state, which `FLUTTER_SUPPRESS_ANALYTICS=true` turns off. `flutter test` does not
   depend on `flutter config` values here (`sqlite3` 2.9.4 uses no build hooks; the pub cache is
   under `%LOCALAPPDATA%`). Choice: override is safe for `flutter test`; Phase 1 step 3 proves it
   before anything else runs. Fallback if the tool fails under the stand-in: do not run any test
   against the real `APPDATA`; copy only the Flutter tool's own `%APPDATA%\.flutter_settings`
   file (read-only) into the scratch folder and retry; if it still fails, skip all environment
   runs, rely on the Dart-level test, and report it. Revisit: if a Flutter upgrade starts
   needing settings for `flutter test`.
7. **Where the secure-store file lives (research Q4).** Finding (pub cache, read-only):
   `flutter_secure_storage_windows` 3.1.2 is a Dart FFI plugin whose `.dat` path is
   `path_provider`'s `getApplicationSupportDirectory()` (DPAPI-encrypted JSON); native code only
   serves the legacy method channel, and 9.2.4 defaults `useBackwardCompatibility` to false. In
   unit tests the store is mocked (`setMockInitialValues`, in-memory fakes) and `path_provider` is
   mocked to temp, so tests cannot reach the real `.dat` except through the legacy move.
   Consequence: in the integration smoke, calling `useSmokeDirectory()` first moves the probe
   into the smoke folder. Revisit: on a `flutter_secure_storage` major upgrade (4.x Windows
   changes storage).
8. **Integration smoke scope.** Question: fix the smoke's legacy scan and real-store probe now
   or later? Choice: now (Phase 4): `useSmokeDirectory()` sets the override, and both
   secure-storage tests call it first, so the probe never rewrites the installed app's key file.
   The old-folder delete moves to `setUpAll` in `first_launch_test.dart`. Test 1's read-only
   look at the real app-support path stays. Rationale: the smoke runs on every release and has
   the same exposure; the fix is a few lines. Revisit: if the user wants the smoke to prove the
   real key file works, add a separate opt-in check.
9. **Who runs the integration tests.** Choice: not the implementer; a manual step for the user.
   Rationale: they launch a real app whose `path_provider_windows` uses the known-folder API and
   ignores `APPDATA`, so no stand-in can guard them (and test 1 asserts the support path starts
   with `APPDATA`, which a stand-in would break). After this plan, they touch the real folder only
   to read its path. Revisit: if a release needs them run by an agent, do it only on fixed code.
10. **Verifying "including while the app has it open".** Choice: the guard's `-Lock` opens the
    `com.example\AzeRPG\azerpg.sqlite3` decoy with `FileShare.ReadWrite` (SQLite's share mode on
    Windows: no delete share) for the whole run; the full fixed-code run must pass with all decoys
    byte-identical. Rationale: on the unfixed code a held database still loses the keys file
    (keys move first, then the copy-then-delete throws errno 32); with the fix nothing is
    attempted, so it must pass untouched. Revisit: none.
11. **Proving the check catches the bug.** Choice: Phase 1 runs before any edit; a temporary
    probe test first confirms the stand-in reaches the test process, and only then
    `database_location_test.dart` runs with `-ExpectMoved`. Phases 2 and 3 add sabotage checks
    (override line commented out) with the same and the gate's own stand-in. All of these use
    scratch `APPDATA`, never the real one. Revisit: none.
12. **Guard script location.** Choice: outside the repo, written by the implementer from this
    plan. Rationale: it is a verification tool; the permanent guard is in `check.ps1`.
    Revisit: if decoy runs become routine, move it into `tools/`.
13. **Linux and macOS.** Choice: covered by the same override (it is OS-independent);
    `XDG_DATA_HOME` is pointed at the stand-in in both guards; no Linux or macOS test runs.
    macOS has no legacy folders. Revisit: if tests start running in WSL, run the gate there too.
14. **App behaviour on a locked legacy folder.** Question: fix the app's own keys-first move
    when an older build holds the database? Choice: out of scope; this issue is about tests.
    Revisit: open a separate issue if users run old and new builds at once.
15. **`@visibleForTesting` from `integration_test/`.** Choice: keep the annotation; the
    analyzer treats `integration_test` as test code. If `flutter analyze` reports
    `invalid_use_of_visible_for_testing_member` in `desktop_smoke.dart`, add
    `// ignore: invalid_use_of_visible_for_testing_member` on that line and report it. Revisit:
    none.
16. **Docs (research Q6).** Choice: revise `docs/platform-support.md`'s smoke claim to match
    the new behaviour, and note the `AppStorage` override and the gate's decoy check in
    `docs/operations/testing-strategy.md`. Revisit: none.
17. **Which build is installed on the #389 PC (research Q5).** Out of scope: a question for the
    user/orchestrator, not code. This plan neither confirms nor closes #389.
18. **Recovering data lost on 2026-12-10 (research Q7).** Out of scope: it needs looking under
    the real `%TEMP%`, which is the user's/orchestrator's call.
19. **Phasing.** Choice: four phases: proof first, then the code seam, the gate guard, and the
    smoke. Rationale: Phase 1 must run on unfixed code; each later phase is checkable on its own.
    Revisit: none.
20. **SOP documents.** The Motz .NET/WPF SOPs on `M:\` do not apply to this Flutter repo (user
    approved on #387); not read. No Linear steps; nothing posted to GitHub.

## References

- Issue: mthous72/AzeRPG#391 (related: #369, #389)
- Research: `thoughts/shared/research/2026-12-10-issue-391-tests-delete-app-data-research.md`
- Leak: `client/lib/services/local_database_io.dart:136-152`, `161-233`
- Test harness: `client/test/support/app_storage.dart:14-87`
- Tests: `client/test/database_location_test.dart`
- Gate: `tools/check.ps1:146-160`, scoped env pattern `:269-296`; `tools/git-hooks/pre-push`
- Smoke: `client/integration_test/support/desktop_smoke.dart`,
  `client/integration_test/first_launch_test.dart:23-51`,
  `client/integration_test/relaunch_test.dart:16-32,72-73`
- Docs: `docs/platform-support.md:600-612,714-726`, `docs/operations/testing-strategy.md:23-27,69`
- Pub cache (read-only): `flutter_secure_storage_windows-3.1.2/lib/src/flutter_secure_storage_windows_ffi.dart:177-192,363`;
  `flutter_secure_storage-9.2.4/lib/options/windows_options.dart:26`;
  Flutter SDK `packages/flutter_tools/lib/src/base/config.dart:190-198`,
  `unified_analytics-8.0.18/lib/src/utils.dart:127-142`
