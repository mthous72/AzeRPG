import 'package:flutter/foundation.dart';

import 'openrouter_client.dart';
import 'secure_key_store.dart';

enum OpenRouterKeyStatus {
  unconfigured,
  configured,
  testing,
  invalid,
  unavailable,
  storageError,
}

const _storageErrorMessage =
    'Secure key storage is not available on this device';

const _noKeyMessage = 'No OpenRouter key is saved. Save a key, then test it.';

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
  bool _hasStoredKey = false;
  bool _disposed = false;

  OpenRouterKeyStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Whether a key is in storage. Stays true after a failed test, so the user
  /// can still retest, replace, or delete the stored key.
  bool get hasKey => _hasStoredKey;

  Future<void> load() async {
    try {
      final key = await _keyStore.readOpenRouterKey();
      _hasStoredKey = key != null && key.isNotEmpty;
      _status = _hasStoredKey
          ? OpenRouterKeyStatus.configured
          : OpenRouterKeyStatus.unconfigured;
      _errorMessage = null;
    } catch (_) {
      _setStorageError();
    }
    _notify();
  }

  /// Stores [key]. Returns false and sets [errorMessage] when the key is empty
  /// or secure storage fails; the previously stored key is left in place.
  Future<bool> saveKey(String key) async {
    try {
      await _keyStore.writeOpenRouterKey(key);
      _hasStoredKey = true;
      _status = OpenRouterKeyStatus.configured;
      _errorMessage = null;
      return true;
    } on ArgumentError {
      _errorMessage = 'Enter a non-empty OpenRouter key';
      return false;
    } catch (_) {
      _setStorageError();
      return false;
    } finally {
      _notify();
    }
  }

  Future<bool> deleteKey() async {
    try {
      await _keyStore.deleteOpenRouterKey();
      _hasStoredKey = false;
      _status = OpenRouterKeyStatus.unconfigured;
      _errorMessage = null;
      return true;
    } catch (_) {
      _setStorageError();
      return false;
    } finally {
      _notify();
    }
  }

  Future<bool> testConnection() async {
    _status = OpenRouterKeyStatus.testing;
    _errorMessage = null;
    _notify();

    try {
      final connected = await _client.testConnection();
      _status = connected
          ? OpenRouterKeyStatus.configured
          : OpenRouterKeyStatus.invalid;
      _errorMessage = connected ? null : 'OpenRouter rejected the key';
      return connected;
    } on OpenRouterException catch (error) {
      if (error.code == OpenRouterException.keyMissing) {
        // The key was removed since it was loaded: nothing was sent.
        _hasStoredKey = false;
        _status = OpenRouterKeyStatus.unconfigured;
        _errorMessage = _noKeyMessage;
      } else {
        _status = OpenRouterKeyStatus.unavailable;
        _errorMessage = error.message;
      }
      return false;
    } catch (_) {
      // Reading the key from secure storage failed.
      _setStorageError();
      return false;
    } finally {
      _notify();
    }
  }

  void _setStorageError() {
    _status = OpenRouterKeyStatus.storageError;
    _errorMessage = _storageErrorMessage;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
