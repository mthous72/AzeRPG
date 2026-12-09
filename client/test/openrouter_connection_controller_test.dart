import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_connection_controller.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  test('saves and deletes a key without exposing its value in state', () async {
    final store = InMemorySecureKeyStore();
    final controller = OpenRouterConnectionController(
      keyStore: store,
      client: FakeOpenRouterClient(),
    );

    expect(await controller.saveKey('sk-or-v1-test'), isTrue);
    expect(controller.status, OpenRouterKeyStatus.configured);
    expect(controller.hasKey, isTrue);
    expect(controller.errorMessage, isNull);

    expect(await controller.deleteKey(), isTrue);
    expect(controller.status, OpenRouterKeyStatus.unconfigured);
    expect(controller.hasKey, isFalse);
    expect(await store.readOpenRouterKey(), isNull);
  });

  test('rejects an empty key and keeps the stored one', () async {
    final store = InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-v1-old');
    final controller = OpenRouterConnectionController(
      keyStore: store,
      client: FakeOpenRouterClient(),
    );
    await controller.load();

    expect(await controller.saveKey('   '), isFalse);
    expect(controller.errorMessage, 'Enter a non-empty OpenRouter key');
    expect(controller.hasKey, isTrue);
    expect(await store.readOpenRouterKey(), 'sk-or-v1-old');
  });

  test(
    'a rejected key is invalid but can still be retested or deleted',
    () async {
      final controller = OpenRouterConnectionController(
        keyStore: InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-v1-bad'),
        client: FakeOpenRouterClient(accepts: false),
      );
      await controller.load();

      expect(await controller.testConnection(), isFalse);
      expect(controller.status, OpenRouterKeyStatus.invalid);
      expect(controller.errorMessage, 'OpenRouter rejected the key');
      expect(controller.hasKey, isTrue);
    },
  );

  test(
    'an outage is unavailable, not invalid, and keeps the key usable',
    () async {
      final controller = OpenRouterConnectionController(
        keyStore: InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-v1-test'),
        client: FakeOpenRouterClient(unreachable: true),
      );
      await controller.load();

      expect(await controller.testConnection(), isFalse);
      expect(controller.status, OpenRouterKeyStatus.unavailable);
      expect(controller.errorMessage, 'Unable to reach OpenRouter');
      expect(controller.hasKey, isTrue);
    },
  );

  group('with no key saved', () {
    // The real client, which reads the key itself; nothing may be sent.
    OpenRouterClient clientOn(InMemorySecureKeyStore store) => OpenRouterClient(
          keyStore: store,
          httpClient: MockClient(
              (request) async => fail('unexpected request to ${request.url}')),
        );

    test('testing reports unconfigured, not unavailable', () async {
      final store = InMemorySecureKeyStore();
      final controller = OpenRouterConnectionController(
          keyStore: store, client: clientOn(store));
      await controller.load();

      expect(await controller.testConnection(), isFalse);
      expect(controller.status, OpenRouterKeyStatus.unconfigured);
      expect(controller.hasKey, isFalse);
      expect(controller.errorMessage,
          'No OpenRouter key is saved. Save a key, then test it.');
    });

    test('a key deleted since loading is reported the same way', () async {
      final store = InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-v1-x');
      final controller = OpenRouterConnectionController(
          keyStore: store, client: clientOn(store));
      await controller.load();
      expect(controller.hasKey, isTrue);
      await store.deleteOpenRouterKey();

      expect(await controller.testConnection(), isFalse);
      expect(controller.status, OpenRouterKeyStatus.unconfigured);
      expect(controller.hasKey, isFalse,
          reason: 'the page disables Test and Delete again');
    });
  });

  test('secure storage failures set an error instead of escaping', () async {
    final controller = OpenRouterConnectionController(
      keyStore: FakeKeyStore.failing(),
      client: FakeOpenRouterClient(),
    );

    await controller.load();
    expect(controller.status, OpenRouterKeyStatus.storageError);
    expect(
      controller.errorMessage,
      'Secure key storage is not available on this device',
    );

    expect(await controller.saveKey('sk-or-v1-test'), isFalse);
    expect(controller.status, OpenRouterKeyStatus.storageError);
    expect(controller.hasKey, isFalse);

    expect(await controller.deleteKey(), isFalse);
    expect(controller.status, OpenRouterKeyStatus.storageError);
  });

  test('ignores a test that finishes after dispose', () async {
    final client = FakeOpenRouterClient(
      delay: const Duration(milliseconds: 20),
    );
    final controller = OpenRouterConnectionController(
      keyStore: InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-v1-test'),
      client: client,
    );
    await controller.load();

    final pending = controller.testConnection();
    controller.dispose();

    expect(await pending, isTrue);
  });
}
