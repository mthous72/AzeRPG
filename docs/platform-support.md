# Standalone platform support

## Supported targets

| Target | Status | Release validation |
| --- | --- | --- |
| Android (arm64, armv7, x86_64) | Supported | `tools/check.ps1 -Release` builds the release APK, and `-Play` the Google Play app bundle, signed with the release key |
| Linux desktop | Supported validation target | `tools/check.ps1 -Release` builds a Linux release in WSL. Not yet run there |
| Windows desktop | Supported | Validated on Windows 11 (#102). `tools/check.ps1 -Release` builds a Windows release and runs the desktop smoke; see [Desktop builds](#desktop-builds) |
| macOS desktop | Deprecated for now (#315) | Not built or validated. The macOS build job and entitlements script are in the git history before #315 |

## Update checks (#773)

The app checks GitHub for a newer release: Tools › Check for updates, the Credits page, and once a day with a home-screen banner (Settings › Check for updates automatically, on by default). It runs on Android, Windows and Linux builds that have an update channel (`tools/check.ps1 -Release` sets `main-pre`); a development build, or a build with an empty channel such as a future Google Play build, makes no request but still shows the link to the releases page. The app gives a download link and installs nothing. See [ADR-017](decisions/ADR-017-update-checks.md) and [release-and-rollback.md](operations/release-and-rollback.md#publishing-a-release-the-update-check-can-read).

## Features

What the app does is described in its own pages:

- [Providers and models](features/providers.md): provider keys, paid providers, default models and cost notices.
- [Play and story](features/play-and-story.md): how turns are played and remembered: rules, campaign types, content limits, outlines, the journal and the screens around them.
- [Read aloud](features/read-aloud.md): reading narration with device, cloud, self-hosted and on-device voices.
- [Backup and restore](features/backup.md): full backups and Android automatic backup.
- [Characters and places](features/characters-and-places.md): character cards, sheets, NPCs, and the places and lore that cards bring.

## Provider modes

Set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`:

| Mode | Campaigns and characters | Turns | Platforms |
| --- | --- | --- | --- |
| `offline` | Local database | Deterministic placeholder narration, run through the device engine. Default for debug builds: `flutter run`, `flutter test` and the integration tests | Android, desktop |
| `direct` | Local database | Streamed from the provider each campaign uses (OpenRouter unless another is chosen: OpenRouter, a paid provider (Anthropic, OpenAI, xAI), a free catalog provider or a custom provider) with the key saved on the **Providers** page, run through the device engine. Default for release and profile builds | Android, desktop |

With no define, the build type decides (#438). Pass `--dart-define=AZERPG_PROVIDER_MODE=offline`
for an offline release build (what `-ProviderMode offline` does) or `=direct` to play from a
debug run.

Release builds from `tools/check.ps1 -Release` are `direct`: the script still passes `direct`
explicitly (#323, #438), so older refs build in direct mode too. `-ProviderMode offline` builds
an offline test build instead, named with `-offline`. Offline turns never change the story, so
the play screen says they are placeholder text. In `direct` mode, while the provider used for
stories has no key, **New campaign** shows the Providers page first (**Connect a provider**),
then goes straight on to creation (#434, #449). If the key is missing later, the play screen
says the campaign's provider has no key, links to **Providers** and disables sending; a turn that fails because the key was deleted shows
the same message. The desktop integration tests run in `offline` mode.

Every distribution is standalone ([ADR-010](decisions/ADR-010-standalone-distributions.md)): the
app runs the campaign engine itself and keeps everything in its local database, and there is no
web build. Any other mode name, including the old `backend`, is read as `offline`. The Python backend was
removed in #304.

### SX-5 framework in direct mode

Every direct-mode turn carries the SX-5 framework in its system prompt. The app does not ship the
framework's text. Set where it comes from at build time:

| Setting | Meaning |
| --- | --- |
| `--dart-define=AZERPG_SX5_SOURCE_URL=<url>` | An `https` (or `http`) address of the text. Empty uses the short built-in framework, the same one the retired backend used when no source was configured. |
| `--dart-define=AZERPG_SX5_SHA256=<hex>` | The SHA-256 the text must have. Required when a source is set. |

On the first direct-mode turn the client downloads the text, checks it against the hash and keeps
it in the local database (`settings`, key `sx5_framework`). Later turns and launches use that copy
and need no network for it. A build that pins a different hash downloads the text again. If the
download fails, or the text does not match the hash, the turn fails with a message that says why
(`context_sx5_unavailable`), nothing is sent to OpenRouter and nothing is saved. Offline mode does
not use SX-5.

The campaign engine is on the device ([ADR-009](decisions/ADR-009-engine-on-device.md)): turns
run through it in `offline` and `direct` mode.

Android, Windows and Linux share the same client, kept portable by avoiding platform-specific
storage APIs in application code; [Supported targets](#supported-targets) gives the status of
each.

## Offline smoke checklist

Run this checklist against a release build with no provider configured.

First, on a fresh install, check the simple home: only **New campaign** and **Continue**, and
**Tools** holds **Get started**, **Providers**, **Characters**, **Starter quests**, **Memory enhancement**, **Back up
everything**, **Restore from backup** and **Credits and licenses** (and **Check for updates** on a
build with an update channel). Then turn on **Advanced features** on the **Settings** screen: the
numbered steps use the full app.

1. Launch the app and open **Campaign settings**. Use **Randomize settings**, note the seed, apply, undo, then
   enter the same seed again and confirm it reproduces the same proposal.
2. Create or import a local character card.
3. Generate a character with the deterministic randomizer.
4. Save the campaign and start a turn.
5. Kill and relaunch the app; confirm **Advanced features** is still on and use **Resume
   campaign**.
6. Confirm the turn, recap, snapshots, and restore flow are available.
7. Interrupt a turn, relaunch, and confirm retry/recovery uses the saved turn ID.

8. On **Resume campaign**, export a campaign, then import the file. Choose **Keep both** and
   confirm the copy opens with the same turns.
9. Turn **Advanced features** off on **Settings**: the home shows only **New campaign** and **Continue**,
   **Continue** shows each campaign with **Edit characters** and **Delete** only, and **Tools**
   still has **Credits and licenses**.

Campaigns move between devices as a portable bundle, exported and imported from **Resume
campaign** in `offline` and `direct` modes. See
[architecture/portable-bundle.md](architecture/portable-bundle.md).

On Android, run the device procedure in `docs/android-device-smoke.md` to verify the file
picker can read a selected card, that a direct-mode turn reaches OpenRouter, and that app data
remains available after force-stop/relaunch.
The app stores its SQLite database (`azerpg.sqlite3`) in a directory chosen by platform:

- **Android:** `getApplicationDocumentsDirectory()`. This is app-private
  storage, so no broad external-storage permission is required.
- **Desktop (Windows, Linux):** `getApplicationSupportDirectory()`, the per-app data
  folder, not the user's Documents folder: `%APPDATA%\io.github.mthous72\AzeRPG` on Windows and
  `~/.local/share/io.github.mthous72.azerpg` (under `$XDG_DATA_HOME` when set) on Linux. On
  Windows the saved OpenRouter key (`flutter_secure_storage.dat`) is kept in the same folder.

Earlier desktop builds kept the database in Documents. On first start, a newer build moves
that database and its `-wal`, `-shm` and `-journal` files to the app-support folder. It never
overwrites a database already there, and if the move stops part way, the next start finishes
it. Copies set aside after a corruption check (`azerpg.sqlite3.corrupt-*`) stay where they
are.

Builds before #369 used Flutter's default organization, `com.example`, so their app-support
folder was `%APPDATA%\com.example\AzeRPG` on Windows (`%APPDATA%\com.example\azerpg_client`
before #321 named the app) and `~/.local/share/com.example.azerpg_client` on Linux. On first
start a newer build moves the database from the newest of those folders that has one, in the
same way, and on Windows moves the saved key with it. The key is encrypted for the Windows
user, not for the folder, so it still opens after the move. A database older than the one
moved, in the oldest folder, is left where it is.

## Android project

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

| Check | Result |
| --- | --- |
| Release APK lists `android.permission.INTERNET` and the label "AzeRPG" (`aapt2`) | Pass on 2026-12-10, built from the #368 change before it was committed |
| Same release APK on the Android Emulator: Pixel 6 virtual device, Android 16 (API 36), x86_64 | Pass on 2026-12-10. **Test connection** reached OpenRouter. A new campaign's opening and one player turn completed in direct mode (`openai/gpt-4o-mini`), and both were there after force-stop, relaunch and **Resume campaign**. The release APK from `main` before #368, on the same emulator, failed **Test connection** with "Unable to reach OpenRouter" |
| Release bundle and APK from the #251 change, with a throwaway key: signer, package `io.github.mthous72.azerpg`, version code, backup attributes (`apksigner`, `keytool`, `aapt2`) | Pass on 2026-12-10, built in the worktree before the change was committed. Bundle and APK signed by `CN=AzeRPG throwaway test key`; package `io.github.mthous72.azerpg`, version code `263449999`, version name `0.1.0`, label "AzeRPG"; `allowBackup` true with `fullBackupContent` and `dataExtractionRules` set. A missing `AZERPG_ANDROID_KEY_PROPERTIES` file failed the build; with no key file the APK was signed by `CN=Android Debug` and Gradle warned |
| Installed from the internal testing track on a physical device: `docs/android-device-smoke.md` steps 1-12, with a direct-mode turn and the restore | Not run yet |
| A second upload with a higher build number installs over it and keeps its campaigns | Not run yet |

## Desktop builds

The Windows and Linux folders are not kept in the repository. Generate the one you need in
`client/`, then build:

| Platform | Generate | Build | Output |
| --- | --- | --- | --- |
| Windows | `flutter create --org io.github.mthous72 --platforms=windows .`, then `pwsh tool/configure_windows_runner.ps1` | `flutter build windows --release` (plays in direct mode; add `--dart-define=AZERPG_PROVIDER_MODE=offline` for an offline build) | `build/windows/x64/runner/Release/` (ship the whole folder) |
| Linux | `flutter create --org io.github.mthous72 --platforms=linux .` | `flutter build linux --release` (`tools/build_linux.sh` does both, and sets the application ID `io.github.mthous72.azerpg`) | `build/linux/x64/release/bundle/` |

`tool/configure_windows_runner.ps1` names the app "AzeRPG" in the generated runner: the window
title, and the description and product name Task Manager shows. It also sets the company name
to `io.github.mthous72`, the organization of the Android application ID (#251), also in a
`windows/` folder generated before #369. The company and product names make the app-support
folder, so changing either moves the player's data. The exe keeps its name,
`azerpg_client.exe`. `tools/check.ps1 -Release` runs it before every Windows build.

`flutter create` also adds `windows/**` to `analysis_options.yaml`, writes `.metadata`,
`README.md`, `.gitignore` and `test/widget_test.dart` in `client/`, and may touch
`pubspec.lock`; do not commit those changes or the generated folder.

Prerequisites:

- **Windows:** Visual Studio (or Build Tools) with **Desktop development with C++** and the
  **C++ ATL** component for the toolset Flutter uses. `flutter_secure_storage_windows` includes
  `atlstr.h`; without ATL the build fails with `C1083: Cannot open include file: 'atlstr.h'`.
  In the Visual Studio Installer, ATL is listed per toolset: pick the one named
  "C++ ATL for latest v142 build tools" (Build Tools 2019) or "C++ ATL for latest v143 build
  tools" (2022), not a fixed older version such as 14.20.
- **Windows:** `nuget` on PATH (`winget install Microsoft.NuGet`). `flutter_tts` (#769) fetches
  CppWinRT with it while it builds, and the build fails without it. `tools/check.ps1 -Release`
  stops early with this message when it is missing.

SQLite on desktop comes from `sqflite_common_ffi`. Windows loads `sqlite3.dll` if one is beside
the app or on the path and otherwise the `winsqlite3.dll` built into Windows 10 and 11, so the
release folder needs no extra DLL for SQLite. It does need the Visual C++ runtime
(`msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll`): `tools/check.ps1 -Release` copies
them into the release folder, so the zip and the installer start on a PC without it.

The Windows runner is named for the organization `io.github.mthous72` (#369), so the
app-support folder is `%APPDATA%\io.github.mthous72\AzeRPG`. Data from earlier builds' folders is
moved there on first start (see the database location notes under [Offline smoke checklist](#offline-smoke-checklist)).

### Windows installer

`tools/check.ps1 -Release` builds `azerpg-windows-setup-<commit>.exe` from the release folder
with [Inno Setup 6](https://jrsoftware.org/isinfo.php) and `tools/windows_installer.iss`, beside
the zip. Without Inno Setup the step is skipped with a warning (`-RequireInstaller` makes it a
failure, and `-InnoSetup <path to ISCC.exe>` points at a copy that is not installed).

- It installs for the current user, with no admin rights, into
  `%LOCALAPPDATA%\Programs\AzeRPG`, and adds a Start menu shortcut and, if chosen, a desktop
  shortcut. The app is listed in Windows' installed apps, where it is uninstalled.
- The app version is `version` in `client/pubspec.yaml`. Any installer, newer or older, installs
  over the installed copy: that is how a rollback reinstalls the previous build.
- Uninstalling removes the program, never the player's data in the app-support folder.
- The installer is not code-signed, so Windows SmartScreen warns about an unknown publisher:
  choose **More info**, then **Run anyway**.
- `/VERYSILENT` installs without questions, and `/DIR=<folder>` installs elsewhere.

### Desktop offline smoke

`client/integration_test/` automates the offline smoke checklist on a desktop device. It runs
as two launches of the app, so step 5 checks what survives the process ending:

```sh
cd client
flutter test integration_test -d windows
```

The smoke is a debug build, so it runs in `offline` mode with no define (#438);
`tools/check.ps1` also passes `--dart-define=AZERPG_PROVIDER_MODE=offline`.

- `first_launch_test.dart` checks the app-support folder is the per-user data folder, writes a
  value to secure storage in the smoke folder and reads it back, reproduces a campaign settings proposal from its
  seed (step 1), imports a JSON character card (2), generates a character with the
  deterministic randomizer (3), saves a campaign and plays a turn (4), then starts a second
  turn and ends the app after its first chunk (7). It also starts the app on that database and
  checks the simple home of a fresh install: **New campaign** and **Continue** only.
- `relaunch_test.dart` reads the secure-storage value back, opens **Continue** and finds the
  campaign with its **Delete** (5), retries the interrupted turn by its ID and checks it is replayed, not saved
  twice (7), and checks the recap, snapshots and a restore (6). It then deletes its data.

The smoke keeps its database and its secure-storage entry in a temporary `azerpg-desktop-smoke`
folder, so it never reads, replaces or deletes a player's saved OpenRouter key (#391). It opens the
database as the real app does, but the legacy-folder migration runs only when the app-support
folder is inside `%APPDATA%`, so data a build before #369 left in `%APPDATA%\com.example` stays
where it is (#389). `tools/check.ps1 -Release` runs it after the Windows build; run that before
every release.

#### Antivirus on the release computer (#1019)

The release computer runs Datto AV, which can block files the debug build has just compiled.
On 2026-12-23 it reported `HEUR/APC.Misc`, a heuristic verdict, on
`build\windows\x64\runner\Debug\url_launcher_windows_plugin.dll` (built from the Flutter
`url_launcher` plugin) and removed it. The symptoms are the app not starting in the first test,
then every later build failing with exit code 225 (Windows' "file contains a virus") or
`MSB3073` at the CMake `INSTALL` step.

Whoever manages Datto has to allow the build folder, `C:\azerpg-build`, which is where
`tools/check.ps1 -Release` runs these tests. The detection is in
`C:\Program Files\Infocyte\Agent\logs\datto-av-<date>.log`. Do not work around it by renaming
files or changing the build until the scanner stops reporting it.

Two checks need a person: the native file picker dialog (with Advanced features off, **New
campaign → Import** opens it directly; with it on, **New campaign → Set up → Import character
card**; pick a `.png` or `.json` card, and confirm the preview), and how the release build
looks. Run them on the release build, not the debug build the smoke uses.

### Desktop validation results

A record of the checks run on 2026-12-09 and 2026-12-10, not of the current build.

| Check | Windows 11 (x64) |
| --- | --- |
| Release build | Pass: `flutter build windows --release`, Flutter 3.50.2, VS Build Tools 2019 (MSVC 14.29) with ATL |
| Release app starts and creates its database | Pass: `azerpg.sqlite3` created in `%APPDATA%\com.example\azerpg_client`. On 2026-12-10 the release build also opened the database the 2026-12-09 build left there and upgraded it |
| Offline smoke steps 1 to 7 (`integration_test`) | Pass: 5 of 5 tests |
| Secure storage write, read, delete, and read after relaunch | Pass |
| File picker (card import) | Pass on 2026-12-09, and again on 2026-12-10 on the installed release build: **Import character card** opened the native dialog and previewed the selected card |
| Installer wizard (#319) | Pass on 2026-12-10, `azerpg-windows-setup-7150ecb.exe`: SmartScreen warned about an unknown publisher, no admin prompt, Start menu and desktop shortcuts, listed as "AzeRPG 0.1.0" in installed apps, and the app launched with **AzeRPG** in its title bar (#321) |
| Install over an installed copy | Pass: the campaign played before the reinstall was still there |
| Uninstall | Pass: shortcuts and the program folder removed; after reinstalling, the campaign was still there |
| Turn events screen (#310) | Pass: one entry per turn, copied as one JSON line each with no player input or story text, and cleared |
| Starts on a PC without the Visual C++ runtime | Not run yet; Windows Sandbox is a clean PC for it |

Windows was validated on 2026-12-09, and the automated checks were run again on 2026-12-10 at
commit `3ce62e8`, after the web build and the backend were removed (#303, #304). The release
build, the release app's start and the integration tests passed again. The file picker check
needs a person and was not repeated. Windows 11 (26H2, build 26300). The 2026-12-09 smoke found that an offline retry of a turn already saved under
the same ID saved it again at a new sequence number; offline mode now replays it, as direct
mode does.

On 2026-12-10 the installer build (`7150ecb`, offline mode) was also checked by hand. The checks
above passed. The testing found four gaps in play, filed as #323 (release builds play through
OpenRouter, and the play screen says when it is not connected), #324 (pick the model from
OpenRouter's list, with prices), #325 (open a new campaign with an opening scene) and #326
(remove the role selector from character setup).
