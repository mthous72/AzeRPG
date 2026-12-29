# Android release

The Android app is `io.github.mthous72.azerpg` (#251). This page covers the release signing key,
the build number, Google Play's internal testing track and the check that an update keeps a
player's campaigns. [release-and-rollback.md](release-and-rollback.md) covers problem reports and
rollback, and [android-device-smoke.md](../android-device-smoke.md) the device checks.

**Google Play (#251):** the hold was lifted on 2026-12-26. AzeRPG is not published there yet and
nothing is uploaded. Only `tools/check.ps1 -Play` makes a bundle for it (see
[Google Play build](#google-play-build)).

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

`tools/check.ps1 -Release` and `-Play` refuse to build without the file and sign the APK and the
Play bundle with it. Without the file, `flutter build`/`flutter run --release` on another computer sign with
the debug key and print a warning; those builds are for testing only.

## Build number

Play refuses an upload whose version code is not higher than every earlier one. `-Release` and `-Play` set
the version code to the UTC build time as `yyDDDHHmm` (year, day of year, hour, minute; for
example `263441530` is 15:30 UTC on 10 December 2026), so builds from `main` and from
`release/pilot` both rise. Two builds in the same minute get the same number; pass
`-BuildNumber` to choose one. The version name is `version` in `client/pubspec.yaml`. The step's note
in the summary table shows the number.

## Google Play build

`pwsh tools/check.ps1 -Play` builds `azerpg-play-<commit>.aab`, and no other app. It differs from
the direct downloads:

- **No Explicit mode** (`AZERPG_EXPLICIT_MODE=false`): the code in `client/lib/explicit/` is not
  compiled in. A campaign that has it on plays with the default limits.
- **No Suggestive romance.** Romance can be on or off, and always fades to black. A campaign set to
  Suggestive, or from before content limits, plays so too.
- **No update check and no releases link**, since Play updates the app. The link to the source code
  stays on the Credits and licenses screen, as the AGPL asks for an offer of the source.
- **A shorter provider list and What's New**, without models and providers named as unfiltered and
  the lines about Explicit mode. `client/tool/play_build/prepare_assets.dart` cuts them down in the
  build worktree. Models named so are also left out of the live lists that OpenRouter and the
  other providers send. A model ID the player types in themselves is not checked.
- **No sexual content**, whoever is in the scene. The app checks the player's input before
  it is sent, every reply before it is used, and every card, lorebook and campaign that is imported,
  typed in or filled in by a model before it is saved: see
  [the sexual content check](../architecture/prompt-assembly.md#the-sexual-content-check).
- **Portraits are checked on the device** (#1372, [ADR-029](../decisions/ADR-029-portrait-check.md)).
  `prepare_assets.dart` downloads the model's weights (366 MB) from Hugging Face and makes them
  smaller, so this build needs the network, and the bundle is about 94 MB larger. To run the check on a folder of pictures, see
  `client/tool/measure/portrait_check_test.dart`.

- **Created portraits** (#1395, [ADR-030](../decisions/ADR-030-created-portraits.md)): a sexual prompt is
  not sent, and the picture goes through the same check before it is shown.

The suite runs as that build, without the tests tagged `explicit-mode`. Then
`client/tool/play_build/check_bundle.dart` searches the finished bundle for the text such a build
may not hold and for the portrait model it must hold, and the bundle is copied to `artifacts` only
when nothing is wrong. A plain `flutter build appbundle` does none of this, so never upload one.
`-Release` makes no bundle.

## APK size

`tools/check.ps1 -Release` builds one APK per ABI (`--split-per-abi`) with compressed native
libraries (`useLegacyPackaging` in `client/android/app/build.gradle.kts`), and leaves out the unused
`libsherpa-onnx-cxx-api.so`. Measured on 2026-12-17: the universal APK was 150.5 MB; the per-ABI
APKs are about 24 MB (arm64-v8a 24.3, armeabi-v7a 23.2, x86_64 25.7). The arm64 APK keeps the name
`azerpg-android-<commit>.apk`; the others add `.armeabi-v7a` or `.x86_64`. The dot matters: a release lists its files by name, and builds before #1015 offer the first `.apk`, which must be the arm64 one. Compressed libraries are
extracted at install, so the app takes about 55 MB on the phone besides the APK.

## Play and direct installs (#251)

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

## Play Console checklist (owner, #251)

The report Worker is deployed and its address is the app's default
([tools/report_worker](../../tools/report_worker/README.md)): Google Play requires that a reply can
be reported from inside the app (#656), and the bundle check refuses a bundle without the address.
Build with `tools/check.ps1 -Play`.

In this order, with a tick and date when done:

1. [ ] Create the app in Play Console: name AzeRPG, app (not game) or game as the owner chooses,
   free.
2. [ ] App content: privacy policy URL (the owner writes and publishes it), ads (none), app
   access (play needs the player's own provider key; offline features need nothing), content
   rating questionnaire, target audience, Data safety form. Facts for the form:
   - The developer collects only the reports players choose to send (#656): the reason, an optional
     note, the reply's text if the player includes it, the app version, the kind of device, and the
     provider and model. They are sent over https, kept in the developer's Cloudflare database and
     deleted after 90 days. No name, account or address is kept with them. The privacy policy must
     say this.
   - Campaigns, crash reports, turn events and the usage log stay on the device, and keys are in
     the device's secure storage.
   - Playing sends the prompt, which holds story and character text, to the provider the campaign
     uses with the player's own key: OpenRouter, a paid provider (Anthropic, OpenAI, xAI), a
     catalog provider or the player's own server. A custom server may be reached over plain http.
   - **Create portrait** (#1395) sends the last two turns to the campaign's text provider, which describes
     the scene. It sends the prompt, which describes the character and that scene, to OpenRouter and the
     image model's maker (Meta or Black Forest Labs) with the player's own key, and the character's
     current portrait when the player turns that on. A report of a created picture holds the prompt only
     if the player includes it.
   - Read aloud with a cloud voice sends the passage to Gemini or ElevenLabs, or to the player's
     own speech server. Device and on-device voices send nothing.
   - Downloads the player asks for: the Kokoro voice and the memory model (Hugging Face), and a
     character card from a link (the linked site).
   - The Play build has no update check, so it does not contact GitHub.
   - The campaign database is included in Android backup to the player's Google account.
   - Uninstalling deletes all app data.
3. [ ] Test and release → Internal testing → create a release. Accept Play App Signing (Google
   generates and keeps the app signing key). Upload `azerpg-play-<commit>.aab` from
   `C:\azerpg-build\artifacts`. Release notes: the commit.
4. [ ] Testers: create an email list, add the testers, copy the opt-in link and send it to them.
5. [ ] Record here: the date, the first build number, and the SHA-256 fingerprints of the upload
   and app signing certificates (App integrity → App signing; they are not secret).

| Item | Value |
| --- | --- |
| First internal release (date) | |
| First build number | |
| Upload certificate SHA-256 | |
| App signing certificate SHA-256 | |

## Upgrade check (#251)

After the first internal release is installed on a device and has a campaign with turns: build
again (`-Play`, later build number), upload the new bundle to the same track, update the app
from Play on the device, and check the campaign and its turns are there.
