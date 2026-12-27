// The main menu on closed books (#337) and its Credits and licenses entry
// (#371). With Advanced features off, the simple home (#435).
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/credits_page.dart';
import 'package:azerpg_client/screens/providers_page.dart';
import 'package:azerpg_client/services/app_build.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/json_coerce.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/usage/usage_log.dart';
import 'package:azerpg_client/theme/closed_books.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/advanced_features.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settings_screen.dart';
import 'support/settle.dart';

const _mainActions = ['New campaign', 'Resume campaign', 'Campaign settings'];

const _tools = [
  'Providers',
  'Characters',
  'Reports',
  'Crash reports',
  'Credits and licenses',
];

const _simpleActions = ['New campaign', 'Continue'];

const _simpleTools = [
  'Providers',
  'Characters',
  'Reports',
  'Credits and licenses',
];

/// Pumps the app with Advanced features off, as on a fresh install. Every
/// service is in memory: no real storage or key is touched (#389).
Future<void> _pumpSimpleMenu(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // These tests are about the menu; the usage log notice (#967) floats over
  // it and has its own tests.
  final database = MemoryDatabase();
  database.settings[UsageLogStore.enabledKey] = false;
  final services = AppServices(
    mode: ProviderMode.direct,
    database: database,
    keyStore: InMemorySecureKeyStore(),
    httpClient: MockClient((_) async => http.Response('', 503)),
  );
  addTearDown(services.close);
  await tester.pumpWidget(AzeRpgApp(services: services));
  await tester.pumpAndSettle();
}

/// The Tools menu's entry [label]; the advanced home has a Providers
/// button of its own.
Finder _menuItem(String label) => find.widgetWithText(MenuItemButton, label);

/// Waits for the Providers page, which reads the bundled catalog: the load
/// finishes outside the fake clock, so real turns let it through.
Future<void> _waitForProviders(WidgetTester tester) async {
  // The menu closes, then the page is pushed.
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await waitFor(
    tester,
    () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
    reason: 'the Providers page to load',
  );
  await tester.pumpAndSettle();
  // The cost notice opens over the page (#1059).
  expect(find.byKey(const Key('provider-cost-notice')), findsOneWidget);
  await tester.tap(find.byKey(const Key('notice-close')));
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

Future<void> _pumpMenu(
  WidgetTester tester,
  Size size, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  // About the menu: the usage log notice (#967) has its own tests.
  final database = withAdvancedFeatures();
  database.settings[UsageLogStore.enabledKey] = false;
  await tester.pumpWidget(
    AzeRpgApp(keyStore: InMemorySecureKeyStore(), localDatabase: database),
  );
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
        expect(
          geometry.card.width,
          lessThanOrEqualTo(ClosedBooksGeometry.maxCardWidth + 0.01),
        );
        // The title sits on the top cover, above the card.
        expect(geometry.oxblood.contains(geometry.title.center), isTrue);
        expect(geometry.title.bottom, lessThanOrEqualTo(geometry.card.top));
      });
    }

    test('a window lays the books side by side; a phone fills with one', () {
      expect(
        ClosedBooksGeometry.of(Offset.zero & const Size(1280, 800)).wide,
        isTrue,
      );
      expect(
        ClosedBooksGeometry.of(Offset.zero & const Size(915, 412)).wide,
        isTrue,
      );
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
        for (final label in [..._mainActions, 'Settings', 'Tools']) {
          final button = find.ancestor(
            of: find.text(label),
            matching: find.bySubtype<ButtonStyleButton>(),
          );
          expect(button, findsOneWidget, reason: label);
          final rect = tester.getRect(button);
          expect(rect.height, greaterThanOrEqualTo(48 - 0.01), reason: label);
          expect(
            (Offset.zero & size).contains(rect.center),
            isTrue,
            reason: '$label at $rect',
          );
        }
      });
    }

    testWidgets('large text scrolls the card, not the screen', (tester) async {
      await _pumpMenu(tester, const Size(412, 915), textScale: 2);

      expect(tester.takeException(), isNull);
      for (final label in [..._mainActions, 'Settings', 'Tools']) {
        await tester.scrollUntilVisible(
          find.text(label),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
      }
    });

    testWidgets('the title on the cover names the screen', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpMenu(tester, const Size(1280, 800));

      expect(
        tester.getSemantics(find.text(appTitle)),
        matchesSemantics(label: appTitle, isHeader: true, namesRoute: true),
      );
      // The art is decoration: no image is announced.
      expect(
        find.bySemanticsLabel(RegExp('book|desk', caseSensitive: false)),
        findsNothing,
      );
      semantics.dispose();
    });

    testWidgets('Tools holds the support screens and the credits', (
      tester,
    ) async {
      await _pumpMenu(tester, const Size(1280, 800));
      for (final label in _tools) {
        expect(_menuItem(label), findsNothing);
      }
      // Providers is one entry, under Tools, not also a home button (#704).
      expect(find.byKey(const Key('home-providers')), findsNothing);

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();

      for (final label in _tools) {
        expect(_menuItem(label), findsOneWidget, reason: label);
      }
      expect(find.text('OpenRouter settings'), findsNothing);
    });

    testWidgets('Tools › Providers opens the Providers page (#445)', (
      tester,
    ) async {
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
      await tester.tap(_menuItem('Providers'));
      await _waitForProviders(tester);

      expect(find.byType(ProvidersPage), findsOneWidget);
      // The OpenRouter key saved before the page existed shows as saved.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('provider-openrouter')),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('open-book-page-0')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('provider-status-openrouter')),
          matching: find.text('Key saved'),
        ),
        findsOneWidget,
      );
      // With no choice saved, stories use OpenRouter, as before (#449).
      expect(
        find.byKey(const Key('provider-story-openrouter')),
        findsOneWidget,
      );
      // No key value was read to list the providers.
      expect(keyStore.readIds, isEmpty);
    });

    testWidgets('Credits and licenses shows the app and its version', (
      tester,
    ) async {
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
          matching: find.text('Credits and licenses'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('candlelight tints the books but not the menu', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _pumpMenu(tester, const Size(1280, 800));

      expect(find.byType(ColorFiltered), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('New campaign'),
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );
    });
  });

  group('CampaignsPage, Advanced off (#435)', () {
    for (final MapEntry(key: name, value: size) in _sizes.entries) {
      testWidgets('New campaign and Continue only, 48-pixel buttons: $name', (
        tester,
      ) async {
        await _pumpSimpleMenu(tester, size);

        expect(tester.takeException(), isNull);
        for (final label in [..._simpleActions, 'Settings', 'Tools']) {
          final button = find.ancestor(
            of: find.text(label),
            matching: find.bySubtype<ButtonStyleButton>(),
          );
          expect(button, findsOneWidget, reason: label);
          final rect = tester.getRect(button);
          expect(rect.height, greaterThanOrEqualTo(48 - 0.01), reason: label);
          expect(
            (Offset.zero & size).contains(rect.center),
            isTrue,
            reason: '$label at $rect',
          );
        }
        for (final hidden in [
          'Resume campaign',
          'Campaign settings',
          'OpenRouter settings',
          // In Tools, not on the simple home.
          'Providers',
        ]) {
          expect(find.text(hidden), findsNothing, reason: hidden);
        }
      });
    }

    testWidgets('large text scrolls the card, not the screen', (tester) async {
      await _pumpSimpleMenu(tester, const Size(412, 915), textScale: 2);

      expect(tester.takeException(), isNull);
      for (final label in [..._simpleActions, 'Settings', 'Tools']) {
        await tester.scrollUntilVisible(
          find.text(label),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
      }
    });

    testWidgets('Tools holds Providers and the credits, not the settings', (
      tester,
    ) async {
      await _pumpSimpleMenu(tester, const Size(1280, 800));

      await _openTools(tester);

      for (final label in _simpleTools) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Crash reports'), findsNothing);
      expect(find.text('Turn events'), findsNothing);
      // The settings moved to the Settings screen (#951).
      for (final moved in [
        'Theme',
        'Start-up mode',
        'Advanced features',
        "What's new",
      ]) {
        expect(find.text(moved), findsNothing, reason: moved);
      }
      // One page for every key, in both modes (#449).
      expect(find.text('OpenRouter settings'), findsNothing);
      // In that order.
      final tops = [
        for (final label in _simpleTools) tester.getRect(find.text(label)).top,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
    });

    testWidgets(
      'Tools › Providers: an old OpenRouter key shows saved, and Use for '
      'stories makes new campaigns, not old ones, use Google (#449)',
      (tester) async {
        // One page, so the list is in the page's one scroll view.
        tester.view.physicalSize = const Size(600, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final keyStore = InMemorySecureKeyStore();
        // Saved by a version before the Providers page.
        await keyStore.writeOpenRouterKey('sk-or-v1-saved');
        final database = MemoryDatabase();
        final services = AppServices(
          mode: ProviderMode.direct,
          database: database,
          keyStore: keyStore,
          httpClient: MockClient((_) async => http.Response('', 503)),
        );
        addTearDown(services.close);
        final store = services.campaignStore;
        Future<String> newCampaign(String title) async {
          final user = await store.saveCharacter(
            character: {'id': 'user-$title', 'name': 'Ari', 'role': 'user'},
            expectedRole: 'user',
          );
          final npc = await store.saveCharacter(
            character: {
              'id': 'npc-$title',
              'name': 'Edrin',
              'role': 'npc',
              'description': 'The harbor master.',
            },
            expectedRole: 'npc',
          );
          return (await store.createCampaign(
            title: title,
            premise: 'A storm is coming.',
            userCharacterId: user.id,
            primaryNpcId: npc.id,
          )).id;
        }

        Future<String> providerOf(String campaignId) async {
          final row = await database.get('campaigns', campaignId);
          return CampaignPromptSettings.fromJson(
            jsonMap(row!['prompt_settings']),
          ).modelSettings.provider;
        }

        final before = await tester.runAsync(() => newCampaign('Before'));
        await tester.pumpWidget(AzeRpgApp(services: services));
        await tester.pumpAndSettle();

        await _openTools(tester);
        await tester.runAsync(ProviderCatalogLoader.shared.load);
        await tester.tap(_menuItem('Providers'));
        await _waitForProviders(tester);

        expect(find.byType(ProvidersPage), findsOneWidget);
        expect(find.byKey(const Key('providers-mine')), findsOneWidget);
        final list = find
            .descendant(
              of: find.byKey(const Key('open-book-page-0')),
              matching: find.byType(Scrollable),
            )
            .first;
        Future<void> tap(Finder finder) async {
          await tester.scrollUntilVisible(finder, 200, scrollable: list);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await tester.scrollUntilVisible(
          find.byKey(const Key('provider-status-openrouter')),
          200,
          scrollable: list,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('provider-status-openrouter')),
            matching: find.text('Key saved'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('provider-story-openrouter')),
          findsOneWidget,
        );

        await tap(find.byKey(const Key('provider-tile-google-ai-studio')));
        await tester.enterText(
          find.byKey(const Key('provider-key-google-ai-studio')),
          'g-test',
        );
        await tester.pump();
        await tap(find.byKey(const Key('provider-save-google-ai-studio')));
        Future<void> back() async {
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await tester.pumpAndSettle();
        }

        // OpenRouter can still play, so it keeps telling stories.
        await back();
        expect(
          find.byKey(const Key('provider-story-openrouter')),
          findsOneWidget,
        );
        await tap(find.byKey(const Key('provider-tile-google-ai-studio')));
        await tap(find.byKey(const Key('provider-use-google-ai-studio')));
        await back();

        expect(
          find.byKey(const Key('provider-story-google-ai-studio')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('provider-story-openrouter')),
          findsNothing,
        );
        final after = await tester.runAsync(() => newCampaign('After'));
        expect(
          await tester.runAsync(() => providerOf(after!)),
          'google-ai-studio',
        );
        expect(await tester.runAsync(() => providerOf(before!)), 'openrouter');
      },
    );

    testWidgets('Tools › Credits and licenses shows the app and its version', (
      tester,
    ) async {
      await _pumpSimpleMenu(tester, const Size(1280, 800));

      await _openTools(tester);
      await tester.tap(find.text('Credits and licenses'));
      await tester.pumpAndSettle();

      expect(find.byType(CreditsPage), findsOneWidget);
      expect(find.text(appVersionLabel()), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(OpenBook),
          matching: find.text('Credits and licenses'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('ticking Advanced features brings back the full home', (
      tester,
    ) async {
      await _pumpSimpleMenu(tester, const Size(1280, 800));

      await openSettings(tester);
      await tester.tap(find.text('Advanced features'));
      await tester.pumpAndSettle();
      await closeSettings(tester);

      for (final label in _mainActions) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Continue'), findsNothing);
      await _openTools(tester);
      for (final label in _tools) {
        expect(_menuItem(label), findsOneWidget, reason: label);
      }
      // Providers is in Tools only (#704).
      expect(find.text('Providers'), findsOneWidget);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await openSettings(tester);
      await tester.tap(find.text('Advanced features'));
      await tester.pumpAndSettle();
      await closeSettings(tester);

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
