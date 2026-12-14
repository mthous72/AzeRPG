# Issue #593: real-time sleeps in tests - research

Issue: https://github.com/mthous72/AzeRPG/issues/593 (GitHub). Method: grep of `client/test` for `Future.delayed`, `Future<void>.delayed`, `runAsync`, `Timer(`, `_settle`, then each site read in context. Line numbers are current in this worktree (they have drifted from the issue). No code was changed.

## Why the sleeps exist
Widget tests run in fake time. Work on a real `sqflite_common_ffi` database, `ConversationCache` saves and `MockClient` futures finishes outside the fake clock, so tests wrap a short real wait in `tester.runAsync(...)` and hope it was long enough. Too short = flaky; too long = slow.

## Existing good patterns (copy these)
- `story_summary_turns_test.dart` L249-251: `for (i < 1000 && conversation.busy) await Future.delayed(Duration.zero)`, then `expect(status, completed)`. Polls `busy`.
- `stop_aborts_turn_test.dart` L172-178 (`until(bool Function())`): 500 x 2 ms poll, then `expect(done(), isTrue, reason: 'timed out waiting')`.
- `undo_regenerate_test.dart` L103-109 (`_idle(controller)`): 500 x 5 ms poll on `controller.busy`, then expect not busy.
- Already-bounded polls inside `runAsync` (the shared helper can absorb them): `character_import_only_test.dart` L193-199 (until `popped`), `story_export_test.dart` L379-383 (until `saved.isNotEmpty`), `main_menu_test.dart` L78-83 and `key_before_campaign_test.dart` `waitForPage` L65-72 (until no `CircularProgressIndicator`).
- Completers: `campaign_character_editing_test` and `characters_view_test` already hold the turn on `provider.end` (a Completer); only the post-turn reload is slept on.
- `Future.delayed(Duration.zero)` loops (`conversation_page_test` L715/756/784, `last_prompt_controller_test` L68/133, `reasoning_activity_test` L503, `story_summary_turns_test` L250): event-loop yields, no real time, bounded polls. Leave.

## The `_settle` copies
Identical body `pumpAndSettle; runAsync(delayed 50ms); pumpAndSettle` ("Lets the turn and the reload after it finish"):

| Where | Name | Calls |
|---|---|---|
| `campaign_opening_page_test.dart` L72-77 | `settle` (local) | many |
| `play_leave_during_turn_test.dart` L60-65 | `_settle` | 7 |
| `screen_reader_narration_test.dart` L91-96 | `_settle` | 3 |

Same shape, inline or local: `conversation_page_test.dart` `settlePage` L519-524 plus inline copies at L236, L289, L297, L364 (shape differs slightly), `current_scene_test.dart` L362-365, `last_prompt_page_test.dart` `_playTurn` L85-91.
`undo_regenerate_page_test.dart` L78-87 `_settle` is NOT a copy: 3 rounds of (3 x `pump(100ms)` + 50 ms real wait), because the busy bar animates until the turn ends. Same problem, different shape.

## Classification
A = waits for async work (replace). B = spaces timestamps (leave). C = other (leave or fold into helper).

| File:line | Cls | What it waits for | Condition to poll |
|---|---|---|---|
| `outline_review_page_test` L693 | A | Failed "Generate outline" (bad reply) finishing | `find.textContaining('could not be used')` |
| same L706 | A | Retry generates and saves outline | `find.text('The Harbour Gate')` |
| same L810 | A | Generate started; act 2 held on `gate` | `calls == 2` and `Writing act 2 of 2…` shown |
| same L820 | A | After `gate.complete()`, rest of acts + save | `Outline version 1 is ready to review.` shown |
| `places_page_test` L531 `tapReal` | A | "Build from story" request answered and saved | per-caller outcome (see notes) |
| `conversation_page_test` L236 | A | Turn end + reload | page idle, then `The door opens.` |
| same L289, L297 | A | Failed turn; Retry turn | `Disconnected` shown; then `provider.turnIds.length == 2` |
| same L364 | A | Timeout error reaches controller | `Status: timed out` shown |
| same L522, L547 (`settlePage`) | A | Turn + reload | page idle |
| `campaign_opening_page_test` L76 | A | Turn and reload | page idle |
| `current_scene_test` L364 | A | Reload updates the place | `Place: The Mill` shown |
| `last_prompt_page_test` L89 | A | End-of-turn campaign reload | page idle |
| `characters_view_test` L450, L469 | A | Reload after turn saves history via cache | page idle (L450 then `Hit points: 3/10`) |
| `campaign_character_editing_test` L209 | A | Same reload | `edit(_user)` button `onPressed != null` (the assertion that follows) |
| `card_repair_test` L384 | A | Suggest-fixes request answered | failure text `Could not suggest fixes...` shown |
| `play_leave_during_turn_test` L63, `screen_reader_narration_test` L94 | A | `_settle` copies | shared helper |
| `undo_regenerate_page_test` L84 | A | Turn, Undo, reload | page idle per round |
| `key_before_campaign_test` L72 (`tapNewCampaign`, fixed 5 loops) and L83 (`waitForPage`) | A / C | Catalog read after tap; page load | until no `CircularProgressIndicator` (L83 already polls) |
| `main_menu_test` L82, `character_import_only_test` L197, `story_export_test` L382 | C | Already polls a condition with a real step | keep logic, move onto shared helper |
| `campaign_rename_sort_test` L238, L247 | B | Distinct `updatedAt` per rename | n/a |
| `relationship_start_test` L544, `relationship_campaign_test` L300, L309, `pacing_prompt_test` L70, L99 | B | "Later than the beat's start" ordering | n/a |
| `support/fakes.dart` L272 | C | Fake `testConnection` latency (injected `delay`), a simulated delay, not a wait | leave |
| `stop_aborts_turn_test` L181, `undo_regenerate_test` L106 | C | Existing poll step | leave (they are the pattern) |
| `story_summary_turns_test` L257 | other | Waits 300 ms past a 100 ms silence timeout to prove nothing times out | cannot be a condition (see notes) |

## Notes and things that cannot be a pure condition
- Timestamp spacing (B): 7 sites, 5-20 ms. Production stamps with `DateTime.now()`; an injectable clock would be a production change. Leave.
- "Reload after turn" has no dedicated signal. Candidates: `controller.busy` (not reachable from a widget test without the page's controller), the Send button (`find.byTooltip('Send')`, `IconButton.onPressed != null`; `conversation_page.dart` L2086, enabled only when the page is not busy), and the simple-mode `turn-progress` key (L1975, simple mode only, so not universal). Assumption to validate in Phase 1: Send enabled means the turn and its reload are done (other tests rely on `busy` covering the reload).
- Not every test calls `settle` after a turn; some use it just to let a load finish. For those the idle check is trivially true and the helper should return after one `pumpAndSettle` plus the cheap poll. A fixed quiet period must not be re-added.
- `places_page_test` `tapReal` is shared by several tests with different outcomes. Give it an `until` argument, or poll "no progress indicator showing and the request recorded". Confirm per caller in Phase 3.
- `story_summary_turns_test` L257 is a negative test (nothing must happen over a period); the wait is the test. It is on plain `test` (not `testWidgets`) and could use `fakeAsync` with the injected `silenceTimeout`, but the controller crosses real async. Leave and record.
- Polling with a 1-5 ms real step is still a real sleep technically; it is the accepted repo pattern. The failure mode changes from "wrong result" to a clear timeout message, and the run ends as soon as the condition holds.
