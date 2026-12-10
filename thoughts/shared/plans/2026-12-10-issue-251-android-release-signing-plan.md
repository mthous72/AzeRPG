---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#251
branch: feat/issue-251-android-release-signing
base_commit: 95ea32c
research: thoughts/shared/research/2026-12-10-issue-251-android-release-signing-research.md
status: ready
---

# Android application ID, release signing and internal testing (#251) Implementation Plan

## Overview

The Android app still has Flutter's generated identity (`com.example.azerpg_client`), release
builds are signed with the debug key, `tools/check.ps1 -Release` builds an APK only with a fixed
version code of 1, the launcher icon is Flutter's, and automatic backup copies everything,
including flutter_secure_storage's files, which cannot be read after a restore. This plan gives
the app its permanent application ID `io.github.mthous72.azerpg`, signs release builds with a key
kept outside every checkout, builds an app bundle with a build number that rises on every build,
turns automatic backup on for the campaign database only, adds a placeholder AzeRPG launcher
icon with tooling ready for real art, and documents the key setup, the Play Console steps and
the device checks. Publishing to the internal testing track is the owner's manual work.

Paths are relative to the repository root. The working root is the worktree
`C:\Users\Matthew Houston\source\repos\AzeRPG.worktrees\feat-issue-251-android-release-signing`.
Never change the main checkout or `C:\azerpg-build`.

The implementer does not commit, stage, push, open a pull request or post to GitHub, has no
device and no Play Console access, and **never generates, reads, prints or copies a real
signing key or its passwords**. The only keystore the implementer creates is a throwaway test
key in a temporary folder outside the repository, deleted at the end of Phase 7.

The Motz SOPs on `M:\Software Development\Docs\SOP\` cover .NET desktop work and do not mention
Flutter, Android or code signing (checked with a search for those terms), so none applies here.

## Current State Analysis

- `client/android/app/build.gradle.kts:8,19`: `namespace` and `applicationId` are
  `com.example.azerpg_client`. `:32-38`: the release build type uses
  `signingConfigs.getByName("debug")`. There is no `signingConfigs` block or properties loading.
- `client/android/app/src/main/kotlin/com/example/azerpg_client/MainActivity.kt:1`:
  `package com.example.azerpg_client`. The manifest refers to `.MainActivity` relative to the
  namespace (`AndroidManifest.xml:10`).
- `client/android/app/src/main/AndroidManifest.xml:5-8`: `<application>` has `label`, `name`,
  `icon` only. No backup attributes, no `res/xml/`. Default auto backup is on and copies the
  whole data directory, including `shared_prefs/FlutterSecureStorage.xml` and
  `shared_prefs/FlutterSecureKeyStorage.xml`, whose AES key is wrapped by an Android Keystore key
  that is never backed up.
- The campaign database is `/data/data/<appId>/app_flutter/azerpg.sqlite3` plus `-wal`, `-shm`,
  `-journal` side files (`local_database_io.dart:121-133`; `getApplicationDocumentsDirectory()`
  is `getDir("flutter")` on Android). In backup XML that is `domain="root"`, `app_flutter/...`.
  Damaged copies `azerpg.sqlite3.corrupt-*` sit in the same folder (`:192-199`).
- `client/android/.gitignore:12-14` ignores `key.properties`, `**/*.keystore`, `**/*.jks` under
  `client/android/` only. The root `.gitignore` has no key entries.
- `tools/check.ps1:233-238`: one step, `flutter build apk --release $modeDefine`, no
  `--build-number`. The help text (`:18`) and README (`:103`) name the APK only.
  `client/pubspec.yaml:4` is `version: 0.1.0+1`.
- Release builds run in `C:\azerpg-build` (`check.ps1:163-189`), a separate worktree, after the
  Windows build and integration tests. A key file under any checkout would not be seen there.
- `mipmap-*/ic_launcher.png` are Flutter's default (192 px at xxxhdpi); there is no adaptive
  icon. `flutter_launcher_icons` is not a dependency. `tools/art/*.py` build the M7 art from
  `docs/art/source/` with Pillow (installed on this machine). `docs/art/source/closed-oxblood-source.png`
  (1037x1517 RGBA) is an AzeRPG-owned closed leather book.
- Docs naming the old ID or debug signing: `README.md:13`, `docs/android-device-smoke.md:3-11`,
  `docs/operations/release-and-rollback.md:55,80,87`, `docs/platform-support.md:7,565-583`.
- `.github/workflows/build-apk.yml:41-45` (disabled) builds `flutter build apk --release` with
  no key material.
- `release/pilot` is at 3a40234. Of the files this plan touches, only
  `docs/operations/release-and-rollback.md` differs between it and `main` (the 10-line "The pilot
  branch" section, lines 41-49 on `main`). `client/lib/services/local_database_io.dart` also
  differs (#345), so this plan does not touch it.

## Desired End State

- `client/android/` builds `io.github.mthous72.azerpg`: `applicationId`, `namespace` and the
  Kotlin package all use it, and nothing under `client/android/` says `com.example`.
- A release build reads its signing key from a properties file outside the repository:
  `AZERPG_ANDROID_KEY_PROPERTIES` when set (and then the file must exist), otherwise
  `%USERPROFILE%\.azerpg\android-key.properties`. With neither, it falls back to the debug key
  and logs a warning, so `flutter run --release` and the reference workflow still work.
- `pwsh tools/check.ps1 -Release` refuses to start the release builds without the key file,
  then writes `azerpg-android-<tag>.aab` and `azerpg-android-<tag>.apk`, both signed with the
  release key and with version code from `-BuildNumber` or, by default, the UTC build time as
  `yyDDDHHmm` (for example `263441530`).
- The manifest turns automatic backup on with `backup_rules.xml` (Android 11 and older) and
  `data_extraction_rules.xml` (Android 12+, cloud backup and device transfer). Both include only
  `app_flutter/azerpg.sqlite3`, `-wal` and `-journal`, and exclude both flutter_secure_storage
  files.
- The launcher shows a placeholder AzeRPG icon (the closed oxblood book on parchment), adaptive
  on Android 8+, built by `tools/art/build_launcher_icons.py`, which also writes the 512x512 Play
  store icon to `docs/art/icon/`.
- `client/test/android_release_config_test.dart` keeps the ID, backup rules and adaptive icon in
  place; `pwsh tools/check.ps1` passes.
- `docs/operations/android-release.md` gives the owner the exact `keytool` command, the
  properties file format, key custody, the build number scheme, the Play Console checklist and
  the upgrade check. The smoke procedure uses the new ID and adds a restore that asks for the key
  again. Rollback steps, README and platform support describe release signing.
- After the owner creates the key, commits and uploads (Manual Verification): a signed bundle is
  installed from the internal testing track, passes the smoke procedure including a direct-mode
  turn and the restore, and a second upload with a higher build number installs over it and keeps
  its campaigns. The commit is cherry-picked onto `release/pilot` cleanly.

### Key Discoveries:
- `--build-number` overrides the pubspec build number and becomes `flutter.versionCode`
  (`flutter_command.dart:629-631,1020,1116`; `build.gradle.kts:28`). `flutter build appbundle`
  writes `build/app/outputs/bundle/release/app-release.aab` (`gradle.dart:1337`).
- flutter_secure_storage 9.2.4's Keystore alias is `<packageName>.FlutterSecureStoragePluginKey`
  (`RSACipher18Implementation.java:39-41`): it follows the new ID with no code change.
- With an `<include>` in backup rules, only included paths are backed up, so the secure-storage
  files are out by construction; the explicit `<exclude>` lines record the owner's decision.
- Java `.properties` treats `\` as an escape. The properties file uses a `storeFile` relative to
  its own folder (or forward slashes), which the Gradle code resolves.
- With PKCS12 keystores (keytool's default), the key password is the store password.
- `keytool` is on the PATH here (`C:\Program Files\Microsoft\jdk-11.0.16.101-hotspot\bin`);
  `apksigner.bat` and `aapt2.exe` are in `%LOCALAPPDATA%\Android\sdk\build-tools\36.1.0\`.
- A `client/build/` folder in this deep worktree breaks `dart format` (MAX_PATH; #368 plan,
  Phase 5 note). Delete it after every local Android build, before the gate.
- `core.autocrlf` is `true`: working-tree files have CRLF. Tests that match line starts must
  allow `\r?\n`.
- Crash reports and turn events stay in the local database; the only network traffic is to
  OpenRouter with the player's key (no upload code in `client/lib/services/crash/`). This matters
  for the Data safety form.

## What We're NOT Doing

- Not changing the Windows or Linux organization, app-support folder or icons (#369), and not
  touching `tools/windows_installer.iss` or `docs/platform-support.md:618-671`.
- Not measuring performance (#362).
- Not changing the database schema, the bundle format, or `client/lib/` at all.
- Not changing `version: 0.1.0+1` in `pubspec.yaml` or the build name `0.1.0`.
- Not adding `flutter_launcher_icons` or any dependency; `pubspec.yaml` and `pubspec.lock` are
  unchanged.
- Not producing final icon art, a monochrome (themed) icon, store screenshots or a feature
  graphic. Real art comes with M7 art polish (#363).
- Not editing `.github/workflows/build-apk.yml`; the debug fallback keeps it building.
- Not editing `docs/roadmap.md` or lines 41-49 of `docs/operations/release-and-rollback.md`
  (they would not cherry-pick cleanly).
- Not writing the privacy policy, filling in the Data safety form or the content rating, or doing
  anything in Play Console. Those are the owner's.
- Not uploading anything, not generating a real key, not running `tools/check.ps1 -Release`
  (it builds committed work only).

## Implementation Approach

Change identity first, because everything else names it. Then signing, backup and the icon, all
inside `client/android/` and checked by one new test file. Then the build script and the docs.
The slow Android builds happen once, in Phase 7, with a throwaway key, after everything they
should contain is in place; each earlier phase ends with the quality gate.

---

## Phase 1: Final application ID

### Overview
The app's ID, namespace and Kotlin package are `io.github.mthous72.azerpg`.

### Changes Required:

#### 1. Gradle
**File**: `client/android/app/build.gradle.kts`
**Changes**: line 8 `namespace = "io.github.mthous72.azerpg"`. Lines 18-19: replace the TODO
comment and value with:

```kotlin
        // Permanent once the app is on Google Play: Android treats another ID as another app (#251).
        applicationId = "io.github.mthous72.azerpg"
```

#### 2. Kotlin package
Move `client/android/app/src/main/kotlin/com/example/azerpg_client/MainActivity.kt` to
`client/android/app/src/main/kotlin/io/github/mthous72/azerpg/MainActivity.kt` with
`Move-Item` (not `git mv`, which stages), change its first line to
`package io.github.mthous72.azerpg`, and delete the now-empty `kotlin/com/` folder tree.

#### 3. Test
**File**: `client/test/android_release_config_test.dart` (new). Later phases add groups to it.
Run `dart format` on it.

```dart
// Android release configuration (#251). The gate never builds Android, so these
// checks keep the settings a release build depends on.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Permanent once the app is on Google Play.
const applicationId = 'io.github.mthous72.azerpg';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('the app has its final application ID and namespace', () {
    final gradle = read('android/app/build.gradle.kts');
    expect(gradle, contains('applicationId = "$applicationId"'));
    expect(gradle, contains('namespace = "$applicationId"'));
    expect(gradle, isNot(contains('com.example')));
  });

  test('MainActivity is in the namespace package', () {
    final activity = read(
        'android/app/src/main/kotlin/io/github/mthous72/azerpg/MainActivity.kt');
    expect(activity,
        matches(RegExp(r'^package io\.github\.mthous72\.azerpg\r?\n')));
    expect(Directory('android/app/src/main/kotlin/com').existsSync(), isFalse);
  });
}
```

### Success Criteria:

#### Automated Verification:
- [x] `git grep --untracked -n "com.example" -- client/android` prints nothing
- [x] `cd client; flutter test test/android_release_config_test.dart` passes
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] None in this phase.

---

## Phase 2: Release signing from a key outside the repository

### Overview
Release builds sign with the key named by a properties file outside every checkout, and fall
back to the debug key, with a warning, only when no file is configured.

### Changes Required:

#### 1. Gradle
**File**: `client/android/app/build.gradle.kts`
**Changes**: add an import as the first line of the file, a key-loading block between the
`plugins { }` block and `android {`, a `signingConfigs` block in `android { }` before
`buildTypes`, and replace the release build type. Do not print any property value.

```kotlin
import java.util.Properties

plugins {
    // unchanged
}

// Release signing (#251). The key and its passwords never enter the repository. They are in a
// properties file that every checkout and the release build worktree (C:\azerpg-build) can
// reach: the path in AZERPG_ANDROID_KEY_PROPERTIES, else ~/.azerpg/android-key.properties.
// See docs/operations/android-release.md.
val keyPropertiesFromEnv: String? =
    System.getenv("AZERPG_ANDROID_KEY_PROPERTIES")?.takeIf { it.isNotBlank() }
val keyPropertiesFile: File =
    if (keyPropertiesFromEnv != null) File(keyPropertiesFromEnv)
    else File(System.getProperty("user.home"), ".azerpg/android-key.properties")
if (keyPropertiesFromEnv != null && !keyPropertiesFile.isFile) {
    throw GradleException("AZERPG_ANDROID_KEY_PROPERTIES names $keyPropertiesFile, which does not exist.")
}
val releaseKey: Properties? =
    if (keyPropertiesFile.isFile) Properties().apply { keyPropertiesFile.inputStream().use { load(it) } }
    else null

fun releaseKeyValue(name: String): String =
    releaseKey?.getProperty(name)?.trim()?.takeIf { it.isNotEmpty() }
        ?: throw GradleException("$keyPropertiesFile has no $name.")

android {
    // namespace, compileSdk, ndkVersion, compileOptions, defaultConfig unchanged

    signingConfigs {
        if (releaseKey != null) {
            create("release") {
                // A relative storeFile is next to the properties file.
                storeFile = keyPropertiesFile.parentFile.resolve(releaseKeyValue("storeFile"))
                storePassword = releaseKeyValue("storePassword")
                keyAlias = releaseKeyValue("keyAlias")
                keyPassword = releaseKeyValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (releaseKey != null) {
                signingConfigs.getByName("release")
            } else {
                // No key on this computer, so `flutter run --release` still works.
                // tools/check.ps1 -Release refuses to build without the key.
                logger.warn("No Android release key at $keyPropertiesFile; release builds are signed with the debug key.")
                signingConfigs.getByName("debug")
            }
        }
    }
}
```

#### 2. Root `.gitignore`
**Changes**: append, so a key file is ignored anywhere in the repository, not only under
`client/android/`:

```
# Android signing keys never enter the repository (#251).
*.jks
*.keystore
*key.properties
```

### Success Criteria:

#### Automated Verification:
- [x] `git check-ignore x.jks client/x.keystore android-key.properties` prints all three
- [x] `pwsh tools/check.ps1` passes
- [x] The builds in Phase 7 show the three behaviours (throwaway key, missing named file, no file)

#### Manual Verification:
- [ ] None in this phase.

---

## Phase 3: Automatic backup without the key

### Overview
Automatic backup and device transfer copy the campaign database only. flutter_secure_storage's
files are excluded on every Android version, so a restored app asks for the OpenRouter key.

### Changes Required:

#### 1. Manifest
**File**: `client/android/app/src/main/AndroidManifest.xml`
**Changes**: add a comment before `<application` and three attributes after `android:icon`.

```xml
    <!-- Automatic backup copies the campaign database only, never the OpenRouter key (#251):
         res/xml/backup_rules.xml on Android 11 and older, res/xml/data_extraction_rules.xml on
         Android 12 and later. -->
    <application
        android:label="AzeRPG"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:allowBackup="true"
        android:fullBackupContent="@xml/backup_rules"
        android:dataExtractionRules="@xml/data_extraction_rules">
```

If the release build in Phase 7 reports a manifest merger conflict on one of these attributes
from a plugin, add `xmlns:tools="http://schemas.android.com/tools"` to `<manifest>` and
`tools:replace="android:allowBackup"` (or the attribute named) to `<application>`, and say so in
the report.

#### 2. Rules for Android 11 and older
**File**: `client/android/app/src/main/res/xml/backup_rules.xml` (new)

```xml
<?xml version="1.0" encoding="utf-8"?>
<!-- Automatic backup on Android 11 and older (#251). Android 12 and later use
     data_extraction_rules.xml, which must say the same.

     Only the campaign database is backed up. getApplicationDocumentsDirectory() is app_flutter/
     on Android, and client/lib/services/local_database_io.dart names the file; change these
     paths if either changes. Damaged copies (azerpg.sqlite3.corrupt-*) are left out.

     flutter_secure_storage keeps the OpenRouter key in two shared-preferences files, encrypted
     with an Android Keystore key that is never backed up, so a restored copy could not be read.
     They are excluded, and a restored app asks for the key again. -->
<full-backup-content>
    <include domain="root" path="app_flutter/azerpg.sqlite3"/>
    <include domain="root" path="app_flutter/azerpg.sqlite3-wal"/>
    <include domain="root" path="app_flutter/azerpg.sqlite3-journal"/>
    <exclude domain="sharedpref" path="FlutterSecureStorage.xml"/>
    <exclude domain="sharedpref" path="FlutterSecureKeyStorage.xml"/>
</full-backup-content>
```

#### 3. Rules for Android 12 and later
**File**: `client/android/app/src/main/res/xml/data_extraction_rules.xml` (new)

```xml
<?xml version="1.0" encoding="utf-8"?>
<!-- Automatic backup and device-to-device transfer on Android 12 and later (#251). The same
     rules as backup_rules.xml, which explains them. Keystore keys do not transfer between
     devices either, so device transfer excludes the secure-storage files too. -->
<data-extraction-rules>
    <cloud-backup>
        <include domain="root" path="app_flutter/azerpg.sqlite3"/>
        <include domain="root" path="app_flutter/azerpg.sqlite3-wal"/>
        <include domain="root" path="app_flutter/azerpg.sqlite3-journal"/>
        <exclude domain="sharedpref" path="FlutterSecureStorage.xml"/>
        <exclude domain="sharedpref" path="FlutterSecureKeyStorage.xml"/>
    </cloud-backup>
    <device-transfer>
        <include domain="root" path="app_flutter/azerpg.sqlite3"/>
        <include domain="root" path="app_flutter/azerpg.sqlite3-wal"/>
        <include domain="root" path="app_flutter/azerpg.sqlite3-journal"/>
        <exclude domain="sharedpref" path="FlutterSecureStorage.xml"/>
        <exclude domain="sharedpref" path="FlutterSecureKeyStorage.xml"/>
    </device-transfer>
</data-extraction-rules>
```

If the Phase 7 release build fails in lint (`lintVitalRelease`) because an `<exclude>` is "not in
an included path", delete the four `<exclude>` lines from the rules files (the include list
already leaves those files out), keep the comments, change the test in item 4 to check that no
`domain="sharedpref"` element appears, and say so in the report.

#### 4. Test
**File**: `client/test/android_release_config_test.dart`
**Changes**: add a group. Run `dart format`.

```dart
  group('automatic backup copies the campaign database only', () {
    const database = [
      '<include domain="root" path="app_flutter/azerpg.sqlite3"/>',
      '<include domain="root" path="app_flutter/azerpg.sqlite3-wal"/>',
      '<include domain="root" path="app_flutter/azerpg.sqlite3-journal"/>',
    ];
    const secureStorage = [
      '<exclude domain="sharedpref" path="FlutterSecureStorage.xml"/>',
      '<exclude domain="sharedpref" path="FlutterSecureKeyStorage.xml"/>',
    ];

    void expectRules(String rules) {
      for (final line in [...database, ...secureStorage]) {
        expect(rules, contains(line));
      }
      expect(RegExp('<include').allMatches(rules), hasLength(database.length));
    }

    test('the manifest turns backup on with both rule files', () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android:allowBackup="true"'));
      expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
      expect(manifest,
          contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
    });

    test('Android 11 and older', () {
      expectRules(read('android/app/src/main/res/xml/backup_rules.xml'));
    });

    test('Android 12 and later, cloud backup and device transfer', () {
      final rules =
          read('android/app/src/main/res/xml/data_extraction_rules.xml');
      for (final section in ['cloud-backup', 'device-transfer']) {
        final body = RegExp('<$section>(.*?)</$section>', dotAll: true)
            .firstMatch(rules)!
            .group(1)!;
        expectRules(body);
      }
    });
  });
```

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/android_release_config_test.dart` passes
- [x] (Contingency applied: excludes removed after lintVitalRelease rejected them; instead verified the test fails when a `device-transfer` include is removed or a `sharedpref` element is added.) The test fails when one `<exclude>` line is removed from `data_extraction_rules.xml`'s
      `device-transfer` section (try it, then restore the line)
- [x] `pwsh tools/check.ps1` passes
- [x] Phase 7's release APK shows the three attributes (`aapt2 dump xmltree`)

#### Manual Verification:
- [ ] The restore in the smoke procedure (Phase 6) brings back the campaigns and asks for the key.

---

## Phase 4: Placeholder launcher icon and its tooling

### Overview
The app has an AzeRPG icon now, made from art the project already owns, by a script that takes
any replacement art later.

### Changes Required:

#### 1. Icon builder
**File**: `tools/art/build_launcher_icons.py` (new), in the style of
`tools/art/build_storybook_assets.py` (docstring, `ROOT`, Pillow, `argparse`, `main()`).

- `--source` (default `docs/art/source/closed-oxblood-source.png`): an RGBA image; its alpha
  bounding box is the artwork. `--background` (default `#E6CFA4`, the theme's
  `secondaryContainer` parchment, `client/lib/theme/storybook_theme.dart:108`).
- All resizing from the source with `Image.Resampling.LANCZOS`; output is deterministic.
- Writes, under `client/android/app/src/main/res/`:
  - `mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png` at 48, 72, 96, 144, 192 px: the
    legacy icon for Android 7 (minSdk 24) — a parchment rounded square (corner radius 12.5% of
    the side, transparent outside) with the artwork centred, its height 80% of the side.
  - `mipmap-{mdpi,…,xxxhdpi}/ic_launcher_foreground.png` at 108, 162, 216, 324, 432 px: the
    adaptive foreground — transparent, artwork centred with its height 50% of the side, so the
    whole book stays inside the 66 dp safe zone.
- Writes `docs/art/icon/play-store-icon-512.png`: 512x512, opaque parchment, artwork centred at
  80% height (Play's store listing icon; Play rounds the corners itself).
- Checks every output's size after writing and raises if one differs.

Run it from the repository root: `python tools/art/build_launcher_icons.py`. (Pillow is in the
user site-packages here, so do not use `python -I`.)

#### 2. Adaptive icon resources (hand-written)
**File**: `client/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` (new)

```xml
<?xml version="1.0" encoding="utf-8"?>
<!-- Adaptive launcher icon (Android 8 and later). The PNGs are built by
     tools/art/build_launcher_icons.py (#251). -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
```

**File**: `client/android/app/src/main/res/values/colors.xml` (new)

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- Parchment behind the adaptive launcher icon; tools/art/build_launcher_icons.py uses
         the same colour. -->
    <color name="ic_launcher_background">#E6CFA4</color>
</resources>
```

#### 3. Art notes
**File**: `docs/art/README.md`
**Changes**: add a section before "## Art credits":

````markdown
## Launcher icon

The Android launcher icon and the 512 × 512 Play store icon (`docs/art/icon/play-store-icon-512.png`)
are a placeholder (#251): the closed oxblood book on parchment. Real icon art is part of M7 art
polish (#363). To replace it, save the new art as a PNG with a transparent background and run:

```sh
python tools/art/build_launcher_icons.py --source path/to/icon-art.png
```

It writes the legacy and adaptive icons into `client/android/app/src/main/res/` and the store
icon. If the background colour changes, pass `--background` and change
`ic_launcher_background` in `client/android/app/src/main/res/values/colors.xml` to match.
````

In "## Art credits", append a sentence: "The placeholder launcher and store icons were made from
the closed oxblood book source with Pillow on December 10, 2026 (#251)."

#### 4. Test
**File**: `client/test/android_release_config_test.dart`
**Changes**: add:

```dart
  test('the launcher icon is adaptive on Android 8 and later', () {
    final icon =
        read('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml');
    expect(icon, contains('@mipmap/ic_launcher_foreground'));
    expect(icon, contains('@color/ic_launcher_background'));
    for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      final folder = 'android/app/src/main/res/mipmap-$density';
      expect(File('$folder/ic_launcher.png').existsSync(), isTrue);
      expect(File('$folder/ic_launcher_foreground.png').existsSync(), isTrue);
    }
  });
```

### Success Criteria:

#### Automated Verification:
- [x] `python tools/art/build_launcher_icons.py` succeeds; running it a second time leaves
      `git status --porcelain` unchanged (deterministic output)
- [x] `python -c "from PIL import Image; print(Image.open('docs/art/icon/play-store-icon-512.png').size)"`
      prints `(512, 512)`; the file is under 1 MiB
- [x] View `docs/art/icon/play-store-icon-512.png` and the xxxhdpi `ic_launcher.png` and
      `ic_launcher_foreground.png` with the Read tool: the whole book is visible and centred
- [x] `cd client; flutter test test/android_release_config_test.dart` passes
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] On a device, the launcher shows the book icon, and on Android 8+ it is masked to the
      launcher's shape without cutting the book.

---

## Phase 5: Release builds in `tools/check.ps1`

### Overview
`-Release` checks for the key before any build, then writes an app bundle and an APK signed with
it, with a build number that rises with every build.

### Changes Required:

#### 1. Parameter
**File**: `tools/check.ps1`, `param(` block (lines 42-56). Add after `$RequireInstaller`:

```powershell
    # Android version code. Defaults to the UTC build time as yyDDDHHmm, so every build is
    # higher than the last, also when an older ref is rebuilt for a rollback (#251).
    [ValidateRange(1, 2100000000)]
    [int]$BuildNumber = 0,
```

#### 2. Build number and key step
**File**: `tools/check.ps1`
**Changes**: after `$client = Join-Path $BuildRoot 'client'` (line 158) add:

```powershell
    if (-not $BuildNumber) {
        $now = (Get-Date).ToUniversalTime()
        $BuildNumber = [int]('{0:yy}{1:000}{0:HHmm}' -f $now, $now.DayOfYear)
    }
```

After the "Prepare build worktree" step (after line 189) add a step, so a missing key fails
before the long Windows build:

```powershell
    # Android release builds are signed with the release key (#251). Its properties file is
    # outside every checkout; docs/operations/android-release.md says how to make it.
    Invoke-Step 'Android release key' {
        $keyProperties = $env:AZERPG_ANDROID_KEY_PROPERTIES
        if (-not $keyProperties) { $keyProperties = Join-Path $HOME '.azerpg\android-key.properties' }
        if (-not (Test-Path $keyProperties -PathType Leaf)) {
            throw "No Android release key properties at $keyProperties. See docs/operations/android-release.md."
        }
        # Named explicitly, so Gradle fails instead of falling back to the debug key.
        $env:AZERPG_ANDROID_KEY_PROPERTIES = (Resolve-Path $keyProperties).Path
        $keyProperties
    }
```

#### 3. Android steps
**File**: `tools/check.ps1`, lines 233-238. Replace the one step with two:

```powershell
        $buildNumberArg = "--build-number=$BuildNumber"
        Invoke-Step 'Android app bundle' {
            Invoke-Native flutter build appbundle --release $modeDefine $buildNumberArg
            $aab = Join-Path $artifacts "azerpg-android-$tag.aab"
            Copy-Item 'build\app\outputs\bundle\release\app-release.aab' $aab -Force
            "$aab (build $BuildNumber)"
        }
        Invoke-Step 'Android release APK' {
            Invoke-Native flutter build apk --release $modeDefine $buildNumberArg
            $apk = Join-Path $artifacts "azerpg-android-$tag.apk"
            Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' $apk -Force
            "$apk (build $BuildNumber)"
        }
```

#### 4. Help text
**File**: `tools/check.ps1`, line 18. Replace with:

```
  - Android: flutter build appbundle --release (for Google Play) and flutter build apk
    --release (for direct installs), signed with the release key, which must exist (see
    docs/operations/android-release.md). Both get a version code that rises with every
    build: the UTC build time as yyDDDHHmm, or -BuildNumber.
```

Add an example after the last one:

```
.EXAMPLE
pwsh tools/check.ps1 -Release -Ref origin/release/pilot -BuildNumber 263441531
Builds the pilot branch with a chosen Android version code.
```

#### 5. README, local checks
**File**: `README.md`, line 103. Replace "then the Android APK;" with "then the Android app
bundle and APK, signed with the release key and given a rising build number (see
[Android release](docs/operations/android-release.md));".

### Success Criteria:

#### Automated Verification:
- [x] The script parses:
      `pwsh -NoProfile -Command "[void][scriptblock]::Create((Get-Content tools/check.ps1 -Raw))"`
- [x] The build-number expression gives nine digits:
      `pwsh -NoProfile -Command "$now=(Get-Date).ToUniversalTime(); '{0:yy}{1:000}{0:HHmm}' -f $now, $now.DayOfYear"`
- [x] `pwsh tools/check.ps1` passes (the gate does not run the release steps)
- [x] `git diff --stat tools/check.ps1 README.md` shows only these hunks

#### Manual Verification:
- [ ] After the commit, `pwsh tools/check.ps1 -Release` with the key in place passes, lists
      "Android release key", "Android app bundle" and "Android release APK", and writes both
      files with the same build number (see Phase 7).
- [ ] With `AZERPG_ANDROID_KEY_PROPERTIES` pointing at a missing file, `-Release` fails at
      "Android release key" before the Windows build.

---

## Phase 6: Docs

### Overview
The owner has one page for the key, the build number, Play Console and the upgrade check; every
other page names the new ID and release signing; the smoke procedure includes the restore.

### Changes Required:

#### 1. Android release guide
**File**: `docs/operations/android-release.md` (new). Sections and the text that must be in them:

**Signing key.** Google Play App Signing keeps the key that signs what players install; the key
made here is the **upload key**, which signs what `tools/check.ps1 -Release` builds. Make it once,
on the computer that builds releases, outside every checkout:

```powershell
New-Item -ItemType Directory -Force "$HOME\.azerpg" | Out-Null
keytool -genkeypair -v -keystore "$HOME\.azerpg\azerpg-upload.jks" -storetype PKCS12 -alias azerpg-upload -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=AzeRPG upload key"
```

keytool asks for a password twice; type it there, never on the command line. (`keytool` comes with
a JDK; if it is not on the PATH, run `flutter doctor -v` and use the `keytool.exe` next to the
"Java binary" it lists.) Then create `%USERPROFILE%\.azerpg\android-key.properties` in Notepad:

```
storeFile=azerpg-upload.jks
storePassword=<the password>
keyAlias=azerpg-upload
keyPassword=<the same password>
```

`storeFile` is relative to the properties file; for another location use an absolute path with
forward slashes (`\` is an escape in this format). The key password is the store password,
because PKCS12 keystores have one. To keep the files somewhere else, set the user environment
variable `AZERPG_ANDROID_KEY_PROPERTIES` to the properties file's full path; a build then fails if
that file is missing.

Never put the keystore or the properties file in a repository, a synced checkout or a shared
drive, and never paste the password into chat, an issue or a commit. The repository ignores
`*.jks`, `*.keystore` and `*key.properties`.

**Keeping the key.** Store a copy of `azerpg-upload.jks` and its password together in a password
manager (or an encrypted offline backup). If the upload key is lost or leaks, Play can register a
new one after a request from the Play Console account owner (Play Console → Test and release →
App integrity → App signing → Request upload key reset); the app keeps its identity and players
keep their data.

**What builds use it.** `tools/check.ps1 -Release` refuses to build without the file and signs the
bundle and the APK with it. Without the file, `flutter build`/`flutter run --release` on another
computer sign with the debug key and print a warning; those builds are for testing only.

**Build number.** Play refuses an upload whose version code is not higher than every earlier one.
`-Release` sets the version code to the UTC build time as `yyDDDHHmm` (year, day of year, hour,
minute; for example `263441530` is 15:30 UTC on 10 December 2026), so builds from `main` and
from `release/pilot` both rise. Two builds in the same minute get the same number; pass
`-BuildNumber` to choose one. The version name stays `0.1.0` from `pubspec.yaml`. The step's note
in the summary table shows the number.

**Play and direct installs.** Play installs are signed with Google's app signing key; APKs from
`check.ps1` with the upload key. Android refuses to install one over the other, and refuses a
lower version code over a higher one. A player uses one channel; pilots use the internal testing
track. Installs of the old `com.example.azerpg_client` builds are a different app: export all
campaigns there (**Resume campaign → Export all campaigns**), import them in the new app, then
uninstall the old one.

**Automatic backup.** Android backs up the campaign database to the player's Google account and
restores it when the app is installed again; the OpenRouter key is never backed up
(`client/android/app/src/main/res/xml/`). Backup is limited to 25 MB per app; a larger database is
not backed up, and the player's exports are the safety net.

**Play Console checklist (owner).** In this order, with a tick and date when done:

1. Create the app in Play Console: name AzeRPG, app (not game) or game as the owner chooses, free.
2. App content: privacy policy URL (the owner writes and publishes it), ads (none), app access
   (play needs the player's own OpenRouter key; offline features need nothing), content rating
   questionnaire, target audience, Data safety form. Facts for the form: the developer collects no
   data; campaign content and the OpenRouter key stay on the device; turns are sent over HTTPS to
   OpenRouter with the player's own key when the player plays; crash reports and turn events stay
   on the device; the campaign database is included in Android backup to the player's Google
   account; uninstalling deletes all app data.
3. Test and release → Internal testing → create a release. Accept Play App Signing (Google
   generates and keeps the app signing key). Upload `azerpg-android-<commit>.aab` from
   `C:\azerpg-build\artifacts` (never an `-offline-` bundle). Release notes: the commit.
4. Testers: create an email list, add the testers, copy the opt-in link and send it to them.
5. Record here: the date, the first build number, and the SHA-256 fingerprints of the upload
   and app signing certificates (App integrity → App signing; they are not secret).

**Upgrade check.** After the first internal release is installed on a device and has a campaign
with turns: build again (`-Release`, later build number), upload the new bundle to the same
track, update the app from Play on the device, and check the campaign and its turns are there.

#### 2. Device smoke
**File**: `docs/android-device-smoke.md`
**Changes**: replace lines 3-13 with:

````markdown
This is the device-level check for issues #89, #368 and #251. Run it on a physical Android
device with a release build of the app, `io.github.mthous72.azerpg`:

- **From the internal testing track** (how pilots install it, and what #251 checks): open the
  testers' opt-in link on the device's Google account and install AzeRPG from Google Play.
- **Directly:** install the APK that `tools/check.ps1 -Release` writes to
  `C:\azerpg-build\artifacts`, `azerpg-android-<commit>.apk`. Uninstall a Play install first:
  Android refuses an APK signed with another key.

```bash
adb install -r azerpg-android-<commit>.apk   # direct installs only
adb shell pm clear io.github.mthous72.azerpg
adb shell am start -n io.github.mthous72.azerpg/.MainActivity
```

The app is listed as **AzeRPG** with the book icon in the launcher and in Android's app list.
Record the device, its Android version and the build number (Settings → Apps → AzeRPG).
````

Keep steps 1-8 and the offline note. After the offline note, add:

````markdown
Then check that a restore brings back the campaigns but not the key (#251). Android 12 and later
use `res/xml/data_extraction_rules.xml`, Android 11 and older `res/xml/backup_rules.xml`; say
which the device used.

9. Check that backup is on: Settings → System → Backup (Google), for the device's account. Then
   back up now:

   ```bash
   adb shell bmgr enable true
   adb shell bmgr backupnow io.github.mthous72.azerpg
   ```

   It reports `Package io.github.mthous72.azerpg with result: Success`.
10. Uninstall the app (`adb uninstall io.github.mthous72.azerpg`), then install it again the same
    way as before. Android restores the backup during the install.
11. Open the app. **Resume campaign** lists the campaign with its turns. **OpenRouter settings**
    has no saved key, and the play screen says play needs OpenRouter.
12. Save the key again and play one turn. `adb logcat -d | grep InvalidKeyException` prints
    nothing.
````

Leave the closing paragraph as it is.

#### 3. Rollback
**File**: `docs/operations/release-and-rollback.md`. Do not touch lines 41-49.

- Line 55 ("**Android:** each release …"): replace with "**Android:** attach each release's APK
  and app bundle to its release on the Releases page, and do not delete or replace them after
  publishing. The internal testing track also lists each upload, but Play cannot go back to a
  lower version code: a rollback there uploads a new build of the previous release (see
  [Reinstall over the data](#reinstall-over-the-data)). `tools/check.ps1 -Release` also keeps each
  build in `C:\azerpg-build\artifacts`, but that folder is on one computer and is not a release
  record."
- Line 80 (step 3): replace with "**Android:** Android refuses a lower version code over a higher
  one, so the previous APK or bundle cannot be installed over the bad one as it is. Build the
  previous release's tag again, `pwsh tools/check.ps1 -Release -SkipQuality -Ref <tag>`, which
  gives it a new, higher build number and the same key. Upload the bundle to the internal testing
  track and have pilots update from Play; for a direct install, install the new APK over the bad
  one. A Play install and a direct install are signed with different keys and cannot replace
  each other (see [Android release](android-release.md))."
- Line 87 (Android uninstall): append "When it is installed again, Android may restore the
  bad build's database from the player's Google backup (#251). If the previous build then says
  the saved data comes from a newer version, clear the app's storage (Settings → Apps → AzeRPG →
  Storage → Clear storage) before importing."

#### 4. README download
**File**: `README.md`, line 13. Replace with: "Android builds are signed with AzeRPG's release key.
Pilots install the app from the Google Play internal testing track. APKs for direct installs are
published on the [Releases page](https://github.com/mthous72/AzeRPG/releases); a direct install
and a Play install cannot update each other. Builds from before #251 (`com.example.azerpg_client`)
are a separate app: export your campaigns there and import them into the new one."

#### 5. Platform support
**File**: `docs/platform-support.md`

- Line 7: row becomes
  `| Android (arm64, armv7, x86_64) | Supported | \`tools/check.ps1 -Release\` builds the release app bundle (Google Play) and APK, signed with the release key |`
- "## Android project" (lines 565-583): replace the first paragraph's list and the paragraph
  naming `com.example.azerpg_client` with:

```markdown
The repository keeps the Android project in `client/android/` (#368), so its settings last
between builds. These differ from what `flutter create` generates:

- The application ID and namespace, `io.github.mthous72.azerpg`, with `MainActivity.kt` in that
  package (#251). The ID cannot change once the app is on Google Play.
- Release signing with a key kept outside the repository (#251); see
  [Android release](operations/android-release.md). Without the key file a release build is
  signed with the debug key; `tools/check.ps1 -Release` refuses to build then.
- Automatic backup of the campaign database only (#251): `res/xml/backup_rules.xml` (Android 11
  and older) and `res/xml/data_extraction_rules.xml` (Android 12 and later) leave out
  flutter_secure_storage's files, so a restored app asks for the OpenRouter key again.
- A placeholder AzeRPG launcher icon, adaptive on Android 8 and later, built by
  `tools/art/build_launcher_icons.py` (#251).
- The `INTERNET` permission (#368). Flutter adds it to debug and profile builds only, and a
  release build needs it to reach OpenRouter.
- The app's name, "AzeRPG".

`local.properties`, the Gradle wrapper and key files are not committed (see
`client/android/.gitignore`). Flutter writes the first two when they are missing.
```

- In the results table, keep the first two rows, replace the row "Direct-mode turn on a
  physical device" with these, and add the first one's result from Phase 7:

```markdown
| Release bundle and APK from the #251 change, with a throwaway key: signer, package `io.github.mthous72.azerpg`, version code, backup attributes (`apksigner`, `keytool`, `aapt2`) | <fill in from Phase 7> |
| Installed from the internal testing track on a physical device: `docs/android-device-smoke.md` steps 1-12, with a direct-mode turn and the restore | Not run yet |
| A second upload with a higher build number installs over it and keeps its campaigns | Not run yet |
```

### Success Criteria:

#### Automated Verification:
- [x] `git grep --untracked -n -F "com.example.azerpg_client" -- docs README.md` prints only the
      sentence in `docs/operations/android-release.md` and the one in `README.md` that name the old
      builds (no `adb` command). The Windows folder `com.example\azerpg_client` in
      `docs/platform-support.md:619,671` is #369 and stays
- [x] `git grep --untracked -n -i -e "debug key" -e "debug-signed" -- README.md docs` prints
      only the sentences about builds without the key file
- [x] `git diff -U0 docs/operations/release-and-rollback.md` shows no hunk in lines 41-49
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] The owner reads `docs/operations/android-release.md` and can follow it without asking.

---

## Phase 7: Build from the working tree with a throwaway key, and inspect

### Overview
`tools/check.ps1 -Release` builds committed work only, so the change is checked with direct
builds in the worktree's `client/`, signed with a throwaway key made in a temporary folder. Nothing
is written under `C:\azerpg-build` or `%USERPROFILE%\.azerpg`.

### Steps:

```powershell
# 0. Never read the owner's key. Note whether it exists; do not open it.
$ownerKey = Test-Path "$HOME\.azerpg\android-key.properties"

# 1. Throwaway key, outside the repository. Its passwords are not secret.
$tmp = Join-Path ([IO.Path]::GetTempPath()) "azerpg-throwaway-key-$(Get-Random)"
New-Item -ItemType Directory $tmp | Out-Null
keytool -genkeypair -keystore "$tmp\throwaway.jks" -storetype PKCS12 -alias throwaway -keyalg RSA -keysize 2048 -validity 2 -dname "CN=AzeRPG throwaway test key" -storepass throwaway-only -keypass throwaway-only -noprompt
Set-Content "$tmp\android-key.properties" "storeFile=throwaway.jks`nstorePassword=throwaway-only`nkeyAlias=throwaway`nkeyPassword=throwaway-only"

# 2. Signed with the throwaway key.
cd client
$env:AZERPG_ANDROID_KEY_PROPERTIES = "$tmp\android-key.properties"
flutter build appbundle --release --dart-define=AZERPG_PROVIDER_MODE=direct --build-number=263449999
flutter build apk --release --dart-define=AZERPG_PROVIDER_MODE=direct --build-number=263449999
$tools = (Get-ChildItem "$env:LOCALAPPDATA\Android\sdk\build-tools" | Sort-Object Name | Select-Object -Last 1).FullName
$apk = 'build\app\outputs\flutter-apk\app-release.apk'
& "$tools\apksigner.bat" verify --print-certs $apk | Select-String 'certificate DN'
keytool -printcert -jarfile build\app\outputs\bundle\release\app-release.aab | Select-String 'Owner:'
& "$tools\aapt2.exe" dump badging $apk | Select-String '^package:|application-label:'
& "$tools\aapt2.exe" dump xmltree $apk --file AndroidManifest.xml | Select-String 'allowBackup|fullBackupContent|dataExtractionRules'

# 3. A named file that does not exist fails fast.
$env:AZERPG_ANDROID_KEY_PROPERTIES = "$tmp\missing.properties"
flutter build apk --release   # must fail, naming the missing file

# 4. No file at all: debug key with a warning. Only when the owner has no key at the default path.
Remove-Item Env:AZERPG_ANDROID_KEY_PROPERTIES
if (-not $ownerKey) {
    flutter build apk --release --dart-define=AZERPG_PROVIDER_MODE=direct
    & "$tools\apksigner.bat" verify --print-certs $apk | Select-String 'certificate DN'
}

# 5. Clean up.
Remove-Item $tmp -Recurse -Force
Remove-Item build -Recurse -Force    # client/build breaks dart format in this deep path
cd ..
```

If the owner already has a key at the default path, skip step 4 and say so; do not move, open
or rename their file.

If a build fails because of the space or the length of the worktree path, copy `client/` to a new
folder without spaces under the scratch directory, build there, and say so. Do not use
`C:\azerpg-build`.

### Success Criteria:

#### Automated Verification:
- [x] Both builds in step 2 succeed
- [x] `apksigner` prints `Signer #1 certificate DN: CN=AzeRPG throwaway test key`
- [x] `keytool -printcert -jarfile` on the bundle prints `Owner: CN=AzeRPG throwaway test key`
- [x] `aapt2 dump badging` shows `package: name='io.github.mthous72.azerpg' versionCode='263449999' versionName='0.1.0'`
      and `application-label:'AzeRPG'`
- [x] `aapt2 dump xmltree` shows `allowBackup` true, `fullBackupContent` and
      `dataExtractionRules` (resource references)
- [x] Step 3 fails with "AZERPG_ANDROID_KEY_PROPERTIES names … which does not exist"
- [x] Step 4 (when run) prints the Gradle warning and `CN=Android Debug`
- [x] The temporary folder is gone, and `git status --porcelain --untracked-files=all --ignored`
      lists no `*.jks`, `*.keystore` or `*key.properties` anywhere
- [x] `client/build/` is deleted; `pwsh tools/check.ps1` then passes
- [x] `git status --porcelain --untracked-files=all` lists only: modified `.gitignore`,
      `README.md`, `client/android/app/build.gradle.kts`,
      `client/android/app/src/main/AndroidManifest.xml`, the five `mipmap-*/ic_launcher.png`,
      `docs/android-device-smoke.md`, `docs/art/README.md`,
      `docs/operations/release-and-rollback.md`, `docs/platform-support.md`, `tools/check.ps1`;
      deleted `client/android/app/src/main/kotlin/com/example/azerpg_client/MainActivity.kt`;
      untracked `client/android/app/src/main/kotlin/io/github/mthous72/azerpg/MainActivity.kt`,
      the five `mipmap-*/ic_launcher_foreground.png`, `mipmap-anydpi-v26/ic_launcher.xml`,
      `values/colors.xml`, `res/xml/backup_rules.xml`, `res/xml/data_extraction_rules.xml`,
      `client/test/android_release_config_test.dart`, `docs/art/icon/play-store-icon-512.png`,
      `docs/operations/android-release.md`, `tools/art/build_launcher_icons.py`, and the two
      `thoughts/shared/` documents for #251
- [x] `git -C C:\azerpg-build status --short` is the same as before the phase
- [x] The first new row of the results table in `docs/platform-support.md` records what this
      phase showed (do not write "Pass" for anything that did not run)

#### Manual Verification (the owner, in order):
- [ ] Make the upload key and properties file with the commands in
      `docs/operations/android-release.md`, and store the backup copy.
- [ ] Commit, then `pwsh tools/check.ps1 -Release`. It passes and writes
      `azerpg-android-<commit>.aab` and `.apk` with the same build number. `apksigner verify
      --print-certs` on the APK shows `CN=AzeRPG upload key`.
- [ ] Do the Play Console checklist: create the app, app content (privacy policy, Data safety,
      content rating, target audience), accept Play App Signing, upload the bundle to internal
      testing, add testers.
- [ ] Install from the internal testing track on a physical device and run
      `docs/android-device-smoke.md` steps 1-12: launcher shows "AzeRPG" with the book icon,
      **Test connection** succeeds, a direct-mode turn completes, the restore brings back the
      campaign and asks for the key.
- [ ] Upgrade check: a second `-Release` build (higher build number) uploaded to the same track
      installs over the first from Play and keeps its campaigns.
- [ ] Record device, Android version, dates, build numbers and results in the
      `docs/platform-support.md` table and the checklist in `docs/operations/android-release.md`.
- [ ] Cherry-pick onto `release/pilot`: `git switch -c pilot/issue-251 origin/release/pilot`,
      `git cherry-pick -x <commit(s)>`. It applies without conflicts
      (`release-and-rollback.md` hunks apply with an offset of about 10 lines). Run
      `pwsh tools/check.ps1` there and open a pull request against `release/pilot`. Pilot builds
      then use `-Ref origin/release/pilot`.

---

## Testing Strategy

### Unit Tests:
- `client/test/android_release_config_test.dart`: application ID and namespace; `MainActivity`
  package and folder; manifest backup attributes; each rules file (and each section of the
  Android 12+ file) includes exactly the three database paths and excludes both secure-storage
  files; adaptive icon XML and all ten PNGs present.
- `client/test/android_manifest_test.dart` (#368) is unchanged and still passes.

### Integration Tests:
- None added. No automated step builds Android in the gate; Phase 7 builds and inspects the bundle
  and APK by hand.

### Manual Testing Steps:
1. Owner makes the key, commits, runs `pwsh tools/check.ps1 -Release`.
2. Owner completes the Play Console checklist and uploads the bundle to internal testing.
3. Install from the track; run the smoke procedure, steps 1-12.
4. Upload a second build; update from Play; campaigns remain.
5. Record results; cherry-pick onto `release/pilot`.

## Performance Considerations

`-Release` builds Android twice (bundle and APK); the second reuses Gradle's outputs and adds about
a minute. The icon PNGs add a few hundred KB to the repository. Backup is limited to 25 MB per
app by Android; the database is expected to stay well under it.

## Migration Notes

- `io.github.mthous72.azerpg` is a new app to Android. Existing `com.example.azerpg_client`
  installs stay as they are, beside it; players move campaigns by export and import (README).
- Version codes jump from 1 to nine-digit build times; every later build is higher, so installs
  update normally. An APK built before this change cannot be installed over a later one, and does
  not need to be: it is a different app.
- The release worktree `C:\azerpg-build` needs no cleanup; `git checkout --force` brings the
  moved `MainActivity.kt` and new resources. Gradle may keep the old Kotlin output in its build
  folder; a first build after this change rebuilds it.
- Builds of refs from before this change ignore the key file and sign with the debug key, as
  before.
- No schema or bundle-format change, so the commit can go to `release/pilot` (schema 5, bundle
  format 4).

## Decisions Made Autonomously

1. **Where the signing properties file lives (research Q1).** Question: environment variable,
   per-user path, or `client/android/key.properties`? Choice: both of the first two —
   `AZERPG_ANDROID_KEY_PROPERTIES` when set, else `%USERPROFILE%\.azerpg\android-key.properties`;
   the keystore sits beside it and `storeFile` may be relative. Rationale: a file inside a
   checkout is absent from the `C:\azerpg-build` worktree; a fixed per-user default needs no setup
   in any shell, and the variable lets the owner keep the files elsewhere. Revisit: if the owner
   wants the files on removable or encrypted storage, set the variable; no code change.
2. **Behaviour when the key file is missing (research Q2).** Question: fail, or fall back to
   debug signing? Choice: Gradle falls back to the debug key with a warning when no file is
   configured, and fails when the variable names a missing file; `check.ps1 -Release` checks for
   the file before any build and sets the variable explicitly, so it can never produce a
   debug-signed artifact. Rationale: keeps `flutter run --release`, other computers and the
   disabled workflow working while making the release path strict. Revisit: if a debug-signed
   release build ever reaches testers, make Gradle fail on any missing key.
3. **Play App Signing (research Q3).** Question: is the local key the upload key? Choice: yes;
   accept Play App Signing (Google keeps the app signing key). Docs say Play installs and direct
   APK installs cannot replace each other. Rationale: Play requires it for new apps publishing
   bundles, and an upload key can be reset if lost. Revisit: if direct APKs must install over Play
   installs, publish the Play-signed universal APK from App bundle explorer on GitHub Releases
   instead of the `check.ps1` APK.
4. **Keystore custody (research Q4).** Question: who holds the key and where is the backup?
   Choice: the owner, on the build computer under `%USERPROFILE%\.azerpg\`, with a copy of the file
   and password in a password manager or encrypted offline backup; never a repository, synced
   checkout or shared drive. Docs give the upload-key reset path. Rationale: the owner is the only
   release builder; the upload key is recoverable through Play, so loss is an inconvenience, not
   the end of updates. Revisit: if a second person builds releases, decide how they get the key.
5. **Build number source (research Q5).** Question: parameter, counter, commit count, date, or
   pubspec bump? Choice: `-BuildNumber`, defaulting to the UTC build time `yyDDDHHmm`;
   `--build-name` stays `0.1.0`; `pubspec.yaml` stays `0.1.0+1`. Rationale: rises across `main`
   and `release/pilot` alike and when an old tag is rebuilt for a rollback (which Play needs),
   needs no committed counter, and fits Play's 2,100,000,000 limit until 2099; commit counts
   collide between branches and fall on rollback rebuilds. Revisit: if two uploads in one minute
   or reproducible version codes matter, pass `-BuildNumber` or switch to a stored counter.
6. **App bundle in the gate (research Q6).** Question: build both every time, naming, offline?
   Choice: every `-Release` builds both, as `azerpg-android-<tag>.aab` and `.apk`, as two steps
   with the same build number; offline mode builds both too, and the docs say never to upload an
   `-offline-` bundle. Rationale: one code path; the APK keeps direct installs and rollback.
   Revisit: if build time matters, add a switch to skip one.
7. **Backup rule shape (research Q7).** Question: include- or exclude-list; side files;
   device transfer; `disableIfNoEncryptionCapabilities`; quota? Choice: include-list of
   `app_flutter/azerpg.sqlite3`, `-wal` and `-journal` (not `-shm`, which SQLite rebuilds; not the
   `.corrupt-*` copies), plus explicit excludes of the secure-storage files; the same rules for
   `cloud-backup` and `device-transfer`; `disableIfNoEncryptionCapabilities` left unset; the
   25 MB quota documented, not handled. Rationale: the database is the only file the app writes;
   an include-list keeps damaged copies from eating the quota; device transfer has the same
   Keystore problem as cloud backup. Revisit: if the app adds files worth keeping, add includes;
   if campaign content should only back up end-to-end encrypted, set
   `disableIfNoEncryptionCapabilities="true"`; if lint rejects the excludes, drop them (Phase 3
   contingency).
8. **Both secure-storage files (research Q8).** Question: exclude only `FlutterSecureStorage.xml`
   or both? Choice: both `FlutterSecureStorage.xml` and `FlutterSecureKeyStorage.xml`, in every
   rules section, enforced by the test. Rationale: the wrapped AES key without the Keystore key is
   as unusable as the values; the owner's intent is "without the key". Revisit: if
   flutter_secure_storage is upgraded (10.x changes storage), check its file names and update the
   rules and test.
9. **Restore step (research Q9).** Question: how to exercise the restore? Choice: `adb shell bmgr
   enable true` and `bmgr backupnow <id>` with the device's Google backup on, then uninstall and
   reinstall the same way the app was installed, then check campaigns are back, the key is not,
   play says it needs OpenRouter, and logcat has no `InvalidKeyException`. Rationale: works on any
   test device in minutes and goes through the real Google transport; a new-device restore is
   slower and adds nothing the rules do not already cover. Revisit: if `backupnow` is unreliable
   on the test device, use a factory-reset or second device restore from the Google account.
10. **Launcher icon (research Q10; owner has supplied no icon).** Question: which art, which
    tooling, Play icon, desktop? Choice: a placeholder made from the AzeRPG-owned closed oxblood
    book on the theme's parchment colour, by a new Pillow script `tools/art/build_launcher_icons.py`
    that writes the legacy mipmaps, adaptive foregrounds and the 512x512 Play icon and takes
    `--source` for real art later; adaptive XML and colour committed by hand; no
    `flutter_launcher_icons` dependency; Windows/Linux icons left to #369. Rationale: does not
    block the release; uses art with recorded rights; follows the repository's existing Pillow art
    tooling; keeps `pubspec.lock` unchanged for a clean cherry-pick. Revisit: when M7 art (#363)
    delivers an icon, rerun the script with `--source`; if the owner prefers the standard package,
    replace the script with `flutter_launcher_icons`.
11. **Kotlin package (research Q11).** Question: move `MainActivity.kt` and change `namespace`,
    or `applicationId` only? Choice: change all three to `io.github.mthous72.azerpg`. Rationale:
    one name everywhere; nothing in the app refers to the R or BuildConfig package, and doing it
    now costs nothing. Revisit: none expected.
12. **Play Console setup (research Q12).** Question: who does it and where is it recorded?
    Choice: the owner, following the checklist in `docs/operations/android-release.md`, which
    lists the facts for the Data safety form and records dates, build numbers and certificate
    fingerprints. The plan writes no privacy policy and answers no questionnaire. Rationale: these
    are legal statements and account actions only the owner can make. Revisit: if the owner wants
    a draft privacy policy in the repository, add it in a separate issue.
13. **Distribution after this (research Q13).** Question: keep GitHub APKs; what about old
    installs? Choice: GitHub Releases keep the APK (now upload-key signed) and also attach the
    bundle as a record; pilots use the internal track; README and the release guide tell players
    with `com.example.azerpg_client` to export, import into the new app, then uninstall the old
    one. Rationale: the APK stays useful for direct installs and the rollback record; the old
    app cannot upgrade to a new ID. Revisit: if GitHub APKs confuse pilots, stop attaching them
    during the pilot.
14. **Docs scope (research Q14).** Question: which docs change, and the workflow file? Choice:
    new `docs/operations/android-release.md`; edit `docs/android-device-smoke.md`,
    `release-and-rollback.md` (lines 55, 80, 87), `README.md` (13, 103), `docs/platform-support.md`
    (row 7 including the ABI wording deferred by #368, and the Android project section and table),
    `docs/art/README.md`; leave `docs/roadmap.md` and `.github/workflows/build-apk.yml`. Rationale:
    every page that names the old ID or debug signing is corrected; the roadmap item closes with
    the issue; the workflow still builds thanks to the debug fallback. Revisit: update the roadmap
    when #251 closes.
15. **Cherry-pick shape (research Q15).** Question: avoid conflicting lines or plan a separate
    pilot docs PR? Choice: avoid them — no edits to `release-and-rollback.md:41-49`,
    `docs/roadmap.md`, `client/lib/` or `pubspec.*`; one pull request to `main`, then
    `git cherry-pick -x` onto a branch from `release/pilot`. Rationale: every other touched file is
    identical on both branches, so the pick is clean; no schema or format change. Revisit: if `main`
    changes one of these files before the pick, resolve that hunk by hand.
16. **Device evidence (research Q16).** Question: who runs the device checks and where are
    results recorded? Choice: the owner, on their physical device, after committing and uploading;
    results go in the `docs/platform-support.md` table (implementer fills the throwaway-key row and
    writes "Not run yet" for the device rows) and the release guide's checklist. Rationale: the
    implementer has no device or Play access; the table is the page's existing pattern. Revisit: if
    results belong only in the pull request or issue, drop the table rows.
17. **Key check placement in `check.ps1`.** Question: check the key just before the Android build,
    or earlier? Choice: a separate "Android release key" step right after "Prepare build worktree",
    before the Windows build; it fails `-Release` when the file is missing, for every ref and both
    provider modes. Rationale: fails in seconds instead of after a long Windows build. Revisit: if
    desktop-only release builds are needed on a computer without the key, add a switch that skips
    Android.
18. **Root `.gitignore` key patterns.** Question: rely on `client/android/.gitignore` alone?
    Choice: also ignore `*.jks`, `*.keystore` and `*key.properties` at the root. Rationale: a key
    copied anywhere in a checkout by mistake stays out of git; the file is identical on both
    branches. Revisit: if a tracked file ever needs one of those names, add a `!` exception.
19. **Rollback with rising version codes and auto restore.** Question: how do the rollback steps
    work now that Android refuses lower version codes and restores backups on reinstall? Choice:
    "Reinstall over the data" rebuilds the previous tag (new, higher build number) and uploads or
    installs that; "Restore from an export" warns that reinstalling may restore the bad build's
    database and says to clear storage before importing. Rationale: both behaviours are new with
    this change and would otherwise break the documented steps. Revisit: when the rollback
    rehearsal (release-and-rollback.md "Rehearsal") runs on a device, correct the steps from what
    happens.
20. **Tests that read project files.** Question: add tests the issue does not ask for? Choice: one
    new file, `client/test/android_release_config_test.dart`, following the #368 manifest test.
    Rationale: the gate never builds Android, so a lost ID, rule or icon would otherwise go
    unnoticed until a device test. Revisit: delete it if tests that read project files are
    unwanted.
21. **Verifying uncommitted signing work.** Question: how to prove the signing config without a
    real key, a commit, or `C:\azerpg-build`? Choice: a throwaway PKCS12 key in a temp folder
    (fake passwords, deleted afterwards), direct `flutter build appbundle/apk` in the worktree,
    inspected with `apksigner`, `keytool -printcert -jarfile` and `aapt2`, plus the missing-file and
    no-file cases; the owner's default key path is never read. Rationale: proves all three Gradle
    paths without touching any real secret. Revisit: none.
22. **Monochrome (themed) icon and store graphics.** Question: add a monochrome layer, screenshots
    or a feature graphic? Choice: no. Rationale: placeholder art; internal testing does not need a
    full store listing; real art comes in M7. Revisit: add `<monochrome>` with the real icon.
23. **Phasing.** Question: the command asks for approval of the phase structure. Choice: seven
    phases — application ID; signing; backup; icon; build script; docs; throwaway-key build and
    inspection plus the owner's manual steps. Rationale: each ends with a gate run, the slow Android
    builds happen once after everything is in place, and the owner's work is in one ordered list.
    Revisit: phases 2-4 are independent and can be reordered.

## References

- Issue: mthous72/AzeRPG#251 (owner decisions in its 2026-12-10 comment); depends on #368;
  #252 (pilot) installs from the track; #369, #362, #363 related and out of scope
- Research: `thoughts/shared/research/2026-12-10-issue-251-android-release-signing-research.md`
- Prior plan: `thoughts/shared/plans/2026-12-10-issue-368-android-internet-permission-plan.md`
- Gradle: `client/android/app/build.gradle.kts:8,18-19,28-38`
- Manifest: `client/android/app/src/main/AndroidManifest.xml:5-8`
- Build script: `tools/check.ps1:18,42-56,152-189,233-238`
- Database location: `client/lib/services/local_database_io.dart:121-133`
- Secure storage: `client/lib/services/secure_key_store.dart:11-16`;
  `flutter_secure_storage-9.2.4/README.md:81-85`
- Art tooling pattern: `tools/art/build_storybook_assets.py`; source
  `docs/art/source/closed-oxblood-source.png`; theme colour
  `client/lib/theme/storybook_theme.dart:108`
- Docs: `README.md:13,103`; `docs/android-device-smoke.md`;
  `docs/operations/release-and-rollback.md:55,80,87`; `docs/platform-support.md:7,565-583`
