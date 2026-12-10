---
date: 2026-12-10T10:55:59-05:00
researcher: mhouston-motzengineering
git_commit: 4df17c1ec28b626948a9a3f2257f612484e7c94d
branch: feat/issue-335-open-book-frame
repository: AzeRPG
topic: "ISSUE-335: open-book page frame for menus and interfaces"
tags: [research, codebase, theme, open-book, art, assets, pubspec, screens, navigation, responsive, accessibility, widget-tests, m7]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: ISSUE-335 — open-book page frame for menus and interfaces

**Date**: 2026-12-10T10:55:59-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 4df17c1 (main after PR #375, the storybook theme for #332)
**Branch**: feat/issue-335-open-book-frame
**Repository**: AzeRPG (mthous72/AzeRPG)

## Research Question

GitHub issue #335 (milestone M7 — Pretty UI): add a reusable `OpenBook` page frame
(for example `client/lib/theme/open_book.dart`) that screens use in place of a bare
`Scaffold` body. It draws the table surface and the open-book art from #333 and puts the
screen's content on the pages. Wide layouts get a two-page spread (separate left and right
pages, or one column flowing across both); narrow layouts (phone portrait) get a single
page; the break point is chosen by available width. Pages scroll inside a fixed frame, the
frame supplies safe padding away from the spine and edges, and keyboard, screen readers and
text scaling keep working. Book chrome replaces the `AppBar` (title as a page heading,
back/close as a ribbon bookmark or edge control); Android system back and Esc on Windows
still go back. Dialogs and sheets (confirmations, the randomize settings dialog) appear as
parchment slips or cards. Widget tests cover a wide spread, a phone-size single page, and
no overflow with large text.

This document maps what exists today: the #332 theme, the #333 art and how its pieces join,
every screen's scaffold, back, keyboard and dialog handling, responsive and accessibility
code, how tests size the screen, the sibling issues' scopes, and how checks run.

Paths are relative to the repository root. `lib/…` and `test/…` mean `client/lib/…` and
`client/test/…`.

## Summary

- **The theme is in place and anticipates #335.** `lib/theme/storybook_theme.dart` (177
  lines) defines `StorybookFonts`, `StorybookSpacing` (8/12/16/24, `pageMargin` =
  `EdgeInsets.all(16)`), `StorybookRadii` (4/8/12), and a `StorybookArt` `ThemeExtension`
  with `deskTint` and `pageTint` whose doc comment names "the page frame (#335)". Both
  tints are transparent by day; candlelight uses `deskTint 0xB3140E0A` and `pageTint
  0xD91E1611`. Material comes from `package:material_ui/material_ui.dart`, not
  `package:flutter/material.dart`.
- **The art is in the repository but not in the build.** `client/assets/images/book/`
  holds 17 WebPs at 1x plus `2.0x/` and `3.0x/` variants (51 files, 2,894,782 bytes, just
  under the 3 MB M7 art budget). `client/pubspec.yaml` declares only the two font
  `OFL.txt` assets and the fonts. No Dart code loads an image asset (`Image.asset`,
  `AssetImage`, `rootBundle` all absent from `lib/`).
- **The frame pieces are a nine-slice plus spine.** Corners 40×34 logical px; north/south
  edges 64×34 and west/east edges 40×64, repeated on their long axis and clipped; spine
  26×35 repeated vertically between 26×34 caps; `page-fill` a 256×256 tile inset 8 px from
  the frame's outer edge; `desk-walnut` a 512×512 tile. `docs/art/README.md` says #335
  reserves 40 px at the outer sides, 34 px top and bottom, the full 26 px spine in a
  spread, then the content margin. Portrait puts the spine and caps at the left edge and
  drops the west edge and west corners. `tools/art/preview_storybook.py` composes both
  layouts and is the only working reference implementation of the layout.
- **Every screen is a stock `Scaffold` + `AppBar`.** 17 `AppBar(` calls across `main.dart`
  and 12 screen files; none sets `leading:`, so back is always the default `AppBar` back
  button. The only `PopScope` is `character_setup_page.dart:281`. There is no keyboard
  shortcut handling anywhere (no `Shortcuts`, `CallbackShortcuts`, `LogicalKeyboardKey`),
  so Esc does nothing today. No `MediaQuery`, `OrientationBuilder` or `textScaler` use in
  `lib/`. The one `LayoutBuilder` is `character_card_editor_view.dart:32` with an 840 px
  breakpoint for a form/details two-pane.
- **Tests size the view two ways and never set text scale.** `tester.view.physicalSize` +
  `devicePixelRatio = 1` + `addTearDown(tester.view.reset)`, or
  `tester.binding.setSurfaceSize(...)`. No test sets a text scaler, no golden tests, and no
  test looks for `AppBar` or `BackButton` by type, but `tester.pageBack()` (needs a back
  button) is used in two tests and many tests find `AppBar` actions by tooltip. Checks run
  with `pwsh tools/check.ps1` (pub get, format, analyze, `flutter test`).
- **Scope split from the sibling issues.** #340 lists every screen except the play screen
  (including campaign settings and the randomize dialog) as moving into the book; #339
  owns the play screen; #337 owns the main menu (`CampaignsPage`); #338 owns routes and
  transitions; #371 the credits screen; #363/#367 the art. #335's own text names the
  randomize settings dialog and "confirmations" as examples of dialogs that look like
  parchment slips, which overlaps #340's checklist (see Open Questions).

## Detailed Findings

### 1. The #332 storybook theme (`lib/theme/storybook_theme.dart`)

- `StorybookFonts.heading = 'IM Fell English'`, `StorybookFonts.body = 'Spectral'`
  (`:6-12`).
- `StorybookSpacing`: `small 8`, `medium 12`, `page 16`, `large 24`, and `pageMargin =
  EdgeInsets.all(page)` (`:16-24`). The comment says the values match those the screens
  already use; the screens still use literal `EdgeInsets` (the #332 plan chose not to edit
  `lib/screens/`).
- `StorybookRadii`: `small 4`, `medium 8`, `large 12` as `Radius.circular` (`:27-31`).
- `StorybookArt extends ThemeExtension<StorybookArt>` (`:33-59`): `deskTint` "laid over the
  desk and the book's border", `pageTint` "laid over the parchment reading area", with
  `copyWith` and `lerp` (`Color.lerp`). The class doc reads "Tints the page frame (#335)
  lays over the book art. Transparent by day."
- `storybookTheme()` / `candlelightTheme()` (`:62-73`) build `ThemeData(useMaterial3: true,
  colorScheme, fontFamily: body, textTheme: _headings, extensions: [art])`. `_headings` sets
  the heading face on `display*`, `headline*` and `titleLarge` only (`:78-86`), so
  `titleLarge` (the `AppBar` and dialog title style) is IM Fell English.
- `_dayArt` tints are `0x00000000`; `_candlelightArt` is `deskTint 0xB3140E0A`, `pageTint
  0xD91E1611` (`:88-96`).
- Day `ColorScheme` (`:100-137`): `surface 0xFFF4E8CF`, `onSurface 0xFF2E1F12`, `primary
  0xFF7B1E22` (oxblood), `secondary 0xFF6B4423`, `tertiary 0xFF2F5233`, full
  `surfaceContainer*` set, `surfaceTint` transparent. Candlelight (`:140-177`): `surface
  0xFF1E1611`, `onSurface 0xFFE9D9B6`.
- No component themes are set (no `dialogTheme`, `appBarTheme`, `cardTheme`,
  `bottomSheetTheme`); components use Material 3 defaults coloured by the scheme.
- `lib/main.dart:66-72` (`StartupErrorApp`) and `:123-132` (`AzeRpgApp`) pass `theme:
  storybookTheme(), darkTheme: candlelightTheme()`; there is no `themeMode` and no in-app
  theme setting.

**Theme tests** (`test/storybook_theme_test.dart`): WCAG contrast for text pairs (4.5:1) and
outlines (3:1) for both schemes (`:55-154`), including "the tinted candlelight page keeps
text readable", which blends `pageTint` over `storybookColors.surface` (not over the
`page-fill` pixels) and checks `onSurface`, `onSurfaceVariant`, `primary`, `tertiary`,
`error` at 4.5 and `outline` at 3 (`:131-150`); scheme and brightness (`:163`); fonts
(`:171`); M3 sizes unchanged (`:195`); the extension and its lerp (`:238-258`); pubspec
font families (`:260`); a widget test that draws `Scaffold`/`AppBar`/buttons/`TextField`/
`AlertDialog` and expects `tester.takeException()` to be null (`:272-297`); both apps use
the theme in light and dark (`:299-357`).

Measured for this research: the `page-fill` tile averages RGB (241, 224, 188) ≈ `#F1E0BC`
(1x and 3x; std dev about 1), slightly darker than `surface` `#F4E8CF`. Contrast against
the measured page colour: day `onSurface` 12.2:1, `onSurfaceVariant` 8.2:1, `primary`
7.9:1, `outline` 4.6:1; candlelight with `pageTint` blended over it (≈ `#3D342A`):
`onSurfaceVariant` 6.4:1, `outline` 3.4:1. `desk-walnut` averages RGB (66, 36, 20).

**Design doc** (`docs/design/storybook-theme.md`) rules for later M7 work: read colours
from `colorScheme` and text styles from `textTheme` (no literals, no font family names in
screens); take spacing from `StorybookSpacing` and radii from `StorybookRadii`; read tints
via `Theme.of(context).extension<StorybookArt>()`; add any new text/background pair to the
contrast test; keep `bundled_fonts_test.dart` passing (1.5 MiB font budget).

**#332 plan decisions** (`thoughts/shared/plans/2026-12-10-issue-332-storybook-theme-plan.md`):
spacing and radii are constants, not a `ThemeExtension`, so screens keep `const
EdgeInsets` inside `const` widgets; no screen file edits; Material 3 sizes, shapes,
paddings and elevations unchanged; no golden tests and no real fonts in tests; explicitly
"Not declaring or drawing the book WebPs, and not building the page frame (#335)"; not
moving screens (#340) or the main menu (#337); not changing the art (#333, #363); not
adding `LicenseRegistry` (#371).

### 2. The #333 art (`client/assets/images/book/`, merged in PR #366)

Pixel sizes (1x / 2.0x / 3.0x) and bytes (1x / 2x / 3x):

| Piece | 1x px | 2.0x px | 3.0x px | Mode | Bytes 1x / 2x / 3x |
| --- | --- | --- | --- | --- | --- |
| `frame-nw`, `frame-ne`, `frame-sw`, `frame-se` | 40×34 | 80×68 | 120×102 | RGBA | ~0.8K / ~1.9K / ~3.3K each |
| `frame-north`, `frame-south` | 64×34 | 128×68 | 192×102 | RGBA | 532, 338 / 1450, 1126 / 2428, 2250 |
| `frame-west`, `frame-east` | 40×64 | 80×128 | 120×192 | RGBA | 662, 624 / 2318, 1798 / 3634, 3234 |
| `spine` | 26×35 | 52×70 | 78×105 | RGBA | 284 / 564 / 862 |
| `spine-top`, `spine-bottom` | 26×34 | 52×68 | 78×102 | RGBA | ~570 / ~1.3K / ~2.1K |
| `page-fill` | 256×256 | 512×512 | 768×768 | RGB | 212 / 700 / 1546 |
| `desk-walnut` | 512×512 | 1024×1024 | 1536×1536 | RGB | 89,456 / 357,084 / 706,218 |
| `cover-oxblood-closed` | 360×527 | 720×1054 | 1080×1581 | RGBA | 42,112 / 160,780 / 286,288 |
| `cover-oxblood` | 360×495 | 720×990 | 1080×1485 | RGBA | 35,326 / 129,722 / 222,734 |
| `campaign-green` | 360×527 | 720×1054 | 1080×1581 | RGBA | 50,432 / 133,266 / 209,616 |
| `campaign-brown` | 360×526 | 720×1052 | 1080×1578 | RGBA | 53,210 / 140,654 / 221,146 |

Subtotals: 1x 277,488; 2.0x 939,716; 3.0x 1,677,578; total 2,894,782 bytes (about
105 KB under 3,000,000). The desk alone is 1,152,758 bytes across the three densities; the
frame, spine and page-fill pieces are a few KB each. The covers and campaign books (about
1.68 MB together) are for #337/#338.

**How the pieces join** (`docs/art/README.md`):

- `desk-walnut`: repeat the 512×512 logical tile in both directions behind the books.
- `frame-nw/ne/sw/se`: fixed corners, 40×34 logical.
- `frame-north/south`, `frame-west/east`: repeat on the long axis; clip the final repeat.
- `page-fill`: repeat the 256×256 logical tile behind the frame, inset 8 logical px from
  the frame's outer edge. The frame pieces have a few transparent pixels on their outer
  sides, so without the inset "a thin cream line shows around the book".
- `spine`, `spine-top`, `spine-bottom`: repeat the 26×35 spine vertically; align the fixed
  caps with the top and bottom borders.
- **Insets for #335:** "reserve 40 logical pixels at the outer sides and 34 at top and
  bottom, then add the screen's usual content margin. In a wide spread, reserve the full
  26-pixel spine and add margin on both sides of it. Verify these insets with text scaling
  on a tall portrait phone and a wide window."
- **Candlelight:** same WebPs; lay `deskTint` over the desk and border and `pageTint` over
  `page-fill`.
- **Portrait (single page):** "place the spine and its caps at the left edge, omit the west
  edge and both west corners, and start the horizontal border strips under the midpoint of
  the caps. Keep the right edge and right corners. Reserve 26 logical pixels for the spine
  before adding the content margin."
- `cover-oxblood` is the transparent front cover for #338 (pivot on the left edge);
  `cover-oxblood-closed`, `campaign-green`, `campaign-brown` are for #337.

`docs/art/source/slices.json` gives the crop boxes in the 3840×2160 working master of the
open book: corners e.g. `frame-nw [65,15,365,325]`, edges `frame-north [700,15,1000,325]`,
`frame-west [65,900,365,1200]`, spine caps `[1790,15,2050,325]` /
`[1790,1830,2050,2140]`, spine `[1790,868,2050,1117]`, plus `cover-oxblood
[215,0,2000,2620]` from the closed-book master. The build is
`tools/art/build_storybook_assets.py` (with `prepare_storybook_masters.py`); untouched
sources are in `docs/art/source/` (`open-book-source.png`, `closed-oxblood-source.png`,
`desk-walnut-source.png`, `paper-grain-source.png`).

**Reference composition** (`tools/art/preview_storybook.py:34-51`): spread 1280×720 and
portrait 412×915. Book rectangle inset 18 px from the window on all sides. `page-fill`
tiled at `(x+8, y+8, w-16, h-16)`. North/south strips from `inner` to `right-40`, where
`inner = x+40` (spread) or `x+13` (portrait, the midpoint of the 26 px cap). West/east
edges at `y+34` to `bottom-34`, corners at the four ends; west side skipped in portrait.
Spine at `width//2 - 13` (spread) or `x` (portrait), caps at top and bottom. Output:
`docs/art/previews/m7-rebuild/{spread,portrait,menu}-{1x,3x}.jpg`. Concepts:
`docs/art/concepts/m7-open-book-wide.png`, `m7-single-page-portrait.png`,
`m7-closed-books.png`, `m7-closed-book-portrait.png`.

**Space arithmetic from those numbers** (18 px desk margin, 40/34 frame, 26 spine, 16 px
content margin per side):

| Window (logical) | Layout | Content width per page | Content height |
| --- | --- | --- | --- |
| 1280×720 | spread | ≈ 537 | ≈ 584 |
| 915×412 (phone landscape) | spread | ≈ 354 | ≈ 276 |
| 412×915 (phone portrait) | single | ≈ 278 (412−36−26−40−32) | ≈ 779 |
| 840 wide (card editor breakpoint) | spread | ≈ 316 | — |

**Known art issues that touch #335** (from #363 and #367): the portrait concept has the
spine on the left; #363 says using the full frame in portrait shows page edges on both
sides "like a tray" and asks for an inner-spine piece, noting "This shapes the narrow
layout in #335, so settle it there or before it". The README's portrait recipe (spine at
left, no west edge) is the current workaround. `page-fill` is flat (std dev about 1) and
WebP blocks it; its edges are 1.4–1.8 brightness levels darker, giving a faint grid every
256 logical px (#367). Brass corners are about 15 logical px visually (#363). `spine` is 35
px tall while its caps are 34 (#363). 3x pieces were enlarged from smaller generated
sources and may look soft on high-density screens; #367 asks to check this "once #335
draws the book in Flutter". The runtime folder must stay under 3 MB.

**`pubspec.yaml` today** (`client/pubspec.yaml`): `flutter: uses-material-design: true`,
`assets:` lists only `assets/fonts/im_fell_english/OFL.txt` and
`assets/fonts/spectral/OFL.txt`, and `fonts:` declares the two families. No image asset is
declared. Flutter picks up `2.0x/` and `3.0x/` variants automatically for a declared 1x
path or a declared directory (`assets/images/book/`). `test/bundled_fonts_test.dart`
reads `pubspec.yaml` as text and checks font assets and a 1.5 MiB font budget
(`fontBudgetBytes = 1536 * 1024`, `:8`); there is no test or script that checks the art
budget or image declarations. `tools/check.ps1` has no asset-size check.

### 3. Screens: scaffolds, back, keyboard, dialogs

All screens build `Scaffold(appBar: AppBar(title: Text(...)), body: ...)`. `AppBar(` call
sites (`grep`): `main.dart:71` (StartupErrorApp), `main.dart:222` (CampaignsPage),
`campaign_cast_page.dart:151`, `campaign_creation_page.dart:174`,
`campaign_settings_page.dart:138` and `:143` (loading and loaded), `character_setup_page.dart:287`,
`conversation_page.dart:286`, `crash_reports_page.dart:63`, `journal_page.dart:90`,
`npc_state_page.dart:83`, `openrouter_settings_page.dart:86` and `:95`,
`outline_review_page.dart:328`, `resume_campaign_page.dart:260`,
`snapshot_restore_page.dart:81`, `turn_events_page.dart:84`.

| Screen (file) | Title | AppBar actions | Body | Back / PopScope | Dialogs, sheets, snack bars | List/detail shape |
| --- | --- | --- | --- | --- | --- | --- |
| `StartupErrorApp` (`main.dart:46-95`) | AzeRPG | none | `Center` > `Padding(24)` > `Column(min)`: message + "Try again" | home route, no back | none | no |
| `CampaignsPage` (`main.dart:221-260`) | AzeRPG | none | `SingleChildScrollView` > `Center` > `Column` of 6 buttons | home route | none | no |
| `CampaignSettingsPage` (`campaign_settings_page.dart:136-`) | Campaign settings | none | `ListView(padding 16)` form | default | `RandomizeSettingsDialog` via `showDialog` (`:100`), "Director prompt preview" `AlertDialog` (`:119`), snack bars via `showMessage` (with Undo action) | no |
| `RandomizeSettingsDialog` (`randomize_settings_dialog.dart:112-198`) | Randomize campaign settings | n/a | `AlertDialog` > `SizedBox(width: 520)` > `SingleChildScrollView` > `Column` of `CheckboxListTile`s, seed `TextField` + "Use seed", story and world `TextField`s (6 and 5 lines) | pops `RandomizedSettings` or null | actions Cancel / Regenerate / Apply (`FilledButton`) | no |
| `CampaignCreationPage` (`campaign_creation_page.dart:174`) | New campaign | none | `ListView` | default | none | no |
| `CharacterSetupPage` (`character_setup_page.dart:277-`) | role label or `title` | none; `AppBar.bottom` is a 4 px `LinearProgressIndicator` while busy | `SafeArea` > `ListView(padding 16)` with `CharacterCardEditorView`; `bottomNavigationBar` holds the error text and Attach/Cancel buttons | `PopScope(canPop: !_editor.isDirty, onPopInvokedWithResult: if !didPop _confirmLeave())` (`:281-285`); Cancel calls `maybePop` | "Discard unsaved changes?" `AlertDialog` (`:254`), another `AlertDialog` (`:96`), snack bar (`:162`) | form + details (via the editor view) |
| `CharacterCardEditorView` (`character_card_editor_view.dart:27-58`) | n/a | n/a | `LayoutBuilder`: `maxWidth >= 840` → `Row(form flex 3, gap 24, details flex 2)`, else `Column` | n/a | none | yes, two-pane at 840 |
| `ConversationPage` (`conversation_page.dart:285-`) | Play | up to 8 `IconButton`s (outline, NPC state, NPCs, play style, limits, model, journal, reload) | `Column` > `Expanded(ListView)` transcript + composer (`SafeArea` at `:673`) | default | `_PlayStyleDialog`, `_ContentLimitsDialog`, `CampaignModelDialog`, snack bars and `MaterialBanner`s via `ScaffoldMessenger` (`:208`, `:235`, `:258`, `:263`) | no (chat) |
| `ResumeCampaignPage` (`resume_campaign_page.dart:259`) | Resume campaign | import, export all, refresh | `ListView` of `ListTile`s; `SizedBox(width: 520)` at `:394` | default | `ImportConflictDialog` (`:229`) | list; tap opens `ConversationPage` |
| `SnapshotRestorePage` (`snapshot_restore_page.dart:80-`) | Restore snapshot | none | list; `Scaffold.bottomSheet` message (`:120-124`, `SafeArea`) | default | `AlertDialog` (`:32`) | list |
| `CampaignCastPage` (`campaign_cast_page.dart:151`) | Campaign NPCs | refresh | list with edit/remove | default | `SimpleDialog` (`:71`), `AlertDialog` (`:125`) | list; edit pushes `CharacterSetupPage` |
| `OutlineReviewPage` (`outline_review_page.dart:328`) | Campaign outline | none | hierarchical `ListView` (acts, scenes, beats) | default | `AlertDialog` (`:183`), `_BeatEditDialog`, `_NewBeatDialog`, `PopupMenuButton` (`:312`) | hierarchy, no detail pane |
| `JournalPage` (`journal_page.dart:90`) | Journal | refresh | timeline `ListView` | default | none | timeline |
| `NpcStatePage` (`npc_state_page.dart:83`) | NPC state | refresh | `ListView` | default | none | list |
| `CrashReportsPage` (`crash_reports_page.dart:63`) | Crash reports | clear | `ExpansionTile` list | default | `AlertDialog` (`:39`), snack bar | expandable list |
| `TurnEventsPage` (`turn_events_page.dart:84`) | Turn events | copy, clear | `ExpansionTile` list | default | `AlertDialog` (`:41`), snack bar | expandable list |
| `OpenRouterSettingsPage` (`openrouter_settings_page.dart:86`, `:95`) | OpenRouter settings | none | `ListView` form | default | snack bars via `showMessage` | no |
| `ModelPickerDialog` (`widgets/model_picker.dart:224`) | n/a | n/a | `Dialog` > `ConstrainedBox(maxWidth 640, maxHeight 680)`: search field + `ListView` | pops model id | — | searchable list |
| `CampaignModelDialog` (`widgets/campaign_model_dialog.dart`) | n/a | n/a | `AlertDialog`, Cancel / Save | — | — | no |
| `widgets/messages.dart` | n/a | n/a | `showMessage` extension (`:7`) does `hideCurrentSnackBar` then `showSnackBar`; `ErrorText` is a live-region `Semantics` | — | — | n/a |

Other facts:

- **No `leading:`, no FAB, no `TabBar`, no `showModalBottomSheet`.** The only sheet is
  `SnapshotRestorePage`'s persistent `bottomSheet`.
- **Back today** is the `AppBar`'s automatic back button plus Android system back via the
  `Navigator`. Screens call `Navigator.of(context).pop()` / `maybePop()` in about 9 places
  in `lib/screens/`. Esc has no binding; Flutter's default `DismissIntent` on Esc applies
  only inside dialogs (`ModalRoute` barrier), not to pages.
- **Navigation call sites** (all `MaterialPageRoute` built at the call, plus named routes):
  `main.dart:142-244` (settings, creation, conversation, crash reports, turn events,
  resume; `pushNamed('/settings')` at `:244`); `conversation_page.dart:154` (pushNamed),
  `:169`, `:176`, `:184`, `:270`; `resume_campaign_page.dart:321-341`;
  `campaign_cast_page.dart:93`, `:109`; `campaign_creation_page.dart:77`. `MaterialApp.routes`
  declares `/campaigns` and `/settings` (`main.dart:128-131`). #338 owns changing these.
- **`SafeArea`** is used in `character_setup_page.dart`, `conversation_page.dart:673` and
  `snapshot_restore_page.dart:124`; other bodies rely on `Scaffold`/`AppBar` for insets.

### 4. Responsive and accessibility code

- **Responsive:** one `LayoutBuilder` (`character_card_editor_view.dart:32`, constant
  `wideLayout = 840.0` at `:27`). No `MediaQuery.of/sizeOf`, `OrientationBuilder`,
  platform checks for layout, or other breakpoints in `lib/`. Fixed widths:
  `RandomizeSettingsDialog` `SizedBox(width: 520)` (`:116`), `resume_campaign_page.dart:394`
  `SizedBox(width: 520)`, `ModelPickerDialog` max 640×680 (`model_picker.dart:226`).
- **Text scaling:** no `textScaler`/`textScaleFactor` reads or overrides; Flutter's default
  `MediaQuery` text scaling applies everywhere.
- **Semantics:** `Semantics`/`MergeSemantics`/`ExcludeSemantics` appear in
  `character_card_editor_view` (`_Heading` with `header: true`, `:62-72`), `journal_page`,
  `npc_state_page`, `outline_review_page`, `resume_campaign_page`, and
  `widgets/{campaign_type_choice, play_style_choice, content_limits_editor, director_mode,
  messages}` (`ErrorText` as a live region). The `AppBar` title currently provides each
  screen's route/heading semantics.
- `docs/design/ux-principles.md` exists (not specific to breakpoints or text scale).
  Supported targets (`docs/platform-support.md`): Windows desktop, Android arm64/armv7,
  Linux desktop (validation); macOS deprecated (#315).

### 5. How widget tests set size, text scale and pump pages

- **Size, form A:** `tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1; addTearDown(tester.view.reset);` — helper
  `_useTallView` at `test/campaign_settings_page_test.dart:191-195`; also
  `model_picker_test.dart:37`, `campaign_model_settings_test.dart:204`,
  `campaign_settings_randomizer_test.dart:154`; cascade form in
  `character_card_editor_test.dart:246-249`, `card_repair_test.dart:286`,
  `narrative_characters_test.dart:266`, `narrative_campaign_characters_test.dart:150`.
- **Size, form B:** `await tester.binding.setSurfaceSize(const Size(900, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));` — `director_mode_test.dart:201`,
  `journal_test.dart:418`, `npc_state_page_test.dart:209`, `:344`,
  `outline_edits_test.dart:386`, `outline_review_page_test.dart:157`, `:517`.
- Many tests make the view tall (2400 px) so long `ListView`s build every child; a frame
  that reduces the page area would shrink the visible region in these tests.
- **Text scale:** no test sets one (`TextScaler`, `textScale`, `MediaQuery` absent from
  `test/` and `integration_test/`).
- **Overflow:** no test checks `RenderFlex` overflow explicitly; `expect(tester.takeException(),
  isNull)` at `storybook_theme_test.dart:292` and `character_card_editor_test.dart:562`.
  `FlutterError.onError` is saved/restored only in `crash_reports_test.dart:193-203`.
- **Pumping:** no shared `pumpApp`; each file has a local `open`/`openPage`/`pumpPage`
  helper (about 25 files). Most use bare `MaterialApp(home: Page(...))` with no theme (so no
  `StorybookArt` extension is present in those tests). Only `storybook_theme_test.dart`
  passes `storybookTheme()`/`candlelightTheme()`; full-app tests pump
  `AzeRpgApp(localDatabase: MemoryDatabase())` (`storybook_theme_test.dart:313`,
  `standalone_smoke_test.dart`). Fakes live in `test/support/fakes.dart`,
  `support/memory_database.dart`, `support/app_storage.dart`, `support/png_fixtures.dart`.
  Some tests supply their own `Scaffold` routes (`campaign_opening_page_test.dart:89`,
  `play_connection_test.dart:35`, `character_card_editor_test.dart:255`,
  `content_limits_test.dart:334`).
- **Dependence on AppBar structure:** nothing finds `AppBar` or `BackButton` by type.
  `tester.pageBack()` (finds the default back button) is used at
  `npc_state_page_test.dart:363` and `outline_review_page_test.dart:547`. `find.byTooltip`
  targets `AppBar` actions: 'Reload campaign', 'Reload journal', 'Journal', 'NPC state',
  'Campaign outline', 'Restore snapshot', 'Import campaigns', 'Export all campaigns' (in
  `journal_test`, `npc_state_page_test`, `outline_review_page_test`, `current_scene_test`,
  `hit_points_test`, `pacing_prompt_test`, `campaign_portability_page_test`,
  `resume_campaign_page_test`, `campaign_cast_test:545`); 'Send' (play composer) in
  several play tests. Title text is matched by `find.text` for 'Campaign outline'
  (`outline_review_page_test`), 'Crash reports' (`crash_reports_test`), 'Turn events'
  (`turn_events_test`), 'AzeRPG' (`standalone_smoke_test`); other matches of screen names
  ('Campaign settings', 'Resume campaign', 'New campaign', 'OpenRouter settings') are the
  main-menu button labels.
- **Golden tests:** none. Integration tests: `client/integration_test/first_launch_test.dart`,
  `relaunch_test.dart`, `support/desktop_smoke.dart`.

### 6. Sibling issues and scope boundaries

| Issue | State | What it owns (relevant to #335) |
| --- | --- | --- |
| #337 main menu shows closed old books | open | `CampaignsPage` in `main.dart`: closed books on the table, menu as spine labels/bookmarks/parchment card, "Tools" for crash reports and turn events, Credits (#371). Depends on #332, #333. |
| #338 open, page-turn, close transitions | open | A theme helper (e.g. `bookRoute(...)`) replacing the 17 `MaterialPageRoute` calls and the named routes; 300–450 ms; reduced motion via `MediaQuery.disableAnimations`; open/turn/close into "the open-book frame (#335)". Depends on #335 and #337. |
| #339 play screen reads like a storybook | open | `conversation_page.dart` "uses the open-book frame from #335": story on pages, panels in margins / facing page (wide) / parchment slip (narrow), quill input, banners as parchment notes. Depends on #335. |
| #340 move the remaining screens into the book | open | Checklist: campaign creation; character setup and card editor; campaign NPCs; campaign settings **and the randomize settings dialog**; outline review (table of contents); resume campaign; journal (diary); NPC state; snapshot restore (bookmarks); OpenRouter settings; crash reports and turn events (plain, monospace); `StartupErrorApp`; model picker and campaign model dialog; snack bars and banners in `widgets/messages.dart`; credits (#371). Forms restyled through the theme; "Can land as several PRs". Depends on #335. |
| #363 art polish | open | Inner-spine piece for portrait ("shapes the narrow layout in #335, so settle it there or before it"), grainier page tile, more covers, bigger brass corners, spine height 35 vs caps 34; art under ~3 MB. |
| #367 regenerate art at full resolution | open | New sources, `page-fill` grain/quality and grid fix, lossy desk to save space; check sharpness "once #335 draws the book in Flutter"; runtime folder under 3 MB; keep `slices.json` positions or update them. |
| #371 credits and licenses screen | open | `LicenseRegistry` entries, a Credits entry under #337's quieter entries opening the license page "in the open-book frame (#335)"; "The screen moves into the book with #340." |

`docs/roadmap.md:48` orders M7 as theme (#332), open-book frame (#335), play screen (#339),
main menu (#337), remaining screens (#340), transitions (#338), with art polish (#363)
"where the frame needs it". `docs/roadmap.md:49` says the M8 Places list (#349) and map
view (#350) also need the open-book frame.

From the issue texts: #335's scope is the frame widget, its two layouts, book chrome
(heading, back control, system back and Esc), dialog/sheet styling, asset declaration, and
the three widget tests. Every concrete screen move is listed in #340 or owned by #339
(play) or #337 (main menu). #335 names "the randomize settings dialog" and
"confirmations" as dialog examples while #340 lists campaign settings with the randomize
dialog, and the model picker and campaign model dialog, as moves.

### 7. Running checks locally

`pwsh tools/check.ps1` (from the repository root) runs in `client/` (`:135-149`):
`flutter pub get` (`:138`), `dart format --output=none --set-exit-if-changed .` (`:139`),
`flutter analyze` (`:140`), `flutter test --reporter failures-only` (`:141`); on success
with a clean tree it writes a stamp of the tree hash (`:146`), which the `-FromHook`
pre-push switch uses to skip a repeat (`:125-133`). `-Release` (`:151-262`) builds Windows
(zip + Inno Setup installer), runs `flutter test integration_test -d windows` (`:230`),
builds the Android APK (`:231`) and a Linux build via WSL (`:256`). GitHub Actions is
disabled, so this script is the gate.

## Code References

- `client/lib/theme/storybook_theme.dart:16-24` — `StorybookSpacing` (page margin 16)
- `client/lib/theme/storybook_theme.dart:27-31` — `StorybookRadii`
- `client/lib/theme/storybook_theme.dart:33-59` — `StorybookArt` (deskTint, pageTint)
- `client/lib/theme/storybook_theme.dart:88-96` — day and candlelight tints
- `client/pubspec.yaml` — `flutter:` section; no image assets declared
- `client/assets/images/book/` (+ `2.0x/`, `3.0x/`) — 17 pieces, 2,894,782 bytes total
- `docs/art/README.md` — placement table, #335 insets, candlelight and portrait recipes
- `docs/art/source/slices.json` — crop boxes in the 3840×2160 master
- `tools/art/preview_storybook.py:34-51` — reference spread/portrait composition
- `docs/art/previews/m7-rebuild/spread-1x.jpg`, `portrait-1x.jpg` — rendered previews
- `client/lib/main.dart:46-95` — `StartupErrorApp`
- `client/lib/main.dart:123-132` — `MaterialApp`, theme, routes
- `client/lib/main.dart:221-260` — `CampaignsPage` build
- `client/lib/screens/character_setup_page.dart:281-285` — the only `PopScope`
- `client/lib/screens/character_setup_page.dart:252-273` — "Discard unsaved changes?" dialog
- `client/lib/screens/character_card_editor_view.dart:27-58` — 840 px `LayoutBuilder` two-pane
- `client/lib/screens/randomize_settings_dialog.dart:112-198` — randomize `AlertDialog`
- `client/lib/screens/campaign_settings_page.dart:98-131` — randomize and preview dialogs
- `client/lib/screens/conversation_page.dart:285-` — play `Scaffold` with 8 actions
- `client/lib/screens/snapshot_restore_page.dart:120-124` — persistent `bottomSheet`
- `client/lib/screens/widgets/model_picker.dart:224-226` — `Dialog` 640×680
- `client/lib/screens/widgets/messages.dart:7` — `showMessage` snack bar extension
- `client/test/storybook_theme_test.dart:131-150` — tinted candlelight page contrast
- `client/test/storybook_theme_test.dart:272-297` — controls draw without exceptions
- `client/test/campaign_settings_page_test.dart:191-195` — `_useTallView` sizing helper
- `client/test/npc_state_page_test.dart:363`, `outline_review_page_test.dart:547` — `tester.pageBack()`
- `client/test/bundled_fonts_test.dart:8` — font budget; pubspec-as-text checks
- `tools/check.ps1:135-149` — local quality gate

## Architecture Documentation

- **Theme tokens as constants plus one `ThemeExtension`.** Spacing and radii are `static
  const` so they stay usable in `const` widgets; only the art tints are theme-dependent and
  live in `StorybookArt`. Screens read colours and text styles from `Theme.of(context)`.
- **Page structure is uniform:** every screen is `Scaffold` + `AppBar(title: Text)` + a
  scrolling body (mostly `ListView(padding: EdgeInsets.all(16))`). Actions are `IconButton`s
  with tooltips in `AppBar.actions`. Back relies entirely on the `AppBar`'s implied leading
  button and the `Navigator`; one screen guards pop with `PopScope`.
- **Dialogs** are `AlertDialog`/`SimpleDialog`/`Dialog` opened by `showDialog`, styled only by
  the colour scheme (no `dialogTheme`). Messages go through `ScaffoldMessenger` (snack
  bars, `MaterialBanner`s on the play screen), which needs a `Scaffold` ancestor.
- **Layout by width** exists once (840 px in the card editor), measured with
  `LayoutBuilder` on the available width, not the window or platform.
- **Art pipeline:** generated sources → Pillow build (`tools/art/`) → WebP pieces at
  1x/2x/3x in `client/assets/images/book/`, with placement documented in `docs/art/README.md`
  and demonstrated by `preview_storybook.py`.
- **Tests** wrap pages in a bare `MaterialApp` without the storybook theme, size the view
  with `tester.view` or `setSurfaceSize`, and never load real fonts or images beyond the
  default test asset bundle.

## Historical Context (from thoughts/)

- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md` — mapped the
  pre-theme state; noted the 51 undeclared WebPs (2.9 MB) for #335 and that `docs/art/README.md`
  asked #332 for the candlelight tints.
- `thoughts/shared/plans/2026-12-10-issue-332-storybook-theme-plan.md` — decisions: constants
  for spacing/radii, `StorybookArt` for tints, no screen edits, no golden tests, book WebPs
  and the page frame deferred to #335.
- `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md` and its
  plan — the campaign model dialog (`widgets/campaign_model_dialog.dart`) that #340 lists.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`
- `thoughts/shared/research/2026-12-10-issue-334-campaign-model-settings-research.md`

## Open Questions

1. **Which screens does #335 itself convert?** #340 lists every non-play screen (including
   campaign settings and the randomize dialog) and #339 the play screen; #335's tests need
   at least one consumer, and its text names the randomize dialog and confirmations. Is
   #335 frame-plus-tests only (with a demo/test harness), or does it convert one or two
   screens (e.g. campaign settings + randomize dialog) as the pilot?
2. **Dialog styling scope:** should #335 restyle all dialogs globally through the theme
   (`dialogTheme`, a shared parchment dialog shape), or provide a parchment-slip widget/helper
   that #340 adopts screen by screen?
3. **Portrait spine:** use the README recipe (spine and caps on the left, no west edge) now,
   or wait for/do #363's inner-spine piece?
4. **Break point value:** the card editor uses 840 px; the space table shows a phone in
   landscape (915×412) gives ≈ 354×276 per page. Which width switches to the spread, and
   does a short landscape height also force a single page?
5. **Where the frame lives relative to `Scaffold`:** `ScaffoldMessenger` snack bars, the play
   screen's `MaterialBanner`s and `SnapshotRestorePage.bottomSheet` need a `Scaffold`. Does
   `OpenBook` wrap a `Scaffold` (no `AppBar`) or go inside its body?
6. **Back control form and Esc:** ribbon bookmark vs. edge control; does Esc also close
   dialogs only (existing behaviour) or pop the page, and should `PopScope` guards
   (character setup) still apply to Esc and the book's back control (via `maybePop`)?
7. **Test impact:** `tester.pageBack()` (two tests) relies on the default back button; tall
   `tester.view` sizes assume the body fills the window; most tests have no storybook theme
   (so `StorybookArt` may be absent). Should the frame tolerate a missing extension, and
   should the back control keep a 'Back' tooltip so `pageBack()` keeps working?
8. **Asset declaration scope:** declare the whole `assets/images/book/` directory (includes
   covers for #337/#338) or only the frame pieces? Should #335 add an art-budget test like
   `bundled_fonts_test.dart`?
9. **Contrast proxy:** the tinted-page test blends over `surface` (`#F4E8CF`); the real
   `page-fill` averages `#F1E0BC`. Should the test switch to the measured page colour once
   text sits on the art?
10. **`AppBar` actions:** screens such as the play screen (8 actions), resume (3) and journal
    (1) put actions in the `AppBar`. Where does the frame put screen actions (heading row,
    page margin, edge controls), given #339/#340 restyle the screens later?
