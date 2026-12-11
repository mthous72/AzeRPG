// The main menu on closed books (#337) and its Credits and licenses entry
// (#371). With Advanced features off, the simple home (#435).
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/credits_page.dart';
import 'package:azerpg_client/screens/openrouter_settings_page.dart';
import 'package:azerpg_client/screens/providers_page.dart';
import 'package:azerpg_client/services/app_build.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/theme/closed_books.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/advanced_features.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _mainActions = [
  'New campaign',
  'Resume campaign',
  'Campaign settings',
  'OpenRouter settings',
];

const _tools = [
  'Providers',
  'Crash reports',
  'Turn events',
  'Credits and licenses',
];

const _simpleActions = ['New campaign', 'Continue'];

const _simpleTools = [
  'OpenRouter settings',
  'Credits and licenses',
  'Advanced features',
];

/// Pumps the app with Advanced features off, as on a fresh install. Every
/// service is in memory: no real storage or key is touched (#389).
Future<void> _pumpSimpleMenu(WidgetTester tester, Size size,
    {double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final services = AppServices(
    mode: ProviderMode.direct,
    database: MemoryDatabase(),
    keyStore: InMemorySecureKeyStore(),
    httpClient: MockClient((_) async => http.Response('', 503)),
  );
  addTearDown(services.close);
  await tester.pumpWidget(AzeRpgApp(services: services));
  await tester.pumpAndSettle();
}

Future<void> _openTools(WidgetTester tester) async {
  await tester.tap(find.text('Tools'));
  await tester.pumpAndSettle();
}

const _sizes = {
  'phone portrait': Size(412, 915),
  'small phone portrait': Size(320, 568),
  'phone landscape': Size(915, 412),
  'small window': Size(800, 600),
  'wide window': Size(1920, 1080),
  '4K window': Size(3840, 2160),
};

Future<void> _pumpMenu(WidgetTester tester, Size size,
    {double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(AzeRpgApp(localDatabase: withAdvancedFeatures()));
  await tester.pumpAndSettle();
}

void main() {
  group('ClosedBooksGeometry', () {
    for (final MapEntry(key: name, value: size) in _sizes.entries) {
      test('keeps the books, title and card on screen: $name', () {
        final screen = Offset.zero & size;
        final geometry = ClosedBooksGeometry.of(screen);

        for (final rect in [geometry.oxblood, geometry.title, geometry.card]) {
          expect(screen.intersect(rect), rect, reason: '$rect off $screen');
        }
        expect(geometry.card.height, greaterThanOrEqualTo(150));
        expect(geometry.card.width, greaterThanOrEqualTo(220));
        expect(geometry.card.width,
            lessThanOrEqualTo(ClosedBooksGeometry.maxCardWidth + 0.01));
        // The title sits on the top cover, above the card.
        expect(geometry.oxblood.contains(geometry.title.center), isTrue);
        expect(geometry.title.bottom, lessThanOrEqualTo(geometry.card.top));
      });
    }

    test('a window lays the books side by side; a phone fills with one', () {
      expect(ClosedBooksGeometry.of(Offset.zero & const Size(1280, 800)).wide,
          isTrue);
      expect(ClosedBooksGeometry.of(Offset.zero & const Size(915, 412)).wide,
          isTrue);
      final phone = ClosedBooksGeometry.of(Offset.zero & const Size(412, 915));
      expect(phone.wide, isFalse);
      expect(phone.oxblood.width, greaterThan(412 * 0.9));
    });
  });

  group('CampaignsPage', () {
    for (final MapEntry(key: name, value: size) in _sizes.entries) {
      testWidgets('every action is a 48-pixel button: $name', (tester) async {
        await _pumpMenu(tester, size);

        expect(tester.takeException(), isNull);
        for (final label in [..._mainActions, 'Tools']) {
          final button = find.ancestor(
              of: find.text(label),
              matching: find.bySubtype<ButtonStyleButton>());
          expect(button, findsOneWidget, reason: label);
          final rect = tester.getRect(button);
          expect(rect.height, greaterThanOrEqualTo(48 - 0.01), reason: label);
          expect((Offset.zero & size).contains(rect.center), isTrue,
              reason: '$label at $rect');
        }
      });
    }

    testWidgets('large text scrolls the card, not the screen', (tester) async {
      await _pumpMenu(tester, const Size(412, 915), textScale: 2);

      expect(tester.takeException(), isNull);
      for (final label in [..._mainActions, 'Tools']) {
        await tester.scrollUntilVisible(find.text(label), 100,
            scrollable: find.byType(Scrollable).first);
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
      }
    });

    testWidgets('the title on the cover names the screen', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpMenu(tester, const Size(1280, 800));

      expect(tester.getSemantics(find.text(appTitle)),
          matchesSemantics(label: appTitle, isHeader: true, namesRoute: true));
      // The art is decoration: no image is announced.
      expect(find.bySemanticsLabel(RegExp('book|desk', caseSensitive: false)),
          findsNothing);
      semantics.dispose();
    });

    testWidgets('Tools holds the support screens and the credits',
        (tester) async {
      await _pumpMenu(tester, const Size(1280, 800));
      for (final label in _tools) {
        expect(find.text(label), findsNothing);
      }

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();

      for (final label in _tools) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('Tools › Providers opens the Providers page (#445)',
        (tester) async {
      // One page, so the list is in the page's one scroll view.
      tester.view.physicalSize = const Size(600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final keyStore = InMemorySecureKeyStore();
      await keyStore.writeOpenRouterKey('sk-or-v1-saved');
      final services = AppServices(
        mode: ProviderMode.direct,
        database: withAdvancedFeatures(),
        keyStore: keyStore,
        httpClient: MockClient((_) async => http.Response('', 503)),
      );
      addTearDown(services.close);
      await tester.pumpWidget(AzeRpgApp(services: services));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      // The catalog asset is read with real I/O, outside the fake clock.
      await tester.runAsync(ProviderCatalogLoader.shared.load);
      keyStore.readIds.clear();
      await tester.tap(find.text('Providers'));
      // The menu closes, then the page is pushed.
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // The page waits for the catalog, which finished outside the fake
      // clock: real turns let that wait through.
      for (var turn = 0;
          turn < 20 &&
              find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
          turn++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.byType(ProvidersPage), findsOneWidget);
      // The OpenRouter key saved before the page existed shows as saved.
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('provider-openrouter')), 200,
          scrollable: find
              .descendant(
                  of: find.byKey(const Key('open-book-page-0')),
                  matching: find.byType(Scrollable))
              .first);
      expect(
          find.descendant(
              of: find.byKey(const Key('provider-status-openrouter')),
              matching: find.text('Key saved')),
          findsOneWidget);
      // No key value was read to list the providers.
      expect(keyStore.readIds, isEmpty);
    });

    testWidgets('Credits and licenses shows the app and its version',
        (tester) async {
      await _pumpMenu(tester, const Size(1280, 800));

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Credits and licenses'));
      await tester.pumpAndSettle();

      expect(find.byType(CreditsPage), findsOneWidget);
      expect(find.text(appVersionLabel()), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(OpenBook),
              matching: find.text('Credits and licenses')),
          findsOneWidget);
    });

    testWidgets('candlelight tints the books but not the menu', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpMenu(tester, const Size(1280, 800));

      expect(find.byType(ColorFiltered), findsOneWidget);
      expect(
          find.ancestor(
              of: find.text('New campaign'),
              matching: find.byType(ColorFiltered)),
          findsNothing);
    });
  });

  group('CampaignsPage, Advanced off (#435)', () {
    for (final MapEntry(key: name, value: size) in _sizes.entries) {
      testWidgets('New campaign and Continue only, 48-pixel buttons: $name',
          (tester) async {
        await _pumpSimpleMenu(tester, size);

        expect(tester.takeException(), isNull);
        for (final label in [..._simpleActions, 'Tools']) {
          final button = find.ancestor(
              of: find.text(label),
              matching: find.bySubtype<ButtonStyleButton>());
          expect(button, findsOneWidget, reason: label);
          final rect = tester.getRect(button);
          expect(rect.height, greaterThanOrEqualTo(48 - 0.01), reason: label);
          expect((Offset.zero & size).contains(rect.center), isTrue,
              reason: '$label at $rect');
        }
        for (final hidden in [
          'Resume campaign',
          'Campaign settings',
          'OpenRouter settings',
        ]) {
          expect(find.text(hidden), findsNothing, reason: hidden);
        }
      });
    }

    testWidgets('large text scrolls the card, not the screen', (tester) async {
      await _pumpSimpleMenu(tester, const Size(412, 915), textScale: 2);

      expect(tester.takeException(), isNull);
      for (final label in [..._simpleActions, 'Tools']) {
        await tester.scrollUntilVisible(find.text(label), 100,
            scrollable: find.byType(Scrollable).first);
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
      }
    });

    testWidgets('Tools holds OpenRouter settings, the credits and the switch',
        (tester) async {
      await _pumpSimpleMenu(tester, const Size(1280, 800));

      await _openTools(tester);

      for (final label in _simpleTools) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Crash reports'), findsNothing);
      expect(find.text('Turn events'), findsNothing);
      // Play uses OpenRouter only until a provider can be chosen (#446).
      expect(find.text('Providers'), findsNothing);
      // In that order, with the switch last (#430).
      final tops = [
        for (final label in _simpleTools) tester.getRect(find.text(label)).top
      ];
      expect(tops, orderedEquals([...tops]..sort()));
    });

    testWidgets('Tools › OpenRouter settings opens the key page',
        (tester) async {
      await _pumpSimpleMenu(tester, const Size(1280, 800));

      await _openTools(tester);
      await tester.tap(find.text('OpenRouter settings'));
      await tester.pumpAndSettle();

      expect(find.byType(OpenRouterSettingsPage), findsOneWidget);
    });

    testWidgets('Tools › Credits and licenses shows the app and its version',
        (tester) async {
      await _pumpSimpleMenu(tester, const Size(1280, 800));

      await _openTools(tester);
      await tester.tap(find.text('Credits and licenses'));
      await tester.pumpAndSettle();

      expect(find.byType(CreditsPage), findsOneWidget);
      expect(find.text(appVersionLabel()), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(OpenBook),
              matching: find.text('Credits and licenses')),
          findsOneWidget);
    });

    testWidgets('ticking Advanced features brings back the full home',
        (tester) async {
      await _pumpSimpleMenu(tester, const Size(1280, 800));

      await _openTools(tester);
      await tester.tap(find.text('Advanced features'));
      await tester.pumpAndSettle();

      for (final label in _mainActions) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Continue'), findsNothing);
      await _openTools(tester);
      for (final label in _tools) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // Only the home's button: OpenRouter settings left Tools.
      expect(find.text('OpenRouter settings'), findsOneWidget);

      await tester.tap(find.text('Advanced features'));
      await tester.pumpAndSettle();

      for (final label in _simpleActions) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      for (final hidden in [
        'Resume campaign',
        'Campaign settings',
        'OpenRouter settings',
      ]) {
        expect(find.text(hidden), findsNothing, reason: hidden);
      }
    });
  });
}
