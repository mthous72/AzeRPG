# Android release

The Android app is `io.github.mthous72.azerpg` (#251). This page covers the release signing key,
the build number, Google Play's internal testing track and the check that an update keeps a
player's campaigns. [release-and-rollback.md](release-and-rollback.md) covers problem reports and
rollback, and [android-device-smoke.md](../android-device-smoke.md) the device checks.

**Google Play is on hold (#251).** AzeRPG is not published there and nothing is uploaded. The Play
parts of this page (the Play Console checklist, the testing track and the upgrade check) are kept
for when the hold is lifted.

## Signing key

Google Play App Signing keeps the key that signs what players install; the key made here is the
**upload key**, which signs what `tools/check.ps1 -Release` builds. Make it once, on the computer
that builds releases, outside every checkout:

```powershell
New-Item -ItemType Directory -Force "$HOME\.azerpg" | Out-Null
keytool -genkeypair -v -keystore "$HOME\.azerpg\azerpg-upload.jks" -storetype PKCS12 -alias azerpg-upload -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=AzeRPG upload key"
```

keytool asks for a password twice; type it there, never on the command line. (`keytool` comes
with a JDK; if it is not on the PATH, run `flutter doctor -v` and use the `keytool.exe` next to
the "Java binary" it lists.) Then create `%USERPROFILE%\.azerpg\android-key.properties` in
Notepad:

```
storeFile=azerpg-upload.jks
storePassword=<the password>
keyAlias=azerpg-upload
keyPassword=<the same password>
```

`storeFile` is relative to the properties file; for another location use an absolute path with
forward slashes (`\` is an escape in this format). The key password is the store password,
because PKCS12 keystores have one. To keep the files somewhere else, set the user environment
variable `AZERPG_ANDROID_KEY_PROPERTIES` to the properties file's full path; a build then fails
if that file is missing.

Never put the keystore or the properties file in a repository, a synced checkout or a shared
drive, and never paste the password into chat, an issue or a commit. The repository ignores
`*.jks`, `*.keystore` and `*key.properties`.

## Keeping the key

Store a copy of `azerpg-upload.jks` and its password together in a password manager (or an
encrypted offline backup). If the upload key is lost or leaks, Play can register a new one after
a request from the Play Console account owner (Play Console → Test and release → App integrity →
App signing → Request upload key reset); the app keeps its identity and players keep their data.

## What builds use it

`tools/check.ps1 -Release` refuses to build without the file and signs the bundle and the APK
with it. Without the file, `flutter build`/`flutter run --release` on another computer sign with
the debug key and print a warning; those builds are for testing only.

## Build number

Play refuses an upload whose version code is not higher than every earlier one. `-Release` sets
the version code to the UTC build time as `yyDDDHHmm` (year, day of year, hour, minute; for
example `263441530` is 15:30 UTC on 10 December 2026), so builds from `main` and from
`release/pilot` both rise. Two builds in the same minute get the same number; pass
`-BuildNumber` to choose one. The version name is `version` in `client/pubspec.yaml`. The step's note
in the summary table shows the number.

## APK size

`tools/check.ps1 -Release` builds one APK per ABI (`--split-per-abi`) with compressed native
libraries (`useLegacyPackaging` in `client/android/app/build.gradle.kts`), and leaves out the unused
`libsherpa-onnx-cxx-api.so`. Measured on 2026-12-17: the universal APK was 150.5 MB; the per-ABI
APKs are about 24 MB (arm64-v8a 24.3, armeabi-v7a 23.2, x86_64 25.7). The arm64 APK keeps the name
`azerpg-android-<commit>.apk`; the others add `.armeabi-v7a` or `.x86_64`. The dot matters: a release lists its files by name, and builds before #1015 offer the first `.apk`, which must be the arm64 one. Compressed libraries are
extracted at install, so the app takes about 55 MB on the phone besides the APK.

## Play and direct installs (Play on hold, #251)

Play installs are signed with Google's app signing key; APKs from `check.ps1` with the upload
key. Android refuses to install one over the other, and refuses a lower version code over a
higher one. A player uses one channel; pilots use the internal testing track. Installs of the old
`com.example.azerpg_client` builds are a different app: export all campaigns there
(**Resume campaign → Export all campaigns**), import them in the new app, then uninstall the old
one.

## Automatic backup

Android backs up the campaign database to the player's Google account and restores it when the
app is installed again; the OpenRouter key is never backed up
(`client/android/app/src/main/res/xml/`). It runs only when the player has Google backup turned
on. Backup is limited to 25 MB per app; a larger database is not backed up, and the player's
own backups (**Tools › Back up everything**, #560, in both modes) and exports are the safety
net.

## Play Console checklist (owner, on hold, #251)

Before any upload, note that `tools/check.ps1 -Release` builds the bundle like the direct-install
APKs: with the update check on (pass `-UpdateChannel ''` to leave it out) and with Explicit mode in
(it has no switch for `AZERPG_EXPLICIT_MODE=false`).

In this order, with a tick and date when done:

1. [ ] Create the app in Play Console: name AzeRPG, app (not game) or game as the owner chooses,
   free.
2. [ ] App content: privacy policy URL (the owner writes and publishes it), ads (none), app
   access (play needs the player's own provider key; offline features need nothing), content
   rating questionnaire, target audience, Data safety form. Facts for the form:
   - The developer collects no data. Campaigns, crash reports, turn events and the usage log stay
     on the device, and keys are in the device's secure storage.
   - Playing sends the prompt, which holds story and character text, to the provider the campaign
     uses with the player's own key: OpenRouter, a paid provider (Anthropic, OpenAI, xAI), a
     catalog provider or the player's own server. A custom server may be reached over plain http.
   - Read aloud with a cloud voice sends the passage to Gemini or ElevenLabs, or to the player's
     own speech server. Device and on-device voices send nothing.
   - Downloads the player asks for: the Kokoro voice and the memory model (Hugging Face), and a
     character card from a link (the linked site).
   - With an update channel set, the app asks GitHub's public release list for newer builds.
   - The campaign database is included in Android backup to the player's Google account.
   - Uninstalling deletes all app data.
3. [ ] Test and release → Internal testing → create a release. Accept Play App Signing (Google
   generates and keeps the app signing key). Upload `azerpg-android-<commit>.aab` from
   `C:\azerpg-build\artifacts` (never an `-offline-` bundle). Release notes: the commit.
4. [ ] Testers: create an email list, add the testers, copy the opt-in link and send it to them.
5. [ ] Record here: the date, the first build number, and the SHA-256 fingerprints of the upload
   and app signing certificates (App integrity → App signing; they are not secret).

| Item | Value |
| --- | --- |
| First internal release (date) | |
| First build number | |
| Upload certificate SHA-256 | |
| App signing certificate SHA-256 | |

## Upgrade check (on hold, #251)

After the first internal release is installed on a device and has a campaign with turns: build
again (`-Release`, later build number), upload the new bundle to the same track, update the app
from Play on the device, and check the campaign and its turns are there.
