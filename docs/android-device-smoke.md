# Android standalone smoke procedure

This is the device-level check for issues #89, #368 and #251. Run it on a physical Android
device with a release build of the app, `io.github.mthous72.azerpg`:

- **From the internal testing track** (how pilots install it, and what #251 checks): open the
  testers' opt-in link on the device's Google account and install AzeRPG from Google Play.
- **Directly:** install the APK that `tools/check.ps1 -Release` writes to
  `C:\azerpg-build\artifacts`, `azerpg-android-<commit>.apk`. Uninstall a Play install first:
  Android refuses an APK signed with another key.

```bash
adb install -r azerpg-android-<commit>.apk   # direct installs only
adb shell pm clear io.github.mthous72.azerpg
adb shell am start -n io.github.mthous72.azerpg/.MainActivity
```

The app is listed as **AzeRPG** with the book icon in the launcher and in Android's app list.
Record the device, its Android version and the build number (Settings → Apps → AzeRPG).

Verify, with networking disabled:

1. The app launches to the AzeRPG campaign shell.
2. With no key saved, **New campaign** first shows **Connect a provider**, the Providers page
   (#434, #449). Saving a key needs no network: open **OpenRouter** (or another provider), paste
   the key, choose **Save key**, then **Continue**. Then **Import**
   opens the Android document picker (Advanced off), or **Set up → Import character card** does
   (Advanced on).
3. Selecting a JSON or Markdown card returns to the app and shows the card's review (Advanced
   off) or import diagnostics (Advanced on).
4. (Advanced on) **Campaign settings** can be saved, **Randomize settings** proposes reviewable settings from a
   seed with networking off, and the deterministic randomizer can generate a card.

Then turn networking on:

5. Open **Providers** (under **Tools**; on the home too with Advanced on), open the provider
   marked **Used for stories** and choose **Test key**. The test succeeds.
6. Start a campaign and play one turn. The narration streams in and the turn completes (#368).
   Use a low-cost model.
7. Force-stop the app, relaunch it, and use **Continue** (Advanced off) or **Resume campaign**
   (Advanced on).
8. The saved turn, recap, and recovery state remain available.

With an offline test build (`-ProviderMode offline`, `azerpg-android-offline-<commit>.apk`),
**New campaign** goes straight to creation with no key step, and step 5 is skipped: step 6 plays
a placeholder turn and needs no network.

Then check that a restore brings back the campaigns but not the key (#251). Android 12 and later
use `res/xml/data_extraction_rules.xml`, Android 11 and older `res/xml/backup_rules.xml`; say
which the device used.

9. Check that backup is on: Settings → System → Backup (Google), for the device's account. Then
   back up now:

   ```bash
   adb shell bmgr enable true
   adb shell bmgr backupnow io.github.mthous72.azerpg
   ```

   It reports `Package io.github.mthous72.azerpg with result: Success`.
10. Uninstall the app (`adb uninstall io.github.mthous72.azerpg`), then install it again the same
    way as before. Android restores the backup during the install.
11. Open the app. **Continue** (Advanced off) or **Resume campaign** (Advanced on) lists the
    campaign with its turns. **Providers** (under **Tools**) shows **No key** for OpenRouter,
    and the play screen says the campaign has no OpenRouter key saved.
12. Save the key again and play one turn. `adb logcat -d | grep InvalidKeyException` prints
    nothing.

The expected permission model is the Android system document-picker grant for the selected
file only. AzeRPG does not request broad external-storage permission. Its only permission is
`INTERNET`, for OpenRouter. A turn that fails with `provider_network` ("Unable to reach
OpenRouter") on a working connection means the build has no network access. Provider failures, reconnects and interrupted-turn recovery are checked on a desktop build with
[the release recovery smoke procedure](operations/release-recovery-smoke.md). If a device test fails,
capture `adb logcat -s flutter` and the app's request ID/error message without recording card
contents or credentials.
