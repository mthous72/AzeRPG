# AzeRPG

AzeRPG is an Android-first, AI-directed tabletop roleplaying application. It pairs a Flutter client with a FastAPI campaign engine, OpenRouter model access, SX-5 roleplay context, adaptive campaign planning, D&D-style narrative mechanics, and persistent NPC continuity.

## Current status

The backend foundation and Flutter client shell are implemented and covered by automated tests and GitHub Actions. CI validates the web client before the Android packaging job, so the first client milestone can be tested without building Android locally.

## Implemented foundation

- Typed campaign, character, NPC, Act, Scene, Beat, Turn, and Snapshot models
- One player character and a primary NPC, with a path toward multiple NPCs
- Markdown character-card import with structured diagnostics
- Repair and completion proposals for incomplete cards, requiring approval
- Campaign outline generation in guided, freeform, and “surprise me” modes
- Beat transitions, parent/consequence beats, and validated status changes
- Deterministic D&D-style narrative checks with advantage/disadvantage
- Bounded HP, damage, healing, conditions, and mechanical audit history
- Persistent primary-NPC state, memories, proposal validation, and relationship values from -1.0 to 1.0
- Session recaps and journal entries with privacy filtering
- Strict backend and client quality checks in GitHub Actions
- Flutter web release build in the quality gate, plus a reproducible Android APK artifact
- Standalone platform support matrix and offline release smoke checklist in `docs/platform-support.md`
- No-key deterministic mock provider for offline streaming and failure tests

## API highlights

- `POST /api/v1/rules/check`
- `POST /api/v1/rules/mechanical-change`
- `POST /api/v1/campaigns/{campaign_id}/outline`
- `POST /api/v1/campaigns/{campaign_id}/primary-npc/state`
- `POST /api/v1/campaigns/{campaign_id}/recap`
- Campaign, prompt-settings, prompt-preview, and health endpoints

## Architecture

- `backend/app/domain` — typed domain schemas
- `backend/app/engine` — outlines, beat transitions, rules, mechanics, NPC state, and continuity
- `backend/app/importers` — character-card import
- `backend/app/repair` — approval-based card repair
- `backend/app/validation` — diagnostics and validation
- `backend/app/storage` — persistence boundary
- `client/` — Flutter client shell
- `.github/workflows/quality.yml` — backend and client CI

## Development and testing

### First-session demo gate

Start a credential-free mock backend and Flutter web client with:

```bash
./scripts/run_demo.sh
```

Run the release smoke gate for character setup, campaign creation, streamed narration, persistence,
and reloadable history with:

```bash
./scripts/first_session_smoke.sh
```

CI publishes the output as the `first-session-smoke` artifact. Chrome is the supported pre-Android
target; no production credential or Android build is required.

### Configuration

The backend reads configuration from environment variables prefixed with `AZERPG_`.
Copy `backend/.env.example` to `backend/.env` for local development; `.env` is ignored by Git.
Development defaults are safe and do not require an OpenRouter key. The default provider mode is
`direct`, where the Flutter client supplies the user's BYOK key. `backend` mode is intended for a
deployment that receives a key only for the active request and never persists it.

For a local backend run:

```bash
cd backend
uvicorn app.main:create_app --factory --reload
```

Production startup requires `AZERPG_SX5_SOURCE_URL` plus its pinned `AZERPG_SX5_SHA256`.
Backend mode needs no server-side OpenRouter key: each turn request carries the user's key in the
`X-OpenRouter-Key` header, and the backend uses it only for that request. In production, backend
mode refuses turn requests that did not arrive over HTTPS. Behind a reverse proxy that terminates
TLS, let uvicorn trust the proxy's `X-Forwarded-Proto` header, for example
`uvicorn app.main:create_app --factory --proxy-headers --forwarded-allow-ips <proxy-ip>`.
Never commit `backend/.env` or place user BYOK keys in deployment configuration for direct mode.

### Diagnostics

Backend logs are JSON lines with level, logger, message, and request ID. Set `AZERPG_LOG_LEVEL=DEBUG`
for local troubleshooting; `INFO` is the safe default. Authorization values, OpenRouter keys,
prompts, player input, generated text and game state are never logged. Each provider call and
turn logs one event with a stable error code; see
[docs/operations/observability.md](docs/operations/observability.md) for the fields, codes and an
operator review checklist. The client logs one `turn_stream` event per turn with the same request ID,
a failure category and the attempt number, under the same redaction rules. When a turn fails, the
player sees `(Request <id>)`; include that ID when reporting a failure so client and backend
diagnostics can be matched.

Backend:

```bash
cd backend
pip install -e ".[dev]"
ruff check .
mypy app
pytest
```

Client:

```bash
cd client
flutter pub get
flutter run -d chrome --dart-define=AZERPG_PROVIDER_MODE=backend --dart-define=AZERPG_API_URL=http://localhost:8000
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build web --release
```

The client's provider mode is set at build time with `--dart-define=AZERPG_PROVIDER_MODE=<mode>`:
`offline` (default; local storage, deterministic turns, no network), `backend` (campaigns,
characters and turns on the backend at `AZERPG_API_URL`; a stored OpenRouter key is forwarded
per request over HTTPS or to a loopback server), or `direct` (local storage; turns stream straight
from OpenRouter with the key saved in **OpenRouter settings**). Browsers have no local database, so
the web build supports `backend` mode only. See `docs/platform-support.md`.

The New campaign screen supports creating or importing a player character and primary NPC from JSON, Markdown, or PNG cards. Review imported diagnostics before attaching a card. Apply reviewed name or description edits explicitly, or attach a valid card without changes. The backend must be running for character setup and campaign creation. Set `AZERPG_API_URL` to the backend origin when using a different port. Development mode allows local browser origins.

The play screen saves recovery information locally before starting a turn. If a stream is interrupted, retry uses the same turn ID and checks the persisted result before generating another turn. Use **Resume campaign** to reopen a campaign and load its turns and recap. Previously loaded campaigns and history are available read-only while offline when secure local storage is available. The backend requires a configured provider to generate new turns.

The Chrome target is the first testable client milestone and does not require an Android build
or a running backend to launch the shell. Campaign creation and play connect to the local backend
only when those flows are opened; the campaign, play, characters, journal, and settings routes are
available as offline-safe placeholders while their feature work is completed.

## Security

Users supply their own OpenRouter API key. Production clients must store the key in encrypted platform secure storage and must never commit keys, private campaign data, or unlicensed content.

## Roadmap

- Production OpenRouter adapter and streaming turn execution
- Flutter play screen and streamlined campaign workflow
- Multi-NPC tracking and additional card formats, including JSON and embedded PNG
- Campaign maps, avatar-based character interaction, and richer scene presentation
- Snapshot restore UI and broader offline support
- Advanced tactical combat, multiplayer, and public campaign sharing
