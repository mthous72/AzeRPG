---
date: 2026-12-10T14:33:37-05:00
researcher: mhouston-motzengineering
git_commit: 35fe877a1ceafd87c12c63e0717408b30c0404ba
branch: feat/issue-340-settings-into-book
repository: mthous72/AzeRPG
topic: "#340 batch: settings and forms (campaign settings, randomize dialog, OpenRouter settings, model picker, campaign model dialog) into the open book"
tags: [research, codebase, open-book, storybook-theme, campaign-settings, openrouter-settings, model-picker, forms, issue-340]
status: complete
last_updated: 2026-12-10
last_updated_by: mhouston-motzengineering
---

# Research: #340 batch "settings and forms" into the open book

**Date**: 2026-12-10T14:33:37-05:00
**Researcher**: mhouston-motzengineering
**Git Commit**: 35fe877 (main after #379 and #380 merged)
**Branch**: feat/issue-340-settings-into-book
**Repository**: mthous72/AzeRPG

All paths are relative to `client/` unless they start with `docs/`, `tools/` or `thoughts/`.

## Research Question

Issue #340 (M7, Pretty UI) moves every remaining stock Material screen into the `OpenBook`
frame from #335. This document covers one batch, picked by the project owner:

- Campaign settings and the randomize settings dialog (`lib/screens/campaign_settings_page.dart`,
  `lib/screens/randomize_settings_dialog.dart`)
- OpenRouter settings (`lib/screens/openrouter_settings_page.dart`)
- The model picker and the campaign model dialog (`lib/screens/widgets/model_picker.dart`,
  `lib/screens/widgets/campaign_model_dialog.dart`)

Out of scope: every other screen in #340's list, `widgets/messages.dart` (snack bars and
banners), the startup error screen, credits (#371), the play screen (#339), the main menu
(#337), transitions (#338). Crash reports is already in the book (#335 pilot).

Issue requirements that apply here: forms (text fields, switches, dropdowns, sliders) are
restyled through the theme, not rebuilt, keeping labels, validation and keyboard behaviour;
director-mode content keeps its distinct look; no screen loses a feature or action; list +
details use the two-page spread on wide screens; widget tests are updated, not removed.

## Summary

- Two of the five files are pushed routes with `Scaffold` + `AppBar` + one `ListView`
  (`CampaignSettingsPage`, `OpenRouterSettingsPage`). Each builds a *second*
  `Scaffold`+`AppBar` for its loading state. Neither has app bar actions, a `PopScope`, or any
  unsaved-change guard. The other three are dialogs (`RandomizeSettingsDialog` is an
  `AlertDialog` 520 px wide; `ModelPickerDialog` is a `Dialog` capped at 640×680 with a lazy
  `ListView.builder`; `CampaignModelDialog` is an `AlertDialog`). They already get the
  parchment-slip look from the #335 `dialogTheme`; nothing in them is a page.
- `OpenBook` (merged in #380) has two constructors only: `OpenBook.pages(title, left, right,
  actions)` and `OpenBook.flow(title, children, splitAt, actions)`; there is no unnamed
  `OpenBook(...)` constructor. It builds its own `Scaffold` (no `appBar`, no `bottomSheet`,
  no FAB, no footer, no lazy builder), writes the title as a heading on page 0, shows a ribbon
  back button (tooltip `Back`) only when the route can pop, and an actions strip of small
  widgets at the top of the last page. Each page is its own `ListView` with its own
  `ScrollController`.
- `storybook_theme.dart` sets only colours, fonts/text theme, `dialogTheme`,
  `bottomSheetTheme` and the `StorybookArt` extension. There is no `inputDecorationTheme`,
  checkbox, switch, list tile, button, chip, slider, dropdown/menu, segmented button or
  snack bar theme. The form controls this batch actually uses are `TextField` /
  `InputDecorator` (12 fields), `CheckboxListTile` (randomize sections), `ListTile` (model
  list), and Filled/Outlined/Text buttons. No switch, dropdown, slider, segmented button or chip
  appears in this batch.
- No test in the batch finds an `AppBar`, `BackButton` or tooltip, and none calls `pageBack`.
  What breaks under `OpenBook` is layout-shaped: `campaign_settings_page_test.dart:22` drags
  `find.byType(ListView)` (two page `ListView`s in a spread at the default 800×600 → "too many
  elements"); index-based `find.byType(TextField).at(n)` finders (`:19`, `:46-47`, `:83`, `:89`)
  depend on tree order and on which children the lazy page `ListView`s have built. Every test
  view is ≥ 720 px wide, so every test would see a spread.
- The only director-related content in the batch is the "Preview director context" button and
  its "Director prompt preview" `AlertDialog` (`campaign_settings_page.dart:118-132`, `:221-224`).
  It shows the campaign layer of the director prompt that the player typed; it is not tied to
  the per-campaign director-mode switch (`widgets/director_mode.dart`) and carries no spoiler
  marking today.

## Detailed Findings

### 1. The `OpenBook` API as merged (#335, PR #380) — `lib/theme/open_book.dart`

**Constructors**
- `const OpenBook.pages({required String title, required List<Widget> left, List<Widget> right
  = const [], List<Widget> actions = const [], Key? key})` (`:169-175`). In a spread `left` and
  `right` face each other; on one page `right` follows `left`.
- `OpenBook.flow({required String title, required List<Widget> children, int? splitAt,
  List<Widget> actions = const [], Key? key})` (`:180-192`) forwards to `.pages`, splitting
  `children` at `splitAt` (default `(length + 1) ~/ 2`, clamped; `:212-213`).
- No unnamed constructor, no builder/lazy constructor, no slot for `bottomSheet`,
  `bottomNavigationBar`, `floatingActionButton`, a fixed footer, or per-page headings.
- `OpenBook.layoutOf(context)` (`:208-210`) returns `BookLayout.single`/`spread` from an
  `_OpenBookScope` inherited widget; `single` outside a book.

**Geometry** (`BookGeometry.of`, `:78-127`): spread at available width ≥ 720
(`spreadWidth`, `:130`); book width capped at 1440 (`:133`); chrome strip 48 px
(`chromeHeight`, `:136`) reserved at the top of each page when there is a back ribbon or any
action (`hasChrome`, `:281`). Text inset 16 px (`StorybookSpacing.page`). Desk margin 16 px
(spread) / 8 px (single). System padding (`MediaQuery.paddingOf`) is removed before layout
(`:287-288`).

**Scaffold** (`:283-374`): `Scaffold(backgroundColor: _deskFallback, body: LayoutBuilder(...))`.
No `appBar`. So `ScaffoldMessenger` snack bars (used by `context.showMessage`) and
`resizeToAvoidBottomInset` keep working.

**Heading** (`_PageHeading`, `:389-410`): first child of page 0; `headlineMedium` in
`onSurface`, `Semantics(header: true, namesRoute: true)`, 16 px below; scrolls with the page.

**Ribbon / back** (`_Ribbon`, `:415-457`): shown when
`ModalRoute.of(context)?.impliesAppBarDismissal` (`:279`), i.e. only on a pushed route with
something below it. A bare `MaterialApp(home: ...)` test therefore shows no ribbon. 48 px
`IconButton`, tooltip `MaterialLocalizations.backButtonTooltip` (`Back`) or
`closeButtonTooltip` (`Close`) for a `PageRoute` with `fullscreenDialog` (`:280`), calling
`Navigator.maybePop` so `PopScope` applies.

**Actions** (`_Actions`, `:535-553`): a right-aligned horizontally scrolling `Row` in the last
page's chrome strip (right page in a spread, the only page otherwise). The doc
(`docs/design/storybook-theme.md:35`) says actions are "small `IconButton`s with tooltips".
Semantics order: ribbon 0, page 0 = 1, actions 1.5, page 1 = 2 (`:330-366`).

**Esc** (`_handleKey`, `:247-265`): a `HardwareKeyboard` handler. Only on `KeyDownEvent`
Escape, only while the route is current and can pop. If focus is inside an `EditableText`,
the first Esc only unfocuses and returns; the next Esc calls `Navigator.maybePop`. A dialog
above the page makes the route non-current, so Esc closes only the dialog.

**Pages** (`_Page`, `:500-532`): `FocusTraversalGroup` > transparent `Material` (so ink draws)
> `Scrollbar` > `ListView(controller, primary: false, padding: 16 horizontal, 0 top when
chrome, 16 bottom, children: ...)`. Keys `open-book-page-0` / `open-book-page-1` (`:332`).
`ListView(children:)` uses a `SliverChildListDelegate`, so off-screen children are not built
until scrolled near.

**Art**: `_BookArt` (`:557-669`) in a `RepaintBoundary` + `ExcludeSemantics`; tints from
`Theme.of(context).extension<StorybookArt>()`, transparent when absent (bare `MaterialApp`).

### 2. Worked example — `lib/screens/crash_reports_page.dart`

- `build` returns `OpenBook.pages(title: 'Crash reports', actions: [IconButton(key:
  'crash-reports-clear', tooltip: 'Clear crash reports', ...)], left: [intro Text, SizedBox(16)],
  right: [spinner | 'No crash reports.' | Card(ExpansionTile) per report])` (`:61-109`).
- The loading state is a spinner inside `right`, not a separate Scaffold (`:81-82`).
- Former `AppBar` action moved unchanged (key and tooltip kept) into `actions:`.
- Confirmation `AlertDialog` (`:39-58`) and snack bar (`:32-37`) unchanged.
- `SizedBox(height: 16)` after the intro separates intro and list when both share one page.
- `test/crash_reports_test.dart` passed unedited (plan Phase 4).

### 3. #335 plan decisions that name #340
`thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md`
- "What We're NOT Doing" (`:100-112`): campaign settings and "the randomize dialog's content"
  left for #340; snack bars / `MaterialBanner`s / `widgets/messages.dart` left for #340; "not
  changing the randomize dialog's fixed 520 px width or the model picker's size (#340)".
- Decision 1 (`:571-575`): campaign settings and the randomize dialog's content stay with #340.
- Decision 2 (`:576-580`): dialog styling is global through `dialogTheme`/`bottomSheetTheme`;
  "if #340 wants the paper grain inside dialogs, add a `ParchmentSlip` widget then".
- Decision 5 (`:590-593`): `OpenBook` owns its `Scaffold`; add `bottomSheet`/footer slots when
  #340 moves character setup and snapshot restore (not in this batch).
- Decision 6 (`:594-601`): `Back` tooltip keeps `tester.pageBack()` working; first Esc in a
  text field only unfocuses (owner-approved).
- Decision 7 (`:602-605`): frame tolerates missing `StorybookArt`; "if #340 finds tall-view
  tests losing children to the smaller page area, raise their view sizes there".
- Decision 10 (`:614-617`): actions are small `IconButton`s in the 48 px strip.
- Decision 12 (`:622-625`): screens pass widgets, not a scroll view; "if a long list (journal)
  needs lazy building, add a builder constructor in #340".
- Gate note (`:505-507`): if `test/local_cache_test.dart` times out, rerun it alone, then the
  gate; it flaked during #332 and is unrelated.

The #332 plan (`thoughts/shared/plans/2026-12-10-issue-332-storybook-theme-plan.md`) decision 9
(`:497-498`): spacing/radius tokens defined; screens' literals untouched, "#335 and #340 adopt
them"; decision 12 (`:503-505`): "Type sizes and shapes. Material 3 defaults kept … Revisit:
#340". `docs/design/storybook-theme.md:41-46` "Rules for later M7 work": no colour literals or
font names in screens; margins from `StorybookSpacing`, radii from `StorybookRadii`.

### 4. The theme — `lib/theme/storybook_theme.dart`

Present:
- `StorybookFonts` (heading `IM Fell English`, body `Spectral`) (`:6-12`)
- `StorybookSpacing` small 8 / medium 12 / page 16 / large 24, `pageMargin` (`:16-24`)
- `StorybookRadii` 4 / 8 / 12 (`:27-31`)
- `StorybookArt` extension (deskTint, pageTint) (`:35-59`)
- `_theme(colors, art)` (`:67-88`): `useMaterial3`, `colorScheme`, `fontFamily: body`,
  `textTheme` (headings in IM Fell for display*/headline*/titleLarge, `:93-101`),
  `dialogTheme` (surfaceContainerLow, 8 px radius, outlineVariant edge, `:73-79`),
  `bottomSheetTheme` (same, top corners, `:80-86`), `extensions: [art]`.
- Two `ColorScheme`s, day `storybookColors` (`:115-152`) and `candlelightColors` (`:155-192`),
  both with transparent `surfaceTint`.

Absent (no component theme): `inputDecorationTheme` (text fields, `InputDecorator`),
`checkboxTheme`, `switchTheme`, `radioTheme`, `listTileTheme`, `expansionTileTheme`,
`filledButtonTheme`/`outlinedButtonTheme`/`textButtonTheme`/`iconButtonTheme`, `sliderTheme`,
`dropdownMenuTheme`/`menuTheme`, `segmentedButtonTheme`, `chipTheme`, `snackBarTheme`,
`cardTheme`, `progressIndicatorTheme`, `textSelectionTheme`, `scrollbarTheme`. These all fall
back to Material 3 defaults over the storybook `ColorScheme`.

Theme tests: `test/storybook_theme_test.dart` checks contrast pairs and the dialog/sheet themes
(#335 plan Phase 3 §5).

### 5. `CampaignSettingsPage` — `lib/screens/campaign_settings_page.dart` (233 lines)

**Opened from**: home screen `CampaignsPage` button "Campaign settings" (`lib/main.dart:228-231`)
→ `_openCampaignSettings` pushes `MaterialPageRoute(builder: CampaignSettingsPage(defaults:
services.defaultPromptSettings, models: services.modelCatalog))` (`lib/main.dart:141-148`).

**Constructor** (`:20-39`): `onSave`, `defaults` (`DefaultPromptSettingsStore?`), `models`
(`OpenRouterModelCatalog?`), `newSeed` (default `CampaignSettingsRandomizer.newSeed`).

**State**: one `CampaignSettingsForm` (`lib/services/settings/campaign_settings_form.dart`, a
`ChangeNotifier` holding 7 `TextEditingController`s, validation, randomize/undo and preview text).
`_loading` true while `defaults.load()` runs (`:47-64`).

**Structure (build, `:135-232`)**
- Loading: `Scaffold(appBar: AppBar(title: 'Campaign settings'), body: Center(spinner))`
  (`:136-141`).
- Loaded: `Scaffold(appBar: AppBar(title: 'Campaign settings'), body: ListView(padding:
  EdgeInsets.all(16), children: ...))` (`:142-231`). No app bar actions. Children in order:
  1. Intro `Text` "Default settings for new campaigns. Protected engine and safety instructions
     remain active." (`bodyMedium`) (`:147-150`)
  2. When `!_canStore`: `ErrorText(_notStoredMessage, key: 'settings-not-stored')` (`:151-157`)
  3. `ListenableBuilder(_form)` → `Wrap` of `OutlinedButton.icon` "Randomize settings"
     (`casino_outlined`) and, when `_form.canUndoRandomize`, `TextButton` "Undo randomize"
     (`:159-176`)
  4. `TextField` "Story and tone" (hint "Quiet, adventurous, dramatic...", maxLines 3) (`:178-185`)
  5. `TextField` "World rules" (hint "Magic has a cost...", maxLines 4) (`:187-194`)
  6. `TextField` "Custom system instructions" (hint "Favor meaningful NPC reactions...",
     maxLines 5) (`:196-203`)
  7. `TextField` "Content boundaries" (hint "Themes to avoid or handle carefully...", maxLines 4)
     (`:205-212`)
  8. `CampaignModelFields(form, catalog: widget.models)` (`:214`) — see §8
  9. `FilledButton.icon` "Save settings" (`Icons.save`) (`:216-220`)
  10. `OutlinedButton` "Preview director context" (`:221-224`)
  11. `TextButton` "Reset campaign settings" → `_form.reset` (no confirmation) (`:225-228`)
  Gaps are literal `SizedBox` heights 8/12/16/24.

**Validation**: no per-field `errorText`. `_save` (`:75-93`): if nothing stores settings,
snack bar `_notStoredMessage`; `_form.validate()` returns one message (temperature range, max
output tokens range; `campaign_settings_form.dart:61-81`) shown as a snack bar; save errors
→ snack bar "Could not save campaign settings"; success → snack bar "Campaign settings saved. New
campaigns will use them." Load failure → snack bar "Could not load saved campaign settings".

**Dialogs**: `RandomizeSettingsDialog` via `showDialog<RandomizedSettings>` (`:99-116`); on
result, `_form.applyRandomized` and snack bar "Randomized settings applied (seed N). Save to keep
them." with `SnackBarAction` "Undo". "Director prompt preview" `AlertDialog` with
`SingleChildScrollView(Text(_form.preview))` and "Close" (`:118-132`).

**Snack bars**: all via `context.showMessage` (`widgets/messages.dart:4-10`, hides the current
one first).

**PopScope / unsaved changes**: none. Leaving discards unsaved edits silently.

**Keyboard**: multi-line fields, no `onSubmitted`, no shortcuts, no `textInputAction`. Under
`OpenBook`, Esc would unfocus a field then go back (§1).

**Director/spoiler content**: the "Preview director context" button and dialog show the campaign
layer (story, world, instructions, boundaries, model, token estimate) — the player's own input,
not hidden story content. No director-mode switch on this screen.

**List/detail shape**: none. It is one form. Natural halves exist: the four prompt text fields
vs. the model fields and the three buttons.

### 6. `RandomizeSettingsDialog` — `lib/screens/randomize_settings_dialog.dart` (200 lines)

**Opened from**: only `CampaignSettingsPage._randomize` via `showDialog` (`campaign_settings_page.dart:100-109`).
Returns `RandomizedSettings` or null.

**Structure** (`:112-199`): `AlertDialog(title: 'Randomize campaign settings', content:
SizedBox(width: 520, child: SingleChildScrollView(Column(...))), actions: [...])`.
- Intro text about boundaries and custom instructions never changing (`:123-127`).
- One `CheckboxListTile` per `RandomizerSection` (key `randomize-section-<name>`,
  `contentPadding: zero`) (`:129-136`); toggling regenerates (`:72-77`).
- `ErrorText('Choose at least one section.')` when none selected (`:137-138`).
- Row: `TextField` key `randomize-seed`, label "Seed", helper "The same seed gives the same
  result.", `errorText: _seedError`, `keyboardType: number`, `FilteringTextInputFormatter.digitsOnly`,
  `onSubmitted: _useSeed` (Enter applies the seed) + `TextButton` "Use seed" (disabled when nothing
  selected) (`:140-163`). Validation: 0..`CampaignSettingsRandomizer.maxSeed`, message "Enter a
  whole number from 0 to N" (`:79-91`).
- `TextField` key `randomize-story`, "Story and tone", maxLines 6, disabled when nothing selected
  (`:165-171`); `TextField` key `randomize-world`, "World rules", maxLines 5 (`:173-179`).
- Actions: `TextButton` Cancel (pop null), `TextButton` Regenerate (new seed), `FilledButton`
  Apply (pop result); the last two disabled when nothing selected (`:184-197`).
- No snack bars. Esc / barrier tap dismiss (standard `showDialog`).

### 7. `OpenRouterSettingsPage` — `lib/screens/openrouter_settings_page.dart` (154 lines)

**Opened from**: home screen button "OpenRouter settings" → `pushNamed('/settings')`
(`lib/main.dart:243-245`); the play screen's `_openSettings` → `pushNamed('/settings')` then
re-checks the connection (`lib/screens/conversation_page.dart:153-157`). Route `'/settings'`
→ `_OpenRouterSettingsRoute` (`lib/main.dart:130`, `:265-296`), a `StatefulWidget` that owns
and disposes the `OpenRouterConnectionController`.

**Structure** (`:83-153`)
- Loading (until `controller.load()` returns): `Scaffold(appBar: AppBar('OpenRouter settings'),
  body: Center(spinner))` (`:84-89`).
- Loaded: `Scaffold(appBar: AppBar(title: 'OpenRouter settings'), body: ListView(padding: 16,
  children: ...))`, no actions (`:94-152`):
  1. Text "Your key is stored on this device using platform secure storage and is sent only to
     OpenRouter." (`:99-102`)
  2. `TextField` (the only one): `obscureText: _obscureKey`, `autocorrect: false`,
     `enableSuggestions: false`, label "Replace OpenRouter key" when configured else "OpenRouter
     API key", `suffixIcon: IconButton` tooltip "Reveal key"/"Hide key" (visibility icons)
     (`:104-121`). No `onSubmitted`.
  3. `ValueListenableBuilder` → `FilledButton` "Save key", disabled while the field is blank
     (`:123-129`).
  4. `OutlinedButton` "Test connection", disabled when no key or testing; shows an 18 px
     `CircularProgressIndicator(strokeWidth: 2)` while testing (`:130-139`).
  5. `TextButton` "Delete key", disabled when no key or testing (no confirmation) (`:140-143`).
  6. `ErrorText(controller.errorMessage)` when set (`:144-145`).
  7. Text "Browser storage provides weaker protection than Android Keystore or native
     credential vaults." (`:147-149`)
- Snack bars via `context.showMessage`: saved / test accepted / failed / deleted / error
  (`:50-80`).
- No dialogs, no `PopScope`, no director content, no list/detail shape.

### 8. Model fields, picker and campaign model dialog

**`CampaignModelFields`** (`lib/screens/widgets/campaign_model_fields.dart`, 58 lines) — shared
by the settings page and the campaign model dialog. Column: `ModelPickerField` when a catalog is
given, else a `TextField` "OpenRouter model" (hint "Default (<defaultModel>)", helper "Leave a
model field blank to use the default.") (`:25-39`); `TextField` temperature (label
`CampaignSettingsForm.temperatureLabel`, decimal keyboard, hint "Default (…)") (`:41-48`);
`TextField` "Maximum output tokens" (number keyboard) (`:50-55`). No input formatters.

**`ModelPickerField`** (`lib/screens/widgets/model_picker.dart:19-163`): loads the catalog on
init. `InputDecorator(labelText: 'OpenRouter model')` holding the chosen name (key
`model-chosen`); id line (`bodySmall`); `priceLine` (key `model-price`); `_CostEstimate` (key
`model-turn-cost`, expensive warning key `model-expensive` in `colorScheme.error` with
`warning_amber`) (`:360-401`); `ErrorText` key `model-not-listed`; "Loading OpenRouter's model
list..."; error `ErrorText` + "Retry" `TextButton`; `OutlinedButton.icon` "Choose model"
(`Icons.list`) opening `ModelPickerDialog` via `showDialog<String>` (`:87-104`).

**`ModelPickerDialog`** (`:167-303`): `Dialog` > `ConstrainedBox(maxWidth 640, maxHeight 680)` >
padding 16/16/16/8 > `Column`: title `Text('Choose a model', titleLarge)`; `TextField` key
`model-search` ("Search models", search prefix icon, filters on change); count + fetched date
line and `TextButton.icon` "Refresh list"/"Refreshing..."; error `ErrorText`;
`Flexible(ListView.builder(shrinkWrap: true))` whose item 0 is `ListTile` "Use the default
model" (pops `''`) and the rest `_ModelTile`s (key `model-<id>`, three-line subtitle id +
price, trailing `_Tag` "Free" in `primary` or "Expensive" in `error`) (`:305-356`); "No models
match the search."; "Cancel" `TextButton`. Pops id, `''` or null. It is the only list in the
batch; the "details" of a model live in the tile subtitle and, after choosing, in
`ModelPickerField`.

**`CampaignModelDialog`** (`lib/screens/widgets/campaign_model_dialog.dart`, 84 lines): opened
from the play screen's `IconButton` key `campaign-model`, tooltip "Model"
(`lib/screens/conversation_page.dart:319-327`) → `_changeModel` → `showDialog<CampaignModelSettings>`
(`:243-267`), which shows its own snack bars ("Model saved. Applies from the next turn." or the
service error). The dialog: `AlertDialog(title: 'Model', content: SingleChildScrollView(Column:
CampaignModelFields, ErrorText(_error), "Applies from the next turn. Turns already played keep
the model that wrote them.")`, actions Cancel / Save (key `campaign-model-save`)) (`:54-83`).
Validation through `_form.validate()` shown inline as `ErrorText` (`:44-51`). The play screen
itself is #339's.

### 9. Tests covering this batch

Default test surface is 800×600 (≥ 720, so a spread under `OpenBook`). All dedicated tests pump
a bare `MaterialApp(home: ...)` (no storybook theme, so no `StorybookArt`, and no route below,
so no ribbon and no chrome strip unless actions exist). None uses `find.byType(AppBar)`,
`BackButton`, `find.byTooltip`, `pageBack`, `scrollUntilVisible` or `Scrollable`.

| File | Pumps | View | Finders | At risk under `OpenBook` |
|---|---|---|---|---|
| `test/campaign_settings_page_test.dart` | `CampaignSettingsPage` as home | `:9` default 800×600; `:36`, `:73`, `:97` via `_useTallView` 800×2400 dpr 1 (`:191-195`) | `byType(TextField).at(2)` (`:19`), `.at(0)/.at(5)/.at(6)` (`:46-47`, `:83`, `:89`); `drag(find.byType(ListView), (0,-500))` (`:22`); `ensureVisible(text('Save settings'))` (`:26`, `_tapSave` `:197`); message texts | `:22` finds two `ListView`s in a spread (throws). Index finders depend on tree order across two pages and on lazy building of page children. `:114-187` are unit tests. |
| `test/campaign_settings_randomizer_test.dart` | page as home (`openPage` `:151`, 1000×2400 dpr 1); dialog opened by tapping "Randomize settings" | 1000×2400 | `widgetWithText(TextField, label)` (`:170,247,280,313`); keys `randomize-seed/-story/-world`, `randomize-section-<name>`; texts Apply / Use seed / Regenerate / Cancel / Undo randomize / Save settings; `widgetWithText(FilledButton,'Apply')` (`:273`); `textContaining('seed 101')` one widget (`:194`) | `:322` taps "Save settings" without scrolling (relies on it being built and on screen in the tall view). Generator/hook groups are unit tests. |
| `test/model_picker_test.dart` | page with `models: _catalog()` as home (`_openPage` `:32`) | 800×2400 dpr 1 (`:37-38`, `:177-178`) | "Choose model", keys `model-chosen/-price/-turn-cost/-search/-<id>/-expensive/-not-listed`, `widgetWithText(OutlinedButton,'Choose model')`, "Choose a model", Free / Expensive / Refresh list / Use the default model; `ensureVisible(text('Save settings'))` (`:92`) | `findsOneWidget` counts (`:64`, `:77-81`, `:90`, `:134`) rely on items being built once; the model fields sit low on the page. |
| `test/campaign_model_settings_test.dart` | `ConversationPage` as home (`open` `:202`); dialog via `byKey('campaign-model')` (`:224`) | 800×2400 dpr 1 (`:204`) | key `campaign-model-save`, `model-<id>`, `model-expensive`; `widgetWithText(TextField, …)` for the three model fields; "Choose model", "Cancel"; `textContaining('Applies from the next turn.')` (`:237-238`) | Only the dialog is in scope; the play screen is #339's. `:42-188` service unit tests. |
| `test/openrouter_settings_page_test.dart` | `OpenRouterSettingsPage` as home (`:20,53,85,101`) | default 800×600 | `byType(TextField)` with no index (`:29,33`; needs exactly one); `widgetWithText` FilledButton "Save key" / OutlinedButton "Test connection" / TextButton "Delete key"; "Unable to reach OpenRouter" findsWidgets (`:60`); `textContaining('is sent only to OpenRouter')` one (`:88`); no `CircularProgressIndicator` (`:105`) | Only if content is split so a needed widget is unbuilt, or a second `TextField` is added. |

Indirect only:
- `test/standalone_smoke_test.dart:12`, `:23` find the home-screen labels "Campaign settings"
  and "OpenRouter settings" (main menu, #337).
- `test/play_connection_test.dart:29-95`, `test/campaign_opening_page_test.dart:80-95`,
  `:172-177` register a stub `'/settings'` route (Scaffold + "Done"); the real page is never
  built. They depend only on the route name and pop.
- No integration test (`integration_test/first_launch_test.dart`, `relaunch_test.dart`,
  `support/`) opens these screens; `first_launch_test.dart:57-62` calls
  `CampaignSettingsRandomizer` directly.
- `pageBack` users (`npc_state_page_test.dart:363`, `outline_review_page_test.dart:547`,
  `open_book_test.dart:294`) are other screens.

### 10. Running checks locally

`pwsh tools/check.ps1` (repo root) runs in `client/`: `flutter pub get`, `dart format
--output=none --set-exit-if-changed .`, `flutter analyze`, `flutter test --reporter
failures-only` (test/ only); stops at the first failure; writes a stamp on a clean pass for the
`-FromHook` pre-push hook. `-Release` adds Windows/Android/Linux builds, the installer and
`flutter test integration_test -d windows` from a separate worktree. GitHub Actions is
disabled, so this is the gate. Known flake: `test/local_cache_test.dart` can fail with
"pumpAndSettle timed out"; rerun it alone (`cd client; flutter test test/local_cache_test.dart`)
then rerun the gate (#335 plan `:505-507`). On Windows, `flutter test --name "two words"` runs
nothing; use one-word names (#335 plan `:551-552`).

## Code References

- `client/lib/theme/open_book.dart:169-192` — `OpenBook.pages` / `OpenBook.flow`
- `client/lib/theme/open_book.dart:247-265` — Esc handler (unfocus first, then `maybePop`)
- `client/lib/theme/open_book.dart:279-281` — ribbon/closes/hasChrome conditions
- `client/lib/theme/open_book.dart:283` — `OpenBook`'s own `Scaffold`
- `client/lib/theme/open_book.dart:500-532` — per-page `ListView` with own controller
- `client/lib/theme/open_book.dart:535-553` — actions strip
- `client/lib/theme/storybook_theme.dart:67-88` — the only component themes (dialog, bottom sheet)
- `client/lib/screens/crash_reports_page.dart:61-109` — converted example
- `client/lib/screens/campaign_settings_page.dart:135-232` — two Scaffolds, one ListView form
- `client/lib/screens/campaign_settings_page.dart:99-132` — randomize and preview dialogs
- `client/lib/screens/randomize_settings_dialog.dart:112-199` — AlertDialog 520 wide
- `client/lib/screens/openrouter_settings_page.dart:83-153` — two Scaffolds, key form
- `client/lib/screens/widgets/campaign_model_fields.dart:21-57` — shared model fields
- `client/lib/screens/widgets/model_picker.dart:106-162` — `ModelPickerField`
- `client/lib/screens/widgets/model_picker.dart:218-302` — `ModelPickerDialog` (lazy list)
- `client/lib/screens/widgets/campaign_model_dialog.dart:54-83` — `CampaignModelDialog`
- `client/lib/services/settings/campaign_settings_form.dart:61-81` — validation messages
- `client/lib/screens/widgets/messages.dart:4-25` — `showMessage`, `ErrorText` (live region, error colour)
- `client/lib/main.dart:130`, `:141-148`, `:228-245`, `:265-296` — routes and openers
- `client/lib/screens/conversation_page.dart:153-157`, `:243-267`, `:319-327` — play-screen openers
- `client/lib/screens/widgets/director_mode.dart` — the director-mode switch used on other screens
- `client/test/campaign_settings_page_test.dart:19-26` — `TextField.at(2)` and `drag(ListView)`

## Architecture Documentation

- Screens own form *layout*; form *state and validation* live in services
  (`CampaignSettingsForm`, `OpenRouterConnectionController`). The page widgets read controllers
  and call `context.showMessage`.
- Two widgets are shared between a page and a dialog: `CampaignModelFields` and, inside it,
  `ModelPickerField`, so a change to them affects the settings page and the play screen's model
  dialog together.
- Dialogs return results to their opener; the opener shows snack bars. Dialog look comes from
  `dialogTheme` alone (no per-dialog styling in this batch except the fixed sizes).
- Errors are shown two ways: snack bars (settings page save/validation, OpenRouter results) and
  inline `ErrorText` (not-stored note, model list errors, randomize section/seed, campaign model
  dialog validation, controller errors). Only the randomize seed uses `InputDecoration.errorText`.
- Spacing literals in these files: `EdgeInsets.all(16)` body padding (which `OpenBook`'s 16 px
  page margin now provides), `SizedBox` 4/8/12/16/24, `Wrap(spacing: 8)`. Colours come from the
  scheme (`error`, `primary`); one `TextStyle(color: …)` in `_Tag` and `_CostEstimate`.

## Historical Context (from thoughts/)

- `thoughts/shared/plans/2026-12-10-issue-335-open-book-frame-plan.md` — frame decisions; §3 above.
- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md:365` — #340's
  checklist as recorded during #335; `:454` notes the campaign model dialog from #334.
- `thoughts/shared/plans/2026-12-10-issue-332-storybook-theme-plan.md:497-505` — tokens adopted
  by #335/#340; Material 3 type sizes and shapes to revisit in #340.
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md` — theme baseline.
- `docs/design/storybook-theme.md:27-46` — how to use `OpenBook`; rules for later M7 work.

## Related Research

- `thoughts/shared/research/2026-12-10-issue-335-open-book-frame-research.md`
- `thoughts/shared/research/2026-12-10-issue-332-storybook-theme-research.md`

## Open Questions

1. **Dialogs stay dialogs?** Should the randomize dialog, model picker and campaign model dialog
   remain `showDialog` slips (already parchment via `dialogTheme`), with only theme-level
   restyling, or should any become a book page (e.g. the model picker as a list/detail spread)?
   The #335 plan left "the randomize dialog's fixed 520 px width or the model picker's size" to
   #340 without deciding.
2. **Text buttons in the book.** `OpenBook.actions` is documented for small tooltip
   `IconButton`s. Should "Save settings", "Preview director context", "Reset campaign settings",
   "Randomize settings", "Save key", "Test connection" and "Delete key" stay as labelled buttons
   in page content, or should some become icon actions in the strip (which changes the tests'
   `widgetWithText(FilledButton, …)` finders)?
3. **Page split for campaign settings.** `OpenBook.flow` default split, or `OpenBook.pages` with
   a chosen split (for example prompt fields left; model fields and buttons right)? OpenRouter
   settings has one field and three buttons — one page's worth in a spread, leaving the right
   page empty or holding the storage note?
4. **Form theme scope.** Should this PR add `inputDecorationTheme` (and checkbox, list tile,
   button themes) to `storybook_theme.dart` app-wide, which also restyles every not-yet-moved
   screen, or scope them? Switches, dropdowns, sliders, segmented buttons and chips are not used
   in this batch; should their themes wait for the batch that uses them?
5. **Director prompt preview.** Does the "Director prompt preview" dialog count as
   director-mode content that must keep a distinct (spoiler-marked) look? It shows only the
   player's own campaign settings and is not gated by director mode.
6. **Loading states.** Both pages render a separate `Scaffold`+`AppBar` while loading. Move the
   spinner inside `OpenBook` (as crash reports does), keeping the title visible?
7. **Unsaved changes.** Neither page has a `PopScope`. Under `OpenBook`, Esc (after unfocusing a
   field) and the ribbon pop the page and discard unsaved campaign settings, as the `AppBar` back
   button does today. Keep as is, or add a guard (a new behaviour, not a lost feature)?
8. **Test updates.** `campaign_settings_page_test.dart:22` (`drag(find.byType(ListView))`) and the
   index-based `TextField.at(n)` finders need rewriting for two page scroll views. Acceptable to
   switch them to label/key finders and `scrollUntilVisible`/`ensureVisible`, and to widen or
   narrow view sizes? Should these tests also pump under `storybookTheme()`?
9. **Lazy list.** If the model picker became a page, `OpenBook` has no builder constructor
   (#335 decision 12 deferred one to #340); OpenRouter's list can hold hundreds of models.
