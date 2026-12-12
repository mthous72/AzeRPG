# Issue #500: back off after failed story summaries — Implementation Plan

## Overview

A story summary (#475) that fails or comes back unreadable saves nothing and stays due, so it is asked for again after every following turn. With a model that cannot write one, that is a wasted request per turn (8 in the 38-turn free-model run of #498; 28 in the playtest's fake dry run, which always fails summaries). After a failure, wait before the next attempt: 1, then 2, 4 and 8 turns (at most 8); a success resets the wait. The state is stored with the summary row so it holds across restarts and follows restore. The `story_summary` event records the failure count. Offline play is unchanged.

## Current State Analysis

- `StorySummarizer.update` (`client/lib/services/turns/story_summarizer.dart`) works out the batch with `storySummaryBatch`, sends one request and saves the reply; `failed` and `unreadable` save nothing and leave nothing behind, so the next turn asks again.
- The summary is one row per campaign in `story_summaries` (`EngineStateStore.storySummaryRow`, `client/lib/services/engine_state_store.dart:82-96`), stored as a JSON payload (`{id, campaign_id, summary, through_sequence, through_turn_id}`); `storySummary()` returns null for an empty summary.
- Restore (`local_database_io.dart:552-557`, mirrored in `test/support/memory_database.dart:68-70`) deletes the row when its `through_sequence` is past the restore point.
- The bundle exports the row as stored (`campaign_porter.dart:218`) and the importer requires a non-empty summary and `through_sequence` 1..turns (`campaign_bundle.dart:382-400`).
- `DirectTurnProvider._summarize` (`direct_turn_provider.dart:385-433`) logs one `story_summary` event per request, none for `notDue`.

## Desired End State

- `failures` (consecutive failed attempts) and `last_attempt_sequence` (the latest turn's stored sequence when the last failed attempt was made) are kept in the `story_summaries` payload; no schema bump. A save writes the row without them (reset).
- A due summary is not sent while `latest sequence - last_attempt_sequence < min(2^(failures-1), 8)`; the outcome is then `waiting` (no request, no event).
- The `story_summary` event has `failures`: the consecutive failures after this attempt (0 when saved).
- Restore drops a failures-only row whose last attempt is past the restore point; a summary row is kept or dropped as before, with its backoff.
- The bundle carries the summary only: export leaves out a failures-only row and the backoff fields.
- The fake dry run makes far fewer summary requests (before: 28).

### Key Discoveries:
- The payload is JSON, so new keys need no schema bump and no upgrade step (a row without them has no failures).
- The importer would refuse a failures-only row (empty summary, `through_sequence` 0), so export must leave it out.
- A merge import that takes the file's summary replaces the device row, which resets the backoff: acceptable (a summary arrived).

## What We're NOT Doing

- No schema or bundle format bump (#474 bumps both in parallel).
- No backoff for `stale` (the turns changed; not a model failure) or `notDue`.
- No change to the batch, the prompt, the reasoning setting or the cut-off rule; no event for `waiting`.
- No real-provider run.

## Implementation Approach

Pure schedule in the engine (`storySummaryRetryWait`, `storySummaryWaiting`), storage in `EngineStateStore` (`StorySummaryAttempts`, `storySummaryAttempts`, `recordStorySummaryFailure`), the check and recording in `StorySummarizer.update`, the count in the provider's event.

## Phase 1: Schedule, storage and summarizer

### Changes Required:

#### 1. Engine schedule
**File**: `client/lib/engine/src/story_summary.dart`
**Changes**: `storySummaryMaxRetryWait = 8`; `storySummaryRetryWait(failures)` (0, 1, 2, 4, 8, 8...); `storySummaryWaiting({failures, lastAttemptSequence, latestSequence})`.

#### 2. Storage
**File**: `client/lib/services/engine_state_store.dart`
**Changes**: `StorySummaryAttempts {failures, lastAttemptSequence}`; `storySummaryAttempts(campaignId)` reads them from the row whether or not it has a summary; `recordStorySummaryFailure(campaignId, attempts)` adds them to the stored summary row, or writes a failures-only row (`summary: ''`, `through_sequence: 0`, `through_turn_id: ''`); `bundledStorySummary(row)` gives the row the bundle carries (null for a failures-only row, backoff keys removed).

#### 3. Restore
**Files**: `client/lib/services/local_database_io.dart`, `client/test/support/memory_database.dart`
**Changes**: also delete a row with an empty summary whose `last_attempt_sequence` is past the restore point.

#### 4. Export
**File**: `client/lib/services/portable/campaign_porter.dart`
**Changes**: story summary rows go through `bundledStorySummary`.

#### 5. Summarizer and provider
**Files**: `client/lib/services/turns/story_summarizer.dart`, `client/lib/services/turns/direct_turn_provider.dart`
**Changes**: new outcome `waiting`; the result has `failures`; `failed`/`unreadable` record failures+1 at the latest sequence (best effort); the provider returns early on `waiting` and logs `failures`.

#### 6. Tests
**Files**: `client/test/story_summary_test.dart` (schedule), `client/test/story_summary_turns_test.dart` or a summarizer test (spacing 1, 2, 4, 8, reset on success, survives a new store over the same database, restore drops/keeps, event has `failures`), `client/test/campaign_portability_test.dart` (export leaves backoff out).

### Success Criteria:

#### Automated Verification:
- [x] `flutter test` for the touched tests passes
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] A real free model that cannot summarize shows spaced `story_summary` events in the device log

---

## Phase 2: Playtest and docs

### Changes Required:
- `client/tool/playtest/recall_playtest_test.dart`: the dry-run comment says the request is spaced out after failures.
- Docs: `docs/architecture/llm-orchestration.md` summary paragraph, `docs/platform-support.md`, `docs/operations/observability.md` (`failures`, `waiting`), `docs/architecture/data-model.md` (payload keys, restore rule), `docs/architecture/portable-bundle.md` (backoff not carried).

### Success Criteria:

#### Automated Verification:
- [x] `flutter analyze tool` passes
- [x] Fake dry run (`tools/fake_openrouter.py`, key `sk-smoke-ok-dry`) reports far fewer story summary requests than 28 (result: 5)

#### Manual Verification:
- [ ] A real free-model recall playtest shows fewer wasted summary requests than #498's 8

---

## Testing Strategy

Unit tests for the schedule; summarizer tests over the in-memory database with a failing `complete`; restore and export tests; the fake dry run end to end.

## Decisions Made Autonomously

- **Question:** Schema bump or not? **Choice:** No bump: `failures` and `last_attempt_sequence` go in the existing JSON payload. **Rationale:** the table stores JSON; avoids clashing with #474's bump. **Revisit if:** the state must be queried in SQL beyond restore.
- **Question:** Where does the state of a campaign with failures but no summary go? **Choice:** The same `<campaign>:story-summary` row with `summary: ''`, `through_sequence: 0`, `through_turn_id: ''`. **Rationale:** one row per campaign as documented; readers already ignore an empty summary. **Revisit if:** a reader starts trusting every row in the table.
- **Question:** How does restore treat the state? **Choice:** It follows the row: a summary row is kept or dropped as before, with its backoff; a failures-only row is dropped when its last attempt is past the restore point. **Rationale:** matches "dropped/kept with the summary"; a failures-only row has no summary sequence, so its anchor is its last attempt. **Revisit if:** a kept summary's wait after a long rewind is a problem (it can then wait up to 8 turns plus the rewound ones).
- **Question:** Does the bundle carry the backoff? **Choice:** No: export leaves out a failures-only row and the backoff keys; an import starts with no failures. **Rationale:** the importer refuses an empty summary; no format bump; the receiving device may use another model. **Revisit if:** backoff should follow a campaign between devices.
- **Question:** What counts as a failure? **Choice:** `failed` (including cut-off and timeout) and `unreadable`; not `stale`. **Rationale:** stale is a restore/delete, not the model. **Revisit if:** stale outcomes repeat in practice.
- **Question:** Log a `waiting` attempt? **Choice:** No event: events are one per request. **Rationale:** keeps the event's meaning; the next request's `failures` shows the backoff. **Revisit if:** diagnosing needs to see skipped turns.

## References

- Issue #500; #475 plan `thoughts/shared/plans/2026-12-12-issue-475-story-summary-plan.md`; #499 plan.
