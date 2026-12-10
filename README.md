# AzeRPG

AzeRPG is an Android-first, AI-directed tabletop roleplaying app. A Flutter client works offline on its own, or connects to a FastAPI campaign engine. Models are reached through OpenRouter with the player's own key. The engine adds SX-5 roleplay context, adaptive campaign planning, D&D-style narrative mechanics and persistent NPC continuity.

## Current status

The client plays complete campaigns with local storage on Android and desktop, running the campaign engine on the device ([ADR-009](docs/decisions/ADR-009-engine-on-device.md)). Every distribution is standalone: it ships with everything it needs, and no AzeRPG server is needed to play ([ADR-010](docs/decisions/ADR-010-standalone-distributions.md)). The web build is dropped, and the Python backend is retired; it stays in the repository until it is removed (#304).

GitHub Actions is turned off for now. Run the checks under [Development and testing](#development-and-testing) locally before merging. The workflows in `.github/workflows/` still describe the full CI gate, including the Android APK, Linux and web builds.

## Download

Android APKs are published on the [Releases page](https://github.com/mthous72/AzeRPG/releases). Until the app has its own release key, they are signed with a debug key: install them by sideloading, and expect to uninstall before a later release-signed build will install over them.

## Features

**Play**

- Three provider modes:
  - **offline:** local, deterministic, no network;
  - **direct:** the device streams from OpenRouter with the player's key, and its own campaign engine checks and applies what the model proposes;
  - **backend:** the web build's mode, being removed with the web build (#303).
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
  - The model proposes changes as structured output, and the backend validates them before applying them (ADR-003).
- Role-separated prompts: protected engine, rules and safety layers go in the system message, and campaign context goes in user messages (ADR-006).
- Session recaps and journal entries with privacy filtering.
- Versioned database migrations that upgrade existing databases on startup.

**Operations**

- Structured, redacted JSON logs. One event per provider call and per turn, each with a stable error code, correlated with the client by request ID.
- Player-facing errors that say what to do next.
- Credential-boundary tests prove the OpenRouter key never reaches databases, logs, exceptions, stream events or responses.
- A release recovery smoke run against a failing provider, including a backend restart in the middle of a turn.

## Architecture

- `backend/app/main.py`: the app factory (settings, middleware, routers)
- `backend/app/api`: one router per resource (campaigns, characters, outlines, turns, rules, health) shared dependencies in `deps.py` and the turn stream's event framing in `sse.py`
- `backend/app/domain`: typed domain schemas
- `backend/app/engine`: turns, prompts, outlines, beat transitions, rules, mechanics, NPC state and continuity
- `backend/app/providers`: the OpenRouter provider and a deterministic mock
- `backend/app/importers`, `repair`, `validation`: character-card import, repair and diagnostics
- `backend/app/storage`: persistence, versioned migrations, and applying a turn to its campaign exactly once (`turn_application.py`)
- `backend/app/observability.py`: structured, redacted logging
- `backend/tools`: the fake OpenRouter and the release recovery smoke run
- `client/lib/engine`: the campaign engine in pure Dart, a port of the backend's that `fixtures/engine` holds to the same results
- `client/lib/screens`: Flutter screens; `client/lib/services`: storage, providers, streaming and diagnostics
- `docs/`: decisions (`decisions/`), operations (`operations/`) and platform support

## API highlights

- `POST /api/v1/characters`, `POST /api/v1/characters/preview`, `POST /api/v1/characters/repair`
- `POST /api/v1/campaigns`, `GET /api/v1/campaigns/{campaign_id}`
- `POST /api/v1/campaigns/{campaign_id}/turns/stream` (server-sent events) and `GET .../turns`
- `POST /api/v1/campaigns/{campaign_id}/outline` and the outline review and beat-transition routes
- `POST /api/v1/campaigns/{campaign_id}/recap`, plus the snapshot list and restore routes
- `PATCH /api/v1/campaigns/{campaign_id}/prompt-settings` and `POST .../prompt-preview`
- `POST /api/v1/rules/check`, `POST /api/v1/rules/mechanical-change`
- `POST /api/v1/campaigns/{campaign_id}/primary-npc/state`
- `GET /api/v1/health`

## Development and testing

### Demo

Start a credential-free mock backend and the Flutter web client in backend mode:

```bash
./scripts/run_demo.sh
```

### Backend

```bash
cd backend
pip install -e ".[dev]"
uvicorn app.main:create_app --factory --reload   # local run
ruff check .
mypy app
pytest
```

`pytest` runs every backend suite against the mock provider, and never uses a real key, even one in `.env`. It includes:

- `tests/test_credential_boundaries.py`: where the player's key may and may not go;
- `tests/test_release_recovery_smoke.py`: the real backend process against a fake OpenRouter that fails on purpose. Run it alone, with a report, with `python tools/release_smoke.py --report release-smoke.json`;
- `tests/test_first_session_smoke.py`, also available as `./scripts/first_session_smoke.sh`: character setup, campaign creation, streamed narration and reloadable history.

### Client

```bash
cd client
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build web --release
flutter run -d chrome --dart-define=AZERPG_PROVIDER_MODE=backend --dart-define=AZERPG_API_URL=http://localhost:8000
```

Run `flutter pub get` before `dart format`: the format check depends on the SDK version in `pubspec.yaml`.

The provider mode is set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`:

| Mode | Campaigns, characters and turns | Turns come from | Builds |
|---|---|---|---|
| `offline` (default) | The local database | Deterministic local generation; no network | Android, desktop |
| `direct` | The local database | OpenRouter, using the key saved in **OpenRouter settings**, through the engine on the device | Android, desktop |
| `backend` | The backend at `AZERPG_API_URL` | The backend. A stored key is sent with each turn, only over HTTPS or to a server on the same machine | Web only |

In `direct` mode each turn also carries the SX-5 framework. Set `--dart-define=AZERPG_SX5_SOURCE_URL=<url>` and `--dart-define=AZERPG_SX5_SHA256=<hex>` to have the client download it once, check its hash and cache it; without them the short built-in framework is used.

Browsers have no local database, so the web build supports `backend` mode only. The Android and desktop apps have no `backend` mode: built with it, they show a screen that says so and do not start. Desktop keeps its database in the app-support folder, and Android in app-private storage. See [docs/platform-support.md](docs/platform-support.md).

Play a campaign from **New campaign** or **Resume campaign** on the home screen.

## Configuration

The backend reads environment variables prefixed with `AZERPG_`. Copy `backend/.env.example` to `backend/.env` for local development; Git ignores `.env`. The development defaults are safe and need no OpenRouter key.

- `AZERPG_PROVIDER_MODE`:
  - `direct` (default): the server needs no key of its own, because the client talks to OpenRouter;
  - `backend`: each turn request carries the player's key in `X-OpenRouter-Key`, used only for that request and never stored. Malformed keys are refused;
  - `mock`: a deterministic provider for demos and tests.
- `AZERPG_OPENROUTER_*`: the base URL, model, temperature, output tokens, timeout and retries. A campaign's own model settings override them; a field the campaign leaves blank uses these.
- `AZERPG_SX5_SOURCE_URL` and a pinned `AZERPG_SX5_SHA256` are required in production.
- In production, backend mode refuses turn requests that did not arrive over HTTPS. Behind a reverse proxy that terminates TLS, let uvicorn trust its `X-Forwarded-Proto` header: `uvicorn app.main:create_app --factory --proxy-headers --forwarded-allow-ips <proxy-ip>`.

Database schema changes go through numbered migrations in `backend/app/storage/migrations.py` (see `CONTRIBUTING.md`).

## Diagnostics

Backend logs are JSON lines with a level, a logger and a request ID. Set `AZERPG_LOG_LEVEL=DEBUG` for local troubleshooting; `INFO` is the safe default.

- **Never logged:** keys, `Authorization` values, prompts, player input, generated text and game state.
- **Backend events:** each provider call and each turn logs one event with a stable error code.
- **Client events:** the client logs one `turn_stream` event per turn, with the same request ID, a failure category and the attempt number, under the same redaction rules.

When a turn fails, the player sees a message saying what to do next, followed by `(Request <id>)`. Include that ID when reporting a failure: it finds both the client line and the backend lines for the turn.

[docs/operations/observability.md](docs/operations/observability.md) lists the events, fields and error codes, plus an operator review checklist. [docs/operations/release-recovery-smoke.md](docs/operations/release-recovery-smoke.md) covers provider failures and recovery, including the device-run procedure for release builds.

## Security

Players supply their own OpenRouter key (ADR-007). The client keeps it in encrypted platform secure storage, and the backend uses it only for the request that carries it. Never commit keys, `backend/.env`, private campaign data or unlicensed content, and never put a player's key in deployment configuration.

## Roadmap

- Portable campaign export and import (#85)
- A full character-card editor (#90, #77)
- Validated Windows and macOS standalone builds (#102)
- Characters, Journal and Play hub screens
- Multi-NPC tracking
- Campaign maps, avatar-based character interaction and richer scene presentation
- Advanced tactical combat, multiplayer and public campaign sharing
