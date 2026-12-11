---
date: 2026-12-11T11:23:16-05:00
researcher: mhouston-motzengineering
git_commit: f7d36830352055b0c3643044f6ba7afe751bb962
branch: feat/issue-435-simple-home
repository: AzeRPG
topic: "Issue #435: simple home screen, Tools menu and campaign list (Advanced features off)"
tags: [research, codebase, home, campaigns-page, tools-menu, resume-campaign-page, advanced-features, simple-mode, integration-tests, docs]
status: complete
last_updated: 2026-12-11
last_updated_by: mhouston-motzengineering
---

# Research: Issue #435 — simple home screen and campaign list

**Date**: 2026-12-11T11:23:16-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: f7d36830352055b0c3643044f6ba7afe751bb962
**Branch**: feat/issue-435-simple-home
**Repository**: AzeRPG

## Research Question

GitHub issue #435 (epic #440): with Advanced features off, the home shows only **New campaign**
and **Continue** (today's Resume campaign); OpenRouter settings moves into the Tools menu;
Campaign settings is hidden. The Tools menu shows OpenRouter settings, Credits and licenses and
the Advanced features checkbox; Crash reports and Turn events are hidden. The campaign list keeps
tap to play and Delete (with its confirmation) and hides Import, Export all, Export, Outline,
Journal and Restore snapshot. The bookshelf look stays. With Advanced on, both screens are as
today. What exists today, where, and what depends on it?

## Summary

- The home is `CampaignsPage` in `client/lib/main.dart:140-347`. It already rebuilds on the
  Advanced features switch through a `ListenableBuilder` over `services.advancedFeatures`
  (`main.dart:293-297`), and reads `isOn` into a local `advanced` (`main.dart:300`) that today is
  only passed to the Tools checkbox. The four main buttons are a fixed list (`main.dart:302-323`)
  laid out by `_MenuGrid` (one or two columns, 48 px minimum, `main.dart:349-387`) on
  `ClosedBooks` (the bookshelf look). The Tools menu is `_ToolsMenu` (`main.dart:389-426`), a
  `MenuAnchor` of `(label, callback)` entries plus the `CheckboxMenuButton` keyed
  `advanced-features`, always last.
- The campaign list is `ResumeCampaignPage` (`client/lib/screens/resume_campaign_page.dart`). It
  already takes `advancedFeatures` (default `true`, `:55`, `:110-113`) but only forwards it to
  `ConversationPage` (`:410`). Each hidden control is gated today by a nullable service
  (`porter` → Import/Export all/Export; `outlines` → Outline; `journal` → Journal; `deleter` →
  Delete), except **Restore snapshot**, which is unconditional (`:380-386`). The home passes
  every service (`main.dart:259-281`).
- The Delete confirmation `DeleteCampaignDialog` (`:413-448`) adds "To keep a copy, export it
  first." when `canExport` is true, and the page passes `canExport: widget.porter != null`
  (`:283-284`). The empty-list text mentions importing when a porter is given (`:347-350`). The
  page title is the literal `'Resume campaign'` (`:308`).
- `/settings` is a named route (`main.dart:134`) used by the home button (`:319`) and by the play
  screen's connect banner (`client/lib/screens/conversation_page.dart:283`); it does not depend
  on the home's buttons.
- Tests of today's home seed Advanced on with `withAdvancedFeatures()`
  (`client/test/support/advanced_features.dart:8-9`) — `main_menu_test`, `standalone_smoke_test`,
  `storybook_theme_test`, `crash_reports_test`, `turn_events_test`. Tests that build
  `ResumeCampaignPage` directly use the default `advancedFeatures: true` except one
  (`resume_campaign_page_test.dart:61-83`). `advanced_features_test.dart` has a "carries the
  setting" group whose `resume` helper taps the literal `'Resume campaign'` on an unseeded
  (simple) home (`:333-348`, `:357-367`). The integration tests `first_launch_test.dart:124` and
  `relaunch_test.dart:43` find/tap `'Resume campaign'` on an unseeded (simple-mode) database.
- Docs still describe the full home in several places: `docs/product/user-journeys.md`,
  `docs/platform-support.md` (Advanced features section, offline smoke checklist, integration-test
  description), `README.md`, `docs/android-device-smoke.md`,
  `docs/operations/release-and-rollback.md`, `docs/operations/observability.md`.

## Detailed Findings

### Home (`CampaignsPage`, `client/lib/main.dart`)

- `startApp` awaits `services.advancedFeatures.load()` before the first frame (`main.dart:51-52`);
  `initState` loads again for apps built on a database (`:152-157`).
- `_setAdvancedFeatures` saves the switch and shows "Advanced features could not be saved. The
  change applies until AzeRPG closes." on failure (`:159-167`).
- Navigation helpers: `_openCampaignSettings` (`:169-176`), `_openNewCampaign` with the #434 key
  step (`:178-205`), `_creationRoute` passing `advancedFeatures` (`:207-222`),
  `_openConversation` (`:224-245`), `_openCrashReports` (`:247-251`), `_openTurnEvents`
  (`:253-257`), `_openResume` passing all services and `advancedFeatures` (`:259-281`),
  `_openCredits` (`:283-291`).
- `build` wraps `_buildHome` in `ListenableBuilder(listenable: services.advancedFeatures)`
  (`:293-297`), so the home rebuilds when the checkbox changes.
- `_buildHome` (`:299-346`):
  - `actions`: `FilledButton.icon` New campaign (`Icons.auto_stories_outlined`), `FilledButton.icon`
    Resume campaign (`Icons.bookmark_outline`), `OutlinedButton.icon` Campaign settings
    (`Icons.tune`), `OutlinedButton.icon` OpenRouter settings (`Icons.key_outlined`, pushes
    `'/settings'`).
  - `ClosedBooks(title: appTitle, menu: Column[_MenuGrid(actions), gap, Align(end, _ToolsMenu)])`.
  - Tools entries: Crash reports, Turn events, Credits and licenses; then the checkbox.
- `_MenuGrid` (`:349-387`): two columns at a card width ≥ 440, otherwise one; each button in
  `Expanded` with `minHeight: 48`. With two buttons it is one row (wide) or two rows (narrow).
- `_ToolsMenu` (`:389-426`): `entries` become `MenuItemButton`s, then
  `CheckboxMenuButton(key: Key('advanced-features'))`; the anchor is a `TextButton.icon`
  "Tools" (`Icons.handyman_outlined`, 48×48 minimum).
- `_OpenRouterSettingsRoute` (`:428-463`) owns the connection controller; `onSaved` makes it the
  #434 key step.

### Campaign list (`ResumeCampaignPage`, `client/lib/screens/resume_campaign_page.dart`)

- Constructor (`:36-56`) with nullable `porter`, `deleter`, `outlines`, `npcState`, `journal`,
  `places`, `cast`, `playStyle`, `contentLimits`, `modelSettings`, `models`, `keyStore`,
  `textSize`, injectable `pickBundle`/`saveBundle`, and `advancedFeatures = true` documented as
  "Simple mode passes false; the simple-mode tickets decide what it hides" (`:110-113`).
- `_load` lists campaigns, caches them, falls back to the cached list with `_offline = true`
  (`:133-160`).
- `_export` (`:201-225`) and `_import` (`:227-276`) return early without a porter.
- `_delete` (`:278-301`) returns early without a deleter, shows `DeleteCampaignDialog(title,
  canExport: widget.porter != null)`, deletes, forgets the cached row, shows `Deleted "…".`, and
  reloads.
- `build` (`:303-354`): `OpenBook.pages(title: 'Resume campaign', actions: [if porter: Import
  campaigns, Export all campaigns; Refresh campaigns], footer: progress while working, left:
  intro + offline note, right: empty text or tiles)`. Empty text: "No saved campaigns found.
  Import one to continue it here." with a porter, else "No saved campaigns found."
- `_tile` (`:356-410`): `ListTile` with trailing `Row` of IconButtons — Export `<title>` (if
  porter), Outline of `<title>` (if outlines), Journal of `<title>` (if journal), Restore snapshot
  (always), Delete `<title>` (if deleter) — and `onTap` pushing `ConversationPage(...,
  playOpening: true, advancedFeatures: widget.advancedFeatures)`.
- `DeleteCampaignDialog` (`:413-448`): keys `delete-cancel` and `delete-confirm`; message
  includes "To keep a copy, export it first." only when `canExport`.

### Tests that touch these screens

- `client/test/main_menu_test.dart`: `_mainActions` = the four home labels (`:13-18`), `_tools` =
  Crash reports, Turn events, Credits and licenses (`:20`); `_pumpMenu` uses
  `withAdvancedFeatures()` (`:38`). Tests: 48-pixel buttons at six sizes (`:74-90`), large text
  scrolls the card (`:92-101`), title semantics (`:103-113`), Tools holds the support screens
  (`:115-128`), Credits shows app and version (`:130-146`), candlelight tint (`:148-159`).
- `client/test/advanced_features_test.dart`: group "Tools › Advanced features" (`:205-297`) on
  an unseeded `AzeRpgApp` (taps `Tools`, the checkbox); group "carries the setting" (`:299-368`)
  pumps `MaterialApp(home: CampaignsPage(services: AppServices(mode: offline, database,
  keyStore: InMemorySecureKeyStore())))` and its `resume` helper taps `'Resume campaign'`
  (`:333-341`) in both the off (`:343-348`) and on (`:350-367`) cases.
- `client/test/resume_campaign_page_test.dart`: offline cache (`:33-59`), passes Advanced off to
  the play screen (`:61-83`), Restore snapshot (`:106-123`), group "book" with the three app-bar
  tooltips (`:125-295`, title `'Resume campaign'` at `:164`), group "delete" with an `open`
  helper taking `deleter`/`porter` flags (`:297-…`, export hint asserted at `:348-349`).
- Other direct `ResumeCampaignPage` users (all default `advancedFeatures: true`):
  `campaign_portability_page_test.dart:50`, `journal_test.dart:830`,
  `outline_review_page_test.dart:991`, `local_cache_test.dart:82`.
- Seeded-on home users: `standalone_smoke_test.dart:8,18` (finds Campaign settings, OpenRouter
  settings, Resume campaign), `storybook_theme_test.dart:587,598`, `crash_reports_test.dart:295`,
  `turn_events_test.dart:363`, `key_before_campaign_test.dart:188`.
- `key_before_campaign_test.dart` `pumpHome` (`:25-45`) is unseeded and only taps New campaign.
- Integration tests (run by `tools/check.ps1 -Release` after the Windows build, not by the default
  gate): `first_launch_test.dart:122-124` pumps `AzeRpgApp(localDatabase: database)` and expects
  `'Resume campaign'`; `relaunch_test.dart:41-45` taps `'Resume campaign'` and finds the smoke
  campaign. Neither seeds the setting, so both run in simple mode.

### Docs that describe the home or the campaign list

- `docs/product/user-journeys.md`: "Create and play from cards (Advanced features off)" (`:3-11`),
  "Create and play (Advanced features on)" (`:13-23`), "Recover a campaign" mentions the journal
  "from the campaign's row in Resume campaign" (`:39-41`) and Delete "in Resume campaign"
  (`:46-49`). No journey for continuing a campaign in simple mode.
- `docs/platform-support.md`: `### Advanced features` (`:463-…`) says the play screen is the
  first simple screen and "the others follow in #432, #434–#436" (`:476-478`); the offline smoke
  checklist starts with **Campaign settings** (`:659`), uses **Resume campaign** (`:664`, `:668`)
  and ends with ticking Advanced features (`:670`); the integration-test description names
  **Resume campaign** (`:804`); the manual checks already split Advanced off/on (`:815-818`).
- `README.md`: OpenRouter settings "on the home screen" (`:17`), simple-mode bullet (`:39`),
  Crash reports/Turn events "on the home screen" (`:68`, `:137`), "New campaign or Resume
  campaign on the home screen" (`:130`).
- `docs/android-device-smoke.md`: steps 4 (Campaign settings), 5 and 11 (OpenRouter settings), 7
  and 11 (Resume campaign); step 2-3 already split Advanced off/on.
- `docs/operations/release-and-rollback.md`: pilot instructions "Home screen → Turn events",
  "Home screen → Crash reports", "Resume campaign → export", "Export all campaigns", "Import
  campaigns" (`:14-16`, `:61`, `:81`, `:90-91`).
- `docs/operations/observability.md`: Crash reports and Turn events "from the home screen"
  (`:265`, `:274`).
- `docs/design/storybook-theme.md:30` only lists OpenBook screens by name; no layout claims.
- `docs/decisions/ADR-013-simple-mode.md`: decision 4 (hiding by switch or null service),
  Consequences "The docs and the smoke checklists describe the simple path once the simple home
  (#435) lands" (`:71-72`), Follow-up list with #435 not yet "(done)" (`:99`).

## Code References

- `client/lib/main.dart:134` — `/settings` named route.
- `client/lib/main.dart:259-281` — `_openResume` passes all services and `advancedFeatures`.
- `client/lib/main.dart:283-291` — `_openCredits`.
- `client/lib/main.dart:293-297` — `ListenableBuilder` rebuild on the switch.
- `client/lib/main.dart:299-346` — `_buildHome`: actions list and Tools entries.
- `client/lib/main.dart:349-387` — `_MenuGrid`.
- `client/lib/main.dart:389-426` — `_ToolsMenu`.
- `client/lib/screens/conversation_page.dart:283` — connect banner pushes `/settings`.
- `client/lib/screens/resume_campaign_page.dart:110-113` — `advancedFeatures` field.
- `client/lib/screens/resume_campaign_page.dart:278-301` — `_delete` and `canExport`.
- `client/lib/screens/resume_campaign_page.dart:303-354` — page `build` (title, actions, empty text).
- `client/lib/screens/resume_campaign_page.dart:356-410` — `_tile` row actions and tap to play.
- `client/lib/screens/resume_campaign_page.dart:413-448` — `DeleteCampaignDialog`.
- `client/test/support/advanced_features.dart:8-9` — `withAdvancedFeatures()`.
- `client/test/main_menu_test.dart:13-20, 31-40` — label lists and seeded pump.
- `client/test/advanced_features_test.dart:299-368` — "carries the setting" group.
- `client/test/resume_campaign_page_test.dart:61-83, 297-349` — Advanced-off pass-through, delete group.
- `client/integration_test/first_launch_test.dart:121-124`, `client/integration_test/relaunch_test.dart:40-45`.

## Architecture Documentation

- Simple mode is a display switch (ADR-013 decision 4): the home passes `advancedFeatures` to the
  screens it opens; screens hide by that flag or by a null service. No code is removed.
- The home is the only live listener of `AdvancedFeaturesStore`; pushed screens receive the value
  at push time.
- Prior simple-mode tickets keep the Advanced-on path byte-for-byte and add the off path inside
  the same widget (#431 in `ConversationPage`, #432/#433 in creation/character setup).
- Full-app tests seed Advanced on via `withAdvancedFeatures()`; simple-mode tests use the
  default database.
- `tools/check.ps1` (no switches) runs pub get, format, analyze and `flutter test`;
  `-Release` additionally runs the desktop integration tests.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-11-issue-430-advanced-features-switch-plan.md` — decision 4:
  integration tests deliberately left unchanged for #435, which should "assert the simple home on
  first launch" or seed `AdvancedFeaturesStore.key` for relaunch; decision 7: `user-journeys.md`
  and the smoke checklists change with #435.
- `thoughts/shared/plans/2026-12-11-issue-431-simple-play-screen-plan.md:77-81, 354-361` — home
  and smoke checklists left to #435.
- `thoughts/shared/plans/2026-12-11-issue-434-key-before-campaign-plan.md:85, 378, 399, 405` —
  no change to Resume/home layout; revisit the smoke docs when #435 rewrites them.

## Related Research

- `thoughts/shared/research/2026-12-11-issue-430-advanced-features-switch-research.md`
- `thoughts/shared/research/2026-12-11-issue-431-simple-play-screen-research.md`
- `thoughts/shared/research/2026-12-11-issue-434-key-before-campaign-research.md`

## Open Questions

1. Should the campaign page's title (and its empty-list text) change with the home's
   **Continue** label in simple mode?
2. **Refresh campaigns** is in neither the keep list nor the hide list of the issue. Keep or hide?
3. With export hidden, should the Delete confirmation still say "To keep a copy, export it
   first."?
4. Where does **OpenRouter settings** sit in the simple Tools menu, relative to Credits and the
   checkbox?
5. Should the hiding be by the `advancedFeatures` flag inside `ResumeCampaignPage` or by the
   home passing null services?
6. Should `relaunch_test` run on the simple home (tap **Continue**) or seed Advanced on?
7. Which docs change, and how far (pilot instructions in release-and-rollback assume the full
   home)?
