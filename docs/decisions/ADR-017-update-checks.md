# ADR-017: Checking GitHub for Newer Releases

## Status

Accepted (2026-12-16). Epic [#773](https://github.com/mthous72/AzeRPG/issues/773); issues
[#774](https://github.com/mthous72/AzeRPG/issues/774) (the service),
[#775](https://github.com/mthous72/AzeRPG/issues/775) (Check for updates),
[#776](https://github.com/mthous72/AzeRPG/issues/776) (the daily check) and
[#777](https://github.com/mthous72/AzeRPG/issues/777) (this record). Relates to
[ADR-010](ADR-010-standalone-distributions.md) (the standalone builds) and
[ADR-014](ADR-014-multiple-inference-providers.md) (keys go only to their own provider).

## Context

Players install AzeRPG from the GitHub Releases page, and nothing told them when a newer build
was out. Until now the app talked only to the providers the player chose (and, optionally, the
SX-5 download). An update check is a new outbound request, so it needs a decision of its own.

Every release so far is a pre-release, so GitHub's `/releases/latest`, which skips pre-releases,
cannot be used. `appVersion` stays `0.3.0` across releases, so version numbers cannot tell
builds apart; a build is told apart by its commit (`AZERPG_BUILD`).

## Decision

1. **The app contacts `api.github.com`, and only to read public release data.** It sends an
   unauthenticated `GET` for the repository's releases, and, when the newest one is not the
   running build, one for the comparison of the two commits. GitHub sees the device's IP address
   and a generic `User-Agent: AzeRPG`. No account, key, campaign, character or device identifier
   is sent. The keys in ADR-014 are untouched: no provider key is ever sent here.
2. **Channels.** A build knows its channel at build time (`--dart-define=AZERPG_UPDATE_CHANNEL`,
   `main-pre` by default through `tools/check.ps1 -Release -UpdateChannel`). It follows the newest
   published release whose tag starts with that prefix: `main-pre.N` from main, `pilot-N` for
   pilots. Test builds (`pr-…-dev.N`, `epic-…-dev.N`) and drafts are never offered.
3. **No check without a channel.** A development build, or a build with an empty channel, makes
   no request. A future Google Play build leaves the channel empty, because Play updates the
   app ([#251](https://github.com/mthous72/AzeRPG/issues/251), on hold).
4. **The download link is never built into the app.** Each check reads it from the newest
   release's files for the platform: on Android
   the `.apk` for the device's CPU type (`Build.SUPPORTED_ABIS`, never the `.aab`; the release
   page when none matches, [#1015](https://github.com/mthous72/AzeRPG/issues/1015)), the `-setup-`
   `.exe` and then the `.zip` on Windows, the `.tar.gz` on Linux. A link fixed at build time
   would point at the version the player already has. The one fixed link is the fallback,
   `https://github.com/mthous72/AzeRPG/releases` (`AZERPG_RELEASES_URL` overrides it at build
   time), shown in every state, also when the check fails.
5. **The app gives a link; it installs nothing.** Download opens the link in the browser or
   system, which downloads the file; the player installs it. The app has no installer
   permission and no updater to keep safe.
6. **A manual check and a daily check, the daily one on by default.** Tools › Check for updates
   (and the Credits page) checks on demand. With **Settings › Check for updates automatically**
   on, the app checks at most once a day, after the home screen shows and never blocking it. A
   failed check shows nothing and is tried again at the next launch. A banner offers the
   download; the player can skip a version or choose Later.
7. **What is saved:** the setting, the time of the last successful check and the skipped tag, in
   the device's settings. They are not in a campaign, a bundle or a backup.
8. **The release notes can warn about a database upgrade.** A line that starts with
   `Database upgrade:` makes the update dialog warn the player to back up first, with a button
   to the backup. See
   [release-and-rollback.md](../operations/release-and-rollback.md#publishing-a-release-the-update-check-can-read).

## Consequences

- GitHub, and anyone who can see the player's network traffic, can tell that this device runs
  AzeRPG and when it checks. Players who do not want that turn the daily check off and never
  press Check for updates; the app then makes no request to GitHub.
- GitHub's unauthenticated limit (60 requests an hour per IP address) applies. A limited check
  fails with a message and the releases page link.
- A release is offered the moment it is published. Publishing before every file is uploaded
  offers a download link to a missing file, so the release process publishes last.
- A build from another branch is told a release from main is available ("diverged"), because it
  is not a descendant of that release.

## Note (2026-12-24)

`appVersion` no longer stays at `0.3.0`: it is `0.5.3` at this date. Builds are still told apart by their commit.
