# Storybook theme

The app's look is defined in one file, `client/lib/theme/storybook_theme.dart` (#332). Both apps in `client/lib/main.dart` use `storybookTheme()` by day and `candlelightTheme()` when the system is in dark mode. There is no in-app theme setting.

## Fonts

| Font | Constant | Used for |
| --- | --- | --- |
| IM Fell English | `StorybookFonts.heading` | Headings: the `display*`, `headline*` and `titleLarge` text styles, which cover app bar and dialog titles. |
| Spectral (regular, italic, medium) | `StorybookFonts.body` | Everything else: body text, buttons, fields and labels. |

Both are bundled under `client/assets/fonts/`, unmodified, with their licenses ([CREDITS.md](../../CREDITS.md)). Text sizes are the Material 3 defaults.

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

## Rules for later M7 work

- Read colors from `Theme.of(context).colorScheme`. Do not write a color literal in a screen.
- Read text styles from `Theme.of(context).textTheme`. Do not name a font family in a screen.
- Take margins and gaps from `StorybookSpacing` and corner radii from `StorybookRadii`.
- Read art tints from `Theme.of(context).extension<StorybookArt>()`.
- When a screen uses a new pair of text or control color and background, add the pair to the contrast test in `client/test/storybook_theme_test.dart`. Text needs 4.5:1 and control outlines 3:1 (WCAG AA).
- Adding a font or weight must keep `client/test/bundled_fonts_test.dart` passing: declare the file in `pubspec.yaml`, keep its license beside it, and stay within the font budget of 1.5 MiB. The four files total 999,468 bytes today.
