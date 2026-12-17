// The storybook theme (#332): WCAG AA contrast in both color schemes, the
// theme's shape, and both apps in light and dark.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/theme_choice_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/advanced_features.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

/// WCAG 2.1 contrast ratio of two opaque colors.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

const _schemes = {
  'storybookColors': storybookColors,
  'candlelightColors': candlelightColors,
};

/// Every surface a screen may draw text or a control on.
Map<String, Color> _surfaces(ColorScheme colors) => {
  'surface': colors.surface,
  'surfaceDim': colors.surfaceDim,
  'surfaceBright': colors.surfaceBright,
  'surfaceContainerLowest': colors.surfaceContainerLowest,
  'surfaceContainerLow': colors.surfaceContainerLow,
  'surfaceContainer': colors.surfaceContainer,
  'surfaceContainerHigh': colors.surfaceContainerHigh,
  'surfaceContainerHighest': colors.surfaceContainerHighest,
};

/// The colors screens use for text drawn straight on a surface.
Map<String, Color> _textColors(ColorScheme colors) => {
  'onSurface': colors.onSurface,
  'onSurfaceVariant': colors.onSurfaceVariant,
  'primary': colors.primary,
  'secondary': colors.secondary,
  'tertiary': colors.tertiary,
  'error': colors.error,
};

void _expectContrast(
  String scheme,
  String foregroundName,
  Color foreground,
  String backgroundName,
  Color background,
  double minimum,
) {
  final ratio = contrast(foreground, background);
  expect(
    ratio,
    greaterThanOrEqualTo(minimum),
    reason:
        '$scheme: $foregroundName on $backgroundName is '
        '${ratio.toStringAsFixed(2)}:1, below $minimum:1',
  );
}

void main() {
  group('contrast', () {
    for (final MapEntry(key: name, value: colors) in _schemes.entries) {
      test('$name text meets AA on every surface', () {
        for (final text in _textColors(colors).entries) {
          for (final surface in _surfaces(colors).entries) {
            _expectContrast(
              name,
              text.key,
              text.value,
              surface.key,
              surface.value,
              4.5,
            );
          }
        }
      });

      test('$name text meets AA on its own fill', () {
        final pairs = <(String, Color, String, Color)>[
          ('onPrimary', colors.onPrimary, 'primary', colors.primary),
          ('onSecondary', colors.onSecondary, 'secondary', colors.secondary),
          ('onTertiary', colors.onTertiary, 'tertiary', colors.tertiary),
          ('onError', colors.onError, 'error', colors.error),
          (
            'onPrimaryContainer',
            colors.onPrimaryContainer,
            'primaryContainer',
            colors.primaryContainer,
          ),
          (
            'onSecondaryContainer',
            colors.onSecondaryContainer,
            'secondaryContainer',
            colors.secondaryContainer,
          ),
          (
            'onTertiaryContainer',
            colors.onTertiaryContainer,
            'tertiaryContainer',
            colors.tertiaryContainer,
          ),
          (
            'onErrorContainer',
            colors.onErrorContainer,
            'errorContainer',
            colors.errorContainer,
          ),
          (
            'onInverseSurface',
            colors.onInverseSurface,
            'inverseSurface',
            colors.inverseSurface,
          ),
          (
            'inversePrimary',
            colors.inversePrimary,
            'inverseSurface',
            colors.inverseSurface,
          ),
          // The snapshot page's message sheet.
          (
            'onSurface',
            colors.onSurface,
            'secondaryContainer',
            colors.secondaryContainer,
          ),
          (
            'onSurfaceVariant',
            colors.onSurfaceVariant,
            'secondaryContainer',
            colors.secondaryContainer,
          ),
        ];
        for (final (foregroundName, foreground, backgroundName, background)
            in pairs) {
          _expectContrast(
            name,
            foregroundName,
            foreground,
            backgroundName,
            background,
            4.5,
          );
        }
      });

      test('$name notes meet AA', () {
        final theme = name == 'storybookColors'
            ? storybookTheme()
            : candlelightTheme();
        final snackBar = theme.snackBarTheme;
        final banner = theme.bannerTheme;
        final note = snackBar.backgroundColor!;
        _expectContrast(
          name,
          'snack bar text',
          snackBar.contentTextStyle!.color!,
          'snack bar',
          note,
          4.5,
        );
        _expectContrast(
          name,
          'snack bar action',
          snackBar.actionTextColor!,
          'snack bar',
          note,
          4.5,
        );
        _expectContrast(
          name,
          'disabled snack bar action',
          snackBar.disabledActionTextColor!,
          'snack bar',
          note,
          4.5,
        );
        _expectContrast(
          name,
          'snack bar close icon',
          snackBar.closeIconColor!,
          'snack bar',
          note,
          4.5,
        );
        _expectContrast(
          name,
          'banner text',
          theme.colorScheme.onSurface,
          'banner',
          banner.backgroundColor!,
          4.5,
        );
        _expectContrast(
          name,
          'banner button',
          theme.colorScheme.primary,
          'banner',
          banner.backgroundColor!,
          4.5,
        );
      });

      test('$name outlines meet 3:1 on every surface', () {
        for (final surface in _surfaces(colors).entries) {
          _expectContrast(
            name,
            'outline',
            colors.outline,
            surface.key,
            surface.value,
            3,
          );
        }
      });
    }

    test('the tinted candlelight page keeps text readable', () {
      final art = candlelightTheme().extension<StorybookArt>()!;
      final page = Color.alphaBlend(art.pageTint, storybookColors.surface);
      const colors = candlelightColors;
      final text = {
        'onSurface': colors.onSurface,
        'onSurfaceVariant': colors.onSurfaceVariant,
        'primary': colors.primary,
        'tertiary': colors.tertiary,
        'error': colors.error,
      };
      for (final color in text.entries) {
        _expectContrast(
          'candlelightColors',
          color.key,
          color.value,
          'the tinted page',
          page,
          4.5,
        );
      }
      _expectContrast(
        'candlelightColors',
        'outline',
        colors.outline,
        'the tinted page',
        page,
        3,
      );
    });

    // Text on the open book (#335) sits on the page-fill art. Its grain
    // varies (#363), so this is its darkest 2% (3x tile, 2nd percentile of
    // luminance), not its average. Re-measure when the art changes (#367).
    const pageFill = Color(0xFFE5D0A7);

    test('day text meets AA on the page art', () {
      for (final text in _textColors(storybookColors).entries) {
        _expectContrast(
          'storybookColors',
          text.key,
          text.value,
          'page-fill',
          pageFill,
          4.5,
        );
      }
      _expectContrast(
        'storybookColors',
        'outline',
        storybookColors.outline,
        'page-fill',
        pageFill,
        3,
      );
    });

    test('candlelight text meets AA on the tinted page art', () {
      final art = candlelightTheme().extension<StorybookArt>()!;
      final page = Color.alphaBlend(art.pageTint, pageFill);
      for (final text in _textColors(candlelightColors).entries) {
        _expectContrast(
          'candlelightColors',
          text.key,
          text.value,
          'the tinted page-fill',
          page,
          4.5,
        );
      }
      _expectContrast(
        'candlelightColors',
        'outline',
        candlelightColors.outline,
        'the tinted page-fill',
        page,
        3,
      );
    });
  });

  group('slips', () {
    final themes = {
      'storybookTheme': storybookTheme(),
      'candlelightTheme': candlelightTheme(),
    };

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      test('$name gives dialogs and sheets the parchment slip', () {
        final colors = theme.colorScheme;
        final dialog = theme.dialogTheme;
        expect(dialog.backgroundColor, colors.surfaceContainerLow);
        final dialogShape = dialog.shape! as RoundedRectangleBorder;
        expect(
          dialogShape.borderRadius,
          const BorderRadius.all(StorybookRadii.medium),
        );
        expect(dialogShape.side.color, colors.outlineVariant);

        final sheet = theme.bottomSheetTheme;
        expect(sheet.backgroundColor, colors.surfaceContainerLow);
        final sheetShape = sheet.shape! as RoundedRectangleBorder;
        expect(
          sheetShape.borderRadius,
          const BorderRadius.vertical(top: StorybookRadii.medium),
        );
        expect(sheetShape.side.color, colors.outlineVariant);
      });
    }
  });

  // Snack bars and banners are parchment notes laid on the page (#340).
  group('notes', () {
    final themes = {
      'storybookTheme': storybookTheme(),
      'candlelightTheme': candlelightTheme(),
    };

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      test('$name makes snack bars parchment notes', () {
        final colors = theme.colorScheme;
        final snackBar = theme.snackBarTheme;
        expect(snackBar.backgroundColor, colors.surfaceContainerHighest);
        expect(snackBar.behavior, SnackBarBehavior.floating);
        final shape = snackBar.shape! as RoundedRectangleBorder;
        expect(
          shape.borderRadius,
          const BorderRadius.all(StorybookRadii.medium),
        );
        expect(shape.side.color, colors.outlineVariant);
        expect(snackBar.contentTextStyle!.fontFamily, StorybookFonts.body);
        expect(snackBar.contentTextStyle!.color, colors.onSurface);
        expect(snackBar.actionTextColor, colors.primary);
      });

      test('$name makes banners parchment notes', () {
        final colors = theme.colorScheme;
        final banner = theme.bannerTheme;
        expect(banner.backgroundColor, colors.surfaceContainerHighest);
        expect(banner.dividerColor, colors.outlineVariant);
      });

      testWidgets('$name draws snack bars and banners', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    MaterialBanner(
                      content: const Text('No key'),
                      actions: [
                        TextButton(
                          onPressed: () {},
                          child: const Text('Settings'),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () => ScaffoldMessenger.of(context)
                          .showSnackBar(
                            SnackBar(
                              content: const Text('Saved.'),
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () {},
                              ),
                            ),
                          ),
                      child: const Text('Show'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Show'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final bannerMaterial = tester.widget<Material>(
          find
              .ancestor(
                of: find.text('No key'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(bannerMaterial.color, theme.colorScheme.surfaceContainerHighest);
        expect(find.text('Saved.'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);
      });
    }
  });

  group('code', () {
    test('the code style is the monospace face at body-small size', () {
      final text = storybookTheme().textTheme;
      final code = text.code!;
      expect(code.fontFamily, StorybookFonts.mono);
      expect(code.fontFamilyFallback, StorybookFonts.monoFallback);
      expect(code.fontSize, text.bodySmall!.fontSize);
    });

    test('a bare theme has the code style too', () {
      expect(ThemeData().textTheme.code, isNotNull);
    });
  });

  group('fields', () {
    final themes = {
      'storybookTheme': storybookTheme(),
      'candlelightTheme': candlelightTheme(),
    };

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      test('$name outlines text fields with small corners', () {
        final fields = theme.inputDecorationTheme;
        final border = fields.border;
        expect(border, isA<OutlineInputBorder>());
        expect(
          (border! as OutlineInputBorder).borderRadius,
          const BorderRadius.all(StorybookRadii.small),
        );
        expect(fields.alignLabelWithHint, isTrue);
        expect(fields.filled, isFalse);
      });

      testWidgets('$name draws fields with labels and errors', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Name',
                      errorText: 'Required',
                    ),
                  ),
                  TextField(maxLines: 4),
                  InputDecorator(
                    decoration: InputDecoration(labelText: 'Model'),
                    child: Text('x'),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Name'), findsOneWidget);
        expect(find.text('Required'), findsOneWidget);
        expect(find.text('Model'), findsOneWidget);
      });
    }
  });

  // Segmented buttons and chips are boxes like the fields (#340). The
  // colours they draw are already in the contrast table: onSecondaryContainer
  // on secondaryContainer (a selected segment), onSurface on surface (an
  // unselected segment, a chip label) and outline on surface (3:1).
  group('shapes', () {
    final themes = {
      'storybookTheme': storybookTheme(),
      'candlelightTheme': candlelightTheme(),
    };

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      test('$name gives segmented buttons small corners', () {
        final style = theme.segmentedButtonTheme.style!;
        final shape = style.shape!.resolve(const <WidgetState>{});
        expect(shape, isA<RoundedRectangleBorder>());
        expect(
          (shape! as RoundedRectangleBorder).borderRadius,
          const BorderRadius.all(StorybookRadii.small),
        );
        final side = style.side!.resolve(const <WidgetState>{});
        expect(side!.color, theme.colorScheme.outline);
      });

      test('$name gives chips small corners', () {
        final shape = theme.chipTheme.shape;
        expect(shape, isA<RoundedRectangleBorder>());
        final border = shape! as RoundedRectangleBorder;
        expect(
          border.borderRadius,
          const BorderRadius.all(StorybookRadii.small),
        );
        expect(border.side.color, theme.colorScheme.outlineVariant);
      });

      testWidgets('$name draws segmented buttons and chips', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('One')),
                      ButtonSegment(value: 1, label: Text('Two')),
                    ],
                    selected: const {0},
                    onSelectionChanged: (_) {},
                  ),
                  const Chip(label: Text('Chip')),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Two'), findsOneWidget);
        expect(find.text('Chip'), findsOneWidget);
      });
    }

    for (final MapEntry(key: name, value: colors) in _schemes.entries) {
      test('$name colours for segments and chips meet AA', () {
        _expectContrast(
          name,
          'onSecondaryContainer',
          colors.onSecondaryContainer,
          'secondaryContainer',
          colors.secondaryContainer,
          4.5,
        );
        _expectContrast(
          name,
          'onSurface',
          colors.onSurface,
          'surface',
          colors.surface,
          4.5,
        );
        _expectContrast(
          name,
          'outline',
          colors.outline,
          'surface',
          colors.surface,
          3,
        );
      });
    }
  });

  group('shape', () {
    final themes = {
      'storybookTheme': storybookTheme(),
      'candlelightTheme': candlelightTheme(),
    };

    test('each theme uses its color scheme', () {
      expect(storybookTheme().colorScheme, storybookColors);
      expect(storybookTheme().brightness, Brightness.light);
      expect(candlelightTheme().colorScheme, candlelightColors);
      expect(candlelightTheme().brightness, Brightness.dark);
    });

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      test('$name sets the body font and the heading font', () {
        final text = theme.textTheme;
        final body = {
          'bodySmall': text.bodySmall,
          'bodyMedium': text.bodyMedium,
          'titleMedium': text.titleMedium,
          'titleSmall': text.titleSmall,
          'labelLarge': text.labelLarge,
        };
        for (final style in body.entries) {
          expect(
            style.value!.fontFamily,
            StorybookFonts.body,
            reason: '$name ${style.key}',
          );
        }
        final headings = {
          'titleLarge': text.titleLarge,
          'headlineSmall': text.headlineSmall,
          'displayLarge': text.displayLarge,
        };
        for (final style in headings.entries) {
          expect(
            style.value!.fontFamily,
            StorybookFonts.heading,
            reason: '$name ${style.key}',
          );
        }
      });

      testWidgets('$name keeps the Material 3 text sizes', (tester) async {
        // Sizes come from the localized typography, so they are read from
        // a built context.
        Future<TextTheme> built(ThemeData data) async {
          late TextTheme text;
          await tester.pumpWidget(
            MaterialApp(
              theme: data,
              home: Builder(
                builder: (context) {
                  text = Theme.of(context).textTheme;
                  return const SizedBox();
                },
              ),
            ),
          );
          await tester.pumpAndSettle();
          return text;
        }

        final stock = await built(
          ThemeData(useMaterial3: true, brightness: theme.brightness),
        );
        final text = await built(theme);
        final sizes = {
          'displayLarge': (text.displayLarge, stock.displayLarge),
          'displayMedium': (text.displayMedium, stock.displayMedium),
          'displaySmall': (text.displaySmall, stock.displaySmall),
          'headlineLarge': (text.headlineLarge, stock.headlineLarge),
          'headlineMedium': (text.headlineMedium, stock.headlineMedium),
          'headlineSmall': (text.headlineSmall, stock.headlineSmall),
          'titleLarge': (text.titleLarge, stock.titleLarge),
          'titleMedium': (text.titleMedium, stock.titleMedium),
          'titleSmall': (text.titleSmall, stock.titleSmall),
          'bodyLarge': (text.bodyLarge, stock.bodyLarge),
          'bodyMedium': (text.bodyMedium, stock.bodyMedium),
          'bodySmall': (text.bodySmall, stock.bodySmall),
          'labelLarge': (text.labelLarge, stock.labelLarge),
          'labelMedium': (text.labelMedium, stock.labelMedium),
          'labelSmall': (text.labelSmall, stock.labelSmall),
        };
        for (final MapEntry(key: role, value: (ours, theirs))
            in sizes.entries) {
          expect(ours!.fontSize, isNotNull, reason: '$name $role');
          expect(ours.fontSize, theirs!.fontSize, reason: '$name $role');
        }
      });

      test('$name carries the art tints', () {
        expect(theme.extension<StorybookArt>(), isNotNull);
      });
    }

    test('the day tints are transparent', () {
      final art = storybookTheme().extension<StorybookArt>()!;
      expect(art.deskTint.a, 0);
      expect(art.pageTint.a, 0);
    });

    test('the art tints copy and blend', () {
      final day = storybookTheme().extension<StorybookArt>()!;
      final night = candlelightTheme().extension<StorybookArt>()!;
      expect(day.lerp(night, 1).pageTint, night.pageTint);
      expect(day.lerp(night, 0).deskTint, day.deskTint);
      expect(day.lerp(null, 0.5), same(day));
      final copy = day.copyWith(deskTint: night.deskTint);
      expect(copy.deskTint, night.deskTint);
      expect(copy.pageTint, day.pageTint);
    });

    test('pubspec.yaml declares both font families', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final family in [StorybookFonts.heading, StorybookFonts.body]) {
        expect(
          pubspec,
          matches(
            RegExp(
              '^\\s*- family: ${RegExp.escape(family)}\\s*\$',
              multiLine: true,
            ),
          ),
          reason: '$family is not a font family in pubspec.yaml',
        );
      }
    });

    for (final MapEntry(key: name, value: theme) in themes.entries) {
      testWidgets('$name draws the common controls', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              appBar: AppBar(title: const Text('Title')),
              body: Column(
                children: [
                  FilledButton(onPressed: () {}, child: const Text('Filled')),
                  OutlinedButton(
                    onPressed: () {},
                    child: const Text('Outlined'),
                  ),
                  const TextField(),
                  const AlertDialog(
                    title: Text('Dialog'),
                    content: Text('Content'),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Filled'), findsOneWidget);
        expect(find.text('Dialog'), findsOneWidget);
      });
    }
  });

  group('apps', () {
    void expectStorybookApp(
      WidgetTester tester, {
      ThemeMode mode = ThemeMode.system,
    }) {
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme!.colorScheme, storybookColors);
      expect(app.darkTheme!.colorScheme, candlelightColors);
      expect(app.themeMode, mode);
    }

    ThemeData themeOfHome(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(CampaignsPage)));

    void useDarkMode(WidgetTester tester) {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    }

    testWidgets('the app uses the storybook theme by day', (tester) async {
      await tester.pumpWidget(
        AzeRpgApp(
          keyStore: InMemorySecureKeyStore(),
          localDatabase: withAdvancedFeatures(),
        ),
      );
      await tester.pumpAndSettle();

      expectStorybookApp(tester);
      final theme = Theme.of(tester.element(find.byType(CampaignsPage)));
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme, storybookColors);
    });

    testWidgets('the app turns to candlelight in dark mode', (tester) async {
      useDarkMode(tester);
      await tester.pumpWidget(
        AzeRpgApp(
          keyStore: InMemorySecureKeyStore(),
          localDatabase: withAdvancedFeatures(),
        ),
      );
      await tester.pumpAndSettle();

      expectStorybookApp(tester);
      final theme = Theme.of(tester.element(find.byType(CampaignsPage)));
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme, candlelightColors);
      expect(find.text('New campaign'), findsOneWidget);
      expect(find.text('Resume campaign'), findsOneWidget);
    });

    testWidgets('the startup error screen uses the storybook theme', (
      tester,
    ) async {
      await tester.pumpWidget(StartupErrorApp(onRetry: () async {}));
      await tester.pumpAndSettle();

      expectStorybookApp(tester);
      final message = find.byKey(const Key('startup-error'));
      expect(message, findsOneWidget);
      expect(Theme.of(tester.element(message)).colorScheme, storybookColors);
    });

    testWidgets('the startup error screen turns to candlelight in dark mode', (
      tester,
    ) async {
      useDarkMode(tester);
      await tester.pumpWidget(StartupErrorApp(onRetry: () async {}));
      await tester.pumpAndSettle();

      expectStorybookApp(tester);
      final message = find.byKey(const Key('startup-error'));
      expect(message, findsOneWidget);
      expect(Theme.of(tester.element(message)).colorScheme, candlelightColors);
    });

    testWidgets('the app uses candlelight when Candlelight is chosen, even by '
        'day', (tester) async {
      await tester.pumpWidget(
        AzeRpgApp(
          keyStore: InMemorySecureKeyStore(),
          localDatabase: withAdvancedFeatures(
            MemoryDatabase()..settings[ThemeChoiceStore.key] = 'dark',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expectStorybookApp(tester, mode: ThemeMode.dark);
      expect(themeOfHome(tester).brightness, Brightness.dark);
      expect(themeOfHome(tester).colorScheme, candlelightColors);
    });

    testWidgets('the app uses the storybook theme when Storybook is chosen, '
        'even in dark mode', (tester) async {
      useDarkMode(tester);
      await tester.pumpWidget(
        AzeRpgApp(
          keyStore: InMemorySecureKeyStore(),
          localDatabase: withAdvancedFeatures(
            MemoryDatabase()..settings[ThemeChoiceStore.key] = 'light',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expectStorybookApp(tester, mode: ThemeMode.light);
      expect(themeOfHome(tester).brightness, Brightness.light);
      expect(themeOfHome(tester).colorScheme, storybookColors);
    });

    testWidgets('with Follow system the app follows a live dark-mode switch', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        AzeRpgApp(
          keyStore: InMemorySecureKeyStore(),
          localDatabase: withAdvancedFeatures(),
        ),
      );
      await tester.pumpAndSettle();
      expect(themeOfHome(tester).brightness, Brightness.light);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(themeOfHome(tester).brightness, Brightness.dark);
      expect(themeOfHome(tester).colorScheme, candlelightColors);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(themeOfHome(tester).brightness, Brightness.light);
      expect(themeOfHome(tester).colorScheme, storybookColors);
    });

    testWidgets('a theme change applies at once', (tester) async {
      final services = AppServices(
        mode: ProviderMode.offline,
        database: withAdvancedFeatures(),
        keyStore: InMemorySecureKeyStore(),
      );
      addTearDown(services.close);
      await tester.pumpWidget(AzeRpgApp(services: services));
      await tester.pumpAndSettle();
      expect(themeOfHome(tester).brightness, Brightness.light);

      unawaited(services.themeChoice.set(ThemeMode.dark));
      await tester.pumpAndSettle();

      expectStorybookApp(tester, mode: ThemeMode.dark);
      expect(themeOfHome(tester).brightness, Brightness.dark);
      expect(themeOfHome(tester).colorScheme, candlelightColors);
    });

    testWidgets('the startup error screen uses candlelight when told to, even '
        'by day', (tester) async {
      await tester.pumpWidget(
        StartupErrorApp(onRetry: () async {}, themeMode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();

      expectStorybookApp(tester, mode: ThemeMode.dark);
      final message = find.byKey(const Key('startup-error'));
      expect(Theme.of(tester.element(message)).colorScheme, candlelightColors);
    });

    testWidgets('the startup error screen uses storybook when told to, even '
        'in dark mode', (tester) async {
      useDarkMode(tester);
      await tester.pumpWidget(
        StartupErrorApp(onRetry: () async {}, themeMode: ThemeMode.light),
      );
      await tester.pumpAndSettle();

      expectStorybookApp(tester, mode: ThemeMode.light);
      final message = find.byKey(const Key('startup-error'));
      expect(Theme.of(tester.element(message)).colorScheme, storybookColors);
    });
  });
}
