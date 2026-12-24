# ADR-008: Versioned API and Domain Contracts

## Status

Accepted. Amended by ADR-009 and [ADR-010](ADR-010-standalone-distributions.md).

The versioned HTTP API is superseded by [ADR-010](ADR-010-standalone-distributions.md): there is no server or API. See the amendments below.

## Decision

The public HTTP API starts at `/api/v1`. Persisted domain objects expose `schema_version`, while
outline drafts independently track their revision lineage. Additive response fields are compatible;
breaking changes require a new API version or an explicit migration.

The backend is authoritative for campaign, mechanical, continuity, and visibility-sensitive state.
LLM output is narration plus proposals and is never applied without deterministic validation.

## Known follow-up assumptions

- Authentication and multi-user authorization are outside the MVP boundary.
- OpenAPI generation is the source for transport shapes; the glossary documents semantic meaning.
- Database migrations will be introduced before persistent schema version changes are deployed.
- Direct BYOK remains the default provider mode; backend-mediated access is opt-in deployment behavior.

## Amendment: the engine runs on the device (2026-12-09)

"The backend is authoritative" applies to campaigns stored on the backend, which the web build plays. Campaigns stored on a device are governed by the client's engine. See [ADR-009](ADR-009-engine-on-device.md).

## Amendment: the backend is removed (2026-12-10)

The backend was removed from the repository in #304, following [ADR-010](ADR-010-standalone-distributions.md). The `backend/` files named here are in the git history before #304. There is no HTTP API. The versioning and authority rules for persisted data are in [Domain Contracts](../architecture/domain-contracts.md).
