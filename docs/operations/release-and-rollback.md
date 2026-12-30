# Releases: problem reports and rollback

Every distribution is standalone ([ADR-010](../decisions/ADR-010-standalone-distributions.md)). There is no game server to watch and no telemetry, so monitoring a release means collecting what pilots report. Rolling back means putting the previous build back on their device without losing their campaigns.

This page covers both. [observability.md](observability.md) lists the events and categories.

## How a pilot's problems reach us

A player can report an AI reply from inside the app (#656); read those as [tools/report_worker](../../tools/report_worker/README.md) says. The app sends nothing else to the developer. A pilot reports any other problem by sharing one or more of these:

| What | Where the pilot finds it | What it tells us |
|---|---|---|
| **The request ID** | Every failed turn ends its message with `(Request <id>)`. | When and how the turn failed. The message names the cause, such as the key, credit, rate limit or network. |
| **Turn events** | Turn on **Advanced features** on **Settings**, open a campaign, then **More** → **Behind the scenes** → **Turn events** → copy. | How each of the latest 100 turns ended: request ID, outcome, failure category, HTTP status, attempt, duration and counts. No keys or story text. Kept until the pilot clears them. |
| **A crash report** | Turn on **Advanced features** on **Settings**, then home screen → **Tools** → **Crash reports**. Open a report and copy it. | The error's type, where it was caught, and the first 20 stack frames, with file paths cut to file names. The latest 20 reports are kept until the pilot clears them. |
| **A campaign export** | Turn on **Advanced features** on **Settings**, then **Resume campaign** → export one campaign. | The campaign as the engine sees it, for a problem with play itself. Only ask for one when the pilot agrees to share the story: unlike the others, it holds their campaign text. |

Ask pilots to send reports through the channel agreed for the pilot, such as a GitHub issue or a direct message. A report should say:

- the build: the release tag, or the APK's or desktop download's file name;
- the device and the operating system version;
- the provider mode (offline or direct) and, in direct mode, the campaign's model;
- what they did and what they saw, with the request ID, the copied turn events or the crash report.

Never ask for an OpenRouter key, and never paste a whole log without searching it first (see the redaction spot check in [observability.md](observability.md#reviewing-reports)).

### Turn events in a release build

The `turn_stream` events go to `dart:developer`'s log, which a release build has no service to receive. So the app also keeps the latest 100 on the device (#310), and a pilot copies them from **Turn events**. Find the failed turn by the request ID from its message. The app's other log lines, such as recap or upgrade warnings, are still only in the log: reproduce the problem on a debug or profile build with `flutter logs` or the IDE's console to read them.

### Reviewing a release

Review reports as they come in and again before promoting a build to the next stage. Use the checklist in [observability.md](observability.md#reviewing-reports). A release is a candidate for rollback when any of these hold:

- It crashes on start, or a crash report repeats across pilots.
- Campaigns fail to load or resume (`campaign_invalid`, `storage_unavailable`, or the startup error screen).
- Turns fail for every pilot in a way the previous build did not, such as a `client_unexpected` or `turn_failed` category, or a model reply the engine now refuses.

A problem with OpenRouter or a pilot's key is not a reason to roll back. Check OpenRouter's status, and the key and credit, first.

## The pilot branch

**The pilot is on hold (#252):** no build is out to a pilot user. The pilot steps below are kept for
when it starts.

Pilot builds come from the `release/pilot` branch, not from `main` (#252). It was cut from `main` after #368, which gave Android release builds network access. M8's storage changes (#345 and later) go to `main` and stay off this branch, so pilots keep database schema 5 and bundle format 4.

- **Fixes go to `main` first.** Merge the fix into `main`, then copy it to the branch with `git cherry-pick -x <commit>` on a branch made from `release/pilot`, and open a pull request against `release/pilot`. Run `pwsh tools/check.ps1` there as usual.
- **Never copy a change that raises `schemaVersion` or the bundle `formatVersion`.** Pilots could not go back to an earlier pilot build without restoring from an export.
- **Release work for the pilot goes there too:** the application ID and signing (#251), the Windows app identity (#369), and anything the pilot reports.
- **Build from the branch:** `git fetch origin`, then `pwsh tools/check.ps1 -Release -Ref origin/release/pilot`. Tag each build given to pilots, for example `pilot-1`, so it can be rebuilt and rolled back to. `tools/check.ps1 -Release` passes the provider mode explicitly, so refs from before #438, such as `release/pilot`, still build in direct mode; a bare `flutter build --release` of such a ref would be offline.
- **When the pilot ends,** the next release comes from `main`, and the branch is deleted.

## Keeping the previous build

A rollback needs the build it returns to.

- **Android:** attach each release's APK to its release on the Releases page, and do not delete or replace it after publishing. The Google Play bundle (`-Play`) is not attached. The internal testing track also lists each upload, but Play cannot go back to a lower version code: a rollback there uploads a new build of the previous release (see [Reinstall over the data](#reinstall-over-the-data)). `tools/check.ps1 -Release` also keeps each build in `C:\azerpg-build\artifacts`, but that folder is on one computer and is not a release record.
- **Desktop:** publish each Windows and Linux build as a release asset beside the APK: for Windows the installer (`azerpg-windows-setup-<commit>.exe`) and the zip, for Linux the bundle archive. Keep the previous release's assets.
- Note the release tag, the commit and the client's database `schemaVersion` (`client/lib/services/local_database_io.dart`) and portable bundle format in each release's notes. The rollback steps depend on whether those changed.

## Publishing a release the update check can read

The app checks GitHub for newer releases ([ADR-017](../decisions/ADR-017-update-checks.md)), so how a release is published matters.

- **Tags start with the build's channel.** `main-pre.N` for builds from `main` (the default channel), `pilot-N` for pilots. Test builds use other prefixes (`pr-…-dev.N`, `epic-…-dev.N`), so players are never offered them. A build follows one channel, set with `-UpdateChannel` on `tools/check.ps1 -Release` (default `main-pre`); `tools/build_linux.sh` takes it from there.
- **Publish last.** A published release is offered to players at once, with links to its files. Upload every file first, as a draft (drafts are ignored), then publish.
- **Name the files as before.** `azerpg-android-<commit>.apk` (arm64), `azerpg-android-<commit>.armeabi-v7a.apk`, `azerpg-android-<commit>.x86_64.apk`, `azerpg-windows-setup-<commit>.exe`, `azerpg-windows-<commit>.zip` and `azerpg-linux-<commit>.tar.gz`. The check takes the commit from these names and picks the file for the player's platform; a release with no file for it links to its release page. The `.aab` is never offered.
- **Warn about a database upgrade.** When the database `schemaVersion` or the bundle format changes, add a line to the release notes that starts with `Database upgrade:`, for example `Database upgrade: back up before installing.` The update dialog looks for such a line (any case) and warns the player to back up, with a button to the backup. Without it there is no warning.
- **The empty channel.** A build made with an empty channel never checks. A Google Play build is made that way, since Play updates the app.

## When the Windows integration tests are blocked

`tools/check.ps1 -Release` runs them from the build folder (`C:\azerpg-build` by default). Endpoint
security on the release computer may block their Debug build (#1019): the tests have exited with
225, Windows' code for a file blocked as a virus or unwanted software, and the CMake `INSTALL` step
has failed with "Permission denied" copying a plugin DLL into `runner/Debug`. Ask whoever manages
the security software to check its quarantine and allow the build folder; do not work around it.
GitHub Actions runs only the format, analysis and unit tests: builds and the Windows integration tests
run on the release computer.
While the run is blocked, the Windows integration tests are not run at all. Build the release with
`pwsh tools/check.ps1 -Release -SkipIntegrationTests`, which leaves them out, lists them as skipped
in its summary and goes on to the Android and Linux builds. The release notes must list the Windows
integration tests under **Not tested**. Leave the switch out once #1019 is closed.

## Release checks

- **First session.** Run the offline integration tests on a desktop build (`flutter test integration_test -d windows`; see [platform-support.md](../platform-support.md)). They cover first launch, an offline campaign, a turn interrupted and recovered across a relaunch, and a snapshot restore, with no credentials and no network. If they are blocked, see [above](#when-the-windows-integration-tests-are-blocked).
- **Upgrade fixtures.** Add the release candidate's device database and campaign export to `fixtures/upgrade`; the upgrade tests check that data from every earlier fixture still loads, restores and plays (see [its README](../../fixtures/upgrade/README.md)).

## Before publishing: write the what's-new lines

Every release needs its lines in `client/assets/whats_new/whats_new.json` before the build is made (#937). Players see them as a card on the home screen after they update, and under **Settings › What's new**.

1. Bump the version in `client/pubspec.yaml` and `client/lib/services/app_build.dart` (a test keeps them equal).
2. Add a release at the top of `whats_new.json`: `version` (the same number), and **three or more `lines`** in plain words for a player, each under 160 characters. Three to five suit most releases; a large release takes as many as it needs, and the menu scrolls past the card. Say what changed for them, not what the code did. Leave out fixes nobody would notice.
3. If the release moved or added a menu item, list its id in `newDots` (see `NewDotIds` in `client/lib/screens/widgets/new_dot.dart`; add the id there and show a `NewDot` on the item). The item then carries a New dot until it is opened once. Menu merges (#938) should do this for every entry they move.
4. Run `pwsh tools/check.ps1`. `test/whats_new_test.dart` fails when the current version has no lines, or fewer than three of them.

The card is not shown on a first install, and a player who updates across several versions sees only the newest lines; **Settings › What's new** keeps the last five.

## Before a pilot installs an update

Ask each pilot to export all their campaigns before installing a new build: turn on **Advanced features** on **Settings**, then **Resume campaign** → **Export all campaigns**. Keep the file somewhere outside the app, such as Downloads or cloud storage.

That export is the rollback's safety net. The previous build can always import it, because it wrote it. A file exported by a newer build may be in a format the previous build refuses (see [Portable bundle](../architecture/portable-bundle.md)).

## Rolling back

### Decide which path applies

Compare the bad release with the one you are returning to:

- **Same `schemaVersion` and bundle format:** the previous build reads everything the bad one wrote. Use [Reinstall over the data](#reinstall-over-the-data).
- **Either one is higher in the bad release:** the previous build cannot safely open the newer database. A build that has #311 refuses it: it shows "Your saved data comes from a newer version of AzeRPG" and leaves the data unchanged. Builds from before #311 open it without a warning and may drop what they do not know when they save. Use [Restore from an export](#restore-from-an-export).

When unsure, use [Restore from an export](#restore-from-an-export).

### Reinstall over the data

1. Ask pilots to export all campaigns from the bad build, if it still starts, as a further copy.
2. **Desktop:** quit the app. On Windows, run the previous release's installer: it installs over the bad build. With the zip, or on Linux, replace the app folder with the previous build. Then start it. The database stays in the app-support folder (see [platform-support.md](../platform-support.md)).
3. **Android:** Android refuses a lower version code over a higher one, so the previous APK or bundle cannot be installed over the bad one as it is. Build the previous release's tag again, `pwsh tools/check.ps1 -Release -SkipQuality -Ref <tag>`, which gives it a new, higher build number and the same key. For Google Play, build it with `-Play` in place of `-Release`, upload the bundle to the internal testing track and have pilots update from Play; for a direct install, install the new APK over the bad one. A Play install and a direct install are signed with different keys and cannot replace each other (see [Android release](android-release.md)).
4. Open **Continue** (**Resume campaign** with Advanced features on, or in a build before simple mode) and check that the campaigns and their latest turns are there.

### Restore from an export

1. If the bad build still starts, export all campaigns from it. Keep the file even if the previous build cannot import it: a fixed release can.
2. Remove the bad build and its data:
   - **Android:** uninstall the app. This deletes its campaigns and its stored OpenRouter key. When it is installed again, Android may restore the bad build's database from the player's Google backup (#251). If the previous build then says the saved data comes from a newer version, clear the app's storage (Settings → Apps → AzeRPG → Storage → Clear storage) before importing.
   - **Desktop:** quit the app, then move its app-support folder aside (do not delete it) and replace the app with the previous build.
3. Install and start the previous build.
4. Turn on **Advanced features** (on **Settings**, in a build that has it), then **Resume campaign** → **Import campaigns**: pick the export made before the update. Then try the export from step 1: if the previous build accepts it, it holds the newer turns too.
5. In direct mode, save the provider's key again on the **Providers** page, under **Tools**.
6. Open each campaign and check its turns, snapshots and outline.

Turns played on the bad build are lost if the previous build refuses its export. Tell pilots this before they roll back. Their export from the bad build, and the desktop folder moved aside, are kept for the fixed release to import.

### After a rollback

- Record what happened in the release's issue: the build, what went wrong, the path used, and whether any campaign lost turns.
- Fix forward. The fixed release must open the bad release's database and import its exports, so no pilot is left with data only a broken build can read. Add the bad release's database and export to `fixtures/upgrade` (see its [README](../../fixtures/upgrade/README.md)).

## Rehearsal

The rollback steps above have not been rehearsed on a device. Before the first pilot release, run [Restore from an export](#restore-from-an-export) on one Android device and one desktop, with a campaign that has several turns and a snapshot. Record the builds used and the result here.

The parts the tests already cover: exports import with their turns, snapshots and engine state, and data saved by every earlier release loads in the current one (`client/test/upgrade_fixtures_test.dart`, `client/test/campaign_portability_test.dart`).
