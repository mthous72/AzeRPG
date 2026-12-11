# #410 Outlines have at most 3 acts: Implementation Plan

## Overview

Lower the most acts an outline request may ask for from 6 to 3 (#410, part of epic #409). New
outline requests with 4 or more acts are refused by the engine and cannot be chosen in the outline
form, which offers 1 to 3. Outlines saved earlier with 4 to 6 acts still load, display, can be
approved and are played as before.

## Current State Analysis

- The only act limit is `act_count` in `_outlineParameters()`
  (`client/lib/engine/src/models.dart:858`, `IntType(ge: 1, le: 6)`), shared by
  `OutlineParameters` and `OutlineRequest`.
- `OutlineRequest.validate` runs only when a new outline is generated
  (`client/lib/services/outlines/outline_service.dart:131-139`); a refusal becomes
  `OutlineException.requestInvalid` ("Check the outline brief and sizes, then try again.").
- Saved outlines are `OutlineDraft`s. `OutlineDraft.acts` is `ListType(..., min: 1)` with no
  maximum (`models.dart:914`), and every load path (`engine_state_store.dart:88`,
  `campaign_bundle.dart:301`, `outline_edits.dart`, `outline_progress.dart`,
  `location_edits.dart`, `outline_service.dart:183,232`) uses `OutlineDraft.validate`. The request
  is not saved with the outline. So lowering the request limit cannot break saved outlines.
- The form (`client/lib/screens/outline_review_page.dart`) repeats the limit as literals: the Acts
  dropdown max `6` (`:475`) and the regenerate clamp `outline.acts.length.clamp(1, 6)` (`:187`).
- Frozen parity fixtures record the limit: `fixtures/engine/schemas.json:1023,1059`
  (`int[ge=1,le=6]`) and `fixtures/engine/models.json:35` ("outline request limits": `act_count: 7`
  → "Input should be less than or equal to 6"). `fixtures/engine/README.md:48-56` says a deliberate
  behaviour change is made by editing the affected `expected` values (and `schemas.json`) by hand
  in the same pull request.
- Tests that use more than 3 acts and will fail once the limit is 3:
  - `client/test/engine/engine_test.dart:548-575` (relationship template, `act_count: 5`,
    `scenes_per_act: 1`)
  - `client/test/relationship_campaign_test.dart:79-106` (`request(acts: 5, scenes: 1, beats: 2)`;
    `request()` uses `OutlineRequest.validate`, `:38-50`)
  - `client/test/engine/outline_reply_test.dart:393-401` (`request(acts: 6, scenes: 8, beats: 12)`)
- `client/test/outline_service_test.dart:506-519` refuses `act_count: 7`; it stays refused.

## Desired End State

- `OutlineRequest.validate({... 'act_count': 3})` succeeds; `'act_count': 4` fails with
  "Input should be less than or equal to 3".
- `OutlineService.generate` with `act_count: 4` throws `requestInvalid`, sends nothing and saves
  nothing.
- The outline form's Acts dropdown offers exactly 1, 2, 3.
- A saved outline with 4 acts loads (`OutlineService.load`), shows all 4 acts on the review page,
  can be approved, and plays through to its 4th act with `advanceOutline`. Regenerating from it
  opens the form with Acts set to 3.
- Parity fixtures record `le=3`; `pwsh tools/check.ps1` passes.

### Key Discoveries:
- `client/lib/engine/src/models.dart:16-26` already holds named engine limits as top-level consts
  (`playerInputMaxLength`, `journalTitleMaxLength`); the page imports `../engine/engine.dart`,
  which exports `src/models.dart` (`engine.dart:29`). A `maxOutlineActs` const fits there.
- `RelationshipOutlineProvider.build` (`client/lib/engine/src/campaign_type.dart:196-`) picks scene
  stages and places from the total scene index (`_stageAt(sceneIndex, sceneCount)`) and beat
  milestones from the total beat index, so 1 act x 5 scenes gives the same five scene places and
  1 act x 5 scenes x 2 beats the same ten beat titles as 5 acts x 1 scene. Act titles use
  `_stageAt(actNumber - 1, actCount)`: at 3 acts they are "Act 1: Meeting", "Act 2: Growing
  trust", "Act 3: Resolution" (`_stageAt` at `:166-168`).
- `DeterministicOutlineProvider.build(OutlineRequest)` (`client/lib/engine/src/outline.dart:103-`)
  only reads the request's fields, so a test can build an older 4-act outline from
  `OutlineRequest.raw({...})`, which skips validation. `client/test/engine/outline_progress_test.dart:6-17`
  (`started()`) and `:123-141` (play every beat to the end) are the patterns to follow.
- `outlineOutputTokens` (`client/lib/engine/src/outline_reply.dart:94-99`) is still capped at
  32768 at 3 acts x 8 scenes x 12 beats (estimate 67,840).

## What We're NOT Doing

- No card prompts for outline sizes (#411).
- No act-by-act generation and no change to `outlineOutputTokens` or its 32768 cap (#412).
- No upper limit on `OutlineDraft.acts`; saved outlines are not checked, trimmed or migrated.
- No limit changes for scenes per act (1-8) or beats per scene (1-12).
- No new user-facing message for an over-limit request; the generic `requestInvalid` text stays.
- No integration or smoke runs; no changes to `fixtures/upgrade/`.

## Implementation Approach

One engine constant drives both the schema limit and the form. Fixtures and tests that encode 6
are edited by hand, as the fixtures README requires. New tests prove the 3/4 boundary in the
engine, the service and the form, and that a saved 4-act outline still loads, shows, approves and
plays. Two small phases: engine first (with fixtures and engine tests), then the form and service
tests plus docs.

## Phase 1: Engine limit, fixtures and engine tests

### Overview
Lower the request limit to 3 through a named constant, update the frozen fixtures, fix the tests
that asked for more than 3 acts, and add boundary and saved-outline tests at the engine level.

### Changes Required:

#### 1. Engine constant and schema
**File**: `client/lib/engine/src/models.dart`
**Changes**: Add a public constant next to the other named limits (`:16-26`) and use it in
`_outlineParameters()` (`:858`).

```dart
/// The most acts an outline request may ask for (#410). Outlines saved
/// with more still load and play: `OutlineDraft` has no upper limit.
const maxOutlineActs = 3;
```

```dart
      _optional('act_count', const IntType(ge: 1, le: maxOutlineActs), 1),
```

#### 2. Frozen schema fixture
**File**: `fixtures/engine/schemas.json`
**Changes**: `OutlineParameters.act_count` (`:1023`) and `OutlineRequest.act_count` (`:1059`):
`"int[ge=1,le=6]"` becomes `"int[ge=1,le=3]"`. Nothing else changes.

#### 3. Frozen model case
**File**: `fixtures/engine/models.json`
**Changes**: In the "outline request limits" case (line 35), change the input `"act_count": 7` to
`"act_count": 4` (the first refused value) and the expected act_count error message to
`"Input should be less than or equal to 3"`. Keep the line's layout (one case per line, ASCII);
edit with a targeted string replacement, not a JSON reformat.

#### 4. Relationship template test (engine)
**File**: `client/test/engine/engine_test.dart` (`:548-575`)
**Changes**: Change the request to `'act_count': 1, 'scenes_per_act': 5`. The expected five
places, first/last scene titles and kinds stay the same (scene stages use the total scene index).

#### 5. Relationship arc test
**File**: `client/test/relationship_campaign_test.dart` (`:79-106`)
**Changes**: Build the beats from `request(acts: 1, scenes: 5, beats: 2)`; the ten expected beat
titles stay the same. Check act titles from a second build, `request(acts: 3, scenes: 1, beats: 2)`:
`['Act 1: Meeting', 'Act 2: Growing trust', 'Act 3: Resolution']`. Keep the planned-status and
generation-note assertions on the first draft.

#### 6. Output-token test
**File**: `client/test/engine/outline_reply_test.dart` (`:393-401`)
**Changes**: `request(acts: 6, scenes: 8, beats: 12)` becomes
`request(acts: maxOutlineActs, scenes: 8, beats: 12)`; it still expects 32768.

#### 7. Boundary tests (engine)
**File**: `client/test/engine/engine_test.dart` (in the group that already validates
`OutlineRequest`, or a new `group('outline request acts (#410)')`)
**Changes**: Add:
- `maxOutlineActs` is 3.
- `OutlineRequest.validate` with `act_count: 3` succeeds and `actCount` is 3.
- `OutlineRequest.validate` with `act_count: 4` throws `EngineValueError`, and so does
  `OutlineParameters.validate` with `act_count: 4`.

#### 8. Saved outlines with more acts still load and play (engine)
**File**: `client/test/engine/outline_progress_test.dart`
**Changes**: Add a test "an outline saved with more than 3 acts still loads and plays (#410)":
build a 4-act outline with `DeterministicOutlineProvider().build(OutlineRequest.raw({'mode':
'guided', 'brief': 'Reach the harbour.', 'campaign_id': 'c', 'act_count': 4, 'scenes_per_act': 1,
'beats_per_scene': 1, 'constraints': <String>[]}))`; check `OutlineDraft.validate(draft.json)`
round-trips with 4 acts; `startOutline` it; then finish every beat with `advanceOutline` (as in the
"finishing the last beat" test) and check the last active beat before the end was "Beat 4.1.1"
and every beat ends completed.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes (format, analyze, all tests incl. `parity_test.dart` and
      `schema_parity_test.dart`, run against the stand-in APPDATA): `pwsh tools/check.ps1`
- [x] No `le: 6` or `le=6` remains for `act_count`: `git grep -n "act_count" -- client/lib fixtures/engine/schemas.json`
      shows only `maxOutlineActs` / `le=3`

#### Manual Verification:
- [ ] None for this phase (engine only).

**Implementation Note**: After this phase's automated verification passes, continue to Phase 2
(autonomous run; no manual pause needed for an engine-only phase).

---

## Phase 2: Outline form, service tests and docs

### Overview
Make the form offer 1 to 3 acts from the engine constant, clamp regenerate to it, and prove the
service and form behaviour, including a saved 4-act outline.

### Changes Required:

#### 1. Outline form
**File**: `client/lib/screens/outline_review_page.dart`
**Changes**:
- `:475`: `_sizeField('Acts', 'outline-acts', _acts, maxOutlineActs, (n) => _acts = n)`.
- `:187`: `_acts = outline.acts.length.clamp(1, maxOutlineActs);` Add a one-line comment that an
  outline saved with more acts (before #410) regenerates with the most allowed.
No other UI change; no new strings.

#### 2. Service tests
**File**: `client/test/outline_service_test.dart`
**Changes**:
- In "parameters the engine refuses send nothing" (`:506-519`), change `{...parameters,
  'act_count': 7}` to `'act_count': 4` (the first refused value; 7 is refused as well).
- Add "three acts are generated (#410)": `offline().generate(campaignId, {...parameters,
  'act_count': 3})` returns a draft with 3 acts and it is stored.

#### 3. Form and saved-outline tests
**File**: `client/test/outline_review_page_test.dart`
**Changes**:
- In the `screen` group, add "the acts offered are 1 to 3 (#410)": open the form, tap
  `outline-acts`, and check the menu holds items 1, 2, 3 and no 4 (e.g. the
  `DropdownButton<int>`'s `items` values are `[1, 2, 3]`).
- Add "picking 3 acts generates 3": pick "3" in `outline-acts`, generate, the stored outline has
  3 acts and "Act 3" shows (follow `:246-263`).
- Add "an outline saved with more than 3 acts still shows, approves and regenerates with 3
  (#410)": save a 4-act outline directly with `state.saveOutline(DeterministicOutlineProvider()
  .build(OutlineRequest.raw({... 'campaign_id': campaignId, 'act_count': 4, 'scenes_per_act': 1,
  'beats_per_scene': 2, 'constraints': <String>[]})))` (check the build's `version`/`campaign_id`
  fit what `saveOutline` expects; mirror the `seed` helper at `:332-345`). Then: `service.load`
  gives 4 acts; open the page; "Act 4" is shown (scroll or use the wide-window book helper if the
  act sits on the right page); approve it (as in "approving starts the outline", `:265-`) and
  `state.approvedOutline(campaignId)` has 4 acts; tap Regenerate and the `outline-acts` dropdown
  value is 3.

#### 4. Docs
**File**: `docs/platform-support.md` (the "Outlines on the device" section, `:318-325`)
**Changes**: After "...and the numbers of acts, scenes per act and beats per scene.", add: "An
outline has 1 to 3 acts (#410); outlines saved earlier with more acts still load and play."

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes: `pwsh tools/check.ps1`
- [x] No literal 6 remains for acts in the page: `git grep -n "clamp(1, 6)\|_acts, 6" client/lib`
      returns nothing

#### Manual Verification:
- [ ] In the app (offline build is fine), the outline form's Acts dropdown lists 1, 2, 3.
- [ ] Generating with 3 acts shows Act 1 to Act 3.
- [ ] A campaign that already had a 4-6 act outline still opens it, shows every act, and can be
      played; Regenerate opens the form with Acts at 3.

**Implementation Note**: After automated verification passes, pause for the human to confirm the
manual checks before the PR is merged.

---

## Testing Strategy

### Unit Tests:
- Engine: `maxOutlineActs == 3`; `act_count` 3 valid, 4 refused (request and parameters).
- Parity: `models.json` case now refuses 4 with "less than or equal to 3"; `schemas.json` `le=3`.
- Engine: a 4-act `OutlineDraft` validates and plays every beat to the end.
- Service: 3 acts generated and stored; 4 refused with `requestInvalid`, nothing sent or stored.
- Widget: dropdown offers 1-3; picking 3 generates 3; a saved 4-act outline shows, approves and
  regenerates with 3.
- Existing relationship tests keep their coverage at 1 act x 5 scenes; 3-act titles checked.

### Integration Tests:
- None planned (integration/smoke runs are out of scope for this ticket).

### Manual Testing Steps:
1. Open a campaign's outline form; the Acts dropdown lists only 1, 2, 3.
2. Generate with 3 acts; Act 1 to Act 3 show.
3. With a campaign holding a 4+ act outline from an earlier build, open its outline: all acts show,
   play continues; Regenerate shows Acts = 3.

## Performance Considerations

None. Fewer acts can only shrink requests; the token estimate is unchanged.

## Migration Notes

No migration. `OutlineDraft` keeps no act maximum, so saved outlines, bundles
(`campaign_bundle.dart:301`) and `fixtures/upgrade/` read as before. The PR description must say
that `fixtures/engine/schemas.json` and `models.json` were edited by hand for a deliberate limit
change (#410), per `fixtures/engine/README.md:48-56`.

## Decisions Made Autonomously

1. **Question**: Edit the frozen fixtures by hand, or record the new limit as a "Where the port
   differs" exception? (research Open Question 1)
   **Choice**: Edit `schemas.json` (two `le=6` → `le=3`) and the `models.json` "outline request
   limits" case by hand; change its input to `act_count: 4` and its message to "... less than or
   equal to 3". No README exception.
   **Rationale**: The README says deliberate behaviour changes edit `expected` by hand in the same
   PR; the backend is gone, so "port differs" no longer describes this. Using 4 makes the frozen
   case test the boundary the ticket names.
   **Revisit if**: Reviewers want frozen fixtures to keep the backend's historical values; then
   keep them and add a "Where the port differs" entry plus a parity-test exception instead.

2. **Question**: How to fix the relationship tests that ask for 5 acts? (Open Question 2)
   **Choice**: `engine_test.dart`: 1 act x 5 scenes (same expectations).
   `relationship_campaign_test.dart`: beats from 1 act x 5 scenes x 2 beats (same ten titles) and
   act titles from a 3-act build (Meeting, Growing trust, Resolution).
   **Rationale**: Scene and beat stages depend only on totals, so coverage of all five stages is
   kept without rewriting expected titles, and act-stage mapping is still tested at the new max.
   **Revisit if**: The arc should show all five stages as act titles; that would need an arc
   change, which belongs to the epic, not #410.

3. **Question**: When regenerating from an older 4-6 act outline, tell the player the act count
   was reduced, or clamp silently? (Open Question 3)
   **Choice**: Clamp silently to 3; add only a code comment.
   **Rationale**: The dropdown shows the value plainly, nothing is lost (the old version is kept),
   and #411 will rework the size prompts; a new message now would likely be replaced.
   **Revisit if**: Players report confusion, or #411's design wants a note on the size cards.

4. **Question**: Change `outlineOutputTokens` now? (Open Question 4)
   **Choice**: No. Only the test input drops from 6 to `maxOutlineActs`; it still expects 32768.
   **Rationale**: The cap is unchanged at 3 acts, and #412 replaces the token budget; changing it
   here overlaps #412.
   **Revisit if**: #412 is dropped or deferred and the cap is found too high for 3 acts.

5. **Question**: Should the form read the limit from a shared engine constant or a second literal?
   (Open Question 5)
   **Choice**: Add `const maxOutlineActs = 3` in `client/lib/engine/src/models.dart` (beside
   `playerInputMaxLength`), used by the schema, the dropdown and the regenerate clamp.
   **Rationale**: One source of truth; follows the existing named-limit consts; the page already
   imports the engine.
   **Revisit if**: Scenes/beats limits should get the same treatment; that is a follow-up, kept out
   of #410's scope.

6. **Question**: How is "outlines already saved with more than 3 acts still load and play"
   proven, given generation can no longer make one?
   **Choice**: Build 4-act outlines in tests from `OutlineRequest.raw` (skips validation) with
   `DeterministicOutlineProvider.build`; test load/round-trip and full play in
   `outline_progress_test.dart`, and load/show/approve/regenerate in
   `outline_review_page_test.dart`.
   **Rationale**: Uses existing builders and the real load/approve paths without new fixtures or
   integration runs.
   **Revisit if**: `OutlineRequest.raw` is made private or `build` starts validating its request;
   then hand-write the 4-act draft JSON.

7. **Question**: Keep the existing `act_count: 7` refusal in `outline_service_test.dart` or switch
   it to 4?
   **Choice**: Switch to 4 and add a 3-acts-allowed service test.
   **Rationale**: The ticket asks for 3 (allowed) and 4 (rejected); 4 is the tighter boundary and
   implies 7.
   **Revisit if**: Never likely; adding 7 back is harmless if wanted.

8. **Question**: Should the refusal message name the act limit?
   **Choice**: No; keep the generic `requestInvalid` text.
   **Rationale**: The form cannot send more than 3, so only programmatic callers hit it; message
   wording is #411's area (card prompts).
   **Revisit if**: Another caller (e.g. import or a future API) can send act counts directly.

9. **Question**: Do the Motz SOPs (`M:\Software Development\Docs\SOP\`) apply?
   **Choice**: Not applied beyond noting them; the plan follows the repo's own conventions.
   **Rationale**: The SOPs cover .NET/WPF desktop apps; the standards index has no Flutter/Dart or
   AzeRPG entry, and this is a Flutter project with its own conventions and `tools/check.ps1`.
   **Revisit if**: A Flutter/AzeRPG SOP is added to the index.

10. **Question**: Phase pause between phases in an autonomous run?
    **Choice**: No pause after Phase 1 (engine-only, no manual checks); manual checks are listed
    for after Phase 2.
    **Rationale**: Phase 1 has nothing a human can check in the UI.
    **Revisit if**: The implementer is run interactively and wants a checkpoint.

## References

- Ticket: GitHub mthous72/AzeRPG #410 (epic #409; related #411, #412)
- Research: `thoughts/shared/research/2026-12-10-410-max-three-acts-research.md`
- Limit: `client/lib/engine/src/models.dart:858`; `OutlineDraft.acts`: `models.dart:914`
- Form: `client/lib/screens/outline_review_page.dart:187,475`
- Service validation: `client/lib/services/outlines/outline_service.dart:131-139`
- Fixture policy: `fixtures/engine/README.md:48-56`
- Play pattern: `client/test/engine/outline_progress_test.dart:6-17,123-141`
