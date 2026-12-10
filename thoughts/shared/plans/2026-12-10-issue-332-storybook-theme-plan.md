---
date: 2026-12-10
author: mhouston-motzengineering (planned autonomously)
issue: mthous72/AzeRPG#332
branch: feat/issue-332-storybook-theme
base_commit: 2dda108
research: thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md
status: ready
---

# Storybook theme: parchment colors and bundled serif fonts (#332) Implementation Plan

## Overview

The app is stock Material 3 in indigo with the platform's default typeface. This plan bundles
two OFL serif fonts (IM Fell English for headings, Spectral for body text), adds one theme file
with a full parchment `ColorScheme`, a "candlelight" dark `ColorScheme`, the text theme and the
spacing, radius and art-tint tokens, and gives both `MaterialApp`s the light theme and the dark
theme. Unit tests prove WCAG AA contrast and the font size budget. No screen file changes.

All paths are relative to `client/` unless they start with `docs/`, `tools/`, `thoughts/` or
name a repository-root file (`CREDITS.md`, `README.md`).

## Current State Analysis

- `appTheme()` (`lib/main.dart:25-27`) is `ThemeData(colorSchemeSeed: Colors.indigo,
  useMaterial3: true)`. It is used at `lib/main.dart:71` (`StartupErrorApp`) and `:127`
  (`AzeRpgApp`). Neither app sets `darkTheme` or `themeMode`. Nothing else references it, tests
  included.
- Material comes from `package:material_ui/material_ui.dart` (1.13.0), not
  `package:flutter/material.dart`. Its `ColorScheme` constructor has the full Material 3 role
  set (`surfaceContainer*`, `surfaceDim`, `surfaceBright`, `surfaceTint`), and `ThemeData`
  applies `fontFamily` to the default text themes before merging a given `textTheme`
  (`material_ui-1.13.0/lib/src/theme_data.dart:604-606`).
- Screens hard-code no color and no font. They read `textTheme` roles (`bodySmall`,
  `bodyMedium`, `titleSmall`, `titleMedium`, `titleLarge`, `headlineSmall`) and the color roles
  `error`, `tertiary`, `onSurfaceVariant`, `secondaryContainer`. One style asks for italic
  (`lib/screens/conversation_page.dart:460-463`). Nothing asks for a weight; Material 3's
  defaults use 400 and 500.
- `pubspec.yaml:32-33` is `flutter: uses-material-design: true` only. There is no
  `assets/fonts/`. `assets/images/book/` holds 51 undeclared WebPs (2.9 MB) for #335.
- No test asserts on theme, color or font. About 90 page tests wrap a page in a bare
  `MaterialApp`. `flutter test` draws all text with the test font.
- The only credits text is `docs/art/README.md:38-44` (art). `docs/art/README.md:18` asks #332
  for a dark brown tint for the desk and border and a dim parchment reading surface in
  candlelight.
- Checks: `pwsh tools/check.ps1` runs `flutter pub get`, `dart format --output=none
  --set-exit-if-changed .`, `flutter analyze`, `flutter test --reporter failures-only` in
  `client/` (`tools/check.ps1:135-149`). GitHub Actions is off, so this is the only gate.

## Desired End State

- `lib/theme/storybook_theme.dart` is the one place that holds colors, fonts, the text theme,
  spacing, radii and art tints. `lib/main.dart` has no `Colors.` and no `ThemeData(`.
- Both apps pass `theme: storybookTheme()` and `darkTheme: candlelightTheme()` and follow the
  system brightness.
- `assets/fonts/` holds four TTFs (999,468 bytes) and two `OFL.txt` files, all declared in
  `pubspec.yaml`. `CREDITS.md` records each font's name, copyright, license and source.
- A unit test fails if any listed text or control pair drops below WCAG AA, if the fonts exceed
  1.5 MiB together, or if a font file and `pubspec.yaml` disagree.
- Every existing test passes without edits. `pwsh tools/check.ps1` passes.

### Key Discoveries:
- Static TTFs only. Many Google Fonts families are now variable-only (Lora, Literata, EB
  Garamond, Libre Baskerville, Merriweather at 4.6 MB). Spectral and IM Fell English are still
  static, so `FontWeight` selects a file with no `FontVariation` work.
- Sizes checked on 2026-12-10 through the GitHub contents API (nothing downloaded):
  `IMFeENrm28P.ttf` 194,992; `Spectral-Regular.ttf` 261,088; `Spectral-Italic.ttf` 270,468;
  `Spectral-Medium.ttf` 272,920. Total 999,468 bytes (976 KiB).
- IM Fell English carries a Reserved Font Name, so a subset could not keep the name. Shipping
  the files unmodified avoids that.
- `Color.computeLuminance()` is the WCAG relative luminance, so a contrast test needs no package.
- Constants, not a `ThemeExtension`, for spacing and radii: screens use `const EdgeInsets`
  inside `const` widgets, which a theme lookup would break.

## What We're NOT Doing

- Not declaring or drawing the book WebPs, and not building the page frame (#335).
- Not adding `LicenseRegistry` entries, a licenses screen or bundled art credits (#371).
- Not changing the main menu (#337) or moving screens into the book (#340).
- Not editing any file under `lib/screens/`, and not replacing the literal `EdgeInsets` there.
- Not changing text sizes, component shapes, paddings or elevations. Material 3 defaults stay.
- Not adding a theme setting to the app. Candlelight follows the system setting only.
- Not subsetting fonts, not installing `fontTools`, not adding a font package or any dependency.
- Not adding golden tests or loading real fonts in tests.
- Not changing the art (#333, #363) or its credits section in `docs/art/README.md`.

## Implementation Approach

Three phases, each passing `check.ps1` by itself: the font files and their records first (no
visible change), then the theme file with its tests (still unused by the apps), then the
two-line wiring in `main.dart`, the app-level tests and the docs. The palette below was
computed against WCAG before writing this plan, so the contrast test should pass as written.

---

## Phase 1: Bundle the fonts, their licenses and the credits file

### Overview
Download four font files and two license texts from a pinned commit of `google/fonts`, declare
them in `pubspec.yaml`, record them in `CREDITS.md`, and test the bundle.

### Changes Required:

#### 1. Font and license files
**Directory**: `assets/fonts/` (new). Keep the upstream file names. Do not modify the files.

All URLs are pinned to `google/fonts` commit `1179807583d55291a13604e30b6affd988d08bb4`
(main on 2026-12-07). Base: `https://raw.githubusercontent.com/google/fonts/1179807583d55291a13604e30b6affd988d08bb4/ofl/`

| Destination | Source (append to base) | Bytes | Git blob SHA |
| --- | --- | --- | --- |
| `assets/fonts/im_fell_english/IMFeENrm28P.ttf` | `imfellenglish/IMFeENrm28P.ttf` | 194,992 | `275d754ed6be5d26e37c6ccdb4934a0930dcbe3f` |
| `assets/fonts/im_fell_english/OFL.txt` | `imfellenglish/OFL.txt` | 4,452 | n/a |
| `assets/fonts/spectral/Spectral-Regular.ttf` | `spectral/Spectral-Regular.ttf` | 261,088 | `25a6c47f8050e4ea3c9713a02a4843a8d6c503d5` |
| `assets/fonts/spectral/Spectral-Italic.ttf` | `spectral/Spectral-Italic.ttf` | 270,468 | `99d6c2def129dea2daa47652c2168c271c7a59a7` |
| `assets/fonts/spectral/Spectral-Medium.ttf` | `spectral/Spectral-Medium.ttf` | 272,920 | `77420e8ea8155bd3a36960a94d6edd1fcc0e3661` |
| `assets/fonts/spectral/OFL.txt` | `spectral/OFL.txt` | 4,392 | `163d3a50c1666a69aac8b9f78dfc7142fb319a27` |

Download with `Invoke-WebRequest -Uri <url> -OutFile <destination>` (or `curl -fL -o`). After
each download run `git hash-object <file>` and compare it with the table. A mismatch means the
wrong file: stop and do not commit it. For the IM Fell `OFL.txt`, check that the first line is
`Copyright (c) 2010, Igino Marini (mail@iginomarini.com)`. The Spectral one starts
`Copyright 2017 The Spectral Project Authors (https://github.com/productiontype/Spectral)`.

Add to `.gitattributes` so Git never rewrites line endings in the license texts or fonts:

```
client/assets/fonts/** -text
```

#### 2. Declare them
**File**: `pubspec.yaml`
**Changes**: Replace the `flutter:` section.

```yaml
flutter:
  uses-material-design: true

  # Each font's license ships beside it (SIL OFL 1.1). See CREDITS.md.
  assets:
    - assets/fonts/im_fell_english/OFL.txt
    - assets/fonts/spectral/OFL.txt

  # Only the weights and styles the theme uses (lib/theme/storybook_theme.dart).
  fonts:
    - family: IM Fell English
      fonts:
        - asset: assets/fonts/im_fell_english/IMFeENrm28P.ttf
    - family: Spectral
      fonts:
        - asset: assets/fonts/spectral/Spectral-Regular.ttf
        - asset: assets/fonts/spectral/Spectral-Italic.ttf
          style: italic
        - asset: assets/fonts/spectral/Spectral-Medium.ttf
          weight: 500
```

The book WebPs are not added here (#335 does that).

#### 3. Credits file
**File**: `CREDITS.md` (new, repository root)
**Changes**: Two sections.

- **Fonts**: a table with one row per family: name; files bundled; copyright line (IM Fell
  English: "© 2007 Igino Marini (www.iginomarini.com), with Reserved Font Name IM FELL English
  Roman"; Spectral: "Copyright 2017 The Spectral Project Authors
  (https://github.com/productiontype/Spectral)", designed by Production Type); license "SIL Open
  Font License 1.1" with the path of the bundled `OFL.txt`; source (the pinned
  `https://github.com/google/fonts/tree/1179807583d55291a13604e30b6affd988d08bb4/ofl/imfellenglish`
  and `.../ofl/spectral`); and "unmodified". One sentence: the fonts are bundled because the app
  plays offline (ADR-010), and the app shows these licenses once #371 lands.
- **Art**: one line linking to `docs/art/README.md#art-credits`. Do not copy or move that text.

#### 4. Test
**File**: `test/bundled_fonts_test.dart` (new). Plain `test()`s using `dart:io`; `flutter test`
runs with `client/` as the working directory.

- Every `.ttf` under `assets/fonts/` is named in `pubspec.yaml` (read as text, match
  `asset: <path>`), and every `asset:` font path in `pubspec.yaml` exists.
- The `.ttf` files total at most `1536 * 1024` bytes (1.5 MiB; the owner raised the budget from about 1 MB on 2026-12-10). The failure message prints each file's size.
- Each font folder has an `OFL.txt` that contains `SIL Open Font License, Version 1.1` and is
  listed under `assets:` in `pubspec.yaml`.
- `../CREDITS.md` names each family (`IM Fell English`, `Spectral`).

### Success Criteria:

#### Automated Verification:
- [x] `git hash-object` of each downloaded file matches the table above
- [x] `cd client; flutter test test/bundled_fonts_test.dart` passes
- [x] `pwsh tools/check.ps1` passes (pub get, format, analyze, all tests)

#### Manual Verification:
- [ ] None for this phase (nothing uses the fonts yet).

---

## Phase 2: The theme file: palette, candlelight, text theme and tokens

### Overview
One new file defines everything visual. One new test file proves contrast and the theme's shape.
The apps do not use it yet.

### Changes Required:

#### 1. Theme file
**File**: `lib/theme/storybook_theme.dart` (new). Imports `package:material_ui/material_ui.dart`.

```dart
/// The bundled font families (pubspec.yaml).
abstract final class StorybookFonts {
  /// Headings: a 17th-century book face.
  static const heading = 'IM Fell English';

  /// Body text and controls.
  static const body = 'Spectral';
}

/// Page margins and gaps, in logical pixels. They match the values the
/// screens already use.
abstract final class StorybookSpacing {
  static const double small = 8;
  static const double medium = 12;
  static const double page = 16;
  static const double large = 24;

  /// The usual content margin of a screen.
  static const pageMargin = EdgeInsets.all(page);
}

/// Corner radii, in logical pixels.
abstract final class StorybookRadii {
  static const small = Radius.circular(4);
  static const medium = Radius.circular(8);
  static const large = Radius.circular(12);
}

/// Tints the page frame (#335) lays over the book art. Transparent by day.
@immutable
class StorybookArt extends ThemeExtension<StorybookArt> {
  const StorybookArt({required this.deskTint, required this.pageTint});

  /// Laid over the desk and the book's border.
  final Color deskTint;

  /// Laid over the parchment reading area. Text on the tinted page must
  /// still meet WCAG AA (see test/storybook_theme_test.dart).
  final Color pageTint;
  // copyWith and lerp (Color.lerp on both fields).
}

/// The storybook look by day: parchment, ink brown and an oxblood ribbon.
ThemeData storybookTheme() => _theme(storybookColors, _dayArt);

/// The storybook look at night: dark leather and dim parchment.
ThemeData candlelightTheme() => _theme(candlelightColors, _candlelightArt);

ThemeData _theme(ColorScheme colors, StorybookArt art) => ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: StorybookFonts.body,
      textTheme: _headings,
      extensions: [art],
    );

const _heading = TextStyle(fontFamily: StorybookFonts.heading);

/// Headings use the book face; every other style keeps the body font.
const _headings = TextTheme(
  displayLarge: _heading, displayMedium: _heading, displaySmall: _heading,
  headlineLarge: _heading, headlineMedium: _heading, headlineSmall: _heading,
  titleLarge: _heading,
);
```

`storybookColors` and `candlelightColors` are public `const ColorScheme(...)` values (the tests
read them). Set every role below explicitly. `shadow` and `scrim` are `Color(0xFF000000)` and
`surfaceTint` is `Color(0x00000000)` in both, so raised surfaces are not tinted red. Leave the
deprecated `background`, `onBackground` and `surfaceVariant` and the `*Fixed*` roles unset.

| Role | Storybook (light) | Candlelight (dark) |
| --- | --- | --- |
| `brightness` | `light` | `dark` |
| `primary` / `onPrimary` | `7B1E22` / `FFF6E6` | `E8A08F` / `4A0E12` |
| `primaryContainer` / `onPrimaryContainer` | `F0C9B8` / `4A0E12` | `6B1D20` / `FADCD2` |
| `secondary` / `onSecondary` | `6B4423` / `FFF6E6` | `D9B98A` / `3A2410` |
| `secondaryContainer` / `onSecondaryContainer` | `E6CFA4` / `3A2410` | `543A1F` / `F1DDB8` |
| `tertiary` / `onTertiary` | `2F5233` / `F6F3E4` | `A9C99A` / `17301B` |
| `tertiaryContainer` / `onTertiaryContainer` | `CFDDB9` / `17301B` | `2F4A31` / `D3E6C4` |
| `error` / `onError` | `A3200F` / `FFFFFF` | `FFB4A8` / `5F150B` |
| `errorContainer` / `onErrorContainer` | `F6D2C4` / `5C1408` | `842418` / `FFDAD3` |
| `surface` / `onSurface` | `F4E8CF` / `2E1F12` | `1E1611` / `E9D9B6` |
| `onSurfaceVariant` | `4E3B27` | `CDBA94` |
| `surfaceDim` / `surfaceBright` | `DDCDAA` / `FBF3E0` | `17100C` / `40332A` |
| `surfaceContainerLowest` / `Low` | `FFF9EA` / `F7EDD8` | `130D09` / `251C15` |
| `surfaceContainer` | `EFE2C6` | `2A2019` |
| `surfaceContainerHigh` / `Highest` | `E9DABB` / `E2D1AE` | `352920` / `40332A` |
| `outline` / `outlineVariant` | `755F44` / `C9B48C` | `9A8562` / `4F4032` |
| `inverseSurface` / `onInverseSurface` | `3A2A1B` / `F4E8CF` | `E9D9B6` / `2E1F12` |
| `inversePrimary` | `F0B3A6` | `7B1E22` |

Art tints: `_dayArt` is transparent for both fields. `_candlelightArt` is
`deskTint: Color(0xB3140E0A)` and `pageTint: Color(0xD91E1611)`. The page tint over the light
parchment (`F4E8CF`) gives about `3E352D`, a dim parchment no lighter than `surfaceBright`.
#335 may tune both values; the test below keeps the page readable.

Computed contrast (worst case over all eight surface roles): light `onSurface` 10.1,
`onSurfaceVariant` 6.8, `primary` 6.5, `secondary` 5.4, `tertiary` 5.6, `error` 4.8, `outline`
3.9; dark 8.7, 6.4, 5.7, 6.5, 6.7, 7.2, 3.4. Every `on*` pair is at least 7.2.

#### 2. Tests
**File**: `test/storybook_theme_test.dart` (new).

```dart
/// WCAG 2.1 contrast ratio of two opaque colors.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
```

For each of `storybookColors` and `candlelightColors` (one loop, both names in the reason text):
- Body text, at least 4.5:1: each of `onSurface`, `onSurfaceVariant`, `primary`, `secondary`,
  `tertiary`, `error` against each of `surface`, `surfaceDim`, `surfaceBright` and the five
  `surfaceContainer*` roles.
- At least 4.5:1: `onPrimary`/`primary`, `onSecondary`/`secondary`, `onTertiary`/`tertiary`,
  `onError`/`error`, each `on*Container`/`*Container`, `onInverseSurface`/`inverseSurface`,
  `inversePrimary`/`inverseSurface`, and `onSurface` and `onSurfaceVariant` on
  `secondaryContainer` (the snapshot page's message sheet).
- Controls, at least 3:1: `outline` against the same eight surfaces.
- The tinted page: `Color.alphaBlend(pageTint, storybookColors.surface)` against the
  candlelight `onSurface`, `onSurfaceVariant`, `primary`, `tertiary`, `error` (4.5) and
  `outline` (3).

Theme shape:
- `storybookTheme().colorScheme == storybookColors`, brightness light;
  `candlelightTheme().colorScheme == candlelightColors`, brightness dark.
- In both: `bodySmall`, `bodyMedium`, `titleMedium`, `titleSmall`, `labelLarge` use
  `StorybookFonts.body`; `titleLarge`, `headlineSmall`, `displayLarge` use
  `StorybookFonts.heading`; font sizes equal those of `ThemeData(useMaterial3: true)`.
- Both themes carry a `StorybookArt` extension; day tints have zero alpha.
- `StorybookFonts.heading` and `.body` each appear as a `family:` in `pubspec.yaml` (ties the
  constants to Phase 1).
- A widget test pumps a `Scaffold` with an `AppBar`, a `FilledButton`, an `OutlinedButton`, a
  `TextField` and an `AlertDialog` under each theme and expects no exception.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/storybook_theme_test.dart test/bundled_fonts_test.dart` passes
- [x] `cd client; flutter analyze` reports no issues
- [x] `pwsh tools/check.ps1` passes

#### Manual Verification:
- [ ] None for this phase (the apps do not use the theme yet).

---

## Phase 3: Give both apps the theme, and document it

### Overview
Replace `appTheme()` in both `MaterialApp`s, test both apps in both brightnesses, and update the
docs.

### Changes Required:

#### 1. Wiring
**File**: `lib/main.dart`
**Changes**:
- Add `import 'theme/storybook_theme.dart';`.
- Delete `appTheme()` and its doc comment (lines 25-27).
- In `StartupErrorApp.build` (line 71) and `_AzeRpgAppState.build` (line 127) replace
  `theme: appTheme(),` with:

```dart
      theme: storybookTheme(),
      darkTheme: candlelightTheme(),
```

`themeMode` is left unset, which is `ThemeMode.system`. No other line changes, and no file under
`lib/screens/` changes.

#### 2. App tests
**File**: `test/storybook_theme_test.dart`, group `apps`:
- `AzeRpgApp(localDatabase: MemoryDatabase())`: the `MaterialApp` has
  `theme.colorScheme == storybookColors`, `darkTheme.colorScheme == candlelightColors`,
  `themeMode == ThemeMode.system`. `Theme.of(tester.element(find.byType(CampaignsPage)))` is
  light by default.
- The same app with `tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark`
  (reset with `addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue)`): the
  page's theme is dark and uses `candlelightColors`; the home screen's buttons are still found.
- `StartupErrorApp(onRetry: () async {})`: the same three `MaterialApp` checks, and
  `Key('startup-error')` is found in light and in dark.

Follow `test/standalone_smoke_test.dart` for how `AzeRpgApp` is pumped and disposed.

#### 3. Docs
- `docs/design/storybook-theme.md` (new, short): the two fonts and what each is for; the color
  roles in words (parchment surfaces, ink text, oxblood primary, leather secondary, green
  tertiary); the rules for later M7 work: read colors from `Theme.of(context).colorScheme`, text
  styles from `textTheme`, margins from `StorybookSpacing`, radii from `StorybookRadii`, art
  tints from `Theme.of(context).extension<StorybookArt>()`; add any new text or control color
  pair to the contrast test; adding a font weight must keep `bundled_fonts_test.dart` passing.
- `docs/art/README.md:18`: reword to name what now exists: candlelight is
  `candlelightTheme()`; #335 lays `StorybookArt.deskTint` over the desk and border and
  `StorybookArt.pageTint` over `page-fill`; contrast is checked by
  `client/test/storybook_theme_test.dart`. Leave the Art credits section as it is.
- `README.md`: leave the roadmap bullet at line 151 (M7 is not finished). If the README has a
  licenses or acknowledgements paragraph, add a link to `CREDITS.md`; otherwise add one line
  under the existing license/contributing links.

### Success Criteria:

#### Automated Verification:
- [x] `cd client; flutter test test/storybook_theme_test.dart test/standalone_smoke_test.dart test/app_services_test.dart test/client_robustness_test.dart test/newer_database_test.dart` passes
- [x] No theme literals remain in the app shell: `git grep -n "Colors\.\|ThemeData(\|appTheme" -- client/lib/main.dart client/lib/screens` prints nothing
- [x] `git diff --stat main -- client/lib/screens client/test` shows no edited existing file (new test files only) (checked against the branch base with `git diff --stat HEAD`, which prints nothing; local `main` is ahead of this branch, so the literal command also lists `client/test/engine/locations_test.dart` from #344, which this branch does not touch)
- [x] `pwsh tools/check.ps1` passes (format, analyze, all tests)

#### Manual Verification:
- [ ] Windows: `cd client; flutter run -d windows`. Every screen shows parchment, ink-brown
      text, oxblood buttons and links; app bar and dialog titles are in IM Fell English; body
      text, buttons and fields are in Spectral; "Your story begins…" is a true italic.
- [ ] Switch Windows to dark mode: the running app turns to candlelight without a restart, and
      text, buttons, fields, chips, dialogs and snack bars stay readable.
- [ ] Android phone or emulator at 360 dp wide, system font size at largest: 12-pixel captions
      (`bodySmall`) are readable, and no screen shows an overflow stripe (home, campaign
      settings, model picker, play screen, journal, cast).
- [ ] The startup error screen (rename the data folder read-only, or run a build with a newer
      database) shows the storybook theme in light and dark.
- [ ] Error text (`ErrorText`) is told apart from oxblood buttons at a glance.
- [ ] With the network off, the fonts still show (nothing is fetched).
- [ ] `flutter build apk --dart-define=AZERPG_PROVIDER_MODE=offline` (or `check.ps1 -Release`
      after commit): the fonts add about 1 MB before compression and the app starts.

**Implementation Note**: after automated verification passes, pause for the human to confirm the
manual checks before opening the pull request.

---

## Testing Strategy

### Unit Tests:
- Contrast of every listed pair in both schemes, and of the tinted candlelight page.
- Theme shape: schemes, brightness, font family per text role, unchanged sizes, art extension.
- Font bundle: files and `pubspec.yaml` agree, size budget, license files, credits file.

### Integration Tests:
- Both apps in light and dark through `platformBrightnessTestValue`.
- The existing `integration_test/` runs (Windows, `check.ps1 -Release`) need no change.

### Manual Testing Steps:
1. Walk every screen in light mode on Windows.
2. Switch the system to dark and walk them again.
3. Repeat the home, play and settings screens on a phone at the largest font size.
4. Turn the network off and restart: fonts still load.

Note: on Windows `flutter test --name "two words"` runs nothing; use one-word group names such
as `apps`.

## Performance Considerations

The fonts add 999,468 bytes to each build before package compression. Flutter loads bundled
fonts lazily at first use. Both `ThemeData`s are rebuilt on each app build, as `appTheme()` was;
the apps rebuild rarely, so no caching is added. #362 measures performance again after M7.

## Migration Notes

None. No stored data, schema or bundle format changes. The Windows installer and Linux build take
whatever `flutter build` emits, so the fonts need no packaging change.

## Decisions Made Autonomously

Each entry: the choice. Why. Revisit.

1. **Fonts.** Headings IM Fell English (roman); body Spectral. Both SIL OFL 1.1, unmodified,
   from `google/fonts` pinned at one commit:
   `https://github.com/google/fonts/tree/1179807583d55291a13604e30b6affd988d08bb4/ofl/imfellenglish`
   and `https://github.com/google/fonts/tree/1179807583d55291a13604e30b6affd988d08bb4/ofl/spectral`
   (file URLs in Phase 1). Why: an antique book face plus a screen-first serif, static TTFs,
   999,468 bytes. Revisit: if Spectral reads thin on a phone, use Crimson Text (same repository).
2. **Accent.** Oxblood `#7B1E22` primary, leather brown secondary, forest green tertiary. Why:
   matches `cover-oxblood`. Revisit: swap primary and tertiary.
3. **Credits file.** Root `CREDITS.md`; each `OFL.txt` beside its font, declared as an asset.
   Why: OFL wants the license shipped with the font, and #371 reads those files. Revisit: if
   #371 wants other paths.
4. **Book WebPs.** Not declared. Why: #335 draws them; declaring adds 2.9 MB unused. Revisit:
   not in #332.
5. **Weights.** Spectral 400, 400 italic, 500; IM Fell 400. Why: exactly what Material 3 and
   the screens request. Revisit: a bold weight later needs subsetting or a smaller body font.
6. **Contrast proof.** A unit test over named pairs in both schemes (4.5:1 text, 3:1 outline).
   Why: repeatable in `check.ps1`. Revisit: add pairs as screens use new roles.
7. **Subsetting.** None; no `fontTools`, no script. Why: under the 1.5 MB budget, and IM Fell's reserved
   name forbids modified copies. Revisit: when a font or weight is added.
8. **Test theme.** Page tests keep the bare `MaterialApp`; new tests cover the theme and both
   apps. Why: the issue says tests pass unchanged. Revisit: goldens with #335.
9. **Spacing and radius tokens.** Defined as constants; screens' literals untouched. Why:
   "screens unchanged"; #335 and #340 adopt them. Revisit: if literals remain after #340.
10. **Candlelight.** Dark leather surfaces with dim-parchment text; `StorybookArt` tints for
    #335. Why: readable dark mode; the art README's "dim parchment surface" becomes a tinted
    page. Revisit: if #335 wants a lighter page.
11. **Error color.** Vermilion `#A3200F`, close to oxblood. Why: both pass AA, and errors carry
    words. Revisit: if errors are confused with buttons.
12. **Type sizes and shapes.** Material 3 defaults kept. Why: layouts stay unchanged. Revisit:
    #340.

13. **Font budget.** Raised from about 1 MB to 1.5 MB by the project owner on 2026-12-10, at plan
    approval. Why: the four files total 999,468 bytes, which left no room for another weight,
    and IM Fell cannot be subsetted under its own name. The bundle itself is unchanged: no
    weight is added in #332. Record the 1.5 MB budget in `CREDITS.md` or the theme docs where
    the plan states the budget. Revisit: when a font or weight is added.

## References

- Issue: mthous72/AzeRPG#332 (M7 — Pretty UI). Related: #333, #335, #337, #340, #371, #362.
- Research: `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`
- Theme today: `client/lib/main.dart:25-27,69-71,125-127`
- Roles screens read: `client/lib/screens/widgets/director_mode.dart:60-70`,
  `client/lib/screens/snapshot_restore_page.dart:123`,
  `client/lib/screens/widgets/messages.dart:24`, `client/lib/screens/conversation_page.dart:460-463`
- App test pattern: `client/test/standalone_smoke_test.dart`, `client/test/client_robustness_test.dart:213-222`
- Art notes for candlelight: `docs/art/README.md:16-18`; standalone rule:
  `docs/decisions/ADR-010-standalone-distributions.md`
- Gate: `tools/check.ps1:135-149`
- Font sources: `https://github.com/google/fonts` at `1179807583d55291a13604e30b6affd988d08bb4`,
  `ofl/imfellenglish` and `ofl/spectral`; license text `https://openfontlicense.org`
