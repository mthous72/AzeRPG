// The storybook look (#332): colors, fonts, the text theme, spacing, radii
// and art tints. See docs/design/storybook-theme.md.
import 'package:material_ui/material_ui.dart';

import 'book_transitions.dart';

/// The bundled font families (pubspec.yaml).
abstract final class StorybookFonts {
  /// Headings: a 17th-century book face.
  static const heading = 'IM Fell English';

  /// Body text and controls.
  static const body = 'Spectral';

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
        fontFamilyFallback: StorybookFonts.monoFallback,
      );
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

  @override
  StorybookArt copyWith({Color? deskTint, Color? pageTint}) => StorybookArt(
        deskTint: deskTint ?? this.deskTint,
        pageTint: pageTint ?? this.pageTint,
      );

  @override
  StorybookArt lerp(ThemeExtension<StorybookArt>? other, double t) {
    if (other is! StorybookArt) return this;
    return StorybookArt(
      deskTint: Color.lerp(deskTint, other.deskTint, t)!,
      pageTint: Color.lerp(pageTint, other.pageTint, t)!,
    );
  }
}

/// The storybook look by day: parchment, ink brown and an oxblood ribbon.
ThemeData storybookTheme() => _theme(storybookColors, _dayArt);

/// The storybook look at night: dark leather and dim parchment.
ThemeData candlelightTheme() => _theme(candlelightColors, _candlelightArt);

ThemeData _theme(ColorScheme colors, StorybookArt art) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: StorybookFonts.body,
    textTheme: _headings,
    // Screens open, turn and close like a book on every platform (#338).
    pageTransitionsTheme: PageTransitionsTheme(builders: {
      for (final platform in TargetPlatform.values)
        platform: const BookPageTransitionsBuilder(),
    }),
    // Dialogs and sheets are parchment slips laid on the book (#335).
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(StorybookRadii.medium),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: StorybookRadii.medium),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    // Fields are inked boxes on the page (#340). Colours come from the
    // scheme: outline, primary when focused, error.
    inputDecorationTheme: const InputDecorationThemeData(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(StorybookRadii.small),
      ),
      alignLabelWithHint: true,
    ),
    // Segmented choices and chips are boxes like the fields (#340), not
    // pills. Colours come from the scheme.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(StorybookRadii.small),
        ),
        side: BorderSide(color: colors.outline),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(StorybookRadii.small),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    extensions: [art],
  );
  // Snack bars and banners are parchment notes laid on the page (#340).
  // The text style is complete so the note keeps the body font.
  return base.copyWith(
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.surfaceContainerHighest,
      contentTextStyle: base.textTheme.bodyMedium!.copyWith(
        color: colors.onSurface,
      ),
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

const _heading = TextStyle(fontFamily: StorybookFonts.heading);

/// Headings use the book face; every other style keeps the body font.
const _headings = TextTheme(
  displayLarge: _heading,
  displayMedium: _heading,
  displaySmall: _heading,
  headlineLarge: _heading,
  headlineMedium: _heading,
  headlineSmall: _heading,
  titleLarge: _heading,
);

const _dayArt = StorybookArt(
  deskTint: Color(0x00000000),
  pageTint: Color(0x00000000),
);

const _candlelightArt = StorybookArt(
  deskTint: Color(0xB3140E0A),
  pageTint: Color(0xD91E1611),
);

/// Day colors: parchment surfaces, ink-brown text, an oxblood primary, a
/// leather-brown secondary and a forest-green tertiary.
const storybookColors = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF7B1E22),
  onPrimary: Color(0xFFFFF6E6),
  primaryContainer: Color(0xFFF0C9B8),
  onPrimaryContainer: Color(0xFF4A0E12),
  secondary: Color(0xFF6B4423),
  onSecondary: Color(0xFFFFF6E6),
  secondaryContainer: Color(0xFFE6CFA4),
  onSecondaryContainer: Color(0xFF3A2410),
  tertiary: Color(0xFF2F5233),
  onTertiary: Color(0xFFF6F3E4),
  tertiaryContainer: Color(0xFFCFDDB9),
  onTertiaryContainer: Color(0xFF17301B),
  error: Color(0xFFA3200F),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFF6D2C4),
  onErrorContainer: Color(0xFF5C1408),
  surface: Color(0xFFF4E8CF),
  onSurface: Color(0xFF2E1F12),
  onSurfaceVariant: Color(0xFF4E3B27),
  surfaceDim: Color(0xFFDDCDAA),
  surfaceBright: Color(0xFFFBF3E0),
  surfaceContainerLowest: Color(0xFFFFF9EA),
  surfaceContainerLow: Color(0xFFF7EDD8),
  surfaceContainer: Color(0xFFEFE2C6),
  surfaceContainerHigh: Color(0xFFE9DABB),
  surfaceContainerHighest: Color(0xFFE2D1AE),
  outline: Color(0xFF755F44),
  outlineVariant: Color(0xFFC9B48C),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFF3A2A1B),
  onInverseSurface: Color(0xFFF4E8CF),
  inversePrimary: Color(0xFFF0B3A6),
  // Transparent, so raised surfaces are not tinted red.
  surfaceTint: Color(0x00000000),
);

/// Candlelight colors: dark leather surfaces and dim-parchment text.
const candlelightColors = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFFE8A08F),
  onPrimary: Color(0xFF4A0E12),
  primaryContainer: Color(0xFF6B1D20),
  onPrimaryContainer: Color(0xFFFADCD2),
  secondary: Color(0xFFD9B98A),
  onSecondary: Color(0xFF3A2410),
  secondaryContainer: Color(0xFF543A1F),
  onSecondaryContainer: Color(0xFFF1DDB8),
  tertiary: Color(0xFFA9C99A),
  onTertiary: Color(0xFF17301B),
  tertiaryContainer: Color(0xFF2F4A31),
  onTertiaryContainer: Color(0xFFD3E6C4),
  error: Color(0xFFFFB4A8),
  onError: Color(0xFF5F150B),
  errorContainer: Color(0xFF842418),
  onErrorContainer: Color(0xFFFFDAD3),
  surface: Color(0xFF1E1611),
  onSurface: Color(0xFFE9D9B6),
  onSurfaceVariant: Color(0xFFCDBA94),
  surfaceDim: Color(0xFF17100C),
  surfaceBright: Color(0xFF40332A),
  surfaceContainerLowest: Color(0xFF130D09),
  surfaceContainerLow: Color(0xFF251C15),
  surfaceContainer: Color(0xFF2A2019),
  surfaceContainerHigh: Color(0xFF352920),
  surfaceContainerHighest: Color(0xFF40332A),
  outline: Color(0xFF9A8562),
  outlineVariant: Color(0xFF4F4032),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFFE9D9B6),
  onInverseSurface: Color(0xFF2E1F12),
  inversePrimary: Color(0xFF7B1E22),
  // Transparent, so raised surfaces are not tinted red.
  surfaceTint: Color(0x00000000),
);
