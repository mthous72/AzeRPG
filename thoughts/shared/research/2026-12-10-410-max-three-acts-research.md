---
date: 2026-12-10T22:42:37-05:00
researcher: mhouston-motzengineering
git_commit: fa57f83b3428764c6d1ee8a732d98f925a410336
branch: feat/issue-410-max-three-acts
repository: AzeRPG
topic: "#410: outlines have at most 3 acts (today 6)"
tags: [research, codebase, outline, engine, models, outline-review-page, fixtures]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: #410 outlines have at most 3 acts

**Date**: 2026-12-10T22:42:37-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: fa57f83b3428764c6d1ee8a732d98f925a410336
**Branch**: feat/issue-410-max-three-acts
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

Ticket #410 (part of epic #409): an outline has at most 3 acts; today the limit is 6. Requests with
more than 3 acts must be rejected in validation and in the outline form; the form offers 1 to 3;
outlines already saved with more than 3 acts still load and play; tests cover 3 (allowed) and 4
(rejected). Where does the act limit live, what reads it, and what depends on it?

## Summary

- The only engine limit on acts is the `act_count` field of `_outlineParameters()`
  (`client/lib/engine/src/models.dart:858`, `IntType(ge: 1, le: 6)`), shared by
  `OutlineParameters` and `OutlineRequest`.
- Stored outlines are **not** checked against the request schema. They are `OutlineDraft`s, whose
  `acts` field is `ListType(..., min: 1)` with no maximum (`models.dart:914`). Every load path
  (`engine_state_store.dart:88`, `campaign_bundle.dart:301`, outline edits/progress) uses
  `OutlineDraft.validate`. The request is not persisted with the outline.
- `OutlineRequest.validate` is called on new generation only (`outline_service.dart:133`); a
  failure becomes `OutlineException.requestInvalid` with the generic text "Check the outline brief
  and sizes, then try again." (no act number in it).
- The form (`client/lib/screens/outline_review_page.dart`) hard-codes 6 in two places: the Acts
  dropdown max (`:475`) and the regenerate clamp `outline.acts.length.clamp(1, 6)` (`:187`).
- The limit is also recorded in frozen parity fixtures: `fixtures/engine/schemas.json:1023,1059`
  (`int[ge=1,le=6]`) and `fixtures/engine/models.json:35` (act_count 7 → "less than or equal to 6").
  The backend Python port no longer exists (removed in #304); there is no `backend/` directory.

## Detailed Findings

### Engine schema (`client/lib/engine/src/models.dart`)

- `_outlineParameters()` (`:855-862`): `mode`, `brief` (1-10000), `act_count` (`ge 1, le 6`,
  default 1), `scenes_per_act` (`ge 1, le 8`, default 2), `beats_per_scene` (`ge 1, le 12`,
  default 3), `constraints`.
- `OutlineParameters` (`:865-879`) and `OutlineRequest` (`:881-896`, adds nullable `campaign_id`)
  both build from that list. `OutlineRequest.copyWith` uses `schema.updated` (`:892-893`).
- `OutlineDraft` (`:898-`): `acts` is `ListType(ModelType(Act.schema), min: 1)` (`:914`) with no
  upper bound; cross-checks at `:937-945` are about ID consistency, not counts.
- Both schemas are registered in `engineSchemas` (`:1305-1306`) which the schema parity test reads.

### Where the request is validated

- `OutlineService.generate` (`client/lib/services/outlines/outline_service.dart:128-139`) is the
  only production call to `OutlineRequest.validate`; `EngineValueError` →
  `OutlineException('Check the outline brief and sizes, then try again.', code: requestInvalid)`.
- Nothing else in `client/lib` calls `OutlineParameters.validate`/`OutlineRequest.validate`.

### Where stored outlines are read (no act limit)

- `client/lib/services/engine_state_store.dart:88` — `OutlineDraft.validate(row['outline'])`.
- `client/lib/services/portable/campaign_bundle.dart:301` — bundle import reads outlines with
  `engine.OutlineDraft.validate`.
- `client/lib/engine/src/outline_edits.dart:265`, `outline_progress.dart:191`,
  `location_edits.dart:474`, `outline_service.dart:183,232` — all `OutlineDraft.validate`.
- `fixtures/upgrade/` bundles and SQLite fixtures hold saved outlines; `upgrade_fixture_writer_test`
  writes `act_count: 1`.

### Outline form (`client/lib/screens/outline_review_page.dart`)

- State `_acts = 1` (`:51`); sent as `'act_count': _acts` (`:163`).
- `_regenerate` pre-fills from an existing outline: `_acts = outline.acts.length.clamp(1, 6)`
  (`:187`), `_scenes ... clamp(1, 8)`, `_beats ... clamp(1, 12)`. With an older 4-6 act outline,
  this clamp is what keeps the dropdown value inside its items.
- `_sizeField(label, key, value, max, onChanged)` (`:413-430`) builds a `DropdownButton<int>` with
  items 1..max. Acts call: `_sizeField('Acts', 'outline-acts', _acts, 6, ...)` (`:475`).
- Rendering an outline (`:543-553`) iterates `outline.acts` with no count limit, so 4-6 act
  outlines display.

### Providers and token estimate

- `outlineOutputTokens` (`client/lib/engine/src/outline_reply.dart:94-99`):
  `400 + acts*80 + scenes*160 + beats*220`, capped at 32768. At the new max (3 acts, 8 scenes,
  12 beats) the estimate is 67,840, so it is still capped at 32768.
- `readOutlineReply` checks the reply has exactly `request.actCount` acts (`:139`).
- `OutlineGenerator.buildPrompt` (`client/lib/engine/src/outline.dart:52-68`) prints
  `Acts: ${request.actCount}`. Instructions text (`outline_reply.dart:35`) has no number.
- `DeterministicOutlineProvider` (`outline.dart:85-`) loops `actCount`; 8 template places cycle
  by scene index — no dependency on 6.
- `RelationshipOutlineProvider` (`client/lib/engine/src/campaign_type.dart:174-275`) maps acts,
  scenes and beats onto a 5-stage arc via `_stageAt(index, count)` (`:166-168`). With 3 acts the
  act titles are stages 0, 1 and the last (Meeting, Growing trust, Resolution). Scene/beat stages
  use the total scene/beat counts, so all 5 stages still appear when there are ≥5 scenes/beats.
- `story_map.dart:30` only mentions `outlineOutputTokens` in a comment.

### Tests and fixtures that use more than 3 acts or the 6/7 limit

- `client/test/engine/engine_test.dart:548-575` — relationship template, `act_count: 5`,
  `scenes_per_act: 1`, expects 5 scenes with 5 distinct stage places.
- `client/test/relationship_campaign_test.dart:79-106` — `request(acts: 5, scenes: 1, beats: 2)`,
  expects act titles "Act 1..5" for all five stages and 10 beat titles.
- `client/test/engine/outline_reply_test.dart:393-401` — `request(acts: 6, scenes: 8, beats: 12)`
  expects 32768.
- `client/test/outline_service_test.dart:506-519` — `act_count: 7` refused (still refused at 3;
  4 is the case the ticket names).
- `client/test/outline_review_page_test.dart:246-263` picks "2" in the acts dropdown;
  `:700-` uses 3 acts. Both remain inside 1-3.
- `fixtures/engine/schemas.json:1021-1025` and `:1057-1061` — `int[ge=1,le=6]` for
  `OutlineParameters.act_count` and `OutlineRequest.act_count`; `schema_parity_test.dart:66-87`
  compares field types exactly.
- `fixtures/engine/models.json:35` ("outline request limits") — `act_count: 7` with expected msg
  "Input should be less than or equal to 6"; run by `parity_test.dart`.
- `fixtures/engine/engines.json:187,191,193` use `act_count` 3, 2, 0 — inside or below range.
- Other tests use `act_count` 1-3.

### Fixture policy (`fixtures/engine/README.md:48-56`)

Fixtures are frozen; "a deliberate change to existing behaviour is made by editing the affected
`expected` values by hand, in the same pull request, and saying why in its description". The same
applies to `schemas.json`: "change a model's entry only when the model is meant to change."

### Docs and user-facing text

- `docs/platform-support.md:318-332, 386-389` describe the outline form and generation
  ("the numbers of acts, scenes in each act and beats in each scene") without stating limits.
- `docs/platform-support.md:249-252` describes the relationship arc spread across acts.
- No doc or UI string states "6 acts". The `requestInvalid` message is generic.
- `thoughts/shared/plans/2026-12-10-issue-352-outline-scene-locations-plan.md:584` mentions
  "48 scenes (6 acts × 8 scenes)" (historical).

## Code References

- `client/lib/engine/src/models.dart:858` — `act_count` limit `le: 6`
- `client/lib/engine/src/models.dart:914` — `OutlineDraft.acts`, `min: 1`, no max
- `client/lib/services/outlines/outline_service.dart:133-139` — request validation and error text
- `client/lib/services/engine_state_store.dart:88` — stored outlines loaded via `OutlineDraft`
- `client/lib/screens/outline_review_page.dart:187` — regenerate clamp `(1, 6)`
- `client/lib/screens/outline_review_page.dart:475` — Acts dropdown max `6`
- `client/lib/engine/src/outline_reply.dart:94-99` — `outlineOutputTokens`
- `client/lib/engine/src/campaign_type.dart:166-168` — `_stageAt`
- `fixtures/engine/schemas.json:1023,1059` — frozen `int[ge=1,le=6]`
- `fixtures/engine/models.json:35` — frozen "less than or equal to 6" error

## Architecture Documentation

Request limits live in one shared field list in the engine models; the service validates the
request once on generation and saves an `OutlineDraft`, which is validated by its own schema
everywhere it is read. The form mirrors the engine limits with literal numbers. Engine parity is
held by frozen fixtures that are edited by hand only for deliberate behaviour changes.

## Historical Context (from thoughts/)

- No research or plans exist for #409-#412.
- `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md:336` records the
  dropdown keys and ranges (`outline-acts` 1–6, scenes 1–8, beats 1–12).
- `thoughts/shared/plans/2026-12-10-issue-352-outline-scene-locations-plan.md:198` raised the
  scene estimate in `outlineOutputTokens` from 120 to 160.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-352-outline-scene-locations-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md`

## Open Questions

1. Frozen fixtures: edit `schemas.json` (`le=6` → `le=3`, two entries) and the `models.json:35`
   expected message by hand per the fixtures README, or record the new limit as a documented
   "Where the port differs" exception? The README's rule points to editing by hand.
2. Relationship tests with 5 acts (`engine_test.dart:548`, `relationship_campaign_test.dart:79`):
   rewrite them to 1 act × 5 scenes (all five stages/places still appear) or 3 acts with new
   expected titles?
3. Regenerating from an older 4-6 act outline: the form clamp will become `(1, 3)`, silently
   reducing acts. Is a note to the player wanted, or is silent clamping acceptable?
4. Should `outlineOutputTokens` change now? The 32768 cap is unchanged at 3 acts; #412 replaces it
   with 10k tokens per act, so this ticket may leave it alone (only the `acts: 6` test input must
   drop to 3).
5. Should the form's limit come from a shared engine constant (e.g. `maxOutlineActs`) instead of a
   second literal `3`?
