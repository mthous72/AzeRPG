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

  test('redacts provider failures from user-facing errors', () async {
    final client = OpenRouterClient(
      keyStore: _FakeKeyStore('sk-or-v1-test'),
      httpClient: MockClient(
        (_) async => http.Response('secret provider details', 401),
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
