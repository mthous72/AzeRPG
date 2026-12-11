# Issue #407: Places From Amazon Nova Lite Turn Replies Are Not Parsed. Implementation Plan

## Overview

On Android v0.1.0, places named in Amazon Nova Lite turn replies never reach the map or the Places
list. Meta Muse Ember works on the same build. Turns play and narration is shown, so the reply is
not failing outright. No real Nova Lite turn reply has been captured, so the exact cause is
unknown.

This plan does three things:

- **Reads turn replies from less exact models where that is safe.** Text before or after the JSON
  object, odd proposal envelopes, and loose location and move fields no longer cost the turn its
  places. Nothing is invented, and a move still needs a known place.
- **Makes the next failure diagnosable.** The `turn_stream` event gains fields that tell apart
  "the reply was not JSON", "no proposals", "proposals of an unknown type" and "rejected", with
  the rejection reasons and the repairs made.
- **Adds regression tests from realistic Nova-style replies**, end to end through the direct
  provider.

Research: `thoughts/shared/research/2026-12-11-issue-407-nova-turn-places-research.md`.
Precedent: #408 (PR #414), `thoughts/shared/plans/2026-12-10-issue-408-outline-fails-some-models-plan.md`.

## Current State Analysis

- **Turn replies do not use `readReplyObject`.** The streamed reply goes through `NarrationStream`
  (`client/lib/engine/src/turn_output.dart:115-297`) and the final parse through
  `parseProviderResponse` (`turn_output.dart:71-93`). Both treat a reply as structured only when
  its first non-space character is `{`, optionally behind a fence around the whole reply
  (`_decideMode`, `:163-182`). Anything else is plain narration with zero proposals and no error.
- **Narration must match what was shown.** `buildTurn` refuses a parsed narration that differs from
  the streamed text (`client/lib/engine/src/turn_resolution.dart:31-36`). So with prose before
  the JSON, the player is shown the raw JSON, and the parse keeps it all as narration.
- **Frozen parity fixtures.** `fixtures/engine/turn_output.json` pins `parseProviderResponse`
  (`parse 0-49`), `NarrationStream` (`stream:*`) and `buildTurn` (`turns.build`). For example
  `parse 33` keeps `"Sure! {...}"` as plain narration, `parse 28` refuses trailing text, and
  `parse 21`/`23` refuse a non-list `proposals`. The runner is `client/test/engine/support.dart:197-211`.
- **Exact type strings.** Location proposals are read only when `type == 'location'`
  (`location_proposals.dart:221-224`, `device_turn_engine.dart:547-551`), moves only when
  `type == 'move'` (`move_proposals.dart:91-94`). Any other spelling is silently ignored.
- **Flat proposals fail the turn.** A proposal with fields beside `type` and no `updates` fails
  `TurnProposal.schema` (`models.dart:1137-1160`), so the whole turn fails with
  `model_invalid_update`. So does a non-string `reason`.
- **Strict location payloads.** `_change` (`location_proposals.dart:847-1074`) rejects the whole
  proposal for any key outside `_proposalFields` (`:856`), any enum value outside its exact,
  case-sensitive set, an explicit `null` for kind, description, visibility or discovery on a new
  place, a `building_type` on a non-building, a string `aliases`, an object `links`, or a link with
  a bad `direction` or `distance` (`:947-962`).
- **Strict move payloads.** Any key but `name` rejects the move (`move_proposals.dart:100-104`).
- **Invalid contract template.** `locationContract` (`location_proposals.dart:58-70`) writes enum
  choices inline (`"kind": "region", "settlement", ...`), so its example is not valid JSON. #408
  fixed the same thing in the outline contract.
- **Diagnostics are blind.** `TurnTrace` (`client/lib/services/turns/turn_provider.dart:102-175`)
  and the `turn_stream` event (`client/lib/services/turn_stream_client.dart:154-191`) record only
  counts of places created, updated, rejected and dropped. A plain-text reply, a reply with no
  proposals and a wrong type string all show zeros. Rejection reasons
  (`RejectedLocationProposal.problem`) never leave the engine.
- **Max tokens.** A cut-off reply is already a visible `provider_truncated` or
  `model_invalid_output` error (`openrouter_client.dart:279-284`). Budgets are out of scope.

## Desired End State

- A turn reply with up to 400 characters of text before a `{"narration": ...}` object, such as
  `"Here is my reply:\n```json\n{...}\n```"`, streams only the narration to the player, and its
  proposals are applied. Text after the object is ignored.
- A structured reply with trailing text, a single proposal object, a `null` proposals value or a
  `"Proposals"` key no longer fails or loses its proposals.
- Location and move proposals with a different casing or spelling of the type (`"Location"`,
  `"place"`, `"MOVE"`), a flat shape, or a non-string `reason` are read.
- Location payloads with blank or `null` optional fields, enum values with other casing, spaces or
  hyphens, a string alias, a single link object, a `reason` key, or unknown keys still create or
  update the place. An unusable value is left out as a dropped part, not a reason to refuse the
  place.
- A move with extra keys, or with its place under `place`, `location`, `destination` or `to`, is
  read. A move to a place that is not known after this turn's location proposals is still
  refused.
- The `locationContract` example is valid JSON.
- Every `turn_stream` event in direct and offline mode carries `reply_format`, `reply_repairs`,
  `reply_problem`, `proposals_read`, `location_proposals_read`, `move_proposals_read`,
  `unknown_proposal_types`, `location_rejection_reasons`, `move_rejection_reasons`,
  `location_repairs` and `move_repairs`. No field holds narration, place names or other model text
  beyond a sanitised proposal type word.
- `parseProviderResponse`, `NarrationStream`, `buildTurn`'s default behaviour and every case in
  `fixtures/engine/turn_output.json` are unchanged.
- Token budgets and `max_tokens` handling are unchanged.

Verify with the automated tests below, then play a few turns with Nova Lite and with Muse Ember in
a direct-mode build and read the Turn events screen.

### Key Discoveries:
- `NarrationStream.structured` exists (`turn_output.dart:135`) but never reaches the trace.
- `readReplyObject`'s balanced-brace scanner `_balancedEnd` (`reply_json.dart:70-94`) already skips
  braces in strings and honours escapes. Making it public lets the turn reader reuse it.
- `NarrationStream` is used only by `DirectTurnProvider.stream`
  (`client/lib/services/turns/direct_turn_provider.dart:177-216`), so a wrapper there changes only
  direct-mode streaming.
- `DeviceTurnEngine.save` is the one caller of `buildTurn` in the app
  (`device_turn_engine.dart:364-377`). The trace is filled only after saving (`:474-489`), so a
  reply that fails to read records nothing today.
- `applyLocationProposals` is used only for turn proposals. Story and outline places have their
  own entry points, so a tidy pass here does not touch them.
- Every rejection and dropped-part `problem` is fixed text that never quotes the model. A test
  enforces this (`location_proposals_test.dart:453-478`, `location_replies_test.dart:196-204`), so
  the reasons are safe to log.
- `current_place_turns_test.dart:72-101` shows how to drive a direct provider with fake streamed
  replies end to end. `client_diagnostics_test.dart:105-141` checks `turn_stream` fields.

## What We're NOT Doing

- **No token-budget work.** No change to `max_tokens`, `defaultMaxOutputTokens`, per-campaign
  `max_output_tokens`, `provider_truncated` handling or its message.
- **No change to the parity port.** `parseProviderResponse`, `NarrationStream`, `stripCodeFence`,
  `TurnProposal.schema` and `buildTurn`'s default path keep their behaviour. No case in
  `fixtures/engine/turn_output.json` is edited.
- No `response_format`, JSON mode, tools or provider routing hints. No automatic retry.
- No JSON syntax repair: trailing commas, comments and single quotes stay unreadable.
- No reading of places from other top-level keys (`"locations": [...]`) or from narration text.
- No tolerance for a `"Narration"` key with other casing. It stays a `model_invalid_output` error.
- No change to `npc_state`, fact, beat, mechanical or continuity-warning proposal handling, apart
  from counting them.
- No kind synonyms (`"town"` is not mapped to `settlement`). An unknown kind is dropped and the
  place is created as `other`.
- No change to story-map or outline place handling, or to `check_decision.dart`.
- No new on-screen text in play. Only the Turn events JSON and the docs change.

## Implementation Approach

Keep the frozen port as it is, and put the tolerant reading in new, non-parity engine code
(ADR-009, as `reply_json.dart` did for #408):

1. A new engine file, `turn_reply.dart`, holds a stream wrapper and a whole-reply reader. They
   share one function that decides where a lead-in object starts, so what is streamed and what is
   parsed cannot disagree. `buildTurn` gains an optional already-parsed reply. Only the device
   engine and the direct provider switch to the new code.
2. `applyLocationProposals` and `applyMoveProposals` gain a tidy pass that fixes or leaves out
   loose values instead of refusing the place.
3. The trace and the `turn_stream` event record what was read, repaired and refused.
4. Service-level regression tests use Nova-style replies.

---

## Phase 1: Reading Turn Replies With Text Around the JSON

### Overview
Stream and read a reply whose JSON object comes after a short lead-in or before trailing text.
Normalise proposal envelopes for location and move proposals. Record the reply's format, repairs
and, on failure, a fixed problem word.

### Changes Required:

#### 1. Public balanced-object scanner
**File**: `client/lib/engine/src/reply_json.dart`
**Changes**: Rename `_balancedEnd` to a public `balancedObjectEnd(String text, int start)`, keeping
its doc comment and behaviour. `_firstObject` calls the new name. Update the library comment to
say turn replies (#407) use it too. `readReplyObject` is unchanged.

#### 2. New turn reply reader and stream wrapper
**File**: `client/lib/engine/src/turn_reply.dart` (new). Export it from
`client/lib/engine/engine.dart`.
**Changes**: The library comment says it is device-only reading of turn replies (#407), with no
parity fixtures (ADR-009), and that `parseProviderResponse` and `NarrationStream` are left as the
port.

```dart
/// How far into a plain reply a `{"narration"` object may start (#407).
const leadInLimit = 400;

/// Repair words for [TurnReply.repairs].
abstract final class TurnReplyRepair {
  static const textBeforeRemoved = 'text_before_removed';
  static const textAfterRemoved = 'text_after_removed';
  static const proposalsKeyCase = 'proposals_key_case';
  static const proposalsWrapped = 'proposals_wrapped';
  static const proposalsNull = 'proposals_null';
  static const proposalTypeNormalized = 'proposal_type_normalized';
  static const proposalFieldsMoved = 'proposal_fields_moved';
  static const reasonDropped = 'reason_dropped';
  static const values = [...];
}

/// Problem words for [TurnReply.problem]. Never model text.
abstract final class TurnReplyProblem {
  static const notJson = 'not_json';          // the object does not decode
  static const cutOff = 'cut_off';            // the object never closes
  static const noNarration = 'no_narration';  // missing, blank or not text
  static const proposalsNotList = 'proposals_not_a_list';
  static const proposalNotObject = 'proposal_not_an_object';
}

/// Where the reply's JSON was found.
abstract final class TurnReplyFormat {
  static const structured = 'structured';           // the reply starts with it
  static const afterText = 'structured_after_text'; // after a lead-in
  static const plain = 'plain';                     // no JSON object read
}

class TurnReply {
  final String narration;
  final List<Map<String, dynamic>> proposals; // envelopes normalised
  final String format;
  final Set<String> repairs;
  final String? problem; // non-null: the reply cannot be read
}

/// The index of the `{` that starts a `{"narration":` object in [text]
/// before [leadInLimit], allowing white space after `{` and around the
/// colon. -1 when there is none. Null when [complete] is false and more
/// text could still make one.
int? leadInObjectStart(String text, {required bool complete});

/// Reads a whole turn reply. Never throws.
TurnReply readTurnReply(String raw);

/// Streams a turn reply like NarrationStream, but hides a short lead-in
/// before a `{"narration"` object (#407).
class TurnReplyStream {
  String feed(String chunk);
  String finish();
  String get emitted;
  bool get structured;
}
```

`readTurnReply(raw)`:
1. **Structured at the start.** If `stripCodeFence(raw)` starts with `{` (the port's own test):
   - Try `parseProviderResponse(raw)`. On success the format is `structured`.
   - On a `TurnGenerationError`, find the end of the object from the first `{` of the fence-free
     body with `balancedObjectEnd`. If it closes and the object decodes, read it with the shape
     rules below and record `text_after_removed`. Otherwise the problem is `cut_off` (never closes)
     or `not_json`.
2. **Plain per the port.** Otherwise call `leadInObjectStart(raw, complete: true)`.
   - If it is -1, return `(raw, [])` with format `plain`: the same result as today.
   - Otherwise read the object from that index with `balancedObjectEnd` and decode it. The format
     is `structured_after_text`. Record `text_before_removed`, and `text_after_removed` when
     anything but white space and a closing fence follows. `cut_off` or `not_json` on failure.
3. **Shape rules** for a decoded object, the same as the port plus three tolerances:
   - `narration` must be a non-blank string, or the problem is `no_narration`.
   - `proposals`: when missing, take a key equal to `proposals` ignoring case
     (`proposals_key_case`). A single object becomes a one-item list (`proposals_wrapped`), and
     `null` becomes `[]` (`proposals_null`). Anything else that is not a list is
     `proposals_not_a_list`. Any item that is not an object is `proposal_not_an_object`.
4. **Envelope normalisation**, each proposal map copied:
   - If `type` is a string, its canonical form is lower case, trimmed, with runs of spaces and
     hyphens turned into `_`. `location` and `place` become `location`. `move` and `move_to`
     become `move`. Record `proposal_type_normalized` when that changes the value. Other types are
     left exactly as sent.
   - For a location or move proposal with none of `updates`, `data` or `payload`, every key other
     than `id`, `type`, `source` and `reason` moves into `updates` (`proposal_fields_moved`).
   - For a move whose `updates` is a string, `updates` becomes `{"name": <it>}`
     (`proposal_fields_moved`).
   - For a location or move proposal, a `reason` that is not a string is removed, and one over
     1000 characters is cut to 1000 (`reason_dropped` for either).

`TurnReplyStream`:
- Wraps a `NarrationStream` (`_first`). While `_first` is undecided, it holds the text back. If
  `_first` decides structured, every later chunk passes through `_first`, which is exactly today's
  behaviour.
- If `_first` decides plain, the wrapper keeps holding the text and calls
  `leadInObjectStart(held, complete: false)`:
  - With an index, it starts a fresh `NarrationStream` (`_object`), feeds it
    `held.substring(index)` and later chunks, and gives out what `_object` gives. The lead-in is
    never shown.
  - With -1, it gives out everything held, then passes later chunks straight through. This is
    plain mode, as today.
  - With null, it waits.
- `finish()` gives out anything still held (plain), or calls `_object.finish()`/`_first.finish()`.
- `emitted` is what the player was given. `structured` is true when either stream is structured.

#### 3. `buildTurn` takes an already-read reply
**File**: `client/lib/engine/src/turn_resolution.dart` (`buildTurn`, lines 23-53)
**Changes**: Add an optional named parameter
`({String narration, List<Map<String, dynamic>> proposals})? parsed`. When it is given, use it
instead of calling `parseProviderResponse(raw)`. Everything else stays: the `narration != shown`
check, proposal validation and the errors. The parity op `turns.build` passes no `parsed`, so its
behaviour is unchanged. Update the doc comment.

#### 4. Wire the device engine and the direct provider
**File**: `client/lib/services/turns/direct_turn_provider.dart` (lines 177-216)
**Changes**: Replace `NarrationStream()` with `TurnReplyStream()`. Nothing else changes: `raw`,
`finish()`, and `shown: narration.emitted`.

**File**: `client/lib/services/turns/device_turn_engine.dart` (`save`, lines 362-384)
**Changes**: Before `applyTurn`:
```dart
final reply = readTurnReply(raw);
trace.recordReply(reply); // Phase 3 adds the fields; Phase 1 may set format/repairs/problem only
if (reply.problem != null) {
  throw TurnStreamException(invalidOutputMessage,
      requestId: trace.requestId, code: invalidOutput);
}
```
Then call `buildTurn(..., parsed: (narration: reply.narration, proposals: reply.proposals))`. The
messages and codes the player sees are the same as today.

#### 5. Tests
**File**: `client/test/engine/turn_reply_test.dart` (new):
- **Same as the port.** For every `output.parse` case in `fixtures/engine/turn_output.json`
  that the port reads, `readTurnReply` gives the same narration and proposals, with no repairs,
  except an explicit list of cases that are now read differently. That list is the error cases
  now read (`parse 14`, `15`, `21`, `23`, `28`) and the plain cases with a `{"narration":` inside
  the lead-in (at least `parse 9` and `33`). The implementer runs the comparison once, checks
  that every difference is in one of these two groups, and writes the final list into the test.
  Load the fixture file as the parity runner does.
- **Now read.** `parse 28` (`{"narration":"x"} trailing`) gives `x` with `text_after_removed`.
  `parse 14` and `15` likewise. `parse 21` gives one proposal with `proposals_wrapped`. `parse 23`
  gives none with `proposals_null`.
- **Still refused.** `parse 27` is `cut_off`. `parse 29` and `{"narration":"x",}` are `not_json`.
  `parse 16`-`20` are `no_narration`. `parse 22` is `proposal_not_an_object`. A
  `"Narration"`-keyed object (`parse 48`) is `no_narration`.
- **Lead-in.** `"Here is my reply:\n```json\n{\"narration\": \"x\", \"proposals\": [...]}\n```"`
  is `structured_after_text` with `text_before_removed` and `text_after_removed`.
  `parse 33` (`"Sure! {\"narration\":\"x\"}"`) gives narration `x` and format
  `structured_after_text`. A lead-in of 401 characters stays `plain` with the whole reply as
  narration. Prose with `{sigh}` and `{"hi"}` but no `{"narration"` stays `plain`.
- **Envelopes.** `"Location"`, `" place "`, `"MOVE"` and `"move-to"` are normalised.
  `"NPC_State"` and `"memory"` are left as sent. A flat `{"type": "location", "name": "X"}` gets
  `updates: {"name": "X"}`. A move with `"updates": "The Mill"` gets `{"name": "The Mill"}`.
  `"reason": null` is removed.
- **Stream agrees with reader.** For each reply above, including the lead-in ones, feed it to
  `TurnReplyStream` split three ways (whole, every character, and at the `{`). `emitted` equals
  `readTurnReply(raw).narration` whenever `problem` is null, and the lead-in text is never in
  `emitted`. For replies that start with `{` or a fence, the deltas equal `NarrationStream`'s.
- **`leadInObjectStart`.** It returns null for `"Hi {"` and `"Hi {\"narr"` when incomplete, and -1
  when complete. It returns the index for `{ "narration" :`, and -1 past `leadInLimit`.

**File**: `client/test/engine/reply_json_test.dart`: add a case for `balancedObjectEnd` (a nested
object, a brace in a string, and `null` when cut off).

**File**: `client/test/engine/engine_test.dart`: add one `buildTurn` test where `parsed` is given.
It uses the given proposals and still refuses a narration that differs from `shown`.

### Success Criteria:

#### Automated Verification:
- [x] New reader tests pass: `cd client; flutter test test/engine/turn_reply_test.dart`
- [x] Helper tests pass: `cd client; flutter test test/engine/reply_json_test.dart`
- [x] Parity is unchanged: `cd client; flutter test test/engine/parity_test.dart`
- [x] `git diff main -- fixtures/engine/turn_output.json` is empty
- [x] `git diff main -- client/lib/engine/src/turn_output.dart` is empty
- [x] Full quality gate passes (pub get, format, analyze, all tests), from the worktree root:
      `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] With Claude Haiku or Muse Ember in direct mode, narration still streams smoothly, and places
      are created as before.

**Implementation Note**: In autonomous operation, continue to Phase 2 once automated verification
passes. Record pending manual checks in the PR.

---

## Phase 2: Tolerant Location and Move Proposals

### Overview
Tidy each turn location and move payload before it is checked. Fix casing and spelling, ignore
blanks, and leave out unusable values as dropped parts, so one loose field no longer costs the
whole place. Make the contract example valid JSON.

### Changes Required:

#### 1. Valid JSON contract
**File**: `client/lib/engine/src/location_proposals.dart` (`locationContract`, lines 58-70)
**Changes**: Put the choices inside placeholder strings. The rule lines after the example are
unchanged.
```dart
'{"type": "location", "updates": {"name": "<the place\'s name>", "aliases": ["<another name for it>"], '
'"kind": "<region, settlement, building, room, wilderness or other>", '
'"building_type": "<castle, manor, house, inn or tavern; only for a building>", '
'"description": "<what the player may read about it>", "parent": "<the place it is inside>", '
'"links": [{"to": "<another place>", "direction": "<where that place lies from this one: north, north_east, east, south_east, south, south_west, west or north_west>", '
'"distance": "<near, medium or far>"}], '
'"visibility": "<player or director>", "discovery": "<visited or heard_of>"}, "reason": "<why>"}\n'
```

#### 2. Tidy pass for location payloads
**File**: `client/lib/engine/src/location_proposals.dart`
**Changes**:
- Add `LocationPart.field` (`'field'`) and `LocationPart.value` (`'value'`).
- Add a public `locationRepairs` set and a `repairs` field (`Set<String>`, default `const {}`) to
  `LocationChanges`.
- Add `_tidy(String proposalId, Map<String, dynamic> payload, List<DroppedLocationPart> dropped,
  Set<String> repairs)`. It returns a new map. `applyLocationProposals` calls it before `_change`,
  for each proposal (`:258-262`). `_change` itself is not changed, so its checks stay as the final
  guard.
  - **Keys.** Keys are compared after lower-casing, trimming, turning spaces and hyphens into `_`,
    and turning camelCase into snake_case (`buildingType` becomes `building_type`). A changed key
    records `key_fixed`. `reason`, `type` and `id` inside `updates` are removed
    (`reason_in_updates_ignored`). Any other key outside `_proposalFields` is removed and dropped
    as `LocationPart.field`, with the problem `'a place has no such field'`.
  - **Blanks.** A `null`, an empty or white-space string, or a placeholder (`none`, `n/a`, `na`,
    `-`, `unknown`, ignoring case) for any field but `name` is removed (`blank_value_ignored`).
    This covers `"building_type": ""`, `"parent": ""` and `"visibility": null`.
  - **Enums.** `kind`, `building_type`, `visibility` and `discovery` are matched after
    lower-casing, trimming, and turning spaces and hyphens into `_`. So `"Settlement"` and
    `"heard of"` are read (`value_case_fixed`). A value that is still not allowed, or not a
    string, is removed and dropped as `LocationPart.value`, with the problem `'<field> is not one
    the engine knows'`, where `<field>` is the fixed field name.
  - **Building type.** A valid `building_type` with no `kind` sets `kind` to `building`
    (`kind_from_building_type`). With a `kind` other than `building` it is removed and dropped
    (`'only a building has a building type'`).
  - **Text.** A `description` that is not a string is removed and dropped (`value`). A `parent`
    that is not a string is removed and dropped (`LocationPart.parent`).
  - **Aliases.** A single string becomes a one-item list (`aliases_wrapped`). Items that are not
    strings are left out and dropped (`LocationPart.alias`, `'an alias is not text'`). Any other
    shape is removed and dropped.
  - **Links.** A single object becomes a one-item list (`links_wrapped`). A link that is not an
    object, or whose `to` is not a non-blank string, is left out and dropped (`LocationPart.link`).
    Other keys in a link are ignored (`key_fixed`). `direction` is matched after lower-casing and
    turning spaces and hyphens into `_`. `northeast`, `northwest`, `southeast` and `southwest`, and
    `n`, `ne`, `e`, `se`, `s`, `sw`, `w` and `nw`, map to the compass words (`value_case_fixed`).
    `distance` is matched after lower-casing and trimming. A direction or distance that is still
    not allowed is set to null, so the link is kept without it, and dropped
    (`LocationPart.link`, `'its direction is not one the engine knows'` or the same for distance).
  - **Name.** Not tidied. A missing, blank or non-string name still rejects the proposal
    (`'it names no place'`).
- Update the `applyLocationProposals` doc comment. It now says loose values are fixed or left out,
  and a proposal is rejected only for no name, a name or value the place's model refuses, a place
  that does not fit the map, a change of nothing, or more than three in a turn.

#### 3. Tidy pass for moves
**File**: `client/lib/engine/src/move_proposals.dart` (`applyMoveProposals`, lines 98-115)
**Changes**:
- Add `repairs` (`Set<String>`) to `MoveChanges`.
- When the payload has no `name`, take the first string among `place`, `location`, `destination`
  and `to` (`move_name_key_fixed`). Other keys are ignored (`move_fields_ignored`), instead of
  the rejection `'it has fields a move does not'`.
- The name must still find a known place in `map` (`'no known place has that name'`). A blank or
  non-string name is still `'it names no place'`.
- Update the doc comment.

#### 4. Tests
**File**: `client/test/engine/location_proposals_test.dart`:
- **Updated:** "keeps a building type only on a building". The `Cellar` (room plus `inn`) is now
  created as a room, with one dropped part `'only a building has a building type'`.
- **Updated:** "never quotes the proposals in a problem". The same five proposals now give these
  results:
  - applied: `Zzq Keep` (field dropped), `Zzq Tower` (alias, parent and link dropped) and
    `Zzq Hall` (kind dropped);
  - rejected: `''` ("it names no place") and `Zzq Gate` ("more than 3 in a turn").

  No problem contains `zzq`.
- **New** group `a loose proposal (#407)`, with one test each:
  - `"Settlement"`, `"Player"` and `"heard of"` are read;
  - `""`, `null` and `"none"` optional fields are ignored, and the place is made with defaults;
  - `"building_type": "tavern"` with no kind makes a building;
  - a `"town"` kind is dropped, and the place is `other`;
  - `"aliases": "the tavern"` is read;
  - one link object, and `"north-east"`, `"NE"` and `"northeast"`, are read;
  - `"close"` as a distance keeps the link without a distance and drops one part;
  - `reason` inside `updates` is ignored;
  - an `owner` field is dropped and the place is kept;
  - `buildingType` is read as `building_type`;
  - each records the expected repair, and every repair is in `locationRepairs`.
- **Kept:** a hidden place is still created hidden. A bad `visibility` never reveals a place: a
  known hidden place with `"visibility": "everyone"` stays hidden.

**File**: `client/test/engine/location_replies_test.dart`: update `rejectReply` and its
expectations so every reason is still exercised under the new rules:
- Replace the Watchtower (`region` plus `inn`) with `{"name": ""}` ("it names no place").
- Replace the Ferry (`owner`) with a name of 300 characters ("not a valid change").
- Keep the rest.
- The problem list becomes `['it changes nothing', 'it names no place', 'not a valid change',
  'more than 3 in a turn']`, and the no-quoting loop stays.
- Add a fifth step that plays a Nova-style loose reply (the Phase 4 fixture
  `novaLooseFieldsReply`) through `readTurnReply` and `applyLocationProposals`. It creates its
  places with no rejections.

**File**: `client/test/engine/move_proposals_test.dart`:
- **Updated:** the "for an extra field" case moves out of the rejected group. A move with
  `discovery: visited` beside `name` is applied, with `move_fields_ignored`.
- **New:** `{"place": "Saltmarsh"}` is applied (`move_name_key_fixed`).
- **New:** `{"place": "Nowhere Keep"}` is still rejected with `'no known place has that name'`.

**File**: `client/test/engine/location_proposals_test.dart` (contract): **new** test. Take
`locationContract` from its first `{` to the matching `}` (`balancedObjectEnd`), replace each
`"<...>"` placeholder with `"x"`, and check that `jsonDecode` succeeds. Do the same for
`moveContract`.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/engine/location_proposals_test.dart test/engine/move_proposals_test.dart test/engine/location_replies_test.dart`
- [x] Turn-level place tests still pass: `cd client; flutter test test/location_turns_test.dart test/current_place_turns_test.dart`
- [x] Parity is unchanged: `cd client; flutter test test/engine/parity_test.dart`
- [x] Full quality gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] With Haiku, a turn that enters a tavern still creates it as a building with the right type.

**Implementation Note**: Continue to Phase 3 once automated verification passes.

---

## Phase 3: Diagnosable Turns: Reply and Proposal Fields in `turn_stream`

### Overview
Record what the reply was, what was read from it, and why places or moves were refused. Put this
on every `turn_stream` event, which is already kept on the device and shown on Turn events.

### Changes Required:

#### 1. Trace fields
**File**: `client/lib/services/turns/turn_provider.dart` (`TurnTrace`, lines 102-175)
**Changes**: Add, with doc comments:
- `String? replyFormat`, `String? replyRepairs` (sorted, comma-joined, null when none) and
  `String? replyProblem`;
- `int proposalsRead = 0`, `int locationProposalsRead = 0` and `int moveProposalsRead = 0`;
- `String? unknownProposalTypes`;
- `String? locationRejectionReasons` and `String? moveRejectionReasons`;
- `String? locationRepairs` and `String? moveRepairs`.

Add a method `recordReply(TurnReply reply)` that sets the first six. It is called in `save` before
anything can throw. `unknownProposalTypes`:
- covers each proposal whose `type` is a string not in `knownTurnProposalTypes` (a new const list
  in `turn_reply.dart`: `npc_state`, `location`, `move`, `memory`, `relationship`, `world_fact`,
  `continuity_warning`, `beat_transition` and `mechanical_change`);
- lower-cases each type and keeps it only if it matches `^[a-z0-9_. -]{1,40}$`, else uses
  `other`;
- keeps distinct values, sorted, at most 5, comma-joined, or null.

#### 2. Fill them in `save`
**File**: `client/lib/services/turns/device_turn_engine.dart` (lines 474-489)
**Changes**: Next to the existing counts:
- `trace.locationRejectionReasons` is the distinct `places.rejected` problems, sorted and joined
  with `'; '`, or null.
- `trace.moveRejectionReasons` is the same for `move.rejected`.
- `trace.locationRepairs` and `trace.moveRepairs` are the sorted, comma-joined repair sets, or
  null.

`DroppedLocationPart` problems already feed `location_parts_dropped` as a count. Their reasons are
added too, as `location_drop_reasons`, the same way. Add `String? locationDropReasons` to
`TurnTrace`.

#### 3. The event
**File**: `client/lib/services/turn_stream_client.dart` (lines 154-191)
**Changes**: Add these fields after `move_proposals_rejected`:
- `reply_format`, `reply_repairs`, `reply_problem`;
- `proposals_read`, `location_proposals_read`, `move_proposals_read`, `unknown_proposal_types`;
- `location_rejection_reasons`, `location_drop_reasons`, `location_repairs`;
- `move_rejection_reasons`, `move_repairs`.

Extend the comment: "Counts and fixed words only: a place's name may come from the model. A
proposal type is logged only as a short sanitised word."

#### 4. Documentation
**File**: `docs/operations/observability.md` (`turn_stream` table, lines 15-47)
**Changes**: Add one row per new field, in plain short words. For example:
- `reply_format`: `structured` (the reply was the JSON object), `structured_after_text` (text
  came before it and was hidden) or `plain` (no JSON object, so no proposals). Empty for a
  replayed turn.
- `reply_problem`: why a reply could not be read: `not_json`, `cut_off`, `no_narration`,
  `proposals_not_a_list` or `proposal_not_an_object`.

Add a short "Why did a turn add no places?" subsection that reads the fields in order:
1. `reply_format: plain` means the model did not reply in JSON.
2. `location_proposals_read: 0` with `proposals_read` above 0 means it proposed other things, and
   `unknown_proposal_types` shows any unknown types.
3. `location_proposals_rejected` above 0 means the proposals were refused, and
   `location_rejection_reasons` says why.

List the repair words from `TurnReplyRepair`, `locationRepairs` and `MoveChanges`.

#### 5. Tests
**File**: `client/test/client_diagnostics_test.dart` (near lines 105-141)
- A trace with the new fields set logs them all with the same names and values.
- A default trace logs `reply_format` as null and `proposals_read` as 0.

**File**: `client/test/location_turns_test.dart` (or a new group in
`current_place_turns_test.dart`, using its `direct([...])` harness):
- A clean reply with one place and one move sets the trace as follows:
  - `replyFormat: structured`;
  - `proposalsRead: 2`, `locationProposalsRead: 1` and `moveProposalsRead: 1`;
  - no repairs and no reasons.
- A plain-prose reply gives `replyFormat: plain`, zero proposals, and the turn is saved.
- A reply with a `"lore_note"` proposal gives `unknownProposalTypes: 'lore_note'`.
- A move to an unknown place gives `moveRejectionReasons: 'no known place has that name'`.
- A reply `{"narration": "x"` (cut off) fails with `model_invalid_output` as today, and the trace
  has `replyProblem: 'cut_off'`.
- **Redaction.** For a reply whose place is named `Zzq Hollow` and whose narration contains
  `SECRETWORD`, no logged `turn_stream` value contains `zzq` or `SECRETWORD`. Capture the logs
  through a `DiagnosticLogger` sink.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/client_diagnostics_test.dart test/location_turns_test.dart test/current_place_turns_test.dart`
- [x] Turn events tests still pass: `cd client; flutter test test/turn_events_test.dart`
- [x] Full quality gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] After a Nova Lite turn, Turn events shows `reply_format`, `proposals_read` and the
      location fields. Copying the event includes them, and no place names.

**Implementation Note**: Continue to Phase 4 once automated verification passes.

---

## Phase 4: Regression Tests From Nova-Style Turn Replies

### Overview
Lock the fix in end to end through `DirectTurnProvider`, with streamed replies in the shapes the
research lists. They are synthetic, because no real Nova Lite reply has been captured.

### Changes Required:

#### 1. Shared fixtures
**File**: `client/test/support/turn_replies.dart` (new)
**Changes**: Builders that return the raw reply text. Each holds one new place,
`The Rusty Anchor`, and a move to it, unless noted otherwise:
- `novaLeadInReply()`: `"Here is the response in the requested format:\n\n```json\n"`, then
  JSON indented with `JsonEncoder.withIndent('  ')`, then `"\n```"`.
- `novaTrailingTextReply()`: the object, then `"\n\nLet me know what Ari does next!"`.
- `novaLooseFieldsReply()`, with:
  - type `"Location"`;
  - `"kind": "Building"` and `"building_type": "Tavern"`;
  - `"aliases": "the tavern"`;
  - `"parent": ""`;
  - `"links": {"to": "Saltmarsh", "direction": "north-east", "distance": "Near"}`;
  - `"visibility": "Player"` and `"discovery": "Visited"`;
  - `"reason"` inside `updates`.
- `novaPlaceholderReply()`: every optional field present as `null` or `""`, as a model fills in
  the whole template.
- `novaFlatReply()`: `{"type": "place", "name": "The Rusty Anchor", "visibility": "player"}` and
  `{"type": "Move", "place": "The Rusty Anchor"}`.
- `novaSingleProposalReply()`: `"proposals"` is one location object, not a list.
- `literalTemplateReply()`: `kind` holds the new placeholder text copied as written,
  `"<region, settlement, building, room, wilderness or other>"`.
- `plainProseReply()`: narration only, no JSON.

Each builder can also split its text into chunks, cutting at the `{` and inside the lead-in, so
the streaming path is exercised.

#### 2. Service-level regressions
**File**: `client/test/nova_style_turns_test.dart` (new), using the `direct([...])` harness from
`current_place_turns_test.dart:72-101`. Seed the campaign with `Saltmarsh` where a link needs it.
- **Places are saved.** For each fixture except `plainProseReply`:
  - The Rusty Anchor is saved and is current (`placeKey` on the turn).
  - The outcomes include `New place: The Rusty Anchor`, when it is player-visible.
  - The trace shows the expected `replyFormat` and repair words.
- **The player never sees JSON or the lead-in.** For `novaLeadInReply` and
  `novaTrailingTextReply`:
  - the narration events joined equal the saved turn's `narration`;
  - they contain no `{`, no `"proposals"`, no `Here is the response` and no `Let me know`.
- **The literal template stays safe.** It creates the place as `other`, with one dropped
  `value` part.
- **Plain prose is unchanged.** The turn is saved with the prose as narration, and no place is
  saved. The trace has `replyFormat: plain`.
- **Nothing is invented.** A loose reply with a move to `Nowhere Keep`, which no proposal created,
  is not moved, with `moveRejectionReasons` set. A reply whose only proposal has no name creates
  nothing.
- **A hidden place stays hidden.** A loose reply with `"visibility": "Director"` creates a hidden
  place with no `New place` outcome.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/nova_style_turns_test.dart test/engine/turn_reply_test.dart`
- [x] Format, analyze and every test pass, from the worktree root: `pwsh -NoProfile -File tools/check.ps1`
- [x] No token-budget code changed: `git diff main -- client/lib/engine/src/models.dart client/lib/services/campaign_prompt_settings.dart client/lib/services/openrouter_client.dart` is empty

#### Manual Verification:
- [ ] Direct mode with Amazon Nova Lite on Android or Windows: play turns that enter new places.
      Places reach the map and Places list. If they do not, copy the Turn events entry and
      record `reply_format`, `proposals_read`, `unknown_proposal_types` and the reasons on the PR.
- [ ] Direct mode with Meta Muse Ember: no regression.
- [ ] Direct mode with Claude Haiku: no regression, `reply_format: structured`, no repairs.
- [ ] Offline mode: turns still play, and `reply_format` is logged.

---

## Testing Strategy

### Unit Tests:
- `turn_reply_test.dart`:
  - agreement with the port on every fixture case, except the five listed;
  - lead-in detection at chunk boundaries and at the 400-character limit;
  - envelope normalisation;
  - stream and reader agreement;
  - every problem word.
- `location_proposals_test.dart` and `move_proposals_test.dart`: each tidy rule, its repair word
  or dropped part, and the rejections that stay (no name, an unknown move target, more than three,
  places that do not fit together).
- Contract examples are valid JSON.

### Integration Tests:
- `nova_style_turns_test.dart`: Nova-style replies streamed through `DirectTurnProvider` save
  places and moves, never show the lead-in, and log the expected trace.
- `client_diagnostics_test.dart` and `location_turns_test.dart`: the new event fields and
  redaction.
- Tests use `MemoryDatabase` and fake key stores, and never touch real `%APPDATA%`. The existing
  guards from #389, #391 and #392 apply.

### Manual Testing Steps:
1. Build for Windows (`flutter run -d windows`) or Android, in direct mode.
2. Start a campaign with Amazon Nova Lite. Play three turns that walk into new places.
3. Open the map and the Places list, and check the places are there.
4. Open Turn events, and copy the latest turn entry. Check the new fields, and that it contains
   no narration or place names.
5. Repeat with Meta Muse Ember and Claude Haiku.

## Performance Considerations

- `TurnReplyStream` holds back at most the first 400 characters of a plain reply before showing
  it. That is about a hundred tokens, under a second at normal speeds, and only for models that
  reply in plain text. Structured replies stream exactly as now.
- `readTurnReply` decodes the reply once more after the port's parse. Replies are a few thousand
  tokens, so the cost is negligible.

## Migration Notes

- There is no schema or stored-data change. `proposed_updates` stores the normalised proposals,
  which are valid `TurnProposal` JSON.
- `turn_stream` gains fields. Older Turn events entries simply lack them.
- **Merge note.** The separate token-limit issue may touch `openrouter_client.dart`,
  `campaign_prompt_settings.dart` or `models.dart`. This plan edits none of them.

## Decisions Made Autonomously

1. **What Nova Lite actually sends (research Open Questions 1-4).**
   - **Choice:** do not wait for a capture. Make every row of the research's outcome table that
     loses places without an error safe to read, where that can be done without guessing. Make
     the `turn_stream` event tell the cases apart. Use synthetic Nova-style fixtures.
   - **Rationale:** no reply is available, and the user reports no visible error. The likely
     causes are a plain or lead-in reply, odd proposal envelopes or types, or loose field values.
     All of these are covered, and each now leaves a trace.
   - **Revisit if:** a real Nova turn's Turn events show a case not covered here, such as
     `unknown_proposal_types` with a new word or a new rejection reason. Add that shape as a
     fixture and handle it.
2. **The trace gains a format, counts by type, unknown types, reasons and repairs (research Open
   Question 5).**
   - **Choice:** yes. Add the eleven fields in Phase 3 (twelve with `location_drop_reasons`) to
     `turn_stream`, not a new event.
   - **Rationale:** `turn_stream` is already kept on the device and shown on Turn events. One
     event per turn keeps the 100-entry store from filling faster.
   - **Revisit if:** the event grows hard to read. Then group the fields under one `reply` object.
3. **Logging proposal type words.**
   - **Choice:** log unknown types only as lower-case words matching `^[a-z0-9_. -]{1,40}$`, else
     `other`. Keep at most 5.
   - **Rationale:** the type word is the single most useful clue for "proposals of an unknown
     type". The sanitiser keeps narration and place names out, and `DiagnosticLogger` also
     redacts.
   - **Revisit if:** a privacy review prefers counts only. Then log `unknown_proposal_count`.
4. **Tolerance at the reply level, and the frozen parity fixtures (research Open Question 6, part
   1).**
   - **Choice:** leave `parseProviderResponse`, `NarrationStream`, `buildTurn`'s default path and
     `fixtures/engine/turn_output.json` exactly as they are. Add the tolerance in a new non-parity
     file (`turn_reply.dart`). `buildTurn` takes an optional pre-read reply, and only the device
     engine and the direct provider use the new code.
   - **Rationale:** the fixtures pin the retired backend's behaviour. ADR-009 puts new engine
     behaviour in new Dart code, as #408 did with `reply_json.dart`. No fixture case needs to
     change.
   - **Revisit if:** the parity port is retired. Then fold `turn_reply.dart` into
     `turn_output.dart` and update the fixtures by hand.
5. **Text before the JSON and narration matching what was shown.**
   - **Choice:** a stream wrapper holds back up to the first 400 characters of a reply the port
     calls plain. If a `{"narration":` object starts within them, the lead-in is never shown and
     only the narration streams. The reader uses the same start-finding function, so the saved
     narration equals what was shown. Replies shaped like `parse 9` and `parse 33` are therefore
     read on the device, while the port still keeps them as plain text.
   - **Rationale:** this is the only way to read a lead-in reply without showing the player raw
     JSON or breaking `narration == shown`. Requiring the literal `"narration"` key avoids
     mistaking prose with braces for JSON, and the contract asks for `narration` first.
   - **Revisit if:** players notice a delay before plain replies, or a model writes a longer
     lead-in or puts `proposals` first. Then tune `leadInLimit`, or also accept `{"proposals"`.
6. **Text after the JSON, a single proposal object, null proposals, and `"Proposals"`.**
   - **Choice:** read them on the device (`parse 14`, `15`, `21`, `23` and `28` shapes), with a
     repair word for each.
   - **Rationale:** the streamer shows only the narration, so ignoring trailing text cannot break
     `narration == shown`. A lone object or null is unambiguous.
   - **Revisit if:** never likely.
7. **A `"Narration"` key with other casing (`parse 48`).**
   - **Choice:** keep it as an unreadable reply (`no_narration`).
   - **Rationale:** the streamer only shows a lower-case `narration`. Accepting another casing
     would save narration the player never saw.
   - **Revisit if:** Turn events show `no_narration` for a model. Then teach both the wrapper and
     the reader that casing together.
8. **Proposal type spellings.**
   - **Choice:**
     - normalise case, spaces and hyphens for location and move only;
     - add the synonyms `place` (for `location`) and `move_to` (for `move`);
     - leave all other types exactly as sent.
   - **Rationale:** a looser `npc_state` would start applying NPC changes that fail the whole turn
     with `model_invalid_update`, which is worse than today. Broad synonym lists are guesswork.
     `unknown_proposal_types` will show any other words.
   - **Revisit if:** the logs show another word for places or moves. Add it to the synonym list.
9. **Flat proposals and bad `reason` values.**
   - **Choice:** for location and move proposals only:
     - move loose fields into `updates`;
     - turn a string `updates` on a move into a name;
     - drop a non-string `reason`, and cut a long one to 1000 characters.
   - **Rationale:** today these fail the whole turn. The fields are unambiguous, and the payload
     checks still run.
   - **Revisit if:** other proposal types show the same shapes.
10. **How loose location fields are handled (research Open Question 6, part 2).**
    - **Choice:**
      - fix case, spaces, hyphens and compact compass forms;
      - ignore blanks, nulls and placeholder words;
      - wrap a single alias or link;
      - map camelCase keys, and ignore `reason`, `type` and `id` inside `updates`;
      - drop unknown keys, unknown enum values, and a building type on a non-building as parts;
      - still reject a proposal with no name, a model-refused name, or a place that does not fit
        the map.
    - **Rationale:**
      - the place and its name are what matter. A wrong optional value should cost only that
        value, as `applyOutlinePlaces` already does for a bad kind (#352 decision 5);
      - nothing here makes up a place or a name;
      - an unknown visibility falls back to hidden, or to no reveal, which is the safe side.
    - **Revisit if:** dropped `field` parts often show a key models use on purpose. Then map that
      key.
11. **Kind synonyms such as `town` or `forest`.**
    - **Choice:** none. An unknown kind is dropped, and the place is `other`.
    - **Rationale:** mapping words to kinds is guesswork, and `other` still puts the place on the
      map.
    - **Revisit if:** `location_drop_reasons` often shows `kind is not one the engine knows`.
12. **Building type with no kind.**
    - **Choice:** a valid `building_type` with no `kind` makes the place a building.
    - **Rationale:** a tavern is a building, and this is the only reading under which the value
      is valid.
    - **Revisit if:** never likely.
13. **Loose moves.**
    - **Choice:**
      - ignore extra keys;
      - accept the place under `place`, `location`, `destination` or `to` when `name` is
        missing;
      - still refuse any name that does not find a known place after this turn's location
        proposals.
    - **Rationale:** a move cannot invent a place, because it must resolve against the map.
      Ignoring extras such as `discovery` changes nothing, since a move always marks the place
      visited.
    - **Revisit if:** a key we ignore turns out to carry a different place than `name`.
14. **The contract example.**
    - **Choice:** make `locationContract` valid JSON with the choices inside placeholder strings,
      and test that it and `moveContract` decode.
    - **Rationale:** #408 found the same invalid template in the outline contract. A copied
      placeholder now degrades to a dropped value instead of invalid JSON.
    - **Revisit if:** place quality drops for a model. Then list the choices in a rule line
      instead.
15. **Existing non-parity tests that change.**
    - **Choice:** update these, each now pinning the tolerant result:
      - `location_proposals_test.dart`: "keeps a building type only on a building" and "never
        quotes the proposals in a problem";
      - `location_replies_test.dart`: `rejectReply`, now using a blank name and a 300-character
        name to keep every rejection reason covered;
      - `move_proposals_test.dart`: "for an extra field".
    - **Rationale:** they pinned the strictness this issue removes. The no-quoting checks stay.
    - **Revisit if:** a reviewer wants the old strictness for some origin. Then make the tidy pass
      apply only to turns, which it already does.
16. **Windows versus Android (research Open Question 7).**
    - **Choice:** no platform-specific work. The manual checks may use either platform.
    - **Rationale:** the same Dart path runs everywhere, and there are no release-only branches.
    - **Revisit if:** a failure reproduces on one platform only.
17. **Token budgets.**
    - **Choice:** out of scope. Nothing changes `max_tokens`, the defaults, or truncation handling.
    - **Rationale:** the user handles budgets in another issue. A cut-off reply is already a
      visible error, not a silent loss of places.
    - **Revisit if:** `reply_problem: cut_off` appears often for Nova. Hand that to the budget
      issue.
18. **No retry, JSON mode or prompt rewrite.**
    - **Choice:** no `response_format`, no automatic retry, and no prompt changes beyond the
      contract example.
    - **Rationale:** provider support for JSON mode varies. A retry doubles cost without a known
      cause. A smaller prompt change carries less risk for models that already work.
    - **Revisit if:** the logs show Nova replying `plain` most of the time. Then try a firmer
      instruction or JSON mode in a follow-up.
19. **Where the trace is set on failure.**
    - **Choice:** call `readTurnReply` and `trace.recordReply` in `save` before building the turn.
      An unreadable reply is still thrown as `model_invalid_output` with today's message.
    - **Rationale:** a failed turn is exactly when `reply_problem` is needed. The player-facing
      wording does not change.
    - **Revisit if:** players need a clearer message. Then say "Try again, or try another model.",
      as #408 did.
20. **SOP applicability.**
    - **Choice:** follow the repository's conventions (`.agents/skills/azerpg-development/SKILL.md`,
      the existing Dart style and test layout). Do not apply the Motz .NET/WPF SOPs.
    - **Rationale:** the Standards Index scopes them to .NET desktop and Python/Next.js web apps.
      AzeRPG is Flutter, as #408 decision 21 found.
    - **Revisit if:** the user asks for them to apply to AzeRPG.

## References

- Ticket: GitHub issue #407 (mthous72/AzeRPG).
- Research: `thoughts/shared/research/2026-12-11-issue-407-nova-turn-places-research.md`
- Precedent: `thoughts/shared/plans/2026-12-10-issue-408-outline-fails-some-models-plan.md`
  and `client/lib/engine/src/reply_json.dart`
- Port: `client/lib/engine/src/turn_output.dart:71-93, 115-297`
- Turn build: `client/lib/engine/src/turn_resolution.dart:23-53`
- Places: `client/lib/engine/src/location_proposals.dart:41-70, 216-341, 847-1074`
- Moves: `client/lib/engine/src/move_proposals.dart:20-23, 83-172`
- Wiring: `client/lib/services/turns/direct_turn_provider.dart:177-216`,
  `client/lib/services/turns/device_turn_engine.dart:350-504`
- Diagnostics: `client/lib/services/turns/turn_provider.dart:102-175`,
  `client/lib/services/turn_stream_client.dart:154-191`, `docs/operations/observability.md:11-47`
- Fixtures: `fixtures/engine/turn_output.json`, runner `client/test/engine/support.dart:197-211`
