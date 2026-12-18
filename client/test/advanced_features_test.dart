// Advanced features (#430, ADR-013): one setting of this device, off by
// default, under Tools on the home. Off, the app is the simple path (import
// your cards and play); on, it is the full app.
import 'package:azerpg_client/services/whats_new/whats_new.dart';
import 'package:flutter/services.dart';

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
import 'support/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The Settings screen reads the what's-new file; the bundle caches what it
  // reads, so read it once with real I/O, outside the fake clock.
  setUpAll(() => rootBundle.loadString(whatsNewAsset));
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
      final store = AdvancedFeaturesStore(UnreadableSettingsDatabase());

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
        MemoryDatabase()..settings[AdvancedFeaturesStore.key] = true,
      );
      var loaded = 0;
      saved.addListener(() => loaded++);
      await saved.load();
      expect(saved.isOn, isTrue);
      expect(loaded, 1);
    });

    test('a choice made before the saved value loads wins', () async {
      final database = GatedSettingsDatabase()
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
      final database = CountingSettingsDatabase();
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

      expect(
        utf8.decode(bytes, allowMalformed: true),
        isNot(contains('advanced_features')),
      );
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
        keyStore: InMemorySecureKeyStore(),
      );
      addTearDown(services.close);

      expect(
        identical(services.advancedFeatures, services.advancedFeatures),
        isTrue,
      );
    });
  });

  group('Settings › Advanced features', () {
    final item = find.byKey(const Key('advanced-features'));

    Future<void> pumpApp(WidgetTester tester, MemoryDatabase database) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        AzeRpgApp(keyStore: InMemorySecureKeyStore(), localDatabase: database),
      );
      await tester.pumpAndSettle();
    }

    bool? ticked(WidgetTester tester) =>
        tester.widget<SwitchListTile>(item).value;

    testWidgets('a fresh install shows it in Settings, unticked', (
      tester,
    ) async {
      await pumpApp(tester, MemoryDatabase());

      expect(item, findsNothing);
      await openSettings(tester);

      expect(item, findsOneWidget);
      expect(find.text('Advanced features'), findsOneWidget);
      expect(ticked(tester), isFalse);
    });

    testWidgets('it is no longer in the Tools menu', (tester) async {
      await pumpApp(tester, MemoryDatabase());

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();

      expect(find.text('Advanced features'), findsNothing);
    });

    testWidgets('ticking it turns the setting on, and again turns it off', (
      tester,
    ) async {
      final database = MemoryDatabase();
      await pumpApp(tester, database);

      await openSettings(tester);
      await tester.tap(item);
      await pumpSettings(tester);

      expect(database.settings[AdvancedFeaturesStore.key], isTrue);
      expect(ticked(tester), isTrue);

      await tester.tap(item);
      await pumpSettings(tester);

      expect(database.settings[AdvancedFeaturesStore.key], isFalse);
      expect(ticked(tester), isFalse);
    });

    testWidgets('shows ticked when it was saved on', (tester) async {
      await pumpApp(
        tester,
        MemoryDatabase()..settings[AdvancedFeaturesStore.key] = true,
      );

      await openSettings(tester);

      expect(ticked(tester), isTrue);
    });

    testWidgets('survives a restart', (tester) async {
      final database = MemoryDatabase();
      await pumpApp(tester, database);
      await openSettings(tester);
      await tester.tap(item);
      await pumpSettings(tester);

      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, database);
      await openSettings(tester);

      expect(ticked(tester), isTrue);
    });

    testWidgets('a failed save says so and keeps the choice', (tester) async {
      await pumpApp(tester, UnwritableSettingsDatabase());

      await openSettings(tester);
      await tester.tap(item);
      await pumpSettings(tester);

      expect(
        find.textContaining('Advanced features could not be saved.'),
        findsOneWidget,
      );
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
        keyStore: InMemorySecureKeyStore(),
      );
      await tester.pumpWidget(
        MaterialApp(home: CampaignsPage(services: services)),
      );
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
      // New campaign first asks how to play (#781).
      await tester.tap(find.byKey(const Key('new-campaign-play')));
      await settle(tester);
      final page = find.byType(CampaignCreationPage);
      final advanced = tester
          .widget<CampaignCreationPage>(page)
          .advancedFeatures;
      Navigator.of(tester.element(page)).pop();
      await settle(tester);
      return advanced;
    }

    Future<bool> resume(WidgetTester tester) async {
      // Continue, or Resume campaign with Advanced features on (#435).
      await tester.tap(find.byKey(const Key('home-continue')));
      await settle(tester);
      final page = find.byType(ResumeCampaignPage);
      final advanced = tester
          .widget<ResumeCampaignPage>(page)
          .play
          .advancedFeatures;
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

      await openSettings(tester);
      await tester.tap(find.text('Advanced features'));
      await pumpSettings(tester);
      await closeSettings(tester);

      expect(await newCampaign(tester), isTrue);
      expect(await resume(tester), isTrue);
    });
  });
}
