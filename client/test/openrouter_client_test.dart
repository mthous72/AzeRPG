import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show previousDefaultModel;
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/sse.dart';

void main() {
  test('sends the locally stored key and returns generated content', () async {
    String? authorization;

    final client = OpenRouterClient(
      model: previousDefaultModel,
      keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        authorization = request.headers['authorization'];
        return http.Response(
          '{"choices":[{"message":{"content":"A quiet dawn arrives."}}]}',
          200,
        );
      }),
    );

    final result = await client.generate(
      systemPrompt: 'Be a narrator.',
      userMessage: 'Look outside.',
    );

    expect(result, 'A quiet dawn arrives.');
    expect(authorization, 'Bearer sk-or-v1-test');
  });

  group('generate at the output limit (#735)', () {
    OpenRouterClient client(String body, List<Map<String, dynamic>> sent) =>
        OpenRouterClient(
          model: previousDefaultModel,
          keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
          baseUrl: 'https://example.test/api/v1',
          httpClient: MockClient((request) async {
            sent.add(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response(body, 200);
          }),
        );

    test(
      'sends the one-request output limit, else the client default',
      () async {
        final sent = <Map<String, dynamic>>[];
        const reply = '{"choices":[{"message":{"content":"Hi"}}]}';
        await client(
          reply,
          sent,
        ).generate(systemPrompt: 's', userMessage: 'u', maxOutputTokens: 8192);
        await client(reply, sent).generate(systemPrompt: 's', userMessage: 'u');
        expect(sent[0]['max_tokens'], 8192);
        expect(sent[1]['max_tokens'], 2048);
      },
    );

    test('an empty reply stopped at the limit is truncated', () async {
      await expectLater(
        client(
          '{"choices":[{"message":{"content":""},'
          '"finish_reason":"length"}]}',
          [],
        ).generate(systemPrompt: 's', userMessage: 'u'),
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            ChatClient.truncatedCode,
          ),
        ),
      );
    });

    test('an empty reply for another reason says no content', () async {
      await expectLater(
        client(
          '{"choices":[{"message":{"content":""},'
          '"finish_reason":"stop"}]}',
          [],
        ).generate(systemPrompt: 's', userMessage: 'u'),
        throwsA(
          isA<InferenceException>()
              .having((e) => e.code, 'code', isNot(ChatClient.truncatedCode))
              .having(
                (e) => e.message,
                'message',
                contains('no generated content'),
              ),
        ),
      );
    });

    test('text stopped at the limit is still returned', () async {
      expect(
        await client(
          '{"choices":[{"message":{"content":"partial"},'
          '"finish_reason":"length"}]}',
          [],
        ).generate(systemPrompt: 's', userMessage: 'u'),
        'partial',
      );
    });
  });

  test('fails without a configured key', () async {
    final client = OpenRouterClient(
      model: previousDefaultModel,
      keyStore: FakeKeyStore(key: null),
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );

    expect(() => client.testConnection(), throwsA(isA<OpenRouterException>()));
  });

  test('streams SSE deltas with campaign generation settings', () async {
    late http.BaseRequest sentRequest;
    late String requestBody;
    final client = OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
      model: 'test/model',
      temperature: 0.3,
      maxOutputTokens: 512,
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        sentRequest = request;
        requestBody = request.body;
        return http.Response(
          sseBody([
            openRouterDelta('Hello'),
            openRouterDelta(' world'),
            openRouterDone,
          ]),
          200,
        );
      }),
    );

    final chunks = await client
        .streamGenerate(systemPrompt: 'Narrate.', userMessage: 'Look.')
        .toList();
    final body = jsonDecode(requestBody) as Map<String, dynamic>;

    expect(chunks, ['Hello', ' world']);
    expect(sentRequest.headers['authorization'], 'Bearer sk-or-v1-test');
    expect(body['model'], 'test/model');
    expect(body['temperature'], 0.3);
    expect(body['max_tokens'], 512);
    expect(body['stream'], isTrue);
    expect(body['usage'], {'include': true});
  });

  test('reports the usage OpenRouter sends at the end of a stream', () async {
    final client = OpenRouterClient(
      model: previousDefaultModel,
      keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
      httpClient: MockClient(
        (_) async => http.Response(
          sseBody([
            openRouterDelta('Hello'),
            openRouterUsage(
              promptTokens: 300,
              completionTokens: 20,
              cost: 0.00125,
            ),
            openRouterDone,
          ]),
          200,
        ),
      ),
    );
    final reported = <OpenRouterUsage>[];

    final chunks = await client
        .streamGenerate(
          systemPrompt: 'Narrate.',
          userMessage: 'Look.',
          onUsage: reported.add,
        )
        .toList();

    expect(chunks, ['Hello']);
    expect(reported, hasLength(1));
    expect(reported.single.promptTokens, 300);
    expect(reported.single.completionTokens, 20);
    expect(reported.single.cost, 0.00125);
  });

  test('usage without a cost is reported with no cost', () {
    final usage = OpenRouterUsage.fromJson({
      'prompt_tokens': 5,
      'completion_tokens': 2,
      'total_tokens': 7,
    });
    expect(usage?.cost, isNull);
    expect(usage?.promptTokens, 5);
    expect(OpenRouterUsage.fromJson({'total_tokens': 7}), isNull);
    expect(OpenRouterUsage.fromJson('nope'), isNull);
  });

  test(
    'normalizes malformed SSE data without leaking provider details',
    () async {
      final client = OpenRouterClient(
        model: previousDefaultModel,
        keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
        httpClient: MockClient(
          (_) async => http.Response('data: nope\n\n', 200),
        ),
      );

      expect(
        () => client
            .streamGenerate(systemPrompt: 'Narrate.', userMessage: 'Look.')
            .toList(),
        throwsA(
          predicate(
            (error) =>
                error is OpenRouterException &&
                error.message == 'OpenRouter returned malformed streaming data',
          ),
        ),
      );
    },
  );

  test('redacts provider failures from user-facing errors', () async {
    final client = OpenRouterClient(
      model: previousDefaultModel,
      keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
      httpClient: MockClient(
        (_) async => http.Response('secret provider details', 500),
      ),
    );

    expect(
      () => client.testConnection(),
      throwsA(
        predicate(
          (error) =>
              error is OpenRouterException &&
              !error.message.contains('secret provider details'),
        ),
      ),
    );
  });

  test('tests the key against the authenticated key endpoint', () async {
    late http.BaseRequest sent;
    final client = OpenRouterClient(
      model: previousDefaultModel,
      keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        sent = request;
        return http.Response('{"data":{}}', 200);
      }),
    );

    expect(await client.testConnection(), isTrue);
    expect(sent.url.toString(), 'https://example.test/api/v1/key');
    expect(sent.headers['authorization'], 'Bearer sk-or-v1-test');
  });

  test('reports a rejected key as false, not as an outage', () async {
    for (final status in [401, 403]) {
      final client = OpenRouterClient(
        model: previousDefaultModel,
        keyStore: FakeKeyStore(key: 'sk-or-v1-wrong'),
        httpClient: MockClient((_) async => http.Response('{}', status)),
      );
      expect(await client.testConnection(), isFalse);
    }
  });

  test('throws when OpenRouter cannot be reached', () async {
    final client = OpenRouterClient(
      model: previousDefaultModel,
      keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
      httpClient: MockClient(
        (_) async => throw http.ClientException('connection refused'),
      ),
    );

    expect(
      () => client.testConnection(),
      throwsA(
        isA<OpenRouterException>().having(
          (error) => error.message,
          'message',
          'Unable to reach OpenRouter',
        ),
      ),
    );
  });

  test('times out a key test that never answers', () async {
    final client = OpenRouterClient(
      model: previousDefaultModel,
      keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
      timeout: const Duration(milliseconds: 10),
      httpClient: MockClient((_) => Completer<http.Response>().future),
    );

    expect(() => client.testConnection(), throwsA(isA<OpenRouterException>()));
  });
}
