# ADR-001: Flutter Client and FastAPI Backend

## Status

Accepted. Amended by ADR-009 and [ADR-010](ADR-010-standalone-distributions.md).

FastAPI and its HTTP API are superseded by [ADR-010](ADR-010-standalone-distributions.md). The Flutter client decision stands.

## Decision

Use Flutter for the shared Android-first client and FastAPI for the backend API and engine services.

## Rationale

Flutter provides a shared cross-platform UI while allowing Android-first polish. FastAPI supports typed APIs, Python ecosystem integration, and clear separation between application services and providers.

## Consequences

The backend must expose stable versioned APIs, and the client must handle streaming and offline read-only states explicitly.

## Amendment: the engine runs on the device (2026-12-09)

FastAPI remains the backend, but it now hosts the engine for the web build only. The Flutter client owns the campaign engine for Android and desktop, and those apps ship `offline` and `direct` modes only. See [ADR-009](ADR-009-engine-on-device.md).

## Amendment: the backend is removed (2026-12-10)

The backend was removed from the repository in #304, following [ADR-010](ADR-010-standalone-distributions.md). The `backend/` files named here are in the git history before #304. The product is the Flutter client alone.
