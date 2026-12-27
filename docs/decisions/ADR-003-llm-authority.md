# ADR-003: Rules and Fiction Authority

## Status

Accepted. Amended by ADR-009, [ADR-010](ADR-010-standalone-distributions.md) and #519 (a rejected proposal is dropped and the turn is kept).

## Decision

The backend owns mechanical resolution and authoritative state. The LLM interprets results and proposes narrative or state changes that the backend validates.

## Consequences

Narrative output cannot directly mutate mechanical state, and structured extraction must be tested independently from prose generation.

## Amendment: approval of turn proposals (2026-12-08)

Structured turn proposals, such as `npc_state` updates, are applied automatically once the backend has validated them. Backend validation is the approval step: there is no separate user review.

- The model receives an explicit output contract (`STRUCTURED_OUTPUT_CONTRACT` in `backend/app/engine/turn_output.py`): one JSON object with `narration` and `proposals`.
- Only `narration` is streamed to the player. Proposals are parsed separately and never shown.
- `NPCStateEngine` checks each proposal against the allowed fields and value ranges. ~~A proposal that fails validation rejects the whole turn, and nothing is saved.~~ Superseded on 2026-12-12 by #519: a proposal that fails validation is left out and the turn is saved (see [the amendment below](#amendment-a-rejected-proposal-is-dropped-and-the-turn-is-kept-2026-12-12)).
- Applied proposals keep their ids in `Turn.applied_update_ids` and in the NPC's `update_history`, so every change can be traced to the turn that caused it.

**Why:** a review step would interrupt play after every turn, and the client has no review screen. The authority boundary stays the same: the model proposes, deterministic backend code decides. If a user-facing review step is needed later, proposals can be stored as pending at the point where they are applied now.

## Amendment: the engine runs on the device (2026-12-09)

The engine owns mechanical resolution and authoritative state wherever the campaign is stored: on the device for Android and desktop, on the backend for the web build. The model still only proposes; deterministic engine code validates and applies. See [ADR-009](ADR-009-engine-on-device.md).

## Amendment: the backend is removed (2026-12-10)

The backend was removed from the repository in #304, following [ADR-010](ADR-010-standalone-distributions.md). The `backend/` files named here are in the git history before #304. The engine on the device is the only authority; `STRUCTURED_OUTPUT_CONTRACT` is now `client/lib/engine/src/turn_output.dart`.

## Amendment: a rejected proposal is dropped and the turn is kept (2026-12-12)

Changed by #519. The story the player read stands. A proposal that fails validation, of any type, is left out and the turn is saved with its narration and its other proposals. This replaces the 2026-12-08 rule that one failed proposal rejected the whole turn.

- An `npc_state` proposal the engine refuses, such as one with an unknown field, a null field or a score outside -1 to 1, is dropped whole. It is never clamped or fixed. The NPC proposals before and after it are still applied, in order.
- A proposal whose envelope is malformed, such as a `reason` over 1,000 characters or a `type` over 100, is dropped. So is one holding a number that cannot be stored, such as `1e999`.
- `Turn.applied_update_ids` and the NPC's `update_history` hold only the proposals that were applied. A dropped proposal stays in `proposed_updates` only when its envelope was valid.
- The player is not told. The `turn_stream` event counts the drops (`npc_proposals_rejected`, `proposal_envelopes_rejected`), as it already did for beat, fact, location, move and mechanical proposals.
- A reply that cannot be read at all still fails the turn (`model_invalid_output`): there is no narration to keep. So does narration that differs from what the player was shown.

**Why:** every proposal type added after 2026-12-08 already dropped a bad proposal and kept the turn, and #481 keeps the narration of a reply cut off at its limit. Failing the turn for one bad NPC update threw away the story the player had just read and the request they had paid for, and a retry told a different story. Relationship campaigns, which send NPC updates almost every turn, hit it most. The authority boundary is unchanged: the model proposes, and deterministic engine code decides what is applied.

## Note: what the engine's D&D 5e rules are read from (2026-12-26)

The engine decides, and in a D&D 5e campaign what it decides is the SRD 5.2.1's rule. Read the rule
in [mthous72/dnd-5e-srd-markdown](https://github.com/mthous72/dnd-5e-srd-markdown) before writing or
changing one: see [srd-data-sources.md](../architecture/srd-data-sources.md#rules-reference-for-decisions).
