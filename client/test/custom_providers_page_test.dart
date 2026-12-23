// Custom providers on screen (#447): adding, editing and removing one on the
// Providers page, the plain-http warning, the Android localhost note, and
// the play screen's check before a turn for a keyless or removed custom
// provider. Stores are in memory and HTTP is faked; every tap is made
// visible first, and a missed tap fails (flutter_test_config.dart).
import 'dart:convert';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/providers_page.dart';
import 'package:azerpg_client/screens/widgets/server_models_dialog.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/custom_providers.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/providers_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

const _campaignId = 'campaign';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

void main() {
  group('the Providers page', () {
    late InMemorySecureKeyStore keys;
    late CustomProviderStore store;
    late List<http.Request> requests;
    late ProvidersController controller;
    var serverIsEmpty = false;

    setUp(() {
      keys = InMemorySecureKeyStore();
      store = CustomProviderStore(LocalSettingsRepository(MemoryDatabase()));
      requests = [];
      serverIsEmpty = false;
      final httpClient = MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'data': serverIsEmpty
                ? <Map<String, String>>[]
                : [
                    {'id': 'llama3.2'},
                    {'id': 'qwen2.5'},
                  ],
          }),
          200,
        );
      });
      controller = ProvidersController(
        keyStore: keys,
        loadCatalog: () async => testCatalog(),
        clientFor: (provider) async => FakeOpenRouterClient(),
        customStore: store,
        customClientFor: (provider, {readKey, model}) => InferenceClient(
          provider: provider,
          readKey: readKey ?? keys.keyReaderFor(provider.id),
          httpClient: httpClient,
          model: model ?? 'm',
        ),
      );
    });

    /// Opens Add or remove providers, where servers are added.
    Future<void> manage(WidgetTester tester) =>
        _tap(tester, find.byKey(const Key('providers-manage')));

    Future<void> home(WidgetTester tester) async {
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
    }

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: ProvidersPage(
            controller: controller,
            openLink: (_) async => true,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'adds Ollama on localhost with models from the server, edits it '
      'and removes it',
      (tester) async {
        await open(tester);
        await manage(tester);
        expect(find.byKey(const Key('providers-group-custom')), findsOneWidget);

        await _tap(tester, find.byKey(const Key('providers-add-custom')));
        await _enter(tester, 'custom-name', 'Ollama');
        // A LAN address over plain http warns, but does not block.
        await _enter(tester, 'custom-url', 'http://192.168.1.20:11434/v1');
        expect(find.byKey(const Key('custom-url-warning')), findsOneWidget);
        await _enter(tester, 'custom-url', 'http://localhost:11434/v1');
        expect(find.byKey(const Key('custom-url-warning')), findsNothing);
        expect(find.byKey(const Key('custom-android-note')), findsNothing);
        expect(
          find.byKey(const Key('custom-key')),
          findsNothing,
          reason: 'no key by default',
        );

        await _tap(tester, find.byKey(const Key('custom-fetch-models')));
        expect(
          requests.single.url.toString(),
          'http://localhost:11434/v1/models',
        );
        expect(requests.single.headers.containsKey('Authorization'), isFalse);
        await _tap(tester, find.byKey(const Key('server-model-llama3.2')));
        await _tap(tester, find.byKey(const Key('server-model-qwen2.5')));
        await _tap(tester, find.byKey(const Key('server-models-apply')));
        expect(find.byKey(const Key('custom-fetched')), findsOneWidget);
        await _tap(tester, find.byKey(const Key('custom-save')));

        expect(find.byType(AlertDialog), findsNothing);
        final saved = (await store.load()).single;
        expect(saved.id, 'custom-ollama');
        expect(saved.models, ['llama3.2', 'qwen2.5']);
        expect(saved.needsKey, isFalse);
        expect(find.text('Ollama'), findsOneWidget);
        await home(tester);
        expect(find.text('No key needed'), findsOneWidget);
        await _tap(tester, find.text('Ollama'));
        expect(
          find.descendant(
            of: find.byKey(const Key('custom-status-custom-ollama')),
            matching: find.text('No key needed'),
          ),
          findsOneWidget,
        );

        // Edit: a key is now needed.
        await _tap(tester, find.byKey(const Key('custom-edit-custom-ollama')));
        await _enter(tester, 'custom-name', 'Ollama box');
        await _tap(tester, find.byKey(const Key('custom-needs-key')));
        await _tap(tester, find.byKey(const Key('custom-save')));
        expect(
          find.byKey(const Key('custom-error')),
          findsOneWidget,
          reason: 'a key is needed and none is saved',
        );
        await _enter(tester, 'custom-key', 'box-key');
        await _tap(tester, find.byKey(const Key('custom-save')));
        expect(find.byType(AlertDialog), findsNothing);
        expect((await store.load()).single.name, 'Ollama box');
        expect(await keys.readProviderKey('custom-ollama'), 'box-key');

        // Remove: Keep first, then Remove.
        await _tap(
          tester,
          find.byKey(const Key('custom-remove-custom-ollama')),
        );
        await _tap(tester, find.text('Keep'));
        expect(await store.load(), hasLength(1));
        await _tap(
          tester,
          find.byKey(const Key('custom-remove-custom-ollama')),
        );
        await _tap(tester, find.byKey(const Key('custom-remove-confirm')));
        expect(await store.load(), isEmpty);
        expect(await keys.readProviderKey('custom-ollama'), isNull);
        expect(find.text('Ollama box'), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
    );

    String modelsBox(WidgetTester tester) => tester
        .widget<TextField>(find.byKey(const Key('custom-models')))
        .controller!
        .text;

    Future<void> openFetch(WidgetTester tester) async {
      await open(tester);
      await manage(tester);
      await _tap(tester, find.byKey(const Key('providers-add-custom')));
      await _enter(tester, 'custom-url', 'http://localhost:1234/v1');
      await _tap(tester, find.byKey(const Key('custom-fetch-models')));
    }

    testWidgets(
      'the server picker searches, ticks and sets the default; the box '
      'follows',
      (tester) async {
        await openFetch(tester);
        expect(find.text('Choose models'), findsOneWidget);
        expect(
          find.byKey(const Key('server-model-default-llama3.2')),
          findsNothing,
          reason: 'nothing is ticked at first',
        );
        final apply = find.byKey(const Key('server-models-apply'));
        expect(tester.widget<FilledButton>(apply).onPressed, isNull);

        await _enter(tester, 'server-models-search', 'qwen');
        expect(find.byKey(const Key('server-model-llama3.2')), findsNothing);
        await _tap(tester, find.byKey(const Key('server-model-qwen2.5')));
        await _enter(tester, 'server-models-search', '');
        await _tap(tester, find.byKey(const Key('server-model-llama3.2')));
        // The first tick is the default; the star moves it.
        await _tap(
          tester,
          find.byKey(const Key('server-model-default-llama3.2')),
        );
        await _tap(tester, apply);

        expect(modelsBox(tester), 'llama3.2\nqwen2.5');
        expect(
          find.text(
            'Chose 2 of 2 models from the server. '
            'The first is the default.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('Cancel leaves the box alone, and re-opening pre-ticks it', (
      tester,
    ) async {
      await openFetch(tester);
      await _tap(tester, find.byKey(const Key('server-model-qwen2.5')));
      await _tap(
        tester,
        find.descendant(
          of: find.byType(ServerModelsDialog),
          matching: find.text('Cancel'),
        ),
      );
      expect(modelsBox(tester), isEmpty);

      await _enter(tester, 'custom-models', 'typed-only\nqwen2.5');
      await _tap(tester, find.byKey(const Key('custom-fetch-models')));
      final typed = tester.widget<CheckboxListTile>(
        find.byKey(const Key('server-model-typed-only')),
      );
      expect(typed.value, isTrue);
      expect(find.text('Not on the server'), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const Key('server-model-llama3.2')),
            )
            .value,
        isFalse,
      );
      await _tap(tester, find.byKey(const Key('server-model-llama3.2')));
      await _tap(tester, find.byKey(const Key('server-models-apply')));
      expect(modelsBox(tester), 'typed-only\nllama3.2\nqwen2.5');
    });

    testWidgets('a server with no models opens no picker', (tester) async {
      serverIsEmpty = true;
      await openFetch(tester);
      expect(find.text('Choose models'), findsNothing);
      expect(find.byKey(const Key('custom-error')), findsOneWidget);
      expect(find.textContaining('listed no models'), findsOneWidget);
    });

    testWidgets('the picker fits a phone at large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openFetch(tester);
      tester.view.physicalSize = const Size(360, 640);
      await tester.pumpAndSettle();
      expect(find.text('Choose models'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a saved LAN provider keeps its plain-http warning', (
      tester,
    ) async {
      await store.save(
        const CustomProvider(
          id: 'custom-lan',
          name: 'LAN box',
          baseUrl: 'http://192.168.1.20:1234/v1',
          needsKey: false,
          models: ['m'],
        ),
      );
      await open(tester);

      await _tap(tester, find.text('LAN box'));
      expect(find.text('Unencrypted http'), findsOneWidget);
      expect(
        find.byKey(const Key('custom-warning-custom-lan')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const Key('custom-test-custom-lan')));
      expect(
        find.descendant(
          of: find.byKey(const Key('custom-status-custom-lan')),
          matching: find.text('Server answered'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('on Android, localhost is explained', (tester) async {
      await open(tester);
      await manage(tester);
      await _tap(tester, find.byKey(const Key('providers-add-custom')));
      await _enter(tester, 'custom-url', 'http://localhost:11434/v1');
      expect(find.byKey(const Key('custom-android-note')), findsOneWidget);
      await _enter(tester, 'custom-url', 'http://192.168.1.20:11434/v1');
      expect(find.byKey(const Key('custom-android-note')), findsNothing);
      expect(find.byKey(const Key('custom-url-warning')), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  });

  group('the play screen', () {
    late MemoryDatabase database;
    late CampaignModelSettingsService service;
    late InMemorySecureKeyStore keys;
    late List<CustomProvider> customs;

    setUp(() async {
      database = MemoryDatabase();
      service = CampaignModelSettingsService(database);
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey('sk-or-v1-page0123456789');
      customs = [];
      await saveCampaignRows(
        database,
        _campaignId,
        campaign: {
          'prompt_settings': {
            'model_settings': {'provider': 'custom-ollama', 'model': null},
          },
        },
      );
    });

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

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          routes: {
            '/providers': (context) => const Scaffold(body: Text('Providers')),
          },
          home: ConversationPage(
            campaignId: _campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider().client,
            keyStore: keys,
            modelSettings: service,
            providers: testRouter(keys, customProviders: () => customs),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a custom provider that needs no key plays with none', (
      tester,
    ) async {
      customs = [
        const CustomProvider(
          id: 'custom-ollama',
          name: 'Ollama',
          baseUrl: 'http://localhost:11434/v1',
          needsKey: false,
          models: ['llama3.2'],
        ),
      ];
      await open(tester);

      expect(find.byKey(const Key('connect-provider')), findsNothing);
      expect(sendEnabled(tester), isTrue);
    });

    testWidgets(
      'a removed custom provider is reported before any turn, and another '
      'can be chosen',
      (tester) async {
        await open(tester);

        expect(find.byKey(const Key('connect-provider')), findsOneWidget);
        expect(
          find.textContaining('not on this device (custom-ollama)'),
          findsOneWidget,
        );
        expect(sendEnabled(tester), isFalse);

        await _tap(tester, find.byKey(const Key('connect-provider-choose')));
        expect(find.text('custom-ollama (not on this device)'), findsWidgets);
        expect(find.byKey(const Key('turns-no-key')), findsOneWidget);
        await _tap(tester, find.byKey(const Key('turns-provider')));
        await tester.tap(find.text('OpenRouter').last);
        await tester.pumpAndSettle();
        await _tap(tester, find.byKey(const Key('campaign-model-save')));

        expect(find.byKey(const Key('connect-provider')), findsNothing);
        expect(sendEnabled(tester), isTrue);
      },
    );
  });
}
