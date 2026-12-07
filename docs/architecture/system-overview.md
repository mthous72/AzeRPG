# System Overview

```
Flutter Client
    ├── Secure local OpenRouter key storage
    └── Direct OpenRouter generation requests
         ↓
FastAPI API
    ├── Campaign and outline engine
    ├── Context and SX-5 engine
    ├── NPC and memory engine
    ├── Narrative rules engine
    ├── Character import and repair
    └── Snapshot and persistence services
         ↓
PostgreSQL · Object storage
```

API routes call application services rather than providers directly. The provider boundary supports
direct client-side BYOK and backend-mediated requests for deployments that explicitly choose that
mode. Authoritative mechanical and campaign state is validated by the backend; model output is
treated as a proposal until accepted.

The stable HTTP contract is documented in [API and Domain Contracts](api-contracts.md). All routes
currently use `/api/v1`, and persisted domain payloads carry explicit schema versions.

The first client is Android-first Flutter with shared desktop/web capability. Users supply their own OpenRouter keys. Keys remain on the device and are never sent to the AzeRPG backend. Android uses Keystore-backed secure storage; browser storage is treated as lower security and must be clearly disclosed.
