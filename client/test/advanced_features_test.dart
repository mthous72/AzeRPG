// Advanced features (#430, ADR-013): one setting of this device, off by
// default, under Tools on the home. Off, the app is the simple path (import
// your cards and play); on, it is the full app.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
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
  group('AdvancedFeaturesStore', () {
    test('is off when nothing is saved', () async {
      final store = AdvancedFeaturesStore(MemoryDatabase());
      expect(store.isOn, isFalse);

      await store.load();

      expect(store.isOn, isFalse);
    });

    test('is saved, and loads as saved after a restart', () async {
      final database = MemoryDatabase();
      final store = AdvancedFeaturesStore(database);
      await store.load();

      await store.set(on: true);
      expect(store.isOn, isTrue);
      // A second store on the same database, as after a restart.
      final restarted = AdvancedFeaturesStore(database);
      await restarted.load();
      expect(restarted.isOn, isTrue);

      await store.set(on: false);
      final again = AdvancedFeaturesStore(database);
      await again.load();
      expect(again.isOn, isFalse);
    });

    test('uses one global key', () async {
      final database = MemoryDatabase();
      await AdvancedFeaturesStore(database).set(on: true);

      expect(AdvancedFeaturesStore.key, 'advanced_features');
      expect(database.settings, {'advanced_features': true});
    });

    for (final stored in <Object?>['true', 1, <String, dynamic>{}, null]) {
      test('loads $stored as off', () async {
        final database = MemoryDatabase()
          ..settings[AdvancedFeaturesStore.key] = stored;
        final store = AdvancedFeaturesStore(database);

        await store.load();

        expect(store.isOn, isFalse);
      });
    }

    test('an unreadable setting loads as off without failing', () async {
      final store = AdvancedFeaturesStore(_UnreadableDatabase());

      await expectLater(store.load(), completes);

      expect(store.isOn, isFalse);
    });

    test('tells its listeners only when the value changes', () async {
      final database = MemoryDatabase();
      final store = AdvancedFeaturesStore(database);
      var notified = 0;
      store.addListener(() => notified++);

      await store.load();
      expect(notified, 0, reason: 'nothing saved: still off');

      await store.set(on: true);
      expect(notified, 1);
      await store.set(on: true);
      expect(notified, 1);
      await store.set(on: false);
      expect(notified, 2);

      final saved = AdvancedFeaturesStore(
          MemoryDatabase()..settings[AdvancedFeaturesStore.key] = true);
      var loaded = 0;
      saved.addListener(() => loaded++);
      await saved.load();
      expect(saved.isOn, isTrue);
      expect(loaded, 1);
    });

    test('a choice made before the saved value loads wins', () async {
      final database = _SlowDatabase()
        ..settings[AdvancedFeaturesStore.key] = false;
      final store = AdvancedFeaturesStore(database);
      final loading = store.load();

      await store.set(on: true);
      database.release.complete();
      await loading;

      expect(store.isOn, isTrue);
      expect(database.settings[AdvancedFeaturesStore.key], isTrue);
    });

    test('reads the database once however often it is loaded', () async {
      final database = _CountingDatabase();
      final store = AdvancedFeaturesStore(database);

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
      await AdvancedFeaturesStore(database).set(on: true);

      final bytes = await CampaignPorter(database).export(['c']);

      expect(utf8.decode(bytes, allowMalformed: true),
          isNot(contains('advanced_features')));
      expect(database.settings[AdvancedFeaturesStore.key], isTrue);
    });

    test('is kept when a campaign is deleted', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, 'c');
      await AdvancedFeaturesStore(database).set(on: true);

      await CampaignDeleter(database).delete('c');

      expect(await database.get('campaigns', 'c'), isNull);
      final store = AdvancedFeaturesStore(database);
      await store.load();
      expect(store.isOn, isTrue);
    });

    test('the app services hold one store', () {
      final services = AppServices(
          mode: ProviderMode.offline,
          database: MemoryDatabase(),
          keyStore: InMemorySecureKeyStore());
      addTearDown(services.close);

      expect(identical(services.advancedFeatures, services.advancedFeatures),
          isTrue);
    });
  });

  group('Tools › Advanced features', () {
    // The checkbox item hands its key to the menu item it builds, so find
    // the checkbox item itself.
    final item = find.byWidgetPredicate((widget) =>
        widget is CheckboxMenuButton &&
        widget.key == const Key('advanced-features'));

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

    bool? ticked(WidgetTester tester) =>
        tester.widget<CheckboxMenuButton>(item).value;

    testWidgets('a fresh install shows it under Tools, unticked',
        (tester) async {
      await pumpApp(tester, MemoryDatabase());

      expect(item, findsNothing);
      await openTools(tester);

      expect(item, findsOneWidget);
      expect(find.text('Advanced features'), findsOneWidget);
      expect(ticked(tester), isFalse);
    });

    testWidgets('ticking it turns the setting on, and again turns it off',
        (tester) async {
      final database = MemoryDatabase();
      await pumpApp(tester, database);

      await openTools(tester);
      await tester.tap(item);
      await tester.pumpAndSettle();

      expect(database.settings[AdvancedFeaturesStore.key], isTrue);
      expect(item, findsNothing, reason: 'the menu closes');
      await openTools(tester);
      expect(ticked(tester), isTrue);

      await tester.tap(item);
      await tester.pumpAndSettle();

      expect(database.settings[AdvancedFeaturesStore.key], isFalse);
      await openTools(tester);
      expect(ticked(tester), isFalse);
    });

    testWidgets('shows ticked when it was saved on', (tester) async {
      await pumpApp(
          tester, MemoryDatabase()..settings[AdvancedFeaturesStore.key] = true);

      await openTools(tester);

      expect(ticked(tester), isTrue);
    });

    testWidgets('survives a restart', (tester) async {
      final database = MemoryDatabase();
      await pumpApp(tester, database);
      await openTools(tester);
      await tester.tap(item);
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, database);
      await openTools(tester);

      expect(ticked(tester), isTrue);
    });

    testWidgets('a failed save says so and keeps the choice', (tester) async {
      await pumpApp(tester, _FullDatabase());

      await openTools(tester);
      await tester.tap(item);
      await tester.pumpAndSettle();

      expect(find.textContaining('Advanced features could not be saved.'),
          findsOneWidget);
      await openTools(tester);
      expect(ticked(tester), isTrue);
    });
  });

  group('carries the setting', () {
    Future<void> pumpHome(WidgetTester tester, MemoryDatabase database) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = AppServices(
          mode: ProviderMode.offline,
          database: database,
          keyStore: InMemorySecureKeyStore());
      await tester
          .pumpWidget(MaterialApp(home: CampaignsPage(services: services)));
      await tester.pump();
    }

    /// Lets a pushed or popped page settle. The offline services read
    /// secure storage, which has no platform here, so a page may keep
    /// loading: pump a while rather than until it settles.
    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<bool> newCampaign(WidgetTester tester) async {
      await tester.tap(find.text('New campaign'));
      await settle(tester);
      final page = find.byType(CampaignCreationPage);
      final advanced =
          tester.widget<CampaignCreationPage>(page).advancedFeatures;
      Navigator.of(tester.element(page)).pop();
      await settle(tester);
      return advanced;
    }

    Future<bool> resume(WidgetTester tester) async {
      // Continue, or Resume campaign with Advanced features on (#435).
      await tester.tap(find.byKey(const Key('home-continue')));
      await settle(tester);
      final page = find.byType(ResumeCampaignPage);
      final advanced = tester.widget<ResumeCampaignPage>(page).advancedFeatures;
      Navigator.of(tester.element(page)).pop();
      await settle(tester);
      return advanced;
    }

    testWidgets('off on a fresh install', (tester) async {
      await pumpHome(tester, MemoryDatabase());

      expect(await newCampaign(tester), isFalse);
      expect(await resume(tester), isFalse);
    });

    testWidgets('on when it was saved on', (tester) async {
      await pumpHome(tester, withAdvancedFeatures());

      expect(await newCampaign(tester), isTrue);
      expect(await resume(tester), isTrue);
    });

    testWidgets('on once it is ticked', (tester) async {
      await pumpHome(tester, MemoryDatabase());

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Advanced features'));
      await tester.pumpAndSettle();

      expect(await newCampaign(tester), isTrue);
      expect(await resume(tester), isTrue);
    });
  });
}
