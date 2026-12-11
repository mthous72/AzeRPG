# Issue #408: Outline Generation Fails With Some Models (Reply Handling). Implementation Plan

## Overview

In direct (OpenRouter) mode, outline generation works with Claude Haiku. It fails with Amazon Nova
Lite and possibly Meta Muse Ember. The user has seen two errors:

- **"The reply was cut off at the output token limit".** This is the token budget. It is fixed in
  a **separate issue** and is out of scope here.
- **"The model returned an outline that could not be used. Try again."** This is the strict reply
  reader, and it is what this plan fixes.

This plan does three things:

- **(b) Reads replies from less exact models where that is safe.** This covers:
  - prose or a fence around the JSON;
  - the contract line from #352 that is not valid JSON;
  - wrapper objects;
  - extra items;
  - scalar text values;
  - a missing beat objective;
  - long titles;
  - placeholder director notes;
  - odd `possible_outcomes` shapes.

  Strictness stays where it guards safety (the director-notes leak check) or where the structure
  would be unusable.
- **(c) Stops discarding `OutlineReplyError.problem`.** A new `outline_generated` diagnostic event,
  kept on the device, records the category, the check that failed and the repairs made. The
  message for an unusable reply gets slightly more specific.
- **Adds regression tests from realistic Nova-style replies.**

The research is in
`thoughts/shared/research/2026-12-10-issue-408-outline-fails-some-models-research.md`.

## Current State Analysis

- **Strict reading.** `readOutlineReply` (`client/lib/engine/src/outline_reply.dart:118-211`):
  - decodes `stripCodeFence(raw)` strictly (`:125-129`). `stripCodeFence` only removes a fence that
    wraps the whole reply (`client/lib/engine/src/turn_output.dart:46-58`), and `turn_output.dart`
    is a port of the retired Python backend;
  - refuses any count other than the one requested (`_items`, `:214-225`);
  - passes the beat `objective` raw (`:168`). Beat `objective` is `_someText` (min 1), and titles
    and outcome labels are `_title` (min 1, max 200) (`client/lib/engine/src/models.dart:146,
    161-162, 695, 713-714`);
  - refuses non-string text through schema validation, caught at `:206-210`;
  - refuses `possible_outcomes` that is not a list of objects (`:160-165`);
  - refuses a player summary that contains the lower-cased director notes (`_checkNoLeak`,
    `:252-261`), including placeholder notes such as "None".
- **Invalid contract template.** `outlineOutputContract` (`outline_reply.dart:24-26`) lists the
  `kind` and `building_type` choices inline (`"kind": "region", "settlement", ... or "other",`), so
  the template is not valid JSON.
- **Lost `problem`.** `OutlineService.generate` maps `OutlineReplyError` to
  `OutlineException(error.message, code: error.code)`
  (`client/lib/services/outlines/outline_service.dart:155-156`), which drops `problem`. Nothing is
  logged, and `OutlineService` has no `DiagnosticLogger` (constructor at `:73-81`; built at
  `client/lib/services/app_services.dart:107-111`).
- **Diagnostics pattern.** `StoryMapBuilder.propose` and `_logProposed` log one event per request
  (`client/lib/services/places/story_map_builder.dart:142-158, 330-355`).
  - An event reaches release builds only if it is in `keptTurnEvents`
    (`client/lib/services/crash/turn_events.dart:12-18`).
  - The Turn events screen titles events in `_title`
    (`client/lib/screens/turn_events_page.dart:63-72`).
  - Events are documented in `docs/operations/observability.md`.
- **Token-limit code is off limits.** It lives in `outline_reply.dart:92-99` (`outlineOutputTokens`)
  and `outline_service.dart:539-566` (the `_provider` closure that sets `maxOutputTokens`). The
  separate token-limit issue will change it, so **this plan does not edit those lines**.

## Desired End State

- `readOutlineReply` accepts the following, and records each repair as a fixed identifier:
  - prose before or after the JSON;
  - a fence followed by prose;
  - one wrapper object;
  - extra acts, scenes or beats, which are trimmed;
  - non-object items in those lists, which are dropped;
  - numbers or booleans in text fields;
  - a missing or empty beat objective, which falls back to the beat title;
  - titles over 200 characters, which are shortened;
  - placeholder director notes, which are cleared;
  - `possible_outcomes` given as strings, a single object or another unusable shape.
- It still refuses:
  - a reply with no JSON object;
  - fewer acts, scenes or beats than requested;
  - a missing title or label;
  - an object or list where text belongs;
  - real director notes repeated in a player summary.
- The contract template is valid JSON.
- Every `OutlineService.generate` call logs one `outline_generated` event, which is kept on the
  device and listed on the Turn events screen.
  - It carries outcome, category, `problem` (for a bad reply), HTTP status, provider mode, model,
    sizes, repairs, places named and duration.
  - It never carries reply text, the brief, titles, place names or the campaign ID.
- An unusable reply shows "The model returned an outline that could not be used. Try again, or try
  another model."
- The "cut off" message and all token-budget behaviour are unchanged.

To verify, run the automated tests below. Then, in a direct-mode build, generate an outline with
Nova Lite and with Haiku, and check the Turn events screen.

### Key Discoveries:
- `outline_reply.dart:125-129` is the only strict decode of an outline. `stripCodeFence` is also
  used by `story_map.dart:206` and `check_decision.dart:135`, which are left alone.
- `outline_reply.dart:208-209`: the `problem` of a `ValidationError` names only field locations, so
  it is safe to log. `DiagnosticLogger._safe` also redacts and truncates every value to 300
  characters (`client/lib/services/diagnostic_logger.dart:87-91`).
- `applyOutlinePlaces` (`client/lib/engine/src/location_proposals.dart:705-778`) already drops a
  bad `kind` or `building_type` without refusing the outline. This is #352 decision 5, so a
  literally copied placeholder is harmless.
- `effectiveModelSettings(campaign, defaults: ...)` is pure (used at `outline_service.dart:531-538`).
  `_generate` can call it again to log the model without touching `_provider`.
- Existing tests that pin the strict behaviour and must change, all in
  `client/test/engine/outline_reply_test.dart`:
  - `:167-174`: more items than requested;
  - `:176-183`: a missing beat objective;
  - `:193-199`: a number in a text field;
  - `:201-208`: `['win']` outcomes.

  The "Here is your outline!" and `'{"acts": ['` cases at `:151-156` still refuse.

## What We're NOT Doing

- **No token-limit work.** Nothing changes `max_tokens`, `outlineOutputTokens`, output budgets,
  model output caps, `provider_truncated` handling or its message. The lines in
  `outline_reply.dart:92-99` and `outline_service.dart:539-566` are not edited. A separate issue
  covers this.
- Not fixing #407 (turn replies' place parsing). The new helper is noted as reusable there.
- Not changing `stripCodeFence`, `parseProviderResponse`, `story_map.dart` or `check_decision.dart`.
- Not sending `response_format`, JSON mode, tools or reasoning parameters.
- No automatic retry or second "repair" request.
- No JSON syntax repair: trailing commas, comments and single quotes stay refused. No camelCase key
  aliases, and no top-level array.
- Fewer items than requested are not accepted, and missing titles are not invented.
- The leak check is not weakened for real director notes.

## Implementation Approach

The work has three phases:

1. **Reading.** Add a pure engine helper that finds the JSON object in a reply. Make
   `readOutlineReply` lenient where that is safe, and record each repair. Fix the contract
   template.
2. **Diagnostics.** Log one event per outline generation, keep it on the device, and refine the
   unusable-reply message.
3. **Regression tests.** Run realistic Nova-style replies end to end through the service.

The engine stays pure Dart. The service edits are confined to `generate`, which is split into a
logging wrapper and `_generate`, and to the constructor. `_provider` is not edited.

---

## Phase 1: Lenient Reply Reading Where It Is Safe

### Overview
Accept the reply shapes that less exact models write, where the result is still safe and usable.
Make the contract template valid JSON. Record every repair.

### Changes Required:

#### 1. JSON object extraction helper (new engine file)
**File**: `client/lib/engine/src/reply_json.dart` (new). Export it from
`client/lib/engine/engine.dart`.
**Changes**: Add a pure function. `turn_output.dart` is a parity port and is not changed.

```dart
/// The JSON object in a model's whole reply [raw] (#408).
///
/// Tries, in order:
///  1. the reply without a fence around the whole of it (`stripCodeFence`);
///  2. the first balanced `{...}` in the reply that decodes to an object,
///     so prose before or after the object, or a fence followed by prose,
///     is ignored. The scan skips braces inside JSON strings, honours
///     escapes, and gives up after the first [maxStarts] opening braces.
///
/// Adds `surrounding_text_removed` to [repairs] when step 2 was needed.
/// Throws a [FormatException] when no step yields a JSON object (a
/// top-level array or bare value is not one). Never repairs JSON syntax
/// (trailing commas, comments, single quotes).
///
/// Also suits other model replies (turn places, #407; story map; check
/// decisions), which do not use it yet.
Map<String, dynamic> readReplyObject(String raw,
    {Set<String>? repairs, int maxStarts = 8});
```
Decode with `pyJsonDecode`, as now.

#### 2. Contract template made valid JSON
**File**: `client/lib/engine/src/outline_reply.dart` (`outlineOutputContract`, lines 24-27 only)
**Changes**: Move the choices inside placeholder strings.

```dart
'"location": {"name": "<the place where the scene happens>", '
'"kind": "<region, settlement, building, room, wilderness or other>", '
'"building_type": "<castle, manor, house, inn or tavern; only for a building>", '
'"description": "<what the player may read about the place once they find it>"}, '
```

#### 3. Lenient reading in `readOutlineReply`
**File**: `client/lib/engine/src/outline_reply.dart` (lines 101-261; `outlineOutputTokens` at
92-99 is untouched)
**Changes**:
- Add a public constant `outlineReplyRepairs`, a `Set<String>` of every repair identifier, for
  tests and docs:
  - `surrounding_text_removed`, `wrapper_removed`;
  - `extra_items_trimmed`, `non_object_items_dropped`;
  - `text_coerced`, `title_shortened`;
  - `objective_from_title`, `placeholder_notes_cleared`, `outcomes_repaired`.
- `final repairs = <String>{};`
- **Decode.** Replace the decode with `payload = readReplyObject(raw, repairs: repairs)`. Keep the
  `on FormatException` mapping to `'the reply is not JSON'`. Leave the `payload is! Map` check as
  a guard, which can no longer be reached.
- **Wrapper.** If `payload` has no `acts` key and has exactly one entry whose value is a
  `Map<String, dynamic>` containing `acts`, use that value. Record `wrapper_removed`.
- **Items.** Change `_items(parent, key, where, count, repairs)`:
  - A value that is not a `List` is refused with the existing message.
  - Items that are not objects are dropped (`non_object_items_dropped`).
  - If fewer than `count` remain, refuse with the existing message.
  - If more remain, keep the first `count` (`extra_items_trimmed`).
- **Text.** `_text(item, key, repairs)`:
  - `null` or missing gives `''`, as now.
  - A `num` or `bool` is coerced with `toString()` (`text_coerced`).
  - A `Map` or `List` is passed through, so the schema still refuses it.
- **Titles.** `_titleText(item, key, repairs)` is used for act, scene and beat `title`, and for
  outcome `label`:
  - `null`, missing, a `Map` or a `List` is passed through, so the schema still refuses it.
  - A `num` or `bool` is coerced.
  - The result is stripped.
  - More than 200 characters is cut to 199 characters plus `…` (`title_shortened`).
- **Beat objective.** Read it with `_text`. If it is a `String` that is empty after stripping, use
  the beat's title text (`objective_from_title`).
- **Director notes.** `_notes(item, repairs)` is used for scene, beat and outcome `director_notes`:
  - After stripping, lower-casing and removing a trailing `.`, a value in
    `{'none', 'n/a', 'na', '-', '--', '—', 'nothing', 'null', 'no notes', 'tbd'}` becomes `''`
    (`placeholder_notes_cleared`).
  - Anything else goes through `_text`.
- **Leak check.** Change `_checkNoLeak` to take the cleaned notes and summary strings:
  `_checkNoLeak(String notes, Object? summary, String where)`. It is the same case-insensitive
  substring check, so real notes are still refused exactly as now.
- **Outcomes.** `_outcomes(beatReply, repairs)` replaces the refusal at `:160-165`:
  - `null` or missing gives `[]`.
  - From a `List`, objects are kept, a `String` item becomes `{'label': item}`, and other items are
    dropped.
  - A single object gives `[it]`.
  - Anything else gives `[]`.
  - Every case except a clean list or null records `outcomes_repaired`.
  - The leak check still runs on every outcome kept.
- **Result.** Return `GeneratedOutline(draft, scenePlaces: ..., repairs: repairs)`.
- Update the doc comments of `parseOutlineReply` and `readOutlineReply` to list what is repaired
  and what is still refused.

**File**: `client/lib/engine/src/outline.dart` (`GeneratedOutline`, lines 11-20)
**Changes**:
- Add `this.repairs = const {}` and `final Set<String> repairs;`.
- Document it: "Fixed identifiers (`outlineReplyRepairs`) for what was repaired in a model's reply
  (#408); empty for a template outline."

#### 4. Tests
**File**: `client/test/engine/reply_json_test.dart` (new). Cases:
- a plain object, and a whole-reply fence (no repair recorded);
- prose before; prose after;
- a fence followed by prose ("```json\n{...}\n```\nLet me know if…");
- braces and quotes inside strings, and escaped quotes;
- an early `{` in prose that is not JSON ("Here {is} the outline: {...}");
- refused (`FormatException`): no object, a top-level array, truncated JSON, a trailing comma.

**File**: `client/test/engine/outline_reply_test.dart`:
- **Updated:** "the wrong number of acts, scenes or beats".
  - More items than asked are trimmed (`extra_items_trimmed`). The scene and beat links match the
    trimmed lists.
  - Fewer items are still refused with the same problem text.
- **Updated:** "a missing title or objective".
  - A missing beat objective gives the title (`objective_from_title`).
  - A missing act, scene or beat title is still refused.
- **Updated:** "text of the wrong type".
  - `12` becomes `'12'` (`text_coerced`).
  - `{'a': 1}` is still refused with `Scene has a field`.
- **Updated:** "outcomes that are not objects".
  - `['win']` gives one outcome labelled `win`.
  - `'win'` gives none.
  - Both record `outcomes_repaired`.
- **New:** prose before, prose after, and a fence with trailing prose are all read
  (`surrounding_text_removed`).
- **New:** `{"outline": {...}}` is read (`wrapper_removed`).
- **New:** non-object items among the beats are dropped (`non_object_items_dropped`).
- **New:** a 300-character title becomes 200 characters ending in `…` (`title_shortened`).
- **New:** notes `"None"` with a player summary containing "none" are accepted, and the beat's
  `directorNotes` is `''` (`placeholder_notes_cleared`).
- **Kept:** both existing leak tests are unchanged and must still refuse.
- **New:** the contract example is valid JSON.
  - Take `outlineOutputContract` from its first `{` to its last `}`.
  - Replace each `<...>` placeholder string with `"x"`.
  - Check that `jsonDecode` succeeds.
- **New:** a clean reply has empty `repairs`, and every recorded repair is in
  `outlineReplyRepairs`.
- **Kept:** "the error never quotes the reply".

### Success Criteria:

#### Automated Verification:
- [x] Helper tests pass: `cd client; flutter test test/engine/reply_json_test.dart`
- [x] Reply tests pass: `cd client; flutter test test/engine/outline_reply_test.dart`
- [x] Engine parity is unchanged: `cd client; flutter test test/engine/parity_test.dart`
- [x] Service tests still pass: `cd client; flutter test test/outline_service_test.dart`
- [x] Full quality gate passes (format, analyze, all tests), from the worktree root:
      `pwsh -NoProfile -File tools/check.ps1`
- [x] No token-budget lines changed: `git diff main -- client/lib/engine/src/outline_reply.dart`
      shows no change between `outlineOutputTokens` and its closing brace.
      `git diff main -- client/lib/services/outlines/outline_service.dart` shows no hunk inside
      `_provider`.

#### Manual Verification:
- [ ] With Nova Lite (and Muse Ember if available), a default outline generates when the reply is
      not cut off. The review page shows sensible titles, objectives and places.
- [ ] With Haiku, outlines generate as before.

**Implementation Note**: In autonomous operation, continue to Phase 2 once automated verification
passes. Record the pending manual checks in the PR.

---

## Phase 2: Diagnosable Failures: the `outline_generated` Event and a Clearer Message

### Overview
Log one redacted event per outline generation, naming the failure category, the check that failed
and any repairs. Keep it on the device so a release build can share it. Make the message for an
unusable reply slightly more specific.

### Changes Required:

#### 1. Logger and event
**File**: `client/lib/services/outlines/outline_service.dart` (constructor `:73-81` and `generate`
`:112-189` only)
**Changes**:
- Add the constructor parameter `DiagnosticLogger logger = const DiagnosticLogger()` and store it as
  `_logger`.
- Rename the current `generate` body to `_generate(campaignId, parameters, fields)`. Its logic is
  unchanged except for recording into `fields`:
  - `provider_mode`: `mode.name` or the existing string form;
  - `act_count`, `scenes_per_act` and `beats_per_scene`, after `OutlineRequest.validate`;
  - `model`, in direct mode only, from
    `effectiveModelSettings(campaign, defaults: ModelOverrides(model: openRouter.model, ...)).model`.
    This is computed in `_generate` so `_provider` is not edited. Skip it when `_openRouter` is null;
  - `problem`: in `on OutlineReplyError catch (error)`, set `fields['problem'] = error.problem`, then
    throw as now;
  - `repairs`: after generation, `(generated.repairs.toList()..sort()).join(',')`, or null when
    there are none;
  - `places_named`: `generated.scenePlaces.length`.
- The new `generate` follows the pattern of `StoryMapBuilder.propose`:

```dart
Future<OutlineDraft> generate(
    String campaignId, Map<String, dynamic> parameters) async {
  final watch = Stopwatch()..start();
  final fields = <String, Object?>{};
  try {
    final draft = await _generate(campaignId, parameters, fields);
    _logGenerated(fields, watch, outcome: 'ok');
    return draft;
  } on OutlineException catch (error) {
    _logGenerated(fields, watch,
        outcome: 'error', category: error.code, httpStatus: error.httpStatus);
    rethrow;
  } catch (_) {
    _logGenerated(fields, watch, outcome: 'error', category: 'client_unexpected');
    rethrow;
  }
}
```
- `_logGenerated` calls `_logger.event(outlineGeneratedEvent, {...})` with these fields:
  - `outcome`, `category`, `http_status`, `problem`;
  - `provider_mode`, `model`;
  - `act_count`, `scenes_per_act`, `beats_per_scene`;
  - `repairs`, `places_named`, `duration_ms`.

  The level is `info` on `ok` and `warning` otherwise. It never logs the brief, reply text, titles,
  place names or the campaign ID.
- Move the doc comment to the public `generate` and add: "Logs one `outline_generated` event
  (#408)."

#### 2. Message for an unusable reply
**File**: `client/lib/engine/src/outline_reply.dart` (`OutlineReplyError` constructor, `:57-59`)
**Changes**:
- The message becomes
  `'The model returned an outline that could not be used. Try again, or try another model.'`.
- `problem` is still not shown to the player.
- Existing tests that check `contains('Try again')` still pass.

#### 3. Kept on the device and shown on the Turn events screen
**File**: `client/lib/services/crash/turn_events.dart`
**Changes**:
- Add `const outlineGeneratedEvent = 'outline_generated';` next to `campaignModelChangedEvent`.
  This mirrors how `campaign_model_settings_service.dart` imports its event constant from here.
- Add it to `keptTurnEvents`.
- Update the doc comments to say turns, model changes and outline generations are kept.

**File**: `client/lib/screens/turn_events_page.dart` (`_title`, `:63-72`)
**Changes**:
```dart
if (event['event'] == outlineGeneratedEvent) {
  final category = event['category'];
  return category == null
      ? 'Outline · ${event['outcome']}'
      : 'Outline · ${event['outcome']} · $category';
}
```

**File**: `client/lib/services/app_services.dart` (`:107-111`)
**Changes**: pass `logger: DiagnosticLogger(sink: turnEvents.sink)` to `OutlineService`.

#### 4. Documentation
**File**: `docs/operations/observability.md`
**Changes**:
- Add a `## outline_generated` section with a field table in the style of `story_map_proposed`.
- List its categories:
  - `outline_invalid_reply`;
  - the `provider_*` codes, including `provider_truncated`;
  - `outline_request_invalid`, `direct_not_configured`;
  - `campaign_not_found`, `campaign_invalid`;
  - `client_unexpected`.
- List the repair identifiers.
- In "Turn events on the device", add `outline_generated` to the events kept, and explain its
  "Outline · …" title.

#### 5. Tests
**File**: `client/test/outline_service_test.dart`. Add a group `diagnostics (#408)`. `direct()`
and `offline()` take an optional `logger`, and the tests capture records through a `sink`.
- An `ok` outline logs:
  - `outcome: ok`, `provider_mode`, the model, the three sizes and `places_named`;
  - `repairs` null for a clean reply.
- A reply with prose logs `repairs` containing `surrounding_text_removed`.
- `{"acts": []}` logs `outcome: error`, `category: outline_invalid_reply`, and `problem` containing
  `'not the 1 asked for'`.
- A reply containing `SECRET` that is refused: no logged value contains `SECRET` or the brief.
- A cut-off reply logs `category: provider_truncated`. Its message and handling are unchanged.
- A 401 logs `http_status: 401`.
- Offline mode logs `provider_mode` offline, `outcome: ok`, and no `model`.

**File**: `client/test/turn_events_test.dart`:
- the store keeps `outline_generated` records;
- the page titles one as `Outline · error · outline_invalid_reply`.

### Success Criteria:

#### Automated Verification:
- [x] Service tests pass: `cd client; flutter test test/outline_service_test.dart`
- [x] Turn events tests pass: `cd client; flutter test test/turn_events_test.dart`
- [x] Reply tests pass: `cd client; flutter test test/engine/outline_reply_test.dart`
- [x] Full quality gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] After a failed outline, the Turn events screen lists "Outline · error · …", and copying it
      includes `problem` and `repairs`.
- [ ] A successful outline is listed as "Outline · ok".

**Implementation Note**: Continue to Phase 3 once automated verification passes.

---

## Phase 3: Regression Tests From Realistic Nova-Style Replies

### Overview
Lock in the fix end to end through `OutlineService.generate` in direct mode. Use realistic replies
shaped the way less exact models write them.

### Changes Required:

#### 1. Shared fixtures
**File**: `client/test/support/outline_replies.dart` (new)
**Changes**: The builders produce the default 1×2×3 outline with `location`, 2 outcomes per beat
and realistic fields of about 20 words.
- `novaStyleReply()`: indented with `JsonEncoder.withIndent('  ')`, and preceded by
  `"Here is the campaign outline you requested:\n\n"`.
- `fencedWithTrailingProse()`: a ```` ```json ```` fence, then
  `"\n\nLet me know if you'd like any changes!"`.
- `literalKindReply()`: `location.kind` is the old contract text copied as one string. The new
  placeholder `"<region, settlement, ...>"` is copied literally into `kind`, and the
  `building_type` placeholder likewise.
- `placeholderNotesReply()`: beats with `director_notes: "None"` and player summaries containing
  "none".
- `extraBeatReply()`: one scene has 4 beats where 3 were asked for.
- `noObjectiveReply()`: one beat has no `objective`.
- `wrappedReply()`: `{"campaign_outline": {...}}`.

#### 2. Service-level regressions
**File**: `client/test/outline_service_test.dart`. Add a group `less exact models (#408)`:
- **Saved.** Each fixture saves one outline with 2 scenes and 6 beats. The logged `repairs`
  include the expected identifier.
- **Literal kind.** For `literalKindReply`, the outline is saved. Each scene has a place, or none,
  and the bad `kind` never refuses the outline.
- **Still refused, nothing saved, `problem` logged.**
  - A reply with only prose.
  - A reply with 1 beat where 3 were asked for.
  - A reply whose real director notes appear in a player summary.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/outline_service_test.dart test/engine/outline_reply_test.dart test/engine/reply_json_test.dart test/turn_events_test.dart`
- [x] Format, analyze and every test pass: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] Direct mode with Amazon Nova Lite: generate a default outline. If the reply is not cut off,
      it succeeds. If it fails, Turn events names the category and the `problem`. Record that on
      the PR.
- [ ] Direct mode with Meta Muse Ember, if available: the same check.
- [ ] Direct mode with Claude Haiku: there is no regression, and `repairs` is empty.
- [ ] The offline template outline still works and logs `outcome: ok`.

---

## Testing Strategy

### Unit Tests:
- `reply_json_test.dart`: extraction edge cases covering strings, escapes, nested braces, several
  candidates and refusals.
- `outline_reply_test.dart`:
  - each leniency rule and its repair identifier;
  - the refusals that stay: no object, fewer items, a missing title, an object in a text field, a
    real leak;
  - the contract example is valid JSON.

### Integration Tests:
- `outline_service_test.dart`:
  - the `outline_generated` fields and redaction;
  - `problem` is recorded;
  - the Nova-style fixtures end to end, including saving places.
- `turn_events_test.dart`: the event is kept and titled.

### Manual Testing Steps:
1. Run `flutter run -d windows` in direct mode.
2. Choose Amazon Nova Lite for a new campaign, and generate a default outline.
3. Open Turn events, find "Outline · …" and copy it. Check that it shows `problem` (on failure) and
   `repairs`, and no outline text.
4. Repeat with Meta Muse Ember and with Claude Haiku.

## Performance Considerations

- `readReplyObject` runs one linear scan per candidate start, with at most 8 starts, over a reply
  of a few thousand tokens. The cost is negligible.
- Logging adds one event per generation.

## Migration Notes

- There is no schema or stored-data change.
- The Turn events store gains a new event name. Older builds skip it, because `load` filters by
  `keptTurnEvents`.
- **Merge note.** The separate token-limit issue edits `outlineOutputTokens` and `_provider`. This
  plan does not touch those regions, so the two branches should merge cleanly. If they do conflict,
  keep both changes.

## Decisions Made Autonomously

1. **Token budget out of scope, handled in a separate issue.**
   - **Choice:** this plan makes no change to `max_tokens`, `outlineOutputTokens`, output budgets,
     model output caps, or `provider_truncated` handling and message. It avoids editing
     `outline_reply.dart:92-99` and `_provider` in `outline_service.dart:519-567`.
   - **Rationale:** the user has seen both errors and is fixing the token limit separately. Keeping
     clear of that code avoids merge conflicts. This also settles research Open Questions 1, 4
     and 5 (truncation, size and limit, reasoning tokens) as belonging to that issue.
   - **Revisit if:** the token-limit issue is dropped, or it moves `_provider` in a way that
     conflicts with the `generate` and `_generate` split.
2. **Logging the model without editing `_provider`.**
   - **Choice:** `_generate` calls the pure `effectiveModelSettings` again to log the model.
     `max_tokens` and reply length are not logged.
   - **Rationale:** recording them would mean editing the token-limit code.
   - **Revisit if:** after both branches merge, it would help to add `max_tokens` and `reply_chars`
     to the event inside `_provider`.
3. **Failing models and reply shapes are unknown (research Open Question 2).**
   - **Choice:** use synthetic Nova-style fixtures covering:
     - indentation;
     - prose before the JSON;
     - a fence with trailing prose;
     - a literally copied enum;
     - placeholder notes;
     - extra items;
     - a missing objective;
     - a wrapper object.
   - **Rationale:** no raw reply is available, and these are the triggers the research
     identified.
   - **Revisit if:** the new event or a manual run shows a `problem` that is not covered. Add that
     shape as a fixture.
4. **Whether these models worked before #352 (research Open Question 3).**
   - **Choice:** do not investigate. The fix applies either way.
   - **Revisit if:** "could not be used" persists after this lands. Then bisect with 8a0ab6d.
5. **Platforms (research Open Question 6).**
   - **Choice:** no platform-specific work. Offline mode is only checked so it does not regress,
     and it is logged.
   - **Rationale:** the same Dart path runs on every platform, and offline mode uses no model.
   - **Revisit if:** a failure reproduces on one platform only.
6. **Where the JSON extraction helper lives.**
   - **Choice:** a new `engine/src/reply_json.dart`, used by outlines only. `turn_output.dart` is
     not changed.
   - **Rationale:** `turn_output.dart` is a parity port. Turn parsing treats replies that do not
     start with `{` as narration, which belongs to #407 and later work.
   - **Revisit if:** #407 starts. Reuse `readReplyObject` there, and consider it for
     `story_map.dart` and `check_decision.dart`.
7. **The invalid-JSON contract line.**
   - **Choice:** put the `kind` and `building_type` choices inside placeholder strings, and test
     that the example is valid JSON.
   - **Rationale:** this removes a plausible trigger. A value copied literally already degrades to
     "no place", without refusing the outline.
   - **Revisit if:** place quality drops for some model. Then list the choices in a separate rule
     line.
8. **No "write compact JSON" or other prompt changes.**
   - **Choice:** the only prompt change is the contract fix.
   - **Rationale:** compactness is a budget concern, which is out of scope. Fewer prompt changes
     carry less risk to Haiku.
   - **Revisit if:** the token-limit issue wants it.
9. **Wrong numbers of items.**
   - **Choice:** trim extra items (`extra_items_trimmed`). Still refuse fewer.
   - **Rationale:** trimming gives exactly what was asked for, and the player reviews the outline.
     Too few is a structure the player did not request, and regenerating is one tap.
   - **Revisit if:** events often show trimmed arcs that read badly, or refusals for too few. Then
     consider accepting fewer and telling the player.
10. **Non-object items in `acts`, `scenes` or `beats`.**
    - **Choice:** drop them, then apply the count rule.
    - **Rationale:** they are noise, and the count rule still guards the structure.
    - **Revisit if:** this hides real structure errors.
11. **A missing or empty beat objective.**
    - **Choice:** fall back to the beat title (`objective_from_title`). Missing titles and labels
      are still refused.
    - **Rationale:** the title is an editable stand-in. Inventing titles would hide a badly broken
      reply.
    - **Revisit if:** missing titles appear in logged `problem` values. Then consider "Scene N"
      defaults.
12. **Text with the wrong type.**
    - **Choice:** coerce numbers and booleans to strings (`text_coerced`). Objects and lists are
      still refused.
    - **Rationale:** scalars convert without loss. Nesting means the reply is not in the
      contract's shape.
    - **Revisit if:** models often nest text, such as `{"text": "..."}`.
13. **Titles over 200 characters.**
    - **Choice:** shorten to 199 characters plus `…` (`title_shortened`).
    - **Rationale:** this is harmless and editable.
    - **Revisit if:** never likely.
14. **Placeholder director notes and the leak check.**
    - **Choice:** treat a fixed set of placeholders ("none", "n/a", "-", "nothing" and so on,
      ignoring case and a trailing ".") as empty notes. Real notes keep the unchanged
      case-insensitive substring leak check.
    - **Rationale:** a placeholder is not a secret. The leak check guards the player from spoilers
      and stays strict.
    - **Revisit if:** short real notes, such as a single name, cause frequent refusals. Do not relax
      the check without a design discussion.
15. **`possible_outcomes` shapes.**
    - **Choice:** null gives none. From a list, objects are kept, strings become labels and other
      items are dropped. A single object is wrapped in a list. Anything else gives none. All of
      these record `outcomes_repaired`.
    - **Rationale:** outcomes are optional, and the leak check still runs on every outcome kept.
    - **Revisit if:** outcomes become required by play logic.
16. **Reply-level leniency limits.**
    - **Choice:** unwrap a single wrapper object that contains `acts`. Do not accept a top-level
      array, camelCase keys, trailing commas, comments or single quotes.
    - **Rationale:** the wrapper is unambiguous. The others are ambiguous, or would need a JSON
      repair parser.
    - **Revisit if:** the logged `problem` shows "the reply is not JSON" for these models. Then
      consider a small trailing-comma repair.
17. **No retry and no structured-output parameters.**
    - **Choice:** no automatic retry, no repair request, and no `response_format` or JSON mode.
    - **Rationale:** a retry adds cost and wait without a known cause. Provider support for
      `response_format` varies, and it could cause new rejections.
    - **Revisit if:** the logs show occasional, random bad JSON that one retry would fix.
18. **What to log and where.**
    - **Choice:** a new `outline_generated` event, in the style of `story_map_proposed`, with:
      - outcome, category, `problem`, HTTP status;
      - provider mode, model, sizes;
      - repairs, places named, duration.

      The event is added to `keptTurnEvents` and titled "Outline · …" on Turn events.
    - **Rationale:** release builds have no log receiver, and Turn events is how players share
      diagnostics. `problem` names only fields and counts, which an existing test enforces and a
      new redaction test checks.
    - **Revisit if:** outline events crowd out turn events within the 100-entry limit. Then give
      them their own limit.
19. **The user message.**
    - **Choice:** keep the message generic, add "or try another model", and do not show `problem`
      to the player.
    - **Rationale:** `problem` is developer English about field paths. The player's useful actions
      are to retry or to switch model.
    - **Revisit if:** testers want the detail on screen. Then show it in director mode only.
20. **Scope with respect to #407.**
    - **Choice:** do not touch turn or place parsing. `readReplyObject` is documented as reusable
      there.
    - **Rationale:** #407 is a separate ticket on a separate path.
    - **Revisit if:** #407 starts.
21. **SOP applicability.**
    - **Choice:** follow the repository's conventions (`.agents/skills/azerpg-development/SKILL.md`,
      the existing Dart style and the test layout). Do not apply the Motz .NET/WPF SOPs.
    - **Rationale:** the SOP index scopes those standards to .NET desktop apps.
    - **Revisit if:** the user asks for them to apply to AzeRPG.

## References

- Ticket: GitHub issue #408 (mthous72/AzeRPG). The token-limit fix is tracked in the user's
  separate issue.
- Research: `thoughts/shared/research/2026-12-10-issue-408-outline-fails-some-models-research.md`
- Prior plan: `thoughts/shared/plans/2026-12-10-issue-352-outline-scene-locations-plan.md`
  (decision 5)
- Event pattern: `client/lib/services/places/story_map_builder.dart:142-158, 330-355`
- Reply reading: `client/lib/engine/src/outline_reply.dart:101-261`
- Error mapping: `client/lib/services/outlines/outline_service.dart:155-160`
- Kept events: `client/lib/services/crash/turn_events.dart:12-18`,
  `client/lib/screens/turn_events_page.dart:63-72`
- Related: #407 (turn place parsing with Nova Lite), which is separate
