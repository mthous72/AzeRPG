// One way to open the play screen (#573): every path into play builds its
// ConversationPage from the same PlayServices, so a play-screen dependency
// cannot be forgotten on one path.
import 'dart:typed_data';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/advanced_features.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

/// Every play-screen dependency of [page], to compare two pages.
List<Object?> _dependencies(ConversationPage page) => [
  page.streamClient,
  page.cache,
  page.outlines,
  page.npcState,
  page.journal,
  page.places,
  page.cast,
  page.characters,
  page.playStyle,
  page.contentLimits,
  page.houseRules,
  page.modelSettings,
  page.models,
  page.providers,
  page.keyStore,
  page.textSize,
  page.directorMode,
  page.defaultModels,
  page.story,
  page.saveStory,
  page.playOpening,
  page.advancedFeatures,
];

void main() {
  group('PlayServices', () {
    Future<bool> save(String name, Uint8List bytes) async => true;

    testWidgets('builds the play screen with every service', (tester) async {
      final database = MemoryDatabase();
      final services = PlayServices(
        streamClient: RecoveryProvider(offline: true).client,
        cache: SecureStorageCacheStore(MemoryStorage()),
        directorMode: DirectorModeStore(database),
        saveStory: save,
        advancedFeatures: false,
      );

      final page = services.page('c1', title: 'Ash Coast');

      expect(page.campaignId, 'c1');
      expect(page.title, 'Ash Coast');
      expect(page.streamClient, same(services.streamClient));
      expect(page.cache, same(services.cache));
      expect(page.directorMode, same(services.directorMode));
      expect(page.saveStory, same(save));
      expect(page.advancedFeatures, isFalse);
      // Every path plays a new campaign's opening turn (#325).
      expect(page.playOpening, isTrue);
    });

    testWidgets('an open play screen follows the Advanced setting (#578)', (
      tester,
    ) async {
      final store = AdvancedFeaturesStore(MemoryDatabase());
      final services = PlayServices(
        streamClient: RecoveryProvider(offline: true).client,
        cache: SecureStorageCacheStore(MemoryStorage()),
        advancedSettings: store,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => services.open(context, 'c1'),
              child: const Text('Play'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Play'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      bool shown() => tester
          .widget<ConversationPage>(find.byType(ConversationPage))
          .advancedFeatures;

      expect(services.advancedFeatures, isFalse);
      expect(shown(), isFalse);

      await store.set(on: true);
      await tester.pump();

      expect(services.advancedFeatures, isTrue);
      expect(shown(), isTrue);
    });

    testWidgets('opens play, or replaces the screen on top', (tester) async {
      final services = PlayServices(
        streamClient: RecoveryProvider(offline: true).client,
        cache: SecureStorageCacheStore(MemoryStorage()),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => TextButton(
                    onPressed: () => services.open(
                      context,
                      'c1',
                      title: 'Ash Coast',
                      replace: true,
                    ),
                    child: const Text('Replace'),
                  ),
                ),
              ),
              child: const Text('Push'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Push'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ConversationPage), findsOneWidget);
      expect(find.text('Replace', skipOffstage: false), findsNothing);
      // The first screen is still below play.
      expect(find.text('Push', skipOffstage: false), findsOneWidget);
    });
  });

  group('the app', () {
    const campaignId = 'c1';
    Future<bool> save(String name, Uint8List bytes) async => true;

    /// Lets a pushed or popped page settle. The offline services read
    /// secure storage, which has no platform here, so a page may keep
    /// loading: pump a while rather than until it settles.
    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> pumpHome(WidgetTester tester, MemoryDatabase database) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(
        () => saveCampaignRows(
          database,
          campaignId,
          campaign: {'title': 'Ash Coast'},
        ),
      );
      final services = AppServices(
        mode: ProviderMode.offline,
        database: database,
        keyStore: InMemorySecureKeyStore(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignsPage(services: services, saveBundle: save),
        ),
      );
      await tester.pump();
    }

    /// Play as a new campaign opens it, once created.
    Future<ConversationPage> fromNewCampaign(WidgetTester tester) async {
      await tester.tap(find.text('New campaign'));
      await settle(tester);
      // New campaign first asks how to play (#781).
      await tester.tap(find.byKey(const Key('new-campaign-play')));
      await settle(tester);
      tester
          .widget<CampaignCreationPage>(find.byType(CampaignCreationPage))
          .onCreated(const CampaignSummary(id: campaignId, title: 'Ash Coast'));
      await settle(tester);
      final page = find.byType(ConversationPage);
      final play = tester.widget<ConversationPage>(page);
      Navigator.of(tester.element(page)).pop();
      await settle(tester);
      return play;
    }

    /// Play as Resume opens it.
    Future<ConversationPage> fromResume(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('home-continue')));
      await settle(tester);
      await tester.tap(find.text('Ash Coast'));
      await settle(tester);
      return tester.widget<ConversationPage>(find.byType(ConversationPage));
    }

    for (final advanced in [false, true]) {
      testWidgets('opens play with the same services from a new campaign and '
          'from Resume, advanced features ${advanced ? 'on' : 'off'}', (
        tester,
      ) async {
        await pumpHome(
          tester,
          advanced ? withAdvancedFeatures() : MemoryDatabase(),
        );

        final created = await fromNewCampaign(tester);
        final resumed = await fromResume(tester);

        expect(created.campaignId, campaignId);
        expect(resumed.campaignId, campaignId);
        expect(created.title, 'Ash Coast');
        expect(resumed.title, 'Ash Coast');
        expect(created.advancedFeatures, advanced);
        // Both paths now pass director mode, the story exporter and its
        // save, which the new-campaign path once left out.
        expect(created.directorMode, isNotNull);
        expect(created.story, isNotNull);
        expect(created.saveStory, same(save));
        final a = _dependencies(created);
        final b = _dependencies(resumed);
        for (var i = 0; i < a.length; i++) {
          expect(
            identical(a[i], b[i]),
            isTrue,
            reason: 'dependency $i differs: ${a[i]} and ${b[i]}',
          );
        }
      });
    }
  });
}
