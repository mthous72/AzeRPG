# Issue #593: replace real-time sleeps in tests — implementation plan

Issue: https://github.com/mthous72/AzeRPG/issues/593 (GitHub issue, not Linear)
Research: `thoughts/shared/research/2026-12-14-issue-593-test-sleeps-research.md`

## Current state
- About 20 tests wait with a fixed `runAsync(Future.delayed(50-300 ms))` and hope async work finished (full list in the research doc).
- Three files copy one `_settle` helper (`campaign_opening_page_test`, `play_leave_during_turn_test`, `screen_reader_narration_test`); five more inline the same shape.
- Good patterns exist: `story_summary_turns_test` L249, `stop_aborts_turn_test` L172 (`until`), `undo_regenerate_test` L103 (`_idle`).
- Short 5-20 ms sleeps in 7 places only space timestamps; they are not waits for async work.
- No production change is made.

## Helper design: `client/test/support/settle.dart`
```dart
/// Waits, in real time, until [done] holds; fails with [reason] on timeout.
/// Pumps a frame between checks, so fake-time work (animations) advances.
Future<void> waitFor(WidgetTester tester, bool Function() done,
    {String reason = 'the condition', Duration timeout = const Duration(seconds: 10)});

/// Lets the turn and the reload after it finish: pumpAndSettle, then waits
/// (real time, polling) until the page is idle, then pumpAndSettle.
Future<void> settle(WidgetTester tester,
    {bool Function()? until, Duration timeout = const Duration(seconds: 10)});
```
- Poll step: each round is `await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)))` followed by `await tester.pump()`. The wait is bounded by the timeout, never fixed.
- Default idle condition for `settle`: no `CircularProgressIndicator` showing, and, when a `Send` button exists, its `onPressed` is non-null. `until` replaces it when the caller has a sharper signal (a finder, `calls == 2`).
- Failure: `fail('Timed out after ${timeout.inSeconds}s waiting for $reason')`, so a hang names what was awaited instead of failing a later assertion. 10 s is generous: the polls end as soon as the condition holds, so it does not slow passing runs.
- A controller-level variant `waitUntil(bool Function() done, {reason, timeout})` for plain `test` (no tester), replacing the copies in `stop_aborts_turn_test` (`until`) and `undo_regenerate_test` (`_idle`) only if the swap is mechanical.
- Finder convenience: `waitForFinder(tester, Finder f, {...})` = `waitFor(tester, () => f.evaluate().isNotEmpty, reason: f.describeMatch(Plurality.one))`.
- A unit test `test/settle_test.dart` covers: returns once the condition turns true after real async work, throws with the reason on timeout (short timeout).

## Per-file replacements

| File and site | Replacement condition |
|---|---|
| `outline_review_page_test` L693 | `waitForFinder` `find.textContaining('could not be used')` |
| same L706 | `waitForFinder` `find.text('The Harbour Gate')` |
| same L810 | `waitFor(() => calls == 2)` then pump |
| same L820 | `waitForFinder` `Outline version 1 is ready to review.` |
| `places_page_test` L531 `tapReal` | add `until` param to `tapReal`/`build`; default idle `settle` condition, sharper finder where a caller already asserts one |
| `conversation_page_test` L236, L289, L297, L364, L522, L547 | `settle(tester)` (idle) or `waitForFinder` for the text asserted next (`Disconnected`, `Status: timed out`); L297 `waitFor(() => provider.turnIds.length == 2)`; `settlePage` deleted in favour of `settle` |
| `campaign_opening_page_test` L72 `settle` | delete local, import shared |
| `play_leave_during_turn_test` L60, `screen_reader_narration_test` L91 | delete `_settle`, import shared (rename calls) |
| `current_scene_test` L364 | `waitForFinder` `Place: The Mill` |
| `last_prompt_page_test` L89 `_playTurn` | `settle(tester)` |
| `characters_view_test` L450, L469 | `settle` (L450 `until` shows `Hit points: 3/10`) |
| `campaign_character_editing_test` L209 | `settle(until: edit(_user) enabled)` |
| `card_repair_test` L384 | `waitForFinder` failure text (replaces the Delayed inside runAsync; tap stays inside `runAsync`) |
| `undo_regenerate_page_test` L78 `_settle` | keep the 3 x `pump(100ms)` animation drain, replace the 50 ms sleep with `settle`'s idle poll per round |
| `key_before_campaign_test` L72/L83, `main_menu_test` L82, `character_import_only_test` L197, `story_export_test` L382 | route through `waitFor` (same conditions, shared loop) |
| Timestamp sleeps (7), `fakes.dart` L272, `Duration.zero` yields, `story_summary_turns_test` L257 | unchanged |

## Phase 1: shared helper
- Add `client/test/support/settle.dart` (`waitFor`, `waitForFinder`, `settle`, `waitUntil`) and `client/test/settle_test.dart`.
- Validate the assumption that Send enabled + no spinner means the reload is done: convert `last_prompt_page_test` first and run it 20 times.
- If the idle default is not enough on a file, use the file's `until`; do not reintroduce a fixed sleep.

## Phase 2: the `_settle` copies
- `campaign_opening_page_test`, `play_leave_during_turn_test`, `screen_reader_narration_test`, `undo_regenerate_page_test`, `last_prompt_page_test`, `current_scene_test`.

## Phase 3: tests with a named outcome
- `outline_review_page_test`, `places_page_test`, `card_repair_test`, `characters_view_test`, `campaign_character_editing_test`.

## Phase 4: conversation_page_test and the existing polls
- `conversation_page_test`; fold `key_before_campaign_test`, `main_menu_test`, `character_import_only_test`, `story_export_test`, `stop_aborts_turn_test`, `undo_regenerate_test` onto the shared loop if mechanical.
- Final grep: `Future.*delayed(const Duration(milliseconds: ...))` in `client/test` leaves only the files in the "unchanged" row and `support/settle.dart`.

## Verification (run in `client/`)
Automated:
- `dart format --set-exit-if-changed lib test`
- `flutter analyze`
- After each phase, each touched file on its own: `flutter test test/<file>_test.dart`.
- Flakiness: run each touched file 5 times in a row (`for i in 1 2 3 4 5; do flutter test test/<file>_test.dart || break; done`), plus once with load: `flutter test --concurrency=8 <touched files>`.
- Full `flutter test`.
- `grep -rnE "delayed\(const Duration\(milliseconds: (50|100|200|300)" test` returns only `story_summary_turns_test` L257 and the helper.

Manual:
- Spot-check that a deliberately broken condition (e.g. temporarily wait for text that never appears) fails fast with the "Timed out ... waiting for ..." message, then revert.
- Compare total `flutter test` time before and after: it should not rise.

## Decisions Made Autonomously
1. **Timestamp-spacing sleeps (7 sites, 5-20 ms).** Left as they are. Why: they are not waits for async work, and an injected clock needs a production change the issue forbids. Revisit if a `Clock` seam is added to production code.
2. **How to tell a turn is done in a widget test.** Default idle = no `CircularProgressIndicator` and Send enabled, with a per-call `until` for a sharper signal. Why: there is no controller handle in widget tests and `turn-progress` exists only in simple mode. Revisit if Phase 1 shows the reload can outlast Send enabling; then add a test-only key.
3. **Poll step and timeout.** 2 ms step, 10 s timeout, failure message names the condition. Why: matches `stop_aborts_turn_test`; polls end as soon as the condition holds. Revisit if a CI machine needs more.
4. **Still a real sleep inside the poll.** Accepted. Why: the issue names this pattern as good; ffi database work needs real time that the fake clock cannot give. Revisit if the database layer gets a fake.
5. **`story_summary_turns_test` L257 (300 ms).** Left. Why: a negative test, the wait is the behaviour under test and it is shorter than the pattern's cost. Revisit if the controller gets an injectable timer.
6. **`undo_regenerate_page_test` `_settle`.** Not merged into the shared body verbatim: it keeps its animation-draining pumps and uses the shared poll for the real-time part. Why: it is not a copy and the busy bar needs frames. Revisit if the shared helper later pumps frames itself.
7. **`fakes.dart` L272 delay, `Duration.zero` loops, `stop_aborts`/`undo_regenerate_test` polls.** Left unless the swap is mechanical. Why: they simulate latency or are already conditions. Revisit during Phase 4.
8. **Helper location and naming.** `client/test/support/settle.dart` with `settle`, because the existing copies are named `settle`/`_settle`, so call sites change by import only. Why: minimal diff. Revisit if a name clash appears with a local `settle` in a file that has other uses.
9. **Flakiness evidence.** 5 consecutive runs per touched file plus one `--concurrency=8` run, not a stress farm. Why: proportionate to a test-only change. Revisit if any file fails intermittently.
