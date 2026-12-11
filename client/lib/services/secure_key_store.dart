import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SecureKeyStore {
  Future<void> writeOpenRouterKey(String key);

  Future<String?> readOpenRouterKey();

  Future<void> deleteOpenRouterKey();
}

extension OpenRouterKeyPresence on SecureKeyStore {
  /// Whether a non-blank OpenRouter key is saved. A key that cannot be read
  /// counts as missing, as on the play screen: no turn could use it.
  Future<bool> hasOpenRouterKey() async {
    try {
      final key = await readOpenRouterKey();
      return key != null && key.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}

class FlutterSecureKeyStore implements SecureKeyStore {
  FlutterSecureKeyStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _openRouterKey = 'openrouter_api_key';
  final FlutterSecureStorage _storage;

  @override
  Future<void> writeOpenRouterKey(String key) async {
    final normalized = key.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(key, 'key', 'OpenRouter key cannot be empty');
    }
    await _storage.write(key: _openRouterKey, value: normalized);
  }

  @override
  Future<String?> readOpenRouterKey() {
    return _storage.read(key: _openRouterKey);
  }

  @override
  Future<void> deleteOpenRouterKey() {
    return _storage.delete(key: _openRouterKey);
  }
}
