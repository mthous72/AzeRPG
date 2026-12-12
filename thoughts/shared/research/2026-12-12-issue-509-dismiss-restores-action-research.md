---
date: 2026-12-12T14:09:03-05:00
researcher: mhouston-motzengineering
git_commit: 67b2303eb112fdb01591d8975b8a204a968703ad
branch: fix/issue-509-dismiss-restores-action
repository: AzeRPG
topic: "Issue #509: after Dismiss on a failed turn, the action box stays disabled and the action is lost"
tags: [research, codebase, conversation-controller, conversation-page, conversation-cache, pending-turn, retry]
status: complete
last_updated: 2026-12-12
last_updated_by: mhouston-motzengineering
---

# Research: Issue #509 — Dismiss on a failed turn

**Date**: 2026-12-12T14:09:03-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 67b2303eb112fdb01591d8975b8a204a968703ad
**Branch**: fix/issue-509-dismiss-restores-action
**Repository**: AzeRPG

## Research Question

How the play screen's failed-turn flow works today: `ConversationController`
(send / startOpening / retry / cancel / dismissError / reload / `_play`), the
pending-turn cache, how a turn that was saved despite a failure is detected,
the offline status, the page's error banner and action field, and the tests
and fakes that cover these.

## Summary

- A pending turn is the pair `_turnId` / `_lastInput` on the controller. It
  is set by `send` / `startOpening`, written to the cache at the start of
  every `_play`, and cleared only by `reload()` (when the turn shows up in
  `loadTurns`, or when a pending opening meets a campaign that has turns).
  Nothing else clears it — not failure, not cancel, not `dismissError`.
- `canSend` is `!busy && status != offline && (_turnId == null || _pendingOpening)`.
  So after a failed/cancelled non-opening turn the field is disabled until a
  reload resolves the turn. A failed *opening* already leaves sending enabled.
- `dismissError()` (controller line 430) only sets `_errorMessage = null` and
  notifies.
- The page clears the action field in `_send()` as soon as `send()` returns
  true (page line 498), so the typed action exists afterwards only in
  `_lastInput` (and in the cached pending record).
- "Saved vs unsaved after failure" is detected only in `reload()`: it calls
  `_client.loadTurns(campaignId)` and checks `turns.any((t) => t.id == _turnId)`.
  Both modes (direct and offline) store turns in the on-device
  `LocalTurnStore`; a retry with the same ID replays a saved turn instead of
  playing it again (`LocalTurnStore.replay`).
- The pending turn is persisted in **two** places in the cache: the
  `campaign_pending_<id>` key and the `pendingTurnId` / `pendingInput` fields
  of the `campaign_history_<id>` key. Offline reload restores from the
  history copy.

## Detailed Findings

### ConversationController (`client/lib/services/conversation/conversation_controller.dart`)

State (lines 62-86): `_status` (starts `connecting`), `_errorMessage`,
`_lastInput`, `_turnId`, `_turnCount`, `_loadingHistory`, `_cancelRequested`,
`_runVersion`, `_subscription`, `_partial`, `_stateOutcomes`.

Getters:
- `busy` (145-148): loading history, or status `connecting` / `streaming`.
- `_pendingOpening` (152): `_turnId != null && _lastInput == ''`.
- `playingOpening` (156-159).
- `canSend` (164-167): `!busy && _status != TurnStatus.offline && (_turnId == null || _pendingOpening)`.
- `canCancel` (169): `busy && _turnId != null && !_loadingHistory`.
- `canRetry` (172): `_status == offline || _lastInput != null`.
- `errorMessage`, `status`, `messages`, `partial`, etc.

`reload()` (180-281):
1. Sets status `connecting`, clears `_errorMessage`, `_loadingHistory = true`.
2. If `_turnId == null`, reads `_cache.readPending()` and adopts its
   `turnId`/`input` (restart recovery).
3. `turns = await _client.loadTurns(campaignId)`; `_turnCount = turns.length`.
   Then recap, scene, place, status, each in its own try/catch (failures
   tolerated).
4. Replaces `_messages` with `_messagesFrom(turns)` (283-296).
5. Pending opening + `turns.isNotEmpty` → clears `_turnId`/`_lastInput` (237-240).
6. **Saved check**: `if (_turnId != null && turns.any((turn) => turn.id == _turnId))`
   → clears `_turnId`/`_lastInput` (241-244).
7. `_status = _turnId == null ? ready : failed`; if still pending, sets
   `_errorMessage` to "The opening scene was interrupted. Retry, or type your
   first action." or "A previous turn was interrupted. Retry to recover it."
   (245-251).
8. `_cache.saveHistory(ConversationHistory(messages, recap, pending: (turnId: _turnId, input: _lastInput)))`
   (253-257) — history copy of pending is rewritten here.
9. Only when `_turnId == null`: `_cache.savePending((turnId: null, input: null))`
   (258-260) — the pending key is cleared here and nowhere else.
10. `catch` (263-280): `loadTurns` (or something before step 4) threw →
    `_turnCount = null`; reads `_cache.readHistory()`; restores messages and
    recap, and `_turnId ??= cached.pending.turnId; _lastInput ??= cached.pending.input`;
    `_status = TurnStatus.offline`; `_errorMessage = '<reason>. Showing saved history.'`.

`send(input)` (300-307): trims; returns false if empty or `!canSend`; sets
`_turnId = _newTurnId()` (fresh UUID; injectable via constructor
`newTurnId`), `_lastInput = action`, starts `_play(action)`; returns true.
A send while an opening is pending overwrites `_turnId`/`_lastInput`, which
drops the opening.

`startOpening()` (312-323): only when `_turnCount == 0`, no pending turn,
not busy, not offline. Sets `_lastInput = ''`, new `_turnId`, plays `''`.

`retry()` (328-334): replays `_lastInput` with the existing `_turnId`;
no-op if `_lastInput == null`, busy, or offline.

`_play(input)` (336-417):
- status `connecting`, clears error, `_cancelRequested = false`,
  `run = ++_runVersion`, clears `_partial` and `_stateOutcomes`.
- `await _cache.savePending((turnId: _turnId, input: _lastInput))`; if the
  save fails → status `failed`, error "Unable to save recovery information.
  Retry after storage is available." (pending stays set in memory).
- Subscribes to `_client.streamTurnEvents(campaignId, playerInput, turnId, opening: input.isEmpty).timeout(silenceTimeout)`,
  `cancelOnError: true`.
- Events: `TurnUsage` → session cost (counted even for stale runs);
  `TurnPromptSent` → `_lastPrompt`; narration/state outcomes → `_partial`,
  `_stateOutcomes`, status `streaming`.
- `onError`: status `timedOut` (TimeoutException) or `failed`; clears state
  outcomes; message = `TurnStreamException.message` or default, plus
  ` (Request <id>)` from `failure.requestId ?? _client.lastRequestId`.
  `_turnId` / `_lastInput` are left as they are. `_partial` is not cleared
  here (it is cleared on the next `_play` / onDone).
- `onDone`: clears `_partial`, `await reload()`, then if `_turnId == null &&
  status == ready` → status `completed`. So a successful turn is cleared from
  pending through reload's saved check.

`cancel()` (421-428): `_cancelRequested = true`, `_runVersion++` (makes
in-flight callbacks stale), status `cancelled`, error "Turn cancelled. Retry
or reload to check its saved state.", then `await _subscription?.cancel()`.
Pending is kept.

`dismissError()` (430-433): `_errorMessage = null; _notify();` only.

`dispose()` (436-441).

### TurnStatus enum (lines 15-24)
`ready, connecting, streaming, completed, cancelled, timedOut, failed, offline`.
`offline` is set only by `reload()`'s catch (loading from the device failed);
it is the state where the banner's Retry calls `reload` and `canSend` is
false regardless of pending.

### Pending cache (`client/lib/services/conversation/conversation_cache.dart`)

- `PendingTurn` typedef (40): `({String? turnId, String? input})`.
- `ConversationHistory` (43-53): `messages`, `recap`, `pending` (default
  both null).
- `ConversationCache(LocalCacheStore store, String campaignId)` (57-129):
  - Keys: `campaign_history_<id>` (64), `campaign_pending_<id>` (67).
  - `readPending()` (73-85): JSON `{turnId, input}`; null if absent/unreadable.
    A stored `{turnId: null, input: null}` decodes to a record with nulls
    (reload's `if (pending != null)` then assigns nulls — harmless).
  - `savePending(PendingTurn)` (88-89): writes JSON; returns false on error.
    There is no delete method; "clearing" means saving nulls.
  - `readHistory()` / `saveHistory()` (92-119): messages, recap,
    `pendingInput`, `pendingTurnId`.
  - `_write` (121-128): swallows errors, returns bool.

### Where turns are saved, per mode (saved-after-failure scenarios)

Both `ProviderMode.direct` and `ProviderMode.offline` (`client/lib/services/provider_mode.dart:8-13`)
use a `LocalTurnStore` (`TurnStreamClient` constructor,
`client/lib/services/turn_stream_client.dart:39-75`). `TurnStreamClient.loadTurns`
(233-234) delegates to the provider.

- `LocalTurnStore.replay` (`client/lib/services/turns/local_turn_store.dart:56-68`):
  if a stored turn has id == `turnId`, returns its narration as a single
  narration event and marks `trace.replayed`. Used by both providers at the
  top of `stream()`.
- Direct (`client/lib/services/turns/direct_turn_provider.dart:113-346`):
  streams narration, then `await engine.save(...)` (313-330), sets
  `trace.savedTurnId` (332), then yields cut-off notice / state-outcome
  summaries (343-346). A turn can therefore be saved while the controller sees
  a timeout (silence timer) or a cancel: the save is awaited inside the
  `async*` generator, and cancelling the subscription does not abort an
  in-flight `await`. An opening with existing turns returns with nothing
  (133).
- Offline (`client/lib/services/turns/offline_turn_provider.dart:40-105`):
  saves the turn **before** streaming its two narration chunks (comment at
  49-50, save at 72-96), so an interruption after the save leaves it saved.

### ConversationPage (`client/lib/screens/conversation_page.dart`)

- `_input = TextEditingController()` (162); disposed at 352.
- Controller created at 163-167 with `ConversationCache(widget.cache, widget.campaignId)`.
- `_start()` (268-271): `Future.wait([_checkConnection(), _controller.reload()])`
  then `_maybePlayOpening()`.
- `_recheckAfterFailure` listener (339-343): when `errorMessage` goes from
  null to non-null, re-checks the key (`_checkConnection`).
- Reloads after Outline (361), Cast (378), Play style (404), each only when
  `!_controller.busy`.
- `_send()` (496-499): returns if `_connected == false`; else
  `if (_controller.send(_input.text)) _input.clear();`. This is the only place
  the field's text is changed by code.
- Build (601-720): below the story, `_CappedRows` (670-704) shows, in
  advanced mode, state outcomes and `Status: <name>` (`timed out` for
  timedOut); in simple mode `_TurnProgress` while busy; a Cancel
  `TextButton` when `canCancel` (682-685); then **either** the key banners
  (`_ProviderKeyBanner` / `_ConnectBanner`) when `_connected == false`, **or**
  `_TurnErrorBanner` when `errorMessage != null` (686-703). The error banner
  is not shown while the key banner is.
- `_Composer` (705-715): `enabled: controller.canSend && _connected != false`,
  `onSend: _send`.
- `_TurnErrorBanner` (1137-1156): `MaterialBanner` with the error text;
  Retry → `controller.reload` when status offline, else `controller.retry`
  when `canRetry`, else disabled; Dismiss → `controller.dismissError`.
- `_Composer` (1163-1211): `TextField(controller: input, enabled: enabled,
  minLines: 1, maxLines: 4, onSubmitted: (_) => onSend())`, hint "Describe an
  action or dialogue"; Send `IconButton.filled` with tooltip `Send`,
  `onPressed: enabled ? onSend : null`. The field keeps its text while
  disabled. The composer is stateless; the page owns the controller.

Note: the controller has no reference to the page's `TextEditingController`;
the page would need to learn the dismissed action from the controller (no
such API exists today).

### Tests and fakes

`client/test/support/fakes.dart`:
- `MemoryStorage` (51) — in-memory `FlutterSecureStorage`; `values` map
  exposes keys such as `campaign_pending_campaign`,
  `campaign_history_campaign`. Wrapped as `SecureStorageCacheStore(storage)`.
- `FakeTurnProvider` (239-299): `turns`, `recap`, `mode` (default direct),
  `turnIds` (IDs each `stream` was called with), `openings`, `place`,
  `scene`, `status`, `client` (real `TurnStreamClient.withProvider`);
  override `play(playerInput, turnId)` and/or `loadTurns`.
- `RecoveryProvider` (303-328): first turn yields `partial` then throws
  `TurnStreamException('Disconnected', requestId: 'req-1')`; second play
  yields `Recovered`; `loadTurns` returns the last turnId as saved once
  `turnIds.length > 1`; `offline: true` makes `loadTurns` throw.

`client/test/conversation_page_test.dart` (page-level; private fakes):
- `_ControlledProvider` (18-34): narration from a `StreamController<String>`;
  `saved = true` makes `loadTurns` return the last turnId with input
  `open the door`.
- `_FailingProvider` (37-42): every turn throws `TurnStreamException('The turn stream disconnected')`.
- `_RestartProvider` (46-69): sets `persisted = true` (turn saved), yields
  `partial`, then throws — the "saved before the failure" case.
- `_PaidThenFailingProvider` (72-89), `_RecappingProvider` (499-511).
- Relevant tests: `shows disconnected state and allows dismissal` (210-228,
  only checks the banner text disappears); `retry keeps the turn id and
  discards interrupted narration` (229-256); `loads cached history read-only
  while offline` (258-282, field disabled, Retry → reload enables it);
  `allows cancellation while streaming` (283-302); `reports an idle stream
  timeout` (304-323, `addError(TimeoutException)`); `reload resolves a
  pending turn already saved by the server` (324-349, pre-seeds
  `campaign_pending_campaign`); `recovers a persisted interrupted turn after
  widget restart` (351-384, re-pumps the page on the same `MemoryStorage`).
- Common idioms: `tester.enterText(find.byType(TextField), ...)`,
  `tester.tap(find.byTooltip('Send'))`, `tester.runAsync(() => Future.delayed(50ms))`
  then `pumpAndSettle`, `tester.widget<TextField>(find.byType(TextField)).enabled`.

`client/test/campaign_opening_page_test.dart`: `_OpeningProvider(failures:, offline:, turns:)`;
helpers `settle`, `open`, `sendEnabled(tester)` (112-115, reads the Send
IconButton). Tests: failed opening retried with same turn (187-203); after a
failed opening typing an action plays it instead (205-219); opening
interrupted by restart can be retried, pre-seeding via
`ConversationCache(...).savePending((turnId: 't', input: ''))` (230-252);
pending opening clears once the campaign has turns (254-264).

`client/test/play_screen_layout_test.dart:358-385`: simple mode, Cancel then
expects Retry and Dismiss `TextButton`s.

Controller-level tests (construct `ConversationController` directly, no
dedicated controller test file): `last_prompt_controller_test.dart`
(helpers `controller(client, {storage})` at 53-63 and `settle(conversation)`
at 66-71 that loops while `busy`), `story_summary_turns_test.dart:224`,
`page_services_test.dart:53`, `recap_flyout_test.dart:28`,
`network_timeouts_test.dart:50`, `user_messages_test.dart:50`.

## Code References

- `client/lib/services/conversation/conversation_controller.dart:152` — `_pendingOpening`
- `client/lib/services/conversation/conversation_controller.dart:164-167` — `canSend`
- `client/lib/services/conversation/conversation_controller.dart:180-281` — `reload` (saved check 241-244; pending key cleared 258-260; offline restore 271-272)
- `client/lib/services/conversation/conversation_controller.dart:300-334` — `send`, `startOpening`, `retry`
- `client/lib/services/conversation/conversation_controller.dart:336-417` — `_play`
- `client/lib/services/conversation/conversation_controller.dart:421-433` — `cancel`, `dismissError`
- `client/lib/services/conversation/conversation_cache.dart:40-129` — `PendingTurn`, history, keys, read/save
- `client/lib/services/turns/local_turn_store.dart:56-68` — `replay`
- `client/lib/services/turns/direct_turn_provider.dart:125-133, 313-346` — replay check, save then trailing yields
- `client/lib/services/turns/offline_turn_provider.dart:49-105` — save before stream
- `client/lib/screens/conversation_page.dart:162, 496-499` — `_input`, `_send`
- `client/lib/screens/conversation_page.dart:682-715` — Cancel, banners, `_Composer` enabled
- `client/lib/screens/conversation_page.dart:1137-1211` — `_TurnErrorBanner`, `_Composer`
- `client/test/conversation_page_test.dart:210-384` — failure/retry/cancel/offline/restart tests
- `client/test/support/fakes.dart:239-328` — `FakeTurnProvider`, `RecoveryProvider`

## Architecture Documentation

- Retry-with-same-ID is the idempotency mechanism: the controller keeps the
  turn ID until a reload sees it in the stored turns; providers replay a
  stored turn rather than generating it again.
- The cache is a recovery mirror: `savePending` on every play attempt,
  cleared only when reload resolves the turn; the history record carries a
  second copy for offline display.
- `_runVersion` guards against late callbacks from cancelled/stale runs.
- The page holds all text-field state; the controller exposes state and
  booleans (`canSend`, `canRetry`, `canCancel`) the page reads in a
  `ListenableBuilder`.

## Historical Context (from thoughts/)

No prior research covers Dismiss or the pending-turn flow. Comments in code
reference #325 (opening pending turn may be replaced by typing), #475 (story
summary usage), #323 (no opening while key missing).

## Related Research

- `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md` (simple-mode banner/progress layout)
- `thoughts/shared/research/2026-12-11-issue-471-last-prompt-view-research.md`

## Open Questions

1. Dismiss while `status == offline` (loadTurns failed): the saved check
   cannot run. Should Dismiss then only hide the message and keep the
   pending turn (and the box disabled, which `canSend` already enforces),
   or drop it without checking?
2. If the saved check's `loadTurns` itself fails during Dismiss, what
   should happen — keep pending (like now), or go offline as reload does?
3. Cancel race: after `cancel()`, a direct-mode `engine.save` already in
   flight can finish after the Dismiss check runs, so the check may miss a
   turn that is saved a moment later. Is a later reload (which would then
   show it) acceptable, or should Dismiss wait for the cancelled stream?
4. Should Dismiss reuse `reload()` wholesale (it also refreshes recap,
   scene, place, status and the history cache, and briefly sets status
   `connecting` / `loadingHistory`), or do a lighter `loadTurns` check?
5. Should Dismiss of the "Unable to save recovery information" error and of
   the restart-recovered "A previous turn was interrupted" error behave the
   same as a failed/cancelled turn? (Both leave `_turnId` set.)
6. Clearing persisted pending must cover both the `campaign_pending_<id>`
   key and the history record's `pendingTurnId`/`pendingInput`; otherwise an
   offline restart restores it via `reload()`'s catch (271-272).
7. How the action reaches the page: a return value from `dismissError()`, a
   new getter, or an event; and whether "existing draft" means any
   non-empty (or non-whitespace) text in `_input`.
