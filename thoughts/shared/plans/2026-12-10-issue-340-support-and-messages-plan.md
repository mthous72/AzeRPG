---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#340 (part: support and messages batch, the last one)
branch: feat/issue-340-support-and-messages
base_commit: 76ec730
research: thoughts/shared/research/2026-12-10-issue-340-support-and-messages-research.md
status: ready
---

# #340 batch: support screens and messages into the open book — Implementation Plan

## Overview

Finish #340. The support screens and the app's messages take the storybook look:

- **Crash reports** (already in the book since #335) and **Turn events** (still a stock
  `Scaffold` + `AppBar`) become plain book pages whose copyable report text is set in a
  monospace face.
- **The startup error screen** (`StartupErrorApp`) is laid on the open book.
- **Snack bars and the play screen's banners** become parchment notes through two new
  component themes (`snackBarTheme`, `bannerTheme`). No play-screen code changes (#339).
- **Credits and licenses** (#371) moves from Flutter's `LicensePage` into a book page built
  from `LicenseRegistry`, with each package's licence text on its own book page.

The monospace face is a platform family with fallbacks, defined once in the theme as
`textTheme.code`. No font is bundled. Existing tests are updated, never removed or weakened.
New `book` tests cover every converted screen at 412×915 and text scale 2.

After this PR merges, every #340 checklist item is done, so the PR body says **"Closes
#340"**. It completes these items:
- Crash reports and Turn events (plain support screens, monospace copyable text)
- Startup error screen
- Snack bars and banners (parchment notes)
- Credits and licenses (#371)

All paths are relative to `client/` unless they start with `docs/`, `tools/`, `thoughts/` or
are top-level files (`CREDITS.md`).

## Current State Analysis

- **Crash reports** (`lib/screens/crash_reports_page.dart:63-108`): `OpenBook.pages` with the
  intro on the left, `Card` + `ExpansionTile` rows on the right and clear in `actions:`. Report
  text is `SelectableText(report.text, style: textTheme.bodySmall)` (`:95-96`), in Spectral.
  Copy shows a direct `ScaffoldMessenger…showSnackBar` (`:35-36`).
- **Turn events** (`lib/screens/turn_events_page.dart:189-237`): `Scaffold(appBar: AppBar(
  'Turn events', actions: [copy (turn-events-copy), clear (turn-events-clear)]))`. The body is
  a spinner while loading, else a padded `ListView`: intro, gap, `turn-events-none` or one
  `Card(ExpansionTile(turn-event-$i))` per event with indented JSON in `SelectableText`
  (`bodySmall`). Direct snack bar 'Turn events copied.' (`:36-37`). No per-event copy.
- **Startup error** (`lib/main.dart:49-99`): its own `MaterialApp(storybookTheme,
  candlelightTheme)`; home is `Scaffold(AppBar('AzeRPG'))` with a centred `Text(message,
  key: startup-error, textAlign: center)` and a "Try again" `FilledButton`. As the home route,
  `OpenBook` would show no ribbon and ignore Esc (`open_book.dart:285-288, 311`).
- **Messages** (`lib/screens/widgets/messages.dart`): only `context.showMessage` (snack bar,
  replaces the current one) and `ErrorText`. There are **no banners in this file**, despite the
  issue's wording. The play screen's banners are private `MaterialBanner`s in
  `conversation_page.dart` (`_ConnectBanner` 604-624, `_TurnErrorBanner` 680-698), with no
  per-widget colours. Direct `showSnackBar` calls: crash reports, turn events,
  `character_setup_page.dart:166`, and four in `conversation_page.dart` (215, 242, 265, 270).
- **Theme** (`lib/theme/storybook_theme.dart:67-112`): no `snackBarTheme`, no `bannerTheme`,
  no monospace constant or style. Snack bars draw M3 defaults (dark `inverseSurface` bar,
  fixed, radius 4). Banners draw `surfaceContainerLow` with an `outlineVariant` divider.
- **Credits** (`lib/main.dart:225-232`): `showLicensePage(applicationName: appTitle,
  applicationVersion: appVersionLabel(), applicationLegalese: 'Fonts and artwork: see their
  licenses below.')`, Flutter's own `Scaffold`/`AppBar` master-detail. Bundled fonts and art add
  entries to `LicenseRegistry` at start-up (`services/bundled_licenses.dart:13-33`). Under
  `flutter test` the binding registers no licences (`TestWidgetsFlutterBinding.initLicenses` is
  empty), so the registry holds only what a test adds.
- **Fonts**: two bundled families, 999,468 B of a 1,572,864 B budget
  (`test/bundled_fonts_test.dart:8`). Every distribution is standalone (ADR-010).
- **Tests**: `crash_reports_test.dart:208-294`, `open_book_test.dart:753-785` (pilot phone
  test), `turn_events_test.dart:190-307` (bare `MaterialApp`, 800×600,
  `useIsolatedAppStorage(perTest: true)` at :39), `client_robustness_test.dart:213-222`,
  `newer_database_test.dart:70-80` (`tester.widget<Text>` on `startup-error`),
  `storybook_theme_test.dart:507-531` (startup error themes), `main_menu_test.dart:128-139`
  (`find.byType(LicensePage)`, `find.text(appVersionLabel())`), `card_repair_test.dart:341`
  ('No fixes to suggest.'). Banner tests (`play_connection_test.dart`,
  `campaign_opening_page_test.dart`, `conversation_page_test.dart`) pump a bare
  `MaterialApp` and find by key/text.
- **Gate**: `pwsh tools/check.ps1` (repo root) runs `flutter pub get`, `dart format
  --output=none --set-exit-if-changed .`, `flutter analyze`, and `flutter test --reporter
  failures-only` in `client/` with APPDATA redirected (`tools/check.ps1:146-190`). GitHub
  Actions is disabled; this is the only gate.

## Desired End State

- `storybook_theme.dart` defines `StorybookFonts.mono` (`'monospace'`) and
  `StorybookFonts.monoFallback`, and an extension getter `TextTheme.code`: `bodySmall` in that
  family. Crash report text and turn-event JSON use `Theme.of(context).textTheme.code`. No
  screen names a font family.
- `snackBarTheme`: a floating parchment note on `surfaceContainerHighest`, `onSurface` body
  text in Spectral, `primary` action, `StorybookRadii.medium` corners with an `outlineVariant`
  edge, `StorybookSpacing.page` inset. `bannerTheme`: `surfaceContainerHighest` background,
  `outlineVariant` divider. Every snack bar and both play-screen banners take the look from the
  theme. `conversation_page.dart` is not edited.
- Turn events builds `OpenBook.pages` in every state, mirroring crash reports: intro left,
  events right, copy and clear in `actions:` (same keys, tooltips, enabled rules).
- `StartupErrorApp` keeps one `MaterialApp` and builds `OpenBook.pages(title: 'AzeRPG', left:
  [message Text keyed startup-error, gap, "Try again"])`. No ribbon, no actions.
- Credits and licenses opens `CreditsPage` (`lib/screens/credits_page.dart`): on the left the
  app name, version, legalese and the bundled fonts/art; on the right every other package.
  Each package opens `LicenseTextPage`, an `OpenBook.flow` of its licence paragraphs. Every
  package in `LicenseRegistry` is listed; an entry naming several packages is listed under
  each, as `LicensePage` did.
- Crash reports, turn events and character setup show results with `context.showMessage`.
- `docs/design/storybook-theme.md` lists the new book screens and the note, monospace and
  credits rules.
- `pwsh tools/check.ps1` passes; no existing test removed or weakened.

### Key Discoveries:
- `MaterialBannerThemeData` has no shape/border field (`banner.dart:399-449`), so the theme
  cannot outline banners; colour plus the divider is what a theme can do.
- `SnackBar` wraps content in `DefaultTextStyle(style: contentTextStyle)`. A colour-only
  `TextStyle` would drop Spectral, so the theme must pass a complete `bodyMedium`. `_theme`
  builds the base `ThemeData` first and adds `snackBarTheme` with `copyWith`, reading
  `base.textTheme.bodyMedium`.
- `width` in a snack bar theme overflows narrow phones and is only allowed with floating
  behaviour (`snack_bar.dart:681-699`). The plan sets `insetPadding` only.
- Every note colour pair is already covered by the scheme-wide contrast test (`onSurface`,
  `onSurfaceVariant`, `primary` on every `surface*`; `outline` 3:1), but the plan adds a
  `notes` contrast test that reads the colours from the theme, so a later theme change is
  checked.
- `find.text` matches `SelectableText`, so changing its style leaves every finder working.
- `LicenseRegistry.reset()` (`@visibleForTesting`) gives tests a known registry.
- `OpenBook` has no image `errorBuilder`; if the book art fails to load on a broken install, the
  desk fallback colour shows and the message stays readable.

## What We're NOT Doing

- Not editing `conversation_page.dart` (#339): no move of the banner slot, no conversion of its
  four direct snack bars, no restyle of `_PacingPrompt`, `_OfflineNotice`, `_SessionCostBar`
  or `_Notice`.
- Not bundling a font, changing `CREDITS.md`'s font table, or touching the font budget.
- Not adding a per-event copy button to turn events, selectable licence text, search, or any
  other new feature. Not changing `turnEventsText`, the stores or `CrashReport.text`.
- Not adding `cardTheme`, `expansionTileTheme` or `listTileTheme`. Support rows stay `Card` +
  `ExpansionTile`.
- Not changing `ErrorText`, `describeFailure` or other wording, keys or tooltips (credits'
  few new labels excepted, Decision 11).
- Not adding `OpenBook` API (no master-detail helper).
- Not touching transitions (#338) or map/places.
- Not commenting on, labelling or closing #340 by hand (the PR's "Closes #340" closes it on
  merge).

## Implementation Approach

Four phases, each passing `check.ps1` on its own:
1. The theme: monospace style, snack bar and banner notes, with their tests. Every snack bar
   and banner changes look here.
2. The support screens: crash reports' monospace text, turn events into the book, and the
   three direct snack bars outside the play screen converted to `showMessage`.
3. The startup error screen into the book.
4. Credits and licenses into the book, docs, the final gate.

Shared rules (from earlier batches):
- `build` returns the same `OpenBook` constructor in every state, so the book's `State`
  survives loading.
- Remove the outer `ListView`/`Center`/`Padding`; the page margin replaces them. Keep every
  child widget, key, label, tooltip and callback.
- Gaps: 8/12/16/24 → `StorybookSpacing.small/medium/page/large` where a token equals the
  literal. No colour literals or font names in screens.
- Existing tests keep their bare `MaterialApp` and view sizes. If a lazily built child is no
  longer found at 800×600, raise that test's view height. Never delete or loosen an assertion.
- New tests use `MemoryStorage`, fakes or `LicenseRegistry` fakes. Any new test that opens a
  real `LocalDatabase` calls `useIsolatedAppStorage(...)` (`test/support/app_storage.dart:95`).
- Group names are one word (`book`, `notes`, `code`): on Windows `flutter test --name "two
  words"` runs nothing.
- Phone tests define a local pump helper like `pumpBook` in `open_book_test.dart:20-35` (412×915,
  `devicePixelRatio` 1, `textScaleFactorTestValue` 2, `storybookTheme()`); test files do not
  import each other.

---

## Phase 1: Monospace style and parchment notes in the theme

### Overview
Add the monospace text style and the snack bar and banner themes, with tests, before any screen
uses them.

### Changes Required:

#### 1. Theme
**File**: `lib/theme/storybook_theme.dart`

Fonts:

```dart
abstract final class StorybookFonts {
  ...
  /// Copyable diagnostic text (crash reports, turn events): the platform's
  /// monospace face. Not bundled; Windows has no "monospace" alias, so the
  /// fallbacks name its faces.
  static const mono = 'monospace';
  static const monoFallback = <String>[
    'Consolas',
    'Courier New',
    'DejaVu Sans Mono',
    'Noto Sans Mono',
  ];
}

/// The storybook's extra text styles.
extension StorybookTextStyles on TextTheme {
  /// Copyable diagnostic text in a monospace face, at the size of
  /// [TextTheme.bodySmall].
  TextStyle? get code => bodySmall?.copyWith(
      fontFamily: StorybookFonts.mono,
      fontFamilyFallback: StorybookFonts.monoFallback);
}
```

The getter works on any `TextTheme`, so screens pumped in a bare `MaterialApp` get it too.

Notes: change `_theme` to build `base` and return it with the note themes:

```dart
ThemeData _theme(ColorScheme colors, StorybookArt art) {
  final base = ThemeData(/* everything that is there today, unchanged */);
  // Snack bars and banners are parchment notes laid on the page (#340).
  // The text style is complete so the note keeps the body font.
  return base.copyWith(
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.surfaceContainerHighest,
      contentTextStyle:
          base.textTheme.bodyMedium!.copyWith(color: colors.onSurface),
      actionTextColor: colors.primary,
      disabledActionTextColor: colors.onSurfaceVariant,
      closeIconColor: colors.onSurfaceVariant,
      behavior: SnackBarBehavior.floating,
      insetPadding: StorybookSpacing.pageMargin,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(StorybookRadii.medium),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    bannerTheme: MaterialBannerThemeData(
      backgroundColor: colors.surfaceContainerHighest,
      dividerColor: colors.outlineVariant,
    ),
  );
}
```

- Elevation stays the default (snack bar 6; banner 0, so the divider shows).
- Banner text keeps the default `bodyMedium` (Spectral, `onSurface`); its `TextButton`s use
  `primary`.
- If `SnackBarThemeData` in material_ui 1.13.0 rejects a field, drop that field and record it
  in Decision 6's addendum; do not add per-screen styling.

#### 2. Tests
**File**: `test/storybook_theme_test.dart` (change no existing case)
- `notes` group, for `storybookTheme()` and `candlelightTheme()`:
  - snack bar theme: background `surfaceContainerHighest`, behaviour floating, shape a
    `RoundedRectangleBorder` with `StorybookRadii.medium` and an `outlineVariant` side,
    `contentTextStyle.fontFamily == StorybookFonts.body` and colour `onSurface`, action colour
    `primary`;
  - banner theme: background `surfaceContainerHighest`, divider `outlineVariant`;
  - widget test: under the theme, `ScaffoldMessenger.showSnackBar(SnackBar(content:
    Text('Saved.'), action: SnackBarAction(label: 'Undo', ...)))` and a `MaterialBanner(content:
    Text('No key'), actions: [TextButton('Settings')])` in a `Scaffold` body;
    `takeException()` null; the `Material` ancestor of 'No key' has colour
    `surfaceContainerHighest`; 'Saved.' and 'Undo' found.
- In the `contrast` group, add `'$name notes meet AA'`, reading colours from the theme:
  snack bar content colour and action colour on the snack bar background (4.5:1), banner text
  (`onSurface`) and button colour (`primary`) on the banner background (4.5:1), and
  `onSurfaceVariant` (disabled action, close icon) on the snack bar background (4.5:1).
- `code` group: `storybookTheme().textTheme.code` has family `StorybookFonts.mono`, fallback
  `StorybookFonts.monoFallback`, and `bodySmall`'s font size; `ThemeData().textTheme.code` is
  non-null (bare `MaterialApp`).

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/storybook_theme_test.dart test/campaign_settings_page_test.dart test/campaign_settings_randomizer_test.dart test/openrouter_settings_page_test.dart test/campaign_portability_page_test.dart test/play_connection_test.dart test/conversation_page_test.dart` passes
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` fails with "pumpAndSettle
      timed out", rerun it alone (`cd client; flutter test test/local_cache_test.dart`) and then
      rerun the gate; it is a known flake unrelated to this change.

#### Manual Verification:
- [ ] Windows, `cd client; flutter run -d windows`, day and dark mode: Campaign settings →
      Randomize shows a floating parchment note with an outlined edge, Spectral text and an
      oxblood (pale oxblood at night) Undo; it sits inside the window margins.
- [ ] Play screen with no OpenRouter key: the connect banner is a darker parchment strip with
      a divider; its button is readable. A failed turn's Retry/Dismiss banner looks the same.

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual checks before Phase 2.

---

## Phase 2: Crash reports and turn events

### Overview
Set crash report text in the monospace style, move turn events into the book in the pilot's
layout, and send the three direct snack bars outside the play screen through `showMessage`.

### Changes Required:

#### 1. Crash reports
**File**: `lib/screens/crash_reports_page.dart`
- `:95-96`: `style: Theme.of(context).textTheme.code`.
- `_copy`: `context.showMessage('Crash report copied.')` (import `widgets/messages.dart`).
- Gaps: `SizedBox(height: 16)` → `StorybookSpacing.page`, `8` → `small`, `EdgeInsets.all(12)`
  → `EdgeInsets.all(StorybookSpacing.medium)`.

#### 2. Turn events
**File**: `lib/screens/turn_events_page.dart` (`build`, `:189-237`)

```dart
  @override
  Widget build(BuildContext context) {
    final events = _events;
    final empty = events == null || events.isEmpty;
    return OpenBook.pages(
      title: 'Turn events',
      actions: [
        IconButton(/* turn-events-copy, 'Copy turn events', unchanged */),
        IconButton(/* turn-events-clear, 'Clear turn events', unchanged */),
      ],
      left: [
        Text(/* the intro, unchanged, incl. $maxTurnEvents */),
        // Separates the intro from the events when they share one page.
        const SizedBox(height: StorybookSpacing.page),
      ],
      right: events == null
          ? const [Center(child: CircularProgressIndicator())]
          : [
              if (events.isEmpty)
                const Text('No turn events.', key: Key('turn-events-none')),
              for (final (index, event) in events.indexed)
                Card(
                  child: ExpansionTile(
                    /* key, title, subtitle unchanged */
                    childrenPadding: const EdgeInsets.all(StorybookSpacing.medium),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                          const JsonEncoder.withIndent('  ').convert(event),
                          style: Theme.of(context).textTheme.code),
                    ],
                  ),
                ),
            ],
    );
  }
```

- The intro now shows while loading too (as crash reports does).
- `_copy`: `context.showMessage('Turn events copied.')`.
- Imports: `../theme/open_book.dart`, `../theme/storybook_theme.dart`, `widgets/messages.dart`.

#### 3. Character setup snack bar
**File**: `lib/screens/character_setup_page.dart:166-167`: replace the direct call with
`context.showMessage('No fixes to suggest.')` (the file already imports `widgets/messages.dart`
for `ErrorText`). Nothing else in the file changes.

#### 4. Tests
Existing tests pass unedited: `crash_reports_test.dart`, `turn_events_test.dart` (800×600 is a
spread; the events are on the right page and fully built), `open_book_test.dart` pilot,
`card_repair_test.dart`. If one fails only because a widget is on the unbuilt part of a page,
raise its view height.

**File**: `test/turn_events_test.dart`, add a `book` group (the file already calls
`useIsolatedAppStorage(perTest: true)`; the new tests use `MemoryStorage` as the group does):
- **spread** 1280×800, two events: the intro under `open-book-page-0`; `turn-event-0` under
  `open-book-page-1`; `turn-events-copy` and `turn-events-clear` found (tooltips 'Copy turn
  events', 'Clear turn events'); `find.byType(AppBar)` nothing; `find.text('Turn events')` one.
- **code**: expand `turn-event-0`: the `SelectableText` style's `fontFamily` is
  `StorybookFonts.mono`.
- **loading**: a store whose `load` waits on a `Completer` (or the real store before the first
  pump settles): spinner and heading inside `OpenBook`, both actions disabled.
- **phone** 412×915, `storybookTheme()`, text scale 2, 20 events, the first expanded:
  `takeException()` null; `open-book-page-1` absent; `scrollUntilVisible` on page 0 reaches
  `turn-event-19`; no exception after scrolling.
- **back**: pushed from a home route, `tester.pageBack()` returns home.

**File**: `test/crash_reports_test.dart`, in "the crash reports screen" add one test: after
expanding `crash-report-0`, the report `SelectableText`'s `fontFamily` is
`StorybookFonts.mono`.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/crash_reports_test.dart test/turn_events_test.dart test/open_book_test.dart test/card_repair_test.dart test/character_card_editor_test.dart test/main_menu_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(\|showSnackBar" -- client/lib/screens/turn_events_page.dart client/lib/screens/crash_reports_page.dart client/lib/screens/character_setup_page.dart` prints nothing
- [x] `git grep -nE "Color\(0x|fontFamily" -- client/lib/screens/turn_events_page.dart client/lib/screens/crash_reports_page.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart` as in Phase 1)

#### Manual Verification:
- [ ] Windows: Tools → Turn events: intro left, events right, copy and clear at the top of the
      right page; expanding an event shows the JSON in a monospace face (Consolas); text can be
      selected; Copy shows "Turn events copied." as a parchment note; Clear asks first.
- [ ] Tools → Crash reports: report text in the monospace face; Copy report works.
- [ ] Below 720 px: one page, intro then events; ribbon and Esc go back.
- [ ] Android or Linux if available: the monospace face is a real monospace font (columns of
      the JSON line up).

**Implementation Note**: pause for the human to confirm the manual checks before Phase 3.

---

## Phase 3: The startup error screen

### Overview
Lay the startup error message on the open book, keeping the one `MaterialApp`, the message
`Text` and its key.

### Changes Required:

#### 1. `StartupErrorApp`
**File**: `lib/main.dart:68-98`

```dart
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      theme: storybookTheme(),
      darkTheme: candlelightTheme(),
      // The home route: the book shows no ribbon and Esc does nothing.
      home: OpenBook.pages(
        title: appTitle,
        left: [
          Text(newerData ? _newerMessage : _message,
              key: const Key('startup-error')),
          const SizedBox(height: StorybookSpacing.page),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ),
        ],
      ),
    );
  }
```

- The message is no longer centred (`textAlign` goes): it reads as a page paragraph. Wording,
  key, button label and callback unchanged. Import `theme/open_book.dart`.
- On a spread the right page is empty, as for the other screens' loading states.

#### 2. Tests
Existing tests pass unedited: `client_robustness_test.dart:213-222` (one pump, key found, tap
"Try again"), `newer_database_test.dart:70-80` (`widget<Text>` on the key),
`storybook_theme_test.dart:507-531` (one `MaterialApp`; theme at the key, day and dark).

**File**: `test/client_robustness_test.dart`, add a `book` group next to the existing test
(no database is opened):
- **spread** 1280×800: `startup-error` and "Try again" under `open-book-page-0`; `find.byType(
  AppBar)` nothing; 'AzeRPG' heading once; `find.byTooltip('Back')` nothing; sending Esc
  leaves the screen in place and `onRetry` uncalled.
- **phone** 412×915, text scale 2, `newerData: true` (the longer message), the app's own
  storybook theme: `takeException()` null; "Try again" reachable with `scrollUntilVisible` on
  page 0 and tapping it calls `onRetry`.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/client_robustness_test.dart test/newer_database_test.dart test/storybook_theme_test.dart` passes
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/main.dart` prints nothing
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes (rerun rule for `test/local_cache_test.dart`)

#### Manual Verification:
- [ ] Windows: start the app while another copy holds the database (or with the data folder
      read-only): the message and "Try again" show on the open book with "AzeRPG" as the page
      heading, day and dark; Try again starts the app once the cause is gone.
- [ ] A phone-width window: one page, message then button; nothing clipped.

**Implementation Note**: pause for the human to confirm the manual checks before Phase 4.

---

## Phase 4: Credits and licenses in the book; docs; final gate

### Overview
Replace `showLicensePage` with two book pages built from `LicenseRegistry`: the credits page
(app and package list) and a licence text page per package.

### Changes Required:

#### 1. Credits screens
**File**: `lib/screens/credits_page.dart` (new)

```dart
/// The packages in [entries] with their licences, sorted by name without
/// case. An entry that names several packages is listed under each, as
/// Flutter's license page lists it.
List<(String, List<LicenseEntry>)> licensesByPackage(List<LicenseEntry> entries) { ... }

/// Credits and licenses (#371): the app, its version, the bundled fonts and
/// art, and every package whose licence ships with it. Each package opens
/// its licence text on its own page.
class CreditsPage extends StatefulWidget {
  const CreditsPage(
      {required this.name, required this.version, required this.legalese, super.key});
  final String name, version, legalese;
  ...
}
```

State: `initState` collects `LicenseRegistry.licenses.toList()` into
`List<(String, List<LicenseEntry>)>? _packages`; on error sets `_failed = true`.
`build` always returns:

```dart
    OpenBook.pages(
      title: 'Credits and licenses',
      left: [
        Text(widget.name, style: textTheme.titleLarge),
        Text(widget.version),
        const SizedBox(height: StorybookSpacing.small),
        Text(widget.legalese),
        const SizedBox(height: StorybookSpacing.page),
        if (_failed) const ErrorText('The licenses could not be loaded.')
        else if (packages == null) const Center(child: CircularProgressIndicator())
        else for (final p in bundled) _PackageTile(p),
      ],
      right: [
        if (others.isNotEmpty) ...[
          Semantics(header: true, child: Text('Packages', style: textTheme.titleMedium)),
          for (final p in others) _PackageTile(p),
        ],
      ],
    )
```

- `bundled`: the packages whose name is in `bundledLicenses` (import
  `../services/bundled_licenses.dart`), in that list's order. `others`: the rest, sorted. So the
  legalese "see their licenses below" stays true on both layouts.
- `_PackageTile`: `ListTile(key: Key('credits-package-$name'), title: Text(name), subtitle:
  Text(count == 1 ? '1 license' : '$count licenses'), onTap: push LicenseTextPage)`, pushed with
  `MaterialPageRoute`, on both layouts (no selection state).

```dart
/// One package's licence texts, flowing across the book's pages.
class LicenseTextPage extends StatefulWidget {
  const LicenseTextPage({required this.package, required this.entries, super.key});
  ...
}
```

- State: `initState` parses each entry's paragraphs one at a time with
  `SchedulerBinding.instance.scheduleTask(() => entry.paragraphs.toList(), Priority.animation)`
  (as Flutter's license page does, so a long licence does not freeze the frame), then
  `setState`.
- `build` returns `OpenBook.flow(title: widget.package, children: loading ? [spinner] :
  paragraphs)`: one widget per paragraph (never one big `Text`), each `Text(p.text)` in
  `bodyMedium`, indented `StorybookSpacing.page * p.indent`, centred when `p.indent ==
  LicenseParagraph.centeredIndent`; a `Divider(color: outlineVariant)` between entries.
- Licence text uses the body face, not `textTheme.code`.

#### 2. Opener
**File**: `lib/main.dart:225-232`

```dart
  void _openCredits(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CreditsPage(
        name: appTitle,
        version: appVersionLabel(),
        legalese: 'Fonts and artwork: see their licenses below.',
      ),
    ));
  }
```

#### 3. Tests
**File**: `test/main_menu_test.dart:137`: `find.byType(LicensePage)` → `find.byType(
CreditsPage)`; keep `find.text(appVersionLabel())` (now on the left page). Also assert
`find.text('Credits and licenses')` is found inside `OpenBook`. Change nothing else.

**File**: `test/credits_page_test.dart` (new). `setUp`: `LicenseRegistry.reset()`, then add
fakes with `LicenseRegistry.addLicense`: `['Spectral']` (an OFL line), `['AzeRPG artwork']`,
`['alpha']`, `['beta', 'alpha']` (shared), `['Zeta']`, and a long `['big']` entry of 400
paragraphs; `addTearDown(LicenseRegistry.reset)`. No database is opened.
- **grouping** (unit): `licensesByPackage` lists `alpha` with 2 entries, `beta` with 1; every
  package of every entry appears once; order is case-insensitive.
- **spread** 1280×800: name, version, legalese, `credits-package-Spectral` and
  `credits-package-AzeRPG artwork` under `open-book-page-0`; 'Packages', `credits-package-alpha`
  ('2 licenses'), `beta`, `Zeta` under `open-book-page-1`; no `AppBar`.
- **text**: tap `credits-package-alpha`: a `LicenseTextPage` titled 'alpha' shows both entries'
  text; `pageBack()` returns to `CreditsPage`.
- **long**: open `big`: no exception; its last paragraph is reachable by
  `scrollUntilVisible` on the right page of the spread.
- **failure**: a licence stream that throws: 'The licenses could not be loaded.' shows; no
  exception escapes.
- **phone** 412×915, `storybookTheme()`, text scale 2: `CreditsPage` and `LicenseTextPage`
  (`alpha`) each: `takeException()` null, `open-book-page-1` absent, the last tile/paragraph
  reachable with `scrollUntilVisible` on page 0.

#### 4. Docs
**File**: `docs/design/storybook-theme.md`
- Fonts table: add a row "Platform monospace (`monospace`, then Consolas, Courier New, DejaVu
  Sans Mono, Noto Sans Mono) | `StorybookFonts.mono`, read as `textTheme.code` | Copyable
  diagnostic text: crash reports and turn events. Not bundled; looks differ per platform."
- "Open-book frame" screen list: add Turn events, the startup error screen
  (`StartupErrorApp`), and Credits and licenses (`CreditsPage`, `LicenseTextPage`).
- After the dialogs rule: "Snack bars and banners are parchment notes from the theme
  (`snackBarTheme`, `bannerTheme`). Don't style them per screen; show results with
  `context.showMessage` (`screens/widgets/messages.dart`)."
- "Rules for later M7 work": "Set copyable diagnostic text in `textTheme.code`; don't name a
  monospace family in a screen."

`CREDITS.md` is unchanged (no new bundled asset).

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/credits_page_test.dart test/main_menu_test.dart test/bundled_licenses_test.dart test/app_build_test.dart test/storybook_theme_test.dart` passes
- [x] `git grep -n "showLicensePage\|LicensePage(" -- client/lib` prints nothing
- [x] `git grep -n "AppBar(\|Scaffold(" -- client/lib/main.dart client/lib/screens/turn_events_page.dart client/lib/screens/credits_page.dart` prints nothing
- [x] `git grep -nE "Color\(0x|fontFamily" -- client/lib/screens/credits_page.dart client/lib/screens/turn_events_page.dart client/lib/screens/crash_reports_page.dart` prints nothing
- [x] `git diff main -- client/lib/screens/conversation_page.dart` is empty
- [x] `git diff --stat main -- client/test` shows edits only to test files named in this plan,
      and `git diff main -- client/test | grep -c "^-.*testWidgets("` is 0 (no test removed)
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes. If `test/local_cache_test.dart` times out, rerun it alone
      and then the gate.
- [ ] Optional, on Windows before the PR: `pwsh tools/check.ps1 -Release`.

#### Manual Verification:
- [ ] Windows, an installed or `flutter run` build with networking off: Tools → Credits and
      licenses: the app name, version and legalese, then IM Fell English, Spectral and AzeRPG
      artwork on the left; every other package on the right. Opening Spectral shows the SIL Open
      Font License; opening a large package (e.g. the Flutter engine's) shows its full text
      across the pages without a long freeze; ribbon and Esc go back.
- [ ] Phone, largest font: credits on one page, then the licence page; nothing clipped.
- [ ] Spot-check: the number of packages roughly matches the old page's list (no licence lost).

**Implementation Note**: after automated verification passes, pause for the human to confirm
the manual checks before opening the pull request. PR body: **"Closes #340"**, listing the four
checklist items above and noting that the play screen's banner placement stays with #339.

---

## Testing Strategy

### Theme tests:
- Note themes (snack bar and banner) under both themes; notes contrast read from the theme;
  `textTheme.code` family, fallbacks and size.

### Widget tests (`book` groups):
- Turn events: spread placement, actions, monospace JSON, loading, phone, back.
- Crash reports: monospace report text.
- Startup error: spread, no ribbon/Esc, phone with the longer message.
- Credits: grouping unit test, spread placement, licence text route, a long licence, failure,
  phone for both pages.

### Large-text overflows (binding rule for the implementer)
Each converted screen has a 412×915, text-scale-2 test under `storybookTheme()`. If one finds
an overflow, fix it in this PR **only if** the fix re-arranges or wraps content (for example a
`Wrap` instead of a `Row`, `Flexible` around a label) and keeps every action, tooltip, key and
text unchanged. Record the fix as an addendum to Decision 10 (date, what overflowed, what
moved). Anything bigger (a control replaced, an action hidden or removed, wording changed, new
`OpenBook` API) stops implementation for the owner. Likely candidates: long turn-event titles
in `ExpansionTile`, the monospace JSON's long lines (`SelectableText` wraps, so none expected),
and the credits `ListTile` subtitles.

### Manual Testing Steps:
1. Windows by day and in dark mode: each screen across the 720 px breakpoint; a snack bar on a
   book page and on the play screen; the connect banner.
2. Android phone, largest font: turn events, credits, licence text, a snack bar.
3. Linux or Android: monospace columns line up in the turn-event JSON.

## Performance Considerations

- Licence paragraphs are parsed one entry per scheduled task and built as separate list
  children, so the largest licence neither blocks a frame for long nor lays out one huge
  `Text`. The credits list collects `LicenseRegistry.licenses` once per visit, as
  `LicensePage` did.
- The note themes and `textTheme.code` cost nothing at run time.

## Migration Notes

None. No stored data, routes or service APIs change. `showLicensePage` is no longer called;
`registerBundledLicenses` and the registry contents are unchanged.

## Decisions Made Autonomously

Each entry: the choice. Why. Revisit.

1. **Monospace source (research Q1).** Use the platform's `monospace` family with fallbacks
   Consolas, Courier New, DejaVu Sans Mono, Noto Sans Mono. No font is bundled. Why: no bytes,
   no licence or credits change, works offline (system fonts); Android and Linux resolve
   `monospace`, and Windows ships Consolas and Courier New. Revisit: if a platform shows a
   proportional face (manual check in Phase 2), bundle an OFL monospace font within the
   573,396 B headroom.
2. **Where the monospace style lives (Q2).** `StorybookFonts.mono`/`monoFallback` plus one
   `TextTheme.code` getter in `storybook_theme.dart`, at `bodySmall` size. Used only for crash
   report text and turn-event JSON; licence text stays in the body face. Why: one place, and
   screens read it from `textTheme` as the design rules require; an extension getter also works
   in bare `MaterialApp` tests, unlike a `ThemeExtension`. Revisit: if more diagnostic text
   appears, reuse `code`.
3. **Turn events layout (Q3).** Mirror crash reports: intro left, events right, copy-all and
   clear in `actions:` with the same keys, tooltips and enabled rules. No per-event copy
   button. Why: no new features. Revisit: if players need to share one event, add a per-event
   copy like crash reports'.
4. **"Plain" rows (Q4).** Keep `Card` + `ExpansionTile` on both support screens; "plain" means
   no decoration beyond the book and a monospace body. No card or expansion-tile theme. Why:
   finders and behaviour unchanged; earlier batches left these on M3 defaults. Revisit: in the
   art polish (#363) if cards look heavy on the page.
5. **Startup error in the book (Q5).** `OpenBook.pages` as the home of its one `MaterialApp`,
   heading "AzeRPG", message and "Try again" on the left page, no ribbon or actions; the
   `startup-error` key stays on a `Text`. The message is left-aligned like page text and the
   button aligned to the start. Why: the book needs no services; tests keep their finders.
   Revisit: if the empty right page on wide windows looks odd, use `OpenBook.flow` with
   `splitAt` past the end, or centre the message.
6. **Parchment-note look (Q6).** Theme only: snack bars floating, `surfaceContainerHighest`,
   `onSurface` Spectral text, `primary` action, radius 8 with an `outlineVariant` edge, 16 px
   inset; banners `surfaceContainerHighest` with the `outlineVariant` divider, no border
   (`MaterialBannerThemeData` has no shape). Why: darker parchment reads as a slip laid on the
   page and every pair already passes AA in both schemes; a new `notes` contrast test reads the
   theme. Revisit: if the owner wants bordered banners, wrap them per widget in #339.
7. **Direct snack bars (Q7).** Convert the three outside the play screen (crash reports, turn
   events, character setup) to `context.showMessage`; leave the four in `conversation_page.dart`.
   Why: one helper for results; the theme restyles all seven anyway. Revisit: #339 converts
   the play screen's.
8. **Play-screen boundary with #339 (Q8).** No edit to `conversation_page.dart`; its banners
   change look through `bannerTheme` only, and their placement stays with #339. `_PacingPrompt`,
   `_OfflineNotice`, `_SessionCostBar` and `_Notice` are not banners and are untouched.
   `messages.dart` is unchanged (the issue's "banners in `widgets/messages.dart`" is
   inaccurate: it holds none). Why: orchestrator guidance; a theme reaches them. Revisit: if
   #339 wants note-styled notices, it styles them from the theme.
9. **Credits and licenses in the book (Q9).** Replace `showLicensePage` with `CreditsPage` (app,
   version, legalese and bundled fonts/art on the left; other packages, sorted, on the right)
   and a pushed `LicenseTextPage` (`OpenBook.flow` of paragraphs) for every layout. Grouping
   copies `LicensePage`'s rule, so no licence is lost; a unit test checks it. Why: the issue
   asks for the book; theming `LicensePage` would keep a stock `AppBar` master-detail. Cost: a
   new screen and losing Flutter's built-in "Powered by Flutter" header. Revisit: if keeping
   up with `LicensePage` behaviour (e.g. text search) becomes work, go back to
   `showLicensePage` with theming.
   *Addendum (2026-12-10, implementation):* under `flutter test` the registry
   held only the test's fakes, as assumed, and the grouping unit test checks
   that every package of every entry is listed with that entry. One setup
   difference: a collector returning `Stream.error(...)` delivers its error to
   `LicenseRegistry.licenses` only outside the test's fake-async zone, so the
   page stayed loading until the test ended. The failure test therefore uses
   an `async*` collector that throws (the shape `registerBundledLicenses` would
   fail in); the page's failure handling is unchanged.
10. **Tests and large-text overflows (Q10).** Existing tests keep their bare `MaterialApp` and
    sizes; only `main_menu_test`'s `LicensePage` finder changes (to `CreditsPage`). New `book`
    tests per screen include a 412×915, text-scale-2 test under `storybookTheme()`; theme tests
    cover the notes and `code`. An overflow found there is fixed in this PR only by
    re-arranging or wrapping content, keeping every action, tooltip, key and text, recorded
    here as an addendum; anything bigger stops implementation. The banner tests pump a bare
    `MaterialApp`, so the theme test pumps a `MaterialBanner` itself. Why: earlier batches'
    policy. Revisit: if many tests need taller views, add a shared helper.
11. **Wording.** No existing text, key or tooltip changes. The credits pages add four
    strings: 'Packages', '1 license'/'N licenses' (as `LicensePage` showed) and 'The licenses
    could not be loaded.'. Why: a list without a section label or count would hide what
    `LicensePage` showed; a failed load needs a message. Revisit: copy review.
12. **PR scope.** "Closes #340", listing Crash reports and Turn events, Startup error, Snack
    bars and banners, and Credits and licenses (#371). Why: this is the last #340 batch.
    Revisit: if the owner wants #340 open until #339's banner placement lands, change to
    "Part of #340".

## References

- Issue: mthous72/AzeRPG#340 (M7). Related: #335, #338, #339, #363, #371, #392.
- Research: `thoughts/shared/research/2026-12-10-issue-340-support-and-messages-research.md`
- Prior plans: `thoughts/shared/plans/2026-12-10-issue-340-setup-flow-into-book-plan.md`
  (decisions 6, 8, 9, 10), `thoughts/shared/plans/2026-12-10-issue-340-settings-into-book-plan.md`,
  `thoughts/shared/plans/2026-12-10-issue-340-campaign-views-into-book-plan.md`,
  `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md`
- Frame: `client/lib/theme/open_book.dart:169-211, 276-313`
- Theme: `client/lib/theme/storybook_theme.dart:6-12, 67-112`
- Screens: `client/lib/screens/crash_reports_page.dart:32-108`,
  `client/lib/screens/turn_events_page.dart:33-126`, `client/lib/main.dart:49-99, 225-232`,
  `client/lib/screens/character_setup_page.dart:166`,
  `client/lib/screens/conversation_page.dart:418-421, 604-624, 680-698` (read only)
- Licences: `client/lib/services/bundled_licenses.dart`
- material_ui 1.13.0: `lib/src/snack_bar.dart:675-699`,
  `lib/src/generated/snackbar_defaults_m3.g.dart`, `lib/src/generated/banner_defaults_m3.g.dart`
- Tests: `client/test/storybook_theme_test.dart:55-205, 469-531`,
  `client/test/turn_events_test.dart:190-307`, `client/test/crash_reports_test.dart:208-294`,
  `client/test/open_book_test.dart:20-35, 753-785`, `client/test/main_menu_test.dart:128-139`,
  `client/test/client_robustness_test.dart:213-222`, `client/test/newer_database_test.dart:70-80`
- Docs: `docs/design/storybook-theme.md`
- Gate: `tools/check.ps1:146-190`
