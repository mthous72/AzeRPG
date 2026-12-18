# Issue 951: Settings screen replaces settings items in the Tools menu

Merge 2 of 7 under #938 (step 4 of #934). Builds on #937 (what's new, New
dots) and #950.

## Approach

- New `client/lib/screens/settings_page.dart`, opened from a Settings button
  on the home screen (key `home-settings`, next to Tools, in a `Wrap` so it
  fits a narrow phone). Left page: Theme, Mode (Advanced features switch,
  Start-up mode), Updates (Check for updates automatically, hidden on a build
  that does not check). Right page: the last five releases' lines.
- The page reads each store (listenables, ADR-019); the home screen keeps the
  setters, so save-failure messages are unchanged. Existing keys are kept:
  `theme-menu`, `theme-<mode>`, `startup-mode-menu`, `startup-mode-<mode>`,
  `advanced-features`, `automatic-updates`.
- `_ToolsMenu` keeps destinations and one-shot actions only (Providers,
  Characters, Starter quests, Back up, Restore, Check for updates, Crash
  reports, Turn events, Credits). What's new leaves it; `WhatsNewPage` becomes
  `WhatsNewReleases`, the right page of Settings.
- One name for the mode: the switch says "Off is Simple mode, on is Advanced
  mode", under a Mode heading with Start-up mode.
- New dots: `settings` on the home entry (cleared when Settings opens) and
  `settings-theme`, `settings-advanced-features`, `settings-startup-mode`,
  `settings-automatic-updates`, `settings-whats-new` inside the page (shown
  for the visit, cleared when it is left). All listed under `newDots`. The
  0.3.0 card is rewritten to five lines (tour and Map and places merged) and
  gains the Settings line.
- Docs that said Tools › Theme / Advanced features / Start-up mode / Check for
  updates automatically / What's new now say Settings.

## Tests updated (controls moved)

`advanced_features_test`, `automatic_update_check_test`, `startup_mode_test`,
`theme_choice_test`, `main_menu_test`, `whats_new_test`. New cases: Tools no
longer lists the moved items, Settings dots, Settings on a 320 px phone at
large text. A shared helper, `test/support/settings_screen.dart`, opens the
page without `pumpAndSettle` (the what's-new progress bar never ends under
the fake clock).
