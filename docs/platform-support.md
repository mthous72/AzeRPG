# Standalone platform support

## Supported targets

| Target | Status | Release validation |
| --- | --- | --- |
| Android arm64/armv7 | Supported | GitHub Actions `build-apk` produces a release APK |
| Linux desktop | Supported validation target | GitHub Actions `build-apk` builds a Linux release |
| Windows desktop | Planned validation | Generate with `flutter create --platforms=windows .`, then `flutter build windows --release` |
| macOS desktop | Planned validation | Generate with `flutter create --platforms=macos .`, then `flutter build macos --release` |
| Web (Chrome) | `backend` mode only | CI builds `flutter build web --release`; see below |

## Provider modes

Set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`:

| Mode | Campaigns and characters | Turns | Platforms |
| --- | --- | --- | --- |
| `offline` (default) | Local database | Deterministic offline narration | Android, desktop |
| `direct` | Local database | Streamed from OpenRouter with the key saved in **OpenRouter settings** | Android, desktop |
| `backend` | AzeRPG backend at `AZERPG_API_URL` | Streamed from the backend; a stored OpenRouter key is sent per request, only over HTTPS or to a loopback server | Android, desktop, web |

The web build has no local database. In `offline` or `direct` mode it shows a notice and disables
campaign creation and resume; build it with `AZERPG_PROVIDER_MODE=backend`. Default campaign
settings are kept in the local database in every mode and sent with each new campaign, so on the
web build they cannot be saved and new campaigns use the engine defaults. Direct mode sends a
plain narration prompt (director instructions and content boundaries as the system prompt; campaign,
characters, the last 8 turns and the player action as user content). SX-5 context and NPC state
proposals are backend features.

The Android APK is the supported standalone release target today. Desktop targets share
the same offline-first client and are kept portable by avoiding platform-specific storage
APIs in application code.

## Offline smoke checklist

Run this checklist against a release build with no backend or provider configured:

1. Launch the app and open **Campaign settings**. Use **Randomize settings**, note the seed, apply, undo, then
   enter the same seed again and confirm it reproduces the same proposal.
2. Create or import a local character card.
3. Generate a character with the deterministic randomizer.
4. Save the campaign and start a turn.
5. Kill and relaunch the app; use **Resume campaign**.
6. Confirm the turn, recap, snapshots, and restore flow are available.
7. Interrupt a turn, relaunch, and confirm retry/recovery uses the saved turn ID.

On Android, run the device procedure in `docs/android-device-smoke.md` to verify the file
picker can read a selected card and that app data remains available after force-stop/relaunch.
The app stores its SQLite database (`azerpg.sqlite3`) in a directory chosen by platform:

- **Android and iOS:** `getApplicationDocumentsDirectory()`. On Android this is app-private
  storage, so no broad external-storage permission is required.
- **Desktop (Windows, macOS, Linux):** `getApplicationSupportDirectory()`, the per-app data
  folder (for example `%APPDATA%\<company>\<app>` on Windows, or
  `~/Library/Application Support/<bundle id>` on macOS), not the user's Documents folder.

Earlier desktop builds kept the database in Documents. On first start, a newer build moves
that database and its `-wal`, `-shm` and `-journal` files to the app-support folder. It never
overwrites a database already there, and if the move stops part way, the next start finishes
it. Copies set aside after a corruption check (`azerpg.sqlite3.corrupt-*`) stay where they
are.
