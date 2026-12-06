# System Overview

```
Flutter Client
    ↓
FastAPI API
    ↓
Application Services
    ├── Campaign and outline engine
    ├── Context and SX-5 engine
    ├── NPC and memory engine
    ├── Narrative rules engine
    ├── Character import and repair
    └── Snapshot and persistence services
         ↓
PostgreSQL · Object storage · OpenRouter
```

API routes call application services rather than providers directly. The LLM provider is abstracted behind a provider interface. Authoritative mechanical and campaign state is validated by the backend; model output is treated as a proposal until accepted.

The first client is Android-first Flutter with shared desktop/web capability. The backend owns OpenRouter credentials.
