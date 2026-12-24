# ADR-010: Every Distribution Is Standalone

## Status

Accepted (2026-12-10). Amends ADR-001, ADR-007, ADR-008 and ADR-009.

## Context

ADR-009 moved the campaign engine onto the device and froze the backend. It kept the backend for one
distribution, the web build, because browsers have no local database there. The web build therefore
plays with an engine that gets no new features, and it would need hosting, accounts and monitoring
(#248, #249, #254) before anyone outside a trusted network could use it.

## Decision

1. **Every distribution is standalone.** Each app ships with everything it needs to play: the
   campaign engine, local storage, templates and the built-in short SX-5 framework. No AzeRPG
   server is needed. The only network services are OpenRouter, reached with the player's own key in
   `direct` mode, and the one-time SX-5 download, which stays as ADR-009 decided.
2. **The distributions are Android, Windows, macOS and Linux.** The web build is dropped.
   macOS was later deprecated; see [Later amendments](#later-amendments).
3. **The backend is retired.** No distribution uses it, so it gets no hosting, accounts, staging
   environment or production monitoring. It stays in the repository only until it is removed
   (#304); the shared engine fixtures stay.
4. **The client has two provider modes,** `offline` and `direct`. `backend` mode is removed (#303).

## Consequences

- #248 (staging deployment) and #249 (backend accounts) are closed as not planned. #254 (release
  monitoring and rollback) covers app releases only.
- The OpenRouter key never leaves the device in any distribution, with no exception (ADR-007).
- Features no longer need a web fallback or a note that the web build lacks them.
- Players need an Android phone or a desktop computer; there is no play in a browser.

## Follow-up work

- #303: remove the web build and `backend` mode from the client, its workflows and its docs.
- #304: retire the backend, keeping the engine fixtures and the Dart parity tests. Done: the
  fixtures are frozen, and the fake OpenRouter moved to `tools/`.

## Amended decisions

- **ADR-001:** the product is the Flutter client alone. FastAPI is no longer part of any
  distribution.
- **ADR-007:** the key stays on the device in every distribution; the web build's exception is gone.
- **ADR-008:** the backend's HTTP API is no longer a contract any distribution depends on.
- **ADR-009:** decision 2 (the backend serves the web build) is replaced by decisions 2 and 3
  above. Decision 5 (the SX-5 text is downloaded, not shipped) stands.

## Later amendments

- **2026-12-10 (#315): macOS is deprecated for now.** The distributions are Android, Windows
  and Linux. No Mac is available to validate a build (#309), and nothing builds it while
  GitHub Actions is off. The macOS workflow job and `client/tool/configure_macos_entitlements.sh`
  were removed; restore them from the git history before #315 to bring macOS back.

### Note (2026-12-24)

The app ships a short built-in SX-5 text and uses it by default. It downloads SX-5 only in a build that sets `AZERPG_SX5_SOURCE_URL` and its hash.

Decision 1 lists OpenRouter and the SX-5 download as the only network services. Network services have been added since: other inference providers ([ADR-014](ADR-014-multiple-inference-providers.md), [ADR-015](ADR-015-built-in-paid-providers.md)), the update check ([ADR-017](ADR-017-update-checks.md)), a player's own speech server (#815) and cloud voices (#770), the Kokoro voice and memory model downloads ([ADR-023](ADR-023-on-device-kokoro.md), [ADR-025](ADR-025-on-device-memory-model.md)), and card import from a link (#973). No AzeRPG server is involved in any of them.
