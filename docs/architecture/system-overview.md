# System Overview

The campaign engine runs where the campaign is stored ([ADR-009](../decisions/ADR-009-engine-on-device.md)).
Android and desktop keep campaigns on the device and run the engine there; the backend serves the
web build, which has no local database.

```
Flutter client (Android, desktop)
    ├── Campaign engine (client/lib/engine, pure Dart)
    │     outlines, beats, pacing, checks, hit points and conditions,
    │     NPC state, recaps, SX-5 and the layered prompt
    ├── Local SQLite database and portable bundles
    ├── Secure local OpenRouter key storage
    └── Direct OpenRouter requests (direct mode)

Flutter client (web) ──→ FastAPI backend (frozen engine) ──→ OpenRouter
                              └── its database (SQLite by default)
```

The client engine is being ported from `backend/app/engine`; until a feature is ported it exists
only in the backend. The backend gets no new engine features and is the reference for the port:
shared JSON fixtures check that both engines give the same results.

In both places the engine is the authority for mechanical and campaign state, and model output is a
proposal until deterministic code validates and applies it (ADR-003).

The backend's HTTP contract is documented in [API and Domain Contracts](api-contracts.md). All
routes use `/api/v1`, and persisted domain payloads carry explicit schema versions.

Users supply their own OpenRouter keys. Keys stay on the device, in Keystore-backed secure storage
on Android. The one exception is the web build's `backend` mode, which sends the key with each turn
request; browser storage is treated as lower security and must be clearly disclosed (ADR-007).
