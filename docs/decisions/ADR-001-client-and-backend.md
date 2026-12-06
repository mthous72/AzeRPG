# ADR-001: Flutter Client and FastAPI Backend

## Status

Accepted

## Decision

Use Flutter for the shared Android-first client and FastAPI for the backend API and engine services.

## Rationale

Flutter provides a shared cross-platform UI while allowing Android-first polish. FastAPI supports typed APIs, Python ecosystem integration, and clear separation between application services and providers.

## Consequences

The backend must expose stable versioned APIs, and the client must handle streaming and offline read-only states explicitly.
