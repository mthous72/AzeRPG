# Facts Named in Play Go First Implementation Plan

Issue [#472](https://github.com/mthous72/AzeRPG/issues/472), part of epic
[#476](https://github.com/mthous72/AzeRPG/issues/476) (send the model what matters in long
campaigns). Branch `feat/issue-472-keyword-facts`, based on `dev/epic-476-context` (which now
holds #471: the Last prompt view and the long fixture campaign).
Research: `thoughts/shared/research/2026-12-12-issue-472-keyword-facts-research.md`.
Paths are relative to `client/` unless they start with `docs/`, `fixtures/`, `thoughts/` or
`tools/`.

## Overview

When the engine picks the facts for a turn's prompt, it keeps the 8 most recently changed of
each kind (memories, relationships, world facts). In a long campaign, an early fact drops out
even when the player is asking about it right now. #472 makes the pick look at what is in play:

1. Collect the **names in play**: the names and aliases of the campaign's other NPCs (the cast)
   and of the places the player knows, when they appear in the player's action or in the last 2
   turns (input and narration).
2. Facts that refer to one of those (by character ID, or in their text) are picked first.
3. Leftover room goes to the most recently changed facts, as today.
4. The cap stays 8 per kind. The list is still printed oldest first.

Matching is whole-word, ignores case and punctuation, and uses aliases ("Bran" does not match
"Brandon"). Only player-visible facts are listed, as today. With nothing matched, the prompt is
exactly today's.

## Current State Analysis

- `knownFactsText(facts, names)` (`lib/engine/src/campaign_facts.dart:387-419`) is pure. Per
  kind it keeps facts that are `playerVisible` and that `_describe` can word, sorts them by
  `changedAt` then `id`, keeps the last `maxFactsInPrompt` (8, `:36`) and prints them oldest
  first. It knows nothing of turns, the action, the cast or places.
- Its only caller is `DeviceTurnEngine.prompt`
  (`lib/services/turns/device_turn_engine.dart:145-256`; the call is at `:213-215`). Everything
  #472 needs is in scope there: `playerInput`, `opening`, `existing` (turn rows), `cast`
  (`CastMember` with `aliases`, `:162`), `places` (`LocationMap?`, `:163`).
- Facts refer to characters by ID only: a memory's `ownerId`, a relationship's `subjectId` /
  `objectId`. No fact refers to a place by ID, so places match only through text
  (`Memory.content`, `Relationship.label`, `WorldFact.statement`).
- The only whole-word matcher is `castMemberInScene` (`lib/engine/src/campaign_cast.dart:49-74`).
  It treats a name's internal spaces and punctuation literally ("Silver-Gate" does not match
  "Silver Gate") and recompiles its regex on every call.
- `locationKey` (`lib/engine/src/locations.dart:303-307`) drops a leading "the"/"a"/"an" when
  comparing place names.
- `_history` (`device_turn_engine.dart:1059-1082`) sorts the stored rows by `sequence` and
  keeps the readable ones; the opening turn's input is read as `openingAction`
  (`'The story begins.'`, `lib/services/turns/campaign_opening.dart:23`).

### The long fixture campaign today (re-checked after #471 merged)

`fixtures/campaigns/long-campaign/`: `script.json` (40 turns, characters Ari = user, Edrin =
primary NPC, Brann and Cora = cast, **no aliases**; Maren is narration-only), `baseline.json`,
`next-prompt.txt`, `long-campaign.azerpg.json`. Test: `test/long_campaign_test.dart`; loader:
`test/support/long_campaign.dart`. Today's baseline: `total_tokens` 5528; scene layer 716
tokens; probes in the prompt: only `edrin-trust` (message 1, scene) and `drowned-chapel`
(message 0, engine).

The research doc predates #471's merge; it is right about the files and characters. Two
corrections: there are 21 world facts and 12 memories (not counted there), and the "control"
probes are not all controls under this feature (see the prediction below).

## Desired End State

- `knownFactsText(facts, names, inPlay: ...)` puts facts that refer to a name in play first,
  fills with the most recent, caps at 8 per kind and prints oldest first.
- `DeviceTurnEngine.prompt` builds the names in play from the action and the last 2 turns,
  using the cast and the player-visible places. The user character and primary NPC are not
  trigger names.
- With no name in play, or when every matched fact is already among the latest 8, the known
  facts block is byte-for-byte today's.
- The long-campaign baseline is rewritten and the PR body records the before/after.

### Predicted long-campaign effect (simulated from `script.json`; the test is the authority)

Names in play for the next prompt (action + turns 39-40): **Brann, Cora** (cast; turn 39),
**Saltmere, The Harbour Office, The Silver Gate, Gull Point** (places). Not Maren (not a
character or place), not Ari or Edrin (excluded).

| Kind | Today (latest 8) | After |
|---|---|---|
| Memories (12) | turns 15-28 | turns 8 (`brann-oath`), 13, 15, 18, 22 (all Brann/Cora), then 24, 26, 28; Ari's turn-16 and turn-19 memories drop out |
| Relationships (4) | all 4 | all 4 (unchanged) |
| World facts (21) | turns 21-30 | turns 3 (`gate-password`), 6 (`lighthouse-fire`, Gull Point), 10, 13 (Saltmere), then 25, 27, 28, 30; turns 21-24 drop out |

Probe changes expected: `gate-password` out → in (1, scene); `brann-oath` out → in (1, scene);
`lighthouse-fire` out → in (1, scene; Gull Point is named in turn 40's narration);
`maren-debt` stays out (Ari's memory; Maren is not a name in play). All other probes unchanged.
Token totals should move only slightly (lines are swapped, not added); record the real numbers.

### Key Discoveries:
- `campaign_facts.dart:392-419` – the pick to change; tie-break by `id` already makes it
  deterministic.
- `device_turn_engine.dart:213-215` – the one call site; `_history` at `:1059-1082` gives the
  ordered turns already used for the history message.
- `campaign_cast.dart:49-74` – the regex shape to follow (`(?<![\p{L}\p{N}])…(?![\p{L}\p{N}])`,
  `caseSensitive: false, unicode: true`).
- `locations.dart:262` – `Location.playerVisible`; `:240` – `aliases`.
- `fixtures/campaigns/README.md` – "Every PR in epic #476 rewrites the baseline" and records
  probe changes and total tokens in its description; do not change existing turns or probes
  casually.

## What We're NOT Doing

- Sticky facts (#473), lorebook cards (#474), summaries (#475).
- Ordering the known-places or hidden-places lists by names in play (the issue suggests a
  separate PR).
- Reading the user character's or primary NPC's aliases (`_character` keeps dropping them;
  they are not trigger names).
- Changing `castMemberInScene` or what the cast section marks as "in the scene".
- Changing `script.json` (turns, probes or their notes) or adding probes.
- Scanning the "Story so far" recap or turns older than the last 2.
- Parity fixtures (device-only feature, ADR-009; `fixtures/engine/README.md`).
- Any UI change, trace counter or setting.

## Implementation Approach

A new pure engine file holds the matcher and the "names in play" value. `knownFactsText` gets
an optional named parameter that defaults to "nothing in play", so its output and all current
tests stay as they are. The service builds the value from data it already has. Last, the
long-campaign baseline is rewritten and the diff is captured for the PR.

## Phase 1: Names in Play (engine, pure)

### Overview
A whole-word name matcher and a `NamesInPlay` value, with unit tests.

### Changes Required:

#### 1. New file
**File**: `lib/engine/src/names_in_play.dart` (export it from `lib/engine/engine.dart`,
alphabetical with the other `src/` exports)
**Changes**: library doc saying it is device-only (#472, ADR-009, no parity fixtures).

```dart
/// A character or place whose name can put facts first: its [name] and
/// [aliases], and for a character its [characterId].
class PlayName {
  const PlayName(this.name, {this.aliases = const [], this.characterId});
  final String name;
  final List<String> aliases;
  final String? characterId;
}

final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);
const _articles = {'the', 'a', 'an'};

/// A pattern that finds [name] in a text as whole words, in any case, with
/// any run of spaces or punctuation between its words ("Silver-Gate" and
/// "silver  gate" both find "The Silver Gate"). A leading "the", "a" or
/// "an" is left out unless it is the whole name. Null for a name with no
/// letters or digits.
RegExp? namePattern(String name) {
  final words = [for (final m in _word.allMatches(name)) m[0]!];
  if (words.length > 1 && _articles.contains(words.first.toLowerCase())) {
    words.removeAt(0);
  }
  if (words.isEmpty) return null;
  return RegExp(
      '(?<![\\p{L}\\p{N}])'
      '${words.map(RegExp.escape).join('[^\\p{L}\\p{N}]+')}'
      '(?![\\p{L}\\p{N}])',
      caseSensitive: false,
      unicode: true);
}

/// The names a turn's prompt counts as in play (#472).
class NamesInPlay {
  const NamesInPlay._(this.characterIds, this._patterns);

  /// Nothing in play: facts are picked by recency alone.
  static const none = NamesInPlay._({}, []);

  /// Those of [candidates] that [text] names, by name or alias.
  factory NamesInPlay.find(String text, Iterable<PlayName> candidates) { ... }

  /// The characters in play, by ID.
  final Set<String> characterIds;
  final List<RegExp> _patterns; // every name and alias of each candidate found

  bool get isEmpty => characterIds.isEmpty && _patterns.isEmpty;

  /// Whether [text] names something in play.
  bool mentionedIn(String text) => _patterns.any((p) => p.hasMatch(text));
}
```

`find`: return `none` for blank text (`pyStrip(text).isEmpty`). For each candidate, compile
the patterns of its name and aliases (skip nulls); when any matches `text`, add all of them to
`_patterns` (so a fact may use another alias than the turn did) and add its `characterId`, if
any. Keep candidate order (deterministic; order does not change the result anyway).

#### 2. Tests
**File**: `test/engine/names_in_play_test.dart` (new)
- "Bran" in text does not find "Brandon", and "Brandon" does not find "Bran"; "Bran's" finds
  "Bran".
- Case: "BRANN" finds "Brann".
- Aliases: a candidate found by alias "the Ferryman" puts its ID in `characterIds` and
  `mentionedIn` matches its main name too.
- Punctuation/spacing: "Silver-Gate", "silver  gate", "the Silver Gate." find "The Silver
  Gate"; "Brann's forge" finds "Brann's Forge".
- Leading article: "Silver Gate" finds "The Silver Gate"; a place named "The" alone keeps it.
- A name with no letters or digits gives null and finds nothing; blank text gives `none`.
- Unicode: "Ælfric" found in "…Ælfric's…", not in "Ælfrican".

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/engine/names_in_play_test.dart` passes (from `client/`)
- [x] `flutter analyze` reports no issues
- [x] `dart format --output=none --set-exit-if-changed .` passes

#### Manual Verification:
- [ ] None for this phase (pure code).

---

## Phase 2: Fact Selection Puts Named Facts First

### Overview
`knownFactsText` takes the names in play and changes only which 8 facts are kept.

### Changes Required:

#### 1. The pick
**File**: `lib/engine/src/campaign_facts.dart`
**Changes**:
- Signature: `String knownFactsText(List<CampaignFact> facts, Map<String, String> names,
  {NamesInPlay inPlay = NamesInPlay.none})`.
- New private helper:

```dart
/// Whether [fact] refers to something in play: a character in play by ID,
/// or a name in play in its full (uncut) text.
bool _inPlay(CampaignFact fact, NamesInPlay inPlay) {
  if (inPlay.isEmpty) return false;
  return switch (fact.record) {
    final Memory m => inPlay.characterIds.contains(fact.ownerId) ||
        inPlay.mentionedIn(m.content),
    final Relationship r => inPlay.characterIds.contains(r.subjectId) ||
        inPlay.characterIds.contains(r.objectId) ||
        inPlay.mentionedIn(r.label),
    final WorldFact w => inPlay.mentionedIn(w.statement),
    _ => false,
  };
}
```

- In `lines(kind)`, after sorting `visible` (unchanged sort: `changedAt`, then `id`):

```dart
final matched = [for (final item in visible) if (_inPlay(item.$1, inPlay)) item];
final keep = {
  ...matched.skip(max(0, matched.length - maxFactsInPrompt)),
};
for (final item in visible.reversed) {
  if (keep.length >= maxFactsInPrompt) break;
  keep.add(item);
}
final kept = [for (final item in visible) if (keep.contains(item)) item];
```

  (Records compare by value; use the fact's `id` in a `Set<String>` instead if that reads
  more plainly.) Output stays oldest first. Compute `lines(kind)` once per kind rather than
  twice (the `if case` builds it now; bind it first).
- Update the doc comment of `knownFactsText` and the library doc to describe the order: facts
  referring to a name in play (up to 8, the most recently changed of them), then the most
  recently changed of the rest, printed oldest first.

#### 2. Tests
**File**: `test/engine/campaign_facts_test.dart`, group `'the prompt'` (`:337+`); reuse
`_ClockEnv`, `apply`, `remember`, `relate`, `establish`, `ari`, `edrin`, `names`.
- **An old fact named in play gets in**: `maxFactsInPrompt + 3` world facts where fact 0 is
  "The Silver Gate opens at dawn."; with `NamesInPlay.find('I go to the silver gate', [PlayName('The Silver Gate')])`
  the lines are fact 0 then facts 4..10 (oldest first), and fact 3 is gone.
- **Nothing matched equals today**: the same facts with a text naming nothing, and with
  `NamesInPlay.none`, give exactly `knownFactsText(facts, names)`.
- **Matched facts already among the latest give today's text.**
- **By character ID**: a memory owned by a cast character and a relationship whose object is
  that character get in when the character is in play (add a third character, e.g. Brann, to
  the test's `characters`/`names`); a memory merely owned by someone else does not.
- **More than 8 matched**: the 8 most recently changed matched facts are kept; no unmatched
  fact is listed.
- **Hidden facts stay out**: a director-only or private fact whose text names something in play
  is not listed.
- **Whole word**: a fact naming "Brandon" is not moved up by "Bran" in play.
- **Deterministic**: facts with equal `changedAt` keep the `id` order (same input → same text
  twice; shuffle the input list and get the same text).

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/engine/campaign_facts_test.dart` passes, old tests unchanged
- [x] `flutter analyze` and `dart format --output=none --set-exit-if-changed .` pass

#### Manual Verification:
- [ ] None for this phase (pure code).

---

## Phase 3: The Turn Engine Passes the Names in Play

### Overview
`DeviceTurnEngine.prompt` builds `NamesInPlay` and passes it to `knownFactsText`.

### Changes Required:

#### 1. The service
**File**: `lib/services/turns/device_turn_engine.dart`
**Changes**:
- Compute `final history = _history(campaign, existing);` once near the top of `prompt` and
  reuse it in `TurnHistory.fromTurns(...)` (`:236-237`).
- New private helper:

```dart
/// The names in play for a turn's facts (#472): the other NPCs and the
/// places the player knows that [action] or the last 2 of [history] name.
/// The player character and the primary NPC are not counted: they are
/// named nearly every turn. Hidden places are not counted either.
static NamesInPlay _namesInPlay(String action, List<Turn> history,
        List<({CastMember member, Character character})> cast,
        LocationMap? places) =>
    NamesInPlay.find(
      [
        action,
        for (final turn in history.skip(max(0, history.length - 2)))
          ...[turn.playerInput, turn.narration],
      ].join('\n'),
      [
        for (final other in cast)
          PlayName(other.member.name,
              aliases: other.member.aliases,
              characterId: other.member.characterId),
        if (places != null)
          for (final place in places.locations)
            if (place.playerVisible) PlayName(place.name, aliases: place.aliases),
      ],
    );
```

- Call: `knownFacts: knownFactsText(..., _names([...]), inPlay: _namesInPlay(opening ? '' :
  playerInput, history, cast, places))`.
- Check the field names on `Turn` (`playerInput`, `narration`) in `lib/engine/src/models.dart`
  and adjust.

#### 2. Integration test
**File**: `test/campaign_facts_turns_test.dart`, group `'the prompt'`.
Through `DirectTurnProvider` (existing `direct`, `play`, `message` helpers):
- Turn 1 reply proposes a player-visible place "Saltmere" (location proposal + move, as the
  long script does) and the world fact "Saltmere pays a tithe to the Duke." plus a fact naming
  Edrin ("Edrin keeps the harbour keys.").
- Turns 2-3 propose 5 + 4 unrelated world facts (so both early facts fall outside the latest 8),
  and turn 2 also proposes a director-only place "The Drowned Chapel" with a player-visible fact
  "The Drowned Chapel bell rings at night." in turn 2. (If the fact rejects naming a hidden
  place, use a different fact text; the point is the hidden place's name.)
- Turn 4 input "I talk to Edrin about the Drowned Chapel" (no visible place named): the context
  (`message(1)`) has neither early fact, and equals what it would be by recency (check the
  Saltmere and Edrin facts are absent).
- Turn 5 input "I walk back to Saltmere": the context lists the Saltmere fact; the Edrin fact
  stays out (primary NPC is not a trigger).
- Turn 8 (after turns 6-7 that name nothing): turn 5 is now 3 turns back, so the Saltmere fact
  is out again (window is the last 2 turns).
Keep to `maxFactsPerTurn` (5) per reply. If this grows unwieldy, split into two tests sharing
a setup helper.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/campaign_facts_turns_test.dart` passes
- [x] `flutter test test/location_turns_test.dart test/campaign_cast_test.dart` pass (facts
      block still before places, cast unaffected)
- [x] `flutter test test/long_campaign_test.dart` **fails** only on "matches the baseline"
      (expected; fixed in Phase 4); "deterministic" and "hidden items" tests pass

#### Manual Verification:
- [ ] None for this phase.

---

## Phase 4: Rewrite the Long-Campaign Baseline and Capture the Before/After

### Overview
Record the feature's effect in the fixture and prepare the PR's table.

### Changes Required:

#### 1. Save the "before"
From the worktree root, before rewriting:
`git show HEAD:fixtures/campaigns/long-campaign/baseline.json > <scratchpad>/baseline-before.json`
(and the same for `next-prompt.txt`).

#### 2. Rewrite
From `client/` (PowerShell):
`$env:UPDATE_LONG_CAMPAIGN='1'; flutter test test/long_campaign_test.dart; Remove-Item Env:UPDATE_LONG_CAMPAIGN`
then `flutter test test/long_campaign_test.dart` again without the variable: it must pass.
The three generated files change: `baseline.json`, `next-prompt.txt`,
`long-campaign.azerpg.json` (the bundle should not change, since stored data is the same;
if it does, find out why before going on).

#### 3. Capture the diff for the PR body
- `git diff --stat -- fixtures/campaigns/long-campaign/` and
  `git diff -- fixtures/campaigns/long-campaign/baseline.json fixtures/campaigns/long-campaign/next-prompt.txt`.
- Build a table for the PR description, as `fixtures/campaigns/README.md` asks:

  | Probe | Before | After |
  |---|---|---|
  | `gate-password` | out | in (message 1, scene) |
  | ... every probe, with changed rows first ... |

  plus `total_tokens` before → after, the `scene` layer tokens before → after, and a sentence
  each on why `brann-oath` (Brann named in turn 39) and `lighthouse-fire` (Gull Point named in
  turn 40's narration) moved in although their probe notes call them "not named again", and
  why `maren-debt` stays out (Maren is neither a cast member nor a place; #474's lorebook cards
  are the planned way to give her a name).
- Paste the known-facts block before/after (from the two `next-prompt.txt` files) into the PR
  body.
- If the real probe results differ from the prediction in "Desired End State", explain the
  difference in the PR rather than changing the code to fit the prediction.

### Success Criteria:

#### Automated Verification:
- [x] `flutter test test/long_campaign_test.dart` passes without `UPDATE_LONG_CAMPAIGN`
- [x] `git diff` shows only the known-facts lines changed in `next-prompt.txt`
- [x] Generated files keep LF endings (`git diff` shows no whole-file churn)

#### Manual Verification:
- [ ] The before/after table and token numbers are in the PR body.
- [ ] Optional: import `long-campaign.azerpg.json`, play one turn and check the Last prompt
      view lists the Silver Gate password and the Gull Point fact.

---

## Phase 5: Docs

### Changes Required:

#### 1. `docs/platform-support.md` (`:99-102`)
Replace "the latest eight memories, eight relationships and eight world facts" with: up to
eight of each kind; first those that refer to another NPC or a known place named in the
player's action or the last two turns (by name or alias, as whole words, ignoring case and
punctuation; not the player character or the primary NPC), then the most recently changed;
listed oldest first, each cut to 300 characters.

#### 2. `docs/architecture/llm-orchestration.md`
In the paragraph on steps 1, 8 and 9 (campaign facts), add one sentence: facts that refer to
an NPC or known place named in the action or the last two turns are listed first, then the
most recent (`client/lib/engine/src/names_in_play.dart`).

### Success Criteria:

#### Automated Verification:
- [x] `pwsh tools/check.ps1` passes from the repo root (analyze, format, all tests)

#### Manual Verification:
- [ ] The docs read correctly and match the code.

---

## Testing Strategy

### Unit Tests:
- `test/engine/names_in_play_test.dart`: whole-word, case, punctuation, aliases, articles,
  Unicode, blank inputs.
- `test/engine/campaign_facts_test.dart`: old named fact gets in; nothing matched = today;
  ID matches; >8 matched; hidden stays out; deterministic.

### Integration Tests:
- `test/campaign_facts_turns_test.dart`: through `DirectTurnProvider`, places and the last-2
  window, the primary NPC and hidden places not counting.
- `test/long_campaign_test.dart`: rewritten baseline; determinism and hidden-item tests.

### Manual Testing Steps:
1. Run `pwsh tools/check.ps1`.
2. Optional: import the long campaign bundle and play a turn that names the Silver Gate; open
   Last prompt (director mode) and see the Saltglass fact listed.

## Performance Considerations

One regex per name and alias of at most 6 cast members and the campaign's visible places,
compiled once per prompt and run over the action and two turns (a few KB), then over each
player-visible fact's text. Negligible next to the request.

## Migration Notes

None. No stored data changes; older campaigns just get a different pick.

## Decisions Made Autonomously

1. **Question:** Do the player character and the primary NPC count as names in play?
   (Research OQ1)
   **Choice:** No. Only cast NPCs (other NPCs) and player-visible places are trigger names.
   **Rationale:** They are named almost every turn; counting them would mark nearly every
   memory and relationship as matched and the pick would barely change (orchestrator default).
   A fact that names them can still get in through another name or by recency.
   **Revisit if:** play shows important user/NPC facts dropping out; then consider counting
   them only when named by alias, or weighting instead of a hard first tier.

2. **Question:** Should `maren-debt` come through, and should the fixture change to make Maren
   a name? (Research OQ2)
   **Choice:** No fixture change. Maren stays narration-only; `maren-debt` (Ari's memory)
   stays out, and the PR says why.
   **Rationale:** The baseline should honestly show what the feature does; changing the
   fixture would also break comparability with #471's probes, and the README asks not to
   change turns or probes casually. #474's lorebook cards are the planned way to give Maren a
   name.
   **Revisit if:** #474 does not cover non-cast characters; then add Maren as a cast NPC (or a
   new probe) in a separate, explained fixture change.

3. **Question:** Output order: oldest first, or matched first? (Research OQ3)
   **Choice:** The selection changes; the printed order stays oldest first by `changedAt`,
   then `id`.
   **Rationale:** Makes "nothing matched = today's prompt" hold trivially, keeps the text
   stable and the baseline diff small; the model sees one chronological list.
   **Revisit if:** the model is shown to need matched facts flagged or placed last/first.

4. **Question:** What text is matched, and do structured references count? (Research OQ4)
   **Choice:** Character IDs (memory owner, relationship subject and object) against the cast
   in play, plus the full, uncut `Memory.content`, `Relationship.label` and
   `WorldFact.statement` against all names in play. Not the 300-character cut text.
   **Rationale:** The issue says "by reference or in their text"; the full text avoids a name
   being lost just past the cut.
   **Revisit if:** a matched fact's name is only in the cut-off part and that confuses
   readers of the prompt.

5. **Question:** Do hidden places' names count? (Research OQ5)
   **Choice:** No; only places with `playerVisible`.
   **Rationale:** Hidden data must never influence the player-visible scene layer; even the
   choice of which visible fact is listed would hint that a hidden name matters.
   **Revisit if:** never, unless the scene layer becomes director-only.

6. **Question:** What are "the last 2 turns"? (Research OQ6)
   **Choice:** The last 2 entries of `_history(campaign, existing)` (stored rows the engine
   can read, by `sequence`), their input and narration. The opening counts with its stand-in
   input `openingAction` ("The story begins.", which names nothing). For the opening prompt
   itself the action scanned is empty (not `openingAction`).
   **Rationale:** Same turns the history message uses, so behaviour is consistent; no new
   row parsing.
   **Revisit if:** recap or other non-turn rows ever enter `_history`.

7. **Question:** Which aliases, and what does "ignores punctuation" mean? (Research OQ7)
   **Choice:** Cast `CastMember.aliases` and `Location.aliases`; user/NPC aliases are not read
   (they are not triggers). A name is split into letter/digit words; any run of
   non-letter/digit characters may sit between words in the text; boundaries are
   non-letter/digit; case-insensitive; Unicode. A leading "the"/"a"/"an" is dropped unless it
   is the whole name (as `locationKey` does).
   **Rationale:** "Silver-Gate", "silver gate" and "the Silver Gate." all mean the place;
   "Bran" still does not match "Brandon"; matches how place names are already compared.
   **Revisit if:** short or common-word names (a place called "Gate") cause noisy matches.

8. **Question:** Share `castMemberInScene`'s matcher or add a new one? (Research OQ8)
   **Choice:** New `namePattern` in `lib/engine/src/names_in_play.dart`;
   `castMemberInScene` is left unchanged.
   **Rationale:** Switching it would change which cast members count as "in the scene"
   (punctuation/article rules) and the cast section of the baseline, outside #472's scope.
   **Revisit if:** a follow-up wants one matcher; then move `castMemberInScene` onto
   `namePattern` in its own PR with its own baseline diff.

9. **Question:** Merge order with #471. (Research OQ9)
   **Choice:** Resolved: #471 is merged into `dev/epic-476-context` and this branch has it.
   **Rationale:** Verified in `git log` (`edfb253`).
   **Revisit if:** n/a.

10. **Question:** What if more than 8 facts of a kind match?
    **Choice:** Keep the 8 most recently changed matched facts; no unmatched fact gets in.
    **Rationale:** Same recency rule as today, applied inside the matched tier; keeps the cap.
    **Revisit if:** a busy scene crowds out the newest unmatched facts in a harmful way.

11. **Question:** Should the known/hidden places lists also be ordered by names in play?
    **Choice:** No.
    **Rationale:** Optional in the scope; the issue suggests a separate PR; places already
    have their own relevance order from the current place.
    **Revisit if:** a follow-up issue asks for it.

12. **Question:** How does `knownFactsText` get the names without breaking callers and tests?
    **Choice:** An optional named parameter `inPlay` defaulting to `NamesInPlay.none`.
    **Rationale:** Today's tests and the backend comparison test stay valid unchanged.
    **Revisit if:** another caller appears that should always pass names.

13. **Question:** Should `script.json` probe notes be corrected, since `brann-oath` and
    `lighthouse-fire` ("not named again") now come in?
    **Choice:** No change to `script.json`; the PR explains: Brann is named in turn 39's input
    and Gull Point in turn 40's narration.
    **Rationale:** The README asks that probes not be changed casually; the notes describe the
    oath and the lighthouse fire, which indeed are not named again.
    **Revisit if:** reviewers find the notes misleading; then reword the notes only (they do
    not affect the replay).

14. **Question:** Add new probes (e.g. Cora's turn-13 memory)?
    **Choice:** No.
    **Rationale:** The existing probes already show the effect (three move in, one stays out);
    a new probe would have no "before" in the committed baseline.
    **Revisit if:** a later epic PR needs a cast-memory probe.

15. **Question:** Where does the integration test go?
    **Choice:** `test/campaign_facts_turns_test.dart` (`'the prompt'` group), with places
    proposed by the scripted replies; the long campaign covers cast triggers end to end.
    **Rationale:** That file already drives facts through `DirectTurnProvider`.
    **Revisit if:** proposing places there needs too much setup; then move it to
    `test/location_turns_test.dart`.

16. **Question:** Do Motz .NET SOPs apply?
    **Choice:** Not applied to this plan; the repo's own conventions are followed (pure engine
    functions, `py_text` helpers, ADR-009 no-parity rule, `tools/check.ps1`).
    **Rationale:** The SOPs target .NET/WPF desktop apps; this is a Flutter/Dart client.
    **Revisit if:** the owner wants specific SOP rules applied to AzeRPG.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/472 (epic #476; sticky facts are #473)
- Research: `thoughts/shared/research/2026-12-12-issue-472-keyword-facts-research.md`
- Format precedent: `thoughts/shared/plans/2026-12-11-issue-471-last-prompt-view-plan.md`
- `client/lib/engine/src/campaign_facts.dart:387-419`
- `client/lib/services/turns/device_turn_engine.dart:145-256, 1059-1082`
- `client/lib/engine/src/campaign_cast.dart:49-74`
- `client/lib/engine/src/locations.dart:240, 262, 303-307`
- `fixtures/campaigns/README.md`, `client/test/long_campaign_test.dart`
