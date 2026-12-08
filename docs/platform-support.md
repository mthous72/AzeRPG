# Standalone platform support

## Supported targets

| Target | Status | Release validation |
| --- | --- | --- |
| Android arm64/armv7 | Supported | GitHub Actions `build-apk` produces a release APK |
| Linux desktop | Supported validation target | GitHub Actions `build-apk` builds a Linux release |
| Windows desktop | Planned validation | Generate with `flutter create --platforms=windows .`, then `flutter build windows --release` |
| macOS desktop | Planned validation | Generate with `flutter create --platforms=macos .`, then `flutter build macos --release` |

The Android APK is the supported standalone release target today. Desktop targets share
the same offline-first client and are kept portable by avoiding platform-specific storage
APIs in application code.

## Offline smoke checklist

Run this checklist against a release build with no backend or provider configured:

1. Launch the app and open **Campaign settings**.
2. Create or import a local character card.
3. Generate a character with the deterministic randomizer.
4. Save the campaign and start a turn.
5. Kill and relaunch the app; use **Resume campaign**.
6. Confirm the turn, recap, snapshots, and restore flow are available.
7. Interrupt a turn, relaunch, and confirm retry/recovery uses the saved turn ID.

On Android, run the device procedure in `docs/android-device-smoke.md` to verify the file
picker can read a selected card and that app data remains available after force-stop/relaunch.
The app stores its SQLite database (`azerpg.sqlite3`) in the directory returned by
`getApplicationDocumentsDirectory()`. On Android this is app-private storage, so no broad
external-storage permission is required. On desktop it is the user's Documents folder.
