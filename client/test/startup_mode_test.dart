// Choosing Simple or Advanced at start-up (#789, ADR-013): the setting, the
// screen, Tools › Start-up mode, and that it comes before everything else.
import 'dart:ui' show CheckedState;

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/startup_mode_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/startup_mode_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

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

/// Starts the app as startApp does: settings loaded, the default applied,
/// and the screen shown unless a default is chosen.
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
  final ask = await tester.runAsync(() async {
    await Future.wait([
      services.advancedFeatures.load(),
      services.startupMode.load(),
    ]);
    return services.startupMode.applyTo(services.advancedFeatures);
  });
  await tester.pumpWidget(
    AzeRpgApp(services: services, showStartupChoice: ask ?? true),
  );
  await tester.pumpAndSettle();
  return services;
}

void main() {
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

    test('a default sets the mode and skips the screen', () async {
      final database = MemoryDatabase();
      final features = AdvancedFeaturesStore(database);
      final store = StartupModeStore(database);
      await Future.wait([features.load(), store.load()]);
      await store.set(StartupMode.advanced);

      expect(await store.applyTo(features), isFalse);
      expect(features.isOn, isTrue);

      await store.set(StartupMode.simple);
      expect(await store.applyTo(features), isFalse);
      expect(features.isOn, isFalse);
    });

    test('ask leaves the mode alone and shows the screen', () async {
      final database = MemoryDatabase()
        ..settings[AdvancedFeaturesStore.key] = true;
      final features = AdvancedFeaturesStore(database);
      final store = StartupModeStore(database);
      await Future.wait([features.load(), store.load()]);

      expect(await store.applyTo(features), isTrue);
      expect(features.isOn, isTrue);
    });
  });

  group('the start-up screen', () {
    testWidgets('a fresh install shows it first, with both descriptions', (
      tester,
    ) async {
      await _start(tester, MemoryDatabase());

      expect(find.byType(StartupModePage), findsOneWidget);
      for (final choice in startupModeChoices) {
        expect(find.text(choice.title), findsOneWidget);
        expect(find.text(choice.description), findsOneWidget);
      }
      expect(find.text('Use this mode by default'), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(find.byKey(const Key('startup-default')))
            .value,
        isFalse,
      );
      expect(find.text('New campaign'), findsNothing);
    });

    testWidgets('Simple is selected for a new install', (tester) async {
      final semantics = tester.ensureSemantics();
      await _start(tester, MemoryDatabase());
      final simple = tester.getSemantics(
        find.bySemanticsLabel(RegExp(r'^Simple\.')),
      );
      final advanced = tester.getSemantics(
        find.bySemanticsLabel(RegExp(r'^Advanced\.')),
      );
      expect(simple.flagsCollection.isChecked, CheckedState.isTrue);
      expect(advanced.flagsCollection.isChecked, CheckedState.isFalse);
      semantics.dispose();
    });

    testWidgets('picking Advanced opens the full home', (tester) async {
      final services = await _start(tester, MemoryDatabase());

      await tester.tap(find.byKey(const Key('startup-advanced')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('startup-continue')));
      await tester.pumpAndSettle();

      expect(find.byType(StartupModePage), findsNothing);
      expect(find.text('Campaign settings'), findsOneWidget);
      expect(services.advancedFeatures.isOn, isTrue);
      // No default was ticked: the screen will be shown again.
      expect(services.startupMode.mode, StartupMode.ask);
    });

    testWidgets('picking Simple opens the simple home', (tester) async {
      final database = MemoryDatabase()
        ..settings[AdvancedFeaturesStore.key] = true;
      final services = await _start(tester, database);

      await tester.tap(find.byKey(const Key('startup-simple')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('startup-continue')));
      await tester.pumpAndSettle();

      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Campaign settings'), findsNothing);
      expect(services.advancedFeatures.isOn, isFalse);
    });

    testWidgets('ticking the default saves it', (tester) async {
      final database = MemoryDatabase();
      final services = await _start(tester, database);

      await tester.tap(find.byKey(const Key('startup-advanced')));
      await tester.tap(find.byKey(const Key('startup-default')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('startup-continue')));
      await tester.pumpAndSettle();

      expect(services.startupMode.mode, StartupMode.advanced);
      expect(database.settings[StartupModeStore.key], 'advanced');
    });

    testWidgets('an upgraded install sees it once, with its mode selected', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final database = MemoryDatabase()
        ..settings[AdvancedFeaturesStore.key] = true;
      await _start(tester, database);

      expect(find.byType(StartupModePage), findsOneWidget);
      final advanced = tester.getSemantics(
        find.bySemanticsLabel(RegExp(r'^Advanced\.')),
      );
      expect(advanced.flagsCollection.isChecked, CheckedState.isTrue);
      semantics.dispose();
    });

    testWidgets('Enter continues with the selected mode', (tester) async {
      final services = await _start(tester, MemoryDatabase());

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.byType(StartupModePage), findsNothing);
      expect(services.advancedFeatures.isOn, isFalse);
    });

    testWidgets('works at large text on a narrow screen', (tester) async {
      await _start(
        tester,
        MemoryDatabase(),
        size: const Size(320, 568),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('startup-continue')), findsOneWidget);
    });

    testWidgets('comes before Connect a provider', (tester) async {
      await _start(tester, MemoryDatabase());
      expect(find.text('Connect a provider'), findsNothing);

      await tester.tap(find.byKey(const Key('startup-continue')));
      await tester.pumpAndSettle();
      expect(find.text('Connect a provider'), findsNothing);

      await tester.tap(find.text('New campaign'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await waitFor(
        tester,
        () => find.text('Connect a provider').evaluate().isNotEmpty,
        reason: 'Connect a provider',
      );
    });
  });

  group('a default', () {
    testWidgets('Always Advanced skips the screen and opens Advanced', (
      tester,
    ) async {
      final database = MemoryDatabase()
        ..settings[StartupModeStore.key] = 'advanced';
      final services = await _start(tester, database);

      expect(find.byType(StartupModePage), findsNothing);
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

      expect(find.byType(StartupModePage), findsNothing);
      expect(find.text('Campaign settings'), findsNothing);
      expect(services.advancedFeatures.isOn, isFalse);
    });

    testWidgets('an unreadable setting shows the screen, not a crash', (
      tester,
    ) async {
      await _start(tester, _UnreadableSettings());
      expect(find.byType(StartupModePage), findsOneWidget);
    });
  });

  group('Tools', () {
    Future<AppServices> pumpHome(WidgetTester tester) async {
      final services = await _start(
        tester,
        MemoryDatabase()..settings[StartupModeStore.key] = 'simple',
      );
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      return services;
    }

    testWidgets('Start-up mode changes the default', (tester) async {
      final services = await pumpHome(tester);

      await tester.tap(find.widgetWithText(SubmenuButton, 'Start-up mode'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(RadioMenuButton<StartupMode>, 'Always Advanced'),
      );
      await tester.pumpAndSettle();

      expect(services.startupMode.mode, StartupMode.advanced);
      expect(
        services.database.getSetting<Object>(StartupModeStore.key),
        completion('advanced'),
      );
    });

    testWidgets('Ask each time brings the screen back', (tester) async {
      final services = await pumpHome(tester);

      await tester.tap(find.widgetWithText(SubmenuButton, 'Start-up mode'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(RadioMenuButton<StartupMode>, 'Ask each time'),
      );
      await tester.pumpAndSettle();

      expect(services.startupMode.mode, StartupMode.ask);
      final next = StartupModeStore(services.database);
      await tester.runAsync(next.load);
      expect(next.mode, StartupMode.ask);
      expect(
        await tester.runAsync(() => next.applyTo(services.advancedFeatures)),
        isTrue,
      );
    });

    testWidgets('Advanced features still switches mode for the session', (
      tester,
    ) async {
      final services = await pumpHome(tester);

      await tester.tap(find.text('Advanced features'));
      await tester.pumpAndSettle();

      expect(services.advancedFeatures.isOn, isTrue);
      expect(find.text('Campaign settings'), findsOneWidget);
    });
  });
}
