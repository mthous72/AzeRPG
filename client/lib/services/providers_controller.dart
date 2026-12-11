// The state behind the Providers page (#445, epic #449): the bundled
// catalog, which providers have a saved key, their setup values and the
// result of each key test. Keys are read only by the client that tests them;
// this controller never holds a key value.
import 'package:flutter/foundation.dart';

import 'inference_client.dart';
import 'provider_catalog.dart';
import 'secure_key_store.dart';

/// Where a provider's key stands, as the Providers page shows it.
enum ProviderKeyStatus {
  /// No key is saved.
  none,

  /// A key is saved and has not been tested since the page opened.
  saved,

  /// The key is being tested.
  testing,

  /// The provider accepted the key.
  ready,

  /// The provider rejected the key.
  rejected,

  /// The key could not be tested: the provider could not be reached or
  /// failed, or the setup is missing.
  untested,
}

/// Builds the client that tests [provider]'s key, with its saved setup
/// values. In the app: [AppServices.clientForCatalog].
typedef CatalogClientFactory = Future<InferenceClient> Function(
    CatalogProvider provider);

const _storageErrorMessage =
    'Secure key storage is not available on this device';

class ProvidersController extends ChangeNotifier {
  ProvidersController({
    required SecureKeyStore keyStore,
    required Future<ProviderCatalog> Function() loadCatalog,
    required CatalogClientFactory clientFor,
  })  : _keyStore = keyStore,
        _loadCatalog = loadCatalog,
        _clientFor = clientFor;

  final SecureKeyStore _keyStore;
  final Future<ProviderCatalog> Function() _loadCatalog;
  final CatalogClientFactory _clientFor;

  ProviderCatalog? _catalog;
  String? _loadError;
  Set<String> _withKeys = {};
  final _tested = <String, ProviderKeyStatus>{};
  final _setups = <String, Map<String, String>>{};
  final _messages = <String, String>{};
  bool _disposed = false;

  /// The catalog, once [load] has read it.
  ProviderCatalog? get catalog => _catalog;

  /// Why [load] failed, or null.
  String? get loadError => _loadError;

  /// Whether [providerId] has a saved key.
  bool hasKey(String providerId) => _withKeys.contains(providerId);

  ProviderKeyStatus status(String providerId) {
    if (_tested[providerId] case final tested?) return tested;
    return hasKey(providerId)
        ? ProviderKeyStatus.saved
        : ProviderKeyStatus.none;
  }

  /// The last error for [providerId], in words a player can act on.
  String? message(String providerId) => _messages[providerId];

  /// [providerId]'s saved setup values, such as Cloudflare's account ID.
  Map<String, String> setup(String providerId) =>
      _setups[providerId] ?? const {};

  /// Reads the catalog, which providers have a key and the setup values of
  /// the providers that need them.
  Future<void> load() async {
    try {
      final catalog = await _loadCatalog();
      _catalog = catalog;
      _loadError = null;
      try {
        _withKeys = await _keyStore
            .providersWithKeys(catalog.providers.map((p) => p.id));
        for (final provider in catalog.providers) {
          if (provider.setupFields.isNotEmpty) {
            _setups[provider.id] =
                await _keyStore.readProviderSetup(provider.id);
          }
        }
      } catch (_) {
        _withKeys = {};
        _loadError = _storageErrorMessage;
      }
    } catch (_) {
      _loadError = 'The provider list could not be read';
    }
    _notify();
  }

  /// Saves [key] for [provider], replacing any saved one. Returns false and
  /// sets [message] when the key is blank or storage fails.
  Future<bool> saveKey(CatalogProvider provider, String key) async {
    try {
      await _keyStore.writeProviderKey(provider.id, key);
      _withKeys = {..._withKeys, provider.id};
      _tested.remove(provider.id);
      _messages.remove(provider.id);
      return true;
    } on ArgumentError {
      _messages[provider.id] = 'Paste a key first';
      return false;
    } catch (_) {
      _messages[provider.id] = _storageErrorMessage;
      return false;
    } finally {
      _notify();
    }
  }

  /// Saves [provider]'s setup values. Returns false and sets [message] when
  /// a value is not valid or storage fails.
  Future<bool> saveSetup(
      CatalogProvider provider, Map<String, String> values) async {
    try {
      await _keyStore.writeProviderSetup(provider.id, values);
      _setups[provider.id] = await _keyStore.readProviderSetup(provider.id);
      _tested.remove(provider.id);
      _messages.remove(provider.id);
      return true;
    } on ArgumentError {
      _messages[provider.id] =
          'Use only letters, digits, - and _ (as the provider shows it)';
      return false;
    } catch (_) {
      _messages[provider.id] = _storageErrorMessage;
      return false;
    } finally {
      _notify();
    }
  }

  /// Removes [provider]'s key and its setup values.
  Future<bool> removeKey(CatalogProvider provider) async {
    try {
      await _keyStore.deleteProviderKey(provider.id);
      _withKeys = {..._withKeys}..remove(provider.id);
      _setups.remove(provider.id);
      _tested.remove(provider.id);
      _messages.remove(provider.id);
      return true;
    } catch (_) {
      _messages[provider.id] = _storageErrorMessage;
      return false;
    } finally {
      _notify();
    }
  }

  /// Tests [provider]'s saved key with a client for that provider only.
  Future<bool> testKey(CatalogProvider provider) async {
    _tested[provider.id] = ProviderKeyStatus.testing;
    _messages.remove(provider.id);
    _notify();
    InferenceClient? client;
    try {
      client = await _clientFor(provider);
      final accepted = await client.testConnection();
      _tested[provider.id] =
          accepted ? ProviderKeyStatus.ready : ProviderKeyStatus.rejected;
      if (!accepted) {
        _messages[provider.id] = '${provider.name} rejected the key';
      }
      return accepted;
    } on ArgumentError {
      // A setup value, such as an account ID, is missing.
      _tested[provider.id] = ProviderKeyStatus.untested;
      _messages[provider.id] =
          'Save the ${setupLabel(provider.setupFields.firstOrNull ?? 'setup')} '
          'first';
      return false;
    } on InferenceException catch (error) {
      if (error.code == InferenceException.keyMissing) {
        _withKeys = {..._withKeys}..remove(provider.id);
        _tested.remove(provider.id);
        _messages[provider.id] = 'No key is saved. Paste a key, then test it.';
      } else {
        _tested[provider.id] = ProviderKeyStatus.untested;
        _messages[provider.id] = error.message;
      }
      return false;
    } catch (_) {
      _tested[provider.id] = ProviderKeyStatus.untested;
      _messages[provider.id] = 'The key could not be tested';
      return false;
    } finally {
      // OpenRouter's shared client belongs to the app; others are ours.
      if (client != null && provider.id != SecureKeyStore.openRouterId) {
        client.close();
      }
      _notify();
    }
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

/// A setup field's name in words: `account_id` is "account ID".
String setupLabel(String field) =>
    field.split('_').map((word) => word == 'id' ? 'ID' : word).join(' ');
