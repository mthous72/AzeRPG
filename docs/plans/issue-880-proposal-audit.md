# Issue #880: what the model may propose and what the engine rejects

Part of epic #868. Read-only investigation of the code at `dd8fe26` (main, 2026-12-17). No engine change.

## Summary

- The engine already shows the model a list for most closed values (targets, beat statuses, visibility, place kinds, resources, items on the Sheet line). Free text remains for **condition names**, **item names** and the **fields of `npc_state`**.
- Rejections are never lost: `applyProposals` rejects one proposal and applies the rest (#519). The gap is **measurement and feedback**, not validation.
- `mechanical_change` rejections are counted (`mechanical_rejected`) but their reason is not logged, and the player is never told. Location and move rejections already log fixed-word reasons. That makes the largest proposal family the least observable.
- No rejection rate can be measured from the repository. The long-campaign fixture is scripted so that the engine accepts every proposal (the test fails otherwise), so a replay gives zero by construction. The counts below are reasoned estimates; recommendation 1 produces real ones.
- Three recommendations are filed as children of #868; eight are declined with reasons.

## Per proposal type

Rejection text is always a fixed phrase and never the model's own words (`ProposalRejection.problem`, `RejectedMechanicalProposal.problem`). "Counted" means a count in the turn trace (`turn_stream_client.dart`, the `trace` map around line 190).

| Proposal | 1. What the prompt says about legal values | 2. What the engine checks and does with a bad value | 3. How the player finds out | 4. Counted? | Est. rejections |
|---|---|---|---|---|---|
| `mechanical_change` `damage` / `healing` | Target is a list (`"player"`, `"npc"` or a listed name); amount "whole number" (`turn_mechanics.dart:222`) | `_read` (`turn_mechanics.dart:970`): unknown fields, unknown target, amount not an int in 1..1000, no hit points recorded, dead target. Rejects that proposal only | Nothing | Count only (`mechanical_rejected`), no reason | low |
| `condition_added` / `condition_removed` | Free text: "such as poisoned, prone or frightened" (`:223`) | Missing or over 100 characters rejects. An unknown name is **kept** and reported (#877). Removing a condition the character lacks is a warning | Warning for unknown and for missing conditions (`continuity_warnings.dart:185-205`) | Count only for rejections | low; typos are kept, so they are not rejections |
| `xp_gained` | Instruction text gives the range in words (`:256`) | Campaign must use XP, target player, int 1..max (`_readExperience`) | Nothing | Count only | very low |
| `item_gained` / `item_used` / `item_lost` | "Name it as the Sheet line lists it" (`:273`). The Sheet line shows items up to a 120 token budget, then "and N more" (`sheet_summary.dart:121`) | Item name valid, amount 1..max; use or loss needs a match: exact name, else the single item whose name contains it or is contained in it (`inventory.dart` `_find`). No match or two matches rejects | Nothing | Count only | medium (invented or paraphrased names, items hidden by "and N more") |
| `gold_changed` | "whole number, positive to gain, negative to spend" | Non-zero int in range; spending more than held rejects (`changeGold`) | Nothing | Count only | low to medium (a purchase the character cannot afford) |
| `resource_spent` / `resource_restored` | Resource names listed on the character's line, spell slot as `spell_slots_<level>` (`:264`) | `resourceKey` accepts case, spaces and hyphens as underscores; no match rejects. Spending more than is left rejects (`rests.dart:108`) | Nothing | Count only | low to medium (slot already spent) |
| `short_rest` / `long_rest` | Described; `hit_die` sizes described | Dead or 0 hit points rejects; unknown die size rejects | Nothing | Count only | low |
| `npc_state` | Field list with ranges (`turn_output.dart:15-30`) | `NpcStateUpdateProposal.validate`: unknown field, a score outside -1..1, empty strings reject the **whole** proposal, never clamped (`turn_resolution.dart:101`) | Nothing | Yes: `npc_proposals_rejected` | low to medium |
| `memory` / `relationship` / `world_fact` | Fields listed; "only those characters may be named" (`campaign_facts.dart:140`) | Unknown fields, unknown character, self-relationship, already recorded, over the per-turn cap of 5 | Nothing | Yes: `fact_proposals_rejected`, no reason | low |
| `location` | Fields and closed lists of kinds, directions, distances, visibility (`location_proposals.dart:71`) | Parts that are wrong (alias, parent, link) are dropped and the rest kept; whole proposal rejected for a skipped place or no name | Nothing | Yes, with fixed-word reasons and repairs | low to medium |
| `move` | "Name a known place, or one this turn proposes" | Unknown place rejects; mis-keyed name fixed (`MoveRepair`) | Nothing | Yes, with fixed-word reasons | low |
| `beat_transition` | Closed list of three statuses (`outline_progress.dart:31`) | Only when the turn was offered a beat, exactly one status field | A note under the story (`rejectedBeatProposals`) | Yes | very low |
| `continuity_warning` | One-sentence shape, cap on count | Exactly one `problem` string | The warning itself is the player-facing output | Yes: `continuity_warnings_rejected` | very low |
| Outline edits (split, replace, reorder; `outline_edits.dart`) | Not a turn proposal. The player edits the outline, and the engine's `beatEdits` refuses operations on finished or active beats | Typed errors, never model text | Shown by the editor | n/a | n/a |
| Envelope (`type`, `updates`, `reason`) | Described once in the output contract | A malformed envelope is dropped and the turn kept (`buildTurn`, #519) | Nothing | Yes: `proposal_envelopes_rejected` | very low |

Applying order is fixed: at most 8 mechanical changes are applied per turn (`maxMechanicalChanges`); any beyond that are rejected with "too many in a turn".

## What the audit found

1. **The largest family is the least observable.** Most of the types are `mechanical_change` kinds (damage, healing, conditions, XP, items, gold, resources, rests), yet its rejections have no reason in the trace (location and move have one) and no player-facing note (beats have one).
2. **The player reads a story the engine did not follow.** When "she spends a slot" is rejected, the narration stands and the sheet does not change. A condition the engine cannot apply gets a warning; a spend or an item loss does not.
3. **Closed lists mostly exist.** Resources and targets are listed on each character's line, beats and visibility are enums. Rule text must stay out of the prompt data (ADR-012), but names are not rule text.
4. **Two free-text spots have a list available now:** the condition names (the conditions table, #876, makes the list one constant) and the carried items (the engine holds the list but the prompt truncates it).
5. **Strict rejection of whole `npc_state` proposals is deliberate** ("dropped whole, never clamped or fixed"), a safety property for LLM output (Safety rules: validate LLM output before applying).

## Comparison with natural_20.py (`natural20/llm_controller.py`)

| Their pattern | Fit for a narrative engine |
|---|---|
| The engine lists the legal actions and the model answers by index | **Partly.** There is no fixed action menu in narration, so an index answer does not fit. The part that fits is *listing the legal values for a field the model fills in* (conditions, items). |
| Each action annotated with odds and damage | Does not fit: AzeRPG rolls after narration (narrative checks), not before choosing. |
| A bad index falls back to a heuristic | We already reject one proposal and apply the rest. A heuristic that guesses what the model meant is the thing to avoid (a wrong guess changes state silently). `resourceKey` and `_find` forgive case and spacing only, which is as far as this should go. |
| A lone legal action is taken without asking | Does not fit. |
| DM tools mutate hit points and status with admin rights and no rules check | **Do not copy.** Every change here keeps passing through the validators. |

## Recommendations, ranked

| # | Recommendation | Decision |
|---|---|---|
| 1 | Log a fixed-word reason (and the proposal change type) for every mechanical, NPC and fact rejection, with no model text, so rejection counts per type become possible. Locally only. | **File** (child of #868) |
| 2 | Tell the player when a mechanical proposal was rejected, as an engine continuity warning ("The story spent a spell slot, but the engine could not apply it: not enough of it is left"), like the missing- and unknown-condition warnings. | **File** |
| 3 | Name the table's conditions in the `condition_added` instruction instead of three examples. Keep free text legal (`stable`, `dead` and story states are kept and warned about today). | **File** |
| 4 | A "choose from these" list of resource keys. | Decline: already listed on each character's line, and the match tolerates case, spaces and hyphens. Remaining failures are "not enough is left", which a list cannot prevent. |
| 5 | List every carried item for `item_used` / `item_lost`. | Decline for now: matching is already forgiving and the Sheet line says "and N more". Revisit when recommendation 1 shows the count of "the character does not have it". |
| 6 | Clamp out-of-range `npc_state` scores instead of rejecting. | Decline: the engine's rule is to reject, never repair, model output. |
| 7 | Answer-by-index protocol for proposals. | Decline: no fixed menu in narration (see comparison). |
| 8 | A closed list of place names for `move` / `location`. | Decline: known places are already in the prompt, the heading says to use them, and reasons are already logged. |
| 9 | A closed list of character names for facts. | Decline: the contract already says only listed characters may be named. |
| 10 | A heuristic fallback that guesses the intended value. | Decline: silent state changes from a guess, the pattern flagged above. |
| 11 | Replay stored turns to count rejections. | Decline: the fixtures are scripted to be accepted, and real turns live on players' devices. Recommendation 1 is the way to count. |

## Child issues

Filed as sub-issues of #868.

1. #916: log the reason for each rejected mechanical, NPC and fact proposal.
2. #917: warn the player when a mechanical proposal is rejected.
3. #918: name the conditions table's conditions in the condition instruction.

## Limits

- Estimates in the table are judgments from the code, not measurements.
- The prompt text was read in the source constants. I did not run a model.
- Declined items can be reopened once recommendation 1 gives numbers.

> **Update (#916):** mechanical, NPC and fact rejections now log fixed-word reasons (`mechanical_rejection_reasons`, `npc_rejection_reasons`, `fact_rejection_reasons`), so the "Count only" cells in the table above can be filled from the trace. See `docs/operations/observability.md`.
