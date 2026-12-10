# Android standalone smoke procedure

This is the device-level check for issue #89. Run it on a physical Android device
with the release APK from the `azerpg-release-apk` CI artifact.

```bash
adb install -r app-release.apk
adb shell pm clear com.example.azerpg_client
adb shell am start -n com.example.azerpg_client/.MainActivity
```

Verify, with networking disabled or no backend configured:

1. The app launches to the AzeRPG campaign shell.
2. **New campaign → Import character card** opens the Android document picker.
3. Selecting a JSON or Markdown card returns to the app and displays import diagnostics.
4. **Campaign settings** can be saved, **Randomize settings** proposes reviewable settings from a
   seed with networking off, and the deterministic randomizer can generate a card.
5. Start an offline turn, force-stop the app, relaunch it, and use **Resume campaign**.
6. The saved turn, recap, and recovery state remain available.

The expected permission model is the Android system document-picker grant for the selected
file only. AzeRPG does not request broad external-storage permission. The Android app has no backend mode; provider failures, reconnects and interrupted-turn recovery
in backend mode are checked on the web build with
[the release recovery smoke procedure](operations/release-recovery-smoke.md). If a device test fails,
capture `adb logcat -s flutter` and the app's request ID/error message without recording card
contents or credentials.
