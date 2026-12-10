---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#389
branch: fix/issue-389-openrouter-key-windows
base_commit: 9ab69d7
research: thoughts/shared/research/2026-12-10-issue-389-openrouter-key-windows-research.md
status: ready
---

# OpenRouter key survives on Windows (#389) Implementation Plan

## Overview

On Windows, a saved OpenRouter key disappears: the model picker says "Save an OpenRouter
key…", character generation fails, and a restart does not bring the key back. The app's key
code is correct. The key file is taken away by our own tests. #369 added a legacy-folder
migration to `LocalDatabase.open()`. It reads the old folders from the **real** `APPDATA`
environment variable, even when `path_provider` points at a test folder. So every test that
opens the database on a Windows dev machine (the desktop smoke, **and the ~20 unit-test
files that call `LocalDatabase.open()`**) moves the player's `flutter_secure_storage.dat`
(and, when it is not locked, the database) out of `%APPDATA%\com.example\AzeRPG` into a temp
folder. The test then deletes that folder. The key moves before the database, so when a
running app holds the database open, only the key is lost.

This plan:

1. Runs the legacy migration only when the app-support folder really is under the
   platform's data root.
2. Changes the migration so the key is never lost when the database move fails, and a
   failed move leaves no partial copy behind.
3. Keeps the desktop smoke's secure-storage probe out of the real app-support folder.
4. Adds guards that fail a test run before it can touch real data.
5. Stops two error messages from blaming the key for errors that have nothing to do with it.

## Current State Analysis

- `LocalDatabase._databaseFile()` (`client/lib/services/local_database_io.dart:136-152`)
  calls `migrateLegacyFolder` for each folder from
  `legacySupportFolders(os: Platform.operatingSystem, environment: Platform.environment)`.
  It does not check that `support` (from `path_provider`) is related to those folders.
- `legacySupportFolders` (`:161-180`) returns `%APPDATA%\com.example\AzeRPG` and
  `...\azerpg_client` on Windows, and `$XDG_DATA_HOME/com.example.azerpg_client` on Linux.
- `migrateLegacyFolder` (`:189-204`) **moves** the key file first (`:198-202`), then calls
  `migrateLegacyDatabase` (`:213-222`), which moves the side files and then the database. A
  failure part way through leaves the key in the new folder, and the old build has none.
- `_move` (`:226-233`) tries a rename, then falls back to copy and delete. If the source is
  open in SQLite (Windows: no `FILE_SHARE_DELETE`), the copy works and the delete throws. A
  full copy stays at the target, so the next start sees "target has a DB" and never migrates
  again. The data forks.
- `startApp` (`client/lib/main.dart:32-45`) catches any `open()` error and shows
  `StartupErrorApp`. Its message, "Close other copies of AzeRPG … Your saved data has not
  been changed.", is accurate only if a failed migration rolls back.
- Unit tests isolate `path_provider` through `useIsolatedAppStorage`
  (`client/test/support/app_storage.dart`). The folders live under `Directory.systemTemp`
  (`%LOCALAPPDATA%\Temp`). They cannot override `Platform.environment`, so the migration
  still sees the real `APPDATA`.
- The desktop smoke: `useSmokeDirectory()` (`client/integration_test/support/desktop_smoke.dart:22-36`)
  replaces `PathProviderPlatform.instance`. `first_launch_test.dart:38-44` writes a probe
  entry through `FlutterSecureStorage` **before** that override. Because
  `flutter_secure_storage_windows` 3.1.2 resolves its file through
  `path_provider.getApplicationSupportDirectory()` (`flutter_secure_storage_windows_ffi.dart:184`),
  the probe does a load-modify-save on the real installed app's
  `%APPDATA%\io.github.mthous72\AzeRPG\flutter_secure_storage.dat`, with no lock and while
  that app may be running. `relaunch_test.dart:19-25` reads and deletes the entry the same way.
- `first_launch_test.dart:46-51` deletes the smoke folder, overrides `path_provider` and
  calls `LocalDatabase.open()`. That call is the one that moves the player's files.
  `relaunch_test.dart:73` deletes the smoke folder.
- The misleading messages:
  - `character_setup_page.dart:143` passes the hint "Configure an OpenRouter key or use the
    offline randomizer." to `describeFailure`. That hint is shown only for errors that are
    **not** `OpenRouterException` (a real missing key already gets "OpenRouter key is not
    configured").
  - `model_picker.dart:59-74` catches only `OpenRouterException`. Any other error escapes,
    and the field shows no message.

## Desired End State

- No test (unit, widget, integration) can read, move, write or delete anything in the real
  `%APPDATA%\com.example\*` or `%APPDATA%\io.github.mthous72\AzeRPG` folders. Exception: the
  smoke's read-only check of the real app-support **path**, and read-only listings used to
  prove nothing changed.
- In the real app, the legacy migration still moves an older build's database and key into
  the new folder on first start.
- If the database move fails, the key and the database stay in the old folder. Nothing is
  left at the target, and `open()` throws, so `StartupErrorApp` shows its message, which is
  now true.
- An old folder with a key but no database to move gets its key **copied** into the new
  folder when that folder has no key file.
- Character generation and the model picker no longer tell the player to configure a key
  for errors that have nothing to do with the key.

Verify with the automated commands in each phase, then the manual steps in Testing Strategy.

### Key Discoveries:
- **The ordinary unit-test suite is the confirmed trigger on this machine. The smoke is a
  second path.** The orchestrator found that the key file vanished at 21:03:50Z. No
  `-Release` run happened near then. What did run: a plain `pwsh -File tools/check.ps1`
  (quality gate, which runs `flutter test`) at 21:03:28Z, and a full `flutter test` at
  21:00:13Z in other worktrees. The latter then failed in `local_cache_test.dart`
  ("with a database") and `newer_database_test.dart`.

  Code confirms the mechanism. Both files call `useIsolatedAppStorage(perTest: true)`
  (`local_cache_test.dart:21`, `newer_database_test.dart:29`), which gives each test a
  fresh, empty `%TEMP%` folder. Then they call `LocalDatabase.open()`
  (`local_cache_test.dart:24,65`, `newer_database_test.dart:32,42,61,63`). Because the
  target has no database, `migrateLegacyFolder` runs against the real `%APPDATA%\com.example\*`
  folders (`local_database_io.dart:144-147`). It moves the player's key (and the database,
  if unlocked) into the test's temp folder, which `AppStorage._dispose` then deletes. That
  also explains the test failures: those tests expect an empty or test-written database
  and got the player's migrated one.

  20 test files call `LocalDatabase.open()` (`grep -rln "LocalDatabase.open(" client/test`).
  **Do not run `flutter test` or `tools/check.ps1` in this worktree until Phase 1's guard
  is in place.**
- `flutter_secure_storage_windows` 3.1.2 uses `path_provider`, so `useSmokeDirectory()`
  also redirects the plugin's file (`flutter_secure_storage_windows_ffi.dart:11,184`).
- `path_provider_windows` gets the real folder from the Known Folder API, not from
  `APPDATA`, while the migration reads `APPDATA`. Setting `APPDATA` to a scratch folder
  therefore lets the smoke run safely against seeded fake legacy files.
- `StartupErrorApp` already has the right message for a failed migration (`main.dart:58-60`).
- Pattern to follow: pure, `@visibleForTesting` static helpers on `LocalDatabase` that take
  `os`/`environment`, tested in `client/test/database_location_test.dart`.

## What We're NOT Doing

- Not recovering the key already lost on this machine. It cannot be recovered: the file was
  deleted with the smoke folder. The player re-saves it.
- Not upgrading `flutter_secure_storage` (9.2.4 / windows 3.1.2), and not adding locking
  around its load-modify-save.
- Not changing Android/iOS key storage. They do not use this file or this migration.
- Not changing `OpenRouterConnectionController` (`saveKey` without read-back). It is
  correct, and it was not the cause.
- Not changing `tools/check.ps1` or `.github/workflows/desktop-builds.yml`. The fix lives in
  the code and the tests, so every way of running them is safe.
- Not migrating Documents-folder databases differently (`migrateLegacyDatabase` from
  Documents is unchanged, apart from the shared `_move` fix).
- Not posting on GitHub or changing issue state.

## Implementation Approach

Fix the blast radius in the production code (the migration decides for itself whether it
applies), not only in the tests, so that a new test or tool cannot bring the bug back. Then
add defence in depth in the tests: the shared isolated-storage helper and the smoke both
assert that the migration cannot reach real folders, and the smoke checks that every real
file it saw at the start still exists at the end. The migration's failure handling becomes
copy-then-commit with rollback. The two message fixes are small and come last.

---

## Phase 1: Migration runs only for the real app-support folder and never loses the key

### Overview
Guard `legacySupportFolders` with the actual support folder. Make the key move
copy-then-delete with rollback. Make `_move` leave no partial copy. Copy a lone legacy key.
Add regression tests, including a test-helper guard. **This phase must land before any test
is run.**

### Changes Required:

#### 1. Guarded legacy folder list
**File**: `client/lib/services/local_database_io.dart`
**Changes**: Add a required `supportFolder` parameter. Return `const []` unless
`supportFolder` is inside the data root that the legacy folders live under. On Windows that
is `APPDATA`, compared with `path.windows.isWithin`, which ignores case. On Linux it is
`dataHome`, compared with `path.posix.isWithin`. Update the doc comment to explain that a
support folder elsewhere (a test or smoke folder) is not a real install, so there is nothing
to migrate.

```dart
@visibleForTesting
static List<String> legacySupportFolders(
    {required String os,
    required Map<String, String> environment,
    required String supportFolder}) {
  switch (os) {
    case 'windows':
      final appData = environment['APPDATA'];
      if (appData == null || appData.isEmpty) return const [];
      // Only a real install migrates: its folder is %APPDATA%\<org>\<app>.
      // A test or smoke folder (under %TEMP%) must never reach the
      // player's old folders.
      if (!path.windows.isWithin(appData, supportFolder)) return const [];
      return [...];
    case 'linux':
      ... same, with path.posix.isWithin(dataHome, supportFolder)
  }
  return const [];
}
```

#### 2. Testable entry point for the database path
**File**: `client/lib/services/local_database_io.dart`
**Changes**: Rename `_databaseFile()` to
`@visibleForTesting static Future<String> databaseFile({Map<String, String>? environment})`.
`environment` defaults to `Platform.environment`. Pass `supportFolder: support.path` to
`legacySupportFolders`. `open()` calls `databaseFile()`. After the folder loop, call the new
`migrateLegacyKeys` (item 4) with the same folder list.

#### 3. Key copied, committed only after the database moved; rollback on failure
**File**: `client/lib/services/local_database_io.dart`
**Changes** in `migrateLegacyFolder`:

```dart
final keys = File(path.join(from, _keysFileName));
final keysTarget = File(path.join(to, _keysFileName));
var copiedKeys = false;
if (await keys.exists() && !await keysTarget.exists()) {
  await keys.copy(keysTarget.path);
  copiedKeys = true;
}
final bool moved;
try {
  moved = await migrateLegacyDatabase(from: source, to: target);
} catch (_) {
  // The old folder keeps its key and database; nothing is left behind.
  if (copiedKeys && await keysTarget.exists()) await keysTarget.delete();
  rethrow;
}
if (moved && copiedKeys) {
  try { await keys.delete(); } on FileSystemException { /* old copy stays; harmless */ }
}
return moved;
```

Update the doc comment. If the app stops between the copy and the database move, the old
folder still has both files. The next start keeps the key already in the target and finishes
the database move. The old key file then stays behind, which is harmless because it is
DPAPI-encrypted.

In `migrateLegacyDatabase`, record each side file it moves. If a later move throws, move
those side files back (best effort, swallow `FileSystemException`), then rethrow.

In `_move`, if the copy works but the delete fails, delete the copy and rethrow:

```dart
} on FileSystemException {
  await source.copy(target);
  try {
    await source.delete();
  } on FileSystemException {
    // The source is still in use (an older AzeRPG has it open). Keep one
    // copy only, so the next start tries again instead of forking the data.
    await File(target).delete();
    rethrow;
  }
}
```

#### 4. A legacy key with no database to move
**File**: `client/lib/services/local_database_io.dart`
**Changes**: New `@visibleForTesting static Future<bool> migrateLegacyKeys({required List<String> from, required String to})`.
If `to/flutter_secure_storage.dat` does not exist, copy the key file from the first folder in
`from` that has one (copy, not move), and return whether it copied. Otherwise do nothing.

#### 5. Regression tests
**File**: `client/test/database_location_test.dart`
**Changes**:
- Update the existing `legacySupportFolders` tests to pass `supportFolder` (for example
  `r'C:\Users\p\AppData\Roaming\io.github.mthous72\AzeRPG'`).
- New: Windows returns `[]` for a support folder in `%LOCALAPPDATA%\Temp\azerpg-desktop-smoke`
  and for `C:\Users\p\AppData\Local\Temp\azerpg-location123\Support\AzeRPG`. It returns the
  list for a mixed-case `c:\users\P\appdata\roaming\io.github.mthous72\AzeRPG`. Linux
  returns `[]` for `/tmp/azerpg-desktop-smoke` and returns the list for
  `/home/p/.local/share/io.github.mthous72.azerpg`.
- New group `databaseFile`. Use a fake root under `storage.dir` with `Roaming/com.example/AzeRPG`
  holding `azerpg.sqlite3` = `'data'` and `flutter_secure_storage.dat` = `'keys'`.
  Pass `environment: {'APPDATA': '<root>/Roaming'}` on Windows, or
  `{'XDG_DATA_HOME': '<root>/Roaming'}` on Linux. Choose the map by `Platform.operatingSystem`,
  and skip on other OSes.
  - **"a test or smoke folder never touches the old folders"**: point the support folder at
    `<root>/Temp/azerpg-desktop-smoke`. After `databaseFile()`, both legacy files are unchanged
    and the support folder has neither file.
  - **"a real install moves the old folder"**: point the support folder at
    `<root>/Roaming/io.github.mthous72/AzeRPG`. Both files move.
- New `migrateLegacyFolder` tests:
  - **"keeps the key in the old folder when the database cannot move"** (all platforms):
    create a **directory** at `support/azerpg.sqlite3`. `File.exists()` returns false for it,
    so the migration runs, and the rename and copy onto it fail. Expect `throwsA(isA<FileSystemException>())`.
    Afterwards the old folder still has `flutter_secure_storage.dat` and `azerpg.sqlite3`
    with their contents, and `support/flutter_secure_storage.dat` does not exist.
  - **"puts back moved side files when the database cannot move"**: same setup plus
    `azerpg.sqlite3-wal`. Afterwards the `-wal` is back in the old folder.
  - **"leaves no copy when an older app holds the database open"** (`skip: !Platform.isWindows`,
    because only Windows refuses the delete): open the old DB with `databaseFactoryFfi.openDatabase`,
    write a row, keep it open, and expect `migrateLegacyFolder` to throw. Then check that
    `support` has no `azerpg.sqlite3` and no key file, and that the old folder still has its
    key. Close it in `addTearDown`. This is the repro from the research.
  - The existing "moves the database, its side files and the saved keys" test still passes,
    which means the key is deleted from the old folder after success.
- New `migrateLegacyKeys` tests: it copies the key when the target has none and leaves the
  source in place; it keeps an existing target key; it does nothing without a source key.
- The existing "does nothing when the old folder has no database" test stays as it is. It
  covers `migrateLegacyFolder`, and the key-only copy lives in `migrateLegacyKeys`.

#### 6. Guard in the shared test-storage helper
**File**: `client/test/support/app_storage.dart`
**Changes**: In `AppStorage._create`, after creating `_dir`, check that the folder cannot
reach real data, and throw a `StateError` if it can:
`LocalDatabase.legacySupportFolders(os: Platform.operatingSystem, environment: Platform.environment, supportFolder: dir.path)`
must be empty. This makes any machine whose temp folder sits under `APPDATA` fail loudly
before a test opens a database. Import `package:azerpg_client/services/local_database_io.dart`.

Add these regression tests for the unit-suite path (the confirmed trigger):
- **File**: `client/test/database_location_test.dart`, test **"an isolated test folder never
  reaches the real legacy folders"**. It expects
  `LocalDatabase.legacySupportFolders(os: Platform.operatingSystem, environment: Platform.environment, supportFolder: storage.dir.path)`
  to be empty. This test only reads the real environment and touches no files.
- **File**: `client/test/app_storage_guard_test.dart` (new). It covers the guard itself
  through a small `@visibleForTesting` function in `app_storage.dart`,
  `checkIsolatedFolder(String folder, {required String os, required Map<String, String> environment})`,
  which `_create` calls:
  - The function throws `StateError` for `folder = '<fakeRoaming>/io.github.mthous72/AzeRPG'`
    with `APPDATA=<fakeRoaming>`.
  - It passes for a folder under a fake Temp.
  - This proves that a misconfigured machine fails before any `open()`.

Also check the `pointPathProviderAt` handlers in `database_location_test.dart`. Their support
folder `root/Support/AzeRPG` is under temp, so the guard skips the migration. The new
`databaseFile` tests pass their own `environment`.

#### 7. Docs
**File**: `docs/platform-support.md` (the paragraph at ~`:609-615`)
**Changes**: Explain the following:
- The migration runs only when the app-support folder is the real per-user one.
- The key is copied and then removed from the old folder only after the database moved.
- A move that cannot finish (for example, an older AzeRPG is still open) leaves everything
  in the old folder. The app then shows "could not open its saved data" until the older
  copy is closed.
- A key alone in an old folder is copied when the new folder has none.

### Success Criteria:

#### Automated Verification:
(Run from `client/`, and only after items 1-6 are in place.)
- [x] Packages resolve: `flutter pub get`
- [x] Formatting: `dart format --output=none --set-exit-if-changed .`
- [x] Analyzer clean: `flutter analyze`
- [x] Migration and guard tests pass: `flutter test test/database_location_test.dart`
- [x] Whole suite passes: `flutter test --reporter failures-only`
- [x] Quality gate passes: `pwsh ../tools/check.ps1` (no `-Release`)
- [x] No caller left on the old signature: `grep -rn "legacySupportFolders(" lib test integration_test`
  shows `supportFolder:` on every call

#### Manual Verification:
- [ ] Read-only check: `Get-ChildItem "$env:APPDATA\com.example" -Recurse` and
  `Get-ChildItem "$env:APPDATA\io.github.mthous72" -Recurse` list the same files before and
  after the full unit suite

**Implementation Note**: After this phase passes automated verification, pause for manual
confirmation before continuing.

---

## Phase 2: Desktop smoke stays out of the player's folders

### Overview
Move the secure-storage probe into the smoke folder. Assert before `open()` that the
migration is off for the smoke folder. Check that every real file seen at the start still
exists at the end.

### Changes Required:

#### 1. Smoke support helpers
**File**: `client/integration_test/support/desktop_smoke.dart`
**Changes**:
- Fix the `secureProbeKey` comment. The probe is now written into the smoke folder, so the
  player's key file is never opened.
- Add `Future<Set<String>> realDataFiles(String realSupport)`. It lists **read-only**,
  without recursion, the file paths in `realSupport` and in each folder from
  `LocalDatabase.legacySupportFolders(os:, environment: Platform.environment, supportFolder: realSupport)`
  that exists. Missing folders are skipped.
- Add `void expectNoLegacyMigration()`. It expects
  `LocalDatabase.legacySupportFolders(os: Platform.operatingSystem, environment: Platform.environment, supportFolder: smokeDirectory.path)`
  to be empty, with reason "the smoke folder must never migrate the player's data".
- Add `Future<void> resetSmokeDirectory()`. It deletes the smoke folder if it exists, then
  creates it.

#### 2. First launch
**File**: `client/integration_test/first_launch_test.dart`
**Changes**:
- `setUpAll`: read `getApplicationSupportDirectory()` (real, before any override), store
  `realSupport`, and record `before = await realDataFiles(realSupport)`.
- Keep the "real app-support folder" test. It is read-only. Use the stored `realSupport`.
- The secure-storage test calls `await resetSmokeDirectory(); useSmokeDirectory();` before
  the write. It also expects
  `File('${smokeDirectory.path}${Platform.pathSeparator}flutter_secure_storage.dat').existsSync()`
  after the write, which proves the plugin wrote to the smoke folder.
- The widget test removes its own delete of the smoke folder (the probe test already reset
  it). It calls `expectNoLegacyMigration()` before `LocalDatabase.open()`. Keep
  `useSmokeDirectory()` there too, since it is idempotent and keeps the test runnable alone
  with `--plain-name`. When run alone, it calls `resetSmokeDirectory()` if the folder is
  missing.
- `tearDownAll`: expect `(await realDataFiles(realSupport)).containsAll(before)`, with
  reason "the smoke removed a file from the player's data folders".

#### 3. Relaunch
**File**: `client/integration_test/relaunch_test.dart`
**Changes**:
- Use the same `setUpAll`/`tearDownAll` real-file check.
- In the secure-storage test, call `useSmokeDirectory()` before the read and delete.
- In the widget test, call `expectNoLegacyMigration()` before `open()`.

#### 4. Docs
**File**: `docs/platform-support.md` (the desktop smoke section; find it with `grep -n "first_launch_test\|desktop smoke" docs/platform-support.md`)
**Changes**: Explain these points:
- The smoke keeps both its database and its secure-storage probe in
  `%TEMP%\azerpg-desktop-smoke`.
- It never migrates or touches `%APPDATA%` data.
- It fails if a file in the player's folders disappears.
- To run it safely against seeded legacy data, set `APPDATA` to a scratch folder (see
  Testing Strategy).

### Success Criteria:

#### Automated Verification:
- [x] Analyzer clean: `flutter analyze` (from `client/`)
- [x] **Safe smoke run first**, with `APPDATA` pointed at a scratch folder seeded with
  `com.example\AzeRPG\azerpg.sqlite3` and `flutter_secure_storage.dat` (dummy bytes):
  ```powershell
  $scratch = Join-Path $env:TEMP 'azerpg-389-appdata'
  New-Item -ItemType Directory -Force "$scratch\com.example\AzeRPG" | Out-Null
  Set-Content "$scratch\com.example\AzeRPG\azerpg.sqlite3" 'seed-db'
  Set-Content "$scratch\com.example\AzeRPG\flutter_secure_storage.dat" 'seed-key'
  $env:APPDATA = $scratch
  flutter test integration_test/first_launch_test.dart -d windows --plain-name "plays offline"
  flutter test integration_test/relaunch_test.dart -d windows --plain-name "resumes"
  Get-ChildItem "$scratch\com.example\AzeRPG"   # both seed files still there, unchanged
  ```
  (The "real app-support folder" test asserts `startsWith(APPDATA)`, so it is filtered out
  of this run.)
- [x] Full smoke, normal environment (new shell), only after the safe run passed:
  `flutter test integration_test -d windows` (from `client/`)
- [x] The quality gate still passes: `pwsh ../tools/check.ps1`

#### Manual Verification:
- [ ] With the installed AzeRPG running and a key saved in it, run
  `flutter test integration_test -d windows`. The installed app's model picker still loads
  models afterwards (press Retry), and `%APPDATA%\io.github.mthous72\AzeRPG\flutter_secure_storage.dat`
  (or `com.example\AzeRPG` for a pre-#369 install) still exists

**Implementation Note**: Pause for manual confirmation before continuing.

---

## Phase 3: Errors that are not about the key do not blame it

### Overview
Two small message fixes so that a future failure is not misread as "the key is missing".

### Changes Required:

#### 1. Character generation hint
**File**: `client/lib/screens/character_setup_page.dart:143`
**Changes**: Change the hint to `'Try again, or use the offline randomizer.'`. A missing key
already has its own message through `OpenRouterException`
("Could not generate a character: OpenRouter key is not configured").

#### 2. Model picker catches every failure
**File**: `client/lib/screens/widgets/model_picker.dart:59-74`
**Changes**: After the `on OpenRouterException` clause, add
`catch (error) { debugPrint('model list failed: $error'); if (mounted) setState(() => _error = 'Could not load the model list. Try again.'); }`.
The existing Retry button covers recovery. Do not log the key (`error` from storage or
parsing does not contain it, and the client redacts authorization).

#### 3. Tests
- **File**: `client/test/model_picker_test.dart`. New test: a catalog whose client's key
  store throws a `StateError` (or a `MockClient` that throws a non-HTTP error, whichever
  reaches `_fetch` as a non-`OpenRouterException`; use a `FakeKeyStore` variant that throws
  on read if `OpenRouterClient` wraps HTTP errors). The test expects
  "Could not load the model list. Try again." and a Retry button, and no
  "Save an OpenRouter key" text.
- **File**: `client/test/app_services_test.dart` (it already has `_FakeGenerator` and pumps
  `CharacterSetupPage`). New test: a generator that throws `const FormatException('bad json')`.
  Tapping "Generate with LLM" (and confirming if a dialog appears) shows
  "Could not generate a character. Try again, or use the offline randomizer." and no
  "Configure an OpenRouter key". A second case, a generator that throws
  `OpenRouterException('OpenRouter key is not configured', code: OpenRouterException.keyMissing)`,
  still shows "Could not generate a character: OpenRouter key is not configured".
- Update any existing test that expects the old hint text:
  `grep -rn "Configure an OpenRouter key" client/test`.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/model_picker_test.dart test/app_services_test.dart`
- [x] `pwsh ../tools/check.ps1`
- [x] No old hint left: `grep -rn "Configure an OpenRouter key" client/lib` returns nothing

#### Manual Verification:
- [ ] In a direct-mode build with no key saved, the model picker shows "Save an OpenRouter
  key in OpenRouter settings…" and character generation shows "…OpenRouter key is not
  configured". After the key is saved, both work, also after a restart

---

## Testing Strategy

### Unit Tests:
- `legacySupportFolders` returns `[]` for any support folder outside the data root
  (Windows: case-insensitive; Linux).
- `databaseFile(environment:)` leaves seeded legacy files untouched for a temp support
  folder, and migrates them for a real-shaped one.
- `migrateLegacyFolder`:
  - A failed database move keeps the key and the database in the old folder.
  - Side files go back to the old folder.
  - A held-open database (Windows) leaves no copy at the target.
  - On success, the key moves.
- `migrateLegacyKeys` copies a lone key only when the target has none.
- The `AppStorage` guard throws if a test folder could migrate real data.
- The model picker shows a generic error for non-OpenRouter failures. The character page
  hint no longer mentions the key.

### Integration Tests:
- The desktop smoke writes its probe into the smoke folder (it asserts the file there). It
  asserts the migration is off for the smoke folder, and it asserts that no real file
  disappeared over the run. Run it first under a scratch `APPDATA` with seeded legacy files,
  then normally.

### Manual Testing Steps:
1. Install or run a build from this branch (`tools/check.ps1 -Release` is now safe, after
   Phases 1-2 pass). Save a key in OpenRouter settings. Open a campaign's model picker: the
   models load. Generate a character with the LLM: it reaches OpenRouter.
2. Close and reopen the app. Both still work without saving the key again.
3. With the app running, run `flutter test integration_test -d windows` from a checkout.
   Afterwards, press Retry in the app's model picker: it still works.
4. Upgrade path: in a scratch Windows user profile (or after backing up `%APPDATA%\io.github.mthous72`),
   run a pre-#369 build, save a key, close it, then start this build. The key is present.
   Then run the pre-#369 build again, keep it open, and start this build. It shows "could
   not open its saved data", and the pre-#369 build still has its key.

## Performance Considerations

None that matter. The guard is one path comparison, and the key copy is a file of a few
hundred bytes, made once.

## Migration Notes

- A player whose key was already lost must save it again. Nothing can restore it.
- Players upgrading from a pre-#369 build keep the existing behavior: database and key move
  on first start. Two cases are now safe instead of lossy:
  - an older build still open (the move is refused and rolled back);
  - an old key without a database to move (the key is copied).
- Rollback: reverting this change brings back the risk of data loss. Ship it as one unit.

## Decisions Made Autonomously

1. **How to keep the smoke (and unit tests) out of the real APPDATA folders.**
   - Choice: guard in production code. `legacySupportFolders` takes the actual
     `supportFolder` and returns nothing unless it lies inside the data root (`APPDATA` /
     `XDG_DATA_HOME`). Defence in depth comes from an `AppStorage` assertion in unit tests,
     `expectNoLegacyMigration()` in the smoke, and a before/after real-file check.
   - Rationale: research covered only the smoke, but 20 unit-test files also call
     `LocalDatabase.open()` with the real `APPDATA`. Fixing it in the code covers every
     current and future test or tool. Injecting the environment only into the smoke, or
     setting `APPDATA` in `check.ps1`, would miss `flutter test` and manual runs.
   - Revisit if: a real install's support folder is ever outside `APPDATA` (for example a
     roaming-profile redirect makes `APPDATA` and the Known Folder differ). Then legacy data
     would silently not migrate, and the guard should compare against the Known Folder
     instead.
2. **Migration when the database move cannot finish.**
   - Choice: copy the key first. Delete the old key only after the database moved. On any
     failure, delete the copied key, move back moved side files, have `_move` delete a copy
     whose source could not be deleted, and rethrow so `StartupErrorApp` shows "close other
     copies".
   - Rationale: the old order lost the key and could fork the database (a copy left at the
     target ends migration forever). `StartupErrorApp`'s existing text already fits once
     the failure rolls back.
   - Revisit if: players report being stuck on the startup error because an old build runs
     in the background. Then add a specific message, or fall back to opening the legacy
     database in place.
3. **Legacy key with no database to move** (research "upgrade behaviour").
   - Choice: in scope. The new `migrateLegacyKeys` **copies** (does not move) the first old
     key file into the new folder when the new folder has none.
   - Rationale: it is the other path that makes a saved key "disappear" after upgrading, and
     it is a few lines. Copying keeps the old build working.
   - Revisit if: a player deliberately removed their key in the new build and it comes back.
     A deleted entry leaves an existing `.dat` file, so this should not happen, but if it
     does, add a one-time marker.
4. **Secure-storage probe in the smoke.**
   - Choice: call `useSmokeDirectory()` before the probe, so the plugin writes into the
     smoke folder. The smoke folder is reset at the probe test, not in the widget test.
   - Rationale: the probe did an unlocked load-modify-save on the installed app's real key
     file, which races a running app. The plugin resolves its folder through `path_provider`,
     so the redirect keeps full coverage of the real plugin and DPAPI.
   - Revisit if: a future plugin version stops using `path_provider`. The new "file exists
     in the smoke folder" assertion will fail and show it.
5. **Character page fallback hint** (research open question 4).
   - Choice: fix under this ticket. The hint becomes "Try again, or use the offline
     randomizer."
   - Rationale: the old text sent the reporter chasing the key for errors that had nothing
     to do with the key. A missing key already has its own message.
   - Revisit if: product wants a more specific message for bad model output (separate
     ticket).
6. **Model picker non-`OpenRouterException` handling** (research open question 4).
   - Choice: fix under this ticket. Catch everything else, show "Could not load the model
     list. Try again." with the existing Retry button, and `debugPrint` the error.
   - Rationale: an uncaught error showed nothing, which makes diagnosis like this one
     harder. The change is small and tested.
   - Revisit if: a specific non-OpenRouter error (for example a storage exception) deserves
     its own text.
7. **Was this machine's loss caused by a check run, and was the report from this PC?**
   (research open questions 1-2)
   - Choice: the run is answered by the orchestrator's timeline (see decision 12). It was a
     plain unit-suite / `check.ps1` run, not `-Release`. This machine's evidence (emptied
     `com.example\AzeRPG` folder, installed pre-#369 build) is the cause. The fix covers
     both paths, so it does not depend on which one ran.
   - Rationale: the mechanism was reproduced in isolation, and it is a data-loss bug either
     way.
   - Revisit if: after this ships, the symptom appears on a PC that never ran tests or dev
     tooling. Then open a new issue with the exact messages, and investigate the plugin's
     corrupt-file deletion path (`flutter_secure_storage_windows_ffi.dart:268-302`).
8. **Recovering the already-lost key.**
   - Choice: no recovery code. The player re-saves the key (Migration Notes, Manual step 1).
   - Rationale: the file was deleted with a test's temp folder, so there is nothing to
     recover.
   - Revisit if: never. This is a one-time cost.
9. **API shape for testing the database path.**
   - Choice: rename `_databaseFile` to
     `@visibleForTesting static databaseFile({Map<String,String>? environment})`, and leave
     `open()`'s signature unchanged.
   - Rationale: no caller of `open()` changes. The tests exercise the real path-provider
     plus migration flow with a fake `APPDATA`.
   - Revisit if: other environment-dependent startup logic appears. Then inject one
     environment through `open()`.
10. **Making "the database cannot move" deterministic in tests.**
    - Choice: use a directory at the target database path on all platforms, plus a
      Windows-only test that holds the DB open with `databaseFactoryFfi` (the real repro).
    - Rationale: file locks behave differently on Linux. The directory trick fails the
      rename and copy everywhere.
    - Revisit if: `File.exists` semantics change and the directory trick stops reaching
      the move.
11. **How to verify the smoke safely on this machine.**
    - Choice: never run `flutter test` or `check.ps1` before Phase 1 lands. Run the smoke
      first with `APPDATA` pointed at a seeded scratch folder (filtered with `--plain-name`,
      because the "real folder" test asserts `startsWith(APPDATA)`), then normally.
    - Rationale: `path_provider_windows` uses the Known Folder API while the migration reads
      `APPDATA`, so the override isolates the migration without changing the code under
      test.
    - Revisit if: the override run is inconvenient. Then the "real folder" test could
      compare against the Known Folder instead of `APPDATA`.
12. **New evidence: the plain unit suite / plain `check.ps1` is the confirmed trigger.**
    - Choice: Phase 1 is the primary fix and lands first, not the smoke change. The guard
      lives in production `legacySupportFolders`, so no test (unit, widget, integration)
      can point the migration at the real `APPDATA`. Unit tests use `%TEMP%` support
      folders, which are outside `APPDATA`, so the guard skips the migration. Regression
      coverage:
      - pure-function tests on smoke and temp paths;
      - a `databaseFile(environment:)` test that leaves seeded fake-legacy files untouched;
      - a real-environment assertion that `storage.dir` yields no legacy folders;
      - a `checkIsolatedFolder` guard in `AppStorage._create`, with its own test.

      Do not run `flutter test` or `check.ps1` until Phase 1 is in.
    - Rationale: verified from the code. `local_cache_test.dart:21-24` and
      `newer_database_test.dart:29-63` use fresh per-test temp folders and call
      `LocalDatabase.open()`, which runs `migrateLegacyFolder` against
      `Platform.environment['APPDATA']`. This matches the 21:03:50Z disappearance after
      the plain `check.ps1` at 21:03:28Z, and those tests' failures (they received the
      player's migrated database).
    - Revisit if: a test needs a support folder under `APPDATA`. Then pass a fake
      `environment` to `databaseFile` rather than weakening the guard.
13. **Android / Linux scope.**
    - Choice: Android is unchanged (it does not use this file or this migration). The Linux
      guard is added for symmetry and tested with pure-function tests.
    - Rationale: the same `Platform.environment` leak exists for `XDG_DATA_HOME`/`HOME` on
      Linux test runs.
    - Revisit if: Linux ever stores keys beside the database. Then mirror the key handling.

## References

- Issue: mthous72/AzeRPG#389
- Research: `thoughts/shared/research/2026-12-10-issue-389-openrouter-key-windows-research.md`
- Migration introduced by #369: commit `671600c`; `client/lib/services/local_database_io.dart:126-233`
- Existing migration tests: `client/test/database_location_test.dart`
- Smoke: `client/integration_test/support/desktop_smoke.dart`, `first_launch_test.dart`, `relaunch_test.dart`
- Startup error UI: `client/lib/main.dart:32-60`
- Plugin folder resolution: `flutter_secure_storage_windows-3.1.2/lib/src/flutter_secure_storage_windows_ffi.dart:11,184`
