# Domain Contracts

Every distribution is standalone ([ADR-010](../decisions/ADR-010-standalone-distributions.md)), so
there is no HTTP API. The Python backend's `/api/v1` contract was removed with the backend in #304;
it is in the git history before that, as `docs/architecture/api-contracts.md`.

## Versioning

Persisted data carries explicit versions: the device database's `schemaVersion`
(`client/lib/services/local_database_io.dart`) and the portable bundle's format version
([Portable bundle](portable-bundle.md)). Outline drafts track their own revision lineage. An
additive field stays compatible; anything else needs an upgrade step for data already saved, which
`client/test/upgrade_fixtures_test.dart` checks against data from earlier builds
(`fixtures/upgrade`).

## Errors

The engine raises named errors (`client/lib/engine/src/errors.dart`) instead of bare exceptions:

| Error | Meaning |
|---|---|
| `InvalidInputError` | The content is not acceptable. |
| `ValidationError` | A model failed its schema, with every problem listed in order. |
| `ConflictError` | The request is valid but clashes with the current state, such as a beat transition its status does not allow, or a snapshot that fails its checks. |
| `TurnContextError` | A turn could not be built: a campaign character is missing, or the SX-5 framework is unavailable. Carries a `code`. |
| `TurnGenerationError` | The model's reply could not be used for the turn. Carries a `code`. |

The codes are the categories listed in [observability.md](../operations/observability.md#categories).

## Domain glossary

- **Campaign**: durable play container linking one user character (none in a game master story,
  [ADR-018](../decisions/ADR-018-game-master-stories.md)), an optional primary NPC (a
  campaign made from cards with no NPC has none, #432), prompt settings, and active outline
  references.
- **Character**: normalized user or NPC identity, optionally with fifth-edition-compatible
  mechanics and import provenance. The mechanics may come from an SRD 5.2.1 character sheet
  ([ADR-012](../decisions/ADR-012-srd-character-sheets.md)). Characters are imported or created
  before campaign attachment.
- **Act / Scene / Beat**: ordered outline hierarchy. Acts contain scenes; scenes contain beats;
  beats carry objectives, player-safe summaries, director notes, outcomes, and status history.
- **Turn**: immutable persisted player input, narration, LLM proposals, deterministic outcomes, and
  applied update IDs. Proposals are not authoritative until the engine validates and applies them.
- **Memory**: continuity record with visibility, confidence, and source-turn provenance.
- **Relationship**: directed participant pair with a continuous value from `-1.0` to `1.0`, label,
  visibility, and source-turn provenance.
- **World fact**: statement whose known/unknown/private status is separate from its player/director
  visibility and confidence.
- **Location**: a place in a campaign, known by what it is inside and what it is linked to, with
  player/director visibility and a visited/heard-of status (ADR-011).
- **Snapshot**: a restore point saved with every turn, in the turn's own transaction: its sequence,
  time and the engine state the turn left. All but the latest keep only their changes (see
  [data-model.md](data-model.md#snapshots-as-changes)).
- **Outline draft**: versioned Act/Scene/Beat proposal. Review is optional; regeneration preserves
  the previous version.

## Character and provider contracts

Character-card input is normalized in priority order: JSON, Markdown, embedded PNG, repair/complete,
then custom creation. Diagnostics and raw source provenance are preserved. The app talks to each
campaign's provider directly with the player's own key for it: OpenRouter, a catalog provider, a
built-in paid provider or a custom server ([ADR-014](../decisions/ADR-014-multiple-inference-providers.md),
[ADR-015](../decisions/ADR-015-built-in-paid-providers.md)). Keys are kept in platform secure storage
and never persisted anywhere else or logged (ADR-007). The SX-5 source URL and content hash are
checked when it is loaded.

## Authority and visibility

The LLM may produce narration and structured proposals. The engine's deterministic code validates
rules, state transitions, memories, relationships, facts, and mechanical results (ADR-003).
Player-visible context must exclude director-private memories, facts, relationships, prompts, and
imported source content.
