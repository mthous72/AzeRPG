// Play needs OpenRouter (#323): in direct mode with no key saved, the play
// screen says so, links to the Providers page and blocks sending. An offline
// build says its narration is a placeholder.
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/default_models_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/settings/default_prompt_settings_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

/// Each turn fails as a direct turn with no key does.
class _NoKeyProvider extends FakeTurnProvider {
  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    throw const TurnStreamException(
      'OpenRouter key is not configured',
      code: 'provider_key_missing',
    );
  }
}

const _banner = Key('connect-openrouter');

void main() {
  late InMemorySecureKeyStore keyStore;

  setUp(() => keyStore = InMemorySecureKeyStore());

  /// Opens the play screen. '/providers' stands in for the Providers page:
  /// it saves [keyOnProviders], if given, and closes.
  Future<void> open(
    WidgetTester tester,
    FakeTurnProvider provider, {
    String? keyOnProviders,
    bool withKeyStore = true,
    DefaultModelsService? defaultModels,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/providers': (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                if (keyOnProviders != null) {
                  await keyStore.writeOpenRouterKey(keyOnProviders);
                }
                if (context.mounted) Navigator.of(context).pop();
              },
              child: const Text('Done'),
            ),
          ),
        },
        home: ConversationPage(
          campaignId: 'campaign',
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
          keyStore: withKeyStore ? keyStore : null,
          defaultModels: defaultModels,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool sendEnabled(WidgetTester tester) =>
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Send'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed !=
      null;

  testWidgets(
    'with no key saved, says play needs OpenRouter and blocks sending',
    (tester) async {
      await open(tester, FakeTurnProvider(), keyOnProviders: 'sk-or-test-key');

      expect(find.byKey(_banner), findsOneWidget);
      expect(find.textContaining('no OpenRouter key is saved'), findsOneWidget);
      expect(sendEnabled(tester), isFalse);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

      // Saving a key on the Providers page lets play start.
      await tester.tap(find.byKey(const Key('connect-openrouter-providers')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.byKey(_banner), findsNothing);
      expect(sendEnabled(tester), isTrue);
    },
  );

  testWidgets('stays blocked when Providers closes without a key', (
    tester,
  ) async {
    await open(tester, FakeTurnProvider());

    await tester.tap(find.byKey(const Key('connect-openrouter-providers')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.byKey(_banner), findsOneWidget);
    expect(sendEnabled(tester), isFalse);
  });

  testWidgets('with a key saved, plays as before', (tester) async {
    await keyStore.writeOpenRouterKey('sk-or-test-key');
    await open(tester, FakeTurnProvider());

    expect(find.byKey(_banner), findsNothing);
    expect(find.byKey(const Key('offline-notice')), findsNothing);
    expect(sendEnabled(tester), isTrue);
  });

  testWidgets('a turn that fails for a missing key shows the connect banner', (
    tester,
  ) async {
    // The key was there when the screen opened, then deleted.
    await keyStore.writeOpenRouterKey('sk-or-test-key');
    await open(tester, _NoKeyProvider());
    await keyStore.deleteOpenRouterKey();

    await tester.enterText(find.byType(TextField), 'open the door');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(find.byKey(_banner), findsOneWidget);
    expect(
      find.textContaining('OpenRouter key is not configured'),
      findsNothing,
    );
    expect(sendEnabled(tester), isFalse);
  });

  testWidgets('without a key store, nothing is checked', (tester) async {
    await open(tester, FakeTurnProvider(), withKeyStore: false);

    expect(find.byKey(_banner), findsNothing);
    expect(sendEnabled(tester), isTrue);
  });

  testWidgets('an offline build says its narration is a placeholder', (
    tester,
  ) async {
    await open(tester, FakeTurnProvider(mode: ProviderMode.offline));

    expect(find.byKey(const Key('offline-notice')), findsOneWidget);
    expect(
      find.textContaining('placeholder text, not a story'),
      findsOneWidget,
    );
    // Release builds can play through any provider (#541).
    final notice = find.byKey(const Key('offline-notice'));
    expect(
      find.descendant(
        of: notice,
        matching: find.textContaining('play through the provider you choose'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: notice, matching: find.textContaining('OpenRouter')),
      findsNothing,
    );
    expect(find.byKey(_banner), findsNothing);
    expect(sendEnabled(tester), isTrue);
  });

  testWidgets('an offline build never says the models differ (#510)', (
    tester,
  ) async {
    final database = MemoryDatabase();
    final defaults = DefaultPromptSettingsStore(
      LocalSettingsRepository(database),
    );
    await keyStore.writeProviderKey('xai', 'xai-test');
    await tester.runAsync(() async {
      await saveCampaignRows(database, 'campaign');
      await defaults.save(
        const CampaignPromptSettings(
          modelSettings: CampaignModelSettings(provider: 'xai'),
        ),
      );
    });
    final service = DefaultModelsService(
      defaults: defaults,
      campaigns: CampaignModelSettingsService(database),
      router: testRouter(keyStore),
      database: database,
    );
    // In direct mode, these defaults would show the notice.
    expect(
      await tester.runAsync(() => service.check('campaign', advanced: true)),
      isNotNull,
    );

    await open(
      tester,
      FakeTurnProvider(mode: ProviderMode.offline),
      defaultModels: service,
    );

    expect(find.byKey(const Key('offline-notice')), findsOneWidget);
    expect(find.byKey(const Key('model-defaults-notice')), findsNothing);
  });
}
