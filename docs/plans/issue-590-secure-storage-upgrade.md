# Plan: upgrade flutter_secure_storage (9.2.4 to 11.x)

Status: plan only. Follows #590, which left the upgrade for a separate change.
Checked against the package CHANGELOG of 11.2.0 (pub.dev, 2026-09-16) and
`main` on 2026-12-17.

## Where we are

- `client/pubspec.yaml`: `flutter_secure_storage: ^9.2.2`; locked at 9.2.4
  (Windows 3.1.2, Linux 1.2.3, macOS 3.1.3, platform interface 1.1.2).
- Latest stable is 11.2.0 (platform interface ^2.1.0, Windows 4.x, Darwin
  merged into `flutter_secure_storage_darwin`). It needs Dart >=3.8, which the
  `>=3.13.0` floor from #590 already satisfies.
- Two call sites, both `const FlutterSecureStorage()` with default options:
  `FlutterSecureKeyStore` in `lib/services/secure_key_store.dart` (provider
  keys at `openrouter_api_key`, `provider_api_key_<id>`, `provider_setup_<id>`)
  and `lib/services/local_cache.dart`. No `AndroidOptions` are set anywhere.
- `LegacyDataMigrator.keysFileName` (`flutter_secure_storage.dat`) moves the
  Windows key file with the database. That file name must stay valid.
- The repo holds only `client/android`; the Windows build is generated.
  Android and Windows are the shipped targets.

## What changes between 9 and 11, and what it means here

**Android (the real risk).** 9.x with default options writes with the old
ciphers: `RSA_ECB_PKCS1Padding` for the key and `AES_CBC_PKCS7Padding` for
storage.

- 10.x makes OAEP + `AES_GCM_NoPadding` the default and migrates old data on
  first access (`migrateOnAlgorithmChange` defaults to true). 10.1 adds
  `migrateWithBackup` so a crash mid-migration does not lose data. 10.x also
  sets `resetOnError` to true: an unrecoverable keystore error wipes storage.
- 11.0 removes the old ciphers and the migration code. Its changelog says to
  upgrade to v10 first. **A direct 9 to 11 jump loses every saved key.**
- 11.0 also raises `minSdk` to 24 and `compileSdk` to 37 (11.1 goes back to
  `flutter.compileSdkVersion`, 36). Check `android/app/build.gradle.kts`,
  which reads both from Flutter, against the Flutter version we build with.
- 11.1 adds `checkUpgradeStatus()`, which reports data lost on a direct major
  upgrade. Use it as a guard, not as the plan.

**Windows.** Storage is still the DPAPI-protected `flutter_secure_storage.dat`
file (the change from the credential store to a file was in 9.0, not later).
10.1 and 11.0 move to Windows package 4.x for `win32` 6 compatibility, and
10.3 adds mutex fixes for `deleteAll` and `containsKey` that need Dart >=3.10.
No format or file-name change is listed. This must still be tested, because a
silent change here is the #389 failure again.

**Linux / macOS / iOS.** Not shipped here. 11.0 fails closed on orphaned Linux
keyring data. iOS and macOS moved to `flutter_secure_storage_darwin`
(iOS 12, macOS 10.14 minimums). Note them in the PR; no work unless a build
appears.

## Approach: two releases, never a direct 9 to 11 jump

1. **Step A, v10.3.1.** Bump to `^10.3.1`. This is the migrating release.
   - Set `AndroidOptions(migrateOnAlgorithmChange: true, migrateWithBackup: true)`
     explicitly on both call sites (one shared constant, so both stay in step).
   - Leave `resetOnError` at its default only after a decision (see below).
   - Ship it and let it reach users before step B. Android data migrates on
     first read after the update, so a user must open the app on step A.
2. **Step B, v11.x.** Bump to `^11.2.0` only after step A has been out for at
   least one release. On startup, call `checkUpgradeStatus()` once; if it
   reports lost data, show the existing "key missing, paste it again" path
   rather than failing silently.
3. Drop `migrateOnAlgorithmChange` and `migrateWithBackup` in step B (they are
   no-ops after the old ciphers go).

Do not publish one build that jumps from 9.x to 11.x. A user who skips the
step A release loses their key; the mitigation is the re-entry prompt plus a
release note.

## Decisions to make before step A

- **`resetOnError`.** 10.x defaults it to true, so a keystore error wipes the
  stored keys. Provider keys are re-enterable, so true is acceptable, but a
  wipe must surface the "key missing" prompt and never a crash. Confirm that
  `hasOpenRouterKey` (which already treats an unreadable key as missing) covers
  every read path, including `readProviderSetup`.
- **`local_cache.dart`.** Confirm what it stores. If it holds anything that
  cannot be re-fetched, it needs the same care as the keys.

## Tests

- Unit: keep using `InMemorySecureKeyStore` and the fakes in
  `test/support/fakes.dart`. Tests must not touch the real plugin or real app
  data (#389, #391, #392).
- Add a test that the storage names in `FlutterSecureKeyStore` (`keyName`,
  `setupName`) did not change, so a key saved by 9.x is read at the same name.
- Add a test for the key-missing path after a wipe (`resetOnError`).
- `test/android_release_config_test.dart` already reads Android config; extend
  it if `minSdk` or `compileSdk` handling changes.

## Manual verification (cannot be automated)

1. **Windows:** save a key with the current 9.x build; note the path and size
   of `flutter_secure_storage.dat`. Install the step A build over it. The key
   is still found, no re-entry, and the file name and location are unchanged.
   Repeat for step B.
2. **Android:** install a 9.x build, save OpenRouter and one other provider key
   plus a setup value. Update to step A, open the app, confirm all three read
   back. Update to step B and confirm again.
3. **Android negative check:** from a 9.x build, install step B directly and
   confirm the app shows the re-entry prompt instead of failing. This proves
   the guard, and why step A must ship first.

## Done when

- Step A: a key saved by 9.x is read after the upgrade on Windows and Android.
- Step B: the same holds from a step A install, `checkUpgradeStatus()` is wired
  to the re-entry prompt, and `pwsh tools/check.ps1` passes.
- Release notes for step B tell anyone upgrading from before step A to
  re-enter their keys.

## Out of scope

- Biometric options, `storageNamespace` and the other new Android options.
- Moving the key file location (see `LegacyDataMigrator`).
- iOS, macOS, Linux and web work.
