# AzeRPG

AzeRPG is an Android-first, AI-directed tabletop roleplaying app. The Flutter app runs its campaign engine on the device, and plays offline or with models reached through OpenRouter with the player's own key. The engine adds SX-5 roleplay context, adaptive campaign planning, D&D-style narrative mechanics and persistent NPC continuity.

## Current status

The client plays complete campaigns with local storage on Android and desktop, running the campaign engine on the device ([ADR-009](docs/decisions/ADR-009-engine-on-device.md)). Every distribution is standalone: it ships with everything it needs, and no AzeRPG server is needed to play ([ADR-010](docs/decisions/ADR-010-standalone-distributions.md)). The web build is dropped, and the Python backend it was ported from was removed in #304; it is in the git history before that.

GitHub Actions is turned off for now. Run the checks under [Development and testing](#development-and-testing) locally before merging. The workflows in `.github/workflows/` still describe the full CI gate, including the Android APK and the Linux and desktop builds.

## Download

Android APKs are published on the [Releases page](https://github.com/mthous72/AzeRPG/releases). Until the app has its own release key, they are signed with a debug key: install them by sideloading, and expect to uninstall before a later release-signed build will install over them.

## Features

**Play**

- Two provider modes:
  - **offline:** local, deterministic, no network;
  - **direct:** the device streams from OpenRouter with the player's key, and its own campaign engine checks and applies what the model proposes.
- Streamed turns with interrupted-turn recovery: a retry reuses the turn ID and never generates or bills a turn twice.
- Resume a campaign with its history and recap, and restore it to an earlier snapshot.
- Campaign outlines of acts, scenes and beats: generate one from a brief (written by a model in direct mode), edit its beats, and approve it. The approved outline's current scene and beat guide each turn and show on the play screen.
- One player character and a primary NPC, with a path toward multiple NPCs.
- Character cards from JSON, Markdown or PNG (`chara`/`ccv3`), with diagnostics and approval-based repair. There's also a deterministic character randomizer.
- Campaign settings: story and tone, world rules, custom instructions, content boundaries and model settings.
  - **Randomize settings** proposes a premise and hook, tone and pacing, and world rules from a reusable seed. The proposal can be reviewed, edited, undone, and is never applied before the player chooses.
  - It skips anything that touches the player's content boundaries.

**Campaign engine**

- Typed campaign, character, NPC, Act, Scene, Beat, Turn and Snapshot models.
- Outline generation in guided, freeform and "surprise me" modes. Versioned outline drafts refuse to overwrite one another.
- Beat transitions, parent and consequence beats, and validated status changes.
- Deterministic D&D-style narrative checks with advantage and disadvantage. Bounded HP, damage, healing, conditions and a mechanical audit history.
- Primary-NPC state: memories, emotions, goals and relationships (from -1.0 to 1.0).
  - The model proposes changes as structured output, and the engine validates them before applying them (ADR-003).
- Role-separated prompts: protected engine, rules and safety layers go in the system message, and campaign context goes in user messages (ADR-006).
- Session recaps and journal entries with privacy filtering.
- A versioned device database that upgrades existing campaigns on startup, tested against data saved by earlier builds (`fixtures/upgrade`).

**Operations**

- Structured, redacted JSON logs: one event per turn, with a stable failure category and the turn's request ID.
- Player-facing errors that say what to do next.
- Credential-boundary tests prove the OpenRouter key never reaches databases, logs, exceptions, stream events or responses.
- A release recovery smoke procedure against a fake OpenRouter that fails on purpose (`tools/fake_openrouter.py`).

## Architecture

- `client/lib/engine`: the campaign engine in pure Dart, held to the results in `fixtures/engine`
- `client/lib/screens`: Flutter screens; `client/lib/services`: storage, providers, streaming and diagnostics
- `fixtures/`: engine cases, character cards and data saved by earlier builds
- `tools/fake_openrouter.py`: a fake OpenRouter for the release recovery smoke run
- `docs/`: decisions (`decisions/`), operations (`operations/`) and platform support

## Development and testing

```bash
cd client
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter run -d windows --dart-define=AZERPG_PROVIDER_MODE=direct   # or -d linux, -d macos, or an Android device
```

Run `flutter pub get` before `dart format`: the format check depends on the SDK version in `pubspec.yaml`.

The provider mode is set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`:

| Mode | Campaigns, characters and turns | Turns come from | Builds |
|---|---|---|---|
| `offline` (default) | The local database | Deterministic local generation; no network | Android, desktop |
| `direct` | The local database | OpenRouter, using the key saved in **OpenRouter settings**, through the engine on the device | Android, desktop |

In `direct` mode each turn also carries the SX-5 framework. Set `--dart-define=AZERPG_SX5_SOURCE_URL=<url>` and `--dart-define=AZERPG_SX5_SHA256=<hex>` to have the client download it once, check its hash and cache it; without them the short built-in framework is used. Set `--dart-define=AZERPG_OPENROUTER_BASE_URL=<url>` to point a build at another OpenRouter-compatible endpoint, such as the fake in `tools/`.

Every build keeps its campaigns on the device ([ADR-010](docs/decisions/ADR-010-standalone-distributions.md)); any other mode name is read as `offline`. Desktop keeps its database in the app-support folder, and Android in app-private storage. See [docs/platform-support.md](docs/platform-support.md).

Play a campaign from **New campaign** or **Resume campaign** on the home screen.

## Diagnostics

The app's logs are JSON lines with a level, a logger and, for a turn, its request ID.

- **Never logged:** keys, `Authorization` values, prompts, player input, generated text and game state.
- **Turn events:** the app logs one `turn_stream` event per turn, with the request ID, a failure category and the attempt number.

When a turn fails, the player sees a message saying what to do next, followed by `(Request <id>)`. Include that ID when reporting a failure: it finds the log line for the turn.

[docs/operations/observability.md](docs/operations/observability.md) lists the events, fields and error codes, plus an operator review checklist. [docs/operations/release-recovery-smoke.md](docs/operations/release-recovery-smoke.md) covers provider failures and recovery, including the device-run procedure for release builds. [docs/operations/release-and-rollback.md](docs/operations/release-and-rollback.md) covers how pilots report problems and how to roll back a bad release.

## Security

Players supply their own OpenRouter key (ADR-007). The app keeps it in encrypted platform secure storage and sends it only to OpenRouter. Never commit keys, private campaign data or unlicensed content, and never put a player's key in build configuration.

## Roadmap

- Portable campaign export and import (#85)
- A full character-card editor (#90, #77)
- Validated Windows and macOS standalone builds (#102)
- Characters, Journal and Play hub screens
- Multi-NPC tracking
- Campaign maps, avatar-based character interaction and richer scene presentation
- Advanced tactical combat, multiplayer and public campaign sharing
