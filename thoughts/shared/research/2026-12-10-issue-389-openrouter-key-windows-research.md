---
date: 2026-12-10T16:13:12-05:00
researcher: mhouston-motzengineering
git_commit: 9ab69d7bedcb231e5556ccc16a00c3f72e1edfbb
branch: fix/issue-389-openrouter-key-windows
repository: AzeRPG
topic: "#389 OpenRouter key does not persist after saving on Windows (model picker, character generation)"
tags: [research, codebase, client, secure-storage, openrouter, windows, desktop-smoke, legacy-migration, model-picker, character-generator]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: #389 OpenRouter key does not persist after saving on Windows

**Date**: 2026-12-10T16:13:12-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 9ab69d7bedcb231e5556ccc16a00c3f72e1edfbb
**Branch**: fix/issue-389-openrouter-key-windows
**Repository**: AzeRPG

## Research Question

GitHub #389: on the Windows app, after the OpenRouter key is saved on the OpenRouter settings page, the model picker and character LLM generation act as if no key is saved, and the key does not survive a restart. Trace how the key is written, cached and read, check flutter_secure_storage on Windows, and find the root cause.

## Summary

- **The app's key code is consistent, and it works on Windows.** Every screen gets the key from one `SecureKeyStore` built in `AppServices`. Nothing caches the key: every OpenRouter call reads it again from `flutter_secure_storage`. Two probes built from this commit wrote the key through `OpenRouterConnectionController.saveKey` and read it back through `services.keyStore`, through a new `FlutterSecureKeyStore`, and through `OpenRouterClient.listModels`/`generate`. Both passed: a debug integration test, and a release exe launched twice, which showed the key survives a restart. flutter_secure_storage_windows 3.1.2 (a DPAPI-encrypted JSON file, `flutter_secure_storage.dat`, in the app-support folder) does not lose a write on its own.
- **Root cause (reproduced): the desktop smoke test moves the player's saved key out of the installed app's data folder, and then deletes it.** #369 (commit 671600c, merged today) added `LocalDatabase.legacySupportFolders`/`migrateLegacyFolder`, which run inside `LocalDatabase.open()`. The integration smoke (`client/integration_test/first_launch_test.dart`, run by `tools/check.ps1 -Release` as `flutter test integration_test -d windows`) points `path_provider` at `%TEMP%\azerpg-desktop-smoke` (`useSmokeDirectory`) and then calls `LocalDatabase.open()`. The legacy folder list, however, comes from the **real** `APPDATA` environment variable: `%APPDATA%\com.example\AzeRPG` and `...\azerpg_client`. Those are the live data folders of every Windows build before #369, including the build installed on this machine. The smoke therefore moves `flutter_secure_storage.dat`, and then the database, out of the player's folder into the smoke folder. `relaunch_test.dart` (and the next `first_launch_test` run) then deletes the smoke folder.
- **When the installed app is running, only the key moves.** SQLite keeps the database file open without delete sharing, so moving the database fails (`PathAccessException`, and the smoke test fails). But the key file is moved **before** the database (`local_database_io.dart:198-203`), so it is already gone. The running app keeps its campaigns. Its next key read finds no file, returns `null`, and throws `OpenRouterException.keyMissing`. That is exactly the symptom: "Save an OpenRouter key…" in the model picker and a key error in character generation, right after a save, and still missing after a restart.
- **Evidence on this machine:** the installed app (`%LOCALAPPDATA%\Programs\AzeRPG`, installed 15:57, `app.so` built 14:45, exe CompanyName `com.example`, so it predates #369 and has the model picker) keeps its data in `%APPDATA%\com.example\AzeRPG`. That folder is now **completely empty**: no `azerpg.sqlite3`, no `flutter_secure_storage.dat`. Its folder mtime is 16:03:50. `%APPDATA%\com.example\azerpg_client` is also empty (mtime 14:52:38). No `io.github.mthous72` folder exists, and no `flutter_secure_storage.dat` exists anywhere under APPDATA, LOCALAPPDATA or Documents.
- **Things that make the symptom look like a missing key:** the character page shows the hint "Configure an OpenRouter key or use the offline randomizer." for *any* error that is not an `OpenRouterException`, including bad JSON from the model. The model picker catches only `OpenRouterException`.

## Detailed Findings

### How the key is written

- `FlutterSecureKeyStore` (`client/lib/services/secure_key_store.dart:11-38`) wraps `const FlutterSecureStorage()` with default options. It uses one key, `openrouter_api_key`. `writeOpenRouterKey` trims the key and rejects an empty one. There are no Windows-specific options.
- `OpenRouterConnectionController.saveKey` (`client/lib/services/openrouter_connection_controller.dart:57-73`) awaits the write, then sets `_hasStoredKey = true` without reading the key back. `load()` (lines 41-53) reads once, when the settings page opens (`openrouter_settings_page.dart:26-37`). `hasKey` is used only by the settings page, for button states and the field label.
- The settings route (`client/lib/main.dart:345-376`) builds a new controller for each visit, from `widget.services.keyStore` and `widget.services.openRouterClient`. It is reached through `'/settings'` (`main.dart:134`), from the main menu (`main.dart:254`) and from the play screen (`conversation_page.dart:158-162`).

### How the key is read (all through the same store)

- `AppServices` (`client/lib/services/app_services.dart:34-42`) builds a single `keyStore` (`FlutterSecureKeyStore()` by default) and a single `openRouterClient` from it (lines 88-93). `modelCatalog` (97-99), `characterGenerator` (158-161), `cardRepairer`, `outlineService` and `turnStream` (direct mode) all use that client. `main.dart:42` builds `AppServices` once in `startApp()`, and `_AzeRpgAppState` (`main.dart:116-117`) reuses it.
- `OpenRouterClient._readKey` (`client/lib/services/openrouter_client.dart:352-359`) reads the store on **every** call (`testConnection`, `listModels`, `generate`, `streamChat`). It throws `OpenRouterException('OpenRouter key is not configured', code: keyMissing)` when the value is null or empty. The key is never cached in memory.
- `conversation_page.dart:135-148` reads `widget.keyStore` (the same `services.keyStore`, passed at `main.dart:186,220`) to decide whether play is possible.
- **Nothing in the client builds a second `FlutterSecureKeyStore` or `FlutterSecureStorage`** (grep over `client/lib`). The only other use of `FlutterSecureStorage` is `SecureStorageCacheStore` (`local_cache.dart:37-49`), which is for tests and tools and is not used by the app.

### Model picker path

- The model picker appears only in direct mode. `configuredProviderMode` defaults to `offline` (`provider_mode.dart:20-23`). `tools/check.ps1` builds releases with `-ProviderMode direct` by default (`check.ps1:57,165`). In offline mode `modelCatalog` is null and `CampaignModelFields` shows a plain text field instead (`campaign_model_fields.dart:26-39`).
- `ModelPickerField.initState` calls `catalog.load()` once (`model_picker.dart:41-46`). `load()` returns the cached list from the DB settings table (`openrouter_models`), or else calls `refresh()` → `listModels()` → `_readKey()` (`openrouter_model_catalog.dart:43-55`).
- `_fetch` catches only `OpenRouterException` (`model_picker.dart:59-74`). `listErrorMessage` shows "Save an OpenRouter key in OpenRouter settings to choose from its models." only for `keyMissing` (lines 10-11, 455-458), so that text means the store returned null or empty. Any other error, such as a storage exception, is not caught and shows no message. The field has a Retry button that calls `refresh()` (lines 158-163). Its error state stays until Retry is pressed.
- The field is used on `CampaignSettingsPage` (`campaign_settings_page.dart:218`) and in the play screen's `CampaignModelDialog` (`conversation_page.dart:260`, `campaign_model_dialog.dart:62`). Both are built fresh each time they open.

### Character generation path

- `OpenRouterCharacterGenerator.generate` (`character_generator.dart:17-41`) calls `_client.generate`, which reads the key, then `jsonDecode`s the reply.
- `CharacterSetupPage._generateWithLlm` (`character_setup_page.dart:134-145`) shows errors through `describeFailure(..., hint: 'Configure an OpenRouter key or use the offline randomizer.')`. `describeFailure`/`playerMessage` (`user_messages.dart:11-29`) show an `OpenRouterException`'s message, for example "Could not generate a character: OpenRouter key is not configured". For **any other** error (a `FormatException` from model output, a `TypeError`, a storage exception) they show "Could not generate a character. Configure an OpenRouter key or use the offline randomizer."

### flutter_secure_storage on Windows (pinned versions)

- `client/pubspec.yaml:13` asks for `flutter_secure_storage: ^9.2.2`. The lock file pins `flutter_secure_storage 9.2.4`, `flutter_secure_storage_windows 3.1.2`, `flutter_secure_storage_platform_interface 1.1.2`, `path_provider_windows 2.3.0`, `ffi 2.2.0` and `win32 5.15.0` (`client/pubspec.lock:155-202, 100-107, 375-382, 588-595`). Newer majors (10.x/11.x, windows 4.x) are in the local pub cache, unused.
- In 9.2.4, `WindowsOptions.useBackwardCompatibility` defaults to `false` (`flutter_secure_storage-9.2.4/lib/options/windows_options.dart`), so the Credential Manager method-channel fallback is not used.
- In 3.1.2, `FlutterSecureStorageWindows` (`lib/src/flutter_secure_storage_windows_ffi.dart`) works like this:
  - **Write** loads the whole map, sets the key, DPAPI-encrypts it (`CryptProtectData`, user scope) and saves it with `writeAsBytes(flush: true)` to `getApplicationSupportDirectory()/flutter_secure_storage.dat` (lines 139-152, 312-386).
  - **Read** loads and decrypts the whole file (lines 84-107, 195-309).
  - **If the file is missing, load returns `{}`**, so a read returns null and no error is raised.
  - **If decryption or JSON parsing fails, load deletes the file and rethrows** (lines 268-302).
  - Load-modify-save has no lock, so concurrent writers or a read during a write can race.
- The folder is `%APPDATA%\<CompanyName>\<ProductName>`, read from the exe's version resource (`path_provider_windows-2.3.0/lib/src/path_provider_windows_real.dart:119-260`). Debug and release builds generated from the same `Runner.rc` use the same folder. This repo does not check in `windows/`. It is generated by `flutter create --platforms=windows .` plus `client/tool/configure_windows_runner.ps1` (`docs/platform-support.md:650-662`). Since #369 the CompanyName is `io.github.mthous72` and the ProductName is `AzeRPG`. Before #369 it was `com.example`, with ProductName `AzeRPG` (#321) or `azerpg_client`.

### Probes run for this research (scratch copy of `client/`, isolated temp folders)

1. **Debug integration test.** `AppServices(mode: direct)`, `OpenRouterConnectionController.load()`, then `saveKey('sk-or-v1-probe389')`. Results:
   - `saved=true`.
   - `services.keyStore`, a new `FlutterSecureKeyStore()` and a raw `FlutterSecureStorage().read` all returned the key. The `.dat` file was 262 bytes.
   - `listModels` succeeded.
   - `characterGenerator.generate` reached OpenRouter: `provider_auth` for the fake key, not `keyMissing`.
2. **Release exe** (`flutter build windows --release -t lib/probe_main.dart`, run twice):
   - First launch: `hasKey=false`, `saved=true`, then read and fresh read both returned the key.
   - Second launch: `hasKey=true`, and read and fresh read both returned the key.
   - The key survives a restart, so there is no debug/release difference in the storage path.
3. **Smoke vs. legacy folder.** `APPDATA` pointed at a fake folder holding `com.example\AzeRPG\{azerpg.sqlite3, flutter_secure_storage.dat}`, then `flutter test integration_test/first_launch_test.dart -d windows --plain-name "plays offline"`:
   - **Database not held open:** the test passed, and **both files moved** from the fake `com.example\AzeRPG` to `%TEMP%\azerpg-desktop-smoke`.
   - **Database held open by another process** (as a running app does): the test failed with `PathAccessException`. `flutter_secure_storage.dat` **was moved** to the smoke folder anyway. Only `azerpg.sqlite3` stayed behind, and a copy of it was left in the smoke folder.
   - In both cases the legacy folder lost its key.

### The smoke and migration code involved

- `useSmokeDirectory()` (`client/integration_test/support/desktop_smoke.dart:22-36`) replaces only `PathProviderPlatform.instance`. The comment on `secureProbeKey` (lines 17-20) says the player's key is "never read, replaced or deleted". That holds for the probe entry, but not for the migration.
- `LocalDatabase._databaseFile()` (`client/lib/services/local_database_io.dart:136-152`) runs `migrateLegacyFolder` for each folder from `legacySupportFolders(os:, environment: Platform.environment)`. On Windows these are `%APPDATA%\com.example\AzeRPG` and `%APPDATA%\com.example\azerpg_client` (lines 162-180).
- `migrateLegacyFolder` (lines 190-204) skips when the target has a DB or the source has none. Otherwise it moves `flutter_secure_storage.dat` first (if the target has none) and then the DB with its side files (`migrateLegacyDatabase`, lines 213-222). `_move` tries a rename, then falls back to copy-and-delete (lines 226-233).
- `first_launch_test.dart:46-51` deletes the smoke folder, calls `useSmokeDirectory()` and then `LocalDatabase.open()`. That open is the step that moves the player's files. `relaunch_test.dart:31-32,72-73` opens again, then deletes the smoke folder recursively. The two tests run alphabetically under `flutter test integration_test -d windows` (`tools/check.ps1:263`, `.github/workflows/desktop-builds.yml:43`).
- CI runs on fresh `windows-latest` runners, so it is not affected there. A developer machine with a pre-#369 build installed or run is affected every time `tools/check.ps1 -Release` (or the integration tests) runs from a #369+ checkout. On this machine many worktrees and agents run in parallel.

### Upgrade behaviour (#369) that can also make a key "disappear"

- A #369+ build reads its key from `%APPDATA%\io.github.mthous72\AzeRPG`. It moves the old key only when an old folder holds a **database** and the new folder holds none. If the old folder has a key but no database, the key is not moved. That can happen after the smoke has moved the database, or when the new folder already has a DB. In that case the new build shows no key, even though it was saved under the old build.

## Code References

- `client/lib/services/secure_key_store.dart:11-38` - `FlutterSecureKeyStore`, key name `openrouter_api_key`
- `client/lib/services/openrouter_connection_controller.dart:41-73` - `load()`/`saveKey()`; `hasKey` set without reading back
- `client/lib/services/app_services.dart:34-42,88-99,158-161` - single key store, client, catalog, generator
- `client/lib/main.dart:42,116-117,134,345-376` - one `AppServices`; `/settings` route and controller
- `client/lib/services/openrouter_client.dart:28-29,124-139,352-359` - `keyMissing`, `listModels`, `_readKey`
- `client/lib/services/openrouter_model_catalog.dart:29-55` - cached list or refresh
- `client/lib/screens/widgets/model_picker.dart:10-11,41-74,158-163,455-458` - fetch, error text, Retry
- `client/lib/services/character_generator.dart:17-41`; `client/lib/screens/character_setup_page.dart:116-145`; `client/lib/services/user_messages.dart:11-29` - generation and error wording
- `client/lib/services/local_database_io.dart:126-233` - legacy folder list and migration (key moved before DB)
- `client/integration_test/support/desktop_smoke.dart:8-36`; `first_launch_test.dart:38-51`; `relaunch_test.dart:19-33,72-73` - smoke folder override and deletion
- `tools/check.ps1:57,165,263` - release provider mode and Windows integration step
- `docs/platform-support.md:595-616,650-662` - data folders and migration docs

## Architecture Documentation

- Secure storage sits behind the `SecureKeyStore` interface (ADR-007, `docs/decisions/ADR-007-user-owned-openrouter-keys.md:20`). Unit tests use `InMemorySecureKeyStore` (`client/test/support/fakes.dart`, `client/test/secure_key_store_test.dart`). The real plugin is tested only by the desktop smoke's probe entry (`first_launch_test.dart:38-44`, `relaunch_test.dart:19-25`), which calls `FlutterSecureStorage` directly.
- On Windows the database and the key file share one app-support folder. The migration code treats them as a unit (docs/platform-support.md:599-616).

## Historical Context (from thoughts/)

- No earlier research document covers secure key storage on Windows. Key-related history comes from git:
  - `d455314`/`c0090ac`: key store and controller (#40).
  - `0695d07`: #112.
  - `7f93ec1`: #185.
  - `fbbf127`: #199.
  - `d515ae0`: model picker (#324).
  - `671600c`: #369 org rename and legacy-folder migration, merged today.
  - `secure_key_store.dart` has not changed since `fbbf127`. `openrouter_connection_controller.dart` has not changed since `7f93ec1`.
- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md` covers moving the settings page into the open book (#340). That change was visual only. It did not touch the key flow.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`
- `thoughts/shared/research/2026-12-10-issue-368-android-internet-permission-research.md` (another "works in debug, fails in release" platform issue, on Android)

## Open Questions

1. Did a `tools/check.ps1 -Release` (or `flutter test integration_test -d windows`) run from a #369+ checkout between the save and the failure? The 16:03:50 emptying of `%APPDATA%\com.example\AzeRPG` fits that, but no log of which process ran then was found.
2. Was the repro done with the installed build on this machine (pre-#369, `com.example\AzeRPG`), or on another PC? If it was another PC with no dev tooling, this root cause does not explain it, and the exact error text (which message the picker and character page showed) is needed.
3. Should the smoke stop running the legacy migration against the real `APPDATA`? For example, inject the environment or folder list, or point `APPDATA` at the smoke folder. Should `migrateLegacyFolder` stop moving the key when the DB move can't finish? These are design decisions for the plan.
4. Should character generation's fallback hint stop saying "Configure an OpenRouter key" for errors that are not about the key, and should the model picker show non-`OpenRouterException` errors? Both are outside the ticket's literal scope.
5. Android was not checked (per the ticket). The Android key store does not use this file or migration, so Android is not affected by this cause.
