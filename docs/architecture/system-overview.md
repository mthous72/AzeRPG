# System Overview

The campaign engine runs where the campaign is stored ([ADR-009](../decisions/ADR-009-engine-on-device.md)).
Every distribution is standalone ([ADR-010](../decisions/ADR-010-standalone-distributions.md)):
Android and desktop keep campaigns on the device and run the engine there, and no AzeRPG server is
needed. The backend is retired; until it is removed (#304) its code is still in the repository.

```
Flutter client (Android, desktop)
    ├── Campaign engine (client/lib/engine, pure Dart)
    │     outlines, beats, pacing, checks, hit points and conditions,
    │     NPC state, recaps, SX-5 and the layered prompt
    ├── Local SQLite database and portable bundles
    ├── Secure local OpenRouter key storage
    └── Direct OpenRouter requests (direct mode)

FastAPI backend (retired, #304): the reference the engine was ported from
```

The client engine (`client/lib/engine`, pure Dart with no Flutter imports) is a port of
`backend/app/domain` and `backend/app/engine`: the models, prompt assembly, turn history, reply
parsing, turn resolution, beat transitions, checks, mechanics, NPC state, recap, pacing and
outlines. Direct and offline turns run through it
(`client/lib/services/turns/device_turn_engine.dart`; see
[Turns on the device](../platform-support.md#turns-on-the-device)). The backend gets no
new engine features and is the reference for the port: shared cases in `fixtures/engine` check that
both engines give the same results.

In both places the engine is the authority for mechanical and campaign state, and model output is a
proposal until deterministic code validates and applies it (ADR-003).

The backend's HTTP contract is documented in [API and Domain Contracts](api-contracts.md). All
routes use `/api/v1`, and persisted domain payloads carry explicit schema versions.

Users supply their own OpenRouter keys. Keys stay on the device, in Keystore-backed secure storage
on Android, and are sent only to OpenRouter (ADR-007, ADR-010).
