// The theme setting (#466): one setting of this device, Follow system by
// default, under Tools › Theme on the home. Storybook is always light,
// Candlelight always dark.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/credits_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/theme_choice_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/advanced_features.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

/// A database whose settings cannot be read.
class _UnreadableDatabase extends MemoryDatabase {
  @override
  Future<T?> getSetting<T>(String key) async =>
      throw StateError('settings table is gone');
}

/// A database whose settings cannot be saved, as a full disk would.
class _FullDatabase extends MemoryDatabase {
  @override
  Future<void> putSetting(String key, Object value) async =>
      throw StateError('disk full');
}

/// A database that counts its settings reads.
class _CountingDatabase extends MemoryDatabase {
  var reads = 0;

  @override
  Future<T?> getSetting<T>(String key) {
    reads++;
    return super.getSetting<T>(key);
  }
}

/// A database whose settings reads wait for [release].
class _SlowDatabase extends MemoryDatabase {
  final release = Completer<void>();

  @override
  Future<T?> getSetting<T>(String key) async {
    await release.future;
    return super.getSetting<T>(key);
  }
}

void main() {
  group('ThemeChoiceStore', () {
    test('follows the system when nothing is saved', () async {
      final store = ThemeChoiceStore(MemoryDatabase());
      expect(store.mode, ThemeMode.system);

      await store.load();

      expect(store.mode, ThemeMode.system);
    });

    for (final mode in ThemeMode.values) {
      test('${mode.name} is saved, and loads as saved after a restart',
          () async {
        final database = MemoryDatabase();
        final store = ThemeChoiceStore(database);
        await store.load();
        // Start from another choice so each mode is really written.
        await store
            .set(mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

        await store.set(mode);
        expect(store.mode, mode);
        // A second store on the same database, as after a restart.
        final restarted = ThemeChoiceStore(database);
        await restarted.load();
        expect(restarted.mode, mode);
      });
    }

    test('uses one global key', () async {
      final database = MemoryDatabase();
      await ThemeChoiceStore(database).set(ThemeMode.dark);

      expect(ThemeChoiceStore.key, 'theme_mode');
      expect(database.settings, {'theme_mode': 'dark'});
    });

    for (final stored in <Object?>['purple', 42, true, '', null]) {
      test('loads ${jsonEncode(stored)} as Follow system', () async {
        final database = MemoryDatabase()
          ..settings[ThemeChoiceStore.key] = stored;
        final store = ThemeChoiceStore(database);

        await store.load();

        expect(store.mode, ThemeMode.system);
      });
    }

    test('an unreadable setting follows the system without failing', () async {
      final store = ThemeChoiceStore(_UnreadableDatabase());

      await expectLater(store.load(), completes);

      expect(store.mode, ThemeMode.system);
    });

    test('tells its listeners only when the choice changes', () async {
      final database = MemoryDatabase();
      final store = ThemeChoiceStore(database);
      var notified = 0;
      store.addListener(() => notified++);

      await store.load();
      expect(notified, 0, reason: 'nothing saved: still Follow system');

      await store.set(ThemeMode.system);
      expect(notified, 0);
      await store.set(ThemeMode.dark);
      expect(notified, 1);
      await store.set(ThemeMode.dark);
      expect(notified, 1);
      await store.set(ThemeMode.light);
      expect(notified, 2);

      final saved = ThemeChoiceStore(
          MemoryDatabase()..settings[ThemeChoiceStore.key] = 'dark');
      var loaded = 0;
      saved.addListener(() => loaded++);
      await saved.load();
      expect(saved.mode, ThemeMode.dark);
      expect(loaded, 1);
    });

    test('a choice made before the saved one loads wins', () async {
      final database = _SlowDatabase()
        ..settings[ThemeChoiceStore.key] = 'light';
      final store = ThemeChoiceStore(database);
      final loading = store.load();

      await store.set(ThemeMode.dark);
      database.release.complete();
      await loading;

      expect(store.mode, ThemeMode.dark);
      expect(database.settings[ThemeChoiceStore.key], 'dark');
    });

    test('reads the database once however often it is loaded', () async {
      final database = _CountingDatabase();
      final store = ThemeChoiceStore(database);

      final first = store.load();
      final second = store.load();
      await first;
      await store.load();

      expect(identical(first, second), isTrue);
      expect(database.reads, 1);
    });

    test('does not travel in an exported campaign', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, 'c');
      await ThemeChoiceStore(database).set(ThemeMode.dark);

      final bytes = await CampaignPorter(database).export(['c']);

      expect(utf8.decode(bytes, allowMalformed: true),
          isNot(contains('theme_mode')));
      expect(database.settings[ThemeChoiceStore.key], 'dark');
    });

    test('is kept when a campaign is deleted', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, 'c');
      await ThemeChoiceStore(database).set(ThemeMode.dark);

      await CampaignDeleter(database).delete('c');

      expect(await database.get('campaigns', 'c'), isNull);
      final store = ThemeChoiceStore(database);
      await store.load();
      expect(store.mode, ThemeMode.dark);
    });

    test('the app services hold one store', () {
      final services = AppServices(
          mode: ProviderMode.offline,
          database: MemoryDatabase(),
          keyStore: InMemorySecureKeyStore());
      addTearDown(services.close);

      expect(identical(services.themeChoice, services.themeChoice), isTrue);
    });
  });

  group('Tools › Theme', () {
    // A radio item hands its key to the menu item it builds, so find the
    // radio item itself.
    Finder radio(ThemeMode mode) => find.byWidgetPredicate((widget) =>
        widget is RadioMenuButton<ThemeMode> &&
        widget.key == Key('theme-${mode.name}'));

    Future<void> pumpApp(WidgetTester tester, MemoryDatabase database) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(AzeRpgApp(
          keyStore: InMemorySecureKeyStore(), localDatabase: database));
      await tester.pumpAndSettle();
    }

    Future<void> openTools(WidgetTester tester) async {
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
    }

    Future<void> openTheme(WidgetTester tester) async {
      await openTools(tester);
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
    }

    Future<void> pick(WidgetTester tester, ThemeMode mode) async {
      await openTheme(tester);
      await tester.tap(radio(mode));
      await tester.pumpAndSettle();
    }

    ThemeMode? chosen(WidgetTester tester) => tester
        .widget<RadioMenuButton<ThemeMode>>(radio(ThemeMode.system))
        .groupValue;

    ThemeData themeOfHome(WidgetTester tester) =>
        Theme.of(tester.element(find.byType(CampaignsPage)));

    void useDarkMode(WidgetTester tester) {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    }

    const labels = ['Follow system', 'Storybook', 'Candlelight'];

    testWidgets('a fresh install shows it under Tools, on Follow system',
        (tester) async {
      await pumpApp(tester, MemoryDatabase());

      expect(find.text('Theme'), findsNothing);
      expect(radio(ThemeMode.system), findsNothing);
      await openTheme(tester);

      for (final label in labels) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      for (final mode in ThemeMode.values) {
        expect(radio(mode), findsOneWidget, reason: mode.name);
      }
      expect(chosen(tester), ThemeMode.system);
      // In that order.
      final tops = [
        for (final label in labels) tester.getRect(find.text(label)).top
      ];
      expect(tops, orderedEquals([...tops]..sort()));
    });

    for (final (name, database) in [
      ('simple', MemoryDatabase.new),
      ('advanced', () => withAdvancedFeatures()),
    ]) {
      testWidgets('shows in $name mode', (tester) async {
        await pumpApp(tester, database());

        await openTools(tester);

        expect(find.text('Theme'), findsOneWidget);
        expect(find.text('Advanced features'), findsOneWidget);
      });
    }

    testWidgets(
        'picking Candlelight turns the home dark at once, and Follow system '
        'turns it back', (tester) async {
      final database = MemoryDatabase();
      await pumpApp(tester, database);
      expect(themeOfHome(tester).brightness, Brightness.light);

      await pick(tester, ThemeMode.dark);

      expect(database.settings[ThemeChoiceStore.key], 'dark');
      expect(radio(ThemeMode.dark), findsNothing, reason: 'the menu closes');
      expect(find.text('Theme'), findsNothing, reason: 'the menu closes');
      expect(themeOfHome(tester).brightness, Brightness.dark);

      await pick(tester, ThemeMode.system);

      expect(database.settings[ThemeChoiceStore.key], 'system');
      expect(themeOfHome(tester).brightness, Brightness.light);
    });

    testWidgets('picking Storybook in system dark mode turns the home light',
        (tester) async {
      useDarkMode(tester);
      final database = MemoryDatabase();
      await pumpApp(tester, database);
      expect(themeOfHome(tester).brightness, Brightness.dark);

      await pick(tester, ThemeMode.light);

      expect(database.settings[ThemeChoiceStore.key], 'light');
      expect(themeOfHome(tester).brightness, Brightness.light);
    });

    testWidgets('shows Candlelight chosen when it was saved', (tester) async {
      await pumpApp(
          tester, MemoryDatabase()..settings[ThemeChoiceStore.key] = 'dark');

      await openTheme(tester);

      expect(chosen(tester), ThemeMode.dark);
    });

    testWidgets('survives a restart', (tester) async {
      final database = MemoryDatabase();
      await pumpApp(tester, database);
      await pick(tester, ThemeMode.dark);

      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, database);

      expect(themeOfHome(tester).brightness, Brightness.dark);
      await openTheme(tester);
      expect(chosen(tester), ThemeMode.dark);
    });

    testWidgets('pushed screens use it too', (tester) async {
      await pumpApp(tester, MemoryDatabase());
      await pick(tester, ThemeMode.dark);

      await openTools(tester);
      await tester.tap(find.text('Credits and licenses'));
      await tester.pumpAndSettle();

      final credits = find.byType(CreditsPage);
      expect(credits, findsOneWidget);
      expect(Theme.of(tester.element(credits)).brightness, Brightness.dark);
    });

    testWidgets('a failed save says so and keeps the choice', (tester) async {
      await pumpApp(tester, _FullDatabase());

      await pick(tester, ThemeMode.dark);

      expect(
          find.textContaining('The theme could not be saved.'), findsOneWidget);
      expect(themeOfHome(tester).brightness, Brightness.dark);
      await openTheme(tester);
      expect(chosen(tester), ThemeMode.dark);
    });
  });
}
