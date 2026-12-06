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

API routes call application services rather than providers directly. The LLM provider is abstracted behind a client-side provider interface for BYOK requests. Authoritative mechanical and campaign state is validated by the backend; model output is treated as a proposal until accepted.

The first client is Android-first Flutter with shared desktop/web capability. Users supply their own OpenRouter keys. Keys remain on the device and are never sent to the AzeRPG backend. Android uses Keystore-backed secure storage; browser storage is treated as lower security and must be clearly disclosed.
