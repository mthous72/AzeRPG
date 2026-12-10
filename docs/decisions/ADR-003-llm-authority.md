# ADR-003: Rules and Fiction Authority

## Status

Accepted. Amended by ADR-009 and [ADR-010](ADR-010-standalone-distributions.md).

## Decision

The backend owns mechanical resolution and authoritative state. The LLM interprets results and proposes narrative or state changes that the backend validates.

## Consequences

Narrative output cannot directly mutate mechanical state, and structured extraction must be tested independently from prose generation.

## Amendment: approval of turn proposals (2026-12-08)

Structured turn proposals, such as `npc_state` updates, are applied automatically once the backend has validated them. Backend validation is the approval step: there is no separate user review.

- The model receives an explicit output contract (`STRUCTURED_OUTPUT_CONTRACT` in `backend/app/engine/turn_output.py`): one JSON object with `narration` and `proposals`.
- Only `narration` is streamed to the player. Proposals are parsed separately and never shown.
- `NPCStateEngine` checks each proposal against the allowed fields and value ranges. A proposal that fails validation rejects the whole turn, and nothing is saved.
- Applied proposals keep their ids in `Turn.applied_update_ids` and in the NPC's `update_history`, so every change can be traced to the turn that caused it.

**Why:** a review step would interrupt play after every turn, and the client has no review screen. The authority boundary stays the same: the model proposes, deterministic backend code decides. If a user-facing review step is needed later, proposals can be stored as pending at the point where they are applied now.

## Amendment: the engine runs on the device (2026-12-09)

The engine owns mechanical resolution and authoritative state wherever the campaign is stored: on the device for Android and desktop, on the backend for the web build. The model still only proposes; deterministic engine code validates and applies. See [ADR-009](ADR-009-engine-on-device.md).

## Amendment: the backend is removed (2026-12-10)

The backend was removed from the repository in #304, following [ADR-010](ADR-010-standalone-distributions.md). The `backend/` files named here are in the git history before #304. The engine on the device is the only authority; `STRUCTURED_OUTPUT_CONTRACT` is now `client/lib/engine/src/turn_output.dart`.
