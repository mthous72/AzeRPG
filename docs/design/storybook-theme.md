# Storybook theme

The app's look is defined in one file, `client/lib/theme/storybook_theme.dart` (#332). Both apps in `client/lib/main.dart` pass `storybookTheme()` as the light theme, `candlelightTheme()` as the dark theme, and a `themeMode` that picks between them. The player chooses the theme under **Tools › Theme** (#466): **Follow system** (the default: storybook by day, candlelight in system dark mode), **Storybook** (always light) or **Candlelight** (always dark). It is one setting of this device, kept in the local database's settings (`ThemeChoiceStore`), shared by every campaign and not exported. The startup error screen cannot read it, because it is shown when that database cannot open, so it always follows the system.

## Fonts

| Font | Constant | Used for |
| --- | --- | --- |
| IM Fell English | `StorybookFonts.heading` | Headings: the `display*`, `headline*` and `titleLarge` text styles, which cover app bar and dialog titles. |
| Spectral (regular, italic, medium) | `StorybookFonts.body` | Everything else: body text, buttons, fields and labels. |
| Platform monospace (`monospace`, then Consolas, Courier New, DejaVu Sans Mono, Noto Sans Mono) | `StorybookFonts.mono`, read as `textTheme.code` | Copyable diagnostic text: crash reports and turn events. Not bundled; looks differ per platform. |

Both are bundled under `client/assets/fonts/`, unmodified, with their licenses ([CREDITS.md](../../CREDITS.md)). Text sizes are the Material 3 defaults. The play screen's story text (transcript and input line) can be scaled by the player (#418) through a `MediaQuery` text scaler around those areas. Restyles must keep the transcript and the input inside it and must not set literal font sizes that bypass it.

## Colors

| Role | Storybook (day) | Candlelight (night) |
| --- | --- | --- |
| Surfaces | Parchment | Dark leather |
| Text (`onSurface`, `onSurfaceVariant`) | Ink brown | Dim parchment |
| `primary` | Oxblood | Pale oxblood |
| `secondary` | Leather brown | Tan leather |
| `tertiary` | Forest green | Pale green |
| `error` | Vermilion | Pale vermilion |

`StorybookArt` holds two tints for the book art (#335): `deskTint` goes over the desk and border, and `pageTint` over the parchment reading area. Both are transparent by day.

## Open-book frame

`OpenBook` (`client/lib/theme/open_book.dart`, #335) lays a screen on an open book on the walnut desk. It replaces the screen's `Scaffold` and `AppBar`. Crash reports, Campaign settings, Providers, Campaign NPCs, NPC state, Journal, Restore snapshot, Resume campaign, the Places pages (`PlacesPage`, `PlaceDetailsPage` and `JournalEntryPage`, #349) the map page (`MapPage`, #350), campaign creation (`CampaignCreationPage`), character setup (`CharacterSetupPage`), outline review (`OutlineReviewPage`), Turn events, the startup error screen (`StartupErrorApp`), and Credits and licenses (`CreditsPage`, `LicenseTextPage`) use it.

- Use `OpenBook.pages(left: ..., right: ...)` for list and details, or any two facing pages. Use `OpenBook.flow(children: ...)` for one column; it starts the right page at `splitAt` (default: half the children).
- At 720 logical pixels of width or more the book is a two-page spread; below that it is one page with the spine at the left, and `right` follows `left`. Read the layout with `OpenBook.layoutOf(context)` when page content must adapt.
- The title is written as the first page's heading (a semantic header that names the route). There is no `AppBar`.
- Put screen actions in `actions:`, as small `IconButton`s with tooltips. They sit at the top of the last page.
- Use `footer:` for a status message, a progress bar, or a form's pinned error and buttons (character setup) that must stay visible: it is pinned at the bottom of the last page, at most a third of the page tall. Results of actions are otherwise snack bars.
- Buttons that belong to a form (Save, Test, Reset) stay labelled buttons in the page content; `actions:` is for small icon actions.
- The ribbon bookmark (tooltip `Back`, or `Close` for full-screen dialogs), Esc and Android back all call `Navigator.maybePop`, so guard leaving a screen with `PopScope`. With a text field focused, the first Esc only leaves the field.
- Director-only content keeps `DirectorOnly`/`DirectorModeSwitch` from `screens/widgets/director_mode.dart`; on a spread, put it where the screen's plan says, never restyled per screen.
- Dialogs and bottom sheets get the parchment-slip look from the theme (`dialogTheme`, `bottomSheetTheme`). Don't style them per screen.
- Snack bars and banners are parchment notes from the theme (`snackBarTheme`, `bannerTheme`). Don't style them per screen; show results with `context.showMessage` (`screens/widgets/messages.dart`).
- The book owns page scrolling: pass widgets, not a `ListView`. Each page scrolls on its own inside the fixed frame.
- Use `OpenBook.canvas(canvas: ..., left: ...)` for a page that pans or zooms, such as the map (#350), or a list that scrolls itself with its own `ScrollController`, such as the play transcript (#746). The canvas is never put in a scroll view. In a spread it fills the right page and `left` scrolls on the left page; on one page the heading and `left` sit above it and scroll on their own past 40% of the page. A canvas page may have a `footer` (an input line, say): the canvas then takes the page less the footer, which is pinned under it. The play screen (#747) uses four more canvas options: `actionsBuilder` builds the actions for the strip's width, which in a spread spans both pages, so a screen with many actions moves the ones that do not fit under More; `leftCanvas` fills the first page of a spread under the heading (the docked Characters view); `spreadWidth` raises the width at which the book becomes a spread; and `leftShare` lowers the share of one page the heading and `left` take above the canvas.
- The book keeps its own `Scaffold`, so `ScaffoldMessenger` snack bars and the keyboard inset still work.

## Moving between screens

`BookPageTransitionsBuilder` (`client/lib/theme/book_transitions.dart`, #338) is set in both themes' `pageTransitionsTheme` for every platform, so every `MaterialPageRoute` and named route gets it. Open screens with a plain `MaterialPageRoute`; don't build a transition per screen.

- From the main menu, the book opens: the closed oxblood cover fades in over the menu, then swings open on the book's left edge. Going back to the menu closes it.
- From one book screen to another, the page turns: the old page lifts at the spine toward the reader and the new page shows where it has lifted. Going back turns it back.
- To go from one screen to the next in one step (creation to play), use `pushReplacement`: it shows as one page turn, and going back from the new screen closes the book.
- It takes 420 ms. A back press part way reverses it from there. The lifting page takes no taps.
- When the system asks for reduced motion (`MediaQuery.disableAnimations`), screens cross-fade instead.
- The transition knows what a screen came from through `BookRouteObserver`, which `AzeRpgApp` adds to `navigatorObservers`. Without one, every screen turns a page.
- A screen that swaps views in place (the Places and map switch) uses a zero-length `PageRouteBuilder`, which the theme doesn't touch.

## Rules for later M7 work

- Read colors from `Theme.of(context).colorScheme`. Do not write a color literal in a screen.
- Read text styles from `Theme.of(context).textTheme`. Do not name a font family in a screen.
- Set copyable diagnostic text in `textTheme.code`; don't name a monospace family in a screen.
- Take margins and gaps from `StorybookSpacing` and corner radii from `StorybookRadii`.
- Text fields are outlined by the theme (`inputDecorationTheme`). Don't set `border` per field; give fields a `labelText`.
- Segmented buttons and chips are shaped by the theme (`segmentedButtonTheme`, `chipTheme`). Don't set their shape per screen.
- Read art tints from `Theme.of(context).extension<StorybookArt>()`.
- When a screen uses a new pair of text or control color and background, add the pair to the contrast test in `client/test/storybook_theme_test.dart`. Text needs 4.5:1 and control outlines 3:1 (WCAG AA).
- Adding a font or weight must keep `client/test/bundled_fonts_test.dart` passing: declare the file in `pubspec.yaml`, keep its license beside it, and stay within the font budget of 1.5 MiB. The four files total 999,468 bytes today.
