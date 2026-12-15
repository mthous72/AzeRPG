# Plan: #720 campaign fill failures (2026-12-14)

Research: `thoughts/shared/research/2026-12-14-720-campaign-fill-failures-research.md`. Branch from `dev/epic-714`; PR base `dev/epic-714`. All paths under `client/`.

## Goal and scope
Turn every failure of the fill generator and of the Expand, Fill in the rest and Regenerate buttons into one clear message that says what happened, what to do, and that the player's text is kept. Only the gaps from the research are planned. No change to what is requested, to the review/accept flow, or to turn code.

## Phase 1: A typed failure from the generator
- `lib/services/campaigns/campaign_fill_generator.dart`
  - Add `enum CampaignFillFailureKind { noProvider, refused, unreadable }` and `class CampaignFillException implements Exception` with `kind` and `message`. Timeouts and network errors stay `InferenceException` (identified by `isTransient`).
  - Move `storyGenerator` into the try region. `InferenceException` with code `keyMissing`, `unknownProvider`, `setupMissing` or `unsupported`, from resolving the task or from `generate`, becomes `CampaignFillException(noProvider)`: key missing -> "`<Provider> is not set up for this campaign. Add a key under Tools › Providers, or choose another provider in the campaign settings.`"; the other codes -> "`<exception message> Check Tools › Providers.`".
  - Hard refusal (`code == InferenceClient.refusedCode`) -> `CampaignFillException(refused)`, #699 wording adapted: "`<Provider> declined to write this. Try rewording your text, or choose another model.`"
  - Soft refusal: when `readReplyObject(raw)` throws `FormatException` and `looksLikeRefusal` (engine export) is true for the reply, throw `refused` with the same message.
  - Other parse `FormatException`s, and `suggest`'s missing-field case, become `CampaignFillException(unreadable)`: "`The model's reply could not be read. Your text is kept. Try again, or choose another model.`"
  - No JSON repair beyond `readReplyObject`; no object-only follow-up request. A valid object with some usable fields still returns those; an empty map is still reported by the pages as "nothing usable".
  - One automatic retry for `isTransient` failures (as turns do, #530), with a constructor parameter `retryDelay` (default 2 s; tests pass `Duration.zero`). When both fail, throw the second `InferenceException` unchanged.
- New `lib/services/campaigns/campaign_fill_failure.dart`:
  - `String campaignFillFailureMessage(Object error, {required String action})`: `CampaignFillException` -> its message; transient `InferenceException` -> "`$action: <message without trailing period>. Your text is kept. Tap again to retry.`"; other `InferenceException` -> `describeFailure(action, error)`, with " Check the key under Tools › Providers." appended for HTTP 401/403; anything else -> "`$action. Your text is kept. Try again.`"
  - `bool campaignFillFailureRetryable(Object error)`: true for transient errors and `unreadable`.

## Phase 2: Use it in the three places
- `lib/screens/widgets/campaign_expandable_field.dart`: the catch uses `campaignFillFailureMessage(error, action: 'Could not expand ${widget.label}')` in place of the raw-message / generic branch. Controller handling is unchanged (written only on success and only if the field is unchanged). The Expand button stays enabled as the retry.
- `lib/screens/campaign_creation_page.dart`: `_fillFailure` returns `campaignFillFailureMessage(error, action: 'Could not fill in the rest')` (regenerate callers use 'Could not regenerate'). Keep a `VoidCallback? _retry` set in each catch (`_fill`, `_regenerate`, `_regenerateType`) and cleared with `_fillMessage`; under the `ErrorText` at ~L1196 show `TextButton` `Key('campaign-fill-retry')` "Try again" when `campaignFillFailureRetryable`, disabled while `_filling`.
- `lib/screens/campaign_settings_page.dart`: the same, action 'Could not regenerate from cards'; `_retry` for the confirmed-dialog run reuses the stored `_cards` and does not reopen the dialog; `Key('settings-fill-retry')` beside `settings-fill-message` (~L514).
- No catch path assigns to any text controller or clears a review.

## Phase 3: Tests
Generator (`test/campaign_fill_generator_test.dart`, `testRouter` + `MockClient`):
1. Missing key -> `CampaignFillException` `noProvider`, message contains `Tools › Providers`, no request sent (replaces the isA<InferenceException> expectation).
2. Unknown provider and missing setup value -> `noProvider`.
3. Hard refusal (a provider that reports refusals, or `content_filter`) -> `refused`; message contains "reword" and "another model", not "action".
4. Soft refusal prose ("I can't continue with this scene.") -> `refused`; non-JSON prose -> `unreadable`; fenced JSON and JSON with surrounding prose still succeed.
5. 503 then 200 -> succeeds with 2 requests (`retryDelay: Duration.zero`); 503 twice -> transient `InferenceException`, 2 requests; 401 -> 1 request; `TimeoutException` and `ClientException` from the client -> transient, retried once.
6. `suggest` with its field missing from a valid object -> `unreadable`.

Helper (`test/campaign_fill_failure_test.dart`): every branch of `campaignFillFailureMessage` and `campaignFillFailureRetryable`; 401 appends the Providers hint.

Field widget (`test/campaign_expandable_field_test.dart`): for `noProvider`, `refused`, a transient `InferenceException` and a generic error, the text is unchanged, the message shows, Expand is enabled, and a second tap with a succeeding generator expands.

New campaign page (`test/campaign_creation_fill_test.dart`): no key keeps typed title and shows the Providers pointer; refusal; 503 then `campaign-fill-retry` fills the review; timeout keeps the form; bad JSON shows the unreadable message with retry; failed Expand keeps typed text; failed Regenerate keeps existing suggestions; no retry button for a no-key failure.

Settings page (`test/campaign_settings_fill_test.dart`): the same set for Regenerate from cards, including `settings-fill-retry` reusing the chosen cards without reopening the dialog, and fields keeping their text.

## Phase 4: Verify
Run in order from the worktree root (PowerShell):
- `cd client; dart format lib test`
- `cd client; flutter analyze`
- `cd client; flutter test test/campaign_fill_generator_test.dart test/campaign_fill_failure_test.dart test/campaign_expandable_field_test.dart test/campaign_creation_fill_test.dart test/campaign_settings_fill_test.dart`
- `pwsh tools/check.ps1` (full gate: pub get, dart format, flutter analyze, flutter test; takes the shared gate lock). Local only; Actions are disabled. Merge into `dev/epic-714` once it passes.

## Out of scope
No #694-style follow-up request, no JSON syntax repair, no refusal fallback provider for fills (#699's is per turn), no docs or real-model playtest (#721).

## Decisions Made Autonomously
| Question | Choice | Rationale | What to revisit |
|---|---|---|---|
| Where is failure typing done? | A new `CampaignFillException` (noProvider, refused, unreadable) from the generator plus one shared message helper used by the field widget and both pages | One wording in three UIs; leaves `InferenceException` and turn code untouched | If other generators want the same kinds, promote the type to a shared one |
| Soft refusals | Detect with the existing `looksLikeRefusal` only when parsing already failed, regardless of Explicit mode | The check is narrow and runs only on unparseable replies; avoids calling a refusal "bad JSON" | If the #721 playtest shows false positives or misses, widen or drop it |
| Bad JSON recovery | Rely on `readReplyObject` (fence or surrounding prose); otherwise flag as unreadable with retry; no follow-up request | A fill reply is one small object the player can regenerate, and nothing is lost silently, unlike #694 | If a model often returns trailing-comma JSON, add a repair or a one-shot re-ask |
| Timeouts and network errors | One automatic retry of transient errors in the generator, then a message plus a retry button on the pages and the still-enabled Expand button | Matches turn retry (#530); satisfies "offer retry" without a new dialog | The 2 s delay and the single retry; whether Expand needs its own retry button |
| Refusal wording | Reuse #699's "declined to write this ... reword ... or choose another model", with "your text" for "your action" | The issue says reuse #699; "action" is wrong for campaign fields | Final copy at the docs pass (#721) |
| No key / provider pointer | Name "Tools › Providers" for missing key, unknown provider and missing setup; also appended on 401/403 | The issue requires the pointer; the menu path matches main.dart | If the Tools menu is renamed |
| Player text safety | No change to the write paths; prove with regression tests per failure kind | Research shows text is written only on success and only when unchanged | If a new write path (such as auto-apply) is added |
| Retry button placement | `campaign-fill-retry` and `settings-fill-retry` only for retryable errors (transient, unreadable), not for refusal or no key | Retrying a refusal or a missing key cannot succeed without a change by the player | If players want to switch model inline from the message |
