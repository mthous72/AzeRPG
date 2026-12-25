// Connect a provider before the first campaign (#434, ADR-013, #449): in
// direct mode, while the provider stories use has no key, New campaign shows
// the Providers page as a "Connect a provider" step first; once a key is
// saved and that provider is used for stories, Continue goes on to creation.
// With a ready provider, or offline, creation opens directly. Every test
// keeps its data in memory: no real storage is touched (#389, #391, #392).
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/game_master_creation_page.dart';
import 'package:azerpg_client/screens/providers_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/json_coerce.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/advanced_features.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

const _storageError = 'Secure key storage is not available on this device';

void main() {
  // The bundled catalog is read once with real I/O, outside the fake clock.
  setUpAll(() async {
    await ProviderCatalogLoader.shared.load();
  });

  Future<AppServices> pumpHome(
    WidgetTester tester, {
    required ProviderMode mode,
    required SecureKeyStore keyStore,
    MemoryDatabase? database,
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final services = AppServices(
      mode: mode,
      database: database ?? MemoryDatabase(),
      keyStore: keyStore,
      httpClient: MockClient((_) async => http.Response('', 503)),
    );
    addTearDown(services.close);
    await tester.pumpWidget(
      MaterialApp(home: CampaignsPage(services: services)),
    );
    await tester.pump();
    return services;
  }

  /// Lets a pushed or popped page settle, as in advanced_features_test.dart:
  /// pump a while rather than until it settles.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Lets the Providers page's load finish: it waits on futures that
  /// complete outside the fake clock.
  Future<void> waitForPage(WidgetTester tester) async {
    await waitFor(
      tester,
      () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
      reason: 'the Providers page to load',
    );
    await settle(tester);
  }

  /// New campaign first asks how to play (#781): chooses Play a character.
  Future<void> choosePlay(WidgetTester tester) async {
    final play = find.byKey(const Key('new-campaign-play'));
    if (play.evaluate().isEmpty) return;
    await tester.tap(play);
    await settle(tester);
  }

  Future<void> tapNewCampaign(WidgetTester tester) async {
    await tester.tap(find.text('New campaign'));
    // Checking the provider may read the catalog in real time: wait for
    // the key step or the creation page, whichever it opens.
    await waitFor(
      tester,
      () =>
          find
              .byType(ProvidersPage, skipOffstage: false)
              .evaluate()
              .isNotEmpty ||
          find.byType(NewCampaignKindPage).evaluate().isNotEmpty ||
          find.byType(CampaignCreationPage).evaluate().isNotEmpty,
      reason: 'the Providers or creation page to open',
    );
    await settle(tester);
    await waitForPage(tester);
    await choosePlay(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  /// Opens [id]'s page from the step, saves [key] there and comes back.
  Future<void> saveKey(WidgetTester tester, String id, String key) async {
    await tap(tester, find.byKey(Key('provider-tile-$id')));
    await tester.enterText(find.byKey(Key('provider-key-$id')), key);
    await tester.pump();
    await tap(tester, find.byKey(Key('provider-save-$id')));
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await settle(tester);
  }

  final keyStep = find.byType(ProvidersPage, skipOffstage: false);
  final creation = find.byType(CampaignCreationPage, skipOffstage: false);
  final continueButton = find.byKey(const Key('providers-continue'));

  FilledButton continueWidget(WidgetTester tester) =>
      tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Continue'),
          matching: find.bySubtype<FilledButton>(),
        ),
      );

  CampaignCreationPage creationPage(WidgetTester tester) =>
      tester.widget<CampaignCreationPage>(find.byType(CampaignCreationPage));

  testWidgets('no key in direct mode: the step, a Google key that could not be '
      'tested, Continue, creation, then play on Google AI Studio', (
    tester,
  ) async {
    final keyStore = InMemorySecureKeyStore();
    final database = MemoryDatabase();
    final services = await pumpHome(
      tester,
      mode: ProviderMode.direct,
      keyStore: keyStore,
      database: database,
    );

    await tapNewCampaign(tester);

    expect(find.byType(ProvidersPage), findsOneWidget);
    expect(find.text('Connect a provider'), findsOneWidget);
    expect(
      find.textContaining(
        'Pick a provider, get a key from its site, paste it here.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('providers-where-keys')), findsOneWidget);
    expect(find.byKey(const Key('providers-mine')), findsOneWidget);
    expect(find.text('OpenRouter settings'), findsNothing);
    expect(continueWidget(tester).onPressed, isNull);
    expect(creation, findsNothing);

    // The network answers 503, so the key is kept untested (#1164).
    await saveKey(tester, 'google-ai-studio', 'g-test');

    // OpenRouter had no key, so the first key saved tells the stories.
    expect(
      find.byKey(const Key('provider-story-google-ai-studio')),
      findsOneWidget,
    );
    expect(continueWidget(tester).onPressed, isNotNull);
    await tap(tester, continueButton);
    await choosePlay(tester);

    expect(find.byType(CampaignCreationPage), findsOneWidget);
    expect(creationPage(tester).advancedFeatures, isFalse);
    expect(keyStep, findsNothing);
    expect(await keyStore.readProviderKey('google-ai-studio'), 'g-test');

    final store = services.campaignStore;
    final user = await store.saveCharacter(
      character: {'id': 'user-1', 'name': 'Ari', 'role': 'user'},
      expectedRole: 'user',
    );
    final npc = await store.saveCharacter(
      character: {
        'id': 'npc-1',
        'name': 'Edrin',
        'role': 'npc',
        'description': 'The harbor master.',
      },
      expectedRole: 'npc',
    );
    final campaign = await store.createCampaign(
      title: 'Ash Coast',
      premise: 'A storm is coming.',
      userCharacterId: user.id,
      primaryNpcId: npc.id,
    );
    final row = await database.get('campaigns', campaign.id);
    expect(
      CampaignPromptSettings.fromJson(jsonMap(row!['prompt_settings']))
          .modelSettings
          .provider,
      'google-ai-studio',
    );
    creationPage(tester).onCreated(campaign);
    await settle(tester);
    await waitForPage(tester);

    expect(find.byType(ConversationPage), findsOneWidget);
    // Right after creation, the play screen names the campaign (#549).
    // The open book's heading at this width (#747).
    expect(find.text('Ash Coast'), findsOneWidget);
    expect(creation, findsNothing);
    expect(find.byKey(const Key('connect-openrouter')), findsNothing);
    expect(find.byKey(const Key('connect-provider')), findsNothing);

    // Closes the play screen before the test ends.
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('back from creation goes home, not to the key step', (
    tester,
  ) async {
    await pumpHome(
      tester,
      mode: ProviderMode.direct,
      keyStore: InMemorySecureKeyStore(),
    );
    await tapNewCampaign(tester);
    await saveKey(tester, 'openrouter', 'sk-or-test');
    await tap(tester, continueButton);
    await choosePlay(tester);

    Navigator.of(tester.element(find.byType(CampaignCreationPage))).pop();
    await settle(tester);

    expect(creation, findsNothing);
    expect(keyStep, findsNothing);
    expect(find.text('New campaign'), findsOneWidget);
  });

  testWidgets('back out of the key step goes home without a key', (
    tester,
  ) async {
    final keyStore = InMemorySecureKeyStore();
    await pumpHome(tester, mode: ProviderMode.direct, keyStore: keyStore);
    await tapNewCampaign(tester);

    Navigator.of(tester.element(find.byType(ProvidersPage))).pop();
    await settle(tester);

    expect(keyStep, findsNothing);
    expect(creation, findsNothing);
    expect(find.text('New campaign'), findsOneWidget);
    expect(await keyStore.readOpenRouterKey(), isNull);
  });

  testWidgets('a saved OpenRouter key opens creation directly, as before', (
    tester,
  ) async {
    final keyStore = InMemorySecureKeyStore.withOpenRouterKey('sk-or-test');
    await pumpHome(tester, mode: ProviderMode.direct, keyStore: keyStore);

    await tapNewCampaign(tester);

    expect(find.byType(CampaignCreationPage), findsOneWidget);
    expect(keyStep, findsNothing);
  });

  testWidgets(
    'stories on Groq: its key opens creation directly; without it, the '
    'step comes first even with an OpenRouter key',
    (tester) async {
      final database = MemoryDatabase()
        ..settings[defaultCampaignPromptSettingsKey] =
            const CampaignPromptSettings(
              modelSettings: CampaignModelSettings(provider: 'groq'),
            ).toJson();
      final keyStore = InMemorySecureKeyStore.withOpenRouterKey('sk-or-test');
      await pumpHome(
        tester,
        mode: ProviderMode.direct,
        keyStore: keyStore,
        database: database,
      );

      await tapNewCampaign(tester);
      expect(keyStep, findsOneWidget);
      expect(find.byKey(const Key('provider-story-groq')), findsOneWidget);
      expect(continueWidget(tester).onPressed, isNull);

      await saveKey(tester, 'groq', 'gsk-test');
      expect(continueWidget(tester).onPressed, isNotNull);
      Navigator.of(tester.element(find.byType(ProvidersPage))).pop();
      await settle(tester);

      await tapNewCampaign(tester);
      expect(find.byType(CampaignCreationPage), findsOneWidget);
      expect(keyStep, findsNothing);
    },
  );

  testWidgets('offline mode opens creation directly and never reads the key', (
    tester,
  ) async {
    final keyStore = FakeKeyStore();
    await pumpHome(tester, mode: ProviderMode.offline, keyStore: keyStore);

    await tapNewCampaign(tester);

    expect(find.byType(CampaignCreationPage), findsOneWidget);
    expect(keyStep, findsNothing);
    expect(keyStore.reads, 0);
  });

  testWidgets('with Advanced features on, the key step comes first too', (
    tester,
  ) async {
    await pumpHome(
      tester,
      mode: ProviderMode.direct,
      keyStore: InMemorySecureKeyStore(),
      database: withAdvancedFeatures(),
    );

    await tapNewCampaign(tester);

    expect(find.byType(ProvidersPage), findsOneWidget);
    expect(creation, findsNothing);

    await saveKey(tester, 'openrouter', 'sk-or-test');
    await tap(tester, continueButton);
    await choosePlay(tester);

    expect(find.byType(CampaignCreationPage), findsOneWidget);
    expect(creationPage(tester).advancedFeatures, isTrue);
  });

  testWidgets('unreadable storage shows the storage error and stays', (
    tester,
  ) async {
    final keyStore = FakeKeyStore.failing();
    await pumpHome(tester, mode: ProviderMode.direct, keyStore: keyStore);

    await tapNewCampaign(tester);

    expect(find.byType(ProvidersPage), findsOneWidget);
    expect(find.text(_storageError), findsOneWidget);

    await saveKey(tester, 'openrouter', 'sk-or-test');

    expect(find.text(_storageError), findsWidgets);
    expect(continueWidget(tester).onPressed, isNull);
    expect(find.byType(ProvidersPage), findsOneWidget);
    expect(creation, findsNothing);
  });
}
