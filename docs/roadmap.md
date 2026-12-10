# Roadmap

## M0 — Foundation

Repository conventions, CI, application shells, configuration, test harness, and architecture decisions.

## M1 — First Playable Session

Campaign persistence, character creation, primary NPC, SX-5 context, OpenRouter streaming, and the first playable turn.

## M2 — Character System

Markdown, JSON, and PNG import; validation; repair; provenance; NPC management.

## M3 — Living Campaign

Campaign briefs, Acts, scenes, beats, outline review, adaptive progression, and pacing prompts, built in the client's engine ([ADR-009](decisions/ADR-009-engine-on-device.md)). It starts with the engine port, local schema v4 and bundle format v2.

## M4 — Narrative Rules and Continuity

Narrative checks, NPC state, memories, relationships, journal, timeline, recaps, and continuity warnings, built in the client's engine.

## M5 — Android Beta

Reconnect handling, crash reporting, performance validation, and Android internal testing. Local-first storage replaced the offline read-only cache. Every distribution is standalone, so no staging deployment is needed ([ADR-010](decisions/ADR-010-standalone-distributions.md)).

## M6 — MVP Release

Pilot feedback incorporated, migration/recovery validated, release monitoring active, and MVP release gate satisfied.

## After the MVP

Play without game rules, and relationship roleplay. These have issues but no milestone yet.

- A narrative play style for a campaign: no dice, hit points or conditions, and no rules text in the prompt (#286). Campaigns made before it keep the rules style.
- Characters with no game statistics in narrative campaigns (#287).
- A relationship campaign type: outlines that follow a relationship arc, prompts and pacing shaped for it (#288).
- How the relationship is going, shown during play and in the journal (#289).
- Structured content limits for relationship roleplay, sent as protected instructions; romantic content only between adult characters (#290).

Detailed implementation work belongs in GitHub Issues and the project board.
