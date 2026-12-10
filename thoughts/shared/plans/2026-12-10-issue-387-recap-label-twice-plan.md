---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#387
branch: fix/issue-387-recap-label-twice
base_commit: 3fa3e09
research: thoughts/shared/research/2026-12-10-issue-387-recap-label-twice-research.md
status: ready
---

# The play screen shows its recap label once (#387) Implementation Plan

## Overview

The play screen shows `Recap: Recap: 2 turns recorded. …` in direct mode and
`Recap: Offline recap: …` in offline mode. The stored recap text already starts with its label
(`LocalRecap.build`'s `'$label: N turn(s) recorded.'`), and the screen adds a second `Recap: `.
This plan removes the screen's prefix, so the screen shows the stored text as it is, and pins
the result with a widget test for both modes.

Paths are relative to the repository root. The working root is the worktree
`C:\Users\Matthew Houston\source\repos\AzeRPG.worktrees\fix-issue-387-recap-label-twice`.
Never change the main checkout `C:\Users\Matthew Houston\source\repos\AzeRPG`.

The implementer does not commit, stage, push, open a pull request, or post to GitHub.

## Current State Analysis

- The recap text is built in one place, `LocalRecap.build`
  (`client/lib/services/local_recap.dart:23-65`). Its first sentence is
  `'$label: $count turn(s) recorded.'` (line 31). `TurnStreamClient` passes the label `'Recap'`
  for direct mode and `'Offline recap'` for offline mode
  (`client/lib/services/turn_stream_client.dart:48`, `:61`). The no-turns text
  `LocalRecap.empty` is `'No turns have been played yet.'` (line 10), with no label, and is not
  stored.
- The text is stored, label included, in the `recaps` table, on every turn row (`recap` field),
  in the conversation cache (`campaign_history_<id>` JSON `recap`), and in exported bundles,
  including the committed upgrade fixtures in `fixtures/upgrade/bundles/`.
- The text is displayed in one widget only:
  `Text('Recap: ${controller.recap}')` at `client/lib/screens/conversation_page.dart:342-345`.
  The resume screen opens the same `ConversationPage`
  (`client/lib/screens/resume_campaign_page.dart:342`).
- The stored text and its label are never sent to the model. The prompt's `[Story so far]` comes
  from `ContinuityGenerator` over turn narrations (`client/lib/engine/src/turn_history.dart:58-75`).
- Only two `TurnProvider` implementations exist in `client/lib`, `DirectTurnProvider` and
  `OfflineTurnProvider`. Both return the store's recap, or `LocalRecap.empty` without a store
  (`direct_turn_provider.dart:241-242`, `offline_turn_provider.dart:118-119`). So every recap the
  screen can show in the app is either labelled `LocalRecap.build` text or `LocalRecap.empty`.
- Tests that pin the doubled-prefix display use a fake provider or cache that returns unlabelled
  text and expect the screen's `Recap: ` in front of it:
  - `client/test/conversation_page_test.dart:56` (`'Recovered recap'`), `:199` (cache JSON
    `"recap":"Saved recap"`), `:272` (`recap: 'Saved recap'`); expectations at `:209`, `:278`,
    `:313`.
  - `client/test/current_scene_test.dart:30`, `:268`, `:367` (`recap: 'So far.'`); expectations at
    `:271`, `:292`, `:345` (`'Recap: So far.'`).
  - `client/test/resume_campaign_page_test.dart:27` (cache JSON `"recap":"Earlier"`); expectation
    at `:42` (`'Recap: Earlier'`).

## Desired End State

- In direct mode the play screen's recap line reads `Recap: N turn(s) recorded. …`; in offline
  mode it reads `Offline recap: N turn(s) recorded. …`. Neither contains `Recap: Recap:` or
  `Recap: Offline recap:`.
- A campaign with no turns shows `No turns have been played yet.`
- Recaps already stored in databases, conversation caches and bundles show correctly with no
  migration, because they already carry exactly one label.
- The recap `Text` has `Key('recap')`, like its neighbours `current-place` and `current-scene`.
- `pwsh tools/check.ps1` passes. A new widget test fails on the old screen code and passes on
  the new.

### Key Discoveries:
- The doubled label is purely a display issue: storage, bundles and prompts each hold the label
  once (`local_recap.dart:31`, `conversation_page.dart:345`).
- Dropping the screen prefix needs no data change; dropping the stored label would leave old
  labelled text in four stored places and committed fixtures (research "Exported / imported
  campaign bundles").
- `FakeTurnProvider` (`client/test/support/fakes.dart:195-214`) takes `recap` and `mode`, and
  gives pages a real `TurnStreamClient` through `client`. A widget test can feed it the real
  `LocalRecap.build` output for each label without a database.
- `current_scene_test.dart:243-244` shows the repository's pattern for reading a keyed status
  line: `tester.widget<Text>(find.byKey(const Key('current-scene'))).data!`.

## What We're NOT Doing

- Not changing `LocalRecap.build`, `LocalRecap.empty`, the `recapLabel` parameter of
  `LocalTurnStore`, or the labels `'Recap'` / `'Offline recap'` in `TurnStreamClient`.
- No database migration, no rewrite of stored `recaps` rows, turn rows or conversation caches,
  and no change to bundle export/import or the files in `fixtures/upgrade/bundles/`.
- Not stripping labels from text when it is read.
- Not rebuilding a stored recap when the mode changes (a campaign last played offline keeps
  `Offline recap: …` in direct mode until its next turn, as today).
- Not changing the model prompt, the journal, the resume screen's code, or any docs (no doc
  quotes the recap line).
- Not committing, staging, pushing, opening a pull request, or posting to GitHub.

## Implementation Approach

The stored text owns the label, so the screen stops adding one. One line in
`conversation_page.dart` changes (plus a `Key`). Tests whose fakes return unlabelled recap text
are given realistic labelled text, so their expectations stay as they are. A new widget test
shows the real direct and offline recap text on the screen and checks the label appears once.
One phase is enough; it ends with the quality gate.

---

## Phase 1: Show the stored recap text without a second label

### Overview
The play screen shows the recap text as stored, and tests pin one label in both modes.

### Changes Required:

#### 1. The recap line
**File**: `client/lib/screens/conversation_page.dart` (lines 342-345)
**Changes**: drop the `'Recap: '` prefix and add a key. The condition and padding stay.

```dart
              if (controller.recap.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.all(12),
                    // The recap starts with its own label, such as "Offline
                    // recap" (#387).
                    child: Text(controller.recap, key: const Key('recap'))),
```

#### 2. Fakes return labelled recap text, as the app's providers do
Expectations stay unchanged; only the fake inputs change.

**File**: `client/test/conversation_page_test.dart`
- Line 56: `persisted ? 'Recovered recap' : ''` → `persisted ? 'Recap: Recovered recap' : ''`
- Line 199: cache JSON `"recap":"Saved recap"` → `"recap":"Recap: Saved recap"`
- Line 272: `recap: 'Saved recap'` → `recap: 'Recap: Saved recap'`
- Lines 209, 278, 313 stay (`'Recap: Saved recap'`, `'Recap: Recovered recap'`).

**File**: `client/test/current_scene_test.dart`
- Lines 30, 268 and 367: `recap: 'So far.'` → `recap: 'Recap: So far.'`
- Line 247 (`FakeTurnProvider(recap: 'So far.')`, no recap expectation): change it too, for
  consistency.
- Lines 271, 292, 345 stay (`'Recap: So far.'`).

**File**: `client/test/resume_campaign_page_test.dart`
- Line 27: cache JSON `"recap":"Earlier"` → `"recap":"Recap: Earlier"`
- Line 42 stays (`'Recap: Earlier'`).

If any other test fails because it expects `'Recap: '` before unlabelled fake text, fix it the
same way (label the fake text) and list it in the report.

#### 3. Regression test
**File**: `client/test/conversation_page_test.dart`
**Changes**: add an import of `package:azerpg_client/services/local_recap.dart` and, inside
`main()` next to the existing recap tests, a group that shows the real recap text for each mode
and for an empty campaign. Adapt the page setup to the file's existing helper (the
`ConversationPage(campaignId:, cache: SecureStorageCacheStore(MemoryStorage()), streamClient:)`
shape used in `current_scene_test.dart:228-237`). Run `dart format`.

```dart
  group('the recap line shows its label once (#387)', () {
    final turns = [
      {
        'sequence': 1,
        'player_input': 'look around',
        'narration': 'A quiet road.',
      },
      {
        'sequence': 2,
        'player_input': 'walk north',
        'narration': 'The gate looms.',
      },
    ];

    for (final (mode, label) in [
      (ProviderMode.direct, 'Recap'),
      (ProviderMode.offline, 'Offline recap'),
    ]) {
      testWidgets('in ${mode.name} mode', (tester) async {
        final recap = LocalRecap.build(turns, label: label);
        final provider = FakeTurnProvider(recap: recap, mode: mode);

        await tester.pumpWidget(MaterialApp(
          home: ConversationPage(
            campaignId: 'campaign',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
          ),
        ));
        await tester.pumpAndSettle();

        final shown =
            tester.widget<Text>(find.byKey(const Key('recap'))).data!;
        expect(shown, recap);
        expect(shown, startsWith('$label: 2 turns recorded.'));
        expect(RegExp('[Rr]ecap:').allMatches(shown), hasLength(1));
      });
    }

    testWidgets('with no turns played', (tester) async {
      final provider = FakeTurnProvider(recap: LocalRecap.empty);
      // pump as above
      expect(tester.widget<Text>(find.byKey(const Key('recap'))).data,
          'No turns have been played yet.');
    });
  });
```

If the file's imports do not
already include `SecureStorageCacheStore`/`MemoryStorage`, use whatever the file's own page
tests use to build `ConversationPage` (the cache tests at lines 195-210 build one).

### Success Criteria:

#### Automated Verification:
- [x] The new tests pass: `cd client; flutter test test/conversation_page_test.dart`
- [x] The new direct- and offline-mode tests fail when line 345 is put back to
      `Text('Recap: ${controller.recap}', key: const Key('recap'))` (try it, then restore)
- [x] `cd client; flutter test test/current_scene_test.dart test/resume_campaign_page_test.dart test/recap_storage_test.dart`
      passes
- [x] `git grep -n "'Recap: \${" -- client/lib` prints nothing
- [x] Full quality gate passes from the worktree root: `pwsh tools/check.ps1`
      (flutter pub get, dart format, flutter analyze, flutter test in `client/`)
- [x] `git status --porcelain --untracked-files=all` lists only
      `client/lib/screens/conversation_page.dart`, `client/test/conversation_page_test.dart`,
      `client/test/current_scene_test.dart`, `client/test/resume_campaign_page_test.dart`, and
      the two `thoughts/shared/` documents for #387

#### Manual Verification:
- [ ] Direct mode (with a key): play a turn; the line under the cost bar reads
      `Recap: 1 turn recorded. …`, once.
- [ ] Offline test build (`-ProviderMode offline` or `--dart-define=AZERPG_PROVIDER_MODE=offline`):
      play a turn; the line reads `Offline recap: 1 turn recorded. …`, once.
- [ ] A new campaign with no turns shows `No turns have been played yet.`
- [ ] An existing campaign played before this change, opened from **Resume campaign**, shows its
      stored recap with one label and no `Recap: Recap:`.

---

## Testing Strategy

### Unit Tests:
- None added; `client/test/recap_storage_test.dart` already pins the stored text's label
  (`:138`, `:160`, `:172`) and is unchanged.

### Widget Tests:
- `client/test/conversation_page_test.dart`, new group "the recap line shows its label once
  (#387)": real `LocalRecap.build` text for direct (`Recap`) and offline (`Offline recap`) is
  shown unchanged with exactly one `recap:` label; `LocalRecap.empty` is shown as is.
- Existing display tests keep their expectations, with fakes now returning labelled text.

### Manual Testing Steps:
1. Run the Windows build in direct mode, play one turn, read the recap line.
2. Run an offline build, play one turn, read the recap line.
3. Open a campaign saved before the change; the recap line has one label.

## Performance Considerations

None.

## Migration Notes

No migration. Stored recaps in the `recaps` table, on turn rows, in conversation caches, and in
exported or committed bundles already start with exactly one label (`Recap:` or
`Offline recap:`), so they display correctly as soon as the screen stops adding its own.
Rollback is reverting the one-line screen change.

## Decisions Made Autonomously

1. **Which side owns the label (research Q1).** Question: drop the screen's `Recap: ` prefix, or
   drop the label from `LocalRecap.build`? Choice: drop the screen's prefix; the stored text keeps
   its label. Rationale: it is a one-line change, keeps the deliberate mode wording
   (`Offline recap`, added in #95 and #153), and every stored copy (database, cache, bundles,
   committed fixtures) already holds exactly one label, so no data handling is needed. Revisit:
   if the play screen must read `Recap:` in every mode, instead drop the label in
   `LocalRecap.build` and strip a leading `Recap: ` / `Offline recap: ` when the screen shows old
   text.
2. **Existing labelled data (research Q2).** Question: migrate, strip on read, or accept stored
   labelled recaps? Choice: nothing to do: with the screen prefix gone, stored labelled text is
   exactly what should be shown. No DB migration, no fixture rewrite. Rationale: the fix chosen
   in decision 1 makes stored text correct as it is. Revisit: only if decision 1 is reversed.
3. **Empty campaigns and unlabelled text (research Q3).** Question: should `LocalRecap.empty`
   and unlabelled provider text still get a label once the prefix is gone? Choice: no.
   `No turns have been played yet.` is shown alone. Test fakes that returned unlabelled text are
   changed to return labelled text, as the app's only two providers do. Rationale: the sentence
   reads clearly on its own; the app has no provider that returns unlabelled recap text; adding
   a label only for the empty text would tie the screen to a service constant and could not tell
   direct from offline. Revisit: if users find the bare sentence unclear, change
   `LocalRecap.empty` or have the screen label that one case.
4. **Recap built in the other mode (research Q4).** Question: is it correct that a campaign last
   played offline shows `Offline recap: …` in direct mode until its next turn? Choice: accept
   it; out of scope. Rationale: the issue is the doubled label; this behaviour predates it and
   the text truthfully describes how the recap was made. Revisit: if it confuses players, make
   `LocalTurnStore.loadRecap` rebuild when the stored text's label differs from the current
   mode's.
5. **The `recapLabel` parameter (research Q5).** Question: keep or remove `recapLabel` on
   `LocalTurnStore` / `LocalRecap.build`? Choice: keep it unchanged. Rationale: storage stays
   labelled, so the parameter is still used; removing it would touch about 25 test call sites
   for no user-visible gain. Revisit: if decision 1 is reversed.
6. **How tests change.** Question: change fake inputs to labelled text, or change expectations
   to unlabelled text? Choice: label the fake inputs (`'Recap: Saved recap'` etc.) and keep the
   expectations. Rationale: the fakes then match what real providers return, and the tests keep
   asserting the familiar `Recap: …` line. Revisit: nothing.
7. **Regression test shape.** Question: a widget test over a real database, or a fake provider
   fed real `LocalRecap.build` output? Choice: `FakeTurnProvider` with `LocalRecap.build(turns,
   label: 'Recap' | 'Offline recap')` and the matching `mode`, read through a new
   `Key('recap')`. Rationale: covers both modes' real text on the real screen without database
   I/O inside `testWidgets`; the stored labels per mode are already pinned by
   `recap_storage_test.dart` and `turn_stream_client.dart:48,61`. Revisit: if the labels move out
   of `TurnStreamClient`, add a test that builds the client per mode over a database.
8. **Adding `Key('recap')`.** Question: add a key the issue does not ask for? Choice: yes.
   Rationale: neighbouring status lines have keys (`current-place`, `current-scene`), and the
   test reads the line by key instead of by exact text. Revisit: nothing.
9. **Phasing.** Question: the command asks for approval of the phase structure. Choice: a single
   phase. Rationale: one screen line and its tests; the gate runs once at the end. Revisit:
   nothing.
10. **SOP documents.** Question: do the Motz .NET/WPF SOPs on `M:\` apply? Choice: not read for
    this plan; the change is a one-line Flutter/Dart edit in a personal game repository whose
    conventions come from its own tests and `tools/check.ps1`. Revisit: if the implementer's
    session rules require it, read the Standards Index before editing.

## References

- Issue: mthous72/AzeRPG#387
- Research: `thoughts/shared/research/2026-12-10-issue-387-recap-label-twice-research.md`
- Display: `client/lib/screens/conversation_page.dart:342-345`
- Builder and labels: `client/lib/services/local_recap.dart:10,23-32`,
  `client/lib/services/turn_stream_client.dart:48,61`
- Fake provider: `client/test/support/fakes.dart:192-214`
- Keyed status-line test pattern: `client/test/current_scene_test.dart:228-244`
