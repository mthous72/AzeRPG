import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_connection_controller.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saves and deletes a key without exposing its value in state', () async {
    final store = InMemorySecureKeyStore();
    final controller = OpenRouterConnectionController(
      keyStore: store,
      client: _FakeClient(),
    );

    await controller.saveKey('sk-or-v1-test');
    expect(controller.status, OpenRouterKeyStatus.configured);
    expect(controller.errorMessage, isNull);

    await controller.deleteKey();
    expect(controller.status, OpenRouterKeyStatus.unconfigured);
    expect(await store.readOpenRouterKey(), isNull);
  });

  test('reports provider failure without exposing response details', () async {
    final controller = OpenRouterConnectionController(
      keyStore: InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-v1-test'),
      client: _FakeClient(shouldFail: true),
    );

    await controller.load();
    final result = await controller.testConnection();

    expect(result, isFalse);
    expect(controller.status, OpenRouterKeyStatus.invalid);
    expect(controller.errorMessage, 'OpenRouter request failed');
  });
}

class _FakeClient implements OpenRouterClient {
  _FakeClient({this.shouldFail = false});

  final bool shouldFail;

  @override
  String get baseUrl => 'https://example.test/api/v1';

  @override
  String get model => 'test/model';

  @override
  double get temperature => 0.7;

  @override
  int get maxOutputTokens => 2048;

  @override
  Duration get timeout => const Duration(seconds: 30);

  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
  }) async =>
      '';

  @override
  Stream<String> streamGenerate({
    required String systemPrompt,
    required String userMessage,
  }) async* {}

  @override
  Future<bool> testConnection() async {
    if (shouldFail) {
      throw const OpenRouterException('OpenRouter request failed');
    }
    return true;
  }
}
