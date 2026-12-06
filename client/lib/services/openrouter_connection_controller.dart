import 'package:flutter/foundation.dart';

import 'openrouter_client.dart';
import 'secure_key_store.dart';

enum OpenRouterKeyStatus {
  unconfigured,
  configured,
  testing,
  invalid,
  unavailable,
}

class OpenRouterConnectionController extends ChangeNotifier {
  OpenRouterConnectionController({
    required SecureKeyStore keyStore,
    required OpenRouterClient client,
  })  : _keyStore = keyStore,
        _client = client;

  final SecureKeyStore _keyStore;
  final OpenRouterClient _client;
  OpenRouterKeyStatus _status = OpenRouterKeyStatus.unconfigured;
  String? _errorMessage;

  OpenRouterKeyStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get hasKey => _status == OpenRouterKeyStatus.configured;

  Future<void> load() async {
    final key = await _keyStore.readOpenRouterKey();
    _status = key == null
        ? OpenRouterKeyStatus.unconfigured
        : OpenRouterKeyStatus.configured;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> saveKey(String key) async {
    try {
      await _keyStore.writeOpenRouterKey(key);
      _status = OpenRouterKeyStatus.configured;
      _errorMessage = null;
    } on ArgumentError catch (error) {
      _status = OpenRouterKeyStatus.invalid;
      _errorMessage = error.message?.toString() ?? 'Invalid OpenRouter key';
      rethrow;
    }
    notifyListeners();
  }

  Future<void> deleteKey() async {
    await _keyStore.deleteOpenRouterKey();
    _status = OpenRouterKeyStatus.unconfigured;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> testConnection() async {
    _status = OpenRouterKeyStatus.testing;
    _errorMessage = null;
    notifyListeners();

    try {
      final connected = await _client.testConnection();
      _status = connected
          ? OpenRouterKeyStatus.configured
          : OpenRouterKeyStatus.invalid;
      if (!connected) {
        _errorMessage = 'OpenRouter rejected the key';
      }
      notifyListeners();
      return connected;
    } on OpenRouterException catch (error) {
      _status = OpenRouterKeyStatus.invalid;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    }
  }
}
