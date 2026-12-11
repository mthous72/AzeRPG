# Simple Home Screen and Campaign List (#435) Implementation Plan

## Overview

With **Advanced features** off (the default, ADR-013), the home shows only **New campaign** and
**Continue**; the Tools menu shows **OpenRouter settings**, **Credits and licenses** and the
**Advanced features** checkbox; and the campaign list keeps tap to play and **Delete** (with its
confirmation) while hiding Import, Export all, Export, Outline, Journal and Restore snapshot. With
Advanced on, both screens are exactly as today. The bookshelf look (`ClosedBooks`, `OpenBook`)
does not change. GitHub issue #435, epic #440.

## Current State Analysis

See `thoughts/shared/research/2026-12-11-issue-435-simple-home-research.md`.

- `CampaignsPage._buildHome` (`client/lib/main.dart:299-346`) builds a fixed list of four buttons
  and a fixed Tools list (Crash reports, Turn events, Credits and licenses). It already rebuilds
  when the switch changes (`main.dart:293-297`) and has `advanced` in scope (`:300`).
- `ResumeCampaignPage` (`client/lib/screens/resume_campaign_page.dart`) already receives
  `advancedFeatures` (`:55`, `:110-113`) but only forwards it to the play screen (`:410`). Its
  controls are gated by nullable services, except Restore snapshot, which is unconditional
  (`:380-386`). The Delete dialog's export hint follows `widget.porter != null` (`:283-284`).
- Tests of today's home already seed Advanced on (`withAdvancedFeatures()`), so they keep passing.
  Three places tap or find the literal `'Resume campaign'` on an unseeded (simple) home and will
  break: `client/test/advanced_features_test.dart:334`, `client/integration_test/first_launch_test.dart:124`,
  `client/integration_test/relaunch_test.dart:43`.

## Desired End State

- Advanced off, home: two filled buttons, **New campaign** and **Continue**, on the same closed
  books; Tools: **OpenRouter settings**, **Credits and licenses**, **Advanced features**.
- Advanced off, campaign list (title **Continue**): app bar has **Refresh campaigns** only; each
  row has **Delete `<title>`** only and opens the play screen on tap; the Delete dialog does not
  suggest exporting.
- Advanced on: home, Tools and campaign list identical to today (labels, order, tooltips, dialog
  text).
- Ticking or unticking Advanced features changes the home at once (existing listener).
- Verified by new widget tests in both modes, the updated integration tests, and
  `pwsh -NoProfile -File tools/check.ps1` passing.

### Key Discoveries:
- `_MenuGrid` (`main.dart:349-387`) already lays out any number of buttons, one or two columns,
  48 px minimum — two buttons need no layout change.
- `_ToolsMenu` (`main.dart:389-426`) takes `(label, callback)` entries and always appends the
  checkbox — the simple list is just a different `entries` value.
- `/settings` is a named route (`main.dart:134`), also used by the play screen's connect banner
  (`conversation_page.dart:283`), so moving the button into Tools changes no route.
- Restore snapshot has no service gate (`resume_campaign_page.dart:380-386`), so hiding must use
  the `advancedFeatures` flag, not a null service.

## What We're NOT Doing

- No change to the Advanced-on home, Tools menu, campaign list or Delete dialog.
- No change to `ClosedBooks`, `OpenBook`, `_MenuGrid` layout, theme or art.
- No change to New campaign or the #434 key step, the play screen (#431), or creation (#432/#433).
- No new screens; Campaign settings, Crash reports, Turn events, import/export, outline, journal
  and snapshot restore stay in the code and come back with Advanced on.
- No removal of services passed to `ResumeCampaignPage` or `ConversationPage` (memory keeps
  running, #437).
- No release-notes text (owned by the release, per ADR-013).

## Implementation Approach

Hide by the existing `advancedFeatures` flag inside the two widgets (ADR-013 decision 4), with
the Advanced-on branch kept literally as today. Phase 1 changes code and widget tests; Phase 2
updates the integration tests and the docs that describe the home. Before editing, the
implementer reads the Motz SOPs named in `CLAUDE.md` (Standards Index, Development Best Practices,
UI Standards) and flags any conflict with this Flutter codebase's conventions in the PR.

## Phase 1: Simple home, Tools menu and campaign list

### Overview
Branch the home's buttons and Tools entries, and the campaign list's controls, on
`advancedFeatures`; cover both modes with widget tests.

### Changes Required:

#### 1. Home and Tools menu
**File**: `client/lib/main.dart`
**Changes**: In `_buildHome`, keep New campaign; give the resume button a stable key and a
mode-dependent label; include Campaign settings and OpenRouter settings only when `advanced`;
pick the Tools entries by mode. Nothing else changes.

```dart
final actions = [
  FilledButton.icon(/* New campaign, unchanged */),
  FilledButton.icon(
    key: const Key('home-continue'),
    onPressed: () => _openResume(context),
    icon: const Icon(Icons.bookmark_outline),
    label: Text(advanced ? 'Resume campaign' : 'Continue'),
  ),
  if (advanced) ...[
    OutlinedButton.icon(/* Campaign settings, unchanged */),
    OutlinedButton.icon(/* OpenRouter settings, unchanged */),
  ],
];
// ...
_ToolsMenu(
  // Credits stays in both modes: the SRD 5.2.1 CC-BY and font licenses
  // require attribution (#435).
  entries: advanced
      ? [
          ('Crash reports', () => _openCrashReports(context)),
          ('Turn events', () => _openTurnEvents(context)),
          ('Credits and licenses', () => _openCredits(context)),
        ]
      : [
          ('OpenRouter settings',
              () => Navigator.of(context).pushNamed('/settings')),
          ('Credits and licenses', () => _openCredits(context)),
        ],
  advanced: advanced,
  onAdvancedChanged: _setAdvancedFeatures,
),
```

Update the `_ToolsMenu` doc comment to say it also holds OpenRouter settings in simple mode.

#### 2. Campaign list
**File**: `client/lib/screens/resume_campaign_page.dart`
**Changes**:
- In `build`: `final advanced = widget.advancedFeatures;` and
  `final portable = widget.porter != null && advanced;` (drives Import, Export all, the empty-list
  import hint and the Delete dialog's export hint). Title `advanced ? 'Resume campaign' : 'Continue'`.
  Refresh campaigns stays in both modes.
- In `_tile`: Export `if (portable)`; Outline `if (widget.outlines case final outlines? when
  advancedFeatures)`; Journal likewise; Restore snapshot `if (widget.advancedFeatures)`; Delete
  and `onTap` unchanged.
- In `_delete`: `canExport: widget.porter != null && widget.advancedFeatures`.
- Update the `advancedFeatures` doc comment (`:110-113`) to list what simple mode hides (#435).

#### 3. Widget tests
**File**: `client/test/main_menu_test.dart`
**Changes**: Keep every existing test (seeded on). Add a `group('CampaignsPage, Advanced off')`
with a `_pumpMenu(..., advanced: false)` variant (`AzeRpgApp(localDatabase: MemoryDatabase())`):
- at each of the six `_sizes`: exactly `New campaign` and `Continue` plus `Tools` are 48-pixel
  on-screen buttons; `Resume campaign`, `Campaign settings`, `OpenRouter settings` find nothing;
- large text (scale 2, phone) scrolls the card, not the screen;
- Tools shows `OpenRouter settings`, `Credits and licenses`, `Advanced features`, and not
  `Crash reports` or `Turn events`;
- Tools › OpenRouter settings opens `OpenRouterSettingsPage`;
- Tools › Credits and licenses opens `CreditsPage` with the version (same assertions as today's
  test);
- ticking Advanced features brings back the four buttons and today's Tools entries; unticking
  returns to the simple home.

**File**: `client/test/advanced_features_test.dart`
**Changes**: The `resume` helper taps `find.byKey(const Key('home-continue'))` instead of the
literal `'Resume campaign'`, so it works in both modes.

**File**: `client/test/resume_campaign_page_test.dart`
**Changes**: Add `group('Advanced off (#435)')` building the page with every service (porter,
deleter, outlines, journal) and `advancedFeatures: false`:
- title `Continue`; `Refresh campaigns` present; `Import campaigns` and `Export all campaigns`
  absent;
- a row has `Delete <title>` and no `Export <title>`, `Outline of <title>`, `Journal of <title>`
  or `Restore snapshot`;
- Delete asks first, the dialog has no "To keep a copy, export it first.", Cancel keeps the
  campaign and Delete removes it and shows `Deleted "…".`;
- tapping a row opens `ConversationPage` (the existing #430 pass-through test stays);
- an empty list says "No saved campaigns found." with no import hint;
- a phone (412×915) at text scale 2 shows the rows with no overflow exception.
Existing tests (default `advancedFeatures: true`) are unchanged and pin the Advanced-on screen.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes (format, analyze, all widget tests): `pwsh -NoProfile -File tools/check.ps1`
- [x] New simple-mode tests in `main_menu_test.dart` and `resume_campaign_page_test.dart` pass, and
      all existing seeded-on tests pass unchanged.

#### Manual Verification:
- [ ] On a fresh install (desktop debug build), the home shows only New campaign and Continue on
      the closed books, at a wide window and at a phone-sized window.
- [ ] Tools › OpenRouter settings opens the key page; Tools › Credits and licenses shows the SRD
      and font licenses.
- [ ] Continue lists campaigns with only Delete per row; tapping a row plays it.
- [ ] Ticking Advanced features restores today's home, Tools menu and campaign list.

**Implementation Note**: After completing this phase and all automated verification passes, pause
here for manual confirmation from the human that the manual testing was successful before
proceeding to the next phase.

---

## Phase 2: Integration tests and docs

### Overview
Make the desktop smoke assert the simple home, and make the docs describe the simple home and
campaign list (as #430's plan deferred to #435).

### Changes Required:

#### 1. Integration tests
**File**: `client/integration_test/first_launch_test.dart`
**Changes**: After pumping `AzeRpgApp(localDatabase: database)`, expect `New campaign` and
`Continue` (one each) and `Resume campaign`, `Campaign settings`, `OpenRouter settings` to find
nothing — the fresh-install simple home.

**File**: `client/integration_test/relaunch_test.dart`
**Changes**: Tap `Continue` instead of `Resume campaign`, then find the smoke campaign and its
`Delete <title>` tooltip. The rest (API-level recovery, snapshots, restore) is unchanged.

#### 2. Product and platform docs
**File**: `docs/product/user-journeys.md`
**Changes**: Add "## Continue a campaign (Advanced features off)": **Continue** on the home lists
the campaigns; tap one to play; **Delete** asks first and is permanent. Mark "Recover a campaign"
as Advanced features on (it uses the journal and Restore snapshot), and its Delete paragraph as
applying in both modes.

**File**: `docs/platform-support.md`
**Changes**:
- `### Advanced features`: add a bullet for the home (New campaign and Continue; Tools holds
  OpenRouter settings, Credits and licenses and Advanced features; Campaign settings, Crash
  reports and Turn events hidden) and for **Continue** (tap to play and Delete only); change "the
  others follow in #432, #434–#436" to reflect #432–#435 done and #436 to come.
- Offline smoke checklist: add a lead-in before step 1 — check the simple home and Tools menu,
  then tick **Tools › Advanced features** (the numbered steps use the full app, so the integration
  test step numbers stay valid); step 5 adds "Advanced features is still ticked"; step 9 becomes
  "Untick Advanced features: the home shows only New campaign and Continue, Continue shows each
  campaign with Delete only, and Tools still has Credits and licenses."
- Integration-test description (`:799-806`): first launch checks the simple home; relaunch opens
  **Continue**.

**File**: `docs/android-device-smoke.md`
**Changes**: Step 4 marked "(Advanced on)"; steps 5 and 11 say OpenRouter settings is under
**Tools** with Advanced off (on the home with it on); steps 7 and 11 say **Continue** (Advanced
off) or **Resume campaign** (on).

**File**: `README.md`
**Changes**: `:17` OpenRouter settings "under **Tools** on the home screen (on the home screen
itself with Advanced features on)"; `:68` and `:137` Crash reports and Turn events are "under
**Tools** with Advanced features on"; `:130` "from **New campaign** or **Continue** (**Resume
campaign** with Advanced features on)".

**File**: `docs/operations/release-and-rollback.md`
**Changes**: The pilot instructions at `:14-16`, `:61`, `:81` and `:90-91` start with "Tick
**Tools › Advanced features**" where they need Crash reports, Turn events, export or import;
`:81` accepts **Continue**; `:91` says OpenRouter settings is under Tools.

**File**: `docs/operations/observability.md`
**Changes**: `:265`, `:274` — Crash reports and Turn events open "from **Tools** on the home
screen, with Advanced features on".

**File**: `docs/decisions/ADR-013-simple-mode.md`
**Changes**: Follow-up list marks #435 "(done)" with a one-line summary (home: New campaign and
Continue; Tools: OpenRouter settings, Credits and licenses, Advanced features; Continue: tap to
play and Delete). Add a Consequences bullet: Credits and licenses is shown in both modes because
the SRD 5.2.1 CC-BY and the font licenses require attribution.

### Success Criteria:

#### Automated Verification:
- [x] Quality gate passes: `pwsh -NoProfile -File tools/check.ps1`
- [x] No doc still says Crash reports, Turn events or Campaign settings are reachable without
      Advanced features: `rg -n "home screen" README.md docs` reviewed.
- [x] Desktop integration tests pass (they run under `pwsh -NoProfile -File tools/check.ps1 -Release`,
      or directly `cd client; flutter test integration_test -d windows`).

#### Manual Verification:
- [ ] The updated offline smoke checklist can be followed step by step on a fresh install.
- [ ] The user journeys read correctly for a pilot with Advanced off.

**Implementation Note**: After completing this phase and all automated verification passes, pause
here for manual confirmation from the human.

---

## Testing Strategy

### Unit / Widget Tests:
- Home, both modes: exact button set, 48 px targets at six sizes, large-text scrolling, Tools
  entries, OpenRouter settings and Credits reachable, live toggle.
- Campaign list, both modes: app-bar actions, row actions, Delete confirm/cancel without export
  hint in simple mode, tap to play, empty text, phone at large text.
- Existing seeded-on tests and direct-page tests (default `advancedFeatures: true`) pin today's
  full app.

### Integration Tests:
- First launch shows the simple home; relaunch continues the campaign through **Continue**.

### Manual Testing Steps:
1. Fresh install: home shows New campaign and Continue only; Tools has OpenRouter settings,
   Credits and licenses, Advanced features.
2. Create a campaign, go back, Continue: the row has only Delete; tap plays it.
3. Delete a campaign: the dialog asks, does not mention export, and the campaign is gone.
4. Tick Advanced features: today's home, Tools and campaign list return, with everything saved.

## Performance Considerations

None: only which widgets are built changes.

## Migration Notes

None. The setting and data are unchanged; upgrading players already start in simple mode (#430).

## References

- Issue: https://github.com/mthous72/AzeRPG/issues/435 (epic #440)
- Research: `thoughts/shared/research/2026-12-11-issue-435-simple-home-research.md`
- Switch: `thoughts/shared/plans/2026-12-11-issue-430-advanced-features-switch-plan.md` (decisions 4 and 7)
- ADR: `docs/decisions/ADR-013-simple-mode.md`
- Similar pattern: `client/lib/screens/conversation_page.dart` simple play screen (#431)

## Decisions Made Autonomously

1. **Q:** Campaign page title in simple mode? **Choice:** **Continue** (Advanced on: **Resume
   campaign**); empty text stays "No saved campaigns found." **Rationale:** each home button opens
   a page titled with its label; no new copy. **Revisit if:** pilots find it unclear ("Your
   campaigns").
2. **Q:** Keep **Refresh campaigns**? **Choice:** Yes, both modes. **Rationale:** the issue's hide
   list omits it; it is the only retry after the cached-list fallback. **Revisit if:** #439 finds
   it unused.
3. **Q:** Delete dialog's export hint with export hidden? **Choice:** Shown only when a porter is
   given and Advanced is on. **Rationale:** it would point at a hidden control. **Revisit if:**
   export returns to simple mode.
4. **Q:** Simple Tools order? **Choice:** OpenRouter settings, Credits and licenses, Advanced
   features (last, per #430). **Rationale:** changing the key is the most-needed item.
   **Revisit if:** the key moves to a settings page.
5. **Q:** Hide by flag or null services? **Choice:** By `advancedFeatures` inside `CampaignsPage`
   and `ResumeCampaignPage`; all services still passed. **Rationale:** Restore snapshot has no
   service gate, and nulling outlines/journal would strip them from the play screen too.
   **Revisit if:** simple play should drop those services.
6. **Q:** Tests across modes; `relaunch_test` mode? **Choice:** `Key('home-continue')` on the
   button for `advanced_features_test`; both integration tests use the simple home (first launch
   asserts it, relaunch taps **Continue**). **Rationale:** the fresh-install smoke should match
   what players see (#430 decision 4). **Revisit if:** the smoke needs full-app UI; then seed
   `AdvancedFeaturesStore.key`.
7. **Q:** Which docs? **Choice:** user-journeys, platform-support (Advanced section, smoke
   checklist via a lead-in that ticks Advanced so step numbers stay, integration-test text),
   android-device-smoke, README, release-and-rollback, observability, ADR-013; not
   storybook-theme. **Rationale:** every doc placing a now-hidden control on the home or list.
   **Revisit if:** #438/#439 rewrite the checklists.
8. **Q:** Layout change for two buttons? **Choice:** None; `_MenuGrid` handles it. **Rationale:**
   same bookshelf look; size tests confirm 48 px targets. **Revisit if:** manual review finds it
   unbalanced.
