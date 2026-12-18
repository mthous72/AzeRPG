// The start-up mode (#789, ADR-013): the setting and Settings, Start-up mode.
// The launch-time Simple / Advanced screen is gone (#936): the app opens in
// the mode used last, Simple on a first install.
import 'package:azerpg_client/services/whats_new/whats_new.dart';
import 'package:flutter/services.dart';
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/startup_mode_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settings_screen.dart';

/// A database whose settings cannot be read.
class _UnreadableSettings extends MemoryDatabase {
  @override
  Future<T?> getSetting<T>(String key) async =>
      throw StateError('settings table is gone');
}

AppServices _services(MemoryDatabase database) => AppServices(
  mode: ProviderMode.direct,
  database: database,
  keyStore: InMemorySecureKeyStore(),
  httpClient: MockClient((_) async => http.Response('', 503)),
);

/// Starts the app as startApp does: settings loaded and the default applied.
Future<AppServices> _start(
  WidgetTester tester,
  MemoryDatabase database, {
  Size size = const Size(1280, 800),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final services = _services(database);
  addTearDown(services.close);
  await tester.runAsync(() async {
    await Future.wait([
      services.advancedFeatures.load(),
      services.startupMode.load(),
    ]);
    await services.startupMode.applyTo(services.advancedFeatures);
  });
  await tester.pumpWidget(AzeRpgApp(services: services));
  await tester.pumpAndSettle();
  return services;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The Settings screen reads the what's-new file; the bundle caches what it
  // reads, so read it once with real I/O, outside the fake clock.
  setUpAll(() => rootBundle.loadString(whatsNewAsset));
  group('StartupModeStore', () {
    test('is ask when nothing is saved', () async {
      final store = StartupModeStore(MemoryDatabase());
      await store.load();
      expect(store.mode, StartupMode.ask);
    });

    for (final mode in StartupMode.values) {
      test(
        'is saved as ${mode.name}, and loads as saved after a restart',
        () async {
          final database = MemoryDatabase();
          final store = StartupModeStore(database);
          await store.load();

          await store.set(mode);
          final restarted = StartupModeStore(database);
          await restarted.load();

          expect(restarted.mode, mode);
        },
      );
    }

    test('a value it does not know is ask', () async {
      final database = MemoryDatabase()..settings[StartupModeStore.key] = 7;
      final store = StartupModeStore(database);
      await store.load();
      expect(store.mode, StartupMode.ask);
    });

    test('an unreadable setting is ask, without failing', () async {
      final store = StartupModeStore(_UnreadableSettings());
      await store.load();
      expect(store.mode, StartupMode.ask);
    });

    test('a default sets the mode', () async {
      final database = MemoryDatabase();
      final features = AdvancedFeaturesStore(database);
      final store = StartupModeStore(database);
      await Future.wait([features.load(), store.load()]);
      await store.set(StartupMode.advanced);

      await store.applyTo(features);
      expect(features.isOn, isTrue);

      await store.set(StartupMode.simple);
      await store.applyTo(features);
      expect(features.isOn, isFalse);
    });

    test('ask leaves the mode as it was last used', () async {
      final database = MemoryDatabase()
        ..settings[AdvancedFeaturesStore.key] = true;
      final features = AdvancedFeaturesStore(database);
      final store = StartupModeStore(database);
      await Future.wait([features.load(), store.load()]);

      await store.applyTo(features);
      expect(features.isOn, isTrue);
    });
  });

  group('opening', () {
    testWidgets('a fresh install opens the simple home, with no mode screen', (
      tester,
    ) async {
      final services = await _start(tester, MemoryDatabase());

      expect(find.text('New campaign'), findsOneWidget);
      expect(find.text('How do you want to play?'), findsNothing);
      expect(find.text('Campaign settings'), findsNothing);
      expect(services.advancedFeatures.isOn, isFalse);
    });

    testWidgets('an install last used in Advanced opens in Advanced', (
      tester,
    ) async {
      final database = MemoryDatabase()
        ..settings[AdvancedFeaturesStore.key] = true;
      final services = await _start(tester, database);

      expect(find.text('Campaign settings'), findsOneWidget);
      expect(services.advancedFeatures.isOn, isTrue);
    });

    testWidgets('works at large text on a narrow screen', (tester) async {
      await _start(
        tester,
        MemoryDatabase(),
        size: const Size(320, 568),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('New campaign'), findsOneWidget);
    });
  });

  group('a default', () {
    testWidgets('Always Advanced skips the screen and opens Advanced', (
      tester,
    ) async {
      final database = MemoryDatabase()
        ..settings[StartupModeStore.key] = 'advanced';
      final services = await _start(tester, database);

      expect(find.text('Campaign settings'), findsOneWidget);
      expect(services.advancedFeatures.isOn, isTrue);
    });

    testWidgets('Always Simple opens Simple, even after Advanced was ticked', (
      tester,
    ) async {
      final database = MemoryDatabase()
        ..settings[StartupModeStore.key] = 'simple'
        ..settings[AdvancedFeaturesStore.key] = true;
      final services = await _start(tester, database);

      expect(find.text('Campaign settings'), findsNothing);
      expect(services.advancedFeatures.isOn, isFalse);
    });

    testWidgets('an unreadable setting opens the home, not a crash', (
      tester,
    ) async {
      await _start(tester, _UnreadableSettings());
      expect(find.text('New campaign'), findsOneWidget);
    });
  });

  group('Settings', () {
    Future<AppServices> pumpHome(WidgetTester tester) async {
      final services = await _start(
        tester,
        MemoryDatabase()..settings[StartupModeStore.key] = 'simple',
      );
      await openSettings(tester);
      return services;
    }

    testWidgets('Start-up mode changes the default', (tester) async {
      final services = await pumpHome(tester);

      await tester.tap(find.byKey(const Key('startup-mode-advanced')));
      await pumpSettings(tester);

      expect(services.startupMode.mode, StartupMode.advanced);
      expect(
        services.database.getSetting<Object>(StartupModeStore.key),
        completion('advanced'),
      );
    });

    testWidgets('Same as last time keeps the mode last used', (tester) async {
      final services = await pumpHome(tester);

      await tester.tap(find.byKey(const Key('startup-mode-ask')));
      await pumpSettings(tester);

      expect(services.startupMode.mode, StartupMode.ask);
      final next = StartupModeStore(services.database);
      await tester.runAsync(next.load);
      expect(next.mode, StartupMode.ask);
      await tester.runAsync(() => next.applyTo(services.advancedFeatures));
      expect(services.advancedFeatures.isOn, isFalse);
    });

    testWidgets('Advanced features still switches mode for the session', (
      tester,
    ) async {
      final services = await pumpHome(tester);

      await tester.tap(find.text('Advanced features'));
      await pumpSettings(tester);

      expect(services.advancedFeatures.isOn, isTrue);
      await closeSettings(tester);
      expect(find.text('Campaign settings'), findsOneWidget);
    });
  });
}
