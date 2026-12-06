import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
