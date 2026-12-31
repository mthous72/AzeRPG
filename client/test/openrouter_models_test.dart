import 'dart:convert';

import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_model_catalog.dart';
import 'package:azerpg_client/services/openrouter_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

/// A `/models` reply in OpenRouter's shape.
const modelsReply = '''
{"data": [
  {"id": "openai/gpt-4o-mini", "name": "OpenAI: GPT-4o-mini",
   "context_length": 128000,
   "pricing": {"prompt": "0.00000015", "completion": "0.0000006"}},
  {"id": "deepseek/deepseek-v4.1-flash-1214",
   "name": "DeepSeek: DeepSeek V4.1 Flash 1214",
   "context_length": 1000000,
   "pricing": {"prompt": "0.0000001", "completion": "0.0000005",
     "overrides": [{"utc_days": ["monday"], "utc_start": 100,
       "utc_end": 400, "prompt": "0.0000002",
       "completion": "0.000001"}]}},
  {"id": "anthropic/claude-opus", "name": "Anthropic: Claude Opus",
   "context_length": 200000,
   "pricing": {"prompt": "0.000015", "completion": "0.000075"}},
  {"id": "meta/llama:free", "name": "Meta: Llama (free)",
   "context_length": 1048576,
   "pricing": {"prompt": "0", "completion": "0"}},
  {"id": "openrouter/auto", "name": "Auto Router",
   "pricing": {"prompt": "-1", "completion": "-1"}},
  {"name": "No ID"}
]}
''';

/// A device cache kept in memory.
class MemoryCache implements LocalCacheStore {
  final values = <String, String>{};
  bool failWrites = false;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('disk full');
    values[key] = value;
  }
}

/// A client whose OpenRouter answers every request with [body] and [status].
OpenRouterClient modelsClient({
  String? key = 'sk-or-v1-test',
  required List<http.Request> requests,
  String body = modelsReply,
  int status = 200,
}) => OpenRouterClient(
  keyStore: FakeKeyStore(key: key),
  baseUrl: 'https://example.test/api/v1',
  httpClient: MockClient((request) async {
    requests.add(request);
    return http.Response(body, status);
  }),
);

void main() {
  group('OpenRouterModel', () {
    test('says when a price changes by the hour, also once kept (#1478)', () {
      OpenRouterModel read(Object? overrides) => OpenRouterModel.tryParse({
        'id': 'a/b',
        'pricing': {
          'prompt': '0.00000015',
          'completion': '0.0000006',
          'overrides': ?overrides,
        },
      })!;
      const same = {'prompt': '0.00000015', 'completion': '0.0000006'};
      const dearer = {'prompt': '0.0000003', 'completion': '0.0000012'};
      final timed = read([
        {'utc_days': <Object?>[], ...same},
        {'utc_start': 100, 'utc_end': 400, ...dearer},
      ]);
      expect(timed.priceVariesByTime, isTrue);
      expect(timed.promptPrice, closeTo(0.00000015, 1e-15));
      expect(
        OpenRouterModel.tryParse(timed.toJson())!.priceVariesByTime,
        isTrue,
      );
      for (final overrides in <Object?>[
        null,
        'soon',
        ['soon', null],
        [
          {'utc_start': 100, 'prompt': 'soon', 'completion': null},
        ],
        [
          {'utc_start': 100, ...same},
        ],
        // Another price for long prompts is not one for some hours.
        [
          {'min_prompt_tokens': 200000, ...dearer},
        ],
      ]) {
        final model = read(overrides);
        expect(model.priceVariesByTime, isFalse, reason: '$overrides');
        expect(model.hasPrice, isTrue, reason: '$overrides');
      }
    });

    test('reads prices, context and free models from the list', () {
      final mini = OpenRouterModel.tryParse({
        'id': 'openai/gpt-4o-mini',
        'name': 'OpenAI: GPT-4o-mini',
        'context_length': 128000,
        'pricing': {'prompt': '0.00000015', 'completion': '0.0000006'},
      })!;
      expect(mini.promptPrice, closeTo(0.00000015, 1e-15));
      expect(mini.completionPrice, closeTo(0.0000006, 1e-15));
      expect(mini.contextLength, 128000);
      expect(mini.isFree, isFalse);

      final free = OpenRouterModel.tryParse({
        'id': 'x/free',
        'pricing': {'prompt': '0', 'completion': '0'},
      })!;
      expect(free.isFree, isTrue);
      expect(free.name, 'x/free');
    });

    test('treats a negative or missing price as unknown', () {
      final auto = OpenRouterModel.tryParse({
        'id': 'openrouter/auto',
        'pricing': {'prompt': '-1', 'completion': '-1'},
      })!;
      expect(auto.hasPrice, isFalse);
      expect(auto.estimatedTurnCost(outputTokens: 2048), isNull);
      expect(auto.isExpensive(outputTokens: 2048), isFalse);
      expect(OpenRouterModel.tryParse({'name': 'No ID'}), isNull);
    });

    test('estimates a turn from a typical prompt and the output limit', () {
      const mini = OpenRouterModel(
        id: 'm',
        name: 'm',
        promptPrice: 0.00000015,
        completionPrice: 0.0000006,
      );
      // 4,000 x $0.15/M + 2,048 x $0.60/M.
      expect(
        mini.estimatedTurnCost(outputTokens: 2048),
        closeTo(0.0006 + 0.0012288, 1e-12),
      );
      expect(mini.isExpensive(outputTokens: 2048), isFalse);
    });

    test('flags a model at five cents a turn or more as expensive', () {
      const opus = OpenRouterModel(
        id: 'o',
        name: 'o',
        promptPrice: 0.000015,
        completionPrice: 0.000075,
      );
      expect(opus.isExpensive(outputTokens: 128), isTrue);

      // $3/M in and $15/M out: about $0.043 a turn at 2,048 output tokens,
      // and over the line once the output limit is raised.
      const sonnet = OpenRouterModel(
        id: 's',
        name: 's',
        promptPrice: 0.000003,
        completionPrice: 0.000015,
      );
      expect(sonnet.isExpensive(outputTokens: 2048), isFalse);
      expect(sonnet.isExpensive(outputTokens: 8192), isTrue);
    });
  });

  group('OpenRouterModelList', () {
    final list = OpenRouterModelList(
      fetchedAt: DateTime.utc(2026, 12, 10),
      models: const [
        OpenRouterModel(id: 'openai/gpt-4o-mini', name: 'OpenAI: GPT-4o-mini'),
        OpenRouterModel(id: 'anthropic/claude-opus', name: 'Anthropic: Opus'),
      ],
    );

    test('searches names and IDs by every word, ignoring case', () {
      expect(list.search('').length, 2);
      expect(list.search('OPENAI mini').map((m) => m.id), [
        'openai/gpt-4o-mini',
      ]);
      expect(list.search('anthropic/claude').map((m) => m.id), [
        'anthropic/claude-opus',
      ]);
      expect(list.search('opus mini'), isEmpty);
    });

    test('survives the cache round trip', () {
      final priced = OpenRouterModelList(
        fetchedAt: DateTime.utc(2026, 12, 10, 9),
        models: const [
          OpenRouterModel(
            id: 'a/b',
            name: 'A B',
            promptPrice: 0.00000015,
            completionPrice: 0.0000006,
            contextLength: 128000,
          ),
          OpenRouterModel(id: 'r/auto', name: 'Auto'),
        ],
      );
      final restored = OpenRouterModelList.fromJson(
        jsonDecode(jsonEncode(priced.toJson())) as Map<String, dynamic>,
      );
      expect(restored.fetchedAt, priced.fetchedAt);
      final model = restored.find('a/b')!;
      expect(model.promptPrice, closeTo(0.00000015, 1e-15));
      expect(model.completionPrice, closeTo(0.0000006, 1e-15));
      expect(model.contextLength, 128000);
      expect(restored.find('r/auto')!.hasPrice, isFalse);
    });
  });

  test('formats prices, context lengths and token counts', () {
    expect(formatPerMillion(0.00000015), r'$0.15');
    expect(formatPerMillion(0.000075), r'$75.00');
    expect(formatUsd(0.0018288), r'$0.0018');
    expect(formatUsd(0.001), r'$0.001');
    expect(formatUsd(0.21), r'$0.21');
    expect(formatUsd(0.00001), r'under $0.0001');
    expect(formatUsd(0), r'$0');
    expect(formatContextLength(128000), '128K');
    expect(formatContextLength(1048576), '1M');
    expect(formatContextLength(1500000), '1.5M');
    expect(formatTokens(4000), '4,000');
    expect(formatTokens(32768), '32,768');
    expect(formatTokens(128), '128');
  });

  group('OpenRouterClient.listModels', () {
    test('asks /models with the key and sorts the models by name', () async {
      final requests = <http.Request>[];
      final models = await modelsClient(requests: requests).listModels();

      expect(
        requests.single.url.toString(),
        'https://example.test/api/v1/models',
      );
      expect(requests.single.headers['authorization'], 'Bearer sk-or-v1-test');
      expect(models.map((m) => m.name), [
        'Anthropic: Claude Opus',
        'Auto Router',
        'DeepSeek: DeepSeek V4.1 Flash 1214',
        'Meta: Llama (free)',
        'OpenAI: GPT-4o-mini',
      ]);
    });

    test('sends nothing without a key', () async {
      final requests = <http.Request>[];
      await expectLater(
        modelsClient(key: null, requests: requests).listModels(),
        throwsA(
          isA<OpenRouterException>().having(
            (e) => e.code,
            'code',
            OpenRouterException.keyMissing,
          ),
        ),
      );
      expect(requests, isEmpty);
    });

    test('reports a rejected key and an unreadable reply', () async {
      await expectLater(
        modelsClient(requests: [], status: 401, body: '{}').listModels(),
        throwsA(
          isA<OpenRouterException>().having(
            (e) => e.code,
            'code',
            'provider_auth',
          ),
        ),
      );
      await expectLater(
        modelsClient(requests: [], body: '{"data": "nope"}').listModels(),
        throwsA(
          isA<OpenRouterException>().having(
            (e) => e.code,
            'code',
            'provider_malformed_response',
          ),
        ),
      );
    });
  });

  group('OpenRouterModelCatalog', () {
    test('fetches once, keeps the list, and refreshes on request', () async {
      final requests = <http.Request>[];
      final cache = MemoryCache();
      final catalog = OpenRouterModelCatalog(
        client: modelsClient(requests: requests),
        cache: cache,
        now: () => DateTime.utc(2026, 12, 10, 9),
      );

      expect(await catalog.cached(), isNull);
      final first = await catalog.load();
      expect(first.models, hasLength(5));
      expect(first.fetchedAt, DateTime.utc(2026, 12, 10, 9));
      expect(cache.values, contains(OpenRouterModelCatalog.cacheKey));

      final second = await catalog.load();
      expect(second.find('openai/gpt-4o-mini'), isNotNull);
      expect(requests, hasLength(1), reason: 'the kept list is used');

      await catalog.refresh();
      expect(requests, hasLength(2));
    });

    test('shows a fetched list even when it cannot be kept', () async {
      final catalog = OpenRouterModelCatalog(
        client: modelsClient(requests: []),
        cache: MemoryCache()..failWrites = true,
      );
      expect((await catalog.refresh()).models, hasLength(5));
    });

    test('ignores an unreadable kept list', () async {
      final cache = MemoryCache()
        ..values[OpenRouterModelCatalog.cacheKey] = '{"broken": true}';
      final catalog = OpenRouterModelCatalog(
        client: modelsClient(requests: []),
        cache: cache,
      );
      expect(await catalog.cached(), isNull);
    });
  });
}
