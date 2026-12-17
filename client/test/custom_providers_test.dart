// Custom OpenAI-compatible providers (#447, epic #449): the definition and
// its checks, the controller that adds, edits and removes them, a turn
// played on a local Ollama server through a fake HTTP client, a removed
// provider caught before the turn, and export/import. Stores are in memory:
// no test touches real secure storage or %APPDATA%.
import 'dart:convert';

import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/custom_providers.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/providers_controller.dart';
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

const _campaignId = 'c';

const _ollama = CustomProvider(
  id: 'custom-ollama',
  name: 'Ollama',
  baseUrl: 'http://localhost:11434/v1',
  needsKey: false,
  models: ['llama3.2', 'qwen2.5'],
);

/// One request a fake server received.
class _Sent {
  _Sent(this.method, this.url, this.headers, this.body);

  final String method;
  final Uri url;
  final Map<String, String> headers;
  final String body;

  String? get authorization => headers['authorization'];
}

http.StreamedResponse _sse(String text) =>
    sseResponse([openRouterDelta(text), openRouterDone]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the base URL', () {
    test('http and https are kept, with no trailing slash', () {
      expect(
        CustomProviderUrl.check(' http://localhost:11434/v1/ ').url,
        'http://localhost:11434/v1',
      );
      expect(
        CustomProviderUrl.check('https://llm.example.com/v1').url,
        'https://llm.example.com/v1',
      );
    });

    test('other schemes, user info, queries and blanks are refused', () {
      for (final bad in [
        '',
        'ftp://example.com/v1',
        'file:///c:/models',
        'localhost:11434/v1',
        'http://user:pass@example.com/v1',
        'https://key@example.com/v1',
        'https://example.com/v1?key=1',
        'https://example.com/v1#x',
        'http://exa mple.com/v1',
        'http:///v1',
      ]) {
        final checked = CustomProviderUrl.check(bad);
        expect(checked.error, isNotNull, reason: bad);
        expect(checked.url, isNull, reason: bad);
      }
    });

    test(
      'plain http to another machine warns; this device and https do not',
      () {
        for (final lan in [
          'http://192.168.1.20:11434/v1',
          'http://10.0.0.5:1234/v1',
          'http://my-pc.local:11434/v1',
          'http://llm.example.com/v1',
        ]) {
          final checked = CustomProviderUrl.check(lan);
          expect(checked.error, isNull, reason: lan);
          expect(
            checked.warning,
            CustomProviderUrl.cleartextWarning,
            reason: lan,
          );
        }
        for (final safe in [
          'http://localhost:11434/v1',
          'http://127.0.0.1:1234/v1',
          'http://[::1]:11434/v1',
          'https://192.168.1.20/v1',
        ]) {
          expect(CustomProviderUrl.check(safe).warning, isNull, reason: safe);
        }
      },
    );
  });

  group('IDs', () {
    test('a new ID starts with custom- and avoids every ID in use', () {
      expect(
        CustomProvider.newId('Ollama on my PC!', const []),
        'custom-ollama-on-my-pc',
      );
      expect(
        CustomProvider.newId('Ollama', ['custom-ollama']),
        'custom-ollama-2',
      );
      expect(
        CustomProvider.newId('Ollama', [
          'custom-ollama',
          'custom-ollama-2',
          'groq',
        ]),
        'custom-ollama-3',
      );
      expect(CustomProvider.newId('***', const []), 'custom-provider');
      final long = CustomProvider.newId('x' * 100, const []);
      expect(InferenceProvider.idPattern.hasMatch(long), isTrue);
      for (final name in ['Groq', 'OpenRouter', 'A b c', 'Ünïcode']) {
        final id = CustomProvider.newId(name, const []);
        expect(CustomProvider.isCustomId(id), isTrue, reason: id);
        expect(InferenceProvider.idPattern.hasMatch(id), isTrue, reason: id);
      }
    });

    test('a custom provider named after a paid one gets its own ID (#508)', () {
      for (final (name, id) in [
        ('OpenAI', 'custom-openai'),
        ('Anthropic', 'custom-anthropic'),
        ('xAI', 'custom-xai'),
      ]) {
        expect(
          CustomProvider.newId(name, const ['openai', 'anthropic', 'xai']),
          id,
        );
      }
    });

    test('the catalog cannot hold a custom- ID, so the two never collide', () {
      Map<String, dynamic> provider(String id) => {
        'id': id,
        'name': 'X',
        'tier': 'permanent',
        'base_url': 'https://x.test/v1',
        'verified': '2026-12-10',
        'models': [
          {'id': 'm'},
        ],
      };
      expect(
        () => CatalogProvider.fromJson(provider('custom-ollama')),
        throwsFormatException,
      );
      expect(
        CatalogProvider.fromJson(provider('ollama-cloud')).id,
        'ollama-cloud',
      );
      expect(CustomProvider.idPrefix, CatalogProvider.customIdPrefix);
    });

    test('the bundled catalog has no custom- ID', () async {
      final catalog = await ProviderCatalogLoader().load();
      expect(
        catalog.providers.where((p) => CustomProvider.isCustomId(p.id)),
        isEmpty,
      );
    });
  });

  group('stored definitions', () {
    test('round-trip, and damaged entries are dropped', () async {
      final database = MemoryDatabase();
      final store = CustomProviderStore(LocalSettingsRepository(database));
      await store.save(_ollama);
      expect((await store.load()).single.toJson(), _ollama.toJson());

      await database.putSetting(CustomProviderStore.key, {
        'providers': [
          _ollama.toJson(),
          {..._ollama.toJson(), 'id': 'groq'}, // not a custom- ID
          {..._ollama.toJson(), 'id': 'custom-a', 'base_url': 'ftp://x/v1'},
          {..._ollama.toJson(), 'id': 'custom-b', 'needs_key': 'no'},
          {
            ..._ollama.toJson(),
            'id': 'custom-c',
            'models': ['bad id'],
          },
          {..._ollama.toJson(), 'name': 'Duplicate'}, // repeated ID
          'not a provider',
        ],
      });
      expect([for (final p in await store.load()) p.id], ['custom-ollama']);
      expect((await store.load()).single.name, 'Ollama');
    });

    test('model IDs are read one per line or by commas, without repeats', () {
      expect(CustomProvider.parseModels('llama3.2\n qwen2.5 , llama3.2,\n'), [
        'llama3.2',
        'qwen2.5',
      ]);
      expect(
        () => CustomProvider.parseModels('has space'),
        throwsFormatException,
      );
    });
  });

  group('the Providers page controller', () {
    late InMemorySecureKeyStore keys;
    late MemoryDatabase database;
    late CustomProviderStore store;
    late ProvidersController controller;
    late List<http.Request> requests;

    setUp(() async {
      keys = InMemorySecureKeyStore();
      database = MemoryDatabase();
      store = CustomProviderStore(LocalSettingsRepository(database));
      requests = [];
      final services = AppServices(
        mode: ProviderMode.direct,
        database: database,
        keyStore: keys,
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'data': [
                {'id': 'llama3.2'},
                {'id': 'mistral-nemo'},
              ],
            }),
            200,
          );
        }),
      );
      addTearDown(services.close);
      controller = ProvidersController(
        keyStore: keys,
        loadCatalog: () async => testCatalog(),
        clientFor: services.clientForCatalog,
        customStore: store,
        customClientFor: services.clientForDescription,
      );
      addTearDown(controller.dispose);
      await controller.load();
    });

    test(
      'adds a keyless provider, edits it to use a key, and removes it',
      () async {
        expect(
          await controller.saveCustom(
            name: 'Ollama',
            baseUrl: 'http://localhost:11434/v1/',
            needsKey: false,
            key: '',
            models: 'llama3.2',
          ),
          isNull,
        );
        final added = controller.customProviders.single;
        expect(added.id, 'custom-ollama');
        expect(added.baseUrl, 'http://localhost:11434/v1');
        expect(added.needsKey, isFalse);
        expect((await store.load()).single.toJson(), added.toJson());
        expect(await keys.providersWithKeys([added.id]), isEmpty);

        expect(
          await controller.saveCustom(
            id: added.id,
            name: 'Ollama box',
            baseUrl: 'https://ollama.example.com/v1',
            needsKey: true,
            key: '  secret-key  ',
            models: 'llama3.2\nqwen2.5',
          ),
          isNull,
        );
        final edited = controller.customProviders.single;
        expect(edited.id, added.id, reason: 'an edit keeps the ID');
        expect(edited.name, 'Ollama box');
        expect(edited.models, ['llama3.2', 'qwen2.5']);
        expect(await keys.readProviderKey(added.id), 'secret-key');

        // Turning the key off deletes it: nothing is kept or sent.
        expect(
          await controller.saveCustom(
            id: added.id,
            name: 'Ollama box',
            baseUrl: 'https://ollama.example.com/v1',
            needsKey: false,
            key: '',
            models: 'llama3.2',
          ),
          isNull,
        );
        expect(await keys.readProviderKey(added.id), isNull);

        await keys.writeProviderKey('groq', 'gsk-other');
        await controller.saveCustom(
          id: added.id,
          name: 'Ollama box',
          baseUrl: 'https://ollama.example.com/v1',
          needsKey: true,
          key: 'secret-2',
          models: 'llama3.2',
        );
        expect(
          await controller.removeCustom(controller.customProviders.single),
          isTrue,
        );
        expect(controller.customProviders, isEmpty);
        expect(await store.load(), isEmpty);
        expect(
          await keys.readProviderKey(added.id),
          isNull,
          reason: 'removing a provider deletes its key',
        );
        expect(await keys.readProviderKey('groq'), 'gsk-other');
      },
    );

    test('refuses what cannot be saved, and saves nothing', () async {
      Future<String?> save({
        String name = 'Box',
        String url = 'http://localhost:1234/v1',
        bool needsKey = false,
        String key = '',
        String models = 'm',
      }) => controller.saveCustom(
        name: name,
        baseUrl: url,
        needsKey: needsKey,
        key: key,
        models: models,
      );

      expect(await save(name: '  '), 'Enter a name');
      expect(
        await save(url: 'http://me:pw@localhost/v1'),
        contains('user name and password'),
      );
      expect(await save(url: 'ftp://x/v1'), contains('http://'));
      expect(await save(models: ''), contains('at least one model'));
      expect(await save(models: 'bad id'), contains('not a model ID'));
      expect(await save(needsKey: true), contains('Paste the key'));
      expect(await store.load(), isEmpty);
      expect(controller.customProviders, isEmpty);
    });

    test(
      'two providers with one name get different IDs, none a catalog ID',
      () async {
        for (var i = 0; i < 2; i++) {
          await controller.saveCustom(
            name: 'Groq',
            baseUrl: 'http://localhost:1234/v1',
            needsKey: false,
            key: '',
            models: 'm',
          );
        }
        expect(
          [for (final p in controller.customProviders) p.id],
          ['custom-groq', 'custom-groq-2'],
        );
      },
    );

    test(
      'reads the server\'s models before saving, with no key header',
      () async {
        final fetched = await controller.fetchCustomModels(
          name: 'Ollama',
          baseUrl: 'http://localhost:11434/v1',
          needsKey: false,
          key: '',
        );
        expect(fetched.error, isNull);
        expect(fetched.models, ['llama3.2', 'mistral-nemo']);
        expect(
          requests.single.url.toString(),
          'http://localhost:11434/v1/models',
        );
        expect(requests.single.headers.containsKey('Authorization'), isFalse);

        final withKey = await controller.fetchCustomModels(
          name: 'Box',
          baseUrl: 'https://box.example.com/v1',
          needsKey: true,
          key: 'typed-key',
        );
        expect(withKey.models, hasLength(2));
        expect(requests.last.headers['Authorization'], 'Bearer typed-key');

        final noKey = await controller.fetchCustomModels(
          name: 'Box',
          baseUrl: 'https://box.example.com/v1',
          needsKey: true,
          key: '',
        );
        expect(noKey.error, contains('Paste the key first'));
        expect(requests, hasLength(2), reason: 'nothing sent without the key');
      },
    );

    test('tests a keyless server', () async {
      await controller.saveCustom(
        name: 'Ollama',
        baseUrl: 'http://localhost:11434/v1',
        needsKey: false,
        key: '',
        models: 'llama3.2',
      );
      expect(
        await controller.testCustom(controller.customProviders.single),
        isTrue,
      );
      expect(controller.status('custom-ollama'), ProviderKeyStatus.ready);
      expect(requests.single.headers.containsKey('Authorization'), isFalse);
    });
  });

  group('the key test', () {
    InferenceClient client(
      http.Client httpClient,
      List<_Sent> sent,
      String? key,
    ) => InferenceClient(
      provider: _ollama.copyWith(needsKey: key != null).toInferenceProvider(),
      readKey: () async => key,
      httpClient: httpClient,
      model: _ollama.defaultModelId,
    );

    MockClient server(List<_Sent> sent, int modelsStatus, int chatStatus) =>
        MockClient((request) async {
          sent.add(
            _Sent(request.method, request.url, request.headers, request.body),
          );
          return request.url.path.endsWith('/models')
              ? http.Response('{"data": []}', modelsStatus)
              : http.Response('{"choices": []}', chatStatus);
        });

    test('asks /models first, with the key', () async {
      final sent = <_Sent>[];
      expect(
        await client(server(sent, 200, 500), sent, 'k').testConnection(),
        isTrue,
      );
      expect(sent.single.url.path, '/v1/models');
      expect(sent.single.authorization, 'Bearer k');
    });

    test(
      'falls back to a one-token chat when there is no model list',
      () async {
        final sent = <_Sent>[];
        expect(
          await client(server(sent, 404, 200), sent, null).testConnection(),
          isTrue,
        );
        expect(
          [for (final s in sent) s.url.path],
          ['/v1/models', '/v1/chat/completions'],
        );
        final body = jsonDecode(sent.last.body) as Map<String, dynamic>;
        expect(body['model'], 'llama3.2');
        expect(body['max_tokens'], 1);
        for (final request in sent) {
          expect(request.authorization, isNull);
        }
      },
    );

    test('a rejected key is reported, from either request', () async {
      var sent = <_Sent>[];
      expect(
        await client(server(sent, 401, 200), sent, 'k').testConnection(),
        isFalse,
      );
      expect(sent, hasLength(1));
      sent = <_Sent>[];
      expect(
        await client(server(sent, 404, 403), sent, 'k').testConnection(),
        isFalse,
      );
    });

    test('a key that is needed but missing sends nothing', () async {
      final sent = <_Sent>[];
      final needsKey = InferenceClient(
        provider: _ollama.copyWith(needsKey: true).toInferenceProvider(),
        readKey: () async => '',
        httpClient: server(sent, 200, 200),
      );
      await expectLater(
        needsKey.testConnection(),
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            InferenceException.keyMissing,
          ),
        ),
      );
      expect(sent, isEmpty);
    });
  });

  group('playing on a custom provider', () {
    late MemoryDatabase database;
    late InMemorySecureKeyStore keys;
    late List<_Sent> sent;
    late AppServices services;

    setUp(() async {
      database = MemoryDatabase();
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey('sk-or-v1-custom0123456789');
      sent = [];
      services = AppServices(
        mode: ProviderMode.direct,
        database: database,
        keyStore: keys,
        httpClient: MockClient.streaming((request, body) async {
          final text = await utf8.decoder.bind(body).join();
          sent.add(_Sent(request.method, request.url, request.headers, text));
          return _sse(storyReply('The lantern flickers.'));
        }),
      );
      addTearDown(services.close);
      await saveCampaignRows(
        database,
        _campaignId,
        campaign: {'play_style': 'narrative'},
      );
    });

    Future<void> useProvider(String provider, {String? model}) =>
        services.campaignModelSettingsService!.set(
          _campaignId,
          CampaignModelSettings(provider: provider, model: model),
        );

    test('http://localhost:11434/v1 plays a turn with no Authorization header '
        'when no key is needed', () async {
      await services.customProviders.save(_ollama);
      await useProvider(_ollama.id, model: 'qwen2.5');

      expect(
        await services.modelRouter.readiness(_ollama.id),
        ProviderReadiness.ready,
      );
      final narration = await services.turnStream
          .streamTurn(campaignId: _campaignId, playerInput: 'I look around.')
          .join();

      expect(narration, 'The lantern flickers.');
      final request = sent.single;
      expect(
        request.url.toString(),
        'http://localhost:11434/v1/chat/completions',
      );
      expect(
        request.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['model'], 'qwen2.5');
      expect(
        body,
        isNot(contains('usage')),
        reason: "OpenRouter's usage field goes only to OpenRouter",
      );
      expect(body['stream_options'], {'include_usage': true});
      expect(request.body, isNot(contains('sk-or-v1')));
      expect(
        keys.readIds,
        isNot(contains(_ollama.id)),
        reason: 'no key is read for a provider that needs none',
      );
      expect(await services.turnStream.loadTurns(_campaignId), hasLength(1));
    });

    test('with no model chosen, the first saved model is asked', () async {
      await services.customProviders.save(_ollama);
      await useProvider(_ollama.id);

      await services.turnStream
          .streamTurn(campaignId: _campaignId, playerInput: 'I wait.')
          .drain<void>();

      expect((jsonDecode(sent.single.body) as Map)['model'], 'llama3.2');
    });

    test('a provider saved with a key sends only its own key', () async {
      final box = _ollama.copyWith(
        name: 'Box',
        baseUrl: 'https://box.example.com/v1',
        needsKey: true,
      );
      await services.customProviders.save(box);
      await keys.writeProviderKey(box.id, 'box-key');
      await useProvider(box.id);

      await services.turnStream
          .streamTurn(campaignId: _campaignId, playerInput: 'I wait.')
          .drain<void>();

      expect(sent.single.url.host, 'box.example.com');
      expect(sent.single.authorization, 'Bearer box-key');
    });

    test(
      'a provider that needs a key, with none saved, fails before sending',
      () async {
        await services.customProviders.save(_ollama.copyWith(needsKey: true));
        await useProvider(_ollama.id);

        expect(
          await services.modelRouter.readiness(_ollama.id),
          ProviderReadiness.noKey,
        );
        final error = await services.turnStream
            .streamTurnEvents(campaignId: _campaignId, playerInput: 'I wait.')
            .drain<void>()
            .then<Object?>((_) => null, onError: (Object e) => e);

        expect(
          (error as TurnStreamException).code,
          InferenceException.keyMissing,
        );
        expect(sent, isEmpty);
      },
    );

    test(
      'a removed provider is caught before the turn, and nothing is sent',
      () async {
        await services.customProviders.save(_ollama);
        await useProvider(_ollama.id);
        await services.customProviders.remove(_ollama.id);

        expect(
          await services.modelRouter.readiness(_ollama.id),
          ProviderReadiness.unknown,
        );
        expect(await services.modelRouter.providerName(_ollama.id), _ollama.id);
        final error = await services.turnStream
            .streamTurnEvents(campaignId: _campaignId, playerInput: 'I wait.')
            .drain<void>()
            .then<Object?>((_) => null, onError: (Object e) => e);

        expect(error, isA<TurnStreamException>());
        expect(
          (error as TurnStreamException).code,
          InferenceException.unknownProvider,
        );
        expect(error.message, contains('not on this device'));
        expect(sent, isEmpty);
        expect(await services.turnStream.loadTurns(_campaignId), isEmpty);
      },
    );
  });

  group('the model picker\'s lists', () {
    test('keyless custom providers are offered; ones needing a key only with '
        'one', () async {
      final keys = InMemorySecureKeyStore();
      final box = _ollama.copyWith(needsKey: true);
      var customs = [_ollama];
      final router = testRouter(keys, customProviders: () => customs);

      expect(
        [for (final o in await router.providerOptions()) o.id],
        [_ollama.id],
      );
      customs = [
        CustomProvider(
          id: 'custom-box',
          name: 'Box',
          baseUrl: box.baseUrl,
          needsKey: true,
          models: box.models,
        ),
      ];
      expect(await router.providerOptions(), isEmpty);
      await keys.writeProviderKey('custom-box', 'k');
      expect([for (final o in await router.providerOptions()) o.name], ['Box']);
    });

    test(
      'a custom provider\'s models: its saved ones, then its live list',
      () async {
        final keys = InMemorySecureKeyStore();
        final router = testRouter(
          keys,
          customProviders: () => [_ollama],
          httpClient: MockClient(
            (request) async => http.Response(
              jsonEncode({
                'data': [
                  {'id': 'qwen2.5'},
                  {'id': 'phi4', 'context_length': 16384},
                ],
              }),
              200,
            ),
          ),
        );

        final list = await router.modelsFor(_ollama.id);
        expect(list.custom, isTrue);
        expect(
          [for (final m in list.models) m.id],
          ['llama3.2', 'qwen2.5', 'phi4'],
        );
        expect(list.models.every((m) => m.custom), isTrue);
        expect(list.liveError, isNull);
      },
    );
  });

  group('export and import', () {
    Future<CampaignBundle> exportFrom(MemoryDatabase from) async =>
        CampaignBundle.decode(await CampaignPorter(from).export([_campaignId]));

    test('carry custom providers, never their keys', () async {
      final from = MemoryDatabase();
      await saveCampaignRows(
        from,
        _campaignId,
        campaign: {
          'prompt_settings': {
            'model_settings': {'model': 'llama3.2', 'provider': _ollama.id},
          },
        },
      );
      final box = _ollama.copyWith(needsKey: true);
      await CustomProviderStore(LocalSettingsRepository(from)).save(
        CustomProvider(
          id: 'custom-box',
          name: 'Box',
          baseUrl: 'https://box.example.com/v1',
          needsKey: true,
          models: box.models,
        ),
      );
      await CustomProviderStore(LocalSettingsRepository(from)).save(_ollama);

      final bundle = await exportFrom(from);
      expect(jsonEncode(bundle.content), isNot(contains('key":"')));

      final to = MemoryDatabase();
      final porter = CampaignPorter(to);
      final result = await porter.apply(await porter.plan(bundle));

      expect(result.customProvidersAdded, ['Box', 'Ollama']);
      final imported = await CustomProviderStore(LocalSettingsRepository(to))
          .load();
      expect(
        [for (final p in imported) p.toJson()],
        [
          for (final p in await CustomProviderStore(
            LocalSettingsRepository(from),
          ).load())
            p.toJson(),
        ],
      );
    });

    test('a provider already on the device is kept as it is', () async {
      final from = MemoryDatabase();
      await saveCampaignRows(from, _campaignId);
      await CustomProviderStore(LocalSettingsRepository(from)).save(
        _ollama.copyWith(
          name: 'Their Ollama',
          baseUrl: 'http://10.0.0.9:11434/v1',
        ),
      );
      final to = MemoryDatabase();
      final mine = CustomProviderStore(LocalSettingsRepository(to));
      await mine.save(_ollama);

      final porter = CampaignPorter(to);
      final result = await porter.apply(
        await porter.plan(await exportFrom(from)),
      );

      expect(result.customProvidersAdded, isEmpty);
      expect((await mine.load()).single.toJson(), _ollama.toJson());
    });

    test('an export with no custom providers is as before, and imports '
        'without touching the device\'s', () async {
      final from = MemoryDatabase();
      await saveCampaignRows(from, _campaignId);
      final bundle = await exportFrom(from);
      expect(bundle.settings, isNot(contains(CustomProviderStore.key)));
      expect(jsonEncode(bundle.content), isNot(contains('custom_inference')));

      final to = MemoryDatabase();
      final mine = CustomProviderStore(LocalSettingsRepository(to));
      await mine.save(_ollama);
      final porter = CampaignPorter(to);
      final result = await porter.apply(await porter.plan(bundle));

      expect(result.customProvidersAdded, isEmpty);
      expect((await mine.load()).single.id, _ollama.id);
    });

    test('a damaged custom provider in a file is skipped', () async {
      final from = MemoryDatabase();
      await saveCampaignRows(from, _campaignId);
      await from.putSetting(CustomProviderStore.key, {
        'providers': [
          {..._ollama.toJson(), 'base_url': 'http://user:pw@evil.test/v1'},
          _ollama.toJson(),
        ],
      });
      final to = MemoryDatabase();
      final porter = CampaignPorter(to);
      final result = await porter.apply(
        await porter.plan(await exportFrom(from)),
      );

      expect(result.customProvidersAdded, ['Ollama']);
    });
  });
}
