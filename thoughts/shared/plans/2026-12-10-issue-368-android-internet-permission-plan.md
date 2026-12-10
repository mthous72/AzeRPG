---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#368
branch: fix/issue-368-android-internet-permission
base_commit: 1a9a9f7
research: thoughts/shared/research/2026-12-10-issue-368-android-internet-permission-research.md
status: ready
---

# Android release builds reach OpenRouter (#368) Implementation Plan

## Overview

A release APK has no `android.permission.INTERNET`, because the Android project is generated
before each build and Flutter adds that permission to debug and profile builds only. Direct
mode, the release default, therefore cannot play on Android. This plan commits `client/android/`,
adds the permission and the label "AzeRPG" to its main manifest, keeps the quality gate's tree
clean, and adds a direct-mode turn to the device smoke procedure.

Paths are relative to the repository root. The working root is the worktree
`C:\Users\Matthew Houston\source\repos\AzeRPG.worktrees\fix-issue-368-android-internet-permission`.
Never change the main checkout or `C:\azerpg-build`.

The implementer does not commit, stage, push or open a pull request, and has no device.

## Current State Analysis

- `client/android/` is not tracked. `tools/check.ps1:178` runs
  `flutter create --platforms=android .` in the build worktree when the folder is missing.
- The generated main manifest has `android:label="azerpg_client"` and no `uses-permission`.
  Only `app/src/debug` and `app/src/profile` declare `INTERNET`. No plugin adds a permission.
- The generated project is 19 files git would track. `android/.gitignore` leaves out
  `local.properties`, `gradlew`, `gradlew.bat`, the wrapper jar, `.gradle/`,
  `GeneratedPluginRegistrant.java` and key files. The Flutter tool writes those again when they
  are missing, so a fresh clone builds without them.
- `flutter create` also writes files outside `android/`: `client/.gitignore`, `client/.metadata`,
  `client/README.md`, `client/test/widget_test.dart`, `client/azerpg_client.iml`, `client/.idea/`
  and `client/android/azerpg_client_android.iml`. The template test does not compile here.
- Once `client/android/` exists, `flutter pub get` appends `android/**` to `analyzer.exclude` in
  the tracked `client/analysis_options.yaml` when the entry is missing. The gate starts with
  `flutter pub get` and records a pass only for a clean tracked tree
  (`tools/check.ps1:117-119,146-148`).
- With `android/` present, `flutter pub get` writes `client/.flutter-plugins-dependencies`. The
  root `.gitignore` does not cover it, or `*.iml`.
- `docs/android-device-smoke.md` runs all six steps "with networking disabled", says "Start an
  offline turn", and installs `app-release.apk`. The file `check.ps1` writes is
  `azerpg-android-<commit>.apk`, and it is a `direct` build: with no key saved, sending is
  disabled, so step 5 cannot be done as written.
- `docs/platform-support.md:566-567` says the repository keeps no generated platform folders.
- `.github/workflows/build-apk.yml:41-45` (disabled, kept for reference) generates the Android
  project and says it is not committed.

## Desired End State

- `client/android/` holds the 19 generated files, with two edits in
  `app/src/main/AndroidManifest.xml`: the `INTERNET` permission and `android:label="AzeRPG"`.
  The application ID, namespace, Kotlin package, signing and launcher icon are as generated.
- `pwsh tools/check.ps1` passes and changes no tracked file.
- A release APK built from the working tree lists `android.permission.INTERNET` and the label
  `AzeRPG` (`aapt2`).
- `tools/check.ps1 -Release` builds the committed Android project, and still builds a ref from
  before this change.
- The docs say the Android project is committed and Windows and Linux are generated. The device
  smoke plays one direct-mode turn with networking on.
- After the user commits: an APK from `pwsh tools/check.ps1 -Release` plays a direct-mode turn
  on a device and is listed as "AzeRPG" (Manual Verification).

### Key Discoveries:
- The migration that edits `analysis_options.yaml` compares exact strings and returns without
  writing when nothing is missing
  (`flutter_tools/lib/src/migrations/analysis_options_migration.dart:53-73`). A committed
  `- android/**` entry stops the rewrite in this checkout.
- `git checkout --force` in the existing `C:\azerpg-build` replaces its untracked, generated
  `client/android/` files with the committed ones. Ignored files there (`local.properties`,
  `gradlew`, `.gradle/`) stay.
- Those ignored files also stay when the build worktree later checks out a ref from before this
  change. The `android` folder then exists without a project in it, and the guard at
  `tools/check.ps1:178` would skip `flutter create`. The guard must test for a project file.
- `android/build.gradle.kts` moves Gradle's output to `client/build/`, which the root `.gitignore`
  already ignores (`build/`).
- `core.autocrlf` is `true`: the generated CRLF files are stored with LF and need no
  `.gitattributes` rule.
- `tools/build_linux.sh` unpacks `git archive … client`, so the Linux build will see
  `client/android/`. `flutter build linux` does not use it, and `flutter pub get` needs no
  Android SDK. The script is not changed.
- `flutter test` runs with `client/` as the working directory (`test/card_fixtures_test.dart`
  reads fixtures by relative path), so a test can read the manifest.
- `aapt2.exe` is at `%LOCALAPPDATA%\Android\sdk\build-tools\<version>\` (35.0.0, 36.0.0, 36.1.0).
- The Flutter SDK and Android SDK are already under a user folder with a space in its name and
  release builds work, so building in the worktree's `client/` is expected to work.

## What We're NOT Doing

- Not changing the application ID, namespace or Kotlin package (`com.example.azerpg_client`),
  release signing (debug key), the build number, the launcher icon, or building an app bundle.
  Those are #251.
- Not committing `client/windows/` or `client/linux/`. They stay generated.
- Not committing `client/.metadata`, `client/.gitignore`, `client/README.md` or the template
  `widget_test.dart`.
- Not adding other permissions, a network security config or cleartext access.
- Not changing `tools/build_linux.sh`, the Windows runner script, `README.md`, or the
  "Android arm64/armv7" row in `docs/platform-support.md`.
- Not adding an Android-only switch to `tools/check.ps1`.
- Not committing, staging, pushing, opening a pull request, or posting to GitHub.
- Not running `tools/check.ps1 -Release` during implementation: it builds committed work only.

## Implementation Approach

Generate the project in place with the same command `check.ps1` uses, remove what it writes
outside `android/`, then make the two manifest edits. Settle the two tracked-file side effects
(`analysis_options.yaml`, root `.gitignore`) in the same phase, so the gate is clean from the
start. Then the build script, the docs, and last a release APK built in the worktree and
inspected with `aapt2`.

---

## Phase 1: Generate the Android project and keep the tree clean

### Overview
`client/android/` exists with exactly the files git should track, nothing else from
`flutter create` remains, and the gate changes no tracked file.

### Changes Required:

#### 1. Generate
In `client/` of the worktree, with Flutter 3.50.2 (`flutter --version`; stop if it differs):

```powershell
flutter create --platforms=android .
```

#### 2. Remove what it wrote outside `android/`, and the IDE file inside it

```powershell
Remove-Item .gitignore, .metadata, README.md, test\widget_test.dart, azerpg_client.iml, android\azerpg_client_android.iml -ErrorAction SilentlyContinue
Remove-Item .idea -Recurse -ErrorAction SilentlyContinue
git status --porcelain -- pubspec.yaml pubspec.lock   # must print nothing; if not, git checkout those two files
```

Keep `client/android/.gitignore` as generated.

#### 3. `client/analysis_options.yaml`
**Changes**: `flutter create` has already appended `android/**`. Set the file to exactly this
(new header comment, since CI no longer generates anything):

```yaml
# Committed so `flutter analyze` uses the same lints on every computer.
# `android/**` is listed because the Android project is committed (#368). Flutter adds the
# entry on `flutter pub get` when it is missing, which would change this file on every run
# of the quality gate.
analyzer:
  exclude:
    - build/**
    - android/**
include: package:flutter_lints/flutter.yaml
```

#### 4. Root `.gitignore`
**Changes**: append two entries after `build/`-related lines (end of file is fine):

```
.flutter-plugins-dependencies
*.iml
```

### Success Criteria:

#### Automated Verification:
- [x] `git status --porcelain --untracked-files=all -- client/android` lists exactly 19 files:
      `.gitignore`, `build.gradle.kts`, `settings.gradle.kts`, `gradle.properties`,
      `gradle/wrapper/gradle-wrapper.properties`, `app/build.gradle.kts`, three
      `AndroidManifest.xml` (`main`, `debug`, `profile`), `MainActivity.kt`, two
      `launch_background.xml`, two `styles.xml`, five `ic_launcher.png`
- [x] `git status --porcelain --untracked-files=all -- client` lists nothing outside
      `client/android/` except ` M client/analysis_options.yaml`
- [x] `git check-ignore client/android/local.properties client/android/gradlew client/.flutter-plugins-dependencies`
      prints all three
- [x] No tracked-to-be file holds a machine path:
      `git grep --untracked -n -I -i -e "Users" -e "C:\\\\" -- client/android` prints nothing
- [x] `git grep --untracked -n "com.example.azerpg_client" -- client/android` shows `namespace`
      and `applicationId` in `app/build.gradle.kts` and the package line of `MainActivity.kt`
- [x] The gate leaves the file alone: note `git hash-object client/analysis_options.yaml`, run
      `pwsh tools/check.ps1`, and the hash is the same; the gate passes
- [x] `git status --porcelain --untracked-files=no` after the gate lists only
      `.gitignore` and `client/analysis_options.yaml`

#### Manual Verification:
- [ ] None in this phase.

---

## Phase 2: Permission and app name in the manifest

### Overview
The main manifest asks for network access and names the app "AzeRPG". A test in the gate keeps
both.

### Changes Required:

#### 1. Main manifest
**File**: `client/android/app/src/main/AndroidManifest.xml`
**Changes**: add the permission as the first child of `<manifest>`, and change the label. Leave
the rest as generated.

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Direct mode sends turns to OpenRouter (#368). Flutter adds this permission to debug
         and profile builds only, so a release build needs it here. -->
    <uses-permission android:name="android.permission.INTERNET"/>
    <application
        android:label="AzeRPG"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
```

Do not touch `app/src/debug` or `app/src/profile`.

#### 2. Test
**File**: `client/test/android_manifest_test.dart` (new)
**Changes**: read the manifest by relative path and check both settings. Run `dart format` on it.

```dart
// The Android project is committed (#368). A release build gets only what the
// main manifest declares: Flutter adds INTERNET to debug and profile builds.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('the release manifest asks for network access', () {
    expect(
      manifest,
      contains(
          '<uses-permission android:name="android.permission.INTERNET"/>'),
    );
  });

  test('the app is named AzeRPG', () {
    expect(manifest, contains('android:label="AzeRPG"'));
  });
}
```

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/android_manifest_test.dart` passes
- [x] The test fails when the permission line is removed (try it, then restore the line)
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] None in this phase; the device checks are in Phase 5.

---

## Phase 3: Build script and the reference workflow

### Overview
`tools/check.ps1` says what is true, and still builds a ref from before this change.

### Changes Required:

#### 1. Build worktree preparation
**File**: `tools/check.ps1` (lines 176-178)
**Changes**: reword the comment, and test for a project file instead of the folder.

```powershell
            # The repository keeps the Android project (#368); Windows is generated here.
            if (-not (Test-Path 'windows')) { Invoke-Native flutter create --platforms=windows . }
            # A ref from before #368 has no Android project. Its folder may still be here,
            # holding only ignored files from a later build, so look for a project file.
            if (-not (Test-Path 'android\app\build.gradle.kts')) { Invoke-Native flutter create --platforms=android . }
```

Nothing else in the script changes.

#### 2. Disabled workflow
**File**: `.github/workflows/build-apk.yml` (lines 41-45)
**Changes**: delete the comment and the "Generate Android project" step from the `build` job.
Leave the `linux` job and the other workflows as they are.

### Success Criteria:

#### Automated Verification:
- [x] The script parses:
      `pwsh -NoProfile -Command "[void][scriptblock]::Create((Get-Content tools/check.ps1 -Raw))"`
- [x] `pwsh tools/check.ps1` passes
- [x] `git diff --stat tools/check.ps1 .github/workflows/build-apk.yml` shows only these hunks

#### Manual Verification:
- [ ] After the commit, `pwsh tools/check.ps1 -Release` prints no "flutter create" output for
      Android and the "Android release APK" step passes (see Phase 5).

---

## Phase 4: Docs

### Overview
The docs say the Android project is committed, and the device smoke plays a direct-mode turn.

### Changes Required:

#### 1. Device smoke
**File**: `docs/android-device-smoke.md`
**Changes**: replace lines 3-20 with the text below. Keep the closing paragraph (the permission
model onward), and add one sentence to it as shown.

````markdown
This is the device-level check for issues #89 and #368. Run it on a physical Android device
with the release APK that `tools/check.ps1 -Release` writes to `C:\azerpg-build\artifacts`. The
file is `azerpg-android-<commit>.apk`, and it is a `direct` build.

```bash
adb install -r azerpg-android-<commit>.apk
adb shell pm clear com.example.azerpg_client
adb shell am start -n com.example.azerpg_client/.MainActivity
```

The app is listed as **AzeRPG** in the launcher and in Android's app list (#368).

Verify, with networking disabled:

1. The app launches to the AzeRPG campaign shell.
2. **New campaign → Import character card** opens the Android document picker.
3. Selecting a JSON or Markdown card returns to the app and displays import diagnostics.
4. **Campaign settings** can be saved, **Randomize settings** proposes reviewable settings from a
   seed with networking off, and the deterministic randomizer can generate a card.

Then turn networking on:

5. Open **OpenRouter settings**, enter your own OpenRouter key, choose **Save key**, then
   **Test connection**. The test succeeds.
6. Start a campaign and play one turn. The narration streams in and the turn completes (#368).
   Use a low-cost model.
7. Force-stop the app, relaunch it, and use **Resume campaign**.
8. The saved turn, recap, and recovery state remain available.

With an offline test build (`-ProviderMode offline`, `azerpg-android-offline-<commit>.apk`) skip
step 5: step 6 plays a placeholder turn and needs no network.
````

In the closing paragraph, after "AzeRPG does not request broad external-storage permission."
add: "Its only permission is `INTERNET`, for OpenRouter. A turn that fails with
`provider_network` ("Unable to reach OpenRouter") on a working connection means the build has
no network access."

#### 2. Platform support
**File**: `docs/platform-support.md`
**Changes**:

- Line 549-550, extend the sentence: "On Android, run the device procedure in
  `docs/android-device-smoke.md` to verify the file picker can read a selected card, that a
  direct-mode turn reaches OpenRouter, and that app data remains available after
  force-stop/relaunch."
- Add a section before "## Desktop builds":

```markdown
## Android project

The repository keeps the Android project in `client/android/` (#368), so its settings last
between builds. Two of them differ from what `flutter create` generates, both in
`app/src/main/AndroidManifest.xml`:

- The `INTERNET` permission. Flutter adds it to debug and profile builds only, and a release
  build needs it to reach OpenRouter.
- The app's name, "AzeRPG".

The application ID is still `com.example.azerpg_client` and release builds are signed with the
debug key; both change in #251. `local.properties`, the Gradle wrapper and key files are not
committed (see `client/android/.gitignore`). Flutter writes the first two when they are missing.

| Check | Result |
| --- | --- |
| Release APK lists `android.permission.INTERNET` and the label "AzeRPG" (`aapt2`) | <fill in from Phase 5: Pass on 2026-12-10, built from the #368 change before it was committed> |
| Direct-mode turn on a device (`docs/android-device-smoke.md`) | Not run yet |
```

- Lines 566-567, replace with: "The Windows and Linux folders are not kept in the repository.
  Generate the one you need in `client/`, then build:"
- Lines 577-578, replace with: "`flutter create` also adds `windows/**` to
  `analysis_options.yaml`, writes `.metadata`, `README.md`, `.gitignore` and
  `test/widget_test.dart` in `client/`, and may touch `pubspec.lock`; do not commit those
  changes or the generated folder."

Fill the first table row with what Phase 5 actually showed. Do not write "Pass" before it ran.

### Success Criteria:

#### Automated Verification:
- [x] `git grep -n "app-release.apk" -- docs` prints nothing
- [x] `git grep -n "does not keep generated platform folders" -- docs tools` prints nothing
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] The docs read plainly and the smoke steps match the screens on the device.

---

## Phase 5: Build a release APK from the working tree and inspect it

### Overview
`tools/check.ps1 -Release` builds only committed work, so the uncommitted change is checked with
a direct build in the worktree's `client/`. It writes nothing under `C:\azerpg-build`.

### Steps:

```powershell
cd client
flutter build apk --release --dart-define=AZERPG_PROVIDER_MODE=direct
$apk = 'build\app\outputs\flutter-apk\app-release.apk'
$aapt2 = (Get-ChildItem "$env:LOCALAPPDATA\Android\sdk\build-tools\*\aapt2.exe" | Sort-Object FullName | Select-Object -Last 1).FullName
& $aapt2 dump permissions $apk
& $aapt2 dump badging $apk | Select-String 'application-label:|^package:'
```

What the build leaves, all ignored: `client/build/` and `client/.dart_tool/` (root `.gitignore`),
`client/.flutter-plugins-dependencies` (added in Phase 1), and in `client/android/`
`local.properties`, `gradlew`, `gradlew.bat`, the wrapper jar, `.gradle/` and
`GeneratedPluginRegistrant.java` (`client/android/.gitignore`). Leave them; they cannot be
committed. If the status check below shows any other new file, do not ignore it by hand: report
it.

If the build fails because of the space in the worktree's path, copy `client/` to a new folder
without spaces under the scratch directory, build there, and say so in the report. Do not use
`C:\azerpg-build`.

### Success Criteria:

#### Automated Verification:
- [x] `flutter build apk --release --dart-define=AZERPG_PROVIDER_MODE=direct` succeeds
- [x] `aapt2 dump permissions` lists `uses-permission: name='android.permission.INTERNET'`
- [x] `aapt2 dump badging` shows `application-label:'AzeRPG'` and
      `package: name='com.example.azerpg_client'`
- [ ] `pwsh tools/check.ps1` passes after the build, and `git hash-object client/analysis_options.yaml`
      is unchanged by it
      NOTE (implementer): NOT ticked. With `client/build/` left in place the gate failed at
      `dart format` (PathNotFoundException: build paths reach 294 characters in this worktree,
      over MAX_PATH). After `client/build/` was deleted the gate passed and the hash was unchanged.
- [x] `git status --porcelain --untracked-files=all` lists only: modified `.gitignore`,
      `.github/workflows/build-apk.yml`, `client/analysis_options.yaml`,
      `docs/android-device-smoke.md`, `docs/platform-support.md`, `tools/check.ps1`; untracked
      the 19 `client/android/` files, `client/test/android_manifest_test.dart`, and the two
      `thoughts/shared/` documents for #368
- [x] `git -C C:\azerpg-build status --short` is the same as before the phase (compare with a
      copy taken first)
- [x] The first row of the table in `docs/platform-support.md` records this result

#### Manual Verification (the user, after committing):
- [ ] `pwsh tools/check.ps1 -Release` passes. The "Prepare build worktree" step runs no
      `flutter create` for Android. For a build root with nothing left from earlier builds, add
      `-BuildRoot C:\azerpg-build-368` once, and remove it afterwards with
      `git worktree remove C:\azerpg-build-368`.
- [ ] `aapt2 dump permissions C:\azerpg-build\artifacts\azerpg-android-<commit>.apk` lists
      `android.permission.INTERNET`.
- [ ] After that run, `git status` in the checkout is clean and the pre-push hook reports the
      gate already passed.
- [ ] On a physical device, run `docs/android-device-smoke.md`: the app is listed as "AzeRPG",
      **Test connection** succeeds and one direct-mode turn completes.
- [ ] Record the device, date and commit in the table in `docs/platform-support.md`.
- [ ] Optional: `pwsh tools/check.ps1 -Release -SkipQuality -Ref 1a9a9f7` still builds an APK
      (the project is generated for the older ref), then build `HEAD` again.

---

## Testing Strategy

### Unit Tests:
- `client/test/android_manifest_test.dart`: the main manifest declares `INTERNET` and the label
  "AzeRPG". It runs in the quality gate.

### Integration Tests:
- None added. The Windows integration tests are unchanged. No automated step launches the APK.

### Manual Testing Steps:
1. Commit, then `pwsh tools/check.ps1 -Release`.
2. Install `azerpg-android-<commit>.apk` on a device and follow `docs/android-device-smoke.md`.
3. Confirm the launcher shows "AzeRPG" and a direct-mode turn completes.
4. Record the result in `docs/platform-support.md`.

## Performance Considerations

None. The repository grows by about 14 KB. The release build no longer generates the Android
project.

## Migration Notes

- The application ID and the debug signing key are unchanged, so the new APK installs over an
  APK built earlier on the same computer.
- The existing `C:\azerpg-build` needs no cleanup: `git checkout --force` replaces its generated
  Android files with the committed ones.
- Other open branches do not have `client/android/`. After they merge `main`, their gate runs
  see the folder and the committed `android/**` entry together, so their trees stay clean.
- #251 builds on this folder: the application ID, signing config and icon are edited there.

## Decisions Made Autonomously

1. **`client/analysis_options.yaml` (research Q1).** Question: is committing the `android/**`
   exclude part of this change? Choice: yes. Commit `- android/**` under `analyzer.exclude` and
   reword the header comment. Rationale: Flutter's migration writes the file only when an entry
   is missing, and compares exact strings; with the entry committed the gate's `flutter pub get`
   changes nothing and the pass stamp works. Revisit: if a later Flutter version adds a
   different entry, the gate will leave the file modified again; commit what it adds.
2. **Files `flutter create` writes outside `android/` (research Q2).** Question: which of
   `.metadata`, `client/.gitignore`, `client/README.md`, `test/widget_test.dart` and the `.iml`
   files are committed? Choice: none; the implementer deletes them. Rationale: the issue names
   only `client/android/`; the template test does not compile; `.metadata` records per-platform
   revisions and would be rewritten whenever Windows or Linux is generated, leaving a tracked
   file modified. Revisit: if `flutter upgrade` migrations for the Android project are wanted,
   commit `.metadata` then.
3. **Ignore rules (research Q3).** Question: root `.gitignore` entries, or commit
   `client/.gitignore`? Choice: add `.flutter-plugins-dependencies` and `*.iml` to the root
   `.gitignore`. Rationale: one ignore file is the repository's pattern, and Flutter's 45-line
   template would mostly repeat it. Revisit: if another untracked file appears after a build,
   add it to the root `.gitignore`.
4. **Line endings (research Q4).** Question: a `.gitattributes` rule for `client/android/`?
   Choice: no rule. Rationale: `core.autocrlf` stores the CRLF files with LF like the rest of
   the repository, and Gradle, Kotlin and XML read either. Revisit: if a clone without
   `autocrlf` shows whole-file diffs, add `client/android/** text=auto`.
5. **Package name and signing (research Q5).** Question: does anything about the application ID
   or signing change here? Choice: no. `com.example.azerpg_client` and debug signing stay as
   generated, and the smoke procedure keeps that package name. Rationale: the task's scope; they
   belong to #251. Revisit: nothing; #251 changes them in the committed folder.
6. **`.github/workflows/build-apk.yml` (research Q6).** Question: edit the disabled workflow or
   leave it? Choice: delete its "Generate Android project" step and the comment above it.
   Rationale: the comment would be false, and a reference workflow should show the build as it
   now works. The step would be harmless but misleading. Revisit: if the workflows are meant to
   be frozen as they last ran, restore the four lines.
7. **Smoke procedure shape (research Q7).** Question: where does the direct-mode step go, do the
   offline steps stay, and which key and model? Choice: steps 1 to 4 stay under "with networking
   disabled". A new lead-in "Then turn networking on" is followed by: save a key and
   **Test connection**, play one turn, then the existing force-stop and resume steps (now 7 and
   8). "Start an offline turn" is removed, with a note for the offline test build. The tester
   uses their own key and a low-cost model; the existing closing line already forbids recording
   credentials. Rationale: the default release APK is a `direct` build, where an offline turn
   cannot be started at all, so the old step 5 could not be followed. Revisit: if the smoke is
   meant to run on the offline test build, split it into two procedures, one per build.
8. **`adb install -r app-release.apk` (research Q8).** Question: correct the file name in the
   same change? Choice: yes, to `azerpg-android-<commit>.apk`. Rationale: the paragraph is being
   rewritten anyway and the old name does not exist in `artifacts`. Revisit: nothing.
9. **Device evidence (research Q9).** Question: who runs the device check, and where is it
   recorded? Choice: the user runs it after committing. The result goes in a two-row table in a
   new "Android project" section of `docs/platform-support.md`; the implementer fills the
   `aapt2` row and writes "Not run yet" for the device row. Rationale: the implementer has no
   device; the dated results table and "Not run yet" are the page's existing pattern. Revisit:
   if the result belongs in the pull request only, drop the table.
10. **Existing build worktree and "fresh checkout" (research Q10).** Question: is a fresh
    checkout a new `-BuildRoot`, or the existing `C:\azerpg-build`? Choice: either passes; the
    plan asks the user for the normal run, and offers `-BuildRoot C:\azerpg-build-368` once for
    a root with nothing left over. The implementer never touches `C:\azerpg-build`. Rationale:
    `git checkout --force` replaces the old generated files with the committed ones, so the
    existing root builds what a new one would; a new root costs a full Windows build first.
    Revisit: if the existing root fails on leftovers, delete its `client\android` once.
11. **"Android arm64/armv7" (research Q11).** Question: reword the supported-targets row, since
    the APK also carries `x86_64`? Choice: leave it. Rationale: not part of the issue; which
    ABIs ship is a release decision for #251. Revisit: reword it in #251.
12. **How the folder is produced.** Question: generate in place, or copy from
    `C:\azerpg-build\client\android`? Choice: `flutter create --platforms=android .` in the
    worktree's `client/`, then delete the files it writes elsewhere. Rationale: it is the command
    `check.ps1` used, it does not depend on another folder's state, and it does not overwrite
    existing files. Revisit: if the result differs from the 19 files listed, compare with
    `C:\azerpg-build\client\android` (read only) before going on.
13. **Verifying uncommitted work.** Question: how is a release APK built without a commit and
    without touching `C:\azerpg-build`? Choice: `flutter build apk --release
    --dart-define=AZERPG_PROVIDER_MODE=direct` in the worktree's `client/`, inspected with
    `aapt2`. Everything it leaves is ignored, and a final `git status --untracked-files=all`
    check lists the only files allowed. Rationale: `check.ps1 -Release` builds a ref, not the
    working tree. Revisit: if the build fails on the path's space, build a copy in the scratch
    directory.
14. **The `check.ps1` guard.** Question: the issue says the script already skips `flutter create`
    when the folder exists; is any change needed? Choice: test for
    `android\app\build.gradle.kts` instead of the folder, and reword the comment. Rationale:
    after one build of the new commit, ignored files keep `client\android` alive in the build
    worktree, so `-Ref` on an older commit (the help text's own example) would find the folder,
    skip generation and fail. Revisit: if older refs are never rebuilt, the guard can go.
15. **A manifest test in the gate.** Question: add a test the issue does not ask for? Choice: a
    two-case test, `client/test/android_manifest_test.dart`. Rationale: the gate never builds
    Android, so nothing else would notice the permission or label being lost; it also gives the
    implementer a check that needs no device. Revisit: if tests that read project files are
    unwanted, delete it and rely on the `aapt2` check.
16. **`tools/build_linux.sh`.** Question: keep `client/android/` out of the Linux build's
    source archive? Choice: no change. Rationale: `flutter build linux` ignores the folder and
    `flutter pub get` needs no Android SDK. Revisit: if the WSL build fails after this change,
    add `--exclude=client/android` to the script's `tar -xf`.
17. **Phasing.** Question: the command asks for approval of the phase structure. Choice: five
    phases: generate and keep the tree clean; manifest and test; build script; docs; APK build
    and inspection. Rationale: each ends with a gate run, and the slow APK build happens once,
    after everything it should contain. Revisit: phases 3 and 4 can swap.

## References

- Issue: mthous72/AzeRPG#368 (blocks #251)
- Research: `thoughts/shared/research/2026-12-10-issue-368-android-internet-permission-research.md`
- Build script: `tools/check.ps1:117-119,135-149,163-187,231-236`
- Flutter migration: `flutter_tools/lib/src/migrations/analysis_options_migration.dart:53-110`
- Reference project (read only): `C:\azerpg-build\client\android\`
- Docs: `docs/android-device-smoke.md`, `docs/platform-support.md:549-550,564-578`
- Precedent for naming the app in a platform project: `client/tool/configure_windows_runner.ps1` (#321)
