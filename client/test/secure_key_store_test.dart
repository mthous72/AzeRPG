import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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

    expect(() => store.writeOpenRouterKey('  '), throwsArgumentError);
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

  // Names a key saved by an older build is read at (#389, #842). Changing
  // one loses every saved key.
  group('FlutterSecureKeyStore names', () {
    test('OpenRouter keeps its name from before #444', () {
      expect(FlutterSecureKeyStore.keyName('openrouter'), 'openrouter_api_key');
    });

    test('other providers use provider_api_key_<id>', () {
      expect(FlutterSecureKeyStore.keyName('groq'), 'provider_api_key_groq');
      expect(
        FlutterSecureKeyStore.keyName('custom-abc'),
        'provider_api_key_custom-abc',
      );
    });

    test('setup values use provider_setup_<id>', () {
      expect(
        FlutterSecureKeyStore.setupName('cloudflare'),
        'provider_setup_cloudflare',
      );
    });

    test('a value saved at the old names is read back', () async {
      final storage = MemoryStorage()
        ..values['openrouter_api_key'] = 'sk-or'
        ..values['provider_api_key_groq'] = 'gsk'
        ..values['provider_setup_cloudflare'] = '{"account_id":"abc123"}';
      final store = FlutterSecureKeyStore(storage: storage);

      expect(await store.readOpenRouterKey(), 'sk-or');
      expect(await store.readProviderKey('groq'), 'gsk');
      expect(await store.readProviderSetup('cloudflare'), {
        'account_id': 'abc123',
      });
      expect(await store.providersWithKeys(['groq', 'nope']), {'groq'});
    });
  });

  test('the Android options are the 11.x defaults, no 9.x migration flags', () {
    expect(identical(appSecureStorage.aOptions, appAndroidOptions), isTrue);
    expect(appAndroidOptions.toMap(), AndroidOptions.defaultOptions.toMap());
  });

  // checkUpgradeStatus (11.1+) is asked once at startup (#842). Fakes only.
  group('checkLostData', () {
    SecureStorageUpgradeStatus status(SecureStorageUpgradeState state) =>
        SecureStorageUpgradeStatus(
          state: state,
          reason: SecureStorageUpgradeReason.removedCipher,
          entryCount: 2,
        );

    test('is false when nothing is at risk', () async {
      final storage = MemoryStorage()
        ..upgradeStatus = status(SecureStorageUpgradeState.ok);
      expect(
        await FlutterSecureKeyStore(storage: storage).checkLostData(),
        isFalse,
      );
    });

    test('is false on a platform that cannot check', () async {
      final store = FlutterSecureKeyStore(storage: MemoryStorage());
      expect(await store.checkLostData(), isFalse);
    });

    for (final state in [
      SecureStorageUpgradeState.legacyDataUnreadable,
      SecureStorageUpgradeState.legacyDataDiscarded,
    ]) {
      test('is true for ${state.name}', () async {
        final storage = MemoryStorage()..upgradeStatus = status(state);
        expect(
          await FlutterSecureKeyStore(storage: storage).checkLostData(),
          isTrue,
        );
      });
    }

    test('a failing check is no loss and does not throw', () async {
      final storage = MemoryStorage()..upgradeError = StateError('boom');
      expect(
        await FlutterSecureKeyStore(storage: storage).checkLostData(),
        isFalse,
      );
    });

    test('the in-memory stores report no loss', () async {
      expect(await InMemorySecureKeyStore().checkLostData(), isFalse);
    });
  });

  // After a keystore wipe or an unreadable store, every read path says
  // "missing" (#842, resetOnError). None throws, so each screen shows its
  // key-missing state. Fakes only: the real plugin is never touched.
  group('FlutterSecureKeyStore after a keystore failure', () {
    late FlutterSecureKeyStore store;

    setUp(() {
      store = FlutterSecureKeyStore(storage: _FailingStorage());
    });

    test('reads no key', () async {
      expect(await store.readOpenRouterKey(), isNull);
      expect(await store.readProviderKey('groq'), isNull);
      expect(await store.hasOpenRouterKey(), isFalse);
    });

    test('lists no provider as having a key', () async {
      expect(await store.providersWithKeys(['openrouter', 'groq']), isEmpty);
    });

    test('reads no setup values', () async {
      expect(await store.readProviderSetup('cloudflare'), isEmpty);
    });

    test('a failed save is still reported', () {
      expect(() => store.writeOpenRouterKey('sk-or'), throwsA(isA<Object>()));
    });

    test('a bad provider ID is still refused', () {
      expect(() => store.readProviderKey('Bad Id!'), throwsArgumentError);
    });
  });
}

/// Secure storage whose every call fails, as after a keystore wipe.
class _FailingStorage extends MemoryStorage {
  static final _error = PlatformException(code: 'keystore', message: 'wiped');

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw _error;

  @override
  Future<bool> containsKey({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw _error;

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw _error;
}
