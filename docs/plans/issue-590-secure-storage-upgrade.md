# Plan: upgrade flutter_secure_storage (#590)

Status: plan only. The upgrade itself is a separate change, not part of #590's lint and SDK work.

## Where we are

- `client/pubspec.yaml` pins `flutter_secure_storage: ^9.2.2`. The latest release on pub.dev is 11.2.0, so two majors behind.
- Two places use it: `client/lib/services/secure_key_store.dart` (`FlutterSecureKeyStore`, holds the OpenRouter key and other provider keys) and `client/lib/services/local_cache.dart`.
- Both construct `const FlutterSecureStorage()` with default options, so what is stored on each platform is whatever the plugin's defaults write.

## Why compatibility is the risk

A user's key is stored by the old version. If the new version reads it from a different place, in a different format or with a different cipher, the key looks missing and the user must paste it again. On Windows the plugin keeps an encrypted file under the user's app data; a change to that file's name, location or encryption would orphan the key.

## Steps

1. Read the changelogs for 10.x and 11.x. List every change to storage format, default options and the Windows, Android and Linux implementations. Record the result in this file before writing code.
2. On Windows, with the current build (9.x), save a key through the app. Copy the key file and note its path and size.
3. Bump the dependency in a branch. Start the new build against the same app-data folder. Pass criterion: the saved key is still found and works, with no re-entry.
4. Repeat on Android (upgrade over an installed 9.x build with a saved key) and on Linux if a build is available.
5. If a platform loses the key, add a one-time migration: read with the old options, write with the new ones, and cover it with a test using an in-memory fake. If no migration can work, tell users the key must be entered again and say so in the release notes.
6. Keep tests off real app data (see #389 / #391): use the `InMemorySecureKeyStore` fake, never the real plugin.

## Done when

- A key saved by a 9.x build is still read after the upgrade on Windows and Android, or a migration covers it.
- `pwsh tools/check.ps1` passes.
