# #412 Write outlines act by act (10,000 output tokens per act) Implementation Plan

## Overview

In direct mode, write the campaign outline one act at a time. Each act is its own streamed
OpenRouter request with `max_tokens = 10000`. Every request after the first carries the acts
already written. The acts are merged into one `OutlineDraft` and saved in the existing single
transaction, so a failure in any act saves nothing. The review page shows "Writing act k of N…"
while it works. The offline template outline does not change. Part of epic #409 (after #410
max 3 acts and #411 cast cards).

## Current State Analysis

- Direct mode sends **one** request for the whole outline. `max_tokens` is
  `max(settings.maxOutputTokens, outlineOutputTokens(request))`
  (`client/lib/services/outlines/outline_service.dart:671-699`). The estimate is in
  `client/lib/engine/src/outline_reply.dart:94-101` and is capped at 32768.
- The pipeline: `OutlineService._generate` → `OutlineGenerator(provider).generate`
  (`engine/src/outline.dart:40-55`) → `ModelOutlineProvider.generate`
  (`outline_reply.dart:425-436`) → the service's `complete` closure (stream into a string) →
  `readOutlineReply(raw, request)` (`outline_reply.dart:173-279`). That function builds the
  whole draft with engine-made IDs and links.
- Nothing is written until the single `_database.applyChanges` at
  `outline_service.dart:235-238`. Places go through `applyOutlinePlaces` once over every scene
  in order (`:212-217`). That function already reuses a place created by an earlier scene with
  the same `locationKey` (`location_proposals.dart:764-836`).
- The system prompt is built per request in the closure from strings computed once per
  `generate`: instructions, relationship, places, cast (#411), safety
  (`outline_reply.dart:77-92`, `outline_service.dart:182-199`). The user message is
  `OutlineGenerator.buildPrompt` (`outline.dart:57-73`). It says
  `Acts: N; scenes per act: …`.
- The contract says "Give exactly the number of acts, scenes per act and beats per scene asked
  for." (`outline_reply.dart:34`).
- The UI (`screens/outline_review_page.dart:154-177`) shows only the button label "Generating…"
  through `_run`/`_working`. The client has no progress-callback pattern.
- Diagnostics: one `outline_generated` event per `generate` (`outline_service.dart:136-153,
  242-268`). Its fields are documented by hand in `docs/operations/observability.md:157-173`.
- `OutlineRequest.copyWith` exists (`models.dart:896`). `EngineEnv.newId()` is a random UUID
  (`schema.dart:24`), so IDs from separate `readOutlineReply` calls do not collide.
- Every existing direct-mode test fixture is a one-act reply in `{"acts":[…]}` shape
  (`test/outline_service_test.dart:35-92`, `test/support/outline_replies.dart:6-11`,
  `test/outline_review_page_test.dart:640-680`). So a one-act outline is one request with the
  same reply shape as today.

## Desired End State

- In direct mode, `OutlineService.generate` sends `act_count` requests in sequence. Each has
  `max_tokens == 10000`, is streamed, and has the same system message. Request k's user
  message is the base prompt plus an act section saying "write act k of N". From request 2 on,
  the act section also holds the acts already written as compact JSON, with each scene's place
  name.
- Each reply is read with the existing lenient `readOutlineReply`, using a one-act copy of the
  request. The parts are merged by a new engine function into one validated `OutlineDraft`.
  The service then runs places, versioning, re-validation and one `applyChanges`, as today.
- Any failure in any act (bad reply, truncation, HTTP error) throws before the save, so nothing
  is saved.
- `generate` takes an optional `onProgress(act, total)` callback. It is called before each
  act's request. The review page shows "Writing act k of N…" on the Generate button.
- `outline_generated` gains `acts_written`: the acts read successfully in direct mode (null
  offline). It is documented in `observability.md`.
- The offline and relationship template providers are not touched.

### Key Discoveries:
- Reusing `readOutlineReply` with `request.copyWith({'act_count': 1})` keeps all of #408's
  repairs and checks per act, with no parser change (`outline_reply.dart:173-279`).
- The cross-act place reuse already exists in `applyOutlinePlaces`
  (`location_proposals.dart:764-836`). The model only needs to be shown earlier acts' place
  names, so it gives the same name.
- `OutlineGenerator.buildPrompt` is used by test parity support (`test/engine/support.dart:276`),
  so it stays unchanged. The act section is appended separately.
- `outlineOutputTokens` has one production use (`outline_service.dart:674`), one test
  (`test/engine/outline_reply_test.dart:605-614`) and one doc-comment mention
  (`engine/src/story_map.dart:30`).

## What We're NOT Doing

- No clamping to a model's own output cap (`top_provider.max_completion_tokens` is not read).
- No input-token or context-length budget check.
- No cancellation when the page is left. Generation runs on and saves, as today.
- No per-act arc stage for relationship campaigns.
- No change to the offline `DeterministicOutlineProvider` / `RelationshipOutlineProvider`.
- No retry of a failed act, and no resuming from the act that failed.
- No change to `tools/fake_openrouter.py`.
- No one-event-per-act diagnostics.
- No change to `OutlineGenerator.buildPrompt`, the reply parser's repairs, or the outline
  schema.

## Implementation Approach

Put the per-act loop in the engine's `ModelOutlineProvider`, which is engine-level and testable
without the network (ADR-009). The service's `complete` closure stays a single-request sender
with a flat 10,000-token limit. Add two pure engine functions:
- `outlineActPrompt`: the per-act user message.
- `mergeOutlineActs`: the parts → one `GeneratedOutline`.

Thread a progress callback from the page through the service into the provider.

Before writing code, the implementer reads `M:\Software Development\Docs\SOP\Software_Development_Standards_Index.md`,
`Development_Best_Practices.md` and (for Phase 3) `UI-Standards.md`, per CLAUDE.md. Those SOPs
are .NET-oriented. Follow every SOP rule that applies to Dart/Flutter (per CLAUDE.md, the SOP
wins over the codebase), and flag any conflict with the repo's conventions in the PR.

---

## Phase 1: Engine — act prompt, merge, act-by-act provider

### Overview
The engine writes an outline as N one-act requests and merges them. The token budget becomes a
flat per-act constant.

### Changes Required:

#### 1. Per-act token budget (replaces the estimate)
**File**: `client/lib/engine/src/outline_reply.dart`
**Changes**: Delete `outlineOutputTokens` (:94-101). Add:

```dart
/// The output tokens each act of a model's outline may use (#412). An
/// outline is written one act at a time, so each request gets this much
/// room whatever the outline's size or the campaign's limit for a turn.
const outlineActOutputTokens = 10000;
```

**File**: `client/lib/engine/src/story_map.dart:30-31`. Change the doc comment
"as `outlineOutputTokens` is for outlines" to "as `outlineActOutputTokens` is for each act of an
outline".

#### 2. Contract sentence
**File**: `client/lib/engine/src/outline_reply.dart:34`
**Changes**: Replace
`'Give exactly the number of acts, scenes per act and beats per scene asked for.\n'` with
`'Give exactly the acts, scenes per act and beats per scene asked for in this message.\n'`.
This sentence must not tell the model to write all N acts when only one is asked for. Tests
compare against the `outlineInstructions` constant, so they follow the change.

#### 3. `outlineActPrompt`
**File**: `client/lib/engine/src/outline_reply.dart`
**Changes**: Add a public function that builds the user message for act [act] (1-based) from
the base [prompt] (`OutlineGenerator.buildPrompt`) and the parts already [written]:

```dart
/// The user message asking for act [act] (from 1) of [request]'s outline:
/// [prompt] (see `OutlineGenerator.buildPrompt`), then what this reply
/// holds, then the acts already [written], so the model continues them and
/// reuses their places' names (#412).
String outlineActPrompt(String prompt, OutlineParameters request, int act,
    List<GeneratedOutline> written) {
  final total = request.actCount;
  final buffer = StringBuffer(prompt)
    ..write('\n\nThe outline is written one act at a time. Write act $act of '
        '$total now: reply with {"acts": [...]} holding only that act, with '
        '${request.scenesPerAct} scenes of ${request.beatsPerScene} beats each.');
  if (written.isNotEmpty) {
    buffer
      ..write('\nThe acts already written follow. Continue the story from '
          'them and do not repeat them. A scene at a place they name gives '
          'that place\'s name.\n')
      ..write(outlineActsText(written));
  }
  if (act == total && total > 1) {
    buffer.write('\nThis is the last act: bring the campaign to its end.');
  }
  return buffer.toString();
}
```

Add `outlineActsText(List<GeneratedOutline> written)` (public, for tests). It returns compact
`jsonEncode({'acts': [...]})` in the contract's shape, without IDs, links, statuses,
`possible_outcomes` or place descriptions:
- act: `title`, `purpose`, `scenes`;
- scene: `title`, `objective`, `director_notes`, `location` (when `scenePlaces[scene.id]` has a
  name: `{'name': …, 'kind': …}` with `kind` only when present), `beats`;
- beat: `title`, `objective`, `player_summary`, `director_notes`.

Walk each part's `draft.acts` → `sceneIds` → `beatIds` in order, using id→scene and id→beat
maps of that part's draft. Add `import 'dart:convert';`.

#### 4. `mergeOutlineActs`
**File**: `client/lib/engine/src/outline_reply.dart`
**Changes**:

```dart
/// One outline for [request] from [parts], each a one-act outline read
/// with [readOutlineReply], in act order (#412). Acts, scenes, beats and
/// generation notes keep their order; the scenes' places and the repairs
/// are combined.
GeneratedOutline mergeOutlineActs(
    List<GeneratedOutline> parts, OutlineRequest request,
    {EngineEnv env = const EngineEnv()}) {
  final campaignId = request.campaignId;
  if (campaignId == null) {
    throw const InvalidInputError('campaign id is required');
  }
  try {
    final draft = OutlineDraft.validate({
      'campaign_id': campaignId,
      'version': 1,
      'mode': request.mode,
      'brief': request.brief,
      'acts': [for (final p in parts) for (final a in p.draft.acts) a.json],
      'scenes': [for (final p in parts) for (final s in p.draft.scenes) s.json],
      'beats': [for (final p in parts) for (final b in p.draft.beats) b.json],
      'generation_notes': [for (final p in parts) ...p.draft.generationNotes],
    }, env);
    return GeneratedOutline(draft,
        scenePlaces: {for (final p in parts) ...p.scenePlaces},
        repairs: {for (final p in parts) ...p.repairs});
  } on ValidationError catch (error) {
    throw OutlineReplyError('${error.model} has a field that is missing or '
        'not acceptable: ${error.issues.first.loc.join('.')}');
  }
}
```

The implementer checks the actual getter names (`generationNotes`, `acts`, `scenes`, `beats`,
`.json`) on `OutlineDraft` and its parts in `models.dart` and adjusts. If `OutlineDraft.validate`
fills defaults that a part's `.json` already holds (e.g. `review_status`, `change_history`), the
parts' act, scene and beat JSON is what gets passed. The top-level fields are rebuilt as above.

#### 5. Act-by-act `ModelOutlineProvider`
**File**: `client/lib/engine/src/outline_reply.dart:423-436`
**Changes**:

```dart
/// Called before act [act] of [total] is asked for (#412).
typedef OutlineActProgress = void Function(int act, int total);

/// Writes outlines with a model, one act at a time (#412): each act is one
/// prompt sent through [complete] (see [outlineActPrompt]) and read with
/// [readOutlineReply]; the acts are merged with [mergeOutlineActs]. Any
/// act that fails fails the outline.
class ModelOutlineProvider implements OutlineProvider {
  const ModelOutlineProvider(this.complete,
      {this.env = const EngineEnv(), this.onAct});

  /// Sends one act's prompt to the model and returns its whole reply.
  /// [request] asks for one act.
  final Future<String> Function(String prompt, OutlineRequest request) complete;
  final EngineEnv env;
  final OutlineActProgress? onAct;

  @override
  Future<GeneratedOutline> generate(
      String prompt, OutlineRequest request) async {
    final one = request.copyWith({'act_count': 1});
    final written = <GeneratedOutline>[];
    for (var act = 1; act <= request.actCount; act++) {
      onAct?.call(act, request.actCount);
      final raw =
          await complete(outlineActPrompt(prompt, request, act, written), one);
      written.add(readOutlineReply(raw, one, env: env));
    }
    return mergeOutlineActs(written, request, env: env);
  }
}
```

`OutlineGenerator.generate`'s mismatch checks stay as they are. They run on the merged draft.

#### 6. Engine tests
**File**: `client/test/engine/outline_reply_test.dart`
**Changes**:
- Remove `'a larger outline is given more output tokens'` (:605-614). Add
  `outlineActOutputTokens == 10000`.
- `ModelOutlineProvider` with 3 acts: a fake `complete` records prompts and requests and
  returns three distinct one-act replies.
  - 3 calls; every `request.actCount == 1`.
  - The merged draft has 3 acts in order (titles), `scenesPerAct` scenes each, and unique IDs
    across acts.
  - Each act's `sceneIds` point at its own scenes.
  - `generation_notes` are concatenated in order; `repairs` and `scenePlaces` are unions.
  - `onAct` is called with `(1,3),(2,3),(3,3)`.
- Prompts:
  - Prompt 1 contains `Write act 1 of 3` and not `already written`.
  - Prompt 2 contains act 1's title and its scene place name.
  - Prompt 3 contains acts 1 and 2's titles and `This is the last act`.
  - No prompt contains an act ID.
- A bad second reply throws `OutlineReplyError`, `complete` is called twice and `onAct` stops
  at `(2,3)`.
- `outlineActsText` leaves out `possible_outcomes`, IDs and place descriptions.
- A one-act outline: prompt has `Write act 1 of 1` and no "last act" line.
- The existing `'the generator accepts what the model provider returns'` test (:507-533) still
  passes unchanged.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes (format, analyze, all tests, decoy-APPDATA guard): `pwsh tools/check.ps1` from the worktree root
- [x] No remaining references: `outlineOutputTokens` does not appear under `client/`

#### Manual Verification:
- [ ] None for this phase (engine only)

**Implementation Note**: After automated verification passes, continue to Phase 2. The engine
change is covered by unit tests.

---

## Phase 2: Service — flat 10k per act, progress, diagnostics

### Overview
The service sends each act with 10,000 output tokens, passes progress through and records how
many acts were written.

### Changes Required:

#### 1. `OutlineService.generate` signature and progress
**File**: `client/lib/services/outlines/outline_service.dart`
**Changes**:
- `Future<OutlineDraft> generate(String campaignId, Map<String, dynamic> parameters,
  {OutlineActProgress? onProgress})`. Pass `onProgress` to `_generate` and then to `_provider`.
  Update the doc comment: "In direct mode the model writes the outline one act at a time
  (#412), each act with up to `outlineActOutputTokens` output tokens and the acts already
  written; [onProgress] is called before each act. A failure in any act saves nothing."
- In `_provider(...)`, add an `OutlineActProgress? onAct` parameter. Build
  `ModelOutlineProvider(..., onAct: onAct)`.
- In `_generate`, in direct mode, pass a wrapper:
  ```dart
  void onAct(int act, int total) {
    fields['acts_written'] = act - 1;
    onProgress?.call(act, total);
  }
  ```
  After `OutlineGenerator(...).generate(...)` returns in direct mode, set
  `fields['acts_written'] = request.actCount`.
  Offline: no wrapper, and the field stays null.

#### 2. Flat per-act budget in the closure
**File**: `client/lib/services/outlines/outline_service.dart:671-699`
**Changes**: Remove `needed`/`outlineOutputTokens`. Send `maxOutputTokens: outlineActOutputTokens`.
Replace the comment with: "Each act of an outline gets `outlineActOutputTokens` (#412),
whatever the campaign's limit for a turn." `settings.model` and `settings.temperature` are
still used. The closure's `request` parameter becomes unused (rename it to `_`).

#### 3. Diagnostics field
**File**: `client/lib/services/outlines/outline_service.dart:242-268`
**Changes**: Add `'acts_written': fields['acts_written']` after `beats_per_scene`.

**File**: `docs/operations/observability.md:157-173`
**Changes**: Add a row after `act_count, scenes_per_act, beats_per_scene`:
`| acts_written | Direct mode: the acts whose reply was read before the request ended. Each act is its own request (#412), so on an error the act that failed is acts_written + 1. Null offline. |`
Also amend the `provider_truncated` / `outline_invalid_reply` wording if it says "the reply" in
a way that implies one request. Keep the edit minimal.

#### 4. Service tests
**File**: `client/test/outline_service_test.dart`
**Changes**: Add a helper `actReply(int act, {List<Object?> locations = const ['#none']})`. It
returns a one-act `{"acts":[…]}` reply with title `Act $act title`, `scenes_per_act` scenes
(each optionally with a `location`) and 1 beat each. Use parameters with `act_count: 3`,
`scenes_per_act: 1`, `beats_per_scene: 1`. Tests:
- **3-act outline from three replies**:
  - `direct([actReply(1), actReply(2), actReply(3)])`;
  - 3 requests;
  - `draft.acts` titles are in order;
  - 3 scenes and 3 beats;
  - `(await stored()).single.json == draft.json`;
  - version 1.
- **Each later request includes the acts already written**:
  - request 0's user message has `Write act 1 of 3` and no `already written`;
  - request 1's has `Act 1 title`;
  - request 2's has `Act 1 title` and `Act 2 title`.
  - The system message is identical across the 3 requests and still holds the cast text
    (#411). Reuse the cast setup from the #411 group, or assert `system` is equal across
    requests and contains a known card name.
- **Failure in act 2 saves nothing**:
  - `direct([actReply(1), 'Sorry, I cannot do that.'])` → `failsWith(outlineInvalidReply)`;
  - `requests.length == 2`;
  - `stored()` is empty;
  - no place rows are written. Use `actReply(1, locations: ['The Old Mill'])` and assert the
    places table is empty, with the same helper the #352 tests use.
- **Truncation in act 2 saves nothing**: use a `respond` callback that counts calls. It returns
  a valid act on call 1 and `openRouterDelta('{"acts": [', finishReason: 'length')` on call 2
  → `failsWith('provider_truncated')`. `stored()` is empty.
- **Token limit per request**:
  - every request in the 3-act run has `max_tokens == outlineActOutputTokens` (10000);
  - with the campaign's `model_settings.max_output_tokens: 16000`, each request still sends
    10000;
  - with the default 2048, it sends 10000.
  - Replaces `'an outline gets the output tokens its size needs'` (:193-208).
- **Places across acts (#352)**:
  - act 1's scene at `{'name': 'The Old Mill', 'kind': 'building'}`, act 3's scene at
    `'the old mill'`;
  - one new place is saved;
  - both scenes have the same `location_id`;
  - request 2's and request 3's user messages contain `The Old Mill`;
  - a stored place named in act 2 is reused (existing stored-place reuse still works).
- **Progress**:
  - `onProgress` records `[(1,3),(2,3),(3,3)]` on success;
  - `[(1,3),(2,3)]` on the act-2 failure;
  - offline `generate` with `act_count: 3` never calls it.
- **Diagnostics** (in the existing diagnostics group, ~:703+):
  - `acts_written == 3` on the 3-act ok;
  - `== 1` on the act-2 failure;
  - `isNull` offline.
- Existing single-act tests (`requests.single`) keep passing unchanged, because a 1-act outline
  is one request.
- Offline tests (e.g. :486) are unchanged. They are the "template unchanged" check.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes: `pwsh tools/check.ps1` from the worktree root
- [x] `docs/operations/observability.md` lists `acts_written`

#### Manual Verification:
- [ ] With a real OpenRouter key, a 3-act outline is generated, and the Turn events screen shows
      `outline_generated` with `acts_written` 3
- [ ] A model whose output cap is under 10k (e.g. Nova Lite) is tried. Record whether
      OpenRouter rejects or truncates, as input for the follow-up decision on clamping (see
      Decisions)

**Implementation Note**: After automated verification passes, pause for human confirmation of
the manual checks before Phase 3. In autonomous runs, record that the manual checks are pending
and continue.

---

## Phase 3: UI — "Writing act k of N…"

### Overview
The review page shows which act is being written.

### Changes Required:

#### 1. Progress label
**File**: `client/lib/screens/outline_review_page.dart:154-177`
**Changes**: In `_generate`, pass
```dart
onProgress: (act, total) {
  if (mounted) setState(() => _working = 'Writing act $act of $total…');
},
```
to `widget.outlines.generate(...)`. `_run` still starts with `'Generating…'`, which offline
mode keeps, and clears `_working` in `finally`. Update the `_working` doc comment (:62) to
mention "Writing act 2 of 3…".

#### 2. Mode note
**File**: `client/lib/screens/outline_review_page.dart:485-487`
**Changes**: Direct text becomes `'A model writes the outline one act at a time with your
OpenRouter key. A large outline can take a minute or more.'` The existing test asserts
`contains('A model writes the outline')`, so it still passes.

#### 3. Widget test
**File**: `client/test/outline_review_page_test.dart`
**Changes**: Add a direct-mode test modelled on `'direct mode: a bad reply is shown and nothing
is saved'` (:636-700).
- Set acts to 2 and scenes and beats to 1.
- The `MockClient.streaming` handler answers call 1 with a valid one-act reply. Call 2 waits on
  a `Completer`.
- After tapping Generate and letting call 1 finish (within `tester.runAsync`), pump and expect
  the button text `Writing act 2 of 2…`.
- Complete the gate with a valid reply. Expect "Outline version 1 is ready to review." and the
  button back to `Generate outline`. Follow the file's existing `runAsync`/`pumpAndSettle`
  pattern for the stream.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes: `pwsh tools/check.ps1` from the worktree root

#### Manual Verification:
- [ ] In direct mode, generating a 3-act outline shows "Writing act 1 of 3…", then "2 of 3…",
      then "3 of 3…" on the button. Inputs stay disabled throughout.
- [ ] Offline mode still shows "Generating…" and produces the same template outline as before
- [ ] An error in a later act shows the error text and leaves no new outline version

**Implementation Note**: Pause for human confirmation of the manual checks before opening the
PR. In autonomous runs, list them as pending in the PR.

---

## Testing Strategy

### Unit Tests:
- Engine: per-act prompt text, prior-acts JSON shape, merge order/ID uniqueness/unions, provider
  loop, progress calls, and failure on act k.
- Service: three replies → one saved outline; act-2 invalid reply and act-2 truncation save
  nothing (no outline, no places); `max_tokens == 10000` on every request whatever the campaign
  limit; cross-act place reuse; progress; `acts_written`.

### Integration Tests:
- None planned (no integration or smoke runs).

### Manual Testing Steps:
1. Direct mode, 3 acts × 2 scenes × 3 beats: watch the button progress. Review the outline for
   continuity across acts and reused place names.
2. Force a failure (e.g. a model that returns prose) and confirm no new version or places
   appear.
3. Offline mode: generate and compare with the previous template.

## Performance Considerations

- Up to 3 sequential requests instead of 1. Wall time grows roughly linearly, but each request
  is smaller and less likely to truncate.
- Input grows per act. Request 3 carries acts 1–2 as compact JSON without outcomes or place
  descriptions. At the largest size (8 scenes × 12 beats) that is roughly 10–15k input tokens,
  plus the cast (up to about 6k) and places. No context-length check is added (see Decisions).

## Migration Notes

None. No schema or stored-data change. Saved outlines are untouched.

## References

- Ticket: GitHub mthous72/AzeRPG #412 (epic #409)
- Research: `thoughts/shared/research/2026-12-11-412-outline-act-by-act-research.md`
- Related plans: `thoughts/shared/plans/2026-12-10-issue-408-outline-fails-some-models-plan.md`,
  `thoughts/shared/plans/2026-12-10-410-max-three-acts-plan.md`,
  `thoughts/shared/plans/2026-12-11-411-outline-cast-cards-plan.md`
- Key code: `client/lib/engine/src/outline_reply.dart:18-48,94-101,173-279,423-436`,
  `client/lib/engine/src/outline.dart:40-73`,
  `client/lib/services/outlines/outline_service.dart:136-268,651-700`,
  `client/lib/screens/outline_review_page.dart:105-121,154-177,484-502`,
  `client/lib/engine/src/location_proposals.dart:764-836`

## Decisions Made Autonomously

1. **Act reply contract (research OQ1).**
   - Question: Should each act reply be a bare act object or `{"acts":[one act]}`?
   - Choice: Keep `{"acts":[...]}` holding one act, read by the existing `readOutlineReply`
     with `request.copyWith({'act_count': 1})`.
   - Rationale: Zero parser change. All #408 repairs (wrapper, extras trimmed, fences) apply per
     act. Every existing one-act test fixture stays valid.
   - Revisit if: models often return a bare act object. Then add a lenient "single act object"
     repair.
2. **Generation notes (OQ1).**
   - Question: Where do `generation_notes` go when each act has its own?
   - Choice: Concatenate each act's notes in act order.
   - Rationale: Simple, lossless and order-preserving.
   - Revisit if: notes become repetitive. Then dedupe or keep only the last act's.
3. **Prior-act context form (OQ2).**
   - Question: Full JSON of earlier acts, or a summary?
   - Choice: Compact JSON of earlier acts in the contract shape, without IDs, links, statuses,
     `possible_outcomes` or place descriptions. Director notes and player summaries are kept,
     and so is each scene's place name and kind.
   - Rationale: Director notes carry the secrets later acts must honour. Dropping outcomes and
     descriptions saves input tokens. The engine's normalized form (not the raw reply) avoids
     resending prose or fences.
   - Revisit if: later acts lose continuity (add outcomes back) or requests hit context limits
     (switch to a summary).
4. **Places named in earlier acts (OQ2).**
   - Question: Append earlier acts' places to `outlinePlacesText`?
   - Choice: No. They are shown inside the prior-acts JSON, with an explicit line telling the
     model to give the same name for the same place. `applyOutlinePlaces` already dedupes by
     name and alias across the whole outline.
   - Rationale: No change to the places text or its 20-place cap. Dedupe already works.
   - Revisit if: models invent variant names for the same place.
5. **Per-act prompt wording (OQ3).**
   - Question: How do we ask for act k of N without the model writing N acts?
   - Choice: Keep `buildPrompt` (it states the whole outline's size) and append "The outline is
     written one act at a time. Write act k of N now: reply with {"acts": [...]} holding only
     that act…". For the final act of a multi-act outline, add "This is the last act: bring the
     campaign to its end." Change the contract sentence to "…asked for in this message."
   - Rationale: `buildPrompt` is shared with parity test support. Extra acts would be trimmed
     anyway (`extra_items_trimmed`).
   - Revisit if: models still write several acts per reply (visible as `extra_items_trimmed`
     in diagnostics).
6. **Where the loop lives (OQ4).**
   - Question: In the service closure, or in an engine-level provider?
   - Choice: In the engine's `ModelOutlineProvider`, with new public `outlineActPrompt`,
     `outlineActsText` and `mergeOutlineActs`. The service closure stays a single-request
     sender. `OutlineGenerator`'s mismatch checks run once, on the merged draft.
   - Rationale: ADR-009 (engine logic in the engine), unit-testable without HTTP, minimal
     interface change.
   - Revisit if: other providers need per-act behaviour.
7. **Token budget (OQ5).**
   - Question: `max(campaign limit, 10000)`, or a flat 10,000?
   - Choice: A flat `outlineActOutputTokens = 10000` on every act request, whatever the
     campaign's turn limit. Delete `outlineOutputTokens`.
   - Rationale: Matches the ticket's "up to 10,000 output tokens each" and the user's stated
     budget. The campaign limit is for turns. A flat value is simple to test.
   - Revisit if: users with reasoning models who raised the campaign limit above 10k see
     `provider_truncated`. Then switch to `max(campaign, 10000)`.
8. **Per-model output-cap clamping (OQ5).**
   - Question: Clamp to each model's own output cap?
   - Choice: Not done. The catalog does not read `top_provider.max_completion_tokens`, and
     adding it is not trivial (catalog parsing, plumbing to the service, tests). This follows
     the user's instruction to keep scope to #412.
   - Revisit if: models capped below 10k (e.g. Nova Lite, about 5k) reject the request. File a
     follow-up to read `max_completion_tokens` and clamp. Phase 2's manual check gathers this
     evidence.
9. **Diagnostics (OQ6).**
   - Question: One event per `generate`, or one per act?
   - Choice: Keep one `outline_generated` event per `generate`. Add one field,
     `acts_written`, which is null offline. Do not add `max_tokens`, because it is now a
     constant.
   - Rationale: Smallest change. The failed act is `acts_written + 1`. No per-act event noise.
   - Revisit if: per-act timing or token usage is needed.
10. **Progress API and UI (OQ7).**
    - Question: How is progress passed, and how is it shown?
    - Choice: An optional `onProgress(int act, int total)` callback
      (`typedef OutlineActProgress`) on `OutlineService.generate`. It is passed to
      `ModelOutlineProvider.onAct` and called before each act's request. The page sets the
      existing Generate-button label `_working` to "Writing act k of N…", with no dialog.
    - Rationale: There is no existing progress pattern. A callback is the smallest API. The
      button label is already the page's busy indicator.
    - Revisit if: a more prominent indicator is wanted, e.g. the `places_page` dialog style.
11. **Cancellation / leaving the page (OQ8).**
    - Question: Should generation stop between acts when the page is left?
    - Choice: Not added. Generation runs on and saves, as today. The callback guards
      `setState` with `mounted`.
    - Rationale: Out of #412's acceptance criteria. Unchanged behaviour.
    - Revisit if: users leave mid-generation and are surprised by a saved outline or by cost.
12. **Relationship campaigns (OQ9).**
    - Question: Name the arc stage for act k in the per-act prompt?
    - Choice: No. The fixed `relationshipOutlineInstructions` stays in the system message, and
      "act k of N" plus the prior acts lets the model place the stage.
    - Rationale: Keeps scope and the template untouched.
    - Revisit if: relationship outlines repeat or skip stages.
13. **Context length (OQ10).**
    - Question: Check the growing input against `contextLength`?
    - Choice: No budget check. Prior acts are compacted (Decision 3) to limit growth.
    - Rationale: There is no input-budget mechanism today, and adding one is a separate
      concern.
    - Revisit if: `provider_rejected` or 400s appear on act 3 with small-context models.
14. **Smoke fake (OQ11).**
    - Question: Should `tools/fake_openrouter.py` gain a valid per-act outline reply?
    - Choice: Out of scope, no change.
    - Rationale: Nothing in Dart uses it, and the user said not to plan smoke runs.
    - Revisit if: manual smoke testing of outlines is needed.
15. **Errors per act.**
    - Question: Should the act number be added to `OutlineReplyError.problem`?
    - Choice: No. Problem strings stay unchanged, and `acts_written` identifies the act.
    - Rationale: Existing tests and docs assert the problem text.
    - Revisit if: diagnostics readers find `acts_written` + 1 unclear.
16. **SOP applicability.**
    - Question: How do the CLAUDE.md SOPs (which are .NET/WPF-oriented) apply to this Flutter
      repo?
    - Choice: The implementer reads them as mandated and follows every rule that applies to
      Dart/Flutter (CLAUDE.md: the SOP wins over the codebase). Any conflict is flagged in the
      PR. .NET-only rules are not applicable.
    - Rationale: CLAUDE.md makes SOP compliance mandatory, but much of it targets C#/WPF.
    - Revisit if: an SOP rule clearly targets Flutter and conflicts with the repo's style.
