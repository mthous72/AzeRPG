# ADR-009: The Campaign Engine Runs on the Device

## Status

Accepted (2026-12-09). Amends ADR-001, ADR-003, ADR-007 and ADR-008. Amended by
[ADR-010](ADR-010-standalone-distributions.md): the web build is dropped and the backend retired
(removed in #304).

## Context

ADR-001 and ADR-003 put the campaign engine and authoritative state on the backend. #83 then made
the client local-first, and the supported release is the Android app in `offline` or `direct`
mode. The engine (outlines, beat transitions, pacing, narrative checks, hit points and conditions,
NPC state, recaps, SX-5 and the layered prompt) exists only in the backend, so players on the
release target get plain narration and none of the engine.

The engine is about 1,200 lines of Python in `backend/app/engine`. Only outline generation and NPC
state proposals need a model; the rest is deterministic. The options weighed were the backend as
the authority, the device as the authority, and both, each for its own campaigns.

## Decision

1. **The engine runs on the device.** It is ported to a pure-Dart package in the client
   (`client/lib/engine/`, no Flutter imports). The device is the authority for every campaign it
   stores. The rule from ADR-003 stays: the model proposes, deterministic engine code validates
   and applies.
2. **The backend is frozen.** It gets no new engine features and serves only the web build, which
   has no local database. It remains the reference for the port until shared JSON fixtures show
   both engines give the same results.
3. **The Android and desktop apps drop `backend` mode.** They ship `offline` and `direct` modes
   only. With that, the OpenRouter key never leaves the device, as ADR-007 requires.
4. **Offline mode runs the whole deterministic engine:** narrative checks, hit points and
   conditions, beat tracking, pacing, template outlines and recaps, with templated narration.
   Model-written outlines and NPC state proposals need `direct` mode.
5. **The SX-5 text is downloaded, not shipped.** The client fetches it from the configured URL on
   first use, checks it against its pinned hash and caches it on the device. A device without the
   cached text needs a network for its first direct-mode turn; offline mode does not use SX-5.

## Consequences

- M3 and M4 features (#232 to #246) are built in the Dart engine and the client, never in the
  backend.
- The local database gains tables for outlines, NPC state, mechanical state and journal entries
  (schema v4), and the portable bundle carries them (format v2). Both changes get upgrade fixtures
  (`fixtures/upgrade`).
- Hosting, accounts and release monitoring for the backend (#248, #249, #254) are needed only for
  web play or a later hosted service.
- Web play keeps the backend engine as it stands today, so it falls behind the device engine as
  new features land.
- `backend` mode sends the stored key with each turn (`X-OpenRouter-Key`, HTTPS or loopback
  only). Since #267 only the web build has that mode, so it is the one exception to ADR-007.

## Follow-up work

- #262: port the engine to `client/lib/engine/`, with parity fixtures (done: `fixtures/engine`).
- #263: local database schema v4 for engine state (done: see
  [data-model.md](../architecture/data-model.md#the-device-database)).
- #264: portable bundle format v2 (done: see
  [portable-bundle.md](../architecture/portable-bundle.md)).
- #265: download, verify and cache the SX-5 text (done).
- #266: direct-mode turns run through the device engine (done: see
  [Turns on the device](../features/play-and-story.md#turns-on-the-device)).
- #267: drop `backend` mode from the Android and desktop apps (done: a build with it does not
  start; see [platform support](../platform-support.md#provider-modes)).

## Amended decisions

- **ADR-001:** FastAPI remains the backend, but it hosts the web build's engine only. The client
  owns the engine for Android and desktop.
- **ADR-003 and ADR-008:** "the backend owns authoritative state" reads "the engine owns
  authoritative state, wherever the campaign is stored". Model output is still only a proposal.
- **ADR-007:** the key stays on the device. The web build's `backend` mode is the only path that
  sends it, request-scoped and never stored.

## Note (2026-12-24)

The app ships a short built-in SX-5 text and uses it by default. It downloads SX-5 only in a build that sets `AZERPG_SX5_SOURCE_URL` and its hash. This replaces what decision 5 says about a first direct-mode turn needing that download.

Network services have been added since: other inference providers ([ADR-014](ADR-014-multiple-inference-providers.md), [ADR-015](ADR-015-built-in-paid-providers.md)), the update check ([ADR-017](ADR-017-update-checks.md)), a player's own speech server (#815) and cloud voices (#770), the Kokoro voice and memory model downloads ([ADR-023](ADR-023-on-device-kokoro.md), [ADR-025](ADR-025-on-device-memory-model.md)), and card import from a link (#973).
