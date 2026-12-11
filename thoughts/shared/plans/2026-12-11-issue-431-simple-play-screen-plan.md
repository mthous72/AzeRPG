# Simple Play Screen Implementation Plan

Issue [#431](https://github.com/mthous72/AzeRPG/issues/431), the second ticket of epic
[#440](https://github.com/mthous72/AzeRPG/issues/440) (Simple mode: import your cards and play).
Research: `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md`.
Paths are relative to `client/` unless they start with `docs/`, `thoughts/` or `tools/`.

## Overview

With Advanced features off (`ConversationPage(advancedFeatures: false)`), the play screen shows
only what is needed to play: the story, the input row with Text size and Send, Recap, Cancel,
the pacing prompt, check notices, and the connect and error banners. Campaign NPCs and Reload
campaign go under the More menu. Everything else is hidden from the screen. The controller and
the engine are not changed, so everything keeps being computed and saved. With Advanced on (the
page default) the screen is the same as today.

## Current State Analysis

- `ConversationPage` takes `bool advancedFeatures = true` (`lib/screens/conversation_page.dart:59,
  109-112`) and only forwards it to `CampaignCastPage` (:312-319). The home passes the stored
  value (`lib/main.dart:212`); `ResumeCampaignPage` passes its own (`resume_campaign_page.dart:394-410`).
- App bar (`_appBarActions`, :427-502): wide shows every action as an icon; below
  `_compactWidth` (720) it shows Recap, Journal, Map, then `_MoreActions` (:625-652) with
  `[[places, reload], [outline, npc, npcs], [style, limits, model]]`.
- Rows above the story (:517-558): session cost (direct) or offline notice, Place, Scene,
  character status, pacing prompt. Rows below (:565-581): state outcomes, `Status: …`, Cancel,
  connect banner or error banner. Story: `_MessageList` (:676-730) shows checks and continuity
  warnings as `_Notice`s.
- `controller.busy` covers the initial load, every reload and a playing turn
  (`conversation_controller.dart:126-129`). Every failure status comes with an `errorMessage`
  (:226-232, :255-260, :364-378, :393-400).
- The issue's line numbers are from before #424/#430; the lines above are current.
- Tests: `test/play_screen_layout_test.dart` (#424) has the width harness (`_pumpPlay`, phones
  412x915 and 320x568, wide 1280x800 and 800x600). Only `test/campaign_cast_test.dart:555-578`
  builds the play screen with `advancedFeatures: false`, and it taps the **Campaign NPCs** icon,
  which simple mode moves under More.

## Desired End State

With `advancedFeatures: false`, at phone and desktop widths:
- The app bar shows **Recap** and **More actions** only. More holds **Campaign NPCs** (when the
  cast service is given) and **Reload campaign**.
- Above the story: the offline notice (offline builds only) and the pacing prompt. No session
  cost, Place, Scene/Objective or character status rows.
- The story shows narration, player turns, the streaming card and check notices; no continuity
  warnings.
- Below the story: a thin `LinearProgressIndicator` (key `turn-progress`) while
  `controller.busy`, Cancel while a turn can be cancelled, and the connect or error banner. No
  state outcomes and no `Status:` text.
- The composer (Text size, field, Send) and the Ctrl +/−/0 shortcuts are unchanged.

With `advancedFeatures: true` the screen is exactly today's. Widget tests cover both modes; the
existing tests run with the default and pass unchanged, apart from the one deliberate update in
`campaign_cast_test.dart`. Docs describe the simple play screen. `pwsh -NoProfile -File
tools/check.ps1` passes.

### Key Discoveries:
- Every hidden action is already a nullable `_PlayAction` built in one place (:439-479), so the
  simple layout is one early return in `_appBarActions`.
- `_MoreActions` drops empty groups (:632-635) and is a `MenuAnchor` that fits a phone (#424).
- `_CappedRows` collapses to `SizedBox.shrink()` with no children (:665), so the lower block
  disappears when nothing is running and nothing failed.
- Progress precedent: `LinearProgressIndicator(semanticsLabel: …)` in
  `character_setup_page.dart:394-399` and `resume_campaign_page.dart:327-330`; the storybook
  theme has no `progressIndicatorTheme`, so it takes the theme's `ColorScheme`.
- Dart collection `if (x case final v? when advanced)` and `if (advanced) for (…)` keep each
  row's guard on one line without restructuring the column.
- An indeterminate indicator never lets `pumpAndSettle` return; tests must use `pump`/
  `_pumpFrames` while a turn hangs, as the existing hang test already does before closing the
  stream (`play_screen_layout_test.dart:115-140`).

## What We're NOT Doing

- Changing `ConversationController`, the engine, the turn pipeline, or what is saved (#437 owns
  memory in simple mode).
- Any theme or style change, and no new shared widget; #339 restyles this screen later.
- Changing `CampaignCastPage` (#436), the home (#435), creation (#432) or the provider mode
  (#438).
- Hiding Text size or its keyboard shortcuts, Cancel, Recap or the pacing prompt.
- New text that explains a disabled input after Dismiss (see Decisions).
- Changing README feature bullets, which describe the full app, or the smoke checklists (#435
  updates them).

## Implementation Approach

Read `widget.advancedFeatures` in three places in `conversation_page.dart` only: an early
simple-mode return in `_appBarActions`, guards on the hidden rows in `build`, and a
`showWarnings` flag on `_MessageList`. Add one small private `_TurnProgress` widget. Extend the
#424 harness with an `advancedFeatures` switch and add a simple-mode group beside the existing
groups, so both modes are tested by the same helpers at the same window sizes.

## Phase 1: Simple Mode on the Play Screen

### Overview
Hide the items from the issue when `advancedFeatures` is false, add the progress bar, and test
both modes at phone and desktop widths.

### Changes Required:

#### 1. The page
**File**: `lib/screens/conversation_page.dart`

- Update the `advancedFeatures` doc (:109-112):

```dart
  /// Whether the advanced features are shown (#430, ADR-013). The full
  /// app by default. Off, the screen is simple (#431): the story, the input
  /// row, Recap, Cancel, the pacing prompt, check notices and the banners,
  /// with Campaign NPCs and Reload campaign under More at every width.
  /// Everything hidden is still computed and saved. Passed to
  /// [CampaignCastPage].
  final bool advancedFeatures;
```

- `_appBarActions`: update its doc to mention simple mode, and after `final recap = …` (:480),
  before `if (!compact)`:

```dart
    if (!widget.advancedFeatures) {
      // Simple mode (#431): Recap, and the rest under More at every width.
      return [
        recap,
        _MoreActions(groups: [
          [npcs, reload].nonNulls.toList(),
        ]),
      ];
    }
```

  The other `_PlayAction`s are still built but unused in simple mode; that is cheap and keeps
  one construction site. (If the analyzer or a reviewer prefers, build them after the early
  return instead; behavior is the same.)

- `build`: add `final advanced = widget.advancedFeatures;` beside `compact`, then:
  - Above the story:
    - `if (_direct && advanced) _SessionCostBar(cost: controller.sessionCost),`
    - `if (!_direct) const _OfflineNotice(),` unchanged
    - `if (controller.place case final place? when advanced) …`
    - `if (controller.scene case final scene? when advanced) …`
    - `if (advanced) for (final line in controller.characterStatus) …`
    - the pacing prompt unchanged
  - Below the story, replace the outcomes and Status lines (:569-572) with:

```dart
                              if (advanced) ...[
                                for (final outcome in controller.stateOutcomes)
                                  Text(outcome),
                                Text(
                                    'Status: ${controller.status == TurnStatus.timedOut ? 'timed out' : controller.status.name}'),
                              ] else if (controller.busy)
                                _TurnProgress(
                                    loading: controller.loadingHistory),
```

    Cancel and the banners stay as they are.
  - The story: `_MessageList(controller: controller, showWarnings: advanced)`.

- `_MessageList`: add `this.showWarnings = true` and `final bool showWarnings;` with a doc line
  ("Continuity warnings are shown only with Advanced features on (#431)."). In `build`:

```dart
    final messages = showWarnings
        ? controller.messages
        : [
            for (final message in controller.messages)
              if (!message.isWarning) message
          ];
```

  The rest of `build` already uses the local `messages`.

- New private widget, after `_OfflineNotice`:

```dart
/// A thin bar under the story while the campaign loads or a turn plays, in
/// simple mode in place of the `Status:` line (#431). It takes the storybook
/// colours from the theme and says what is happening to screen readers.
class _TurnProgress extends StatelessWidget {
  const _TurnProgress({required this.loading});

  /// Whether the campaign is loading rather than a turn playing.
  final bool loading;

  @override
  Widget build(BuildContext context) => Padding(
        key: const Key('turn-progress'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: LinearProgressIndicator(
            semanticsLabel: loading ? 'Loading the campaign' : 'Playing the turn'),
      );
}
```

#### 2. The width harness and simple-mode tests
**File**: `test/play_screen_layout_test.dart`

- Header comment: add "With Advanced features off (#431) the app bar shows Recap and More only,
  and the developer rows are hidden."
- `_pumpPlay`: add `bool advancedFeatures = true` and `SecureKeyStore? keyStore`, passed to
  `ConversationPage`.
- `_Provider`: add `super.mode` and `List<String> outcomes = const []`; when not failing or
  hanging, `play` yields `TurnEvent.stateOutcome(o)` for each outcome, then ends.
- `_pumpStalledAndFailed`: add `bool advancedFeatures = true`, passed through.
- A fixture `_fullProvider()`: `_stalledProvider()` plus `place = 'The Harbour'` and one turn with
  `checks: ['Perception check: 14, success.']` and `warnings: ['Ari has no rope.']`.
- Constants: `_simpleIcons = ['Recap']`, `_simpleMenu = ['Campaign NPCs', 'Reload campaign']`,
  `_wide = [Size(1280, 800), Size(800, 600)]` (reuse for the existing wide loop).

New `group('simple mode (#431)')`, each test looping over `[..._wide, ..._phones]`:
1. **shows only Recap and More on $size**: Recap and `play-more` are within the window; every
   other label in `_labels` has no tooltip; open More: exactly the `_simpleMenu` items, each
   within the window, and no `MenuItemButton` for any other label.
2. **hides the developer rows on $size** with `_fullProvider()`: no `session-cost`,
   `current-place`, `current-scene`, `continuity-warning`, no `textContaining('HP')`, no
   `textContaining('Status:')`; but the story text, the check notice text, `pacing-prompt`, the
   `TextField`, the Send tooltip and `StoryTextSizeButton` are found. A companion test with
   `advancedFeatures: true` on the same fixture finds each hidden key once (pins "Advanced on is
   today's screen" for the very rows this ticket touches).
3. **hides state outcomes on $size**: `_Provider(outcomes: ['Ari takes 1 damage (11/12 hit
   points).'])`, send a turn, settle; the text is absent; with Advanced on it is present.
4. **shows a progress bar while a turn plays on $size**: `_Provider(hang: true)`, send, `pump()`;
   `turn-progress` and Cancel are found and no `Status:` text; tap Cancel, `_pumpFrames`; the
   bar is gone and the error banner's Retry and Dismiss are found. Close `never` at the end.
   Never `pumpAndSettle` while the bar shows.
5. **reaches Retry and Dismiss on phones at system text 1.0 and 2.0**: `_pumpStalledAndFailed(…,
   advancedFeatures: false)`; Retry is hit-testable and plays again; the pacing Dismiss works.
6. **says play needs OpenRouter**: `keyStore: InMemorySecureKeyStore()` (no key), one phone and
   one wide size: `connect-openrouter` is found and the field is disabled.
7. **keeps the offline notice**: `_Provider(mode: ProviderMode.offline)`: `offline-notice` found,
   `session-cost` absent.
8. **More opens Campaign NPCs and Reload on each phone and wide size**: Campaign NPCs pushes a
   `CampaignCastPage` whose `advancedFeatures` is false; Reload increases `provider.loads`.

Existing groups keep the default (`advancedFeatures: true`) and are unchanged.

#### 3. The one deliberate test update
**File**: `test/campaign_cast_test.dart` (:555-578, "the play screen passes Advanced features on
(#430)")
**Changes**: with Advanced off, Campaign NPCs is under More: replace
`tester.tap(find.byTooltip('Campaign NPCs'))` with a tap on `find.byKey(const Key('play-more'))`,
`pumpAndSettle`, then a tap on `find.widgetWithText(MenuItemButton, 'Campaign NPCs')`. Add a
comment: "Under More in simple mode (#431)."

### Success Criteria:

#### Automated Verification:
- [x] Format and analysis clean (in `client/`): `dart format --output=none --set-exit-if-changed .`
      and `flutter analyze`
- [x] Targeted tests pass (in `client/`): `flutter test test/play_screen_layout_test.dart
      test/campaign_cast_test.dart test/resume_campaign_page_test.dart
      test/conversation_page_test.dart test/story_text_size_test.dart test/pacing_prompt_test.dart`
- [x] Full gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] On Windows (`flutter run -d windows`) with Tools › Advanced features unticked, open a
      campaign: the app bar has Recap and More only; More has Campaign NPCs and Reload campaign;
      no cost, place, scene or status rows; a thin bar shows while a turn plays and goes away
      after; the storybook look is unchanged
- [ ] Narrow the window below 720 px: the same simple layout, nothing overflows
- [ ] Tick Advanced features, reopen the campaign: today's full play screen, including the place,
      scene, status and warnings saved while it was off
- [ ] A screen reader announces "Playing the turn" while a turn plays

**Implementation Note**: After this phase passes automated verification, pause for manual
confirmation before Phase 2.

---

## Phase 2: Docs

### Overview
Describe the simple play screen where the Advanced features behavior is described.

### Changes Required:

#### 1. Platform support
**File**: `docs/platform-support.md` (`### Advanced features`, :462-477)
**Changes**: replace "For now it hides nothing; the simple-mode screens follow in #431–#436."
with "The play screen is the first simple screen (#431); the others follow in #432–#436." and add
a bullet:

- "**The play screen.** Off, it shows the story, the input row with **Text size** and **Send**,
  **Recap**, **Cancel**, the pacing suggestion, check results in the story, and the banners that
  say play needs OpenRouter or a turn failed (with **Retry** and **Dismiss**). **Campaign NPCs**
  and **Reload campaign** are under **More actions** at every window width. A thin progress bar
  shows while a turn plays, in place of the `Status:` line. The session cost, place, scene and
  objective, character status, turn outcomes, continuity warnings and the Outline, NPC state, Play
  style, Content limits, Model, Journal, Places and Map buttons are hidden; they are still
  worked out and saved each turn."

#### 2. ADR-013
**File**: `docs/decisions/ADR-013-simple-mode.md`
**Changes**: in **Follow-up work**, change the #431 line to "[#431]: the play screen in simple
mode: the story, the input row, Recap, Cancel, the pacing prompt, check notices and the banners,
with Campaign NPCs and Reload campaign under More (done)." No change to the Decision section; it
already covers hiding by the switch.

### Success Criteria:

#### Automated Verification:
- [x] `grep -n "#431" docs/platform-support.md docs/decisions/ADR-013-simple-mode.md` shows the
      new text
- [x] Full gate passes: `pwsh -NoProfile -File tools/check.ps1`

#### Manual Verification:
- [ ] The platform-support bullet matches what the screen shows in both modes

---

## Testing Strategy

### Widget Tests:
- Simple mode at 1280x800, 800x600, 412x915 and 320x568: app bar (Recap and More only, More's two
  items), hidden rows and warnings, kept story, checks, pacing prompt and composer, hidden state
  outcomes, the progress bar and Cancel while a turn hangs, Retry/Dismiss on phones at system
  text 1.0 and 2.0, the connect banner, the offline notice, and that both More items work.
- Advanced on: the existing tests unchanged, plus companion assertions that the rows and outcomes
  this ticket hides are still shown with Advanced on.

### Manual Testing Steps:
1. Fresh data folder, Advanced off: play a turn and check the screen against the Keep list at a
   desktop and a phone-sized window.
2. Fail a turn (disconnect the network): the error banner with Retry and Dismiss shows; Retry
   plays again.
3. Tick Advanced on: the full screen returns with the saved place, scene, status and warnings.

## Performance Considerations

None: fewer widgets in simple mode; one filtered list per build when warnings are hidden.

## Migration Notes

None. No stored data changes; the flag already exists and defaults to off on the home (#430).

## Decisions Made Autonomously

1. **Q:** Wide windows: icons or More in simple mode? **Choice:** Recap plus More at every width.
   **Why:** acceptance says "only the Keep items and the More menu, at phone and desktop widths".
   **Revisit if:** pilot players miss Campaign NPCs on desktop, or #436 adds a cast button.
2. **Q:** Offline notice (in neither list)? **Choice:** Kept. **Why:** offline test builds only;
   it says the story is placeholder text. **Revisit if:** #438 drops offline builds from the pilot.
3. **Q:** What replaces "Status:"? **Choice:** `_TurnProgress`, a `LinearProgressIndicator` (key
   `turn-progress`) below the story whenever `controller.busy`, labelled "Loading the campaign" or
   "Playing the turn". **Why:** existing busy-bar precedent, theme colours, no theme change; same
   rule that disables the actions. **Revisit if:** #339 adds a storybook busy motif.
4. **Q:** After Dismiss on a failed turn the input stays disabled with no status. Add text?
   **Choice:** No. The banner explains and offers Retry; Reload under More brings it back.
   **Why:** out of the issue's scope. **Revisit if:** pilot players get stuck.
5. **Q:** `campaign_cast_test.dart:570` taps the Campaign NPCs icon with Advanced off?
   **Choice:** Update it on purpose to use More, commented with #431. **Why:** the move is
   intended; acceptance allows deliberate updates. **Revisit if:** never.
6. **Q:** Hide by the bool or by null services? Text size shortcuts? **Choice:** The bool, one
   early return in `_appBarActions`; callers unchanged; Text size and shortcuts stay. **Why:**
   ADR-013 allows either; hiding stays in one file. **Revisit if:** #435's simple home stops
   creating those services.
7. **Q:** Tests vs the never-settling indicator? **Choice:** `pump`/`_pumpFrames` while a turn
   hangs; `pumpAndSettle` only when idle. **Why:** `pumpAndSettle` never returns while it animates.
   **Revisit if:** a simple-mode test times out in `pumpAndSettle`.
8. **Q:** Which docs? **Choice:** `docs/platform-support.md` Advanced features section and the
   #431 line in ADR-013 Follow-up work; README unchanged. **Why:** the only places describing what
   Advanced hides. **Revisit if:** #435 rewrites the docs.
9. **Q:** Where do tests go? **Choice:** A `simple mode (#431)` group in
   `test/play_screen_layout_test.dart`, reusing its harness via an `advancedFeatures` parameter;
   key/tooltip assertions. **Why:** sizes, fixtures and More helpers exist; keys survive #339.
   **Revisit if:** the file grows unwieldy; split it out.
10. **Q:** Do the Motz .NET/WPF SOPs apply? **Choice:** Follow the repo's Flutter conventions and
    `tools/check.ps1`, as #430 did. **Why:** the SOPs do not cover Flutter; none is contradicted.
    **Revisit if:** a Flutter SOP is added.

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/431; epic: https://github.com/mthous72/AzeRPG/issues/440; related #339
- Research: `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md`
- Previous plans: `thoughts/shared/plans/2026-12-11-issue-430-advanced-features-switch-plan.md`,
  `thoughts/shared/plans/2026-12-11-issue-424-play-screen-phone-overflow-plan.md`
- Play screen: `client/lib/screens/conversation_page.dart:427-730`
- Width harness: `client/test/play_screen_layout_test.dart:41-58, 275-382`
- Busy-bar precedent: `client/lib/screens/character_setup_page.dart:394-399`
