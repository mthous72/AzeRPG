# ADR-003: Rules and Fiction Authority

## Status

Accepted

## Decision

The backend owns mechanical resolution and authoritative state. The LLM interprets results and proposes narrative or state changes that the backend validates.

## Consequences

Narrative output cannot directly mutate mechanical state, and structured extraction must be tested independently from prose generation.
