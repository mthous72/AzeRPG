# API and Domain Contracts

## Versioning

All HTTP endpoints use the `/api/v1` prefix. A breaking change creates a new version; additive
fields remain backward-compatible and domain payloads carry `schema_version` where persisted.
Errors use FastAPI validation responses and stable human-readable `detail` values. Streaming turn
responses use server-sent events with `data: {"text":"..."}` records and an `event: error` record
for generation failures. Responses may include `X-Request-ID` for diagnostics.

## Errors

Services raise the named errors in `backend/app/domain/errors.py` instead of a bare `ValueError`.
One exception handler (`backend/app/api/errors.py`) answers every one of them as
`{"detail": "<message>"}`, plus `"code"` when the error has one, with the status its class names:

| Error | Status | Meaning |
|---|---|---|
| `NotFoundError` | 404 | Something the request names does not exist. |
| `ConflictError` | 409 | The request is valid but clashes with the current state, such as a beat transition its status does not allow, a stale repair or a snapshot that fails its checks. |
| `InvalidInputError` | 422 | The request's content is not acceptable. It is also a `ValueError`. |
| `UnavailableError` | 503 | Something the request needs, such as the SX-5 framework, is unavailable for now. |

`TurnContextError` answers 409 for a missing campaign character and 503 for an unavailable
framework, with its `code`. Request bodies that fail their schema still get FastAPI's own 422.

## Domain glossary

- **Campaign**: durable play container linking one user character, a primary NPC, prompt settings,
  and active outline references.
- **Character**: normalized user or NPC identity, optionally with D&D-compatible mechanics and
  import provenance. Characters are imported or created before campaign attachment.
- **Act / Scene / Beat**: ordered outline hierarchy. Acts contain scenes; scenes contain beats;
  beats carry objectives, player-safe summaries, director notes, outcomes, and status history.
- **Turn**: immutable persisted player input, narration, LLM proposals, deterministic outcomes, and
  applied update IDs. Proposals are not authoritative until validated and applied by the backend.
- **Memory**: continuity record with visibility, confidence, and source-turn provenance.
- **Relationship**: directed participant pair with a continuous value from `-1.0` to `1.0`, label,
  visibility, and source-turn provenance.
- **World fact**: statement whose known/unknown/private status is separate from its player/director
  visibility and confidence.
- **Snapshot**: explicit campaign checkpoint containing campaign and turns plus an integrity digest;
  snapshots are created on request or named checkpoints, not after every turn.
- **Outline draft**: versioned Act/Scene/Beat proposal. Review is optional; regeneration preserves
  the previous version.

## Character and provider contracts

Character-card input is normalized in priority order: JSON, Markdown, embedded PNG, repair/complete,
then custom creation. Diagnostics and raw source provenance are preserved. The provider architecture
supports direct Flutter-to-OpenRouter BYOK (default) and backend-mediated requests. User keys are
stored in platform secure storage in direct mode; backend-mediated keys are request-scoped and never
persisted or logged. SX-5 source URL, version, and content hash are recorded when loaded.

## Authority and visibility

The LLM may produce narration and structured proposals. Deterministic backend code validates rules,
state transitions, memories, relationships, facts, and mechanical results. Player-visible context
must exclude director-private memories, facts, relationships, prompts, and imported source content.
