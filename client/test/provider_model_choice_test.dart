// Choosing a provider and model per campaign and task (#446, epic #449):
// what is stored, how a choice becomes a client bound to one provider's
// key, and that campaigns and settings saved before keep using OpenRouter.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/custom_providers.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/sse.dart';
import 'support/turn_stream.dart';

const _openRouterKey = 'sk-or-v1-choice0123456789abcdef';
const _groqKey = 'gsk_choice0123456789abcdef';
const _campaignId = 'c';

/// An outline reply with one act, one scene and two beats.
final _outlineReply = jsonEncode({
  'acts': [
    {
      'title': 'The Storm Road',
      'purpose': 'Get to the harbour.',
      'scenes': [
        {
          'title': 'The Harbour Gate',
          'objective': 'Get past the gate.',
          'director_notes': 'The gate closes at dusk.',
          'beats': [
            for (var b = 1; b <= 2; b++)
              {
                'title': 'Offer $b',
                'objective': 'Decide whether to trust Edrin.',
                'player_summary': 'Edrin offers a way through.',
                'director_notes': 'Edrin is paid by the smugglers.',
              },
          ],
        },
      ],
    },
  ],
});

const _outlineParameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour before the storm.',
  'act_count': 1,
  'scenes_per_act': 1,
  'beats_per_scene': 2,
};

/// One request a fake provider received.
class _Sent {
  _Sent(this.url, this.authorization, this.body);

  final Uri url;
  final String? authorization;
  final Map<String, dynamic> body;

  String get host => url.host;
}

http.StreamedResponse _sse(String text) => sseResponse([
  for (var start = 0; start < text.length; start += 40)
    openRouterDelta(
      text.substring(
        start,
        start + 40 < text.length ? start + 40 : text.length,
      ),
    ),
  openRouterDone,
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('stored choices', () {
    test('settings saved before #446 read as OpenRouter and are written back '
        'as they were', () {
      final stored = {
        'model': 'anthropic/claude-3.5-sonnet',
        'temperature': 0.5,
        'max_output_tokens': null,
      };

      final settings = CampaignModelSettings.fromJson(stored);

      expect(settings.provider, openRouterProviderId);
      expect(settings.tasks, isEmpty);
      expect(
        settings.turns,
        const ModelChoice(model: 'anthropic/claude-3.5-sonnet'),
      );
      for (final task in ModelTask.values) {
        expect(settings.choiceFor(task), settings.turns, reason: task.name);
      }
      expect(settings.toJson(), stored);
    });

    test('a provider and the tasks\' own choices round-trip', () {
      const settings = CampaignModelSettings(
        provider: 'groq',
        model: 'llama-3.3-70b',
        tasks: {
          ModelTask.outline: ModelChoice(model: 'anthropic/claude-3.5-haiku'),
          ModelTask.characters: ModelChoice(provider: 'mistral'),
        },
      );

      final json = jsonDecode(jsonEncode(settings.toJson()));
      expect(json, {
        'model': 'llama-3.3-70b',
        'temperature': null,
        'max_output_tokens': null,
        'provider': 'groq',
        'tasks': {
          'outline': {
            'provider': 'openrouter',
            'model': 'anthropic/claude-3.5-haiku',
          },
          'characters': {'provider': 'mistral', 'model': null},
        },
      });
      final read = CampaignModelSettings.fromJson(json as Map<String, dynamic>);
      expect(read.provider, 'groq');
      expect(read.tasks, settings.tasks);
      expect(
        read.choiceFor(ModelTask.turns),
        const ModelChoice(provider: 'groq', model: 'llama-3.3-70b'),
      );
    });

    test(
      'a damaged provider reads as OpenRouter and a damaged task as none',
      () {
        final read = CampaignModelSettings.fromJson({
          'model': 'openai/gpt-4o',
          'provider': '../other-key',
          'tasks': {
            'outline': 'groq',
            'characters': {'provider': 'Not An ID', 'model': '  '},
            'turns': {'provider': 'groq'},
            'something': {'provider': 'groq'},
          },
        });

        expect(read.provider, openRouterProviderId);
        expect(read.tasks, {ModelTask.characters: const ModelChoice()});
      },
    );

    test('the engine never reads the provider or the tasks', () {
      final engine = enginePromptSettings({
        'model_settings': const CampaignModelSettings(
          provider: 'groq',
          model: 'llama-3.3-70b',
          tasks: {ModelTask.outline: ModelChoice()},
        ).toJson(),
      });

      expect(engine['model_settings'], {
        'model': 'llama-3.3-70b',
        'temperature': null,
        'max_output_tokens': null,
      });
    });

    test('the model settings service keeps the provider and tasks', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, _campaignId);
      final service = CampaignModelSettingsService(database);
      const chosen = CampaignModelSettings(
        provider: 'groq',
        model: 'llama-3.3-70b',
        tasks: {ModelTask.outline: ModelChoice()},
      );

      expect(await service.set(_campaignId, chosen), isTrue);
      final loaded = await service.load(_campaignId);
      expect(loaded.provider, 'groq');
      expect(loaded.tasks, chosen.tasks);
      // Only the provider changing is a change too.
      expect(
        await service.set(
          _campaignId,
          const CampaignModelSettings(
            model: 'llama-3.3-70b',
            tasks: {ModelTask.outline: ModelChoice()},
          ),
        ),
        isTrue,
      );
      expect((await service.load(_campaignId)).provider, openRouterProviderId);
    });
  });

  group('ModelRouter', () {
    late InMemorySecureKeyStore keys;

    setUp(() async {
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey(_openRouterKey);
      await keys.writeProviderKey('groq', _groqKey);
    });

    test(
      'story turns use the campaign\'s choice, read by the engine',
      () async {
        final router = testRouter(keys);

        final openRouter = await router.resolve(
          const CampaignModelSettings(),
          ModelTask.turns,
        );
        expect(openRouter.client.provider.id, openRouterProviderId);
        expect(openRouter.model, isNull);
        expect(openRouter.defaultModel, defaultModel);

        final groq = await router.resolve(
          const CampaignModelSettings(provider: 'groq'),
          ModelTask.turns,
        );
        expect(groq.client.provider.id, 'groq');
        expect(groq.client.baseUrl, 'https://api.groq.com/openai/v1');
        expect(groq.model, isNull);
        expect(
          groq.defaultModel,
          'llama-3.3-70b',
          reason: "the catalog's first free model",
        );
      },
    );

    test('rules checks use their own choice, or the campaign\'s', () async {
      final router = testRouter(keys);
      const campaign = CampaignModelSettings(provider: 'groq', model: 'v-1');
      final same = await router.resolve(campaign, ModelTask.checks);
      expect(same.client.provider.id, 'groq');
      expect(same.model, isNull, reason: 'the turn asks only one with a model');

      final own = campaign.copyWith(
        tasks: {ModelTask.checks: const ModelChoice(model: 'openai/gpt-4o')},
      );
      final task = await router.resolve(own, ModelTask.checks);
      expect(task.client.provider.id, openRouterProviderId);
      expect(task.model, 'openai/gpt-4o');
      final read = CampaignModelSettings.fromJson(own.toJson());
      expect(read.tasks, own.tasks);
      expect(
        (await router.resolve(own, ModelTask.turns)).client.provider.id,
        'groq',
      );
    });

    test('the outline uses its own choice, or the campaign\'s', () async {
      final router = testRouter(keys);
      const campaign = CampaignModelSettings(
        provider: 'groq',
        model: 'vision-1',
      );

      final same = await router.resolve(campaign, ModelTask.outline);
      expect(same.client.provider.id, 'groq');
      expect(same.model, isNull);

      final own = await router.resolve(
        campaign.copyWith(
          tasks: {ModelTask.outline: const ModelChoice(model: 'openai/gpt-4o')},
        ),
        ModelTask.outline,
      );
      expect(own.client.provider.id, openRouterProviderId);
      expect(own.model, 'openai/gpt-4o');

      final ownDefault = await router.resolve(
        campaign.copyWith(tasks: {ModelTask.outline: const ModelChoice()}),
        ModelTask.outline,
      );
      expect(
        ownDefault.model,
        defaultModel,
        reason: "OpenRouter's default, not the campaign's Groq model",
      );
    });

    test('character cards use the campaign\'s provider with its default '
        'model, as before #446, unless they have their own choice', () async {
      final router = testRouter(keys);

      final before = await router.resolve(
        const CampaignModelSettings(model: 'anthropic/claude-opus'),
        ModelTask.characters,
      );
      expect(before.client.provider.id, openRouterProviderId);
      expect(before.modelOrDefault, defaultModel);

      final groq = await router.resolve(
        const CampaignModelSettings(provider: 'groq', model: 'vision-1'),
        ModelTask.characters,
      );
      expect(groq.modelOrDefault, 'llama-3.3-70b');

      final own = await router.resolve(
        const CampaignModelSettings(
          tasks: {
            ModelTask.characters: ModelChoice(
              provider: 'groq',
              model: 'vision-1',
            ),
          },
        ),
        ModelTask.characters,
      );
      expect(own.client.provider.id, 'groq');
      expect(own.modelOrDefault, 'vision-1');
    });

    test('reads the campaign\'s or the default settings\' choice', () async {
      final router = testRouter(
        keys,
        campaigns: {
          'groq-campaign': const CampaignModelSettings(provider: 'groq'),
        },
        defaults: const CampaignModelSettings(
          tasks: {ModelTask.characters: ModelChoice(provider: 'groq')},
        ),
      );

      expect(
        (await router.forCampaign(
          'groq-campaign',
          ModelTask.turns,
        )).client.provider.id,
        'groq',
      );
      expect(
        (await router.forCampaign(
          'missing',
          ModelTask.turns,
        )).client.provider.id,
        openRouterProviderId,
      );
      expect(
        (await router.forDefaults(ModelTask.characters)).client.provider.id,
        'groq',
      );
    });

    test(
      'an unknown provider or missing setup fails before anything is sent',
      () async {
        var sent = 0;
        final router = testRouter(
          keys,
          httpClient: MockClient((_) async {
            sent++;
            return http.Response('{}', 200);
          }),
        );
        await keys.writeProviderKey('cloudflare-workers-ai', 'cf-key');

        await expectLater(
          router.resolve(
            const CampaignModelSettings(provider: 'retired-one'),
            ModelTask.turns,
          ),
          throwsA(
            isA<InferenceException>().having(
              (e) => e.code,
              'code',
              InferenceException.unknownProvider,
            ),
          ),
        );
        await expectLater(
          router.resolve(
            const CampaignModelSettings(provider: 'cloudflare-workers-ai'),
            ModelTask.turns,
          ),
          throwsA(
            isA<InferenceException>()
                .having((e) => e.code, 'code', InferenceException.setupMissing)
                .having(
                  (e) => e.message,
                  'message',
                  contains('Cloudflare Workers AI'),
                ),
          ),
        );
        expect(sent, 0);
      },
    );

    test('lists only providers with a key, OpenRouter first', () async {
      final router = testRouter(keys);
      await keys.writeProviderKey('mistral', 'mistral-key');

      final options = await router.providerOptions();

      expect(
        [for (final o in options) o.id],
        [openRouterProviderId, 'groq', 'mistral'],
      );
      expect(await router.hasKey('groq'), isTrue);
      expect(await router.hasKey('cloudflare-workers-ai'), isFalse);
      expect(await router.providerName('groq'), 'Groq');
      expect(await router.providerName('retired-one'), 'retired-one');
    });

    test('a provider\'s models: the catalog\'s, then its live list', () async {
      final requests = <http.Request>[];
      final router = testRouter(
        keys,
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'data': [
                {'id': 'llama-3.3-70b'},
                {'id': 'big-paid', 'name': 'Big Paid', 'context_length': 64000},
              ],
            }),
            200,
          );
        }),
      );

      final list = await router.modelsFor('groq');

      expect(
        [for (final m in list.models) m.id],
        ['llama-3.3-70b', 'vision-1', 'big-paid'],
      );
      expect(list.find('vision-1')!.vision, isTrue);
      expect(list.find('llama-3.3-70b')!.contextLength, 131072);
      expect(list.find('llama-3.3-70b')!.free, isTrue);
      expect(list.find('big-paid')!.free, isFalse);
      expect(list.find('big-paid')!.contextLength, 64000);
      expect(list.liveError, isNull);
      final request = requests.single;
      expect(request.url.toString(), 'https://api.groq.com/openai/v1/models');
      expect(request.headers['Authorization'], 'Bearer $_groqKey');
    });

    test('a live list that fails still offers the catalog\'s models', () async {
      final router = testRouter(
        keys,
        httpClient: MockClient((_) async => http.Response('', 503)),
      );

      final list = await router.modelsFor('groq');

      expect(list.models, hasLength(2));
      expect(list.liveError, contains('Groq'));
      // No key: the catalog's models, and nothing is asked.
      final mistral = await router.modelsFor('mistral');
      expect(mistral.models.single.id, 'mistral-small');
      expect(mistral.liveError, isNull);
    });
  });

  group('built-in paid providers (#508)', () {
    late InMemorySecureKeyStore keys;

    setUp(() async {
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey(_openRouterKey);
    });

    test('a paid ID resolves to its own client and default model', () async {
      final router = testRouter(keys);

      final openAi = await router.resolve(
        const CampaignModelSettings(provider: 'openai'),
        ModelTask.turns,
      );
      expect(openAi.client.provider, same(InferenceProvider.openAi));
      expect(openAi.defaultModel, 'gpt-5.4-mini');
      final anthropic = await router.resolve(
        const CampaignModelSettings(provider: 'anthropic'),
        ModelTask.characters,
      );
      expect(anthropic.client.provider.id, 'anthropic');
      expect(anthropic.modelOrDefault, 'claude-haiku-5-5');
      expect(await router.providerName('xai'), 'xAI (Grok)');
      expect(await router.limitsFor('xai'), same(ProviderLimits.none));
    });

    test('ready once its key is saved', () async {
      final router = testRouter(keys);
      expect(await router.readiness('openai'), ProviderReadiness.noKey);
      await keys.writeProviderKey('openai', 'sk-proj-test');
      expect(await router.readiness('openai'), ProviderReadiness.ready);
    });

    test('offered only with a key, after OpenRouter, by name', () async {
      final router = testRouter(keys);
      expect(
        [for (final o in await router.providerOptions()) o.id],
        [openRouterProviderId],
      );
      await keys.writeProviderKey('openai', 'sk-proj-test');
      await keys.writeProviderKey('groq', _groqKey);
      await keys.writeProviderKey('xai', 'xai-test');
      expect(
        [for (final o in await router.providerOptions()) o.id],
        [openRouterProviderId, 'groq', 'openai', 'xai'],
      );
    });

    test('models: the suggested ones, then the live chat models', () async {
      await keys.writeProviderKey('openai', 'sk-proj-test');
      final requests = <http.Request>[];
      final router = testRouter(
        keys,
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'data': [
                {'id': 'gpt-5.4-mini'},
                {'id': 'text-embedding-3-small'},
                {'id': 'gpt-4o-mini-tts'},
                {'id': 'o4-mini'},
              ],
            }),
            200,
          );
        }),
      );

      final list = await router.modelsFor('openai');

      expect(
        [for (final m in list.models) m.id],
        [
          'gpt-5.4-mini',
          'gpt-5.6-luna',
          'gpt-5.6-terra',
          'gpt-4.1-mini',
          'o4-mini',
        ],
      );
      expect(list.paid, isTrue);
      expect(list.models.every((m) => m.paid && !m.free), isTrue);
      expect(
        requests.single.url.toString(),
        'https://api.openai.com/v1/models',
      );
      expect(requests.single.headers['Authorization'], 'Bearer sk-proj-test');
    });

    test(
      'without a key, only the suggested models, and nothing is sent',
      () async {
        var requests = 0;
        final router = testRouter(
          keys,
          httpClient: MockClient((_) async {
            requests++;
            return http.Response('{}', 200);
          }),
        );
        final list = await router.modelsFor('anthropic');
        expect(list.models.map((m) => m.id), [
          'claude-haiku-5-5',
          'claude-sonnet-5-6',
          'claude-opus-5-6',
          'claude-sonnet-5-5',
          'claude-opus-5-5',
        ]);
        expect(list.liveError, isNull);
        expect(requests, 0);
      },
    );

    test('a paid provider is a backup for story turns', () async {
      await keys.writeProviderKey('xai', 'xai-test');
      final ready = await testRouter(keys).backupOf(
        const CampaignModelSettings(backup: ModelChoice(provider: 'xai')),
      );
      expect(ready.state, BackupState.ready);
      expect(ready.providerName, 'xAI (Grok)');
      expect(ready.task!.client.provider.id, 'xai');
      expect(ready.task!.modelOrDefault, 'grok-4.3');
      final noKey = await testRouter(keys).backupOf(
        const CampaignModelSettings(backup: ModelChoice(provider: 'anthropic')),
      );
      expect(noKey.state, BackupState.notReady);
    });

    test('a router built without paid clients does not know them', () async {
      final router = ModelRouter(
        keyStore: keys,
        loadCatalog: () async => testCatalog(),
        openRouter: (await testRouter(
          keys,
        ).resolve(const CampaignModelSettings(), ModelTask.turns)).client,
        clientForCatalog: (_) async => throw StateError('not used'),
        campaignSettings: (_) async => null,
        defaultSettings: () async => null,
      );
      expect(await router.readiness('anthropic'), ProviderReadiness.unknown);
      await expectLater(
        router.resolve(
          const CampaignModelSettings(provider: 'anthropic'),
          ModelTask.turns,
        ),
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            InferenceException.unknownProvider,
          ),
        ),
      );
    });
  });

  group('default models and model names, without clients (#510)', () {
    late InMemorySecureKeyStore keys;

    setUp(() => keys = InMemorySecureKeyStore());

    CustomProvider custom(List<String> models) => CustomProvider(
      id: 'custom-ollama',
      name: 'Ollama',
      baseUrl: 'http://localhost:11434/v1',
      needsKey: false,
      models: models,
    );

    test("defaultModelOf names each provider's default", () async {
      final router = testRouter(keys);
      expect(
        await router.defaultModelOf(openRouterProviderId),
        'deepseek/deepseek-v4.1-flash-1214',
      );
      expect(await router.defaultModelOf('xai'), 'grok-4.3');
      expect(await router.defaultModelOf('groq'), 'llama-3.3-70b');
      expect(await router.defaultModelOf('nobody'), isNull);
      // A custom provider removed from the device.
      expect(await router.defaultModelOf('custom-ollama'), isNull);

      final withModels = testRouter(
        keys,
        customProviders: () => [
          custom(['llama3.2']),
        ],
      );
      expect(await withModels.defaultModelOf('custom-ollama'), 'llama3.2');
      final without = testRouter(keys, customProviders: () => [custom([])]);
      expect(await without.defaultModelOf('custom-ollama'), isNull);
    });

    test(
      'modelNameOf names suggested and catalog models, else the ID',
      () async {
        final router = testRouter(keys);
        expect(await router.modelNameOf('xai', 'grok-4.3'), 'Grok 4.3');
        expect(await router.modelNameOf('xai', 'grok-live'), 'grok-live');
        expect(
          await router.modelNameOf('groq', 'llama-3.3-70b'),
          'Llama 3.3 70B',
        );
        expect(await router.modelNameOf('groq', 'other'), 'other');
        expect(await router.modelNameOf(openRouterProviderId, 'a/b'), 'a/b');
        expect(
          await router.modelNameOf('custom-ollama', 'llama3.2'),
          'llama3.2',
        );
      },
    );
  });

  group('the app plays each task on its own provider', () {
    late MemoryDatabase database;
    late InMemorySecureKeyStore keys;
    late List<_Sent> sent;
    late AppServices services;

    /// What OpenRouter answers: the outline unless a test says otherwise.
    late String openRouterReply;

    setUp(() async {
      database = MemoryDatabase();
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey(_openRouterKey);
      await keys.writeProviderKey('groq', _groqKey);
      sent = [];
      openRouterReply = _outlineReply;
      services = AppServices(
        mode: ProviderMode.direct,
        database: database,
        keyStore: keys,
        httpClient: MockClient.streaming((request, body) async {
          final text = await utf8.decoder.bind(body).join();
          sent.add(
            _Sent(
              request.url,
              request.headers['Authorization'],
              jsonDecode(text) as Map<String, dynamic>,
            ),
          );
          return switch (request.url.host) {
            'api.groq.com' => _sse(storyReply('The tide turns.')),
            'openrouter.ai' => _sse(openRouterReply),
            _ => http.StreamedResponse(const Stream.empty(), 404),
          };
        }),
      );
      // Narrative play asks for no check first.
      await saveCampaignRows(
        database,
        _campaignId,
        campaign: {'play_style': 'narrative'},
      );
    });

    tearDown(() => services.close());

    Future<List<TurnRecord>> turns() =>
        services.turnStream.loadTurns(_campaignId);

    test('turns on Groq and the outline with OpenRouter', () async {
      await services.campaignModelSettingsService!.set(
        _campaignId,
        const CampaignModelSettings(
          provider: 'groq',
          model: 'openai/gpt-oss-20b',
          tasks: {
            ModelTask.outline: ModelChoice(model: 'anthropic/claude-3.5-haiku'),
          },
        ),
      );

      final narration = await services.turnStream
          .streamTurn(campaignId: _campaignId, playerInput: 'I look around.')
          .join();
      final outline = await services.outlineService.generate(
        _campaignId,
        _outlineParameters,
      );

      expect(narration, 'The tide turns.');
      expect(await turns(), hasLength(1));
      expect(outline.scenes.single.title, 'The Harbour Gate');
      final groq = sent.where((s) => s.host == 'api.groq.com').toList();
      final openRouter = sent.where((s) => s.host == 'openrouter.ai').toList();
      expect(groq, hasLength(1));
      expect(openRouter, hasLength(1));
      expect(groq.single.url.path, '/openai/v1/chat/completions');
      expect(groq.single.authorization, 'Bearer $_groqKey');
      expect(groq.single.body['model'], 'openai/gpt-oss-20b');
      expect(
        groq.single.body,
        isNot(contains('usage')),
        reason: "OpenRouter's usage field goes only to OpenRouter",
      );
      expect(openRouter.single.authorization, 'Bearer $_openRouterKey');
      expect(openRouter.single.body['model'], 'anthropic/claude-3.5-haiku');
      for (final request in groq) {
        expect(jsonEncode(request.body), isNot(contains(_openRouterKey)));
      }
    });

    test(
      'a campaign saved before #446 plays on OpenRouter unchanged',
      () async {
        openRouterReply = storyReply('You wait.');
        await saveCampaignRows(
          database,
          _campaignId,
          campaign: {
            'play_style': 'narrative',
            'prompt_settings': {
              'model_settings': {
                'model': 'openai/gpt-4o',
                'temperature': null,
                'max_output_tokens': null,
              },
            },
          },
        );

        await services.turnStream
            .streamTurn(campaignId: _campaignId, playerInput: 'I wait.')
            .drain<void>();

        final request = sent.single;
        expect(
          request.url.toString(),
          'https://openrouter.ai/api/v1/chat/completions',
        );
        expect(request.authorization, 'Bearer $_openRouterKey');
        expect(request.body['model'], 'openai/gpt-4o');
        expect(request.body['usage'], {'include': true});
        expect(await turns(), hasLength(1));
      },
    );

    test(
      'a provider with no key fails the turn before anything is sent',
      () async {
        await services.campaignModelSettingsService!.set(
          _campaignId,
          const CampaignModelSettings(provider: 'cerebras'),
        );

        final error = await services.turnStream
            .streamTurnEvents(campaignId: _campaignId, playerInput: 'I wait.')
            .drain<void>()
            .then<Object?>((_) => null, onError: (Object e) => e);
        final outlineError = await services.outlineService
            .generate(_campaignId, _outlineParameters)
            .then<Object?>((_) => null, onError: (Object e) => e);

        expect(error, isA<TurnStreamException>());
        expect(
          (error as TurnStreamException).code,
          InferenceException.keyMissing,
        );
        expect(error.message, contains('Cerebras'));
        expect(outlineError, isA<OutlineException>());
        expect(
          (outlineError as OutlineException).code,
          InferenceException.keyMissing,
        );
        expect(sent, isEmpty);
        expect(await turns(), isEmpty);
      },
    );

    test(
      'a provider the app does not know fails before anything is sent',
      () async {
        await saveCampaignRows(
          database,
          _campaignId,
          campaign: {
            'play_style': 'narrative',
            'prompt_settings': {
              'model_settings': {'model': 'x', 'provider': 'gone-provider'},
            },
          },
        );

        final error = await services.turnStream
            .streamTurnEvents(campaignId: _campaignId, playerInput: 'I wait.')
            .drain<void>()
            .then<Object?>((_) => null, onError: (Object e) => e);

        expect(
          (error as TurnStreamException).code,
          InferenceException.unknownProvider,
        );
        expect(sent, isEmpty);
      },
    );

    test('characters use the choice for character cards', () async {
      // Before a campaign exists: the default settings' choice.
      await services.defaultPromptSettings.save(
        const CampaignPromptSettings(
          modelSettings: CampaignModelSettings(
            tasks: {ModelTask.characters: ModelChoice(provider: 'groq')},
          ),
        ),
      );
      // In a campaign: the campaign's own, here its provider's default.
      await services.campaignModelSettingsService!.set(
        _campaignId,
        const CampaignModelSettings(model: 'anthropic/claude-opus'),
      );

      Future<void> generate(Future<Object?> call) =>
          call.then<Object?>((_) => null, onError: (Object _) => null);
      await generate(
        services.characterGenerator!.generate(
          role: 'npc',
          concept: 'a harbor master',
        ),
      );
      await generate(
        services.campaignCastService
            .generatorFor(_campaignId)!
            .generate(role: 'npc', concept: 'a smuggler'),
      );

      expect(sent, hasLength(2));
      expect(sent[0].host, 'api.groq.com');
      expect(sent[0].authorization, 'Bearer $_groqKey');
      expect(
        sent[0].body['model'],
        'openai/gpt-oss-120b',
        reason: "Groq's first free model in the bundled catalog",
      );
      expect(sent[1].host, 'openrouter.ai');
      expect(
        sent[1].body['model'],
        defaultModel,
        reason: 'as character generation used before #446',
      );
    });
  });

  group('export and import', () {
    test('carry the provider and task choices', () async {
      final from = MemoryDatabase();
      await saveCampaignRows(from, _campaignId);
      const chosen = CampaignModelSettings(
        provider: 'groq',
        model: 'llama-3.3-70b',
        tasks: {ModelTask.outline: ModelChoice(model: 'openai/gpt-4o')},
      );
      await CampaignModelSettingsService(from).set(_campaignId, chosen);

      final bundle = CampaignBundle.decode(
        await CampaignPorter(from).export([_campaignId]),
      );
      final to = MemoryDatabase();
      final porter = CampaignPorter(to);
      await porter.apply(await porter.plan(bundle));

      final campaigns = await to.list('campaigns');
      final loaded = await CampaignModelSettingsService(to)
          .load(campaigns.single['id'] as String);
      expect(loaded.provider, 'groq');
      expect(loaded.model, 'llama-3.3-70b');
      expect(loaded.tasks, chosen.tasks);
    });

    test('an export without a provider imports as OpenRouter', () async {
      final from = MemoryDatabase();
      await saveCampaignRows(
        from,
        _campaignId,
        campaign: {
          'prompt_settings': {
            'model_settings': {'model': 'openai/gpt-4o'},
          },
        },
      );
      final bundle = CampaignBundle.decode(
        await CampaignPorter(from).export([_campaignId]),
      );
      expect(jsonEncode(bundle.content), isNot(contains('"provider"')));

      final to = MemoryDatabase();
      final porter = CampaignPorter(to);
      await porter.apply(await porter.plan(bundle));

      final campaigns = await to.list('campaigns');
      final loaded = await CampaignModelSettingsService(to)
          .load(campaigns.single['id'] as String);
      expect(loaded.provider, openRouterProviderId);
      expect(loaded.model, 'openai/gpt-4o');
      expect(loaded.tasks, isEmpty);
    });
  });
}
