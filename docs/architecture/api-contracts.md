# API and Domain Contracts

## Versioning

All HTTP endpoints use the `/api/v1` prefix. A breaking change creates a new version; additive
fields remain backward-compatible and domain payloads carry `schema_version` where persisted.
Errors use FastAPI validation responses and stable human-readable `detail` values. Streaming turn
responses use server-sent events with `data: {"text":"..."}` records and an `event: error` record
for generation failures. Responses may include `X-Request-ID` for diagnostics.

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
