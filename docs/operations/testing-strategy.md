# Testing Strategy

## Required layers

- Unit tests for rules, validation, state transitions, and beat lifecycle.
- Parser tests for Markdown, JSON, and PNG cards.
- Repair tests for missing, conflicting, and ambiguous data.
- Context assembly tests.
- Deterministic mock-LLM tests.
- API integration tests.
- Migration tests.
- Streaming and reconnect tests.
- Snapshot restore tests.
- Flutter widget and state tests.
- End-to-end tests for setup, import, play, resume, adaptation, and recovery.

## Offline provider double

`app.providers.mock.MockLLMProvider` requires no API key or network access. Its default word
chunking is repeatable; tests can use `chunk_size` for fixed chunks, `fail_after_chunks` for a
mid-stream provider failure, `timeout=True` for timeout behavior, and `delay_seconds` for pacing.
Use it by assigning an instance to `app.state.llm_provider` in API tests. This keeps provider
behavior reproducible in local, web, and CI test runs.

Shared pytest fixtures live in `backend/tests/conftest.py`. They provide a campaign, user/NPC
characters, NPC continuity state, a versioned outline, an authoritative turn, an integrity-checked
snapshot, a mock provider, and an isolated FastAPI client. Prefer these fixtures for integration
tests so IDs, visibility, and authority relationships stay consistent across test cases.

## Definition of done

A change requires relevant tests, documented API or schema changes, error handling, and acceptance-criteria evidence in its pull request.
