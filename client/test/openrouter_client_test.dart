import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('sends the locally stored key and returns generated content', () async {
    String? authorization;

    final client = OpenRouterClient(
      keyStore: _FakeKeyStore('sk-or-v1-test'),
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

  test('fails without a configured key', () async {
    final client = OpenRouterClient(
      keyStore: _FakeKeyStore(null),
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );

    expect(
      () => client.testConnection(),
      throwsA(isA<OpenRouterException>()),
    );
  });

  test('streams SSE deltas with campaign generation settings', () async {
    late http.BaseRequest sentRequest;
    late String requestBody;
    final client = OpenRouterClient(
      keyStore: _FakeKeyStore('sk-or-v1-test'),
      model: 'test/model',
      temperature: 0.3,
      maxOutputTokens: 512,
      baseUrl: 'https://example.test/api/v1',
      httpClient: MockClient((request) async {
        sentRequest = request;
        requestBody = request.body;
        return http.Response(
          'data: {"choices":[{"delta":{"content":"Hello"}}]}\n\n'
          'data: {"choices":[{"delta":{"content":" world"}}]}\n\n'
          'data: [DONE]\n\n',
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
  });

  test('normalizes malformed SSE data without leaking provider details',
      () async {
    final client = OpenRouterClient(
      keyStore: _FakeKeyStore('sk-or-v1-test'),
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
  });

  test('redacts provider failures from user-facing errors', () async {
    final client = OpenRouterClient(
      keyStore: _FakeKeyStore('sk-or-v1-test'),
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
      keyStore: _FakeKeyStore('sk-or-v1-test'),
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
        keyStore: _FakeKeyStore('sk-or-v1-wrong'),
        httpClient: MockClient((_) async => http.Response('{}', status)),
      );
      expect(await client.testConnection(), isFalse);
    }
  });

  test('throws when OpenRouter cannot be reached', () async {
    final client = OpenRouterClient(
      keyStore: _FakeKeyStore('sk-or-v1-test'),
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
      keyStore: _FakeKeyStore('sk-or-v1-test'),
      timeout: const Duration(milliseconds: 10),
      httpClient: MockClient((_) => Completer<http.Response>().future),
    );

    expect(
      () => client.testConnection(),
      throwsA(isA<OpenRouterException>()),
    );
  });
}

class _FakeKeyStore implements SecureKeyStore {
  _FakeKeyStore(this.value);

  final String? value;

  @override
  Future<void> deleteOpenRouterKey() async {}

  @override
  Future<String?> readOpenRouterKey() async => value;

  @override
  Future<void> writeOpenRouterKey(String key) async {}
}
