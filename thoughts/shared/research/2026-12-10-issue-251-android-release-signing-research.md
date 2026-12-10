---
date: 2026-12-10T11:38:53-05:00
researcher: mhouston-motzengineering
git_commit: 95ea32c66e4aa4296363d985d495cc3003f221e5
branch: feat/issue-251-android-release-signing
repository: AzeRPG
topic: "ISSUE-251: Android application ID, signing and internal testing track"
tags: [research, codebase, android, application-id, signing, app-bundle, build-number, launcher-icon, auto-backup, flutter-secure-storage, check-ps1, release-pilot]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: ISSUE-251 — Android application ID, signing and internal testing track

**Date**: 2026-12-10T11:38:53-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 95ea32c (origin/main after PR #376)
**Branch**: feat/issue-251-android-release-signing
**Repository**: AzeRPG (mthous72/AzeRPG)

Paths are relative to the repository root unless they start with a drive letter. Every
repository line number is at commit 95ea32c, which is on `origin/main`, so
`https://github.com/mthous72/AzeRPG/blob/95ea32c66e4aa4296363d985d495cc3003f221e5/<path>#L<line>`
is a permalink for any of them. Pub-cache paths are under
`%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\`.

## Research Question

GitHub issue #251 (M5 — Android Beta): choose a real application ID, set up release signing
with the key kept outside the repository, build an Android App Bundle, raise the build number
per upload, add an AzeRPG launcher icon, decide Android automatic backup, update the docs, and
publish to a Play internal testing track. Owner decisions (issue comment, 2026-12-10):

- Application ID `io.github.mthous72.azerpg`; Windows and Linux use the same organization (#369).
- Automatic backup **on**, without the key: the campaign database is backed up; the
  flutter_secure_storage files are excluded, via `android:dataExtractionRules` (Android 12+) and
  `android:fullBackupContent` (older). The smoke procedure gains a restore that asks for the key.

This document maps what exists today so that change can be planned.

## Summary

- **The Android project is committed (#368) and still generated-default for identity.**
  `namespace` and `applicationId` are `com.example.azerpg_client`
  (`client/android/app/build.gradle.kts:8,19`); the release build type signs with
  `signingConfigs.getByName("debug")` (`:32-38`); the Kotlin package and folder are
  `com/example/azerpg_client` (`MainActivity.kt:1`). There is no `signingConfigs` block and no
  properties-file loading.
- **Key files are already ignored** under `client/android/` by `client/android/.gitignore:12-14`
  (`key.properties`, `**/*.keystore`, `**/*.jks`). The root `.gitignore` has no keystore entries.
- **`tools/check.ps1 -Release` builds an APK only** (`check.ps1:233-238`, the issue's "line 232"
  has moved by two lines). It passes no `--build-number`; `client/pubspec.yaml:4` is
  `version: 0.1.0+1`. The Windows installer step already reads the `x.y.z` part of that line
  (`check.ps1:216`).
- **The campaign database on Android is `/data/data/<appId>/app_flutter/azerpg.sqlite3`.**
  `local_database_io.dart:131-133` uses `getApplicationDocumentsDirectory()`; at
  path_provider_android 2.2.15 that is the engine's `PathUtils.getDataDirectory`, i.e.
  `context.getDir("flutter", MODE_PRIVATE)` → `app_flutter/`. In backup-rule terms that is
  `domain="root" path="app_flutter/"`, not `domain="database"`. It is the only file the app
  writes itself.
- **flutter_secure_storage 9.2.4 (locked) uses two shared-preferences files on Android:**
  `FlutterSecureStorage.xml` (the encrypted values) and `FlutterSecureKeyStorage.xml` (the
  RSA-wrapped AES key). The RSA key lives in the Android Keystore under
  `<packageName>.FlutterSecureStoragePluginKey`, which is never backed up. The app uses the
  default `AndroidOptions` (no `encryptedSharedPreferences`, `resetOnError` false). Its README
  warns that auto backup causes `InvalidKeyException: Failed to unwrap key` and says to exclude
  the `FlutterSecureStorage` prefs.
- **The manifest has no backup attributes today**, so default auto backup (everything, including
  both prefs files) is what current installs do.
- **No launcher-icon tooling or AzeRPG icon art exists.** `flutter_launcher_icons` is not a
  dependency and is not in the pub cache; the five `mipmap-*/ic_launcher.png` are Flutter's
  default (192 px at xxxhdpi) and there is no adaptive icon (`mipmap-anydpi-v26`). Generated
  AzeRPG art exists in `docs/art/source/` and `client/assets/images/book/` (book covers, glyphs).
- **Cherry-pick to `release/pilot`:** `origin/release/pilot` is exactly 3a40234. Of the files
  this change is likely to touch, only `docs/operations/release-and-rollback.md` (+10 lines, the
  "The pilot branch" section) and `docs/roadmap.md` (one line in item 2) differ between the
  branch and `main`. Everything under `client/android/`, `tools/check.ps1`, `client/pubspec.*`,
  `README.md`, `docs/platform-support.md` and `docs/android-device-smoke.md` is identical.

## Detailed Findings

### 1. Where the application ID lives

| Location | Current value | Notes |
| --- | --- | --- |
| `client/android/app/build.gradle.kts:8` | `namespace = "com.example.azerpg_client"` | Sets the R/BuildConfig package and how `.MainActivity` resolves in the manifest |
| `client/android/app/build.gradle.kts:18-19` | `// TODO: Specify your own unique Application ID` / `applicationId = "com.example.azerpg_client"` | The Play identity |
| `client/android/app/src/main/kotlin/com/example/azerpg_client/MainActivity.kt:1` | `package com.example.azerpg_client` | Folder path matches the package; class is `MainActivity : FlutterActivity()` |
| `client/android/app/src/main/AndroidManifest.xml:10` | `android:name=".MainActivity"` | Relative to `namespace` |
| `docs/android-device-smoke.md:9-10` | `adb shell pm clear com.example.azerpg_client`, `adb shell am start -n com.example.azerpg_client/.MainActivity` | |

Nothing in `client/lib/` or `client/test/` names the package. `flutter_secure_storage` derives
its Keystore alias from `context.getPackageName()`
(`flutter_secure_storage-9.2.4/android/.../ciphers/RSACipher18Implementation.java:39-41`), so it
follows the application ID automatically.

Other settings in the same file: `compileSdk`, `ndkVersion`, `minSdk`, `targetSdk`,
`versionCode` and `versionName` all come from `flutter.*` (`build.gradle.kts:9-10,22-29`). The
#368 research recorded the merged release manifest at `minSdkVersion 24`, `targetSdkVersion 36`.
AGP is `9.3.1`, Kotlin `2.4.20` (`settings.gradle.kts:22-23`); `gradle.properties` sets
`android.newDsl=false` and `android.builtInKotlin=false`.

### 2. Signing today

`client/android/app/build.gradle.kts:32-38`:

```kotlin
buildTypes {
    release {
        // TODO: Add your own signing config for the release build.
        // Signing with the debug keys for now, so `flutter run --release` works.
        signingConfig = signingConfigs.getByName("debug")
    }
}
```

- No `signingConfigs { create("release") … }`, no `java.util.Properties` import, no reference to
  a properties file or environment variable.
- `client/android/.gitignore:10-14` already ignores `key.properties`, `**/*.keystore` and
  `**/*.jks` (paths relative to `client/android/`). The root `.gitignore` (19 entries) has none of
  these.
- The local debug key in use is `%USERPROFILE%\.android\debug.keystore` (present on this
  machine). Per `docs/operations/release-and-rollback.md:80`, APKs from `check.ps1` on one
  computer share that computer's debug key; GitHub Actions APKs each had a new one.
- `.github/workflows/build-apk.yml:41-45` runs `flutter pub get` then `flutter build apk --release`
  with no key material. The workflow is disabled (README.md:114 "kept for reference and are not
  run"). A release build type that requires a key file would make that step fail if the workflow
  were ever re-enabled.
- No keystore, `key.properties`, or signing doc exists anywhere in the repository.

### 3. Release builds in `tools/check.ps1`

| Lines | What |
| --- | --- |
| `check.ps1:18` | Help text: "Android: flutter build apk --release." |
| `check.ps1:42-56` | Parameters: `-Release`, `-SkipQuality`, `-Ref` (default `HEAD`), `-BuildRoot` (default `C:\azerpg-build`), `-WslDistro`, `-RequireLinux`, `-ProviderMode` (`direct`/`offline`), `-InnoSetup`, `-RequireInstaller`, `-FromHook`. No build-number or signing parameter |
| `check.ps1:152-156` | `$sha`, `$short`, `$modeDefine = "--dart-define=AZERPG_PROVIDER_MODE=$ProviderMode"`, `$tag` (`<short>` or `offline-<short>`) |
| `check.ps1:163-189` | Prepare build worktree: `git checkout --force --detach` in `C:\azerpg-build` (or `git worktree add`), `flutter create --platforms=windows .` when missing, `flutter create --platforms=android .` only when `android\app\build.gradle.kts` is missing (refs before #368), `configure_windows_runner.ps1`, `flutter pub get` |
| `check.ps1:194-232` | Windows build, installer (reads `x.y.z` from `pubspec.yaml` at `:216` for `/DAppVersion`), Windows integration tests |
| `check.ps1:233-238` | `Invoke-Step 'Android release APK' { flutter build apk --release $modeDefine; Copy-Item 'build\app\outputs\flutter-apk\app-release.apk' "$artifacts\azerpg-android-$tag.apk" }` |
| `check.ps1:244-263` | Linux in WSL from `git archive … client` |

Order matters for signing: the Android step runs after the Windows build, installer and
integration tests, inside `C:\azerpg-build\client`, which is a separate worktree. A key
properties file placed under the main checkout's `client/android/` would not be in that worktree;
a path outside both (or an environment variable) would be seen by both.

**App bundle.** Flutter 3.50.2 has `flutter build appbundle`
(`flutter_tools/lib/src/commands/build_appbundle.dart:27-46`): default target platforms
`android-arm`, `android-arm64`, `android-x64`; output
`build/app/outputs/bundle/release/app-release.aab` (`flutter_tools/lib/src/android/gradle.dart:1337`).

**Build number.** `--build-number` is a common build option
(`flutter_tools/lib/src/runner/flutter_command.dart:629-631`); when given it overrides the
manifest's build number (`:1020`, `:1116`), which becomes `flutter.versionCode` and thus
`versionCode` (`build.gradle.kts:28`). `--build-name` likewise overrides `0.1.0`. Flutter writes
both into the ignored `android/local.properties` (`flutter.versionName`, `flutter.versionCode`;
see the #368 research).

### 4. `pubspec.yaml` version and dependencies

- `client/pubspec.yaml:4`: `version: 0.1.0+1` (versionName `0.1.0`, versionCode `1`).
- Dependencies (`:10-22`): `flutter_secure_storage ^9.2.2`, `http`, `file_picker`, `path`,
  `path_provider`, `sqflite`, `sqflite_common_ffi`, `material_ui`, `archive`, `crypto`. Dev:
  `flutter_test`, `flutter_lints`, `integration_test`, `path_provider_platform_interface`.
- Locked: `flutter_secure_storage 9.2.4`, `path_provider_android 2.2.15`, `sqflite 2.4.1`,
  `sqflite_android 2.4.0`, `file_picker 10.3.10`.
- `flutter_launcher_icons` is **not** a dependency and no version is in the pub cache.

### 5. Where the campaign database lives on Android

`client/lib/services/local_database_io.dart`:

- `:121` `_fileName = 'azerpg.sqlite3'`; `:124` side files `-wal`, `-shm`, `-journal`.
- `:130-133` on Android/iOS: `getApplicationDocumentsDirectory()` + `azerpg.sqlite3`. (Desktop
  uses app-support, `:135-141`.)
- `:192-199` a damaged file is renamed to `azerpg.sqlite3.corrupt-<stamp>[suffix]` in the same
  folder.

Resolution chain:

- `path_provider_android-2.2.15/android/src/main/java/io/flutter/plugins/pathprovider/PathProviderPlugin.java:57-58`:
  `getApplicationDocumentsPath()` returns `PathUtils.getDataDirectory(context)`.
- `C:\Users\<user>\flutter\engine\src\flutter\shell\platform\android\io\flutter\util\PathUtils.java:22-29`:
  `applicationContext.getDir("flutter", Context.MODE_PRIVATE)`, falling back to
  `<dataDir>/app_flutter`.

So the file is `/data/data/<applicationId>/app_flutter/azerpg.sqlite3` (plus side files). In
Android backup XML, `getDir()` folders sit under `domain="root"`; `domain="database"` is
`getDatabasePath()` (`databases/`), which this app does not use.

A grep of `client/lib` for `getApplication*Directory`, `getTemporaryDirectory`, `File(` and
`SharedPreferences` finds only `local_database_io.dart`; turn events, crash reports and settings
are rows in that database (the `settings` table, `:35`). `file_picker` copies picked files to the
cache directory, which auto backup never includes.

The root `.gitignore` ignores `*.db`, not `*.sqlite3`; the upgrade fixtures
(`fixtures/upgrade/client/*.sqlite3`) are tracked.

### 6. flutter_secure_storage on Android (locked 9.2.4)

App usage: `client/lib/services/secure_key_store.dart:11-16` constructs
`const FlutterSecureStorage()` with no options and stores one key, `openrouter_api_key`.

Plugin source (`flutter_secure_storage-9.2.4/android/src/main/java/com/it_nomads/fluttersecurestorage/`):

| File:line | What |
| --- | --- |
| `FlutterSecureStorage.java:30` | Value key prefix `VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIHNlY3VyZSBzdG9yYWdlCg` (`<prefix>_openrouter_api_key`) |
| `FlutterSecureStorage.java:32` | `SHARED_PREFERENCES_NAME = "FlutterSecureStorage"` → `shared_prefs/FlutterSecureStorage.xml` |
| `FlutterSecureStorage.java:139-147` | `sharedPreferencesName` / `preferencesKeyPrefix` options override both; the app passes neither |
| `FlutterSecureStorage.java:150-175` | Opens the plain prefs, initialises a cipher; uses `EncryptedSharedPreferences` only when `encryptedSharedPreferences` is `"true"` |
| `ciphers/StorageCipher18Implementation.java:19,28` | `SHARED_PREFERENCES_NAME = "FlutterSecureKeyStorage"` → `shared_prefs/FlutterSecureKeyStorage.xml`, holding the wrapped AES key |
| `ciphers/RSACipher18Implementation.java:39-41` | Keystore alias `<packageName>.FlutterSecureStoragePluginKey` (`AndroidKeyStore`) |
| `FlutterSecureStoragePlugin.java:126-190` | On an exception, `resetOnError` deletes all; otherwise the error is returned to Dart |

Dart defaults: `lib/options/android_options.dart:15-16` `encryptedSharedPreferences = false`,
`resetOnError = false`.

README (`flutter_secure_storage-9.2.4/README.md:81-85`): "By default Android backups data on
Google Drive. It can cause exception java.security.InvalidKeyException:Failed to unwrap key."
It says to disable auto backup or exclude the `FlutterSecureStorage` shared prefs.

How the app reacts to a read failure: `openrouter_connection_controller.dart:41-49` and
`conversation_page.dart:132-139` catch it and treat the key as not connected;
`openrouter_client.dart:352-358` throws `keyMissing` when the key is null or empty.

Newer versions are in the pub cache (`flutter_secure_storage-10.0.0`, `11.2.0`) but not locked.

### 7. Backup state today

`client/android/app/src/main/AndroidManifest.xml:5-8`: the `<application>` element has
`android:label="AzeRPG"`, `android:name="${applicationName}"`, `android:icon="@mipmap/ic_launcher"`
and nothing else. No `allowBackup`, `fullBackupContent`, `dataExtractionRules`, and no
`res/xml/` folder exists. With `allowBackup` defaulting to true, every current install backs up
the whole data directory (minus caches and `no_backup`), including both secure-storage prefs
files. `client/android/app/src/main/res/` contains only `drawable/`, `drawable-v21/`,
`mipmap-*/`, `values/`, `values-night/`.

No document in `docs/` mentions Android backup.

### 8. Launcher icon and art

- `client/android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`:
  Flutter's default (xxxhdpi is 192×192). No `ic_launcher_round`, no `mipmap-anydpi-v26`
  adaptive icon. Manifest `android:icon="@mipmap/ic_launcher"`.
- Launch screen: `drawable/launch_background.xml`, `drawable-v21/launch_background.xml` (template).
- AzeRPG art in the repository (all generated for AzeRPG on 2026-12-10 with OpenAI Image
  Generation; rights note in `docs/art/README.md:38-44`, referenced from `CREDITS.md:14-16`):
  - `docs/art/source/closed-oxblood-source.png` (1037×1517), `open-book-source.png`
    (1672×941), `desk-walnut-source.png`, `paper-grain-source.png` (1254×1254).
  - `docs/art/concepts/m7-*.png` (concept sheets, 941–1672 px).
  - `client/assets/images/book/{,2.0x/,3.0x/}cover-oxblood-closed.webp`, `cover-oxblood.webp`,
    `campaign-brown.webp`, `campaign-green.webp` (shipping sprites).
  - `docs/art/m8/glyphs/` place glyphs (72 px at 3.0x).
  None is square-cropped or sized as an icon; no icon-specific art or Play 512×512 hi-res icon exists.
- `docs/roadmap.md` and `docs/art/README.md` do not mention a launcher icon.

### 9. Docs that name `com.example.azerpg_client` or debug-signed APKs

| File:line | Text |
| --- | --- |
| `README.md:13` | "Until the app has its own release key, they are signed with a debug key: install them by sideloading, and expect to uninstall before a later release-signed build will install over them." |
| `docs/android-device-smoke.md:3-11` | Procedure is for the release APK `azerpg-android-<commit>.apk`; `adb install -r`, `pm clear com.example.azerpg_client`, `am start -n com.example.azerpg_client/.MainActivity` |
| `docs/android-device-smoke.md:15-33` | Steps 1-4 offline, 5-8 with networking (key, **Test connection**, a direct turn, force-stop/**Resume campaign**). No backup/restore step |
| `docs/operations/release-and-rollback.md:55` | Android rollback keeps each release's APK on the Releases page |
| `docs/operations/release-and-rollback.md:80` | Reinstall-over step: "The current debug-signed APKs may not be [same key] … Use Restore from an export until the app has its own release key." |
| `docs/operations/release-and-rollback.md:87` | "Android: uninstall the app. This deletes its campaigns and its stored OpenRouter key." |
| `docs/operations/release-and-rollback.md:47` | Pilot branch: "Release work for the pilot goes there too: the application ID and signing (#251), the Windows app identity (#369)" |
| `docs/operations/release-and-rollback.md:103` | Rollback not rehearsed on a device |
| `docs/platform-support.md:565-583` | "Android project": two differences from `flutter create`; "The application ID is still `com.example.azerpg_client` and release builds are signed with the debug key; both change in #251"; results table with "Direct-mode turn on a physical device … Not run yet" |
| `docs/platform-support.md:7` | Supported-targets row for Android ("`tools/check.ps1 -Release` builds the release APK") |
| `docs/roadmap.md:23-25,46` | M5 lists Android internal testing; order item 1 is #251 |
| `client/android/app/build.gradle.kts:18,34-35` | Template TODO comments |

### 10. Windows (and Linux) identity — #369, out of scope

- `docs/platform-support.md:618-620`: "Generated projects use Flutter's default organization, so
  the app-support folder is `%APPDATA%\com.example\azerpg_client` on Windows. Choosing a real
  `--org` later moves that folder, so existing desktop data would need migrating."
- `docs/platform-support.md:671`: validation row records the database in
  `%APPDATA%\com.example\azerpg_client`.
- `tools/windows_installer.iss:9-10`: comment that the app keeps data in
  `%APPDATA%\com.example\azerpg_client`; `:30` fixed Inno `AppId` GUID ("Never change AppId").
- `client/tool/configure_windows_runner.ps1:40-42` sets the window title, `FileDescription` and
  `ProductName` in the generated `Runner.rc` to "AzeRPG"; it does not touch `CompanyName`. The
  Windows runner is generated per build (`check.ps1:177`), so its organization comes from
  `flutter create`'s default `--org com.example`.
- Linux: `tools/build_linux.sh:35` runs `flutter create --platforms=linux .`, so the Linux
  application ID is also generated from the default organization.
- None of these depend on `client/android/`; changing the Android ID does not move desktop data.

### 11. Cherry-pick to `release/pilot`

- `origin/release/pilot` → `3a40234` (merge of #377/#368). `main` adds `925ab79`/`a50bc78`
  (pilot-branch docs, #252) and `00e4f52`/`95ea32c` (#345 location storage, schema 6).
- `git diff origin/release/pilot HEAD` over `client/android`, `tools/check.ps1`,
  `client/pubspec.yaml`, `client/pubspec.lock`, `.github`, `.gitignore`, `README.md`,
  `docs/android-device-smoke.md`, `docs/platform-support.md`: **no differences**.
- `docs/operations/release-and-rollback.md`: `main` has the 10-line "The pilot branch" section
  (lines 41-49) that the branch lacks. The debug-signed paragraph is line 80 on `main` and line 70
  on the branch; hunks there should apply with offset. An edit to line 47 (which names #251) has
  no counterpart on the branch and would conflict.
- `docs/roadmap.md`: line 47 (item 2) differs; line 46 (item 1, #251) is identical, but a hunk
  touching 46 will carry 47 as context.
- A new `pubspec.lock` entry (e.g. adding `flutter_launcher_icons` as a dev dependency) would
  apply cleanly today since the lock files are identical.

## Code References

- `client/android/app/build.gradle.kts:8,18-19` — namespace and applicationId
- `client/android/app/build.gradle.kts:28-29` — versionCode/versionName from `flutter.*`
- `client/android/app/build.gradle.kts:32-38` — release signed with the debug config
- `client/android/app/src/main/kotlin/com/example/azerpg_client/MainActivity.kt:1` — Kotlin package
- `client/android/app/src/main/AndroidManifest.xml:5-8` — `<application>` attributes (no backup attributes)
- `client/android/.gitignore:10-14` — keystore and `key.properties` ignored
- `client/android/settings.gradle.kts:22-23` — AGP 9.3.1, Kotlin 2.4.20
- `client/pubspec.yaml:4` — `version: 0.1.0+1`
- `tools/check.ps1:18` — help text names the APK only
- `tools/check.ps1:163-189` — build worktree preparation
- `tools/check.ps1:216` — installer reads `x.y.z` from pubspec
- `tools/check.ps1:233-238` — Android release APK step
- `client/lib/services/local_database_io.dart:121-142` — database file name and location
- `client/lib/services/secure_key_store.dart:11-16` — default `FlutterSecureStorage()`
- `client/lib/services/openrouter_connection_controller.dart:41-49` — key read failure → unconfigured
- `.github/workflows/build-apk.yml:41-45` — disabled release APK workflow, no key material
- `flutter_secure_storage-9.2.4/android/.../FlutterSecureStorage.java:30-32` — prefs name and key prefix
- `flutter_secure_storage-9.2.4/android/.../ciphers/StorageCipher18Implementation.java:19` — `FlutterSecureKeyStorage`
- `flutter_secure_storage-9.2.4/android/.../ciphers/RSACipher18Implementation.java:39-41` — Keystore alias
- `flutter_secure_storage-9.2.4/README.md:81-85` — backup warning
- `path_provider_android-2.2.15/android/.../PathProviderPlugin.java:57-58` — documents → `PathUtils.getDataDirectory`
- `flutter/engine/src/flutter/shell/platform/android/io/flutter/util/PathUtils.java:22-29` — `getDir("flutter")`
- `flutter/packages/flutter_tools/lib/src/commands/build_appbundle.dart:27-46` — appbundle command
- `flutter/packages/flutter_tools/lib/src/runner/flutter_command.dart:629-631,1020,1116` — `--build-number`

## Architecture Documentation

- **Release builds are made from a commit in a separate worktree** (`C:\azerpg-build`), never
  from the working tree. Anything the build needs that is not committed (SDK paths, keys) must be
  reachable from that worktree.
- **Platform identity is split.** Android's identity is committed in `client/android/` (since
  #368). Windows and Linux runners are generated per build from Flutter's default organization,
  and customised by script (`configure_windows_runner.ps1`).
- **Version comes from `pubspec.yaml`** for every platform; `check.ps1` reads only the `x.y.z`
  part, for the Windows installer.
- **Secrets on device**: only the OpenRouter key, in flutter_secure_storage. Everything else the
  app keeps is in one SQLite file.
- **Distribution so far** is APKs on GitHub Releases and sideloading (README.md:13); there is no
  Play Console configuration, store listing text or upload script in the repository.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-368-android-internet-permission-research.md` —
  what `flutter create` generates, the analysis-options migration, the gate's scope; Open
  Question 5 deferred ID/signing to #251.
- `thoughts/shared/plans/2026-12-10-issue-368-android-internet-permission-plan.md:58,95-97,497` —
  explicitly left the application ID, namespace, Kotlin package, signing, build number, launcher
  icon and app bundle to #251; "#251 builds on this folder".
- No thoughts document covers backup, Play Console or signing.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-368-android-internet-permission-research.md`
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md` (art/theme, not Android)

## Open Questions

1. **Where the signing properties file lives and what it is called.** The issue says "a file
   outside the repository". Options include an absolute path in an environment variable, a fixed
   per-user path (e.g. under `%USERPROFILE%`), or `client/android/key.properties` (ignored, but
   inside the checkout and absent from the `C:\azerpg-build` worktree). Which one?
2. **Behaviour when the key file is missing.** Fail the release build, or fall back to debug
   signing (so `flutter run --release`, other contributors and the disabled `build-apk.yml` still
   work)? If it falls back, should `check.ps1 -Release` refuse to produce a debug-signed artifact?
3. **Play App Signing.** Is the locally held key the *upload* key with Google holding the app
   signing key (Play's default for new apps)? That affects whether directly installed APKs (from
   `check.ps1`) and Play installs share a signature, i.e. whether an APK can install over a Play
   install for rollback.
4. **Keystore custody and backup.** Who holds the keystore and passwords, and where is a copy
   kept? Losing the upload key requires a Play reset; losing an app signing key (if not using Play
   App Signing) ends updates.
5. **Build number source.** `--build-number` from `check.ps1` (from what: a parameter, a counter,
   the commit count, a date?) or a manual bump in `pubspec.yaml` per release? Does `--build-name`
   change from `0.1.0`? The pilot branch and `main` would each need increasing codes if both ever
   upload to the same track.
6. **App bundle in the gate.** Should `check.ps1 -Release` build both the AAB and the APK every
   time, and should the AAB be named like the APK (`azerpg-android-<tag>.aab`)? Should the
   `offline` mode also produce an AAB?
7. **Backup rule shape.** Include-list (`domain="root" path="app_flutter/"` only) or exclude-list
   (everything except the two secure-storage prefs files)? An exclude-list also backs up
   `azerpg.sqlite3.corrupt-*` copies. Should `-wal`/`-shm`/`-journal` be included? Should the
   Android 12+ rules cover `device-transfer` as well as `cloud-backup`, and should
   `disableIfNoEncryptionCapabilities` be set? Auto backup has a 25 MB per-app quota; is that a
   concern for large campaigns?
8. **Both secure-storage files.** The owner decision names "flutter_secure_storage's shared
   preferences file"; the plugin uses two (`FlutterSecureStorage.xml`, `FlutterSecureKeyStorage.xml`).
   Confirm both are excluded.
9. **Restore step in the smoke procedure.** How is the restore exercised: `adb shell bmgr
   backupnow` / `bmgr restore` on a test device, or a real uninstall-and-reinstall from Play with a
   Google account? What does "asks for the key" look like (the play screen's OpenRouter prompt)?
10. **Icon source.** Which art becomes the launcher icon (e.g. a crop of the closed oxblood
    book), is a new piece commissioned/generated, and is `flutter_launcher_icons` added (as a dev
    dependency) or are the mipmaps and an adaptive icon committed by hand? Play also needs a
    512×512 store icon. Does the same icon apply to Windows/Linux (#369)?
11. **Kotlin package.** Move `MainActivity.kt` to `io/github/mthous72/azerpg/` and change
    `namespace` too, or change `applicationId` only?
12. **Play Console setup outside the repo.** Who creates the app, the internal testing track and
    the tester list, and where is that recorded? Play requires a privacy policy and Data safety
    form for any track; do these exist?
13. **Distribution channels after this.** Do GitHub Releases keep publishing APKs (now release
    signed)? README.md:13 tells sideloaders to expect an uninstall; existing `com.example` installs
    will sit beside the new app, not upgrade. Should docs tell testers to export campaigns from the
    old app and import them?
14. **Docs scope.** Besides the smoke procedure and rollback steps, are `README.md:13`,
    `docs/platform-support.md:575-583` and `:7`, and `docs/roadmap.md` updated here? Is
    `.github/workflows/build-apk.yml` edited or left as reference?
15. **Cherry-pick shape.** Keep edits away from `release-and-rollback.md:41-49` and the roadmap's
    item 2 so the commit applies cleanly to `release/pilot`, or plan a separate pilot PR for docs?
16. **Device evidence.** Who runs the internal-track install, the smoke procedure with a direct
    turn, the higher-build-number upgrade and the restore, on which device, and where are results
    recorded (`docs/platform-support.md` results table is the existing pattern)?
