// Changing the model of an existing campaign (#334): the play screen's
// Model button changes one campaign's model, temperature and maximum output
// tokens from its next turn, and Turn events record the change.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show effectiveModelSettings;
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/default_models_service.dart';
import 'package:azerpg_client/services/crash/turn_events.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_model_catalog.dart';
import 'package:azerpg_client/services/settings/campaign_settings_form.dart';
import 'package:azerpg_client/services/settings/default_prompt_settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'openrouter_models_test.dart' show modelsReply;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/play_settings.dart';

/// A catalog whose OpenRouter answers `/models` with [modelsReply], as in
/// model_picker_test.dart.
OpenRouterModelCatalog _catalog() => OpenRouterModelCatalog(
  client: OpenRouterClient(
    keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
    baseUrl: 'https://example.test/api/v1',
    httpClient: MockClient((request) async => http.Response(modelsReply, 200)),
  ),
  cache: SecureStorageCacheStore(MemoryStorage()),
  now: () => DateTime.utc(2026, 12, 10, 9),
);

const campaignId = 'model-campaign';

void main() {
  group('CampaignModelSettingsService', () {
    late MemoryDatabase database;
    late List<DiagnosticRecord> records;
    late CampaignModelSettingsService service;

    setUp(() {
      database = MemoryDatabase();
      records = [];
      service = CampaignModelSettingsService(
        database,
        logger: DiagnosticLogger(sink: records.add),
      );
    });

    Future<Map<String, dynamic>> row() async =>
        (await database.get('campaigns', campaignId))!;

    test('loads nothing stored as the defaults', () async {
      await saveCampaignRows(database, campaignId);

      final settings = await service.load(campaignId);

      expect(settings.model, isNull);
      expect(settings.temperature, isNull);
      expect(settings.maxOutputTokens, isNull);
    });

    test(
      'loads the stored settings, and ones out of range as the default',
      () async {
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {
            'prompt_settings': {
              'model_settings': {
                'model': 'anthropic/claude-3.5-sonnet',
                'temperature': 5.0,
                'max_output_tokens': 4096,
              },
            },
          },
        );

        final settings = await service.load(campaignId);

        expect(settings.model, 'anthropic/claude-3.5-sonnet');
        expect(settings.temperature, isNull);
        expect(settings.maxOutputTokens, 4096);
      },
    );

    test('changes only the model settings', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'play_style': 'narrative',
          'content_limits': {'romance': false},
          'prompt_settings': {
            'story_tone': 'Grim',
            'world_rules': 'No magic',
            'model_settings': {'model': 'openai/gpt-4o-mini'},
          },
        },
      );

      final changed = await service.set(
        campaignId,
        const CampaignModelSettings(
          model: 'anthropic/claude-3.5-sonnet',
          temperature: 1.1,
          maxOutputTokens: 1024,
        ),
      );

      expect(changed, isTrue);
      final stored = await row();
      expect(stored['play_style'], 'narrative');
      expect(stored['content_limits'], {'romance': false});
      expect(stored['title'], 'Ash Coast');
      final prompt = stored['prompt_settings'] as Map<String, dynamic>;
      expect(prompt['story_tone'], 'Grim');
      expect(prompt['world_rules'], 'No magic');
      expect(prompt['model_settings'], {
        'model': 'anthropic/claude-3.5-sonnet',
        'temperature': 1.1,
        'max_output_tokens': 1024,
      });
      expect(
        (await service.load(campaignId)).model,
        'anthropic/claude-3.5-sonnet',
      );
    });

    test('stores full prompt settings when none were stored', () async {
      await saveCampaignRows(database, campaignId);

      await service.set(
        campaignId,
        const CampaignModelSettings(model: 'meta-llama/llama-3-70b'),
      );

      final prompt = (await row())['prompt_settings'] as Map<String, dynamic>;
      expect(prompt['story_tone'], '');
      expect(prompt['prompt_version'], 1);
      expect(
        (prompt['model_settings'] as Map)['model'],
        'meta-llama/llama-3-70b',
      );
    });

    test('writes and logs nothing when nothing changes', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'prompt_settings': {
            'model_settings': {'model': 'openai/gpt-4o', 'temperature': 0.5},
          },
        },
      );
      final before = jsonEncode(await row());

      final changed = await service.set(
        campaignId,
        const CampaignModelSettings(model: 'openai/gpt-4o', temperature: 0.5),
      );

      expect(changed, isFalse);
      expect(records, isEmpty);
      expect(jsonEncode(await row()), before);
    });

    test(
      'stores the reasoning switch only when on, and logs it (#481)',
      () async {
        await saveCampaignRows(database, campaignId);

        expect((await service.load(campaignId)).reasoning, isFalse);
        expect(
          await service.set(
            campaignId,
            const CampaignModelSettings(reasoning: true),
          ),
          isTrue,
        );
        expect((await service.load(campaignId)).reasoning, isTrue);
        final stored = (await row())['prompt_settings']['model_settings'];
        expect(stored['reasoning'], isTrue);
        expect(records.single.fields['reasoning'], isTrue);

        await service.set(campaignId, const CampaignModelSettings());
        expect(
          ((await row())['prompt_settings']['model_settings'] as Map)
              .containsKey('reasoning'),
          isFalse,
        );
      },
    );

    test(
      'logs the change with the defaults resolved and no campaign ID',
      () async {
        await saveCampaignRows(database, campaignId);

        await service.set(
          campaignId,
          const CampaignModelSettings(model: 'anthropic/claude-3.5-sonnet'),
        );

        final record = records.single;
        expect(record.fields['event'], campaignModelChangedEvent);
        expect(record.fields['model'], 'anthropic/claude-3.5-sonnet');
        expect(
          record.fields['previous_model'],
          'deepseek/deepseek-v4.1-flash-1214',
        );
        expect(record.fields['temperature'], 0.7);
        expect(record.fields['max_output_tokens'], 2048);
        expect(record.toJson(), isNot(contains(campaignId)));
      },
    );

    test('says when the campaign is not on this device', () async {
      expect(
        () => service.set(
          campaignId,
          const CampaignModelSettings(model: 'openai/gpt-4o'),
        ),
        throwsA(
          isA<CampaignModelSettingsException>().having(
            (e) => e.message,
            'message',
            'This campaign is not on this device.',
          ),
        ),
      );
    });

    test('the next turn reads the new model', () async {
      await saveCampaignRows(database, campaignId);
      final before = await loadEngineCampaign(database, campaignId);
      expect(
        effectiveModelSettings(before!).model,
        'deepseek/deepseek-v4.1-flash-1214',
      );

      await service.set(
        campaignId,
        const CampaignModelSettings(model: 'anthropic/claude-3.5-sonnet'),
      );

      final after = await loadEngineCampaign(database, campaignId);
      expect(
        effectiveModelSettings(after!).model,
        'anthropic/claude-3.5-sonnet',
      );
    });
  });

  group('fallback for refusals (#699)', () {
    test('is stored under nsfw_fallback, only when set', () {
      const none = CampaignModelSettings();
      expect(none.toJson(), isNot(contains('nsfw_fallback')));
      const set = CampaignModelSettings(
        nsfwFallback: ModelChoice(provider: 'spicy', model: 'spicy-1'),
      );
      expect(set.toJson()['nsfw_fallback'], {
        'provider': 'spicy',
        'model': 'spicy-1',
      });
      expect(
        CampaignModelSettings.fromJson(set.toJson()).nsfwFallback,
        const ModelChoice(provider: 'spicy', model: 'spicy-1'),
      );
      expect(
        CampaignModelSettings.fromJson({'nsfw_fallback': 'junk'}).nsfwFallback,
        isNull,
      );
    });

    test('copyWith keeps it, replaces it, or clears it', () {
      const set = CampaignModelSettings(
        nsfwFallback: ModelChoice(provider: 'spicy'),
      );
      expect(
        set.copyWith(reasoning: true).nsfwFallback,
        const ModelChoice(provider: 'spicy'),
      );
      expect(
        set
            .copyWith(nsfwFallback: const ModelChoice(provider: 'other'))
            .nsfwFallback,
        const ModelChoice(provider: 'other'),
      );
      expect(set.copyWith(nsfwFallback: null).nsfwFallback, isNull);
    });

    test('withModelsOf keeps this one\'s fallback', () {
      final merged = const CampaignModelSettings(
        nsfwFallback: ModelChoice(provider: 'spicy'),
      ).withModelsOf(const CampaignModelSettings(model: 'x'));
      expect(merged.nsfwFallback, const ModelChoice(provider: 'spicy'));
    });
  });

  group('model choices (#510)', () {
    const settings = CampaignModelSettings(
      model: 'grok-4.3',
      provider: 'xai',
      tasks: {ModelTask.outline: ModelChoice(provider: 'groq')},
      temperature: 1.2,
      maxOutputTokens: 1024,
      backup: ModelChoice(provider: 'groq'),
      reasoning: true,
    );

    test('withModelsOf takes the choices and keeps the rest', () {
      final merged = const CampaignModelSettings(
        temperature: 0.4,
        maxOutputTokens: 512,
        backup: ModelChoice(provider: 'mistral'),
      ).withModelsOf(settings);

      expect(merged.provider, 'xai');
      expect(merged.model, 'grok-4.3');
      expect(merged.tasks, settings.tasks);
      expect(merged.temperature, 0.4);
      expect(merged.maxOutputTokens, 512);
      expect(merged.backup, const ModelChoice(provider: 'mistral'));
      expect(merged.reasoning, isFalse);
    });

    test('the fingerprint is the model choices alone', () {
      final other = const CampaignModelSettings(
        temperature: 0.1,
        backup: ModelChoice(provider: 'mistral'),
      ).withModelsOf(settings);
      expect(other.modelsFingerprint, settings.modelsFingerprint);

      final changedTask = settings.withModelsOf(
        CampaignModelSettings(
          model: settings.model,
          provider: settings.provider,
          tasks: const {ModelTask.characters: ModelChoice(provider: 'groq')},
        ),
      );
      expect(changedTask.modelsFingerprint, isNot(settings.modelsFingerprint));
    });
  });

  group('default models (#510)', () {
    late MemoryDatabase database;
    late List<DiagnosticRecord> records;
    late InMemorySecureKeyStore keys;
    late DefaultPromptSettingsStore defaults;
    late CampaignModelSettingsService campaigns;
    late DefaultModelsService service;

    setUp(() async {
      database = MemoryDatabase();
      records = [];
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey('sk-or-v1-defaults');
      await keys.writeProviderKey('xai', 'xai-test');
      defaults = DefaultPromptSettingsStore(LocalSettingsRepository(database));
      campaigns = CampaignModelSettingsService(
        database,
        logger: DiagnosticLogger(sink: records.add),
      );
      service = DefaultModelsService(
        defaults: defaults,
        campaigns: campaigns,
        router: testRouter(keys),
        database: database,
      );
    });

    Future<void> saveCampaign(CampaignModelSettings models) => saveCampaignRows(
      database,
      campaignId,
      campaign: {
        'prompt_settings': {'model_settings': models.toJson()},
      },
    );

    Future<void> saveDefaults(
      CampaignModelSettings models, {
      String tone = '',
    }) => defaults.save(
      CampaignPromptSettings(storyTone: tone, modelSettings: models),
    );

    test('no notice when no defaults are saved', () async {
      await saveCampaign(const CampaignModelSettings(provider: 'xai'));

      expect(await service.check(campaignId, advanced: true), isNull);
    });

    test(
      "a default model equals the provider's default named outright",
      () async {
        await saveCampaign(const CampaignModelSettings(provider: 'xai'));
        await saveDefaults(
          const CampaignModelSettings(provider: 'xai', model: 'grok-4.3'),
        );

        expect(await service.check(campaignId, advanced: true), isNull);
      },
    );

    test('an OpenRouter campaign differs from defaults on xAI', () async {
      await saveCampaign(const CampaignModelSettings());
      await saveDefaults(const CampaignModelSettings(provider: 'xai'));

      final check = await service.check(campaignId, advanced: false);

      final difference = check!.differences.single;
      expect(difference.task, ModelTask.turns);
      expect(
        difference.campaign,
        'deepseek/deepseek-v4.1-flash-1214 on OpenRouter',
      );
      expect(difference.defaults, 'Grok 4.3 on xAI (Grok)');
    });

    test(
      'the outline and character cards are compared only in advanced',
      () async {
        await saveCampaign(const CampaignModelSettings(provider: 'xai'));
        await saveDefaults(
          const CampaignModelSettings(
            provider: 'xai',
            tasks: {
              ModelTask.outline: ModelChoice(provider: 'groq'),
              ModelTask.characters: ModelChoice(provider: 'xai'),
            },
          ),
        );

        expect(await service.check(campaignId, advanced: false), isNull);
        final check = await service.check(campaignId, advanced: true);
        // Character cards: xAI's default model either way.
        final difference = check!.differences.single;
        expect(difference.task, ModelTask.outline);
        expect(difference.campaign, 'Grok 4.3 on xAI (Grok)');
        expect(difference.defaults, 'Llama 3.3 70B on Groq');
      },
    );

    test("no notice when the defaults' provider has no key", () async {
      await saveCampaign(const CampaignModelSettings());
      await saveDefaults(const CampaignModelSettings(provider: 'anthropic'));

      expect(await service.check(campaignId, advanced: true), isNull);
    });

    test("don't ask lasts until the default models change", () async {
      await saveCampaign(const CampaignModelSettings());
      await saveDefaults(const CampaignModelSettings(provider: 'xai'));
      final check = await service.check(campaignId, advanced: true);

      await service.dontAsk(campaignId, check!);
      expect(await service.check(campaignId, advanced: true), isNull);

      // Only the temperature: still dismissed.
      await saveDefaults(
        const CampaignModelSettings(provider: 'xai', temperature: 1.5),
      );
      expect(await service.check(campaignId, advanced: true), isNull);

      await saveDefaults(
        const CampaignModelSettings(provider: 'xai', model: 'grok-4.7'),
      );
      expect(await service.check(campaignId, advanced: true), isNotNull);
    });

    test('use my defaults writes the choices and keeps the rest', () async {
      await saveCampaign(
        const CampaignModelSettings(
          temperature: 0.3,
          backup: ModelChoice(provider: 'groq'),
          reasoning: true,
        ),
      );
      await saveDefaults(
        const CampaignModelSettings(
          provider: 'xai',
          model: 'grok-4.7',
          tasks: {ModelTask.outline: ModelChoice(provider: 'groq')},
          temperature: 1.9,
        ),
      );

      expect(await service.useDefaults(campaignId), isTrue);

      final stored = await campaigns.load(campaignId);
      expect(stored.provider, 'xai');
      expect(stored.model, 'grok-4.7');
      expect(stored.tasks, {
        ModelTask.outline: const ModelChoice(provider: 'groq'),
      });
      expect(stored.temperature, 0.3);
      expect(stored.backup, const ModelChoice(provider: 'groq'));
      expect(stored.reasoning, isTrue);
      expect(records.single.fields['event'], campaignModelChangedEvent);
      expect(await service.check(campaignId, advanced: true), isNull);
    });

    test(
      "make these my defaults keeps the defaults' tone and backup",
      () async {
        await saveDefaults(
          const CampaignModelSettings(
            backup: ModelChoice(provider: 'groq'),
            temperature: 0.2,
          ),
          tone: 'Grim',
        );

        await service.makeDefaults(
          const CampaignModelSettings(
            provider: 'xai',
            model: 'grok-4.7',
            temperature: 1.9,
          ),
        );

        final saved = (await defaults.load())!;
        expect(saved.storyTone, 'Grim');
        expect(saved.modelSettings.provider, 'xai');
        expect(saved.modelSettings.model, 'grok-4.7');
        expect(saved.modelSettings.backup, const ModelChoice(provider: 'groq'));
        expect(saved.modelSettings.temperature, 0.2);
      },
    );
  });

  group('default models notice (#510)', () {
    late MemoryDatabase database;
    late List<DiagnosticRecord> records;
    late InMemorySecureKeyStore keys;
    late DefaultPromptSettingsStore defaults;
    late CampaignModelSettingsService campaigns;
    late DefaultModelsService service;

    const notice = Key('model-defaults-notice');

    setUp(() async {
      database = MemoryDatabase();
      records = [];
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey('sk-or-v1-notice');
      await keys.writeProviderKey('xai', 'xai-test');
      defaults = DefaultPromptSettingsStore(LocalSettingsRepository(database));
      campaigns = CampaignModelSettingsService(
        database,
        logger: DiagnosticLogger(sink: records.add),
      );
    });

    Future<void> seed(
      WidgetTester tester, {
      CampaignModelSettings campaign = const CampaignModelSettings(),
      CampaignModelSettings? defaultModels,
      String tone = '',
    }) => tester.runAsync(() async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'prompt_settings': {'model_settings': campaign.toJson()},
        },
      );
      if (defaultModels != null) {
        await defaults.save(
          CampaignPromptSettings(storyTone: tone, modelSettings: defaultModels),
        );
      }
    });

    Future<void> open(
      WidgetTester tester, {
      bool advanced = true,
      bool withService = true,
    }) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      service = DefaultModelsService(
        defaults: defaults,
        campaigns: campaigns,
        router: testRouter(keys),
        database: database,
      );
      // A new screen each time, as when the campaign is opened again.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider().client,
            modelSettings: campaigns,
            defaultModels: withService ? service : null,
            advancedFeatures: advanced,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('names both models when the defaults differ', (tester) async {
      await seed(
        tester,
        defaultModels: const CampaignModelSettings(provider: 'xai'),
      );
      await open(tester);

      expect(find.byKey(notice), findsOneWidget);
      // The outline and character cards follow the story turns on both
      // sides, so the story turns' line says it all.
      expect(
        tester.widget<Text>(find.byKey(const Key('model-defaults-text'))).data,
        'This campaign uses deepseek/deepseek-v4.1-flash-1214 on OpenRouter. '
        'Your default is Grok 4.3 on xAI (Grok).',
      );
    });

    testWidgets('advanced adds a line for a task with its own choice', (
      tester,
    ) async {
      await seed(
        tester,
        campaign: const CampaignModelSettings(
          tasks: {ModelTask.characters: ModelChoice(provider: 'groq')},
        ),
        defaultModels: const CampaignModelSettings(provider: 'xai'),
      );
      await open(tester);

      expect(
        tester.widget<Text>(find.byKey(const Key('model-defaults-text'))).data,
        'This campaign uses deepseek/deepseek-v4.1-flash-1214 on OpenRouter. '
        'Your default is Grok 4.3 on xAI (Grok).\n'
        'Character cards: Llama 3.3 70B on Groq; your default is '
        'Grok 4.3 on xAI (Grok).',
      );
    });

    testWidgets('simple mode names the story turns only', (tester) async {
      await seed(
        tester,
        defaultModels: const CampaignModelSettings(provider: 'xai'),
      );
      await open(tester, advanced: false);

      expect(
        find.text(
          'This campaign uses deepseek/deepseek-v4.1-flash-1214 '
          'on OpenRouter. Your default is Grok 4.3 on xAI (Grok).',
        ),
        findsOneWidget,
      );
    });

    testWidgets('no notice when the models are the same', (tester) async {
      await seed(
        tester,
        campaign: const CampaignModelSettings(provider: 'xai'),
        defaultModels: const CampaignModelSettings(
          provider: 'xai',
          model: 'grok-4.3',
        ),
      );
      await open(tester);

      expect(find.byKey(notice), findsNothing);
    });

    testWidgets(
      'no notice when no defaults are saved, or without the service',
      (tester) async {
        await seed(tester);
        await open(tester);
        expect(find.byKey(notice), findsNothing);

        await seed(
          tester,
          defaultModels: const CampaignModelSettings(provider: 'xai'),
        );
        await open(tester, withService: false);
        expect(find.byKey(notice), findsNothing);
      },
    );

    testWidgets('use my defaults stores them from the next turn', (
      tester,
    ) async {
      await seed(
        tester,
        campaign: const CampaignModelSettings(temperature: 0.3),
        defaultModels: const CampaignModelSettings(
          provider: 'xai',
          temperature: 1.9,
        ),
      );
      await open(tester);

      await tap(tester, 'model-defaults-use');

      final stored = (await tester.runAsync(() => campaigns.load(campaignId)))!;
      expect(stored.provider, 'xai');
      expect(stored.temperature, 0.3);
      expect(
        find.text(
          'This campaign now uses your default models from its '
          'next turn.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(notice), findsNothing);
      expect(records.single.fields['event'], campaignModelChangedEvent);
    });

    testWidgets('keep hides it until the campaign is opened again', (
      tester,
    ) async {
      await seed(
        tester,
        defaultModels: const CampaignModelSettings(provider: 'xai'),
      );
      await open(tester);

      await tap(tester, 'model-defaults-keep');
      expect(find.byKey(notice), findsNothing);

      await open(tester);
      expect(find.byKey(notice), findsOneWidget);
    });

    testWidgets('Change model opens the Model section of the sheet (#953)', (
      tester,
    ) async {
      await seed(
        tester,
        defaultModels: const CampaignModelSettings(provider: 'xai'),
      );
      await open(tester);

      await tap(tester, 'model-defaults-change');

      expect(find.byKey(const Key('campaign-settings-sheet')), findsOneWidget);
      expect(find.byKey(const Key('campaign-model-save')), findsOneWidget);
      // Only the Model section is open.
      expect(find.byKey(const Key('play-style-save')), findsNothing);
    });

    testWidgets("don't ask lasts until the default models change", (
      tester,
    ) async {
      await seed(
        tester,
        defaultModels: const CampaignModelSettings(provider: 'xai'),
      );
      await open(tester);

      await tap(tester, 'model-defaults-dont-ask');
      expect(find.byKey(notice), findsNothing);
      await open(tester);
      expect(find.byKey(notice), findsNothing);

      await tester.runAsync(
        () => defaults.saveModels(
          const CampaignModelSettings(provider: 'xai', model: 'grok-4.7'),
        ),
      );
      await open(tester);
      expect(find.byKey(notice), findsOneWidget);
    });

    testWidgets('simple mode ignores an outline-only difference', (
      tester,
    ) async {
      await seed(
        tester,
        campaign: const CampaignModelSettings(provider: 'xai'),
        defaultModels: const CampaignModelSettings(
          provider: 'xai',
          tasks: {ModelTask.outline: ModelChoice(provider: 'groq')},
        ),
      );

      await open(tester, advanced: false);
      expect(find.byKey(notice), findsNothing);

      await open(tester);
      expect(
        find.text(
          'Outline: Grok 4.3 on xAI (Grok); your default is '
          'Llama 3.3 70B on Groq.',
        ),
        findsOneWidget,
      );
    });

    testWidgets("make these my defaults saves the dialog's models", (
      tester,
    ) async {
      await seed(
        tester,
        defaultModels: const CampaignModelSettings(
          provider: 'xai',
          backup: ModelChoice(provider: 'groq'),
        ),
        tone: 'Grim',
      );
      await open(tester);
      expect(find.byKey(notice), findsOneWidget);

      await openPlaySetting(tester, 'campaign-model');
      await tester.enterText(
        find.widgetWithText(TextField, 'OpenRouter model'),
        'mistral/large',
      );
      await tap(tester, 'campaign-model-make-defaults');

      expect(
        find.text(
          'These models are now your defaults. New campaigns start '
          'with them.',
        ),
        findsOneWidget,
      );
      final saved = (await tester.runAsync(defaults.load))!;
      expect(saved.storyTone, 'Grim');
      expect(saved.modelSettings.provider, openRouterProviderId);
      expect(saved.modelSettings.model, 'mistral/large');
      expect(saved.modelSettings.backup, const ModelChoice(provider: 'groq'));
      // The dialog stays open.
      expect(find.byKey(const Key('campaign-model-save')), findsOneWidget);
    });
  });

  group('screen', () {
    late MemoryDatabase database;
    late List<DiagnosticRecord> records;
    late CampaignModelSettingsService service;

    setUp(() {
      database = MemoryDatabase();
      records = [];
      service = CampaignModelSettingsService(
        database,
        logger: DiagnosticLogger(sink: records.add),
      );
    });

    Future<void> open(
      WidgetTester tester, {
      OpenRouterModelCatalog? models,
      bool withService = true,
    }) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => saveCampaignRows(database, campaignId));
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider().client,
            modelSettings: withService ? service : null,
            models: models,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<CampaignModelSettings> stored(WidgetTester tester) async =>
        (await tester.runAsync(() => service.load(campaignId)))!;

    Future<void> openDialog(WidgetTester tester) async {
      await openPlaySetting(tester, 'campaign-model');
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tapPlaySettingSave(tester, 'campaign-model-save');
    }

    testWidgets('the play screen changes the model', (tester) async {
      await open(tester, models: _catalog());

      await openDialog(tester);
      expect(
        find.textContaining('Applies from the next turn.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Choose model'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('model-anthropic/claude-opus')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('model-expensive')), findsOneWidget);
      await save(tester);

      expect((await stored(tester)).model, 'anthropic/claude-opus');
      expect(
        find.text('Model saved. Applies from the next turn.'),
        findsOneWidget,
      );
      expect(records.single.fields['event'], campaignModelChangedEvent);
    });

    testWidgets('the dialog turns the reasoning switch on (#481)', (
      tester,
    ) async {
      await open(tester);

      await openDialog(tester);
      final toggle = find.byKey(const Key('campaign-model-reasoning'));
      await tester.ensureVisible(toggle);
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      // Anthropic and xAI are asked too, not only OpenRouter (#541).
      final subtitle = find.descendant(
        of: toggle,
        matching: find.textContaining('only some providers are asked'),
      );
      expect(subtitle, findsOneWidget);
      expect(
        find.descendant(
          of: toggle,
          matching: find.textContaining('OpenRouter'),
        ),
        findsNothing,
      );
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await save(tester);

      expect((await stored(tester)).reasoning, isTrue);
    });

    testWidgets('types the model when there is no list', (tester) async {
      await open(tester);

      await openDialog(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'OpenRouter model'),
        'mistral/large',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Maximum output tokens'),
        '1024',
      );
      await save(tester);

      final settings = await stored(tester);
      expect(settings.model, 'mistral/large');
      expect(settings.maxOutputTokens, 1024);
      expect(settings.temperature, isNull);
    });

    testWidgets('keeps the dialog open on an invalid temperature', (
      tester,
    ) async {
      await open(tester);

      await openDialog(tester);
      await tester.enterText(
        find.widgetWithText(TextField, CampaignSettingsForm.temperatureLabel),
        '3',
      );
      await save(tester);

      expect(
        find.text('Temperature must be a number from 0 to 2'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('campaign-model-save')), findsOneWidget);
      expect((await stored(tester)).temperature, isNull);
      expect(records, isEmpty);
    });

    testWidgets('cancel and an unchanged save store and log nothing', (
      tester,
    ) async {
      await open(tester);

      await openDialog(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'OpenRouter model'),
        'mistral/large',
      );
      // Closing the sheet without saving is the cancel.
      await closePlaySettings(tester);
      expect((await stored(tester)).model, isNull);

      await openDialog(tester);
      await save(tester);

      expect(records, isEmpty);
      expect(
        find.text('Model saved. Applies from the next turn.'),
        findsNothing,
      );
    });

    testWidgets('no model button without the service', (tester) async {
      await open(tester, withService: false);

      expect(find.byKey(const Key('campaign-model')), findsNothing);
    });
  });
}
