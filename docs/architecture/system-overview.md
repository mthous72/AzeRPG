# System Overview

The campaign engine runs where the campaign is stored ([ADR-009](../decisions/ADR-009-engine-on-device.md)).
Every distribution is standalone ([ADR-010](../decisions/ADR-010-standalone-distributions.md)):
Android and desktop keep campaigns on the device and run the engine there, and no AzeRPG server is
needed. The Python backend the engine was ported from was removed in #304; it is in the git
history before that.

```
Flutter client (Android, desktop)
    ├── Campaign engine (client/lib/engine, pure Dart)
    │     outlines, beats, pacing, checks, fights and encounters, hit points and
    │     conditions, NPC state, places, facts, recaps, the age gate and the layered prompt
    ├── Services (client/lib/services)
    │     turns, outlines, providers, read aloud, memory search model, backup, update checks
    ├── Local SQLite database and portable bundles
    ├── Secure local key storage, one entry per provider
    └── Direct requests to each campaign's provider (direct mode)
```

See [How a turn's prompt is built](prompt-assembly.md).

The client engine (`client/lib/engine`, pure Dart with no Flutter imports) is a port of the
backend's `backend/app/domain` and `backend/app/engine`: the models, prompt assembly, turn history, reply
parsing, turn resolution, beat transitions, checks, mechanics, NPC state, recap, pacing and
outlines. Direct and offline turns run through it
(`client/lib/services/turns/device_turn_engine.dart`; see
[Turns on the device](../features/play-and-story.md#turns-on-the-device)). The backend's results
are frozen in `fixtures/engine`, which the engine is still checked against.

The engine is the authority for mechanical and campaign state, and model output is a
proposal until deterministic code validates and applies it (ADR-003).

Persisted payloads carry explicit schema versions: the device database's `schemaVersion` and the
portable bundle's format version ([Portable bundle](portable-bundle.md)).

Users supply their own keys. Keys stay on the device, in Keystore-backed secure storage
on Android (ADR-007, ADR-010). Since ADR-014 each provider has
its own key, sent only to that provider; besides OpenRouter, the free catalog and custom
providers, Anthropic, OpenAI and xAI are built in with the player's paid key (ADR-015, #508).
Requests resolve a campaign's provider in the order OpenRouter, paid provider, custom provider,
catalog provider; Anthropic is reached through its own Messages API adapter (`AnthropicClient`).
