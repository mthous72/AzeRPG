import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/fakes.dart';

void main() {
  test('stores and reads a normalized key', () async {
    final store = InMemorySecureKeyStore();

    await store.writeOpenRouterKey('  sk-or-v1-test  ');

    expect(await store.readOpenRouterKey(), 'sk-or-v1-test');
  });

  test('deletes the stored key', () async {
    final store = InMemorySecureKeyStore();
    await store.writeOpenRouterKey('sk-or-v1-test');

    await store.deleteOpenRouterKey();

    expect(await store.readOpenRouterKey(), isNull);
  });

  test('rejects an empty key', () async {
    final store = InMemorySecureKeyStore();

    expect(
      () => store.writeOpenRouterKey('  '),
      throwsArgumentError,
    );
  });

  // Whether a usable key is saved (#434). Fake key stores only: platform
  // secure storage is never touched.
  group('hasOpenRouterKey', () {
    for (final key in <String?>[null, '', '   ']) {
      test('is false for ${key == null ? 'no key' : "'$key'"}', () async {
        expect(await FakeKeyStore(key: key).hasOpenRouterKey(), isFalse);
      });
    }

    test('is true for a saved key', () async {
      expect(await FakeKeyStore(key: 'sk-or-test').hasOpenRouterKey(), isTrue);
    });

    test('is false when the key cannot be read', () async {
      final store = FakeKeyStore.failing();

      expect(await store.hasOpenRouterKey(), isFalse);
      expect(store.reads, 1);
    });
  });
}
