# Issue #509: Dismiss on a failed turn gives the action box back — Implementation Plan

## Overview

After a story turn fails (or is cancelled or timed out), the play screen's error banner offers
**Retry** and **Dismiss**. Today **Dismiss** only hides the message: the turn stays pending, so
`canSend` stays false, the action box stays disabled, and the typed action is gone (the page
cleared the field when the turn started). This plan makes **Dismiss** check whether the turn was
saved after all, and if it was not, drop the pending turn (in memory and in both cache copies),
enable the box, and put the failed action back in it. Retry is unchanged.

## Current State Analysis

- Pending turn = `_turnId` / `_lastInput` on `ConversationController`. Set by `send` /
  `startOpening`, written to the cache at the start of every `_play`, cleared only by `reload()`
  (`conversation_controller.dart:237-244`, cache cleared at `253-260`).
- `canSend` (`conversation_controller.dart:164-167`) is false while a non-opening turn is pending.
- `dismissError()` (`conversation_controller.dart:430-433`) only nulls `_errorMessage`. Its only
  caller is `_TurnErrorBanner` (`conversation_page.dart:1153-1154`).
- The page clears `_input` as soon as `send()` returns true (`conversation_page.dart:496-499`).
  The controller has no reference to `_input`.
- `reload()` already does everything the "was it saved?" check needs: loads turns, replaces the
  shown messages, clears the pending turn if its ID is in the stored turns, rewrites the history
  record's `pendingTurnId`/`pendingInput`, and clears `campaign_pending_<id>` when nothing is
  pending. On a load failure it goes `offline` and keeps the pending turn.
- A cancelled or timed-out turn may still be finishing its save: in direct mode
  `engine.save(...)` is awaited inside the `async*` generator
  (`direct_turn_provider.dart:313-330`). Cancelling an `async*` subscription while the generator
  is suspended in an `await` completes the cancel future only once the generator reaches its next
  `yield` and exits, and `TurnStreamClient.streamTurnEvents` (`turn_stream_client.dart:118-136`)
  is itself `async*` with `await for`, and `Stream.timeout` forwards the source cancel future. So
  awaiting `_subscription?.cancel()` (idempotent: a second call returns the same future, or a
  completed one) waits for an in-flight save to land.

## Desired End State

- Failed / timed-out / cancelled turn (and the restart-recovered "A previous turn was
  interrupted" and "Unable to save recovery information" errors) → **Dismiss**:
  1. banner hides at once;
  2. any in-flight cancelled stream is allowed to finish;
  3. a reload runs; if the turn is in the stored turns it is shown and nothing is put in the box;
  4. otherwise the pending turn is dropped (memory + `campaign_pending_<id>` + history record),
     status is `ready`, the box is enabled and holds the failed action with the cursor at the end,
     unless the box already holds non-whitespace text.
- Pending opening (`_lastInput == ''`) → dropped the same way; nothing is put in the box.
- `offline` status → Dismiss only hides the message (box stays disabled, pending kept).
- Retry unchanged (same turn ID).
- Verify: the new controller and widget tests below, plus `tools/check.ps1`.

### Key Discoveries:
- `reload()` saved check: `conversation_controller.dart:241-244`; both cache copies are cleared
  by `253-260` when `_turnId == null` — reuse rather than duplicate.
- `reload()` catch keeps pending and restores it from history (`271-272`): a failed check is safe.
- `_TurnErrorBanner` is stateless and takes the controller (`conversation_page.dart:1137-1156`);
  it needs an `onDismiss` callback from the page so the page can fill `_input`.
- Test idioms: `conversation_page_test.dart` (`_FailingProvider`, `_RestartProvider`,
  `RecoveryProvider`, `runAsync(50ms)` + `pumpAndSettle`, `TextField.enabled`);
  controller-level helpers `controller(...)` / `settle(...)` in `last_prompt_controller_test.dart:53-71`.

## What We're NOT Doing

- No change to Retry, `send`, `startOpening`, `cancel`, the providers, `LocalTurnStore`, or the
  cache format/keys.
- No new cache API (clearing = saving nulls, as today).
- No change to the offline flow (banner Retry → reload).
- No bound/timeout on waiting for a cancelled stream to finish (the stream's own network timeouts
  bound it).
- No change to the key/connect banners or `_recheckAfterFailure`.
- No GitHub posting, no commit (orchestrator handles it).

## Implementation Approach

Give `reload()` a private "drop what is still pending" mode and build `dismissError()` on it, so
the saved check, message refresh, offline fallback and both cache clears stay in one place.
`dismissError()` returns the action to restore; the page puts it in `_input` only when the field
is blank. One code phase, one docs phase.

## Phase 1: Controller and page

### Overview
Dismiss checks, drops, and returns the action; the page restores it.

### Changes Required:

#### 1. Controller
**File**: `client/lib/services/conversation/conversation_controller.dart`
**Changes**:
- Rename the body of `reload()` to `Future<bool> _reload({bool dropPending = false})`; keep
  `Future<void> reload() => _reload();` (public signature unchanged; it is used as a
  `VoidCallback`-style tear-off in the page, so keep it returning `Future<void>`).
- In `_reload`, right after the existing saved check (line 241-244) and before
  `_status = ...` (245):

```dart
      var dropped = false;
      if (dropPending && _turnId != null) {
        // Dismissed and not saved: give the action box back (#509).
        _turnId = null;
        _lastInput = null;
        dropped = true;
      }
```
  and `return dropped;` at the end of the try; `return false;` at the end of the catch and on the
  `_disposed` early return. The existing code that follows then sets `ready`, no error message,
  writes history with null pending and saves a null pending record — both cache copies cleared.
- Replace `dismissError()`:

```dart
  /// Hides the error. When a turn that failed, timed out or was cancelled is
  /// still pending, checks whether it was saved after all (it is then
  /// shown); if not, drops it so a new action can be sent, and returns its
  /// action for the page to put back in the field (#509). Returns null when
  /// nothing was dropped or the dropped turn was the opening. Offline, only
  /// hides the error.
  Future<String?> dismissError() async {
    _errorMessage = null;
    _notify();
    final turnId = _turnId;
    final action = _lastInput;
    if (turnId == null || busy || _status == TurnStatus.offline) return null;
    // A stopped turn may still be saving: let it finish before checking.
    await _subscription?.cancel();
    if (_disposed || _turnId != turnId || busy) return null;
    final dropped = await _reload(dropPending: true);
    if (!dropped || action == null || action.isEmpty) return null;
    return action;
  }
```
  (`_turnId != turnId` covers the player sending a new action over a pending opening while the
  cancel was awaited.)

#### 2. Page
**File**: `client/lib/screens/conversation_page.dart`
**Changes**:
- Add to the state:

```dart
  /// Dismisses the turn error; a dropped turn's action comes back in the
  /// field, unless the player has started typing something else (#509).
  Future<void> _dismissError() async {
    final action = await _controller.dismissError();
    if (!mounted || action == null || _input.text.trim().isNotEmpty) return;
    _input.value = TextEditingValue(
        text: action,
        selection: TextSelection.collapsed(offset: action.length));
  }
```
- `_TurnErrorBanner`: add `required this.onDismiss` (`VoidCallback`), use it for Dismiss's
  `onPressed`; construct with `_TurnErrorBanner(controller: controller, onDismiss: _dismissError)`
  (line ~703).

#### 3. Tests
**File**: `client/test/conversation_page_test.dart` (widget tests; add a
`group('Dismiss on a failed turn (#509)', ...)`):
- Extend `shows disconnected state and allows dismissal`: after Dismiss, `TextField.enabled` is
  true and the field text is `wait`; then tap Send → a second play with a **different** turn ID
  (use a `_FailingProvider` that records `turnIds`, which `FakeTurnProvider` already does) and
  the first ID is not played again.
- Edit then send: after Dismiss, `enterText` `wait longer`, Send → played input is `wait longer`.
- Saved before the failure: `_RestartProvider`, send `look`, fails, Dismiss → `Recovered after
  restart` shown, field enabled and empty, `turnIds.length == 1`.
- No pending after restart: after Dismiss, `storage.values['campaign_pending_campaign']` decodes
  to null turnId and the history record's `pendingTurnId` is null; re-pump the page on the same
  storage → no `interrupted` banner, field enabled.
- Cancel: a private provider whose `play` returns a new never-ending stream per call (records
  `turnIds`); send, Cancel, Dismiss → field enabled with the action.
- Existing draft kept: a pending opening failure (opening provider failing once, from
  `campaign_opening_page_test.dart` style, or set `_input` while the banner shows via an opening),
  type `my draft`, Dismiss → field still `my draft`. Opening dismissal puts nothing in the box.
- Offline: existing `loads cached history read-only while offline` setup with a pending turn in
  the history record → Dismiss hides the message, field stays disabled.
- Retry unchanged: existing `retry keeps the turn id ...` test stays green untouched.

**File**: `client/test/last_prompt_controller_test.dart` is about #471, so controller-level tests
go in the same new group in `conversation_page_test.dart` using a local copy of the
`controller(...)` / `settle(...)` helpers:
- `dismissError` returns the action and `canSend` becomes true for an unsaved failed turn.
- Returns null and shows the turn when it was saved.
- Cancel race: provider `play` yields `partial`, awaits a `Completer gate`, appends the turn to
  `turns`, then yields again. `send`, settle until streaming, `unawaited(cancel())`, start
  `dismissError()`; assert not complete; complete `gate`; result is null, the saved narration is in
  `messages`, `canSend` true, and `turnIds.length == 1`.
- `loadTurns` throwing during Dismiss → status `offline`, pending kept (`canSend` false), returns
  null.

### Success Criteria:

#### Automated Verification:
- [x] `cd client && flutter test test/conversation_page_test.dart` passes
- [x] `cd client && flutter test test/campaign_opening_page_test.dart test/play_screen_layout_test.dart` passes
- [x] `pwsh tools/check.ps1` passes (format, analyze, full `flutter test` with isolated app data)

#### Manual Verification:
- [ ] Desktop, direct mode with `tools/fake_openrouter.py` key `sk-smoke-hang-1` (or any failing
      key): play `open the door`, it fails, Dismiss → box enabled, holds `open the door`, cursor
      at the end; Send plays one new turn
- [ ] Same after Cancel mid-stream
- [ ] Dismiss, close and reopen the campaign → no "A previous turn was interrupted"
- [ ] Retry on a failure still completes the turn once

**Implementation Note**: After automated verification passes, pause for manual confirmation
before Phase 2 only if the orchestrator requires it; Phase 2 is docs only.

---

## Phase 2: Docs

### Overview
Describe the new Dismiss behaviour where the docs mention Retry/Dismiss.

### Changes Required:
**File**: `docs/platform-support.md` (line ~550, "The play screen" bullet): after "(with
**Retry** and **Dismiss**)" add one sentence, e.g. "**Dismiss** on a failed turn checks whether
it was saved; if not, it drops it and puts the action back in the input row (#509)." Keep the
doc's plain style.
**File**: `docs/operations/release-recovery-smoke.md` section 3: add a step "After one failure,
press **Dismiss** instead: the action is back in the input row and **Send** plays it once."

### Success Criteria:

#### Automated Verification:
- [x] `git diff --stat` shows only the two docs plus Phase 1 files

#### Manual Verification:
- [ ] Wording reads correctly in context

---

## Implementation Notes (deviations found while implementing)

- **A cancelled stream finishes only when its source does.** Cancelling the `async*` turn stream
  while it waits at `await for` on an idle source does not end it. It ends when the next chunk
  arrives or the source ends. In direct mode that is the inference client's idle timeout
  (`NetworkTimeouts.openRouter`, 30 s). So after **Cancel** on a stalled reply, **Dismiss** hides
  the banner at once but can take up to about 30 s to give the box back. As the plan decided,
  there is no extra bound (Decision 3). The Cancel widget test ends the stream explicitly instead
  of using a never-ending one.
- **The cancel future can fail.** When the idle timeout ends a cancelled turn, `cancel()`'s future
  completes with the `TimeoutException`. `dismissError()` now ignores an error from awaiting
  `_subscription?.cancel()`, so the saved check still runs. A controller test covers it. The
  existing `cancel()` (the page passes it as `onPressed`) still lets that error go uncaught, as
  it did before. Left unchanged because the plan rules out changes to `cancel`.

## Testing Strategy

### Unit Tests:
- Controller: drop + return action; saved → shown, null; cancel race waits for the save;
  load failure → offline, pending kept; opening → dropped, null.

### Integration Tests:
- Widget: restore text and cursor, enabled field, new turn ID on send, edit-then-send, saved
  shown, nothing pending after restart (both cache keys), Cancel path, draft not overwritten,
  offline unchanged, Retry unchanged.

### Manual Testing Steps:
1. Fail a turn, Dismiss, check the box, Send.
2. Cancel a turn, Dismiss, check the box.
3. Dismiss, restart, resume the campaign: no pending banner.

## Performance Considerations

Dismiss now runs one `reload()` (local store reads). Negligible.

## Migration Notes

None. Existing pending records behave as before until dismissed.

## Decisions Made Autonomously

1. **Dismiss while offline (research Q1).** Choice: only hide the message; keep the pending turn;
   box stays disabled. Rationale: the saved check cannot run, and dropping without it risks
   losing a saved turn or confusing the history; the issue's agent notes say offline Dismiss
   should not enable sending. Revisit if users get stuck offline with no way to type (the banner's
   reload path is unchanged).
2. **`loadTurns` fails during Dismiss (Q2).** Choice: behave as `reload()` does — go `offline`,
   keep the pending turn, show the offline message. Rationale: never drop a turn that might be
   saved; reuses tested code. Revisit if the offline banner after a Dismiss feels wrong.
3. **Cancel/timeout race with an in-flight save (Q3).** Choice: `dismissError()` awaits
   `_subscription?.cancel()` before the check, which waits for an `async*` provider to finish its
   awaited save. No time bound. Rationale: closes the gap where the check misses a turn saved a
   moment later, without new state. Revisit if Dismiss is seen to hang (then bound the wait and
   keep the pending turn on timeout), or if the controller test shows the cancel future does not
   propagate through `TurnStreamClient`/`timeout` (then track the play's completion explicitly).
4. **Reuse `reload()` vs a lighter check (Q4).** Choice: reuse it via a private
   `_reload(dropPending: true)` returning whether it dropped. Rationale: one place for the saved
   check, message refresh, offline fallback and both cache clears; the brief progress bar is
   acceptable. Revisit if the reload's extra loads (recap/scene/place/status) are slow.
5. **Which errors Dismiss acts on (Q5).** Choice: any non-offline, non-busy state with a pending
   turn — failed, timed out, cancelled, "Unable to save recovery information", and the
   restart-recovered "A previous turn was interrupted". Rationale: all are the same "pending but
   not playing" state; treating them alike is simplest and each goes through the saved check.
   Revisit if a distinct behaviour is wanted for the storage-failure error.
6. **Clearing both cache copies (Q6).** Choice: rely on `reload()`'s existing writes
   (`saveHistory` with null pending, `savePending` nulls) once `_turnId` is null. If either write
   fails, the pending turn may return after a restart — accepted as the safe direction (nothing
   lost). Revisit if storage failures make that common.
7. **How the action reaches the page, and what a draft is (Q7).** Choice: `dismissError()` returns
   `Future<String?>`; the page fills `_input` only when its text is blank after trimming, and puts
   the cursor at the end. Rationale: smallest API; the page already owns the field. Revisit if
   other callers need the value (then add a getter).
8. **Opening.** Choice: a pending opening is dropped the same way and returns null (nothing put
   in the box); `startOpening` is not re-triggered by Dismiss. Rationale: issue says so; the
   player types their first action. Revisit if campaigns are left without an opening and that is
   unwanted.
9. **Where controller tests live.** Choice: a new `#509` group in `conversation_page_test.dart`
   (both widget and controller-level tests) with local copies of the `controller`/`settle`
   helpers, rather than `last_prompt_controller_test.dart` (which is about #471) or a new file.
   Rationale: orchestrator asked for existing test files. Revisit if a dedicated controller test
   file is created later.
10. **Docs.** Choice: one sentence in `docs/platform-support.md` (the only user-facing mention of
    Retry/Dismiss) and one step in `docs/operations/release-recovery-smoke.md`. No help doc exists
    for AzeRPG under `M:\Software Development\Releases\Help\`. Revisit if a user help page is
    added.
11. **Motz SOPs.** The Motz SOPs target .NET/WPF desktop apps; this is a Flutter/Dart client, so
    the plan follows the repo's own conventions (`tools/check.ps1`, existing test idioms). Revisit
    if an SOP for Flutter work is added.
12. **Public `reload()` signature.** Kept as `Future<void> reload()` so page tear-offs and tests are
    unaffected; the bool lives only on the private `_reload`.

## References

- Issue: mthous72/AzeRPG#509
- Research: `thoughts/shared/research/2026-12-12-issue-509-dismiss-restores-action-research.md`
- `client/lib/services/conversation/conversation_controller.dart:164-167, 180-281, 421-433`
- `client/lib/screens/conversation_page.dart:496-499, 686-715, 1137-1156`
- `client/lib/services/turns/direct_turn_provider.dart:313-346`
- `client/test/conversation_page_test.dart:210-384`
