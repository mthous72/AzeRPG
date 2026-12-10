---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#397
branch: fix/issue-397-smoke-moves-old-data
base_commit: 571024a
research: thoughts/shared/research/2026-12-10-issue-397-smoke-moves-old-data-research.md
status: ready
---

# The desktop smoke never moves data from the folders earlier builds used (#397) Implementation Plan

## Overview

`flutter test integration_test -d windows` (run by `tools/check.ps1 -Release`, or by hand as
`docs/platform-support.md` documents) launches a normal debug app process. `flutter test` sets
`FLUTTER_TEST=true` only for `flutter_tester` processes, never for that app (research, Summary).
So #393's guard (`LocalDatabase._underTest`, `local_database_io.dart:163-164`) is off in the
smoke, `migrationSources` returns the real `%APPDATA%\com.example\AzeRPG` and
`...\com.example\azerpg_client`, and the smoke's `LocalDatabase.open()` moves a pre-#369 player's
`azerpg.sqlite3` into `%TEMP%\azerpg-desktop-smoke`, which a smoke run later deletes.

This plan:

1. proves the bug on the unfixed code with content-marked decoys planted in the real, empty
   legacy folders (Phase 1), which also settles research Q5 empirically;
2. adds one `@visibleForTesting` switch, `LocalDatabase.underIntegrationTest`, that feeds the
   existing `_underTest` check, so both `migrationSources` (empty) and `checkTestFolder`
   (database must be in the temp folder) apply in the smoke; the smoke sets it itself, first
   thing in `main()` and in `useSmokeDirectory()`, so it works however the smoke is started, and
   asserts inside the real app process that no source folder is listed (Phase 2);
3. re-runs the full smoke with decoys, plus a sabotage run, to show the decoys stay
   byte-identical (Phase 3);
4. corrects the docs and removes everything the verification generated (Phase 4).

The app's behaviour does not change: in the app `underIntegrationTest` is never set.

Paths are relative to the repository root. The working root is the worktree
`C:\Users\Matthew Houston\source\repos\AzeRPG.worktrees\fix-issue-397-smoke-moves-old-data`
(checked out at `571024a`; `origin/main` is two commits ahead with no change to the files this
plan edits apart from an unrelated hunk at `local_database_io.dart:446`, so no merge is needed to
implement). Never change the main checkout `C:\Users\Matthew Houston\source\repos\AzeRPG`.

The implementer does not commit, stage, push, open a pull request, or post to GitHub.

## SAFETY RULES FOR THE IMPLEMENTER (read first)

The three **real folders** below are in the real Roaming AppData folder. They are empty today
(checked by the orchestrator). Nothing in this plan may move, change or delete a file in them
that this plan did not put there.

- `%APPDATA%\com.example\AzeRPG`
- `%APPDATA%\com.example\azerpg_client`
- `%APPDATA%\io.github.mthous72\AzeRPG` (the installed app's own folder)

1. **Unit tests and `tools/check.ps1` (without `-Release`)** run only under the 391 decoy guard
   with a stand-in `APPDATA`: write `Invoke-DecoyGuard.ps1` outside the repo exactly as in
   `thoughts/shared/plans/2026-12-10-issue-391-tests-delete-app-data-plan.md` ("The decoy guard
   script", lines 55-151) and use it as described there. "Guarded: `<command>`" below means that
   script with a new `-Scratch` folder under `%TEMP%` and `-WorkDir` as given.
2. **The integration smoke** (`flutter test integration_test...` with `-d windows`) may be run
   ONLY through the smoke guard script below, which, immediately before each run, refuses to
   start if any of the three real folders contains a file, or if `%TEMP%\azerpg-desktop-smoke`
   already exists (it could hold a player's data moved by an earlier smoke run). If it refuses:
   STOP, report what it found, and never move, copy, open or delete those files.
3. **Decoys in the real folders** are planted only by the smoke guard, at the exact file names
   the migration reads, each holding a unique marker string (`azerpg #397 decoy <relpath>
   <guid>`). The guard removes, in a `finally`, only files whose content is exactly its own
   marker (wherever they ended up, including the smoke folder), removes folders it created if
   they are empty, and then checks that all three real folders contain no files, on success and
   on failure. If a file is left that is not its own decoy, it reports it loudly and touches it
   no further.
4. **The proof-of-bug run on the unfixed code (Phase 1)** follows rules 2-3 exactly. Decoys
   found moved into the smoke folder = bug shown. The guard then removes the smoke folder (it
   did not exist before the run, so it holds only that run's smoke data and the decoys) and
   confirms the real folders are empty.
5. **Never run `tools/check.ps1 -Release`** (it builds and copies release artifacts). Run the
   smoke only as `flutter test integration_test[/<file>] -d windows` from `client/`, through the
   smoke guard.
6. **App windows**: the test runner normally closes the app. The smoke guard records the
   `azerpg_client` process ids before each run and, afterwards, stops only new ones whose
   executable is under this worktree's `client\build\`. Never stop any other process (an
   installed AzeRPG may be running).
7. Never read, list, copy or write anything else under the real `%APPDATA%` or `%LOCALAPPDATA%`.
   `flutter pub get`, `dart format`, `flutter analyze` and `flutter create --platforms=windows`
   open no database and may run directly from `client/`.
8. Before any smoke run, `FLUTTER_TEST` must be unset in your shell (the guard checks), and
   `client\windows\runner\Runner.rc` must name `CompanyName` `io.github.mthous72` and
   `ProductName` `AzeRPG` (the guard checks). With Flutter's default `com.example` /
   `azerpg_client` names the app's own support folder would BE a real legacy folder.

### The smoke guard script

Write this file **outside the repository** (session scratch folder) as
`Invoke-SmokeDecoyGuard.ps1`. Do not add it to the repo. Run it in a fresh process:
`pwsh -NoProfile -File <path>\Invoke-SmokeDecoyGuard.ps1 ...`.

```powershell
<#
Runs the Windows desktop smoke with content-marked decoys in the real, empty folders builds
before #369 used, then removes them and reports whether any decoy moved (#397).
  -Client       this worktree's client\ folder
  -Target       'integration_test' (both launches) or 'integration_test/first_launch_test.dart'
  -ExpectMoved  the Phase 1 proof: succeed only if the com.example\AzeRPG database decoy was
                moved into the smoke folder
#>
param(
    [Parameter(Mandatory)][string]$Client,
    [Parameter(Mandatory)][string]$Target,
    [switch]$ExpectMoved
)
$ErrorActionPreference = 'Stop'
$Client = (Resolve-Path $Client).Path
$roaming = [IO.Path]::GetFullPath([Environment]::GetFolderPath('ApplicationData')).TrimEnd('\')
if ($env:APPDATA.TrimEnd('\') -ne $roaming) { throw "APPDATA ($env:APPDATA) is not the real Roaming folder ($roaming); use a fresh shell" }
if ($env:FLUTTER_TEST) { throw 'FLUTTER_TEST is set in this shell; unset it first' }
$rc = Get-Content (Join-Path $Client 'windows\runner\Runner.rc') -Raw
if ($rc -notmatch 'VALUE "CompanyName", "io\.github\.mthous72"' -or $rc -notmatch 'VALUE "ProductName", "AzeRPG"') {
    throw 'windows\runner\Runner.rc is not configured (run tool\configure_windows_runner.ps1)'
}
$realFolders = @('com.example\AzeRPG', 'com.example\azerpg_client', 'io.github.mthous72\AzeRPG') |
    ForEach-Object { Join-Path $roaming $_ }
function Get-RealFiles { @($realFolders | Where-Object { Test-Path $_ } |
        ForEach-Object { Get-ChildItem $_ -Recurse -File -Force }) }
$existing = Get-RealFiles
if ($existing) { throw "STOP: real folders hold files; touching nothing: $($existing.FullName -join ', ')" }
$smoke = Join-Path ([IO.Path]::GetTempPath()) 'azerpg-desktop-smoke'
if (Test-Path $smoke) { throw "STOP: $smoke already exists and may hold moved player data; touching nothing" }

$decoys = @('com.example\AzeRPG\azerpg.sqlite3', 'com.example\AzeRPG\flutter_secure_storage.dat',
    'com.example\azerpg_client\azerpg.sqlite3')
$markers = @{}
$createdDirs = [System.Collections.Generic.List[string]]::new()
$code = -1
$before = @(Get-Process azerpg_client -ErrorAction SilentlyContinue | ForEach-Object Id)
try {
    foreach ($decoy in $decoys) {
        $file = Join-Path $roaming $decoy
        $dir = Split-Path $file
        foreach ($d in @((Split-Path $dir), $dir)) {
            if (-not (Test-Path $d)) { New-Item -ItemType Directory $d | Out-Null; $createdDirs.Add($d) }
        }
        $markers[$decoy] = "azerpg #397 decoy $decoy $([guid]::NewGuid())"
        [IO.File]::WriteAllText($file, $markers[$decoy])
    }
    Push-Location $Client
    try { & flutter test $Target -d windows; $code = $LASTEXITCODE }
    finally { Pop-Location }
}
finally {
    Get-Process azerpg_client -ErrorAction SilentlyContinue |
        Where-Object { $_.Id -notin $before -and $_.Path -and $_.Path.StartsWith((Join-Path $Client 'build'), 'OrdinalIgnoreCase') } |
        Stop-Process -Force
    $changed = @($decoys | Where-Object {
            $f = Join-Path $roaming $_
            -not (Test-Path $f) -or [IO.File]::ReadAllText($f) -ne $markers[$_] })
    $inSmoke = @()
    if (Test-Path $smoke) {
        $inSmoke = @(Get-ChildItem $smoke -Recurse -File -Force | Where-Object {
                $_.Length -lt 4096 -and $markers.Values -contains [IO.File]::ReadAllText($_.FullName) })
    }
    Write-Host "Smoke exit code: $code"
    Write-Host "Decoys moved or changed: $(if ($changed) { $changed -join ', ' } else { 'none' })"
    Write-Host "Decoys found in the smoke folder: $(if ($inSmoke) { $inSmoke.FullName -join ', ' } else { 'none' })"
    # Remove only our own decoys, by exact content.
    foreach ($decoy in $decoys) {
        $f = Join-Path $roaming $decoy
        if ((Test-Path $f) -and [IO.File]::ReadAllText($f) -eq $markers[$decoy]) { Remove-Item $f -Force }
    }
    # The smoke folder did not exist before this run, so it holds only this run's data.
    if (Test-Path $smoke) { Remove-Item $smoke -Recurse -Force }
    for ($i = $createdDirs.Count - 1; $i -ge 0; $i--) {
        $d = $createdDirs[$i]
        if ((Test-Path $d) -and -not (Get-ChildItem $d -Force)) { Remove-Item $d }
    }
    $left = Get-RealFiles
    if ($left) {
        Write-Host "SAFETY: files left in the real folders (not touched further): $($left.FullName -join ', ')" -ForegroundColor Red
        exit 3
    }
    Write-Host 'Real folders: empty'
}
$movedToSmoke = $changed -contains 'com.example\AzeRPG\azerpg.sqlite3' -and $inSmoke.Count -gt 0
if ($ExpectMoved) { if ($movedToSmoke) { exit 0 } else { exit 1 } }
if ($code -ne 0) { exit $code }
if ($changed) { exit 2 }
exit 0
```

Notes: `exit` inside `finally` is deliberate: exit code 3 overrides everything when a real
folder is not empty afterwards. The `$smoke` path matches the Dart side
(`Directory.systemTemp` = `GetTempPath`, `desktop_smoke.dart:8-9`). In the success criteria,
**"smoke-guarded: `<target>`"** means this script with `-Client <worktree>\client` and
`-Target <target>`.

## Current State Analysis

- `_databaseFile()` (`client/lib/services/local_database_io.dart:136-159`) reads
  `Platform.environment` (137) and `Directory.systemTemp.path` (138), runs `checkTestFolder` on
  the support and documents folders (147-149), then loops over
  `migrationSources(os:, environment:)` calling `migrateLegacyFolder` (152-155).
- `_underTest` (163-164) is `environment['FLUTTER_TEST'] == 'true'`. `migrationSources`
  (173-178) is empty under test, else `legacySupportFolders` (204-223). `checkTestFolder`
  (186-195) throws under test unless the folder is the temp root or inside it.
- `flutter test integration_test -d windows` launches the app via `DesktopDevice.startApp` with
  only engine-switch variables plus the inherited environment; `FLUTTER_TEST` is never added
  (research: `flutter_platform.dart:479-488`, `integration_test_device.dart:59-65`,
  `desktop_device.dart:121-127,236-337`). So both guards are off in the smoke.
- The smoke: `useSmokeDirectory()` (`client/integration_test/support/desktop_smoke.dart:25-27`)
  only swaps `PathProviderPlatform.instance`. `first_launch_test.dart:57-59` and
  `relaunch_test.dart:34-35` call `useSmokeDirectory()` then `LocalDatabase.open()`. In
  `first_launch_test`, test 2 (46-55) already created `smoke\flutter_secure_storage.dat`, so the
  migration moves the old database (and side files) but not the old keys file
  (`local_database_io.dart:241-245`). A non-SQLite decoy is then set aside in the smoke folder as
  `azerpg.sqlite3.corrupt-<ms>` (`setAside`, 297-304) and the smoke goes on with a fresh
  database.
- `first_launch_test` test 1 (34-44) reads the real `getApplicationSupportDirectory()` and
  asserts it starts with `APPDATA`; it never opens the database.
- `tools/check.ps1:299` runs the smoke plainly (no define, no env change, no decoy check).
- The worktree has no `client/windows` (not tracked, not ignored) and no `.dart_tool`; the
  smoke needs a Windows runner, which `check.ps1` generates in its build worktree with
  `flutter create --org io.github.mthous72 --platforms=windows .` and
  `client/tool/configure_windows_runner.ps1` (`check.ps1:230-236`).
- `docs/platform-support.md:731-736` describes the exposure as accepted and runs two sentences
  into one line (736).

## Desired End State

- In the smoke app process, `LocalDatabase.migrationSources(...)` is empty and
  `checkTestFolder` is active, whether the smoke is run by `tools/check.ps1 -Release` or by hand
  (`cd client; flutter test integration_test -d windows`), because the smoke code sets
  `LocalDatabase.underIntegrationTest = true` itself.
- `first_launch_test` asserts, inside the real app process and before opening the database,
  that no folder is listed to move from.
- In the app nothing changes: `underIntegrationTest` is false, `FLUTTER_TEST` is absent, the
  #369 move runs as before.
- Verified: on the unfixed code the smoke moves a real-folder decoy into the smoke folder; on
  the fixed code the full smoke passes with all decoys byte-identical; with the switch
  sabotaged, the smoke's own assertion fails before anything is moved.

### Key Discoveries:
- The only tool-to-app channels in an integration run are the inherited environment, engine
  switches and `--dart-define`s (research, Architecture). A switch set by the smoke's own Dart
  code needs none of them.
- Feeding the switch into `_underTest` (not only into `migrationSources`) also turns on
  `checkTestFolder` in the smoke, so a future smoke test that forgets `useSmokeDirectory()`
  before `open()` fails with a `StateError` instead of reading the real support folder. The
  smoke folder passes that check: it is inside `Directory.systemTemp` in the same process
  (research Summary, last bullet).
- `client/lib/main.dart:35` is the only `LocalDatabase.open()` in `client/lib`; the smoke builds
  `AzeRpgApp(localDatabase: database)` itself, so the app's start-up path is never taken in the
  smoke.

## What We're NOT Doing

- Not setting `FLUTTER_TEST` around the integration step (decision 2).
- Not adding a `--dart-define` to `check.ps1` or reading one in `client/lib` (decision 3).
- Not changing `tools/check.ps1` at all, and not adding a permanent decoy check to the
  `-Release` integration step (decision 4).
- Not using a stand-in `APPDATA` for the smoke, and not changing `first_launch_test` test 1
  (decision 5).
- Not changing the app's #369 move (folder list, order, keys-first ordering).
- Not running `tools/check.ps1 -Release` or `flutter run`; not running tests on Linux/macOS.
- Not committing either guard script or the generated `client/windows` folder.
- Not committing, staging, pushing, opening a pull request, or posting to GitHub.

## Implementation Approach

One switch on `LocalDatabase`, consistent with #393: `_underTest` becomes
"`underIntegrationTest` or `FLUTTER_TEST=true`", so the two existing guards serve both kinds of
test run. The smoke sets it in a helper called first in each smoke file's `main()` and again in
`useSmokeDirectory()`. Unit tests pin the switch; the smoke pins it in the real process. Proof
runs before any edit.

---

## Phase 1: Prepare and prove the bug (no code changes)

### Overview
On the unfixed code (worktree at `571024a`, clean except `thoughts/`), show that the smoke moves
a decoy from the real `com.example\AzeRPG` into the smoke folder. This also answers research Q5:
a moved decoy means `_underTest` was false in the smoke app, i.e. `FLUTTER_TEST` was not `true`
there.

### Steps:

1. `git status --porcelain --untracked-files=all > <scratch>\untracked-before.txt` (only the
   research doc should be listed).
2. In `client/`: `flutter pub get`.
3. In `client/`: `flutter create --org io.github.mthous72 --platforms=windows .`, then
   `pwsh -NoProfile -File tool\configure_windows_runner.ps1`. Then `git diff --stat` must be
   empty (no tracked file changed). If `flutter create` changed a tracked file, restore it with
   `git restore <file>` (safe: there are no edits yet) and note it. Confirm `Runner.rc` shows
   `CompanyName` `io.github.mthous72` and `ProductName` `AzeRPG`.
4. Write `Invoke-SmokeDecoyGuard.ps1` and `Invoke-DecoyGuard.ps1` in the scratch folder (see
   Safety Rules).
5. Smoke-guarded with `-ExpectMoved`: `integration_test/first_launch_test.dart` (only the first
   launch, so the moved decoy is still in the smoke folder when the guard looks). Expected:
   script exit 0, "Decoys moved or changed" lists at least `com.example\AzeRPG\azerpg.sqlite3`,
   "Decoys found in the smoke folder" lists a `...\azerpg-desktop-smoke\azerpg.sqlite3.corrupt-*`
   file, and "Real folders: empty". Record the output.
   - If the guard refuses to start (rule 2): STOP and report.
   - If it exits 1 (nothing moved): STOP and report; the research finding does not hold on this
     machine and the plan must be revisited (decision 9).
   - If it exits 3: STOP and report immediately.

### Success Criteria:

#### Automated Verification:
- [x] Step 3: `git diff --stat` is empty after generating the runner; `Runner.rc` names are right
- [x] Step 5 smoke-guarded `-ExpectMoved` run exits 0 and reports "Real folders: empty"
- [x] `%TEMP%\azerpg-desktop-smoke` does not exist afterwards
- [x] `git status --porcelain` shows no tracked changes

#### Manual Verification:
- None.

---

## Phase 2: The smoke tells LocalDatabase it is a test run

### Overview
Add the switch, set it from the smoke, assert it in the smoke, and pin it with unit tests.

### Changes Required:

#### 1. The switch
**File**: `client/lib/services/local_database_io.dart`
**Changes**: add the field above `_underTest` and fold it in (163-164); update the doc comments
of `_underTest`, `migrationSources` (166-172) and `checkTestFolder` (180-185) to mention the
smoke. No other code changes; `_databaseFile()` is unchanged.

```dart
  /// Set by the desktop smoke (`client/integration_test/`), which runs as a
  /// normal app process: `flutter test integration_test` does not set
  /// `FLUTTER_TEST` there, so without this the smoke would move a player's
  /// data from the folders earlier builds used into its own folder, which
  /// it deletes (#397). Never set in the app.
  @visibleForTesting
  static bool underIntegrationTest = false;

  /// Whether this process runs tests: under `flutter test`, which sets
  /// `FLUTTER_TEST=true` for the test runner (#392), or in the desktop
  /// smoke, which sets [underIntegrationTest] (#397).
  static bool _underTest(Map<String, String> environment) =>
      underIntegrationTest || environment['FLUTTER_TEST'] == 'true';
```

In `migrationSources`' doc: "Empty under test (#392, #397)." In `checkTestFolder`'s doc:
"Under test (see [_underTest]) ...".

#### 2. The smoke sets it
**File**: `client/integration_test/support/desktop_smoke.dart`
**Changes**: import `package:azerpg_client/services/local_database.dart`; add `markSmokeRun()`;
`useSmokeDirectory()` calls it first; update its doc comment.

```dart
/// Tells [LocalDatabase] this process is the desktop smoke, so it lists no
/// earlier folders to move data from and only opens a database inside the
/// temp folder. `flutter test` sets `FLUTTER_TEST` only for unit tests, not
/// for the app it launches here (#397). Each smoke file calls it first in
/// `main()`.
void markSmokeRun() {
  LocalDatabase.underIntegrationTest = true;
}

/// Points every `path_provider` folder at [smokeDirectory], so the database
/// and the secure-storage file are kept there (#391), and marks the smoke
/// run (#397).
void useSmokeDirectory() {
  markSmokeRun();
  PathProviderPlatform.instance = _SmokePathProvider();
}
```

#### 3. Both smoke files call it first, and the first launch checks it
**File**: `client/integration_test/first_launch_test.dart`
**Changes**: `markSmokeRun();` right after `IntegrationTestWidgetsFlutterBinding.ensureInitialized();`
(line 24). In the `testWidgets` (57-59), between `useSmokeDirectory();` and
`LocalDatabase.open()`:

```dart
    // In this app process flutter test sets no FLUTTER_TEST; the smoke's own
    // switch must keep the folders earlier builds used out of reach (#397).
    expect(
        LocalDatabase.migrationSources(
            os: Platform.operatingSystem, environment: Platform.environment),
        isEmpty);
```

Test 1 (34-44) is unchanged (it reads a path, never opens the database).

**File**: `client/integration_test/relaunch_test.dart`
**Changes**: `markSmokeRun();` right after `ensureInitialized()` (line 17).

#### 4. Unit tests
**File**: `client/test/database_location_test.dart`
**Changes**: add a group after `under flutter test` (adapt to the file; `dart format`):

```dart
  // #397: the desktop smoke runs without FLUTTER_TEST and sets the switch.
  group('in the desktop smoke', () {
    tearDown(() => LocalDatabase.underIntegrationTest = false);

    test('the switch is off unless the smoke sets it', () {
      expect(LocalDatabase.underIntegrationTest, isFalse);
    });

    test('lists no folders to move from, without FLUTTER_TEST', () {
      LocalDatabase.underIntegrationTest = true;
      expect(
          LocalDatabase.migrationSources(
              os: 'windows',
              environment: {'APPDATA': r'C:\Users\p\AppData\Roaming'}),
          isEmpty);
      expect(
          LocalDatabase.migrationSources(
              os: 'linux', environment: {'HOME': '/home/p'}),
          isEmpty);
    });

    test('refuses a database folder outside the temp folder', () {
      LocalDatabase.underIntegrationTest = true;
      final temp = Directory.systemTemp.path;
      expect(
          () => LocalDatabase.checkTestFolder('$temp/azerpg-desktop-smoke',
              environment: const {}, tempRoot: temp),
          returnsNormally);
      expect(
          () => LocalDatabase.checkTestFolder(
              '${Directory.current.path}/RealAppData',
              environment: const {},
              tempRoot: temp),
          throwsStateError);
    });
  });
```

The existing `a release build still lists the folders to move from` test stays and still pins
the app's behaviour (switch off, no `FLUTTER_TEST`: 2 folders).

### Success Criteria:

#### Automated Verification:
- [x] `cd client; dart format --output=none --set-exit-if-changed .` passes
- [x] `cd client; flutter analyze` passes (it covers `integration_test/`; see decision 10 if it
      reports `invalid_use_of_visible_for_testing_member`)
- [x] Guarded: `flutter test test/database_location_test.dart` (WorkDir `client`) passes, no
      decoy changed
- [x] Guarded: `pwsh -NoProfile -File tools/check.ps1` (WorkDir = worktree root) passes, outer
      guard reports no decoy changed (note: the gate's `dart format`/`flutter analyze` must not
      see the generated `client/windows` as a problem; if they do, see decision 12)
- [x] `git grep -n "underIntegrationTest" -- client/lib` shows only the field and `_underTest`
- [x] `git grep -n "markSmokeRun()" -- client/integration_test` shows a call in both test files'
      `main()` and in `useSmokeDirectory()`

#### Manual Verification:
- None (Phase 3 verifies the smoke).

---

## Phase 3: Verify the fixed smoke keeps the decoys

### Overview
Run the whole smoke on the fixed code with decoys in all three legacy paths, then a sabotage run.

### Steps:
1. Smoke-guarded: `integration_test` (both launches). Expected: exit 0; "Smoke exit code: 0";
   "Decoys moved or changed: none"; "Decoys found in the smoke folder: none"; "Real folders:
   empty". The smoke prints `app-support folder: ...\io.github.mthous72\AzeRPG`.
2. Sabotage: make `markSmokeRun()`'s body a no-op (comment out the assignment). Smoke-guarded:
   `integration_test/first_launch_test.dart`. Expected: the `plays offline` test fails at the
   new `migrationSources` `isEmpty` expectation (before `open()`), script reports a non-zero
   smoke exit code, "Decoys moved or changed: none", "Real folders: empty". Restore the line;
   `git diff` of `desktop_smoke.dart` must match Phase 2.
3. After each run, `Test-Path "$env:TEMP\azerpg-desktop-smoke"` is false (the guard removed it)
   and no `azerpg_client` process started from `client\build\` is running.

### Success Criteria:

#### Automated Verification:
- [x] Step 1 exits 0 with all four lines as expected
- [x] Step 2 reports a failing smoke, no decoy changed, real folders empty; the line is restored
- [x] Guarded (391 guard): `flutter test test/database_location_test.dart` passes again after
      the restore

#### Manual Verification:
- [ ] (User, before the next release) `pwsh tools/check.ps1 -Release` passes its
      "Windows integration tests" step.

---

## Phase 4: Docs and cleanup

### Changes Required:

#### 1. Smoke docs
**File**: `docs/platform-support.md` (731-736)
**Changes**: replace the paragraph from "The smoke keeps its database..." to the end of line 736
with two paragraphs:

> The smoke keeps its database and its secure-storage entry in a temporary
> `azerpg-desktop-smoke` folder, so it never reads, replaces or deletes a player's saved
> OpenRouter key (#391). It never looks in the folders builds before #369 used
> (`%APPDATA%\com.example\...`) either: `flutter test` does not set `FLUTTER_TEST` in the app it
> launches for integration tests, so the smoke tells the app's database code itself that it is a
> test run, and checks that no earlier folder is listed (#397). Its only look at the real
> app-support folder is reading the folder's path.
>
> `tools/check.ps1 -Release` runs the smoke after the Windows build; run that before every
> release.

**File**: `docs/operations/testing-strategy.md` (after the `useIsolatedAppStorage()` paragraph,
line 27)
**Changes**: one sentence: the desktop smoke in `client/integration_test/` runs as a normal app
process, where `flutter test` sets no `FLUTTER_TEST`, so each smoke file calls `markSmokeRun()`
(`integration_test/support/desktop_smoke.dart`) first, which turns on the same guards (#397).

#### 2. Cleanup
- Delete `client/windows` and every other untracked path that is not in
  `untracked-before.txt` and is not one of this plan's files (compare
  `git status --porcelain --untracked-files=all`). Ignored folders (`client/.dart_tool`,
  `client/build`) may stay.
- Delete the scratch guard folders under `%TEMP%` (`azerpg-391-guard-*`), never anything else.

### Success Criteria:

#### Automated Verification:
- [x] `git status --porcelain --untracked-files=all` lists only:
      `client/lib/services/local_database_io.dart`, `client/test/database_location_test.dart`,
      `client/integration_test/support/desktop_smoke.dart`,
      `client/integration_test/first_launch_test.dart`,
      `client/integration_test/relaunch_test.dart`, `docs/platform-support.md`,
      `docs/operations/testing-strategy.md`, and the #397 research and plan in
      `thoughts/shared/`
- [x] `cd client; dart format --output=none --set-exit-if-changed .` and `flutter analyze` pass
- [x] The three real folders contain no files (`Get-ChildItem -Recurse -File` on each is empty)
      and `%TEMP%\azerpg-desktop-smoke` does not exist

#### Manual Verification:
- [ ] Docs read correctly; line 736's run-together sentences are split.

---

## Testing Strategy

### Unit Tests:
- `database_location_test.dart` `in the desktop smoke` group: the switch defaults off; with it
  on, `migrationSources` is empty without `FLUTTER_TEST` (Windows, Linux) and `checkTestFolder`
  accepts the smoke folder and refuses one outside temp. Existing #392 tests unchanged.

### Integration Tests:
- `first_launch_test` asserts, in the real app process, that `migrationSources` with the real
  environment is empty before opening the database. This runs on every `check.ps1 -Release`
  and every manual smoke run, so a regression fails the smoke before anything moves.

### Environment-level checks (implementer only):
- Phase 1 proof on unfixed code; Phase 3 full run and sabotage run, all with content-marked
  decoys in the real empty legacy folders, removed afterwards.

## Performance Considerations

None.

## Migration Notes

None. The app's data locations and #369 move are unchanged. Rollback is reverting the commit.

## Decisions Made Autonomously

1. **Which switch protects the smoke (research Q1).** Question: a `--dart-define` passed by
   `check.ps1:299`, a `@visibleForTesting` value set by the smoke code, or both? Choice: one
   `@visibleForTesting static bool underIntegrationTest` on `LocalDatabase`, folded into the
   existing `_underTest`, set by the smoke itself via `markSmokeRun()` (first in each smoke
   file's `main()`, and in `useSmokeDirectory()`). Rationale: covers both `check.ps1 -Release`
   and the documented manual command with no caller cooperation; reuses #393's
   `_underTest`/`migrationSources`/`checkTestFolder` instead of a parallel concept (unlike the
   391 plan's dropped `legacyFoldersOverride`), so the smoke also gets the temp-folder check.
   Revisit: if more process-level test modes appear, replace the bool with an enum.
2. **Setting `FLUTTER_TEST` around the integration step (research Q3).** Choice: ruled out.
   Rationale: it reaches the app only through the inherited environment, so it would not
   protect a manual run; in a debug app it flips `defaultTargetPlatform` to Android
   (`_platform_io.dart:30-35`) and changes binding selection (`_binding_io.dart:17-23`), so the
   smoke would no longer test the Windows app; and the Flutter tool itself would run with it.
   Revisit: never, unless Flutter starts setting it for integration apps itself (then the switch
   is merely redundant).
3. **Belt-and-braces `--dart-define`.** Choice: not added. Rationale: it would only cover the
   `check.ps1` path, which the code switch already covers; the one extra case it would catch (a
   smoke test opening the database before setting the switch) is already covered by calling
   `markSmokeRun()` first in `main()`, which also makes `checkTestFolder` throw if a test forgets
   `useSmokeDirectory()`. A compile-time test flag in `client/lib` would also be a second
   concept. Revisit: if a smoke file is added without `markSmokeRun()` and slips through review.
4. **Permanent decoy check in `check.ps1 -Release` (research Q2).** Choice: no; the real-folder
   decoy check is an implementer verification step only (Phases 1 and 3), and `check.ps1` is not
   changed. Rationale: a release script that writes files into a player's real Roaming folders is
   riskier than the bug it guards: if killed between planting and its `finally`, a decoy
   `flutter_secure_storage.dat` or `azerpg.sqlite3` would be left where the installed app's #369
   move picks it up (an unreadable keys file, a "corrupt" database set aside); and on a release
   machine with real pre-#369 data it could only skip. The permanent guard is instead the smoke's
   own in-process assertion plus the unit tests. Revisit: if the smoke regresses despite the
   assertion, add a skip-if-not-empty decoy step to `-Release` with a `finally` cleanup.
5. **Stand-in `APPDATA` for the smoke (research Q2).** Choice: not used; test 1 is not changed.
   Rationale: `path_provider_windows` uses the known-folder API, so a stand-in does not move the
   app's folders, breaks test 1's `APPDATA` comparison, and would also run the debug build
   (CMake/MSBuild/NuGet) with a fake `APPDATA`. Decoys in the real, empty folders are the
   realistic proof. Revisit: none.
6. **Fold into `_underTest` vs. only `migrationSources`.** Choice: fold into `_underTest`, so
   `checkTestFolder` is also active in the smoke. Rationale: the smoke folder is inside
   `Directory.systemTemp` in the same process, so it passes; a smoke test that forgot
   `useSmokeDirectory()` would fail instead of opening the real support folder. Revisit: if the
   smoke ever needs a database outside temp.
7. **Where the smoke sets the switch.** Choice: `markSmokeRun()` in `desktop_smoke.dart`, called
   first in both smoke files' `main()`, and from `useSmokeDirectory()`. Rationale: `main()`
   covers every test in the file before any can open the database; `useSmokeDirectory()` covers
   a future smoke file that only calls that. Test 1 does not open the database, so it is
   unaffected. Revisit: none.
8. **In-process assertion in the smoke.** Choice: `first_launch_test` expects
   `migrationSources(os: Platform.operatingSystem, environment: Platform.environment)` to be
   empty before `open()`. Rationale: proves the switch works in the real app process on every
   smoke run and fails before anything is moved (Phase 3 sabotage shows it). Revisit: none.
9. **Research Q5 (environment inside the smoke not checked by running).** Choice: Phase 1's
   proof run on the unfixed code answers it: a decoy moved means `_underTest` was false, i.e.
   `FLUTTER_TEST` was not `true` in the app. If nothing moves, the implementer stops and reports
   (the fix would still be harmless, but the plan's premise would need revisiting). No temporary
   print is added. Revisit: if Phase 1 exits 1.
10. **`@visibleForTesting` used from `integration_test/`.** Choice: keep the annotation; the
    analyzer treats `integration_test/` as test code. If `flutter analyze` reports
    `invalid_use_of_visible_for_testing_member` in `desktop_smoke.dart` or
    `first_launch_test.dart`, add `// ignore: invalid_use_of_visible_for_testing_member` on those
    lines and report it. Revisit: none.
11. **Decoy naming.** Question: "uniquely named" decoys vs. "the exact paths the migration
    reads". Choice: exact file names (`azerpg.sqlite3`, `flutter_secure_storage.dat`) with unique
    per-run content markers containing a GUID; removal and the smoke-folder search match by
    content. Rationale: only the exact names exercise the migration; content markers make every
    removal provably ours. Revisit: none.
12. **Generated Windows runner in the worktree.** Choice: generate `client/windows` with
    `flutter create --org io.github.mthous72 --platforms=windows .` and
    `tool/configure_windows_runner.ps1` in Phase 1 (before edits, so any tracked change can be
    restored safely), keep it through Phase 3, delete it in Phase 4. The smoke guard refuses to
    run unless `Runner.rc` names `io.github.mthous72`/`AzeRPG`, because with the default names
    the app's own support folder would be the real `com.example\azerpg_client`. If the gate's
    `dart format`/`flutter analyze` trips on `client/windows` (it contains no Dart), delete it
    before the guarded `check.ps1` run and regenerate it for Phase 3. Revisit: if
    `client/windows` is ever committed.
13. **Smoke folder already present before a run.** Choice: the guard refuses (STOP) instead of
    deleting it. Rationale: on this machine an earlier smoke could have moved real data into it.
    Revisit: none.
14. **Which launches the proof runs.** Choice: Phase 1 runs only `first_launch_test.dart`, so the
    set-aside decoy is still in the smoke folder to be found (the relaunch deletes the folder);
    Phase 3 runs both. Revisit: none.
15. **Docs (research Q4).** Choice: rewrite `docs/platform-support.md` 731-736 (exposure fixed;
    split the run-together sentence) and add one sentence to `testing-strategy.md`. The
    `check.ps1` help text is unchanged because the script is unchanged. Revisit: none.
16. **Phasing.** Choice: four phases: proof first (must be on unfixed code), then the code,
    the smoke verification, docs and cleanup. Revisit: none.
17. **SOP documents, Linear, GitHub.** The Motz .NET/WPF SOPs on `M:\` do not apply (user
    approved on #387); not read. No Linear steps; nothing posted to GitHub.

## References

- Issue: mthous72/AzeRPG#397 (related: #369, #391, #392, #393)
- Research: `thoughts/shared/research/2026-12-10-issue-397-smoke-moves-old-data-research.md`
- 391 plan (decoy guard script, format): `thoughts/shared/plans/2026-12-10-issue-391-tests-delete-app-data-plan.md`
- Code: `client/lib/services/local_database_io.dart:136-223,233-247,297-304`
- Smoke: `client/integration_test/support/desktop_smoke.dart:8-38`,
  `client/integration_test/first_launch_test.dart:23-59`,
  `client/integration_test/relaunch_test.dart:16-35,75-76`
- Tests: `client/test/database_location_test.dart:232-290`
- Gate: `tools/check.ps1:153-188,230-236,299`
- Docs: `docs/platform-support.md:712-740`, `docs/operations/testing-strategy.md:23-27,69-72`
