# AzeRPG

AzeRPG is an Android-first, AI-directed tabletop roleplaying app. The Flutter app runs its campaign engine on the device, and plays offline or with models reached through OpenRouter with the player's own key. The engine adds SX-5 roleplay context, adaptive campaign planning, D&D-style narrative mechanics and persistent NPC continuity.

## Current status

The client plays complete campaigns with local storage on Android and Windows, running the campaign engine on the device ([ADR-009](docs/decisions/ADR-009-engine-on-device.md)). Every distribution is standalone: it ships with everything it needs, and no AzeRPG server is needed to play ([ADR-010](docs/decisions/ADR-010-standalone-distributions.md)). The web build is dropped, and the Python backend it was ported from was removed in #304; it is in the git history before that. Linux builds but is not yet validated, and the macOS build is deprecated for now (#315); see [docs/platform-support.md](docs/platform-support.md).

GitHub Actions is turned off. Checks and release builds run on a developer's computer with `tools/check.ps1`; see [Local checks](#local-checks).

## Download

Android builds are signed with AzeRPG's release key. Pilots install the app from the Google Play internal testing track. APKs for direct installs are published on the [Releases page](https://github.com/mthous72/AzeRPG/releases); a direct install and a Play install cannot update each other. Builds from before #251 (`com.example.azerpg_client`) are a separate app: export your campaigns there and import them into the new one.

`tools/check.ps1 -Release` builds Windows as a zip and an installer (see [Local checks](#local-checks)). The installer installs for the current user into `%LOCALAPPDATA%\Programs\AzeRPG` without admin rights, adds a Start menu shortcut (and a desktop one if you choose), installs over any earlier or later version, and leaves your campaigns in place when uninstalled. Both carry the Visual C++ runtime, so they start on a PC without it.

Release builds play through a free AI provider with your own key: OpenRouter unless you choose another. Every key lives on one page, **Providers**, under **Tools** on the home screen (on the home screen itself too with Advanced features on): pick a provider, get a key from its site, paste it there, and mark the provider **Use for stories**. With no key saved for that provider, **New campaign** shows the same page first (**Connect a provider**), then goes straight on to creation. If the key goes missing later, the play screen says so and links to **Providers**.

## Features

**Play**

- Two provider modes:
  - **offline:** local, deterministic placeholder turns with no network, for tests and development;
  - **direct:** the device streams from OpenRouter with the player's key, and its own campaign engine checks and applies what the model proposes.
- A session cost estimate at the top of the play screen in direct mode: what the turns played since the screen opened have cost, as OpenRouter reported it for the model each request used, with the requests, tokens and model. Your OpenRouter activity page has the amounts billed.
- Streamed turns with interrupted-turn recovery: a retry reuses the turn ID and never generates or bills a turn twice.
- Resume a campaign with its history and recap, and restore it to an earlier snapshot.
- Campaign outlines of acts, scenes and beats: generate one from a brief (written by a model in direct mode), edit its beats, and approve it. The approved outline's current scene and beat guide each turn and show on the play screen.
- Two play styles, chosen per campaign and changeable from the play screen:
  - **Rules** (the default): D&D-style checks, hit points and conditions;
  - **Narrative:** no dice, hit points or conditions, and no rules text in the prompt. Characters need no game statistics.
- Two campaign types:
  - **Adventure;**
  - **Relationship:** the outline follows a relationship arc, the NPC is played as a person with their own feelings, and the play screen says in plain words how the relationship is going and how the last turn moved it. Milestones are recorded in the journal.
- One player character, a primary NPC, and up to 6 more NPCs, managed from the play screen's **Campaign NPCs**. A campaign made from cards in simple mode may start with no NPC, or with up to 6, the first being the primary NPC; in simple mode, **Campaign NPCs** adds more NPC cards during play, up to 6 NPCs counting the primary NPC. A character's role comes from the slot it fills.
- Character cards from JSON, Markdown or PNG (`chara`/`ccv3`), with diagnostics and approval-based repair, and a full character editor. There's also a deterministic character randomizer.
- Content limits: romance on or off, how far romantic scenes may go, themes to avoid, and how the NPC handles a crossed limit. They are sent as protected instructions that campaign instructions cannot override, and romantic content is only ever between adult characters.
- **Simple mode** by default: import your cards and play. **Tools › Advanced features** brings back every other feature ([ADR-013](docs/decisions/ADR-013-simple-mode.md)).
- **Director mode**, off by default for each campaign, reveals the director's private notes on the outline, NPC state and journal. These are spoilers.
- Export campaigns to a portable bundle and import them on another device, replacing, merging or keeping both copies.
- **Tools › Back up everything** and **Restore from backup**, in simple mode too: one file with every campaign, library character and setting worth keeping, never your keys.
- A journal of the campaign's turns, checks and milestones.
- Campaign settings: story and tone, world rules, custom instructions, content boundaries and model settings.
  - **Randomize settings** proposes a premise and hook, tone and pacing, and world rules from a reusable seed. The proposal can be reviewed, edited, undone, and is never applied before the player chooses.
  - It skips anything that touches the player's content boundaries.
  - **Choose model** picks the model from OpenRouter's list once a key is saved. The list can be searched, and shows each model's input and output price per million tokens, its context length, and "Free" where it applies. It's kept on the device, with **Refresh list** to fetch it again. Offline builds make no request and keep a typed model field.
  - Under the chosen model is a rough cost per turn: about 4,000 prompt tokens plus the campaign's maximum output tokens. Models at $0.05 or more a turn are flagged as expensive, not hidden. A model that OpenRouter no longer lists is kept and marked "Not in OpenRouter's current list".
  - A campaign's model, temperature and maximum output tokens can be changed from the play screen's **Model** button. The change applies from its next turn and is recorded in Turn events.

**Campaign engine**

- Typed campaign, character, NPC, Act, Scene, Beat, Turn and Snapshot models.
- Outline generation in guided, freeform and "surprise me" modes. Versioned outline drafts refuse to overwrite one another.
- Beat transitions, parent and consequence beats, and validated status changes.
- Deterministic D&D-style narrative checks with advantage and disadvantage. Bounded HP, damage, healing, conditions and a mechanical audit history.
- Primary-NPC state: memories, emotions, goals and relationships (from -1.0 to 1.0).
- Campaign facts: memories, relationships and world facts recorded from turns for the player character, NPCs or the world, each visible to the player or to the director only.
  - The model proposes changes as structured output, and the engine validates them before applying them (ADR-003).
- Role-separated prompts: protected engine, rules and safety layers go in the system message, and campaign context goes in user messages (ADR-006).
- Session recaps and journal entries with privacy filtering.
- A versioned device database that upgrades existing campaigns on startup, tested against data saved by earlier builds (`fixtures/upgrade`). A database written by a newer build is refused, not downgraded, and the app says to install that version again.
- Portable bundle format v2, which carries each campaign's engine state (outlines, NPC state, mechanical state and journal). Format 1 bundles still import.

**Operations**

- Structured, redacted JSON logs: one event per turn, with a stable failure category and the turn's request ID.
- Player-facing errors that say what to do next.
- **Crash reports** and **Turn events** screens under **Tools** on the home screen with Advanced features on, to read and copy what the device kept for a problem report.
- Credential-boundary tests prove the OpenRouter key never reaches databases, logs, exceptions, stream events or responses.
- A release recovery smoke procedure against a fake OpenRouter that fails on purpose (`tools/fake_openrouter.py`).

## Architecture

- `client/lib/engine`: the campaign engine in pure Dart, held to the results in `fixtures/engine`
- `client/lib/screens`: Flutter screens; `client/lib/services`: storage, providers, streaming and diagnostics
- `fixtures/`: engine cases, character cards and data saved by earlier builds
- `tools/check.ps1`: the local quality gate and release builds; `tools/windows_installer.iss`: the Windows installer (Inno Setup 6); `tools/build_linux.sh`: the Linux build in WSL
- `tools/fake_openrouter.py`: a fake OpenRouter for the release recovery smoke run
- `docs/`: decisions (`decisions/`), operations (`operations/`) and platform support

## Development and testing

```bash
cd client
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter run -d windows --dart-define=AZERPG_PROVIDER_MODE=direct   # or -d linux, or an Android device; a debug run is offline without the define
```

Run `flutter pub get` before `dart format`: the format check depends on the SDK version in `pubspec.yaml`.

### Local checks

GitHub Actions is turned off, so checks and release builds run on a developer's computer with `tools/check.ps1` (PowerShell 7):

```powershell
pwsh tools/check.ps1            # quality gate: pub get, format, analyze, test
pwsh tools/check.ps1 -Release   # the gate, then the Windows, Android and Linux release builds
pwsh tools/check.ps1 -NoWait    # the gate, but fail at once if another gate is running
```

- **Quality gate:** what the `quality` workflow ran on every pull request. It stops at the first failure and ends with a table of the steps. Run it before merging, and say in the pull request what ran. Only one gate runs at a time on a computer, across all clones and worktrees (#645): several at once slow the SQLite tests until they time out. A second gate prints "Waiting for another quality gate to finish" with the folder and start time of the one running, repeats it every minute, and starts when that one ends, however it ends. `-NoWait` fails at once instead, naming that folder. `-Release` builds take the same lock.
- **Release builds:** built from a commit (`-Ref`, default `HEAD`) in a separate worktree, `C:\azerpg-build` (`-BuildRoot`), so your checkout is not touched and uncommitted changes are not built. Windows is built, zipped and packaged as an installer (with Inno Setup 6, if installed) and its integration tests run; then the Android app bundle and APK, signed with the release key and given a rising build number (see [Android release](docs/operations/android-release.md)); then Linux inside WSL. Each build is copied to `C:\azerpg-build\artifacts` with the commit's short hash in its name, and earlier builds stay there. The Linux build is skipped with a warning when WSL cannot start; pass `-RequireLinux` to make that a failure.
- **Pre-push hook:** run `git config core.hooksPath tools/git-hooks` once per clone, and `git push` runs the quality gate first. It is skipped, without waiting for the lock, when every commit being pushed has a tree that already passed it; the gate keeps the last 10 trees it passed. A pushed commit that is the one checked out runs the gate. Any other pushed commit that has not passed fails the push, since the gate can only test the checkout: check out that branch and run `pwsh tools/check.ps1`, or push from it. A pass is recorded only when the checkout has no uncommitted changes and no untracked files outside `.gitignore` (#592); with them, the gate still runs and the push goes ahead if it passes, but the next push runs it again.

The release builds need the Windows prerequisites in [docs/platform-support.md](docs/platform-support.md#desktop-builds), the Android SDK (Android Studio), and for Linux a WSL distro with its own Linux install of Flutter (the Windows one, reached through `/mnt/c`, cannot build Linux) and the packages listed in `tools/build_linux.sh`. For Ubuntu:

```bash
sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev git curl unzip xz-utils
git clone --depth 1 --branch 3.50.2 https://github.com/flutter/flutter.git ~/flutter
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.profile
```

`tools/build_linux.sh` stops with a message naming what is missing. The workflows in `.github/workflows/` are kept for reference and are not run.

The provider mode is set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`:

| Mode | Campaigns, characters and turns | Turns come from | Builds |
|---|---|---|---|
| `offline` | The local database | Placeholder text from deterministic local generation; no network. Default for debug builds: `flutter run`, `flutter test` and the integration tests | Android, desktop |
| `direct` | The local database | The campaign's provider (OpenRouter unless another is chosen), using the key saved on the **Providers** page, through the engine on the device. Default for release and profile builds | Android, desktop |

With no define, the build type decides (#438). Pass `--dart-define=AZERPG_PROVIDER_MODE=offline` for an offline release build (what `-ProviderMode offline` does) or `=direct` to play from a debug run.

`tools/check.ps1 -Release` builds in `direct` mode, passing the define explicitly; `-ProviderMode offline` builds the offline test build, whose files are named with `-offline`. In `direct` mode, while the provider used for stories has no key, **New campaign** shows the Providers page first (**Connect a provider**). If the key is missing later, the play screen says the campaign's provider has no key, links to **Providers** and disables sending. An `offline` build says on the play screen that its turns are placeholder text.

In `direct` mode each turn also carries the SX-5 framework. Set `--dart-define=AZERPG_SX5_SOURCE_URL=<url>` and `--dart-define=AZERPG_SX5_SHA256=<hex>` to have the client download it once, check its hash and cache it; without them the short built-in framework is used. Set `--dart-define=AZERPG_OPENROUTER_BASE_URL=<url>` to point a build at another OpenRouter-compatible endpoint, such as the fake in `tools/`.

Every build keeps its campaigns on the device ([ADR-010](docs/decisions/ADR-010-standalone-distributions.md)); any other mode name is read as `offline`. Desktop keeps its database in the app-support folder, and Android in app-private storage. See [docs/platform-support.md](docs/platform-support.md).

Play a campaign from **New campaign** or **Continue** (**Resume campaign** with Advanced features on) on the home screen.

## Diagnostics

The app's logs are JSON lines with a level, a logger and, for a turn, its request ID.

- **Never logged:** keys, `Authorization` values, prompts, player input, generated text and game state.
- **Turn events:** the app logs one `turn_stream` event per turn, with the request ID, a failure category and the attempt number. It keeps the latest 100 on the device: **Turn events**, under **Tools** on the home screen with Advanced features on, lists them and copies them for a problem report.

When a turn fails, the player sees a message saying what to do next, followed by `(Request <id>)`. Include that ID when reporting a failure: it finds the log line for the turn.

[docs/operations/observability.md](docs/operations/observability.md) lists the events, fields and error codes, plus an operator review checklist. [docs/operations/release-recovery-smoke.md](docs/operations/release-recovery-smoke.md) covers provider failures and recovery, including the device-run procedure for release builds. [docs/operations/release-and-rollback.md](docs/operations/release-and-rollback.md) covers how pilots report problems and how to roll back a bad release.

## Security

Players supply their own OpenRouter key (ADR-007). The app keeps it in encrypted platform secure storage and sends it only to OpenRouter. Never commit keys, private campaign data or unlicensed content, and never put a player's key in build configuration.

## Credits

[CREDITS.md](CREDITS.md) lists the bundled fonts and their licenses, and links to the art credits.

## Roadmap

[docs/roadmap.md](docs/roadmap.md) has the milestones and the order of the remaining work.

- The Android internal testing release and the MVP pilot
- A storybook look for every screen (M7)
- A campaign map that builds itself from play (M8)
- Characters, Journal and Play hub screens
- Fuller state tracking for the additional NPCs
- Avatar-based character interaction and richer scene presentation
- Advanced tactical combat, multiplayer and public campaign sharing
