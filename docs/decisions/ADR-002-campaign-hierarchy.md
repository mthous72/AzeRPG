# ADR-002: Campaign Hierarchy

## Status

Accepted

## Decision

Represent campaigns as Acts containing Scenes containing Beats.

## Rationale

This gives the LLM a useful dramatic structure while allowing player actions to change scene-level and beat-level progression without forcing a linear plot.

## Consequences

Beat status transitions and outline revisions must be persisted and auditable.
