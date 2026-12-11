---
date: 2026-12-11T05:24:40-05:00
researcher: mhouston-motzengineering
git_commit: 46b8fed29a4506143ffc25fac7252eb69937ddd6
branch: fix/issue-407-nova-turn-places
repository: AzeRPG
topic: "Issue #407: places from Amazon Nova Lite turn replies are not parsed"
tags: [research, codebase, turn-output, location-proposals, move-proposals, reply-json, diagnostics]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #407, places from Amazon Nova Lite turn replies are not parsed

**Date**: 2026-12-11T05:24:40-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 46b8fed (main after PR #414, #408)
**Branch**: fix/issue-407-nova-turn-places
**Repository**: AzeRPG

## Research Question

On the Android v0.1.0 build (fa57f83), places named in Amazon Nova Lite turn replies never reach the
map or the Places list. Meta Muse Ember works on the same build. How does a TURN reply go from the
streamed model output to applied location and move proposals? Does that path use `readReplyObject`
(#408) or its own parsing? Which plausible Nova Lite deviations give zero proposals, all-rejected
proposals, or a visible turn error? What contract does the turn send (any JSON mode)? What can a user
see to tell "no proposals" from "rejected"? Could the token budget truncate the location block?

**Limitation**: no real Nova Lite turn reply has been captured. Everything below is about which reply
shapes the code accepts, drops or refuses, not about what Nova actually sent.

## Summary

- The turn path does **not** use `readReplyObject`. It uses its own `parseProviderResponse`
  (`turn_output.dart:71-93`) and the streaming `NarrationStream` (`turn_output.dart:115-297`). Both
  only treat a reply as structured when its first non-space character is `{`, optionally behind a
  whole-reply code fence. Anything else is **plain narration with zero proposals, and no error**.
- The parse has a hard invariant: the parsed `narration` must equal what was streamed to the player
  (`turn_resolution.dart:32-36`). The streamer decides "plain vs structured" from the first
  characters, so a reply with prose before the JSON streams the raw JSON to the player as narration.
- Behaviour is frozen by parity fixtures (`fixtures/engine/turn_output.json`, cases `parse 0-49`
  and `stream:*`), e.g. `parse 33` pins `"Sure! {...}"` as plain narration, `parse 28` pins trailing
  text after the object as `model_invalid_output`, `parse 48` pins `"Narration"` casing as an error.
- Proposal filtering is by exact type string: `proposal.type == 'location'`
  (`location_proposals.dart:221-224`, `device_turn_engine.dart:548-551`) and `== 'move'`
  (`move_proposals.dart:91-94`). A different type string (`"Location"`, `"place"`, `"new_location"`)
  is silently ignored and counted nowhere.
- Location payload checks are strict: any unknown key in `updates` rejects the whole proposal; any
  enum value outside the allowed set (kind, building_type, visibility, discovery, link direction,
  link distance), an explicit `null` for kind/description/visibility/discovery on a new place, or a
  `building_type` on a non-building rejects the whole proposal. Move payloads must have only `name`,
  naming a place already known or created earlier in the same turn.
- No `response_format` / JSON mode is sent (`openrouter_client.dart:219-230`); the format is only
  asked for in prose (`structuredOutputContract`, `locationContract`, `moveContract`).
- Diagnostics: the Turn events page shows every `turn_stream` field as JSON, including
  `places_created`, `places_updated`, `location_proposals_rejected`, `location_parts_dropped`,
  `moved`, `move_proposals_rejected`. There is **no** field for "reply was structured" or "how many
  proposals/location proposals were read", so "plain-text reply", "no location proposals", and
  "wrong type string" all look identical (all zeros). Non-zero `*_rejected` identifies the rejected case.
- Truncation does not silently drop places: `finish_reason == 'length'` becomes a visible
  `provider_truncated` error, and a cut-off JSON object becomes `model_invalid_output`. Default turn
  budget is 2048 output tokens (`models.dart:26`); budgets are being handled separately.
- #352 (5787165) only added outline functions to `location_proposals.dart` (`applyOutlinePlaces`,
  `OutlinePlaces`, `outlinePlacesHeading`) plus a doc comment in `locations.dart`; it removed or
  changed no line of the turn path. No release-only (`kReleaseMode`/`kDebugMode`) branches exist in
  `client/lib`.

## Detailed Findings

### 1. Request: prompt and contract (no JSON mode)

- `engineInstructions` (`client/lib/engine/src/context.dart:29-31`) ends with
  `structuredOutputContract` (`turn_output.dart:25-33`): "Respond with exactly one JSON object and
  nothing else: no Markdown and no code fences ... Put "narration" first ...
  `{"narration": ..., "proposals": [...]}`". Its only example proposal is `npc_state`.
- On device turns `locations: true` (`device_turn_engine.dart:200`), so `loadCampaignContext`
  appends `locationContract` then `moveContract` to the engine instructions
  (`context.dart:327-328`), followed by hidden places and the scene place (`context.dart:329-330`).
- `locationContract` (`location_proposals.dart:58-70`) shows the proposal shape
  `{"type": "location", "updates": {...}, "reason": "<why>"}`. Its template is not valid JSON:
  enum alternatives are written inline, e.g. `"kind": "region", "settlement", "building", ... or
  "other"`, `"distance": "near", "medium" or "far"`. Directions are listed as `north, north_east, ...`.
  Same observation was made for the outline contract in #408.
- `moveContract` (`move_proposals.dart:20-23`): `{"type": "move", "updates": {"name": ...},
  "reason": ...}`, at most one per turn, naming a known place or one proposed this turn.
- `streamChat` (`client/lib/services/openrouter_client.dart:207-230`) sends `model`, `messages`,
  `temperature`, `max_tokens`, `stream: true`, `usage: {include: true}`. No `response_format`,
  no tools, no provider routing hints.

### 2. Streaming and plain-vs-structured decision

- `DirectTurnProvider.stream` (`client/lib/services/turns/direct_turn_provider.dart:167-226`)
  writes every chunk to `raw` and feeds it to `NarrationStream`, yielding only the returned text to
  the player. After the stream, `narration.finish()` flushes held text, then `engine.save(raw:,
  shown: narration.emitted)`.
- `NarrationStream._decideMode` (`turn_output.dart:163-182`): after left-stripping, `{` means
  structured; a leading ```` ``` ```` waits for the fence line and checks whether the body starts
  with `{`; anything else is plain (`_structured = false`) and every later chunk passes through
  unchanged (`feed`, lines 139-149).
- In structured mode only the decoded value of the top-level `narration` string is emitted
  (`_advance`, `_structureStep`, lines 189-268). Key order does not matter.

### 3. Final parse: `parseProviderResponse`

`turn_output.dart:71-93`:
1. `_stripCodeFence` removes one fence around the whole reply (lines 49-58).
2. If the body does not start with `{` -> returns `(raw, [])`: plain narration, zero proposals.
3. `pyJsonDecode(body)`; a `FormatException` (including any text after the closing brace) ->
   `model_invalid_output`.
4. Not a map, `narration` not a non-blank string, `proposals` present but not a list (including
   `null` or a single object), or any item not a map -> `model_invalid_output`.
5. Missing `proposals` key -> empty list. Unknown top-level keys are ignored (`parse 25`).

`buildTurn` (`turn_resolution.dart:23-53`) then requires `narration == shown` (line 32) and validates
each proposal with `TurnProposal.schema` (`models.dart:1137-1160`):
- `before` maps `{"type","updates"}` (or legacy `"data"`) to `{"type","payload"}`; a non-map
  `updates` becomes `{"value": ...}`.
- Allowed proposal keys after mapping: `id`, `type`, `payload`, `source`, `reason`. Any other key
  (e.g. a flat proposal `{"type":"location","name":"X"}`) is `extra_forbidden`
  (`schema.dart:708-713`) -> `invalidUpdate()` -> the whole turn fails with
  `model_invalid_update` ("The model proposed a change that could not be applied. Try again.").
- `reason` must be a string of at most 1000 characters; `type` a 1-100 char string.

`applyTurn` -> `applyNpcProposals` (`turn_resolution.dart:62-92`): an invalid `npc_state` proposal
also fails the whole turn with `model_invalid_update`.

### 4. Applying location proposals

`DeviceTurnEngine.save` (`device_turn_engine.dart:350-504`) calls `_locations` (lines 547-563), which
returns empty `LocationChanges` when no proposal has type `location` exactly, else
`applyLocationProposals` (`location_proposals.dart:216-341`):
- Only proposals with `type == 'location'` are read. If the stored map does not fit together every
  proposal is rejected ("the campaign's places do not fit together").
- After `maxLocationsPerTurn = 3` applied, the rest are rejected.
- `_change` (`location_proposals.dart:847-1074`) rejection reasons:
  - any `updates` key outside `_proposalFields` (`name, aliases, kind, building_type, description,
    parent, links, visibility, discovery`) -> "it has fields a place does not" (line 856). So
    `reason`, `type`, `location_type`, `id`, `notes`, camelCase `buildingType` inside `updates`
    reject the proposal.
  - `name` missing/blank/non-string -> "it names no place" (line 860).
  - new place: `Location.validate` (`locations.dart:184-230`) with `kind` not in
    `region|settlement|building|room|wilderness|other`, `building_type` not in
    `castle|manor|house|inn|tavern`, `visibility` not `player|director`, `discovery` not
    `visited|heard_of`, any of kind/description/visibility/discovery given as `null`, or
    `building_type` set when kind is not `building` -> `EngineValueError` -> "not a valid change".
    Enum matching is exact and case-sensitive (`"Settlement"`, `"town"`, `"city"`, `"forest"`,
    `"heard of"`, `"Player"` all fail).
  - `aliases` not a list or holding a non-string -> "not a valid change" (lines 894-907). A single
    string alias rejects the whole proposal.
  - `parent` not a string -> rejected; a parent naming no known place is only dropped (lines 912-929).
  - `links` not a list, a link not a map or with keys outside `to|direction|distance`, `to` not a
    string, `direction` not one of the 8 snake_case compass values, `distance` not
    `near|medium|far` -> whole proposal rejected (lines 947-962). `"north-east"`, `"northeast"`,
    `"North"`, `"close"` reject. A link to an unknown place is only dropped.
  - known place with nothing new -> "it changes nothing".
- Numbers as strings: no location field is numeric, so this only matters for `npc_state` emotions
  and relationships, where a failure fails the whole turn rather than dropping places.

### 5. Applying move proposals

`_move` (`device_turn_engine.dart:511-527`) -> `applyMoveProposals` (`move_proposals.dart:83-172`):
- Only `type == 'move'`. Payload keys other than `name` -> "it has fields a move does not";
  blank name -> "it names no place"; name not found by name/alias in the map after location
  proposals -> "no known place has that name". So a move to a place the same reply did not propose
  (or whose location proposal was rejected) is rejected.

### 6. Outcome table for plausible Nova Lite deviations

| Reply deviation | Result | Trace shows |
|---|---|---|
| Plain prose, no JSON | narration saved, 0 proposals, no error | all zeros |
| Prose before the JSON object (`"Here is..." {...}`) | raw JSON shown to player as narration, 0 proposals, no error (`parse 33`) | all zeros |
| Whole reply in ```` ```json ```` fence | parsed normally (`parse 6-8`) | normal |
| Fence then prose after, or JSON then trailing prose | `model_invalid_output` turn error (`parse 14`, `28`) | outcome error |
| Places under another top-level key (`"locations": [...]`) or `proposals` missing | ignored, 0 proposals | all zeros |
| `"Proposals"` / `"Narration"` casing | `Narration`: turn error (`parse 48`); `Proposals`: ignored | zeros / error |
| `proposals` is a single object or `null` | `model_invalid_output` (`parse 21`, `23`) | error |
| Proposal `type` other than exact `location`/`move` | silently ignored | all zeros |
| Flat proposal (fields beside `type`, no `updates`) | `model_invalid_update` turn error | error |
| `reason` or other extra key inside `updates` | proposal rejected | `*_rejected` > 0 |
| Enum value outside set / wrong casing / null optional | proposal rejected | `location_proposals_rejected` > 0 |
| `aliases` as a string, `links` as an object | proposal rejected | rejected > 0 |
| Unknown parent/link target | part dropped, place kept | `location_parts_dropped` > 0 |
| Move to a place not proposed/known | move rejected | `move_proposals_rejected` > 0 |
| Reply cut at `max_tokens` | `provider_truncated` or `model_invalid_output` | error |

The ticket says the narration is shown and turns play (no error reported), so the reports fit the
rows that end without a turn error: plain/prose-prefixed reply, proposals missing or renamed, wrong
type string (all zeros), or proposals present but rejected (non-zero `*_rejected`). Which one applies
cannot be told from the code alone.

### 7. Diagnostics available to a user

- `TurnTrace` (`client/lib/services/turns/turn_provider.dart:102-174`) holds the counts set in
  `device_turn_engine.dart:474-489`.
- `TurnStreamClient` logs a `turn_stream` event with those counts and `model`
  (`client/lib/services/turn_stream_client.dart:155-195`).
- `TurnEventStore` keeps the latest 100 (`client/lib/services/crash/turn_events.dart`); the Turn
  events page (`client/lib/screens/turn_events_page.dart:121-136`) shows each event expanded as the
  full JSON, and can copy them.
- Not recorded: whether the reply was structured (`NarrationStream.structured` exists, line 135, but
  is never written to the trace), total proposal count, per-type counts, unknown proposal types, or
  rejection reasons (`RejectedLocationProposal.problem` strings never reach the trace). Also
  `facts_recorded`/`fact_proposals_rejected` are visible and can hint whether any proposals came
  through at all.
- The saved turn stores `proposed_updates` (`device_turn_engine.dart:444-446`) in the local DB; the
  campaign bundle export includes turns (`client/lib/services/portable/campaign_bundle.dart:176`),
  which may be a way to see what Nova proposed when the reply was structured (not verified in UI).

### 8. Token budget

- `defaultMaxOutputTokens = 2048` (`client/lib/engine/src/models.dart:26`,
  `client/lib/services/campaign_prompt_settings.dart:42`); per-campaign override via
  `max_output_tokens`. `finish_reason == 'length'` -> `provider_truncated`
  (`openrouter_client.dart:279-284`). The location block comes after the narration, so a cut reply
  is a visible error, not a silent drop. Budgets are being handled separately by the user.

## Code References

- `client/lib/engine/src/turn_output.dart:25-33` - `structuredOutputContract`
- `client/lib/engine/src/turn_output.dart:49-58` - `_stripCodeFence` (whole-reply fence only)
- `client/lib/engine/src/turn_output.dart:71-93` - `parseProviderResponse`
- `client/lib/engine/src/turn_output.dart:115-297` - `NarrationStream`, `_decideMode` at 163-182
- `client/lib/engine/src/turn_resolution.dart:23-53` - `buildTurn`, `narration == shown` at 32
- `client/lib/engine/src/models.dart:1131-1167` - `TurnProposal` schema and `updates`->`payload`
- `client/lib/engine/src/schema.dart:708-713` - `extra_forbidden`
- `client/lib/engine/src/location_proposals.dart:41-70` - `_proposalFields`, `_linkFields`, `locationContract`
- `client/lib/engine/src/location_proposals.dart:216-341` - `applyLocationProposals`
- `client/lib/engine/src/location_proposals.dart:847-1074` - `_change` (rejection reasons)
- `client/lib/engine/src/locations.dart:20-60, 184-230` - enums and `Location` schema
- `client/lib/engine/src/move_proposals.dart:20-23, 83-172` - `moveContract`, `applyMoveProposals`
- `client/lib/engine/src/reply_json.dart:29-44` - `readReplyObject` (used only by `outline_reply.dart:179`)
- `client/lib/engine/src/context.dart:29-31, 312-341` - prompt assembly with contracts
- `client/lib/services/turns/direct_turn_provider.dart:167-226` - stream, `NarrationStream`, `save`
- `client/lib/services/turns/device_turn_engine.dart:350-504, 511-563` - save, `_move`, `_locations`
- `client/lib/services/turns/turn_provider.dart:102-174` - `TurnTrace`
- `client/lib/services/turn_stream_client.dart:155-195` - `turn_stream` event fields
- `client/lib/screens/turn_events_page.dart:121-136` - events shown as JSON
- `client/lib/services/openrouter_client.dart:207-230, 279-284` - request body, truncation
- `fixtures/engine/turn_output.json` - frozen parity cases for parse and stream
- `client/test/engine/parity_test.dart:1-20` - parity runner ("change one by hand only when the
  engine's behaviour is meant to change")
- `client/test/engine/engine_test.dart:256-290` - turn output unit tests
- `client/test/engine/location_replies_test.dart`, `location_proposals_test.dart`,
  `move_proposals_test.dart`, `reply_json_test.dart` - existing tests to extend

## Architecture Documentation

- Two-stage contract: the streamer decides plain vs structured from the first characters and shows
  only the narration; the final parse must reproduce exactly what was shown. Any tolerance added to
  the final parse has to keep the streamer and the parser in step (e.g. via `NarrationStream` changes
  or by accepting the shown text as narration while still extracting proposals).
- Severity tiers: reply-level problems fail the turn (`model_invalid_output`); malformed proposal
  envelopes and NPC changes fail the turn (`model_invalid_update`); location/move/fact proposals
  that fail checks are dropped and counted, and the turn is saved.
- `readReplyObject` (#408) finds the first balanced object in text with prose around it and records
  `surrounding_text_removed`; its doc comment names #407 as a future user.
- Parity fixtures for `turn_output` are frozen from the retired backend; behaviour changes need
  hand edits of `fixtures/engine/turn_output.json`.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-408-outline-fails-some-models-research.md` - outline
  replies from Nova Lite; finds no `response_format`, invalid-JSON contract template, and budget
  pressure; notes #407 as "a second sign that Nova formats structured output differently".
- `thoughts/shared/plans/2026-12-10-issue-408-outline-fails-some-models-plan.md` - used synthetic
  "Nova-style" fixtures (indented JSON, prose before, fences) because no real reply was captured.
- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`,
  `2026-12-10-issue-347-current-location-research.md`,
  `2026-12-10-issue-352-outline-scene-locations-research.md` - origin of the location/move contracts.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-408-outline-fails-some-models-research.md`
- `thoughts/shared/research/2026-12-10-issue-346-location-proposals-research.md`
- `thoughts/shared/research/2026-12-10-issue-347-current-location-research.md`

## Open Questions

1. What do the Turn events for the failing Nova Lite turns show: all zeros, or non-zero
   `location_proposals_rejected` / `move_proposals_rejected`? This splits "no proposals" from
   "rejected".
2. Did the player ever see raw JSON (braces, `"proposals"`) in Nova's narration? That would mean
   prose before the object (plain mode, `parse 33`).
3. Are other proposal types also missing with Nova (NPC state never changes, no facts recorded)? If
   so, Nova may be replying in plain text or skipping `proposals` entirely.
4. Can a real Nova Lite turn reply be captured (e.g. campaign export with `proposed_updates`, or a
   debug log of `raw`) to build a real regression fixture instead of synthetic ones?
5. Should the trace gain a "structured" flag, proposal counts by type, and rejection reasons so
   future reports can be told apart without a capture?
6. How far should tolerance go, given frozen parity fixtures (`parse 33`, `28`, `48`, `21`) and the
   `narration == shown` invariant: prose-around-JSON, case-insensitive type/enum values, hyphenated
   directions, dropping unknown `updates` keys like `reason`, a single alias string?
7. Does Windows behave the same with Nova Lite? (Nothing in the code is platform- or release-specific.)
