# Sticky Facts Implementation Plan

Issue [#473](https://github.com/mthous72/AzeRPG/issues/473), part of epic
[#476](https://github.com/mthous72/AzeRPG/issues/476) (send the model what matters in long
campaigns). Branch `feat/issue-473-sticky-facts`, based on `dev/epic-476-context` (which now
holds #471 and #472, merged as `7c1b1f1`).
Research: `thoughts/shared/research/2026-12-12-issue-473-sticky-facts-research.md`.
Paths are relative to `client/` unless they start with `docs/`, `fixtures/`, `thoughts/` or
`tools/`.

## Overview

#472 lists first the facts that refer to a name in play this turn: a cast NPC or a
player-visible place named in the player's action or the last 2 turns. #473 adds a second tier,
**sticky facts**: facts that referred to a name in play on any of the last 3 turns (the name
was in that turn's #472 window), even with no new mention now.

Tier order per kind: matched this turn, then sticky, then the most recently changed of the
rest. The cap stays `maxFactsInPrompt` (8) per kind on the total. The list is still printed
oldest first. Nothing is saved: the sticky names are recomputed from the stored turns on every
prompt, so a restart or reload gives the same prompt.

Timing (decided by the user, literal windows union): a name said once, in turn N's action,
is matched on N, N+1, N+2 (#472's 2-turn lookback), sticky on N+3, N+4, N+5, and gone on N+6.
A new mention restarts the count.

## Current State Analysis

Re-checked against the merged #472 code; the research doc's claims hold, with these updates:

- `lib/engine/src/names_in_play.dart` exists as planned: `PlayName`, `namePattern`,
  `NamesInPlay` (`none`, `find(text, candidates)`, `characterIds`, `isEmpty`, `mentionedIn`).
  No union method; one `find` over joined text is enough (`'\n'` keeps word boundaries).
- `knownFactsText(facts, names, {NamesInPlay inPlay = NamesInPlay.none})`
  (`lib/engine/src/campaign_facts.dart:395-441`): `matched` = ids of visible facts with
  `_inPlay(fact, inPlay)`; `keep` = last `maxFactsInPrompt` of them, then fill from
  `visible.reversed`; print in `visible` order (`changedAt`, then `id`). `lines(kind)` is still
  computed twice per kind in the `if case` (#472 did not change that). `_inPlay` is at
  `:447-460`. `maxFactsInPrompt = 8` is at `:42-44`; the library doc (`:10-12`) describes the
  #472 order.
- `DeviceTurnEngine.prompt` (`lib/services/turns/device_turn_engine.dart:146-256`) computes
  `final history = _history(campaign, existing);` once (`:165`) and passes
  `inPlay: _namesInPlay(opening ? '' : playerInput, history, cast, places)` (`:215-219`).
- `_namesInPlay` (`:1059-1088`) scans `action` plus
  `history.skip(max(0, history.length - 2))` (input and narration): **the 2 is a literal.**
  Candidates: cast members (name, aliases, character ID) and places with `playerVisible`.
- `_history` (`:1091-1115`): readable turns by `sequence`; the opening's input is
  `openingAction`.
- The #472 integration test `'lists first the facts naming a known place named of late
  (#472)'` (`test/campaign_facts_turns_test.dart:277-353`) ends by asserting the Saltmere fact
  is **gone** three turns after "I walk back to Saltmere" (`:349-352`). Under #473 that turn is
  N+3, so the fact is sticky and the assertion must change (Phase 3).
- Long fixture baseline after #472: `total_tokens` 5530; scene layer 718. World facts listed:
  turns 3, 6, 10, 13 (matched) + 25, 27, 28, 30. Probes in: `gate-password`, `brann-oath`,
  `lighthouse-fire`, `edrin-trust`, `drowned-chapel` (engine); `maren-debt` out.

## Desired End State

- `knownFactsText(..., inPlay:, sticky:)` keeps facts in three tiers within the cap, printed
  oldest first. With `sticky` empty, the text is exactly #472's.
- `DeviceTurnEngine.prompt` computes the sticky names from the last `stickyFactTurns` (3)
  turns' windows, each window rebuilt exactly as #472 scanned it for that turn, against the
  current cast and player-visible places.
- Constants `factWindowTurns = 2` and `stickyFactTurns = 3` sit next to `maxFactsInPrompt`.
- Integration tests show: in on N..N+5, out on N+6; re-mention restarts; same after a
  restart (fresh store and provider); unit tests show tier order and the cap of 8.
- The long-campaign baseline is rewritten; the before/after is recorded in
  `C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\479343424092\scratchpad\issues\pr473-baseline.md`
  and in the PR body.

### Predicted long-campaign effect (the test is the authority)

Next prompt = turn 41; history ends at turn 40. Current window (action + turns 39, 40): Brann,
Cora, Saltmere, The Silver Gate, The Harbour Office, Gull Point. Sticky windows (windows of
turns 38, 39, 40 = inputs 38-40 + turns 36-39 in full) add **The Cinder Road** (turn 36 input
and narration) and **Brann's Forge** (turn 38; no fact names it).

| Kind | #472 (now) | #473 |
|---|---|---|
| Memories | 8, 13, 15, 18, 22, 28 matched + 24, 26 | unchanged |
| Relationships | all 4 | unchanged |
| World facts | 3, 6, 10, 13 matched + 25, 27, 28, 30 | 3, 6, 10, 13 matched + **11, 14** sticky ("The Cinder Road is paved with black ash…", "Bandits watch the Cinder Road after dark.") + 28, 30; 25 (Greywater Abbey library) and 27 (Copper Market) drop out |

No probe's needle is in facts 11, 14, 25 or 27, so the probe table should be unchanged; total
tokens change only by the length difference of the swapped lines. The fixture cannot show the
N+1..N+5 timing (it has one next prompt); that is covered by the integration tests.

### Key Discoveries:
- `campaign_facts.dart:415-426` – the pick to extend with a middle tier.
- `device_turn_engine.dart:215-219, 1059-1088` – the call and the window scan to split into a
  reusable window-text helper.
- `test/campaign_facts_turns_test.dart:94-145` – `direct`, `play`, `message`, `store` (a
  `late` variable, so a test can swap in a fresh `LocalTurnStore` to simulate a restart).
- `fixtures/campaigns/README.md:46` – every epic PR rewrites the baseline and records probes
  and total tokens in its description.

## What We're NOT Doing

- Saving any sticky state (no table, column, setting or cache field).
- Recomputing past prompts' caps ("did it actually make the list then") – matching the past
  window is enough.
- Using the cast or places as they were on the past turn – today's are used.
- Changing `NamesInPlay`/`namePattern` matching rules, or adding a union method.
- Changing `script.json`, its probes or notes, or adding probes.
- Lorebook cards (#474), summaries (#475); ordering the places lists.
- Offline mode (it never builds a prompt), parity fixtures (ADR-009), UI, trace counters.
- A separate restore test (restore deletes later turns; the sticky set follows the stored
  turns by construction, same as the restart case).

## Implementation Approach

Pure engine change first (a `sticky` parameter, defaulting to none, so all current callers
and tests keep their output), then the service computes the sticky names from the history it
already has, then tests, the baseline rewrite with its before/after, and docs.

## Phase 1: Sticky Tier in Fact Selection (engine, pure)

### Overview
`knownFactsText` takes a second `NamesInPlay` and keeps facts in three tiers.

### Changes Required:

#### 1. Constants
**File**: `lib/engine/src/campaign_facts.dart` (next to `maxFactsInPrompt`, `:42-44`)

```dart
/// How many turns before the action a turn's window reads, input and
/// narration, for names in play (#472).
const factWindowTurns = 2;

/// For how many turns a fact that referred to a name in play stays in the
/// prompt with no new mention: a fact matched in the window of any of the
/// last [stickyFactTurns] turns is listed after this turn's matches (#473).
const stickyFactTurns = 3;
```

Update `maxFactsInPrompt`'s doc: "those referring to a name in play first, then those that
did on one of the last [stickyFactTurns] turns, then the latest ones".

#### 2. The pick
**File**: `lib/engine/src/campaign_facts.dart`
**Changes**:
- Signature: `String knownFactsText(List<CampaignFact> facts, Map<String, String> names,
  {NamesInPlay inPlay = NamesInPlay.none, NamesInPlay sticky = NamesInPlay.none})`.
- In `lines(kind)`, replace the `matched`/`keep` code with tiers taken most recent first:

```dart
final keep = <String>{};
for (final tier in [
  [for (final (fact, _) in visible.reversed) if (_inPlay(fact, inPlay)) fact],
  [for (final (fact, _) in visible.reversed) if (_inPlay(fact, sticky)) fact],
  [for (final (fact, _) in visible.reversed) fact],
]) {
  for (final fact in tier) {
    if (keep.length >= maxFactsInPrompt) break;
    keep.add(fact.id);
  }
}
```

  (Taking the matched tier most recent first up to the cap equals #472's "last 8 matched".
  A fact in both tiers is already kept by the first; `Set.add` makes repeats harmless.) Output
  stays `visible` order. Bind `lines(kind)` once per kind instead of twice.
- Doc comment of `knownFactsText` and library doc (`:10-12`): three tiers – facts referring to
  something [inPlay], then to something [sticky] (in play on one of the last
  [stickyFactTurns] turns), then the most recently changed of the rest; each tier most
  recently changed first; up to [maxFactsInPrompt]; printed oldest first.

#### 3. Unit tests
**File**: `test/engine/campaign_facts_test.dart`, group `'the prompt'` (`:339+`), reusing the
#472 tests' helpers (`_ClockEnv`, `establish`, `remember`, `_castNames`, `NamesInPlay.find`):
- **Sticky ranks after matched, before filler**: `maxFactsInPrompt + 3` world facts; fact 0
  names the Silver Gate, fact 1 names the Cinder Road; `inPlay` = Silver Gate,
  `sticky` = Cinder Road → lines are facts 0, 1, then 5..10; facts 2-4 gone.
- **Cap on the total**: 6 matched + 4 sticky (all older than the filler) → the 6 matched and
  the 2 most recent sticky; no filler. And `maxFactsInPrompt + 1` matched plus sticky facts →
  the 8 most recent matched only.
- **A fact in both tiers counts once** (matched): result has 8 lines, no duplicates.
- **Empty sticky is #472**: `sticky: NamesInPlay.none` and a sticky text naming nothing give
  exactly `knownFactsText(facts, names, inPlay: inPlay)`.
- **Sticky by character ID**: a memory owned by Brann gets in through `sticky` naming Brann.
- **Hidden stays out**: a director-only fact naming a sticky name is not listed.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/engine/campaign_facts_test.dart` passes, existing tests unchanged
- [x] `flutter analyze` reports no issues
- [x] `dart format --output=none --set-exit-if-changed .` passes

#### Manual Verification:
- [ ] None for this phase (pure code).

---

## Phase 2: The Turn Engine Computes the Sticky Names

### Overview
Rebuild each of the last 3 turns' #472 windows from `history` and pass the names found as
`sticky`.

### Changes Required:

#### 1. The service
**File**: `lib/services/turns/device_turn_engine.dart`
**Changes**: split `_namesInPlay` (`:1059-1088`) into:

```dart
/// What a turn's prompt reads for names in play (#472): its [action] and
/// the last [factWindowTurns] of the turns [before] it, input and narration.
static String _windowText(String action, List<Turn> before) => [
      action,
      for (final turn in before.skip(max(0, before.length - factWindowTurns)))
        ...[turn.playerInput, turn.narration],
    ].join('\n');

/// The windows of the last [stickyFactTurns] turns of [history], each as
/// that turn's prompt read it (#473).
static String _stickyText(List<Turn> history) => [
      for (var k = max(0, history.length - stickyFactTurns);
          k < history.length;
          k++)
        _windowText(history[k].playerInput, history.sublist(0, k)),
    ].join('\n');

/// The names that can be in play: the other NPCs and the places the player
/// knows. Not the player character or the primary NPC (named nearly every
/// turn), and not hidden places.
static List<PlayName> _playNames(
        List<({CastMember member, Character character})> cast,
        LocationMap? places) => [ ...same candidates as today... ];
```

In `prompt`, before `loadCampaignContext`:

```dart
final playNames = _playNames(cast, places);
...
knownFacts: knownFactsText(
    await _store.engineState.campaignFacts(campaign.id, env: env),
    _names([...]),
    inPlay: NamesInPlay.find(
        _windowText(opening ? '' : playerInput, history), playNames),
    sticky: NamesInPlay.find(_stickyText(history), playNames)),
```

Keep `_namesInPlay`'s doc content on the helpers; remove `_namesInPlay` itself. For the opening
prompt `history` is empty, so `sticky` is `none`.

#### 2. Integration tests
**File**: `test/campaign_facts_turns_test.dart`, group `'the prompt'`.

- **Adjust the #472 test** (`:345-352`): the third `wait` after "I walk back to Saltmere" is
  now N+3, so replace `isNot(contains(tithe))` / `contains(byRecency)` with
  `contains(tithe)` and the comment "…and three turns on it stays, as a sticky fact (#473)".
- Add a setup helper in the group (e.g. `Future<String> saltmereFacts(List<String> later)`)
  that builds a provider whose turn 1 proposes the player-visible place Saltmere and the fact
  "Saltmere pays a tithe to the Duke.", turns 2-3 propose 9 unrelated rumours (so the tithe is
  outside the latest 8), plays `arrive`, `look around`, `rest`, and returns `byRecency`
  (`knownFactsText(stored, names)`), as the #472 test does. Every later reply's narration
  names nothing ("Time passes.").
- **New test `'keeps a fact named of late for 3 more turns, after a restart too (#473)'`**:
  turn 4 (N) "I walk to Saltmere" → tithe in; turns 5, 6 `wait` → in (matched); turn 7 `wait`
  → in (sticky). Then simulate a restart: `store = LocalTurnStore(database, recapLabel:
  'Recap')` and a new `direct(...)` provider with the remaining replies; turns 8, 9 `wait` →
  in; turn 10 (N+6) `wait` → out and `message(1)` contains `byRecency`.
- **New test `'a new mention restarts the count (#473)'`**: turn 4 names Saltmere; turns 5, 6
  `wait`; turn 7 "I look back toward Saltmere" (N'); turns 8..12 `wait` → in on each (turn 10
  would be out without the restart); turn 13 (N'+6) → out.
- Keep replies within `maxFactsPerTurn` (5) proposals each.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/campaign_facts_turns_test.dart` passes
- [x] `flutter test test/location_turns_test.dart test/campaign_cast_test.dart` pass
- [x] `flutter test test/long_campaign_test.dart` fails only on "matches the baseline"
      (expected; fixed in Phase 3); determinism and hidden-item tests pass

#### Manual Verification:
- [ ] None for this phase.

---

## Phase 3: Rewrite the Long-Campaign Baseline and Record the Before/After

### Changes Required:

#### 1. Save the "before"
From the worktree root:
`git show HEAD:fixtures/campaigns/long-campaign/baseline.json` and
`git show HEAD:fixtures/campaigns/long-campaign/next-prompt.txt` into the scratchpad
(`C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\479343424092\scratchpad\issues\`).

#### 2. Rewrite
From `client/` (PowerShell):
`$env:UPDATE_LONG_CAMPAIGN='1'; flutter test test/long_campaign_test.dart; Remove-Item Env:UPDATE_LONG_CAMPAIGN`,
then run `flutter test test/long_campaign_test.dart` without it: it must pass.
`long-campaign.azerpg.json` should not change (stored data is the same); if it does, find out
why before going on.

#### 3. Write `pr473-baseline.md`
**File**: `C:\Users\Matthew Houston\AppData\Local\Temp\claude\s\479343424092\scratchpad\issues\pr473-baseline.md`
- Probe table (every probe: before → after; changed rows first, or "no probe changed").
- `total_tokens` before → after; `scene` layer and message 1 tokens before → after.
- The known-facts block diff (`git diff -- fixtures/campaigns/long-campaign/next-prompt.txt`).
- One paragraph: the Cinder Road facts come in as sticky because turn 36 named the Cinder
  Road (window of turn 38); Brann's Forge (turn 38) is sticky too but no fact names it; the
  timing N..N+5 is covered by the integration tests, since the fixture has one next prompt.
- If the real result differs from the prediction above, explain it there; do not change the
  code or the fixture to fit the prediction.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/long_campaign_test.dart` passes without `UPDATE_LONG_CAMPAIGN`
- [x] `git diff` on `next-prompt.txt` shows only known-facts lines changed
- [x] Generated files keep LF endings (no whole-file churn)
- [x] `pr473-baseline.md` exists with the table, tokens and diff

#### Manual Verification:
- [ ] The PR body includes the contents of `pr473-baseline.md`.

---

## Phase 4: Docs

### Changes Required:

#### 1. `docs/platform-support.md` (`:99-104`)
After "First come those that refer to another NPC or a known place named in the player's
action or the last two turns (…)", add: "then those that referred to one named in the action
or the two turns before it on any of the last three turns, so a name keeps its facts in the
list for about five turns after it was last said; then the most recently changed." Keep
"listed oldest first, each cut to 300 characters" and the stateless note: "Nothing is stored
for this: it is worked out again from the saved turns each time."

#### 2. `docs/architecture/llm-orchestration.md` (`:28`)
Extend the #472 sentence: "…are listed first, then those that were named so on one of the
last three turns, then the most recent (`client/lib/engine/src/names_in_play.dart`,
`stickyFactTurns` in `campaign_facts.dart`)."

#### 3. Code docs
`names_in_play.dart` library doc: mention that the same scan over the last turns' windows
keeps facts in for a few more turns (#473).

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes from the repo root (analyze, format, all tests)

#### Manual Verification:
- [ ] The docs read correctly and match the code.

---

## Testing Strategy

### Unit Tests:
- `test/engine/campaign_facts_test.dart`: tier order, cap on the total, overlap counted once,
  empty sticky = #472 output, sticky by character ID, hidden facts stay out.

### Integration Tests:
- `test/campaign_facts_turns_test.dart`: timing N..N+5 in, N+6 out; restart (fresh store and
  provider) mid-sticky gives the same result; re-mention restarts; #472 test adjusted.
- `test/long_campaign_test.dart`: rewritten baseline; determinism and hidden-item tests.

### Manual Testing Steps:
1. `pwsh tools/check.ps1`.
2. Optional: import the long campaign bundle, play a turn, and check the Last prompt view lists
   the Cinder Road facts.

## Performance Considerations

At most 3 extra windows (inputs of 3 turns plus 4 turns in full, a few KB) scanned once by
the same regexes, then one `mentionedIn` per visible fact. Negligible.

## Migration Notes

None. No stored data changes.

## Decisions Made Autonomously

1. **Question:** Counting with #472's 2-turn lookback: does a once-named fact leave on N+4 or
   N+6? (Research OQ1)
   **Choice:** Literal windows union: a fact matched in the window of any of the last 3 turns
   is sticky, so a name said once stays in through N+5 and is gone on N+6.
   **Rationale:** Decided by the user ("N+5 is fine"); it is also "3 more turns after the last
   turn the name matched".
   **Revisit if:** the prompt carries stale facts too long in play; then lower
   `stickyFactTurns` or scan only inputs.

2. **Question:** Must a sticky fact have actually made the cap on the past turn? (Research OQ2)
   **Choice:** No. Matching a past window is enough.
   **Rationale:** Stateless; knowing the past cap would mean rebuilding each past prompt with
   that turn's facts. The tier ranks below this turn's matches anyway.
   **Revisit if:** sticky facts crowd out filler that was never "put in" in a way that hurts.

3. **Question:** May a fact created after a window's turn become sticky through that window,
   and are past windows scanned against past or current cast/places? (Research OQ3)
   **Choice:** Yes; today's facts, cast and player-visible places are used.
   **Rationale:** Nothing is saved, so past cast/places are not available; a fact about a name
   said two turns ago is relevant regardless of when it was recorded.
   **Revisit if:** renamed or newly added places cause surprising stickiness.

4. **Question:** Order inside the sticky tier, and how much room it gets. (Research OQ4)
   **Choice:** Most recently changed first; it may take all room left after the matched tier.
   **Rationale:** Same recency rule as the other tiers; the issue ranks sticky before filler
   without a quota.
   **Revisit if:** filler (newest facts) disappears too often.

5. **Question:** API shape. (Research OQ5)
   **Choice:** A second optional named parameter `sticky: NamesInPlay` on `knownFactsText`
   (default `none`); one `NamesInPlay.find` over the joined windows; no union method.
   **Rationale:** Callers and tests keep their output; `find` over joined text gives the same
   names as a union of finds.
   **Revisit if:** more tiers arrive (#474); then pass a list of tiers.

6. **Question:** Constant names. (Research OQ6)
   **Choice:** `stickyFactTurns = 3` and `factWindowTurns = 2` (#472's literal lookback), both
   in `campaign_facts.dart` next to `maxFactsInPrompt`.
   **Rationale:** User asked for both named next to the cap; the service already imports the
   engine.
   **Revisit if:** the window constant is wanted in `names_in_play.dart` instead.

7. **Question:** Should the fixture show the timing (new probe or script change)? (Research
   OQ7)
   **Choice:** No fixture change; the PR records the facts-block diff; timing, restart and
   re-mention are covered by integration tests.
   **Rationale:** User said not to change the fixture to show an effect; the fixture has a
   single next prompt.
   **Revisit if:** a later epic PR adds multi-prompt fixtures.

8. **Question:** What is a past turn's window, and is the opening a special case?
   **Choice:** Window of history entry k = `history[k].playerInput` + the last
   `factWindowTurns` entries before k, in full, via the same `_windowText` as the current
   window. No special case for the opening.
   **Rationale:** Same turns `_history` gave that turn's prompt. The opening's stand-in input
   (`openingAction`) is always also inside this turn's window or another sticky window in range
   whenever window 0 is (turns 2-4), so using it instead of #472's `''` never changes the
   result.
   **Revisit if:** `_history` starts filtering differently from what past prompts saw.

9. **Question:** Do hidden places, the player character or the primary NPC trigger stickiness?
   **Choice:** No; the same candidate list as #472 (`_playNames`).
   **Rationale:** User's rule; hidden data must not shape the player-visible layer.
   **Revisit if:** never for hidden places.

10. **Question:** The #472 integration test asserts the Saltmere fact is gone 3 turns on; now
    it is sticky there.
    **Choice:** Change that assertion to "still in (sticky)"; the leave turn (N+6) is asserted
    in the new #473 test.
    **Rationale:** The old expectation contradicts the new feature; avoids duplicating replies.
    **Revisit if:** reviewers prefer the #472 test to stop before that turn.

11. **Question:** How is "same after restart" tested, and is restore tested?
    **Choice:** Mid-sticky, replace `store` with a fresh `LocalTurnStore` over the same
    `MemoryDatabase` and a new provider; no separate restore test.
    **Rationale:** The engine is built per turn and reads only stored turns; restore deletes
    later turns, so it follows by construction.
    **Revisit if:** any cache starts feeding `prompt`.

12. **Question:** Do Motz .NET SOPs apply?
    **Choice:** Not applied; the repo's conventions are followed (pure engine functions,
    ADR-009 no-parity, `tools/check.ps1`), as in #472's plan.
    **Rationale:** The SOPs target .NET/WPF; this is a Flutter/Dart client.
    **Revisit if:** the owner wants SOP rules applied to AzeRPG.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/473 (epic #476; depends on #472)
- Research: `thoughts/shared/research/2026-12-12-issue-473-sticky-facts-research.md`
- Format precedent: `thoughts/shared/plans/2026-12-12-issue-472-keyword-facts-plan.md`
- `client/lib/engine/src/campaign_facts.dart:42-44, 395-460`
- `client/lib/engine/src/names_in_play.dart`
- `client/lib/services/turns/device_turn_engine.dart:146-256, 1059-1115`
- `client/test/campaign_facts_turns_test.dart:94-145, 277-353`
- `client/test/engine/campaign_facts_test.dart:339-636`
- `fixtures/campaigns/README.md`, `client/test/long_campaign_test.dart`
