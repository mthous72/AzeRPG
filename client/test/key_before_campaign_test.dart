// Connect OpenRouter before the first campaign (#434, ADR-013): in direct
// mode with no key saved, New campaign shows the key step first, and saving
// a key goes straight on to creation. With a key, or offline, creation opens
// directly. Every test keeps its data in memory: no real storage is touched
// (#389, #391, #392).
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/openrouter_settings_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/advanced_features.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _storageError = 'Secure key storage is not available on this device';

void main() {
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
    await tester
        .pumpWidget(MaterialApp(home: CampaignsPage(services: services)));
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

  Future<void> tapNewCampaign(WidgetTester tester) async {
    await tester.tap(find.text('New campaign'));
    await settle(tester);
  }

  Future<void> saveKey(WidgetTester tester, String key) async {
    await tester.enterText(find.byType(TextField), key);
    await tester.pump();
    await tester.tap(find.byKey(const Key('openrouter-key-step-save')));
    await settle(tester);
  }

  final keyStep = find.byType(OpenRouterSettingsPage, skipOffstage: false);
  final creation = find.byType(CampaignCreationPage, skipOffstage: false);

  CampaignCreationPage creationPage(WidgetTester tester) =>
      tester.widget<CampaignCreationPage>(find.byType(CampaignCreationPage));

  testWidgets('no key in direct mode: key step, then creation, then play',
      (tester) async {
    final keyStore = InMemorySecureKeyStore();
    final services =
        await pumpHome(tester, mode: ProviderMode.direct, keyStore: keyStore);

    await tapNewCampaign(tester);

    expect(find.byType(OpenRouterSettingsPage), findsOneWidget);
    expect(find.text('Connect OpenRouter'), findsOneWidget);
    expect(find.textContaining('AzeRPG tells your story with an AI model'),
        findsOneWidget);
    expect(find.byKey(const Key('openrouter-copy-keys-link')), findsOneWidget);
    expect(find.text('Save and continue'), findsOneWidget);
    expect(find.text('Test connection'), findsNothing);
    expect(find.text('Delete key'), findsNothing);
    expect(creation, findsNothing);

    await saveKey(tester, 'sk-or-test');

    expect(find.byType(CampaignCreationPage), findsOneWidget);
    expect(creationPage(tester).advancedFeatures, isFalse);
    expect(keyStep, findsNothing);
    expect(await keyStore.readOpenRouterKey(), 'sk-or-test');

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
    creationPage(tester).onCreated(campaign);
    await settle(tester);

    expect(find.byType(ConversationPage), findsOneWidget);
    expect(creation, findsNothing);
    expect(find.byKey(const Key('connect-openrouter')), findsNothing);

    // Closes the play screen before the test ends.
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  });

  testWidgets('back from creation goes home, not to the key step',
      (tester) async {
    await pumpHome(tester,
        mode: ProviderMode.direct, keyStore: InMemorySecureKeyStore());
    await tapNewCampaign(tester);
    await saveKey(tester, 'sk-or-test');

    Navigator.of(tester.element(find.byType(CampaignCreationPage))).pop();
    await settle(tester);

    expect(creation, findsNothing);
    expect(keyStep, findsNothing);
    expect(find.text('New campaign'), findsOneWidget);
  });

  testWidgets('back out of the key step goes home without a key',
      (tester) async {
    final keyStore = InMemorySecureKeyStore();
    await pumpHome(tester, mode: ProviderMode.direct, keyStore: keyStore);
    await tapNewCampaign(tester);

    Navigator.of(tester.element(find.byType(OpenRouterSettingsPage))).pop();
    await settle(tester);

    expect(keyStep, findsNothing);
    expect(creation, findsNothing);
    expect(find.text('New campaign'), findsOneWidget);
    expect(await keyStore.readOpenRouterKey(), isNull);
  });

  testWidgets('a saved key in direct mode opens creation directly',
      (tester) async {
    final keyStore = InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-test');
    await pumpHome(tester, mode: ProviderMode.direct, keyStore: keyStore);

    await tapNewCampaign(tester);

    expect(find.byType(CampaignCreationPage), findsOneWidget);
    expect(keyStep, findsNothing);
  });

  testWidgets('offline mode opens creation directly and never reads the key',
      (tester) async {
    final keyStore = FakeKeyStore();
    await pumpHome(tester, mode: ProviderMode.offline, keyStore: keyStore);

    await tapNewCampaign(tester);

    expect(find.byType(CampaignCreationPage), findsOneWidget);
    expect(keyStep, findsNothing);
    expect(keyStore.reads, 0);
  });

  testWidgets('with Advanced features on, the key step comes first too',
      (tester) async {
    await pumpHome(tester,
        mode: ProviderMode.direct,
        keyStore: InMemorySecureKeyStore(),
        database: withAdvancedFeatures());

    await tapNewCampaign(tester);

    expect(find.byType(OpenRouterSettingsPage), findsOneWidget);
    expect(creation, findsNothing);

    await saveKey(tester, 'sk-or-test');

    expect(find.byType(CampaignCreationPage), findsOneWidget);
    expect(creationPage(tester).advancedFeatures, isTrue);
  });

  testWidgets('unreadable storage shows the storage error and stays',
      (tester) async {
    final keyStore = FakeKeyStore.failing();
    await pumpHome(tester, mode: ProviderMode.direct, keyStore: keyStore);

    await tapNewCampaign(tester);

    expect(find.byType(OpenRouterSettingsPage), findsOneWidget);
    expect(find.text(_storageError), findsOneWidget);

    await saveKey(tester, 'sk-or-test');

    expect(find.text(_storageError), findsWidgets);
    expect(find.byType(OpenRouterSettingsPage), findsOneWidget);
    expect(creation, findsNothing);
  });
}
