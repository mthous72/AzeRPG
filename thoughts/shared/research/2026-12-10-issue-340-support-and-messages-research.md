---
date: 2026-12-10T18:31:12-05:00
researcher: mhouston-motzengineering
git_commit: 76ec73057ebec525e87d936a2b9bb09809e3903a
branch: feat/issue-340-support-and-messages
repository: mthous72/AzeRPG
topic: "#340 last batch: support screens and messages (crash reports, turn events, startup error, snack bars and banners, credits and licenses) into the open book"
tags: [research, codebase, open-book, storybook-theme, crash-reports, turn-events, startup-error, snack-bar, material-banner, licenses, credits, fonts, issue-340]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: #340 batch "support and messages" into the open book

**Date**: 2026-12-10T18:31:12-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 76ec730 (main after PR #400, the third #340 batch, merged)
**Branch**: feat/issue-340-support-and-messages
**Repository**: mthous72/AzeRPG

All paths are relative to `client/` unless they start with `docs/`, `tools/`, `thoughts/` or
are top-level files (`CREDITS.md`).

## Research Question

Issue #340 ("move the remaining screens into the open book", M7 — Pretty UI), limited to its
last batch, **support and messages**:

- Crash reports and Turn events (`lib/screens/crash_reports_page.dart`,
  `lib/screens/turn_events_page.dart`): kept in the book frame but plain, with copyable text in a
  monospace font. Crash reports is already in the book (the #335 pilot).
- The startup error screen (`StartupErrorApp` in `lib/main.dart`).
- Snack bars and the play screen's banners (`lib/screens/widgets/messages.dart`): parchment
  notes, using the #332 theme.
- Credits and licenses (#371): opened today with Flutter's `showLicensePage`.

Out of scope: the play screen layout (#339), transitions (#338), map/places. Also covered: the
`OpenBook` API and earlier batch patterns, the theme's component themes, fonts and what a
monospace font would cost, every test that covers these files, and how checks run locally.

## Summary

- **Crash reports** is already an `OpenBook.pages` (intro left, `Card`+`ExpansionTile` list
  right, clear in `actions:`). What remains is the report text: a `SelectableText` in
  `bodySmall` (Spectral), not monospace (`crash_reports_page.dart:95-96`). The copy button and
  snack bar are in place.
- **Turn events** is still a stock `Scaffold` + `AppBar` (copy and clear actions) with a padded
  `ListView` of the same `Card`+`ExpansionTile` shape, showing indented JSON in a
  `SelectableText` (`bodySmall`) (`turn_events_page.dart:83-126`). It mirrors crash reports
  almost line for line, so the pilot's layout carries over.
- **`StartupErrorApp`** is its own `MaterialApp` (storybook/candlelight themes) whose home is a
  `Scaffold` + `AppBar('AzeRPG')` with a centred message (`Key('startup-error')`, a `Text`)
  and a "Try again" `FilledButton` (`main.dart:50-99`). As the home route it has a `Navigator`
  and `ModalRoute`; `impliesAppBarDismissal` is false, so `OpenBook` would show no ribbon and
  ignore Esc. One test reads the key as `tester.widget<Text>` (`newer_database_test.dart:75`).
- **`widgets/messages.dart`** holds only two helpers: `context.showMessage` (a snack bar that
  replaces the current one, optional `SnackBarAction`) and `ErrorText` (an inline error in
  `colorScheme.error`, a live region). It holds **no banners**. The play screen's two banners
  are private `MaterialBanner` widgets in `conversation_page.dart` (`_ConnectBanner` 604-624,
  `_TurnErrorBanner` 680-698), placed inline in the play screen's `Column` (418-421). Six
  further snack bars call `ScaffoldMessenger.showSnackBar` directly (crash reports, turn events,
  character setup, and four on the play screen).
- **The theme** has `dialogTheme`, `bottomSheetTheme`, `inputDecorationTheme`,
  `segmentedButtonTheme`, `chipTheme` and the `StorybookArt` extension; it has **no
  `snackBarTheme`, no `bannerTheme`, no card/expansion-tile theme and no monospace style or
  family**. Snack bars therefore use Material 3 defaults (`inverseSurface` dark-brown bar,
  `onInverseSurface` text, `inversePrimary` action, fixed, elevation 6, radius 4); banners use
  `surfaceContainerLow` with an `outlineVariant` divider at elevation 0. The colours of both are
  already in the contrast test.
- **Credits and licenses** is the last `Tools` entry on the main menu (`main.dart:268-272`)
  and calls `showLicensePage` (`main.dart:225-232`), which pushes Flutter's `LicensePage` (its
  own `Scaffold`/`AppBar`, a master-detail flow of packages from `LicenseRegistry`). The bundled
  fonts' OFL texts and the art credits are added to `LicenseRegistry` at start-up
  (`services/bundled_licenses.dart`). Moving it into the book means a new page that reads
  `LicenseRegistry.licenses` itself. One test asserts `find.byType(LicensePage)`.
- **Fonts**: IM Fell English and Spectral are bundled (999,468 bytes, budget 1,572,864, headroom
  573,396 bytes, enforced by `test/bundled_fonts_test.dart`). A bundled monospace font would
  need its own folder with `OFL.txt`, pubspec entries, a `bundled_licenses.dart` entry (a test
  enforces it), a `CREDITS.md` row and design-doc updates. A platform family (`monospace` plus
  fallbacks) costs no bytes or licence entry but renders differently per platform.

## Detailed Findings

### 1. The `OpenBook` frame on main — `lib/theme/open_book.dart` (803 lines)

- **Constructors**: `OpenBook.pages({title, left, right = [], actions = [], footer})`
  (169-176); `OpenBook.canvas({title, canvas, left = [], actions = []})`, no footer (185-192);
  `OpenBook.flow({title, children, splitAt, actions, footer})`, splitting children at
  `splitAt` or half rounded up (197-211, `_split` 244-245).
- **Layout**: `BookGeometry.of` picks a spread at `available.width >= 720` (`spreadWidth`,
  130), else one page with the spine at the left (79-112). `OpenBook.layoutOf(context)` reads
  it (240-242). On one page `right` follows `left` (329-336).
- **Heading**: `_PageHeading` writes the title in `headlineMedium` (IM Fell English) as a
  semantic header that names the route; it scrolls with the first page (442-463). No `AppBar`.
- **Ribbon / back**: shown when `route.impliesAppBarDismissal` (311, 408-422). It calls
  `Navigator.maybePop`, tooltip `Back` (or `Close` for a `fullscreenDialog` route)
  (468-510). A home route has no ribbon.
- **Actions**: right-aligned in the chrome strip at the top of the last page, horizontally
  scrollable (392-406, 669-687). The chrome strip (48 px) exists when there is a ribbon or
  actions (`hasChrome`, 313).
- **Footer**: pinned under the last page, at most a third of the page tall, scrolls on its own
  (381-388, 590-608).
- **Esc**: a `HardwareKeyboard` handler (262-297) pops when the route is current and
  `impliesAppBarDismissal`; with a text field focused the first Esc only unfocuses. `PopScope`
  guards apply via `maybePop`.
- **Own `Scaffold`** (315) with `backgroundColor` `_deskFallback`, so `ScaffoldMessenger` snack
  bars and keyboard insets work; covered by `open_book_test.dart:306-325` ("page content can
  show a snack bar").
- **Pages**: each page is a `ListView(children:)` in a `Material(transparency)` with its own
  `ScrollController` and `FocusTraversalGroup` (553-585). Children are widgets, not a scroll
  view.
- **Art**: desk, page fill, frame and spine from `assets/images/book/*` (`BookArt`, 13-58),
  tinted by `StorybookArt` in candlelight (305-309, 750-772). Works without the storybook theme
  (`open_book_test.dart:295-304`).

### 2. Patterns from the earlier batches

- **#335 pilot** (`thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md`): Crash
  reports converted with its `AppBar` action moved to `actions:`, intro left, list right;
  `crash_reports_test.dart` passed unedited at 800×600.
- **Settings batch (PR #386)**: loading shows `OpenBook.pages(left: [spinner])` so one book
  state survives loading; form buttons stay labelled in page content; existing tests keep their
  bare `MaterialApp` and sizes; new `book` tests pump `storybookTheme()` incl. a phone and text
  scale 2; `inputDecorationTheme` added app-wide.
- **Campaign views batch (PR #395)**: `AppBar` actions moved to `actions:` unchanged (keys and
  tooltips kept); intro left, list right; `footer:` added for progress.
- **Setup flow batch (PR #400)**, decisions in
  `thoughts/shared/plans/2026-12-10-issue-340-setup-flow-into-book-plan.md:677-747`: footer for
  pinned bars; `segmentedButtonTheme`/`chipTheme` added app-wide; switch, expansion tile,
  dropdown, popup menu and list tile left on M3 defaults; no new guards; no new wording;
  existing tests keep bare `MaterialApp` and view sizes.
- Docs: `docs/design/storybook-theme.md` lists the screens using `OpenBook` (line 29; Turn
  events and the startup error are not listed) and the rules: no colour literals or font family
  names in screens, theme-level component styling, "Results of actions are otherwise snack bars"
  (35), "Dialogs and bottom sheets get the parchment-slip look from the theme … Don't style
  them per screen" (39), new colour pairs go into the contrast test (51).

### 3. The theme — `lib/theme/storybook_theme.dart` (216 lines)

- `StorybookFonts.heading = 'IM Fell English'`, `StorybookFonts.body = 'Spectral'` (6-12). No
  monospace constant.
- `_theme` (67-112): `useMaterial3`, `colorScheme`, `fontFamily: body`, `textTheme: _headings`
  (headings only: display*, headline*, titleLarge in IM Fell; 114-125), `dialogTheme` and
  `bottomSheetTheme` (parchment slips: `surfaceContainerLow`, radius 8, `outlineVariant`
  border; 72-86), `inputDecorationTheme` (outlined, radius 4; 87-94), `segmentedButtonTheme`
  and `chipTheme` (radius-4 boxes; 95-110), `extensions: [StorybookArt]` (111).
- **Absent**: `snackBarTheme`, `bannerTheme` (`MaterialBannerThemeData`), `cardTheme`,
  `expansionTileTheme`, `listTileTheme`, any monospace `TextStyle`.
- `StorybookSpacing` (16-24), `StorybookRadii` (27-31).
- **M3 defaults that apply today** (material_ui 1.13.0,
  `lib/src/generated/snackbar_defaults_m3.g.dart`, `banner_defaults_m3.g.dart`,
  `lib/src/banner.dart:399-449`):
  - Snack bar: background `inverseSurface` (day `0xFF3A2A1B` dark brown, night `0xFFE9D9B6`
    parchment), text `bodyMedium` in `onInverseSurface`, action `inversePrimary`, elevation 6,
    `SnackBarBehavior.fixed`, rounded 4.
  - Inline `MaterialBanner`: background `surfaceContainerLow`, content `bodyMedium`, elevation
    `widget ?? theme ?? 0`, and at elevation 0 an `outlineVariant` `Divider` under it.
- **Contrast test** (`test/storybook_theme_test.dart`): text colours on every surface (incl.
  `surfaceContainerLow`; 18-63) and fills (66-125), which include `onInverseSurface` and
  `inversePrimary` on `inverseSurface` (97-107). A new note background (e.g.
  `secondaryContainer`, `surfaceContainerHigh`) with `onSurface` text: `onSurface` and
  `onSurfaceVariant` on `secondaryContainer` are already listed (108-120, "The snapshot page's
  message sheet"); every `surface*` container is covered by the first test.
- The `slips` group (181-205) checks dialog/sheet theme values; a snack bar or banner theme
  would have no test until one is added.

### 4. Crash reports — `lib/screens/crash_reports_page.dart` (110 lines)

- `OpenBook.pages(title: 'Crash reports', actions: [IconButton(Key('crash-reports-clear'),
  tooltip 'Clear crash reports', disabled when empty)], left: [intro, SizedBox(16)], right:
  [spinner | 'No crash reports.' (Key('crash-reports-none')) | Card(ExpansionTile(
  Key('crash-report-$i'), title errorType, subtitle 'time · kind'))])` (63-108).
- Expanded content: `SelectableText(report.text, style: textTheme.bodySmall)` (95-96), then a
  `TextButton.icon(Key('crash-report-copy-$i'), 'Copy report')` (98-103).
- `_copy` puts `report.text` on the clipboard and shows a direct
  `SnackBar('Crash report copied.')` (32-37). `_clear` confirms with an `AlertDialog`
  ('Clear crash reports?', Keep/Clear) (39-58).
- `report.text` is multi-line: header, `Time:`, `Caught:`, `Error:`, then `Stack:` frames
  (`services/crash/crash_reports.dart:105-111`).
- Remaining for this batch per the issue: the monospace text. The text is already selectable
  and copyable.

### 5. Turn events — `lib/screens/turn_events_page.dart` (128 lines)

- `Scaffold(appBar: AppBar(title 'Turn events', actions: [IconButton(Key('turn-events-copy'),
  tooltip 'Copy turn events'), IconButton(Key('turn-events-clear'), tooltip 'Clear turn
  events')]), body: spinner | ListView(padding 16, [intro, SizedBox(16), 'No turn events.'
  (Key('turn-events-none')) | Card(ExpansionTile(Key('turn-event-$i'), title _title, subtitle
  _subtitle, children: [SelectableText(JsonEncoder.withIndent('  ').convert(event),
  bodySmall)]))]))` (83-126). Both actions disabled when empty or loading (82).
- Copy copies all events as `turnEventsText` (header + one JSON line per event,
  `services/crash/turn_events.dart:96-99`), snack bar `'Turn events copied.'` (33-38). No
  per-event copy button (crash reports has one per report).
- Clear: `AlertDialog` 'Clear turn events?' Keep/Clear (40-59).
- Titles: `'Model changed · <model>'` for `campaign_model_changed`; else
  `outcome[ · category][ · opening (<source>)]`; subtitles `time[ · request_id]` (61-77).
- Intro mentions `$maxTurnEvents` (100, `turn_events.dart:8`).
- Opened from `CampaignsPage._openTurnEvents` with `MaterialPageRoute` (`main.dart:198-202`).

### 6. Startup error — `StartupErrorApp`, `lib/main.dart:50-99`

- `startApp()` (32-47) tries `LocalDatabase.open()`; on any error it logs and runs
  `StartupErrorApp(onRetry: startApp, newerData: error is LocalDatabaseNewerException)`.
  `main()` calls `registerBundledLicenses()` first (22-26).
- Builds its own `MaterialApp(title: 'AzeRPG', theme: storybookTheme(), darkTheme:
  candlelightTheme(), home: Scaffold(appBar: AppBar(title: Text('AzeRPG')), body: Center(
  Padding(24, Column(min, [Text(message, Key('startup-error'), center), SizedBox(16),
  FilledButton('Try again', onPressed: onRetry)])))))`.
- Two messages: `_message` (could not open saved data; close other copies, check write
  access) and `_newerMessage` (data from a newer version) (60-66).
- **Navigator/route**: `MaterialApp.home` gives a `Navigator` and a `MaterialPageRoute` home;
  `ModalRoute.of` is non-null, `impliesAppBarDismissal` is false, so in `OpenBook` there is no
  ribbon, Esc returns false (285-288), and `hasChrome` is false unless `actions:` are given.
  The book art assets load from `rootBundle`, which is available (binding initialised in
  `main`). No `AppServices`/`CrashReporter` exists at this point.
- "Try again" calls `startApp`, which `runApp`s a new tree on success.

### 7. `widgets/messages.dart` and every caller

File (27 lines):

- `extension ShowMessage on BuildContext { void showMessage(String message, {SnackBarAction?
  action}) }` — `ScaffoldMessenger.of(this)..hideCurrentSnackBar()..showSnackBar(SnackBar(
  content: Text(message), action: action))` (4-11).
- `class ErrorText` — `Semantics(liveRegion: true, Text(message, style: TextStyle(color:
  colorScheme.error)))` (15-26). Inline in page content, not a note.

`showMessage` callers (all inside `OpenBook` screens now):

| File:line | Message |
| --- | --- |
| `campaign_cast_page.dart:65` | `_describe(error)` |
| `campaign_settings_page.dart:62,79,83,90,94` (via `_showMessage` 97-98), `:114-116` | load/save failures, saved, `_notStoredMessage`, randomized with `SnackBarAction('Undo')` (the only action) |
| `journal_page.dart:82`, `npc_state_page.dart:75`, `places_page.dart:73` | `describeFailure('That did not work', error)` |
| `places_page.dart:104`, `place_details_page.dart:105,123` | place edit errors / done |
| `openrouter_settings_page.dart:55,57,63,72,74` (via 80-81) | key saved/deleted/test results |
| `outline_review_page.dart:161,212,242` | outline version ready / saved |
| `resume_campaign_page.dart:146` (`_show`) | import/export results |

Direct `ScaffoldMessenger.showSnackBar` (no `hideCurrentSnackBar`, not via the helper):

- `crash_reports_page.dart:35-36`, `turn_events_page.dart:36-37` (this batch).
- `character_setup_page.dart:166-167` ('No fixes to suggest.').
- `conversation_page.dart:215-216` (play style error), `242-243` (content limits error),
  `265-266` ('Model saved. Applies from the next turn.'), `270-271` (model error) — play screen.

`ErrorText` callers: `campaign_cast_page.dart:158`, `campaign_creation_page.dart:238`,
`campaign_settings_page.dart:154`, `character_setup_page.dart:341`, `journal_page.dart:97`,
`map_page.dart:139`, `npc_state_page.dart:90`, `openrouter_settings_page.dart:144`,
`outline_review_page.dart:339,432,516`, `places_page.dart:160`, `place_details_page.dart:255`,
`randomize_settings_dialog.dart:139`, `widgets/campaign_model_dialog.dart:65`,
`widgets/model_picker.dart:141,151,288`.

`services/user_messages.dart` holds `playerMessage`/`describeFailure`, which build message
strings only (no UI).

No code calls `showMaterialBanner`; no `MaterialBannerTheme` or `snackBarTheme` exists.

### 8. The play screen's banners and notices — `lib/screens/conversation_page.dart` (753 lines)

The play screen is a stock `Scaffold(appBar: AppBar('Play', actions: 12 icon buttons))`
(304-368) whose body is one `Column` (369-426), in order: `_SessionCostBar` (direct mode) or
`_OfflineNotice`; recap; `Place:`; `Scene:`/`Objective:`; character status rows;
`_PacingPrompt`; recap notice; `Expanded(_MessageList)`; state outcomes; `Status:` line; Cancel;
**then the banner slot** (418-421):

```dart
if (_connected == false)
  _ConnectBanner(onOpenSettings: _openSettings)
else if (controller.errorMessage != null)
  _TurnErrorBanner(controller: controller),
```

then `_Composer` (422-425). The banners are inline children, not `ScaffoldMessenger` banners.

- `_ConnectBanner` (604-624): `MaterialBanner(key: Key('connect-openrouter'), leading:
  Icon(Icons.link_off), content: Text('AzeRPG plays through OpenRouter, and no OpenRouter key
  is saved. …'), actions: [TextButton(Key('connect-openrouter-settings'), 'OpenRouter
  settings')])`. No per-widget colours.
- `_TurnErrorBanner` (680-698): `MaterialBanner(content: Text(controller.errorMessage ?? ''),
  actions: [TextButton('Retry' → reload when offline / retry when `canRetry` / disabled),
  TextButton('Dismiss' → dismissError)])`. No key.
- Other notice-like rows (not `MaterialBanner`): `_PacingPrompt` (734-753, lightbulb +
  'Suggestion: …' + Dismiss, `Key('pacing-prompt')`/`Key('pacing-dismiss')`), `_OfflineNotice`
  (663-677, `Key('offline-notice')`), `_SessionCostBar` (629-660, `Key('session-cost')`),
  `_Notice` (506-521, check results and continuity warnings in the transcript).
- Because both banners are `MaterialBanner`s with no explicit colours, a theme-level
  `bannerTheme` (`MaterialBannerThemeData`: `backgroundColor`, `contentTextStyle`,
  `dividerColor`, `elevation`, `padding`, `leadingPadding`) would restyle them without touching
  `conversation_page.dart`'s layout. Shape/border is not a `MaterialBannerThemeData` field; a
  bordered "note" outline would need per-widget wrapping. Likewise `SnackBarThemeData` offers
  `backgroundColor`, `contentTextStyle`, `actionTextColor`, `elevation`, `shape` (incl. a
  `BorderSide`), `behavior` (fixed/floating), `insetPadding`, `width`, `showCloseIcon`, so all
  helper and direct snack bars alike can change look from the theme alone.

### 9. Credits and licenses (#371)

- Entry: `CampaignsPage.build` passes `_ToolsMenu(entries: [('Crash reports', …),
  ('Turn events', …), ('Credits and licenses', () => _openCredits(context))])`
  (`main.dart:266-273`); `_ToolsMenu` is a `MenuAnchor` of `MenuItemButton`s behind a
  `TextButton.icon('Tools')` (321-342). The menu itself is the `ClosedBooks` scene (#337,
  `lib/theme/closed_books.dart`).
- `_openCredits` (225-232): `showLicensePage(context, applicationName: 'AzeRPG',
  applicationVersion: appVersionLabel(), applicationLegalese: 'Fonts and artwork: see their
  licenses below.')`.
- `showLicensePage` (material_ui `about.dart:304-327`) captures inherited themes and pushes a
  `MaterialPageRoute` with `LicensePage`. `LicensePage` (620-) is a private `_MasterDetailFlow`
  (lateral list + detail on wide screens, push on narrow), with `_PackagesView` folding
  `LicenseRegistry.licenses` into packages (766-771) and `_PackageLicensePage` (998-1170)
  loading paragraphs via `SchedulerBinding.scheduleTask`, each page in its own
  `Scaffold`/`AppBar` or `SliverAppBar`. None of it is a public building block apart from
  `LicenseRegistry`, `LicenseEntry`, `LicenseParagraph` (`text`, `indent`,
  `LicenseParagraph.centeredIndent`).
- Registered licences: Flutter collects every package's licence into `LicenseRegistry`;
  `registerBundledLicenses()` adds `IM Fell English` and `Spectral` OFL texts and `AzeRPG
  artwork` (`assets/credits/art.txt`) (`services/bundled_licenses.dart:13-33`).
- `appVersionLabel()` returns `'Version 0.1.0 (development build)'` or `'Version 0.1.0, build
  <hash>'` (`services/app_build.dart`).
- **What a book version involves** (facts, not a choice): a new screen (e.g.
  `lib/screens/credits_page.dart`) pushed with `MaterialPageRoute` from `_openCredits`, built
  on `OpenBook`; it must read and group `LicenseRegistry.licenses` itself (packages can carry
  several entries; Flutter's engine licence alone is very long, so text should be many
  paragraph widgets in the page's `ListView`, not one `Text`). The app name/version/legalese
  header and the package list map onto a spread (`pages`); showing one package's text is a
  selection step (state on a spread, a second route or expansion on one page). The existing
  test asserts `find.byType(LicensePage)` and `find.text(appVersionLabel())`
  (`test/main_menu_test.dart:128-139`); the first finder would change.

### 10. Fonts and the monospace question

- Bundled: `assets/fonts/im_fell_english/IMFeENrm28P.ttf` (194,992 B) and
  `assets/fonts/spectral/Spectral-{Regular,Italic,Medium}.ttf` (261,088 + 270,468 + 272,920 B),
  each folder with `OFL.txt` (pubspec.yaml:36-38, 76-85). Total 999,468 B.
- Budget: 1.5 MiB = 1,572,864 B (`test/bundled_fonts_test.dart:8`, `CREDITS.md:12`,
  `docs/design/storybook-theme.md:53`). Headroom: 573,396 B.
- Offline: fonts are bundled because every distribution is standalone (ADR-010,
  `docs/decisions/ADR-010-standalone-distributions.md`; `CREDITS.md:10`). Distributions:
  Android, Windows, Linux (macOS deprecated, #315). Only `client/android` is checked in.
- **Adding a bundled monospace font** touches: a new `assets/fonts/<name>/` with the `.ttf`
  and `OFL.txt` (or the font's own licence; `bundled_fonts_test` "each font ships with its
  license" expects `OFL.txt` containing "SIL Open Font License, Version 1.1" in every font
  folder, 56-73); pubspec `fonts:` family and `assets:` licence line; `bundledLicenses` entry
  (`bundled_licenses_test.dart:27-34` fails otherwise); `CREDITS.md` font table row and total;
  `docs/design/storybook-theme.md` font table and the "four files total" line; optionally the
  family list in `bundled_fonts_test.dart` "credits file names each font family" (hard-codes
  the two current names). A `StorybookFonts` constant and a theme-level style would follow the
  "do not name a font family in a screen" rule. Size depends on the font chosen and must be
  measured against the 573,396 B headroom.
- **A platform family** (e.g. `fontFamily: 'monospace'` with a `fontFamilyFallback`) adds no
  bytes, no licence entry and no credits change. Rendering then depends on the platform's font
  resolution (Android and Linux resolve a generic monospace alias; Windows has no family called
  `monospace`, so fallbacks such as `Consolas`/`Courier New` matter). This was not verified on
  devices here. Under `flutter test` every family renders with the test font, so widget tests
  can assert the style's family but not the glyphs.
- No code in `lib/` uses `monospace`, `fontFamilyFallback` or `FontFeature` today; family names
  appear only in `storybook_theme.dart` and `closed_books.dart:238`.

### 11. Tests that cover these files

Default test view is 800×600 (a spread, since ≥ 720).

- `test/crash_reports_test.dart` "the crash reports screen" (208-294): bare
  `MaterialApp(home: CrashReportsPage)`, 800×600; finds by keys `crash-reports-none`,
  `crash-reports-clear` (reads `IconButton.onPressed`), `crash-report-0`, `crash-report-copy-0`,
  texts `StateError`, `Crash report copied.`, `Clear crash reports?`, `Clear`; mocks the
  clipboard channel; "opens from the home screen" taps `Tools` → `Crash reports` on
  `CampaignsPage` and asserts `find.byType(CrashReportsPage)`. Uses `MemoryStorage`.
- `test/open_book_test.dart` "pilot" (753-785): `CrashReportsPage` at 412×915, text scale 2,
  20 reports, no exception, `crash-reports-clear` present, no `open-book-page-1`, scrolls page 0
  to `crash-report-19`. Also the frame's snack bar test (306-325).
- `test/turn_events_test.dart` "the turn events screen" (190-307; `useIsolatedAppStorage(
  perTest: true)` at 39): bare `MaterialApp(home: TurnEventsPage)`, 800×600; keys
  `turn-events-none`, `turn-events-copy`, `turn-events-clear` (reads `IconButton.onPressed`),
  `turn-event-0`; texts `timeout · stream_idle_timeout`, `ok`, `textContaining('"request_id":
  "req-2"')` (inside the expanded `SelectableText`), `Turn events copied.`, `Clear turn
  events?`, `ok · opening (card)`, `Model changed · anthropic/claude-3.5-sonnet`, the subtitle
  `2026-12-10T09:31:00.000Z`, `textContaining('null')` findsNothing; "opens from the home
  screen" via `Tools`. Moving to `OpenBook` keeps these finders if keys/texts/tooltips are kept;
  the heading adds one more `'Turn events'` text only on the turn events page (the home-screen
  test asserts by type).
- `StartupErrorApp`: `test/client_robustness_test.dart:213-222` (pumps without settling, finds
  `Key('startup-error')`, taps `'Try again'`, `onRetry` called); `test/newer_database_test.dart:
  70-80` (reads `tester.widget<Text>(find.byKey(Key('startup-error'))).data` — the key must
  stay on a `Text`); `test/storybook_theme_test.dart:507-531` (two tests: `expectStorybookApp`
  checks the single `MaterialApp`'s `theme`/`darkTheme`/`themeMode`, and the key's
  `Theme.of(...).colorScheme` in day and dark).
- Credits: `test/main_menu_test.dart:128-139` (1280×800, taps `Tools` → `Credits and
  licenses`, asserts `find.byType(LicensePage)` and `find.text(appVersionLabel())`); `_tools`
  list (18) and the menu tests across six sizes (20-27). `test/bundled_licenses_test.dart`
  (registry contents and assets), `test/app_build_test.dart` (version label).
- Snack bars: no test finds `SnackBar` by look; tests find snack bar text with `find.text`
  (e.g. crash/turn events above, settings/OpenRouter/outline/resume tests).
  `test/campaign_portability_page_test.dart:87,148` assert `find.byType(SnackBar)` findsNothing.
  A theme change does not affect these finders; a `floating` behaviour or `showCloseIcon`
  would change layout/semantics but not text finders.
- Banners: `test/play_connection_test.dart` (`Key('connect-openrouter')`,
  `connect-openrouter-settings`), `test/campaign_opening_page_test.dart:174-245` (same keys,
  `'Retry'`), `test/conversation_page_test.dart:163-281` (`'Dismiss'`, `'Retry'`, error text by
  `textContaining`). All pump a bare `MaterialApp` (no storybook theme), so a `bannerTheme`
  in `storybookTheme()` would not reach them; their finders are by key/text.
- Theme: `test/storybook_theme_test.dart` contrast (55-125), slips (181-205), fields, shapes
  (257-), apps (469-531). New theme entries would get tests in this file by the same pattern.
- `ErrorText` and `describeFailure`: `test/user_messages_test.dart` covers the strings; screens'
  tests find error texts by text.

### 12. Running checks locally

- `pwsh tools/check.ps1` runs in `client/`: `flutter pub get`, `dart format --output=none
  --set-exit-if-changed .`, `flutter analyze`, `flutter test --reporter failures-only` with
  APPDATA/XDG_DATA_HOME redirected (`tools/check.ps1:6-7, 151-173`), and fails if the tests
  moved files in earlier builds' folders (#391, 186). GitHub Actions are off; this is the gate.
- Known flake: `test/local_cache_test.dart` "pumpAndSettle timed out"; rerun it alone, then
  the gate.
- Since #392, `LocalDatabase.open()` throws under `flutter test` outside the temp folder; new
  tests that open a real database must call `useIsolatedAppStorage(...)`
  (`test/support/app_storage.dart:95`), as `turn_events_test.dart:39`,
  `client_robustness_test.dart:46` and `newer_database_test.dart:29` do. The in-scope screen
  tests otherwise use `MemoryStorage`/`MemoryDatabase`.

## Code References

- `lib/theme/open_book.dart:169-211` — `OpenBook.pages/canvas/flow`
- `lib/theme/open_book.dart:276-297` — Esc handling; `:311-313` ribbon/chrome conditions; `:315` own `Scaffold`
- `lib/theme/open_book.dart:553-608` — page `ListView` and footer
- `lib/theme/storybook_theme.dart:6-12` — fonts; `:67-112` — component themes (no snack bar/banner theme)
- `lib/screens/crash_reports_page.dart:63-108` — book layout; `:95-96` — report `SelectableText` in `bodySmall`
- `lib/screens/turn_events_page.dart:83-126` — `Scaffold`/`AppBar`; `:119-121` — JSON `SelectableText`
- `lib/main.dart:32-47` — `startApp`; `:50-99` — `StartupErrorApp`
- `lib/main.dart:192-202` — open crash reports / turn events; `:225-232` — `_openCredits`; `:266-273, 321-342` — Tools menu
- `lib/screens/widgets/messages.dart:4-11` — `showMessage`; `:15-26` — `ErrorText`
- `lib/screens/conversation_page.dart:215,242,265,270` — direct snack bars; `:418-421` — banner slot; `:604-624` — `_ConnectBanner`; `:680-698` — `_TurnErrorBanner`
- `lib/services/bundled_licenses.dart:13-33` — bundled licences into `LicenseRegistry`
- `lib/services/app_build.dart` — `appVersionLabel`
- `test/bundled_fonts_test.dart:8` — font budget
- `test/main_menu_test.dart:128-139` — credits test (`LicensePage`)
- `test/newer_database_test.dart:70-80` — `widget<Text>` on `startup-error`
- `test/storybook_theme_test.dart:97-107, 507-531` — inverse-surface contrast; startup error theme tests
- `CREDITS.md:3-12` — fonts, ADR-010 note, budget

## Architecture Documentation

- Screens are `StatefulWidget`s pushed with `MaterialPageRoute` from `CampaignsPage`
  (`main.dart`); support screens hang off the `Tools` menu.
- Look is centralised in `storybook_theme.dart`; screens read colours/text styles from the theme
  and component looks (dialogs, sheets, fields, segmented buttons, chips) come from component
  themes, not per-screen styling. Snack bars and banners have no component theme yet.
- `OpenBook` replaces `Scaffold`+`AppBar` and keeps its own `Scaffold`, so messenger-based
  snack bars work unchanged inside it.
- Diagnostic stores (`CrashReportStore`, `TurnEventStore`) live in the app cache and are never
  sent; the screens only read, copy and clear.
- Third-party notices go through `LicenseRegistry`; the bundled fonts/art add their entries at
  start-up.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md` — theme research;
  `StartupErrorApp` tests documented (lines 59, 82, 208-210); noted no `LicenseRegistry` use at
  the time (111).
- `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md` — pilot was Crash
  reports only; snack bars/banners/`messages.dart` explicitly left for #340 (100-108); frame
  keeps its own `Scaffold` for snack bars (283, 591).
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md:253-271` —
  screen inventory incl. `StartupErrorApp` (home route, no back), Turn events (copy/clear).
- `thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md:107-114` — this
  batch's items deferred, incl. snack bar themes.
- `thoughts/shared/plans/2026-12-10-issue-340-setup-flow-into-book-plan.md:677-747` — latest
  batch decisions (component themes, no new wording, test policy).

## Related Research

- `thoughts/shared/research/2026-12-10-issue-340-settings-into-book-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-campaign-views-into-book-research.md`
- `thoughts/shared/research/2026-12-10-issue-340-setup-flow-into-book-research.md`
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`

## Open Questions

1. **Monospace source.** Bundle an OFL monospace font (which one; size within the 573,396 B
   headroom; licence/credits/test updates) or use a platform `monospace` family with fallbacks
   (no cost, but looks differ per platform, notably Windows)?
2. **Where the monospace style lives.** A `StorybookFonts.mono` constant plus a theme-level
   style (e.g. a `ThemeExtension` or a helper) so screens don't name a family — and should it
   also be used anywhere else (licence text on a book credits page)?
3. **Turn events layout.** Mirror crash reports exactly (intro left, list right, copy/clear in
   `actions:`), and add a per-event copy button like crash reports, or keep only copy-all (no
   new feature)?
4. **"Plain" support screens.** Keep `Card` + `ExpansionTile` rows as the pilot does, or plainer
   rows (dividers, no cards)? Changing the row widget changes nothing in finders if keys stay.
5. **Startup error in the book.** `OpenBook.flow`/`pages` as the `StartupErrorApp` home (no
   ribbon, no actions), keeping `Key('startup-error')` on a `Text` and one `MaterialApp`? Keep
   the title "AzeRPG" as the heading? Should the message be centred on the page as today?
6. **Parchment-note look.** Theme only (`snackBarTheme` + `bannerTheme`: e.g. a light parchment
   container colour, ink text, `outlineVariant` border on snack bars) or also per-widget
   wrapping to give banners a border (not a `MaterialBannerThemeData` field)? Which colours
   (`surfaceContainerHigh`, `secondaryContainer`, …) and fixed vs floating snack bars, given the
   book art behind them? Any new colour pair goes into the contrast test.
7. **Direct snack bars.** Convert the six direct `ScaffoldMessenger.showSnackBar` calls (crash
   reports, turn events, character setup, four on the play screen) to `context.showMessage`,
   which also hides the current snack bar first, or leave them since a theme restyles them
   anyway? The four play-screen ones touch `conversation_page.dart` (#339's file).
8. **Play-screen boundary with #339.** The issue says the banners are in `widgets/messages.dart`;
   they are private `MaterialBanner`s in `conversation_page.dart`. Is a theme-only restyle
   (no edit to that file) enough for this batch, leaving their placement to #339? Do
   `_PacingPrompt`/`_OfflineNotice` count as "banners" here?
9. **Credits and licenses in the book.** Build an `OpenBook` credits page from
   `LicenseRegistry` (app/version header and package list on one page, the chosen package's
   text on the other; a second route or expansion on a phone), or keep `showLicensePage` and
   only theme it? If replaced, the `main_menu_test` `LicensePage` finder changes (updated, not
   removed). Should the bundled fonts/art be listed first or separately from the many Flutter
   package licences?
10. **Tests.** Add `book` tests (phone 412×915, text scale 2, storybook theme) for turn events,
    the startup error and credits as earlier batches did, and theme tests for the new snack bar
    / banner themes in `storybook_theme_test.dart`? The banner tests pump a bare `MaterialApp`,
    so they would not see a theme change.
