# Release notes for 0.9.1

Published on 2026-12-30 as the GitHub release
[`main-pre.20`](https://github.com/mthous72/AzeRPG/releases/tag/main-pre.20), from `main` at 63a9c72.
The text under the line is what was published. See
[Publishing a release](release-and-rollback.md#publishing-a-release-the-update-check-can-read).

---

AzeRPG 0.9.1, a pre-release build of `main` at `63a9c72`.

**New since 0.9.0 (main-pre.19)**

- **Fixed:** on a phone, the What's New card no longer keeps every swipe, so **Got it** and the menu are in reach again.
- **Fixed:** the starter quest characters have ages, so Romance can be chosen in a new Harbour Lights story. In a quest started earlier, add each character's age on their card first.

No database or export format change since 0.9.0.

**Which file**

- Android phone: `azerpg-android-63a9c72.apk` (arm64, which nearly every phone needs). It installs over 0.9.0 or 0.5.4.
- Windows: `azerpg-windows-setup-63a9c72.exe`, or the `.zip`. Linux: the `.tar.gz`.

Coming from 0.5.4: export your campaigns first (Settings › Advanced features, then Resume campaign › Export all campaigns). The database is upgraded and 0.5.4 cannot open it afterwards. See the 0.9.0 release notes.

Database upgrade: back up before installing, if you are coming from 0.5.4.

Not on Google Play.

**Not tested**

- The Windows integration tests: they are still blocked by the security software on the release computer (#1019), so they did not run.
- 0.9.1 on Windows and Linux.
