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

Reconnect handling, crash reporting, performance validation, and Android internal testing. Local-first storage replaced the offline read-only cache; a staging deployment is needed only for the web build.

## M6 — MVP Release

Pilot feedback incorporated, migration/recovery validated, release monitoring active, and MVP release gate satisfied.

Detailed implementation work belongs in GitHub Issues and the project board.
