# Issue #694 — Warn when story updates are unavailable

## Summary

A turn that saves narration without a readable story-update object should show a notice in both Simple and Advanced modes. Use the parser result already recorded during the save. Extend the LEN playtest to distinguish model omissions from parser misses and measure how often players receive the notice. [Issue #694](https://github.com/mthous72/AzeRPG/issues/694)

## Implementation

- **Emit the notice after a successful save.** Add `TurnPlayerNotice` to the `TurnEvent` stream, with `missingStoryUpdates` and `outputLimit` kinds. In `DirectTurnProvider`, emit `outputLimit` when `trace.cutOff` is true. Otherwise, emit `missingStoryUpdates` when `trace.replyFormat == TurnReplyFormat.plain`. That includes a malformed late object discarded by the parser. Valid structured replies with `proposals: []` and successfully repaired replies produce no notice. Keep the existing cutoff wording. For missing updates, show “The narration was saved, but the model’s story updates were unavailable.”
- **Display the notice in both modes.** Have `ConversationController` hold one notice for the current turn. Retain it through the successful history reload and clear it when the next turn starts or the current attempt fails or is cancelled. Render it outside the Advanced-only outcomes block in `ConversationPage`. Update exhaustive event consumers and keep the notice out of saved narration and campaign history.
- **Measure omissions and parser misses separately.** In `features_playtest_test.dart`, replace the literal `"proposals"` count with `readTurnReply` results from the full joined story content. Record the format, repair or problem, proposal count, finish reason, reasoning usage, and emitted notice for each accepted story turn. Report failed attempts separately. For replies classified as plain, inspect the full content for a valid object the parser missed, including fences, key order or casing, and placement before or after prose. Keep full captures in an opt-in local output directory and commit only counts and redacted examples.

## Verification and completion

- Use the existing parser, device-engine, and conversation widget tests to cover prose-only replies with and without reasoning events, discarded malformed late JSON, valid empty proposals, a repaired late object that applies a proposal, and cutoff precedence. Verify one notice after a successful save in each display mode, no success notice on failure or cancellation, and no stale notice on the next turn.
- Rerun `AZERPG_PLAYTEST_ONLY=len` on OpenRouter with Haiku 5.5 using the existing light-reasoning setting, then with reasoning explicitly disabled if the route accepts it. Add one comparison run using the app’s default model on OpenRouter. Keep the scenario, temperature, and output budget fixed. If explicit disablement is rejected, record that result and label any run with the reasoning field omitted as **provider default**. Use the harness’s existing spend confirmation.
- Publish counts for valid objects, omissions, malformed objects, parser misses, and notice coverage. Require a notice for every saved turn lacking a readable object, with the cutoff notice counting for cutoff cases. Document what the captures establish about the cause and what remains unresolved. If a parser miss is confirmed, add a replay fixture and file a linked parser issue before closing #694.
- Run formatting checks, `flutter analyze`, the focused tests, and the full `flutter test` suite. Keep paid playtests outside CI. Require green PR checks and the LEN evidence before marking #694 complete.

## Assumptions

This revision takes the notice-first option. It introduces no automatic follow-up request, production reasoning change, or storage migration. The historical 16-of-52 figure is a marker count and should be labeled separately from the new parser-based rates.
