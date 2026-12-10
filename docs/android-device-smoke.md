# Android standalone smoke procedure

This is the device-level check for issues #89 and #368. Run it on a physical Android device
with the release APK that `tools/check.ps1 -Release` writes to `C:\azerpg-build\artifacts`. The
file is `azerpg-android-<commit>.apk`, and it is a `direct` build.

```bash
adb install -r azerpg-android-<commit>.apk
adb shell pm clear com.example.azerpg_client
adb shell am start -n com.example.azerpg_client/.MainActivity
```

The app is listed as **AzeRPG** in the launcher and in Android's app list (#368).

Verify, with networking disabled:

1. The app launches to the AzeRPG campaign shell.
2. **New campaign → Import character card** opens the Android document picker.
3. Selecting a JSON or Markdown card returns to the app and displays import diagnostics.
4. **Campaign settings** can be saved, **Randomize settings** proposes reviewable settings from a
   seed with networking off, and the deterministic randomizer can generate a card.

Then turn networking on:

5. Open **OpenRouter settings**, enter your own OpenRouter key, choose **Save key**, then
   **Test connection**. The test succeeds.
6. Start a campaign and play one turn. The narration streams in and the turn completes (#368).
   Use a low-cost model.
7. Force-stop the app, relaunch it, and use **Resume campaign**.
8. The saved turn, recap, and recovery state remain available.

With an offline test build (`-ProviderMode offline`, `azerpg-android-offline-<commit>.apk`) skip
step 5: step 6 plays a placeholder turn and needs no network.

The expected permission model is the Android system document-picker grant for the selected
file only. AzeRPG does not request broad external-storage permission. Its only permission is
`INTERNET`, for OpenRouter. A turn that fails with `provider_network` ("Unable to reach
OpenRouter") on a working connection means the build has no network access. Provider failures, reconnects and interrupted-turn recovery are checked on a desktop build with
[the release recovery smoke procedure](operations/release-recovery-smoke.md). If a device test fails,
capture `adb logcat -s flutter` and the app's request ID/error message without recording card
contents or credentials.
