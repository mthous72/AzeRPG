// The provider and model pickers (#446): the model fields choose a
// provider and model for story turns, the outline and character cards (on
// the Providers page's Default models and the Model dialog since #510); the
// play screen says before any turn when the campaign's provider has no key,
// and offers another. Simple mode still plays with OpenRouter as before.
import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/default_models_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_model_catalog.dart';
import 'package:azerpg_client/services/settings/campaign_settings_form.dart';
import 'package:azerpg_client/screens/widgets/campaign_model_fields.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'openrouter_models_test.dart' show modelsReply;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/model_slot.dart';
import 'support/diagnostics.dart';

const _openRouterKey = 'sk-or-v1-picker0123456789abcdef';
const _campaignId = 'campaign';

/// [modelsReply] with the default model in Haiku's place.
final _reply = modelsReply
    .replaceAll('anthropic/claude-haiku-5.5', 'qwen/qwen4-35b-a3b')
    .replaceAll('Anthropic: Claude Haiku 5.5', 'Qwen: Qwen4 35B A3B');

OpenRouterModelCatalog _openRouterModels() => OpenRouterModelCatalog(
  client: OpenRouterClient(
    keyStore: FakeKeyStore(key: _openRouterKey),
    baseUrl: 'https://example.test/api/v1',
    httpClient: MockClient((request) async => http.Response(_reply, 200)),
  ),
  cache: SecureStorageCacheStore(MemoryStorage()),
  now: () => DateTime.utc(2026, 12, 10, 9),
);

/// Taps [finder] once it is scrolled into view; a missed tap fails.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late InMemorySecureKeyStore keys;

  setUp(() async {
    keys = InMemorySecureKeyStore();
    await keys.writeOpenRouterKey(_openRouterKey);
  });

  // The fields as the Model dialog lays them out, with every picker; the
  // Campaign settings page shows only the backup's since #510.
  group('model fields', () {
    Future<void> open(
      WidgetTester tester, {
      required ValueChanged<CampaignPromptSettings> onSave,
      http.Client? network,
    }) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final form = CampaignSettingsForm();
      addTearDown(form.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  CampaignModelFields(
                    form: form,
                    catalog: _openRouterModels(),
                    router: testRouter(keys, httpClient: network),
                  ),
                  TextButton(
                    onPressed: () => onSave(form.settings),
                    child: const Text('Save settings'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('chooses Groq for story turns and OpenRouter for the outline, '
        'and saves both', (tester) async {
      await keys.writeProviderKey('groq', 'gsk-picker');
      CampaignPromptSettings? saved;
      await open(tester, onSave: (settings) => saved = settings);

      // OpenRouter, as before.
      expect(
        slotValue(tester, 'turns'),
        'Default: Qwen: Qwen4 35B A3B · OpenRouter',
      );

      await openSlot(tester, 'turns');
      await _tap(tester, find.byKey(const Key('model-page-provider')));
      // Only providers with a key: Mistral and Cloudflare have none.
      expect(find.text('Mistral'), findsNothing);
      expect(find.text('Cloudflare Workers AI'), findsNothing);
      await tester.tap(find.text('Groq').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Free · 8K context · Reads images'),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const Key('provider-model-vision-1')));

      expect(slotValue(tester, 'turns'), 'Vision One · Groq');
      await chooseProvider(tester, 'outline', 'OpenRouter');

      await _tap(tester, find.text('Save settings'));

      final model = saved!.modelSettings;
      expect(model.provider, 'groq');
      expect(model.model, 'vision-1');
      expect(model.tasks, {ModelTask.outline: const ModelChoice()});
      expect(
        model.choiceFor(ModelTask.characters),
        model.turns,
        reason: 'character cards keep the campaign\'s provider',
      );
    });

    testWidgets(
      'a paid provider lists the suggested models first, as paid (#508)',
      (tester) async {
        await keys.writeProviderKey('openai', 'sk-proj-picker');
        CampaignPromptSettings? saved;
        await open(tester, onSave: (settings) => saved = settings);

        await openSlot(tester, 'turns');
        await showProvider(tester, 'OpenAI');
        expect(find.textContaining('Paid (your account)'), findsWidgets);
        // The fake network lists no models: the suggested ones only.
        await _tap(
          tester,
          find.byKey(const Key('provider-model-gpt-5.6-terra')),
        );
        expect(slotValue(tester, 'turns'), 'GPT-5.6 Terra · OpenAI');

        await _tap(tester, find.text('Save settings'));
        expect(saved!.modelSettings.provider, 'openai');
        expect(saved!.modelSettings.model, 'gpt-5.6-terra');
      },
    );

    testWidgets("a paid provider's live list error keeps the suggestions", (
      tester,
    ) async {
      await keys.writeProviderKey('xai', 'xai-picker');
      await open(
        tester,
        onSave: (_) {},
        network: MockClient((_) async => http.Response('', 503)),
      );

      await openSlot(tester, 'turns');
      await showProvider(tester, 'xAI (Grok)');

      expect(
        find.textContaining(
          'Showing the models AzeRPG suggests. '
          'xAI (Grok) is unavailable',
        ),
        findsOneWidget,
      );
    });

    testWidgets('chooses a backup for story turns, and clears it (#448)', (
      tester,
    ) async {
      await keys.writeProviderKey('groq', 'gsk-picker');
      CampaignPromptSettings? saved;
      await open(tester, onSave: (settings) => saved = settings);

      expect(find.text('No backup'), findsOneWidget);
      await chooseProvider(tester, 'turns', 'Groq');
      await chooseProvider(tester, 'backup', 'OpenRouter');
      await _tap(tester, find.text('Save settings'));

      expect(saved!.modelSettings.provider, 'groq');
      expect(saved!.modelSettings.backup, const ModelChoice());
      expect(saved!.modelSettings.toJson()['backup'], {
        'provider': openRouterProviderId,
        'model': null,
      });

      await chooseNone(tester, 'backup');
      await _tap(tester, find.text('Save settings'));

      expect(saved!.modelSettings.backup, isNull);
      expect(saved!.modelSettings.toJson(), isNot(contains('backup')));
    });

    testWidgets('without the provider pickers there is no backup field', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignSettingsPage(
            models: _openRouterModels(),
            onSave: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backup-slot')), findsNothing);
      expect(find.text('No backup'), findsNothing);
    });

    testWidgets('changing the provider back clears the model', (tester) async {
      await keys.writeProviderKey('groq', 'gsk-picker');
      CampaignPromptSettings? saved;
      await open(tester, onSave: (settings) => saved = settings);

      await openSlot(tester, 'turns');
      await showProvider(tester, 'Groq');
      await _tap(tester, find.byKey(const Key('provider-model-vision-1')));
      await chooseProvider(tester, 'turns', 'OpenRouter');
      await _tap(tester, find.text('Save settings'));

      expect(saved!.modelSettings.provider, openRouterProviderId);
      expect(saved!.modelSettings.model, isNull);
      expect(saved!.modelSettings.toJson(), {
        'model': null,
        'temperature': null,
        'max_output_tokens': null,
      });
    });
  });

  group('the model page (#1058)', () {
    Future<TextEditingController> open(
      WidgetTester tester, {
      required String provider,
      String model = '',
    }) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final form = CampaignSettingsForm()
        ..provider.value = provider
        ..model.text = model;
      addTearDown(form.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CampaignModelFields(
              form: form,
              catalog: _openRouterModels(),
              router: testRouter(keys),
              advanced: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return form.model;
    }

    testWidgets('a saved choice that cannot be used is named on its row and '
        'not offered again', (tester) async {
      await open(tester, provider: 'mistral');

      expect(slotValue(tester, 'turns'), contains('Mistral'));
      expect(find.byKey(const Key('turns-no-key')), findsOneWidget);
      await openSlot(tester, 'turns');
      expect(find.byKey(const Key('model-page-unusable')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('model-page-provider')));
      expect(find.text('Mistral'), findsNothing);
    });

    testWidgets('a model no longer listed is marked, and Back keeps it', (
      tester,
    ) async {
      await keys.writeProviderKey('groq', 'gsk-picker');
      final model = await open(tester, provider: 'groq', model: 'gone-1');

      expect(find.byKey(const Key('turns-not-listed')), findsOneWidget);
      await openSlot(tester, 'turns');
      expect(find.byKey(const Key('model-page-not-listed')), findsOneWidget);
      expect(find.byKey(const Key('provider-model-gone-1')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(model.text, 'gone-1');
    });
  });

  group('the play screen', () {
    late MemoryDatabase database;
    late CampaignModelSettingsService service;

    setUp(() async {
      database = MemoryDatabase();
      service = CampaignModelSettingsService(database);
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

    /// Opens the play screen; with [turns] it plays the opening, and with
    /// [withDefaults] the Model dialog offers Make these my defaults.
    Future<void> open(
      WidgetTester tester, {
      bool advancedFeatures = true,
      FakeTurnProvider? turns,
      bool withDefaults = false,
    }) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          routes: {
            // Stands in for the Providers page: saves a Mistral key.
            '/providers': (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  await keys.writeProviderKey('mistral', 'mistral-key');
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: const Text('Done'),
              ),
            ),
          },
          home: ConversationPage(
            campaignId: _campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: (turns ?? FakeTurnProvider()).client,
            keyStore: keys,
            modelSettings: service,
            providers: testRouter(keys),
            defaultModels: withDefaults
                ? DefaultModelsService(
                    defaults: DefaultPromptSettingsStore(
                      LocalSettingsRepository(database),
                    ),
                    campaigns: service,
                    router: testRouter(keys),
                    database: database,
                  )
                : null,
            playOpening: turns != null,
            advancedFeatures: advancedFeatures,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> mistralCampaign() => saveCampaignRows(
      database,
      _campaignId,
      campaign: {
        'prompt_settings': {
          'model_settings': {'provider': 'mistral', 'model': null},
        },
      },
    );

    testWidgets(
      'says the provider has no key before play, and plays once another '
      'provider is chosen',
      (tester) async {
        await mistralCampaign();
        await open(tester);

        expect(find.byKey(const Key('connect-provider')), findsOneWidget);
        expect(
          find.textContaining(
            'This campaign plays through Mistral, and no Mistral key is '
            'saved.',
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('connect-openrouter')), findsNothing);
        expect(sendEnabled(tester), isFalse);

        await _tap(tester, find.byKey(const Key('connect-provider-choose')));
        expect(slotValue(tester, 'turns'), contains('Mistral'));
        expect(find.byKey(const Key('turns-no-key')), findsOneWidget);
        await chooseProvider(tester, 'turns', 'OpenRouter');
        await _tap(tester, find.byKey(const Key('campaign-model-save')));

        expect(find.byKey(const Key('connect-provider')), findsNothing);
        expect(sendEnabled(tester), isTrue);
        expect(
          (await service.load(_campaignId)).provider,
          openRouterProviderId,
        );
      },
    );

    /// A Mistral campaign with a choice in every field the simple-mode
    /// Model dialog leaves out (#535).
    const everyField = CampaignModelSettings(
      provider: 'mistral',
      temperature: 0.4,
      maxOutputTokens: 2048,
      tasks: {
        ModelTask.outline: ModelChoice(provider: 'groq', model: 'vision-1'),
        ModelTask.characters: ModelChoice(provider: openRouterProviderId),
      },
      backup: ModelChoice(provider: 'groq'),
      reasoning: true,
    );

    Future<void> everyFieldCampaign() => saveCampaignRows(
      database,
      _campaignId,
      campaign: {
        'prompt_settings': {'model_settings': everyField.toJson()},
      },
    );

    /// The Model dialog's fields beyond the story turns' provider and model.
    const advancedKeys = [
      Key('outline-slot'),
      Key('characters-slot'),
      Key('backup-slot'),
      Key('campaign-model-reasoning'),
      Key('campaign-model-make-defaults'),
    ];
    final temperature = find.widgetWithText(
      TextField,
      CampaignSettingsForm.temperatureLabel,
    );
    final tokens = find.widgetWithText(TextField, 'Maximum output tokens');

    testWidgets("simple mode: the banner's dialog offers only the story turns' "
        'provider and model (#535)', (tester) async {
      await everyFieldCampaign();
      await open(tester, advancedFeatures: false, withDefaults: true);

      await _tap(tester, find.byKey(const Key('connect-provider-choose')));

      expect(find.byKey(const Key('turns-slot')), findsOneWidget);
      for (final key in advancedKeys) {
        expect(find.byKey(key), findsNothing, reason: '$key');
      }
      expect(temperature, findsNothing);
      expect(tokens, findsNothing);
    });

    testWidgets(
      'simple mode: saving keeps every hidden value, clears the banner '
      'and plays the opening (#535)',
      (tester) async {
        await everyFieldCampaign();
        final turns = FakeTurnProvider();
        await open(tester, advancedFeatures: false, turns: turns);
        expect(find.byKey(const Key('connect-provider')), findsOneWidget);
        expect(turns.openings, isEmpty);

        await _tap(tester, find.byKey(const Key('connect-provider-choose')));
        await chooseProvider(tester, 'turns', 'OpenRouter');
        // Not settled: the opening shows its progress while it plays.
        await tester.tap(find.byKey(const Key('campaign-model-save')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        final saved = await service.load(_campaignId);
        expect(saved.provider, openRouterProviderId);
        expect(saved.temperature, everyField.temperature);
        expect(saved.maxOutputTokens, everyField.maxOutputTokens);
        expect(saved.tasks, everyField.tasks);
        expect(saved.backup, everyField.backup);
        expect(saved.reasoning, isTrue);

        expect(find.byKey(const Key('connect-provider')), findsNothing);
        expect(turns.openings, [true]);
      },
    );

    testWidgets("advanced mode: the banner's dialog offers every field", (
      tester,
    ) async {
      await everyFieldCampaign();
      await open(tester, withDefaults: true);

      await _tap(tester, find.byKey(const Key('connect-provider-choose')));

      expect(find.byKey(const Key('turns-slot')), findsOneWidget);
      for (final key in advancedKeys) {
        expect(find.byKey(key), findsOneWidget, reason: '$key');
      }
      expect(temperature, findsOneWidget);
      expect(tokens, findsOneWidget);
    });

    testWidgets('a provider with a key plays, showing tokens, not cost', (
      tester,
    ) async {
      await keys.writeProviderKey('mistral', 'mistral-key');
      await mistralCampaign();
      await open(tester);

      expect(find.byKey(const Key('connect-provider')), findsNothing);
      expect(sendEnabled(tester), isTrue);
      await openDiagnostics(tester);
      expect(
        find.textContaining('Session usage: no requests yet'),
        findsOneWidget,
      );
      expect(find.textContaining(r'$0.00'), findsNothing);
    });

    testWidgets('saving the provider\'s key lets play start', (tester) async {
      await mistralCampaign();
      await open(tester);

      await _tap(tester, find.byKey(const Key('connect-provider-page')));
      await _tap(tester, find.text('Done'));

      expect(find.byKey(const Key('connect-provider')), findsNothing);
      expect(sendEnabled(tester), isTrue);
    });

    testWidgets('simple mode: an OpenRouter campaign with no key shows the '
        'OpenRouter banner as before', (tester) async {
      await keys.deleteOpenRouterKey();
      await saveCampaignRows(database, _campaignId);
      await open(tester, advancedFeatures: false);

      expect(find.byKey(const Key('connect-openrouter')), findsOneWidget);
      expect(find.textContaining('no OpenRouter key is saved'), findsOneWidget);
      expect(find.byKey(const Key('connect-provider')), findsNothing);
      expect(sendEnabled(tester), isFalse);
    });

    testWidgets('simple mode: an OpenRouter campaign with a key plays', (
      tester,
    ) async {
      await saveCampaignRows(database, _campaignId);
      await open(tester, advancedFeatures: false);

      expect(find.byKey(const Key('connect-openrouter')), findsNothing);
      expect(find.byKey(const Key('connect-provider')), findsNothing);
      expect(sendEnabled(tester), isTrue);
    });
  });
}
