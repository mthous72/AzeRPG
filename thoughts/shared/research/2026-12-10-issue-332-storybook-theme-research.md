---
date: 2026-12-10T09:51:51-05:00
researcher: mhouston-motzengineering
git_commit: 2dda108b9424e01838ea34de3305e445eb659ae4
branch: feat/issue-332-storybook-theme
repository: AzeRPG
topic: "ISSUE-332: storybook theme: parchment colors and bundled serif fonts"
tags: [research, codebase, theme, fonts, assets, pubspec, material-app, m7, widget-tests]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: ISSUE-332 — storybook theme: parchment colors and bundled serif fonts

**Date**: 2026-12-10T09:51:51-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 2dda108 (main after PR #366, M7 storybook source art)
**Branch**: feat/issue-332-storybook-theme
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

GitHub issue #332 (milestone M7 — Pretty UI): replace the indigo seed theme with
a storybook theme (full parchment `ColorScheme`, WCAG AA contrast), bundle two
OFL serif fonts under `client/assets/fonts/` (under about 1 MB together, licenses
in a credits file), keep theme tokens in one theme file, add a "candlelight"
dark theme that follows the system setting, and give both `MaterialApp`s
(`AzeRpgApp`, `StartupErrorApp`) the theme. Existing screens and widget tests
keep working.

This document maps what exists today: where the theme is defined and read, what
`pubspec.yaml` and `client/assets/` hold, how the two apps are built, which
tests touch the theme, how checks run locally, and what M7 docs say.

Paths are relative to the repository root. `lib/…` and `test/…` mean
`client/lib/…` and `client/test/…`.

## Summary

- **One theme definition, two uses.** `appTheme()` at `client/lib/main.dart:26-27`
  returns `ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true)`. It is
  called only at `main.dart:71` (`StartupErrorApp`) and `main.dart:127`
  (`AzeRpgApp`). Neither `MaterialApp` sets `darkTheme` or `themeMode`. There is
  no `lib/theme/` directory.
- **Screens already read the theme, not literals.** Outside `main.dart`, `lib`
  has no `Colors.`, no `Color(`, no `fontFamily`, no `fontSize`, and no
  `ThemeData`. Screens use `Theme.of(context).textTheme.*` (about 45 places) and
  `colorScheme.{error, tertiary, onSurfaceVariant, secondaryContainer}`. Four
  `TextStyle(color: …)` calls take their color from the color scheme. Margins
  are literal `EdgeInsets` (16, 12, 24, 8). No screen sets a corner radius.
- **The art is in the repository but not in the build.** `client/assets/images/book/`
  holds 51 tracked WebPs (17 pieces at 1x, 2.0x, 3.0x; 2,894,782 bytes).
  `client/pubspec.yaml`'s `flutter:` section is only `uses-material-design: true`:
  no `assets:` and no `fonts:`. No Dart code loads an asset. There is no
  `client/assets/fonts/` and no font file (`.ttf`, `.otf`, `.woff*`) anywhere in
  the repository.
- **No test asserts on theme, color or font.** Three tests pump `AzeRpgApp` and
  two pump `StartupErrorApp`; they check text and keys only. About 90 other
  `pumpWidget` calls wrap a page in a bare `MaterialApp(home: …)` and so never
  see `appTheme()`. There are no golden tests and no `flutter_test_config.dart`.
- **Credits and tooling.** Art credits are a section of `docs/art/README.md`
  (lines 38-44). There is no separate credits or license file. Checks run with
  `pwsh tools/check.ps1`. This machine reached github.com, fonts.google.com and
  raw.githubusercontent.com (HTTP 200). Python has Pillow but not `fontTools`.

## Detailed Findings

### 1. `appTheme()` and the two `MaterialApp`s (`client/lib/main.dart`)

- Line 3: the file imports `package:material_ui/material_ui.dart`, not
  `package:flutter/material.dart`. All 64 Material imports in `lib`, `test` and
  `integration_test` use `material_ui` (`pubspec.yaml:20`, `material_ui: ^1.13.0`,
  locked at 1.13.0). `material_ui` is the Flutter team's Material library as a
  package (`flutter: ">=3.47.0"`). It exports `ThemeData`, `ColorScheme`,
  `Colors`, `MaterialApp` and so on under the same names.
- Lines 25-27: `appTheme()` with the doc comment "The theme shared by the app
  and its startup error screen." It is a top-level function with no parameters.
- `startApp()` (31-46) opens `LocalDatabase`. On failure it runs
  `StartupErrorApp(onRetry: startApp, newerData: …)`. Otherwise it builds
  `AppServices.configured`, installs `CrashReporter`, and runs `AzeRpgApp`.
- `StartupErrorApp` (49-97), a `StatelessWidget`:
  `MaterialApp(title: appTitle, theme: appTheme(), home: Scaffold(...))`. The
  body is an `AppBar`, a centered `Padding(EdgeInsets.all(24))`, a `Text` with
  `Key('startup-error')`, and a `FilledButton` "Try again".
- `AzeRpgApp` (99-135), a `StatefulWidget`:
  `MaterialApp(title: appTitle, theme: appTheme(), home: CampaignsPage(...), routes: {'/campaigns', '/settings'})`.
- Neither app passes `darkTheme`, `themeMode`, `highContrastTheme`, `builder`
  or localization settings. With only `theme` set, `MaterialApp` shows the
  light theme whatever the system brightness is.
- `CampaignsPage` (137-263) is the home screen: an `AppBar` and a column of
  `FilledButton`, `OutlinedButton` and `TextButton` with `SizedBox(height: 12)`
  gaps. It has no styling of its own.
- Other pages are pushed with `MaterialPageRoute` and inherit the app theme.
  No page wraps itself in a `Theme` widget.

### 2. Theme, color and font use across `client/lib`

Grep results over `client/lib` (the `engine/` folder has no UI and no matches):

| Pattern | Matches |
| --- | --- |
| `appTheme` | `main.dart:26,71,127` only |
| `ThemeData`, `ColorScheme(` , `colorSchemeSeed` | `main.dart:27` only |
| `Colors.` | `main.dart:27` (`Colors.indigo`) only |
| `Color(`, `Color.from…` | none |
| `fontFamily`, `fontSize`, `fontWeight` | none |
| `darkTheme`, `themeMode`, `Brightness`, `platformBrightness` | none |
| `BorderRadius`, `Radius.`, `BoxDecoration`, `Border.all` | none |
| `Image.asset`, `AssetImage`, `rootBundle` | none |
| `LicenseRegistry`, `showLicensePage`, `AboutDialog` | none |

**`TextStyle(` (4 uses, all color-only, all from the scheme)**
- `lib/screens/character_card_editor_view.dart:171`: `TextStyle(color: colors.onSurfaceVariant)`
- `lib/screens/widgets/messages.dart:24`: `TextStyle(color: Theme.of(context).colorScheme.error)`
- `lib/screens/widgets/model_picker.dart:353`: `TextStyle(color: color)` (from `colorScheme`, line 320)
- `lib/screens/widgets/model_picker.dart:392`: `TextStyle(color: theme.colorScheme.error)`

**One font-style override**
- `lib/screens/conversation_page.dart:460-463`: a `textTheme` style with
  `.copyWith(fontStyle: FontStyle.italic)`. This is the only italic request in
  `lib`.

**`colorScheme` roles read by screens**
- `error`: `messages.dart:24`, `model_picker.dart:386,392`
- `tertiary`: `widgets/director_mode.dart:65,70`
- `onSurfaceVariant`: `character_card_editor_view.dart:171` (via `colors`, line 125; also read at 349)
- `secondaryContainer`: `snapshot_restore_page.dart:123`
- `model_picker.dart:320` reads `colorScheme` for the label color at 353.

**`textTheme` roles read by screens**
- `bodySmall` (most common): `campaign_cast_page.dart:221`, `conversation_page.dart:482,600`,
  `crash_reports_page.dart:92`, `journal_page.dart:181`, `npc_state_page.dart:114`,
  `outline_review_page.dart:401,417`, `resume_campaign_page.dart:415,429`,
  `turn_events_page.dart:121`, `widgets/campaign_type_choice.dart:47`,
  `widgets/content_limits_editor.dart:49`, `widgets/director_mode.dart:35`,
  `widgets/model_picker.dart:127,250,378`, `widgets/play_style_choice.dart:44`
- `bodyMedium`: `campaign_cast_page.dart:184`, `campaign_settings_page.dart:149`, `director_mode.dart:69`
- `titleSmall`: `director_mode.dart:30`, `resume_campaign_page.dart:410`
- `titleMedium`: `character_card_editor_view.dart:68`, `journal_page.dart:150,159`,
  `npc_state_page.dart:153`, `outline_review_page.dart:474,497`
- `titleLarge`: `outline_review_page.dart:488`, `model_picker.dart:232`
- `headlineSmall`: `npc_state_page.dart:111`
- Everything else (app bar titles, buttons, list tiles, text fields, dialogs,
  chips, snack bars) uses the Material component defaults from `ThemeData`.

**Margins and elevation (literals)**
- `EdgeInsets.all(16)` ×14, `all(12)` ×8, `all(24)` ×6, `all(8)` ×1, plus
  `symmetric`, `only` and four `fromLTRB` uses with 8, 12 and 16.
- `lib/screens/character_setup_page.dart:300`: `elevation: 3`, the only literal
  elevation.
- No shared spacing or radius constants exist.

### 3. `pubspec.yaml` and `client/assets/`

**`client/pubspec.yaml`** (34 lines)
- `environment`: `sdk: ">=3.5.0 <4.0.0"`, `flutter: ">=3.47.0"`.
- Dependencies: `flutter_secure_storage`, `http`, `file_picker`, `path`,
  `path_provider`, `sqflite`, `sqflite_common_ffi`, `material_ui`, `archive`,
  `crypto`. No `google_fonts` or other font package.
- Lines 32-33, the whole `flutter:` section:
  ```yaml
  flutter:
    uses-material-design: true
  ```
  There is no `assets:` list and no `fonts:` list.

**`client/assets/`**
- Only `client/assets/images/book/`, with subfolders `2.0x/` and `3.0x/`. 51
  files are tracked in git, 2,894,782 bytes in total (about 2.9 MB).
- The 17 pieces: `campaign-brown`, `campaign-green`, `cover-oxblood`,
  `cover-oxblood-closed`, `desk-walnut`, `frame-{nw,ne,sw,se,north,south,west,east}`,
  `page-fill`, `spine`, `spine-top`, `spine-bottom` (all `.webp`).
- They were added by commits 0ef437a, 58ef286, 6054920 and 41b4473 (PR #366
  and earlier). `pubspec.yaml` was not changed by those commits, so the files
  are not declared as assets and are not in any build.
- No `client/assets/fonts/` directory. `git ls-files` has no `.ttf`, `.otf`,
  `.woff` or `.woff2` file.
- `.gitattributes` sets only LF endings for `*.sh` and `tools/git-hooks/*`.
  `.gitignore` has no rule that covers `client/assets/`.

**Art docs and tools**
- `docs/art/README.md` lists each piece and how to place it. Line 18 addresses
  this issue: "For #332, use the same WebPs in candlelight mode. Apply the
  theme's dark brown tint to the desk and border, use a dim parchment surface
  for the reading area, and check text and control contrast with the chosen
  theme colors."
- Line 16 gives the #335 frame insets (40 logical pixels at the outer sides, 34
  top and bottom, 26 for the spine) "then add the screen's usual content margin".
- Lines 38-44, **"Art credits"**: the art was generated with OpenAI Image
  Generation in Codex on 2026-12-10, with the rights source linked. This is the
  only credits text in the repository. No `CREDITS`, `LICENSE`, `NOTICE` or
  `licenses` file is tracked.
- `docs/art/concepts/` holds four concept PNGs. `docs/art/source/` holds four
  source PNGs and `slices.json`.
- `tools/art/build_storybook_assets.py` (Pillow) writes the WebPs to
  `client/assets/images/book`. `prepare_storybook_masters.py`,
  `preview_storybook.py` and `preview_texture.py` are its helpers. Nothing in
  `tools/` handles fonts.

### 4. Tests that touch the apps or the theme

**Tests that pump the real apps** (and so build `appTheme()`):
- `test/standalone_smoke_test.dart:8,18`: `AzeRpgApp(localDatabase: MemoryDatabase())`;
  checks home-screen button text.
- `test/app_services_test.dart:67`: `AzeRpgApp(services: services)`; checks
  `CampaignsPage.services`.
- `test/client_robustness_test.dart:215`: `StartupErrorApp(onRetry: …)`; checks
  `Key('startup-error')` and taps "Try again".
- `test/newer_database_test.dart:72`: `StartupErrorApp(newerData: true)`; checks
  the message text.
- `integration_test/first_launch_test.dart:114` and
  `integration_test/relaunch_test.dart:38`: `AzeRpgApp(localDatabase: database)`
  (run by `check.ps1 -Release` on Windows only).

**Theme assertions**
- A grep of `test/` and `integration_test/` for `Theme`, `colorScheme`,
  `ColorScheme`, `Colors.`, `Color(`, `fontFamily`, `TextStyle`, `fontSize`,
  `Brightness`, `appTheme` and `matchesGoldenFile` finds nothing about the
  visual theme. (The only "theme" hits are content-limit "avoided themes".)
- No test sets `platformBrightness` or a text scale.

**How the other widget tests build pages**
- About 90 `pumpWidget(MaterialApp(home: SomePage(...)))` calls across 40 test
  files. They use the default `ThemeData()` from `material_ui`, not `appTheme()`.
- Several set a tall surface to avoid scrolling: `tester.view.physicalSize`
  with `devicePixelRatio = 1` (`campaign_model_settings_test.dart:204`,
  `campaign_settings_page_test.dart:192`, `campaign_settings_randomizer_test.dart:154`,
  `card_repair_test.dart:286`, `character_card_editor_test.dart:247`,
  `model_picker_test.dart:37,177`) or `tester.binding.setSurfaceSize`
  (`director_mode_test.dart:201,280`, `journal_test.dart:418`).
- There is no `test/flutter_test_config.dart` and no font loading in tests.
  `flutter test` therefore renders text with the test framework's built-in test
  font, whatever `fontFamily` the theme names.
- Shared helpers are in `test/support/` (`fakes.dart`, `memory_database.dart`
  and others). None builds a `MaterialApp` or a theme.

### 5. Running checks locally

- `tools/check.ps1` (PowerShell 7). With no switches it runs, inside `client/`:
  `flutter pub get`, `dart format --output=none --set-exit-if-changed .`,
  `flutter analyze`, `flutter test --reporter failures-only` (lines 135-149).
  It stops at the first failure and prints a table.
- On a pass with a clean tree it writes the tree hash to a stamp in the git
  dir, which `tools/git-hooks/pre-push` uses to skip a repeat run.
- `-Release` builds Windows (zip and Inno Setup installer), runs the Windows
  integration tests, builds the Android APK, and builds Linux in WSL, from a
  commit in the worktree `C:\azerpg-build`. Uncommitted changes are not built.
- `client/analysis_options.yaml` includes `package:flutter_lints/flutter.yaml`.
- GitHub Actions is off (`README.md:93-114`, `CONTRIBUTING.md`). The workflows
  in `.github/workflows/` (`quality.yml`, `build-apk.yml`, `desktop-builds.yml`)
  are kept for reference.
- Installed here: Flutter 3.50.2 stable, Dart 3.14.2.
- `tools/windows_installer.iss:61` has a comment about dropping old assets on
  upgrade. Neither it nor `tools/build_linux.sh` names fonts or asset folders;
  packaging takes whatever `flutter build` emits.

### 6. M7 docs, ADRs and design docs

- `docs/roadmap.md:31-33`, **M7 — Pretty UI**: "a parchment theme with bundled
  serif fonts, book art, an open-book frame for every screen, a main menu of
  closed books, and book transitions between screens."
- `docs/roadmap.md:48`, M7 order: theme (#332), open-book frame (#335), play
  screen (#339), main menu (#337), the remaining screens (#340), then
  transitions (#338). Art polish is #363. Performance is measured again after
  M7 (#362). Line 49: the M8 Places list (#349) and map view (#350) need the
  frame and the theme.
- `docs/decisions/ADR-010-standalone-distributions.md`: "Each app ships with
  everything it needs to play". The only network services are OpenRouter and
  the one-time SX-5 download. Distributions are Android, Windows and Linux
  (macOS deprecated, web dropped). The ADR does not mention fonts.
- `docs/design/ux-principles.md` (12 lines): ten principles, including "The
  mobile layout is conversation-first". Nothing about colors or type.
- `docs/design/future-map-and-avatar-ui.md` has no theme, font or color content.
- There is no ADR for M7 or the storybook look. ADRs run 001 to 010.
- `.agents/skills/azerpg-development/SKILL.md`: for UI changes, "include"
  loading, streaming, offline, retry and error states, Android layout
  behavior, accessibility and widget tests.
- `CONTRIBUTING.md`: update documentation for public behavior or architectural
  decisions; say in the pull request what `check.ps1` ran.

### 7. Fonts: what is present and what a later phase would need

- **In the repository:** no font files, no `fonts:` section, no font package,
  no font license text.
- **Material icons:** `uses-material-design: true` bundles the Material icon
  font. That is the only font the build carries today. Text uses each
  platform's default Material typeface.
- **Network from this machine (read-only checks, nothing downloaded):**
  `https://github.com`, `https://fonts.google.com` and
  `https://raw.githubusercontent.com/google/fonts/main/README.md` each returned
  HTTP 200 to a `HEAD` request on 2026-12-10.
- **Tools on this machine:** Python at `C:\Python314` with Pillow 12.1.1.
  `fontTools` (and its `pyftsubset`) is **not** installed, so no font
  subsetting tool is present.
- **What a later phase would need to obtain:** the chosen font files (static
  `.ttf`/`.otf` per weight and style, or variable fonts) and each font's
  `OFL.txt`; a place for them under `client/assets/fonts/`; a `fonts:` entry in
  `pubspec.yaml`; and license text recorded in a credits file. The one italic
  use (`conversation_page.dart:460-463`) and the weights Material 3's default
  text theme asks for (regular 400 and medium 500) are the styles the current
  screens request.
- Related issues named by #332: #333 (art, 3 MB budget; the art on disk is
  2.9 MB), #371 (shows font licenses in the app), #335 (frame).

## Code References

- `client/lib/main.dart:3`: `material_ui` import
- `client/lib/main.dart:25-27`: `appTheme()`
- `client/lib/main.dart:49-97`: `StartupErrorApp`, `MaterialApp` at 69-71
- `client/lib/main.dart:99-135`: `AzeRpgApp`, `MaterialApp` at 125-133
- `client/lib/main.dart:137-263`: `CampaignsPage` (home screen)
- `client/pubspec.yaml:20,32-33`: `material_ui`; the `flutter:` section
- `client/lib/screens/conversation_page.dart:460-463`: the italic style
- `client/lib/screens/snapshot_restore_page.dart:123`: `secondaryContainer`
- `client/lib/screens/widgets/director_mode.dart:60-70`: `tertiary`
- `client/lib/screens/widgets/messages.dart:24`: `error` text
- `client/lib/screens/widgets/model_picker.dart:320-392`: scheme colors for labels and the expensive flag
- `client/lib/screens/character_card_editor_view.dart:125,171,349`: `onSurfaceVariant`
- `client/lib/screens/character_setup_page.dart:300`: `elevation: 3`
- `client/test/standalone_smoke_test.dart:8,18`, `client/test/app_services_test.dart:67`: `AzeRpgApp` tests
- `client/test/client_robustness_test.dart:213-222`, `client/test/newer_database_test.dart:70-80`: `StartupErrorApp` tests
- `client/integration_test/first_launch_test.dart:114`, `relaunch_test.dart:38`: `AzeRpgApp`
- `tools/check.ps1:135-149`: the quality gate
- `docs/art/README.md:16,18,38-44`: frame insets, the #332 note, art credits
- `docs/roadmap.md:31-33,48-49`: M7 scope and order
- `docs/decisions/ADR-010-standalone-distributions.md:16-19`: standalone rule
- `tools/art/build_storybook_assets.py:8-10`: art output path

## Architecture Documentation

- The client's UI lives in `client/lib/main.dart`, `client/lib/screens/` and
  `client/lib/screens/widgets/`. `client/lib/services/` and `client/lib/engine/`
  have no widgets.
- Theming is one function in `main.dart`. Screens rely on `Theme.of(context)`
  and Material component defaults. Because no screen hard-codes a color or a
  font, a `ThemeData` change reaches every screen that is under the app's
  `MaterialApp`.
- Spacing is by literal `EdgeInsets` per widget. There are no shared layout
  constants.
- Widget tests build pages under their own bare `MaterialApp`, so page tests do
  not depend on `appTheme()`. Only the five app-level tests and two integration
  tests construct it.
- Art assets follow Flutter's resolution-variant layout (`name.webp`,
  `2.0x/name.webp`, `3.0x/name.webp`) and are rebuilt by a Python script from
  sources under `docs/art/source/`. Credits for them sit in `docs/art/README.md`.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md`
  and `thoughts/shared/plans/2026-12-10-issue-334-campaign-model-settings-plan.md`
  are the only other documents. Neither covers theme, fonts or M7. The #334
  research is the house format this document follows.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md` (format only)

## Open Questions

1. **Which two fonts?** The issue asks for a classic book face for headings and
   a body serif readable at small sizes, under OFL or similar, about 1 MB
   together. No font is named in the issue or the docs.
2. **Red or green accent?** The issue says "a deep red or green". The merged
   art has an oxblood cover (`cover-oxblood`) and green and brown campaign books.
3. **Where is the credits file?** Art credits are a section of
   `docs/art/README.md`. The issue says "a credits file". #371 will show font
   licenses in the app, so it may need the license text as a bundled asset or a
   `LicenseRegistry` entry. Which file and format should #332 create?
4. **Does #332 declare the book WebPs in `pubspec.yaml`?** They are on disk but
   not in any `assets:` list. The issue covers colors and fonts; #335 uses the
   art. `docs/art/README.md:18` asks #332 for a dark tint for the desk and border.
5. **Which weights and styles count as "needed"?** Screens request one italic
   (`conversation_page.dart:460`). Material 3's defaults use weights 400 and
   500. Bold or italic for narration text in later M7 issues is not specified.
6. **How is WCAG AA contrast to be shown?** No contrast test or tool exists in
   the repository. A unit test over the theme's color pairs, or a note in the
   pull request?
7. **Font subsetting:** `fontTools` is not installed here. If the chosen fonts
   exceed the budget as shipped, is installing `fontTools` (pip) acceptable, and
   should a subsetting script live in `tools/`?
8. **Should widget tests use the storybook theme?** Page tests use a bare
   `MaterialApp`, and `flutter test` uses the test font, so they would not
   exercise the new theme or fonts unless changed.
9. **Tokens for margins and radii:** the issue wants them in the theme file,
   and says screens stay unchanged apart from colors and fonts. Are the literal
   `EdgeInsets` in screens to be replaced in #332, or only when #335/#340 touch
   each screen?
10. The Motz SOPs (`M:\…\SOP`) target .NET desktop projects. Whether they apply
    to this Flutter repository was not checked, because this research changed
    no code.
