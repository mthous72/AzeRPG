---
date: 2026-12-11T10:09:32-05:00
researcher: mhouston-motzengineering
git_commit: 462920373b81060454a2527b81745b40380a6dfe
branch: feat/issue-431-simple-play-screen
repository: AzeRPG
topic: "Issue #431: simple play screen (hide developer rows and extra actions when Advanced features is off)"
tags: [research, codebase, conversation-page, simple-mode, advanced-features, play-screen, recap-flyout]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #431, the simple play screen

**Date**: 2026-12-11T10:09:32-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 462920373b81060454a2527b81745b40380a6dfe (main after #430 merged, PR #441)
**Branch**: feat/issue-431-simple-play-screen
**Repository**: AzeRPG (mthous72/AzeRPG)

Paths are relative to the repository root. The commit is on `main` and pushed, so any reference
below can be opened as
`https://github.com/mthous72/AzeRPG/blob/462920373b81060454a2527b81745b40380a6dfe/<path>#L<line>`.

## Research Question

Issue [#431](https://github.com/mthous72/AzeRPG/issues/431) (epic
[#440](https://github.com/mthous72/AzeRPG/issues/440)): with Advanced features off, the play
screen (`client/lib/screens/conversation_page.dart`) should show only what is needed to play.

- **Keep:** the story; the text box with Text size and Send; Recap; Cancel; the connect banner;
  the error banner with Retry and Dismiss; the pacing prompt; check notices in the story.
- **Hide:** the session cost bar; the raw "Status:" text (a small themed progress indicator shows
  while a turn runs instead); the Place and Scene rows; character status; state outcomes;
  continuity warnings in the story; the Outline, NPC state, Play style, Content limits, Model,
  Journal, Places and Map actions.
- **More menu:** Campaign NPCs and Reload campaign.
- Background systems keep running. No theme changes; reuse existing storybook widgets.

What exists today, how `advancedFeatures` reaches the page, and how the play screen is tested.

## Summary

- `ConversationPage` already takes `bool advancedFeatures = true` (#430) and reads it only to
  forward it to `CampaignCastPage`. Every element named in the issue is built inline in
  `_ConversationPageState.build` / `_appBarActions` or in `_MessageList`, in one file. The issue's
  line numbers predate #424/#430 and are stale; current lines are listed below.
- The app bar (#424) has two layouts by width (`_compactWidth = 720`): wide shows every action as
  an icon; narrow shows Recap, Journal, Map as icons and the rest in `_MoreActions` (a
  `MenuAnchor` with grouped `_PlayAction.asMenuItem()` items, key `play-more`, tooltip
  "More actions").
- `advancedFeatures` reaches the page from two call sites: the home
  (`client/lib/main.dart:196-213`, `services.advancedFeatures.isOn` read when the route is pushed)
  and `ResumeCampaignPage` (`client/lib/screens/resume_campaign_page.dart:394-410`). It is a
  snapshot bool; the page never sees the store.
- The controller keeps computing everything the hidden rows show (`sessionCost`, `place`,
  `scene`, `characterStatus`, `stateOutcomes`, warning messages); hiding is purely in the widget
  tree.
- Every failure status the "Status:" line could show (`failed`, `timedOut`, `cancelled`,
  `offline`) is set together with an `errorMessage`, which drives `_TurnErrorBanner`.
- No storybook progress-indicator widget exists. The precedent is a plain
  `LinearProgressIndicator(semanticsLabel: ...)` themed by the storybook `ColorScheme`
  (`character_setup_page.dart:394-399`, `resume_campaign_page.dart:327-330`). The theme has no
  `progressIndicatorTheme`.
- All 37 `ConversationPage(` constructions in tests (21 files) rely on the default `true`, except
  `campaign_cast_test.dart:555-578`, which passes `advancedFeatures: false` and taps the
  **Campaign NPCs** tooltip icon at the default 800x600 test window.

## Detailed Findings

### The page and its parameter

- Constructor and fields: `client/lib/screens/conversation_page.dart:42-115`. `advancedFeatures`
  at :59 (default `true`) with its doc at :109-112 ("Simple mode passes false; the simple-mode
  tickets decide what it hides. Passed to [CampaignCastPage].").
- Services that, when null, already hide their action: `outlines`, `npcState`, `cast`,
  `playStyle`, `contentLimits`, `modelSettings`, `journal`, `places` (doc comments :64-92).
  `textSize` null hides the Text size button and the shortcuts (:101-103).
- The only read of `advancedFeatures`: `_openCast` passes it to `CampaignCastPage` (:312-319).
- Layout constants (#424): `_compactWidth = 720` (:121), `_aboveShare 0.4` / `_aboveShareCompact
  0.3` (:125, :129), `_belowShare 1/3` / `_belowShareCompact 0.2` (:134, :138), `_inputShare 0.25`
  (:142).

### App bar actions

`_appBarActions(controller, {required bool compact})` (:427-502):

- `unlessBusy` disables every action but Recap while `controller.busy` (:429-430).
- Builds nullable `_PlayAction`s: `outline` "Campaign outline" (:439-442), `npc` "NPC state"
  (:443-446), `npcs` "Campaign NPCs" (:447-450), `style` "Play style" key `play-style`
  (:451-455), `limits` "Content limits" key `content-limits` (:456-460), `model` "Model" key
  `campaign-model` (:461-465), `journalAction` "Journal" (:466-469), `placesAction` "Places"
  (:470-473), `map` "Map" (:474-477). `reload` "Reload campaign" is always built (:478-479).
  `recap` is `RecapButton(controller: controller)` (:480).
- Wide (`!compact`, :481-491): `[outline, npc, npcs, style, limits, model]` icons, Recap, then
  `[journal, places, map, reload]` icons.
- Narrow (:492-501): Recap, Journal icon, Map icon, then `_MoreActions(groups: [[places, reload],
  [outline, npc, npcs], [style, limits, model]])`.
- `_PlayAction` (:603-619): `label`, `icon`, `onPressed`, optional `key`; `asIcon()` is an
  `IconButton` with the label as tooltip; `asMenuItem()` a `MenuItemButton` with the label as
  text.
- `_MoreActions` (:625-652): drops empty groups, divides groups with `Divider`, button key
  `play-more`, tooltip "More actions", icon `Icons.more_vert`, stays enabled while busy.

### Recap fly-out (#419)

`client/lib/screens/widgets/recap_flyout.dart`:
- `RecapButton` (:9-33): key `open-recap`, tooltip "Recap", `Icons.history_edu_outlined`, a
  `Badge` (key `recap-notice-dot`) when `recapNotice` is set; enabled when there is a recap or a
  notice; enabled while a turn plays.
- `showRecap` (:36-41) opens a modal bottom sheet; `_RecapSheet` (:45-108) uses
  `StorybookSpacing` and the theme's `bottomSheetTheme`. Its doc says it is self-contained so
  the play screen can put it in any action row (#339).

### The body

`build` (:504-598) wraps everything in a `ListenableBuilder` on the controller and a
`LayoutBuilder` computing `compact`. The body is a `Column`:

1. **Rows above the story**, `_CappedRows` (:517-558), capped at the above share:
   - `_SessionCostBar(cost: controller.sessionCost)` when `_direct` (:521-522); widget
     :875-906, key `session-cost`.
   - `_OfflineNotice` when not direct (:523); widget :909-923, key `offline-notice`. (Not named in
     the issue's Keep or Hide lists.)
   - "Place: $place", key `current-place` (:524-530).
   - "Scene: …\nObjective: …", key `current-scene` (:531-542).
   - Character status lines with a heart icon, one per `controller.characterStatus` (:543-552).
   - `_PacingPrompt` when `controller.pacingPrompt` is set (:553-557); widget :1005-1042, keys
     `pacing-prompt`, `pacing-dismiss`; Dismiss moves under the text when `compact`.
2. **The story** (:561-564): `Expanded(StoryTextScale(percent, _MessageList))`.
3. **Rows below the story**, `_CappedRows` (:565-581), capped at the below share:
   - `for (outcome in controller.stateOutcomes) Text(outcome)` (:569-570).
   - `Text('Status: ${...}')` (:571-572); `timedOut` shows as "timed out", the rest as the enum
     name.
   - Cancel `TextButton` when `controller.canCancel` (:573-576).
   - `_ConnectBanner` when `_connected == false` (:577-578; widget :850-870, keys
     `connect-openrouter`, `connect-openrouter-settings`), else `_TurnErrorBanner` when
     `errorMessage != null` (:579-580; widget :926-944, Retry and Dismiss).
4. **The composer** (:582-592): `_Composer` (:951-999) with the Text size button, the field
   (story text scale, capped at the input share) and Send.

`_CappedRows` (:657-673) returns `SizedBox.shrink()` when it has no children; the "Status:" text
is today always a child, so the lower block never collapses.

### The story list

`_MessageList` (:676-730):
- Empty and not streaming: `_OpeningWelcome` (key `opening-welcome`) or "What do you do?"
  (:686-691).
- `ListView.builder` over `messages` plus an opening line and the streaming card (:692-708).
- `message.isCheck` → `_Notice(text, icon: Icons.casino_outlined)` (:710-712).
- `message.isWarning` → `_Notice(..., icon: Icons.warning_amber_outlined, key:
  Key('continuity-warning'))` (:713-717).
- Otherwise a `Card`, right-aligned for the player (:718-726).
- `_Notice` (:749-764). `ConversationMessage.isCheck` / `isWarning` are in
  `client/lib/services/conversation/conversation_cache.dart:12-34`; the controller builds them
  from `turn.checks` and `turn.warnings` (`conversation_controller.dart:264-275`).

### The controller (what keeps running)

`client/lib/services/conversation/conversation_controller.dart`:
- `TurnStatus { ready, connecting, streaming, completed, cancelled, timedOut, failed, offline }`
  (:14); starts `connecting` (:55).
- `busy` (:126-129) = `_loadingHistory || connecting || streaming`, so it is also true during
  the initial load and every `reload()`.
- `canSend` (:145-148), `canCancel` (:150), `canRetry` (:153).
- `reload()` (:161-262) loads turns, recap, scene, place and status, each extra one tolerant of
  failure; an interrupted pending turn sets `failed` plus an error message (:226-232); a load
  failure sets `offline` plus an error message (:255-260).
- `_play` (:317-389): `TurnUsage` adds to `_sessionCost` even for a stale run (:346-351);
  `TurnStateOutcome` appends to `_stateOutcomes` (:356-357); errors set `failed` or `timedOut`
  with an error message (:364-378); done reloads and sets `completed` (:379-387).
- `cancel()` sets `cancelled` and an error message (:393-400). `dismissError()` clears only the
  message (:402-405); the status stays, and with a pending non-opening turn `canSend` stays false
  until Retry or Reload.

### How `advancedFeatures` gets here

- `AdvancedFeaturesStore` (`client/lib/services/settings/advanced_features_store.dart`), a
  `ChangeNotifier`, off until `load()` reads exactly `true` from setting `advanced_features`;
  held lazily on `AppServices` (`client/lib/services/app_services.dart:83`); awaited in
  `startApp` (`client/lib/main.dart:50`) and again in `CampaignsPage.initState` (:154). The home
  rebuilds through a `ListenableBuilder` (:264-267).
- `ConversationPage` call sites: `main.dart:196-213` (`advancedFeatures:
  services.advancedFeatures.isOn`, :212) and `resume_campaign_page.dart:394-410`
  (`widget.advancedFeatures`). No other screen builds it.
- `CampaignCastPage` (`client/lib/screens/campaign_cast_page.dart:18, 27`) only forwards the flag
  to `CharacterSetupPage` (:113, :132); it hides nothing yet (#436 owns it).

### Theme and progress indicators

- `client/lib/theme/storybook_theme.dart:89` builds `ThemeData` with dialog, bottom sheet, input,
  segmented button, chip, snack bar and banner themes; no `progressIndicatorTheme`, so indicators
  take the storybook `ColorScheme`.
- Busy indicators in screens: `LinearProgressIndicator(semanticsLabel: 'Working on the
  character')` in `Padding(bottom: StorybookSpacing.small)` (`character_setup_page.dart:394-399`);
  `LinearProgressIndicator(semanticsLabel: 'Working on campaigns')` as an open-book footer
  (`resume_campaign_page.dart:327-330`); `CircularProgressIndicator()` loaders in about 15 pages
  (e.g. `journal_page.dart:92`); `CircularProgressIndicator(strokeWidth: 2)` in
  `openrouter_settings_page.dart:136`.

### Tests

- `client/test/play_screen_layout_test.dart` (#424) is the width-aware harness:
  - `_labels` (:41-53) every action in wide order; `_phoneIcons` (:56) Recap, Journal, Map;
    `_phones` (:58) 412x915 and 320x568; wide sizes 1280x800 and 800x600 (:68).
  - `_pumpPlay` (:344-382) sets `tester.view.physicalSize`, DPR 1, system text scale, storybook
    theme, every service on one `MemoryDatabase`, a `_Provider` (direct mode by default via
    `FakeTurnProvider.mode`, `client/test/support/fakes.dart:199`); then `pumpAndSettle`.
  - `_stalledProvider` (:314-326) gives three long turns, a scene with a pacing prompt and two
    status lines; `_pumpStalledAndFailed` (:330-340) sends a failing turn so the Retry banner
    shows. `_Provider(hang: true)` plays a turn that never ends (:291-311).
  - `_openMore` (:275-278), `_pumpFrames` (:283-287), `_within` (:269-273), `_target` (:251-264).
- `FakeTurnProvider` (`client/test/support/fakes.dart:195-255`) exposes mutable `scene`, `place`,
  `status`, turns (`TurnRecord` with `checks`/`warnings`, e.g.
  `continuity_warnings_test.dart:352`), and `play()` can be overridden to yield
  `TurnEvent.stateOutcome(...)` (`client/lib/services/turns/turn_provider.dart:15`).
- `campaign_cast_test.dart:555-578` ("the play screen passes Advanced features on (#430)") pumps
  `ConversationPage(advancedFeatures: false, cast: ...)` at the default 800x600 window and taps
  `find.byTooltip('Campaign NPCs')`.
- `resume_campaign_page_test.dart:61-83` opens the play screen with `advancedFeatures: false` on
  an offline `RecoveryProvider` and only reads the field after `pumpAndSettle`.
- `advanced_features_test.dart` covers the store, the Tools toggle and the home's plumbing; its
  `CampaignsPage` tests (:309) do not reach the play screen.
- `client/test/support/advanced_features.dart:8-9` `withAdvancedFeatures()` seeds the setting
  for home-level tests. Page-level tests use the page default.
- Integration tests (`client/integration_test/first_launch_test.dart`, `relaunch_test.dart`) do
  not reach the play screen.
- `tools/check.ps1` with no switches runs `flutter pub get`, `dart format`, `flutter analyze` and
  `flutter test` in `client/`.

### Docs that describe the play screen

- `docs/decisions/ADR-013-simple-mode.md`: Decision 4 (hiding, not removing, :35-38);
  Consequences "#430 itself hides nothing" (:52-53); follow-up #431 (:61).
- `docs/platform-support.md` `### Advanced features` (:462-477) ends "For now it hides nothing;
  the simple-mode screens follow in #431–#436." (:476-477). Other sections describe advanced
  play-screen rows and buttons (place :127, map :141, status :186-195, play style :232, content
  limits :317, story text size :436-443, NPC state :482, Campaign NPCs :504, journal :540).
- `README.md:26` (session cost at the top of the play screen), `:39` (Simple mode bullet).

## Code References

- `client/lib/screens/conversation_page.dart:59,109-112` - `advancedFeatures` parameter and doc
- `client/lib/screens/conversation_page.dart:312-319` - `_openCast` forwards the flag
- `client/lib/screens/conversation_page.dart:427-502` - `_appBarActions`, wide and narrow
- `client/lib/screens/conversation_page.dart:517-558` - rows above the story
- `client/lib/screens/conversation_page.dart:565-581` - rows below the story (outcomes, Status, Cancel, banners)
- `client/lib/screens/conversation_page.dart:603-652` - `_PlayAction`, `_MoreActions`
- `client/lib/screens/conversation_page.dart:676-730` - `_MessageList` with check and warning notices
- `client/lib/screens/widgets/recap_flyout.dart:9-33` - `RecapButton`
- `client/lib/services/conversation/conversation_controller.dart:126-153` - `busy`, `canSend`, `canCancel`, `canRetry`
- `client/lib/main.dart:196-213` - home builds the play screen with the stored flag
- `client/lib/screens/resume_campaign_page.dart:394-410` - Resume builds it with its own flag
- `client/test/play_screen_layout_test.dart:41-58,344-382` - width harness
- `client/test/campaign_cast_test.dart:555-578` - the one play-screen test with Advanced off
- `docs/platform-support.md:462-477` - Advanced features section

## Architecture Documentation

- **Hide by null service or by switch.** Screens hide a feature when given a null service; #430
  added the `advancedFeatures` bool as the second mechanism (ADR-013 Decision 4). The play
  screen's actions are all built from nullable services.
- **Snapshot flag.** Pushed screens get a bool captured at push time; only the home listens to
  the store, and the toggle lives only on the home.
- **One file.** The play screen's rows are private widgets in `conversation_page.dart`;
  `RecapButton` is the only extracted part, by design, for #339.
- **Width rule.** One `_compactWidth` (720, the open book's spread width) decides both the app
  bar layout and the row caps.
- **Tests pin each mode explicitly.** Home tests seed Advanced on; page tests rely on the page
  default `true`.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-11-issue-430-advanced-features-switch-plan.md` - the switch,
  the bool-parameter shape, the test helper, and that #430 hides nothing (its Decisions 1-4).
- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md` - the
  navigation paths to the play screen.
- `thoughts/shared/plans/2026-12-11-issue-424-play-screen-phone-overflow-plan.md` - the More
  menu, the capped rows and the phone sizes.
- `thoughts/shared/plans/2026-12-11-issue-419-recap-flyout-plan.md` - Recap as a self-contained
  app-bar button.
- `thoughts/shared/plans/2026-12-11-issue-418-story-text-size-plan.md` - Text size button and
  shortcuts.
- #339 (storybook play screen) is open and not started; it restyles the same file.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- `thoughts/shared/research/2026-12-11-issue-424-play-screen-phone-overflow-research.md`
- `thoughts/shared/research/2026-12-11-issue-419-recap-flyout-research.md`
- `thoughts/shared/research/2026-12-11-issue-418-story-text-size-research.md`

## Open Questions

1. In simple mode, does the app bar use the More menu at every width, or does a wide window show
   Campaign NPCs and Reload as icons?
2. The offline notice (`_OfflineNotice`) is in neither list. Shown or hidden in simple mode?
3. What progress indicator replaces "Status:", where, with what label, and does it also show
   during the initial load and Reload (`busy` includes `_loadingHistory`)?
4. With "Status:" hidden, after Dismiss on a failed turn the input stays disabled with nothing
   on screen saying why. Is anything added for that?
5. With Campaign NPCs under More in simple mode, `campaign_cast_test.dart:570` (taps the icon
   with Advanced off) no longer finds it. Update it or change it?
6. How are hidden actions left out: by the bool, or by nulling services? Do the Text size
   shortcuts stay?
7. An indeterminate indicator never settles; how do simple-mode tests wait while a turn runs?
8. Which docs change: ADR-013, `docs/platform-support.md`, README?
9. How to keep the #339 storybook restyle easy (it changes the same file)?
