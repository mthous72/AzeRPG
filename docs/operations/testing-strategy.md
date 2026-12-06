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

## Definition of done

A change requires relevant tests, documented API or schema changes, error handling, and acceptance-criteria evidence in its pull request.
