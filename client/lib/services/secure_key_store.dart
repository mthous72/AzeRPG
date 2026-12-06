import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SecureKeyStore {
  Future<void> writeOpenRouterKey(String key);

  Future<String?> readOpenRouterKey();

  Future<void> deleteOpenRouterKey();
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

class InMemorySecureKeyStore implements SecureKeyStore {
  String? _key;

  @override
  Future<void> writeOpenRouterKey(String key) async {
    final normalized = key.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(key, 'key', 'OpenRouter key cannot be empty');
    }
    _key = normalized;
  }

  @override
  Future<String?> readOpenRouterKey() async => _key;

  @override
  Future<void> deleteOpenRouterKey() async {
    _key = null;
  }
}
