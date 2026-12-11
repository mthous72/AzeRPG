// The state behind the Providers page (#445, epic #449): the bundled
// catalog, which providers have a saved key, their setup values and the
// result of each key test. Keys are read only by the client that tests them;
// this controller never holds a key value.
import 'package:flutter/foundation.dart';

import 'custom_providers.dart';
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

/// Builds a client for a custom provider's description (#447): with
/// [readKey] for a key typed but not saved yet, else the saved key; [model]
/// for the one-token key test. In the app:
/// [AppServices.clientForDescription].
typedef CustomClientFactory = InferenceClient Function(
    InferenceProvider provider,
    {ProviderKeyReader? readKey,
    String? model});

/// The models a custom provider's server lists, or why they could not be
/// read.
typedef FetchedModels = ({List<String> models, String? error});

const _storageErrorMessage =
    'Secure key storage is not available on this device';

class ProvidersController extends ChangeNotifier {
  ProvidersController({
    required SecureKeyStore keyStore,
    required Future<ProviderCatalog> Function() loadCatalog,
    required CatalogClientFactory clientFor,
    CustomProviderStore? customStore,
    CustomClientFactory? customClientFor,
  })  : _keyStore = keyStore,
        _loadCatalog = loadCatalog,
        _clientFor = clientFor,
        _customStore = customStore,
        _customClientFor = customClientFor;

  final SecureKeyStore _keyStore;
  final Future<ProviderCatalog> Function() _loadCatalog;
  final CatalogClientFactory _clientFor;
  final CustomProviderStore? _customStore;
  final CustomClientFactory? _customClientFor;
  List<CustomProvider> _customs = const [];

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

  /// Whether custom providers can be added here (#447).
  bool get supportsCustom => _customStore != null && _customClientFor != null;

  /// The player's custom providers, in the order they were added.
  List<CustomProvider> get customProviders => _customs;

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
        _customs = await _customStore?.load() ?? const [];
      } catch (_) {
        _customs = const [];
        _loadError = 'Your custom providers could not be read';
      }
      try {
        _withKeys = await _keyStore.providersWithKeys([
          ...catalog.providers.map((p) => p.id),
          ..._customs.map((p) => p.id),
        ]);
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
  Future<bool> testKey(CatalogProvider provider) => _test(
        provider.id,
        provider.name,
        () => _clientFor(provider),
        // OpenRouter's shared client belongs to the app; others are ours.
        close: provider.id != SecureKeyStore.openRouterId,
        missingSetup: () =>
            'Save the ${setupLabel(provider.setupFields.firstOrNull ?? 'setup')} '
            'first',
      );

  /// Tests a custom provider (#447): `GET /models`, or a one-token request
  /// with its first model when the server lists none. With no key needed,
  /// this tests only that the server answers.
  Future<bool> testCustom(CustomProvider provider) => _test(
        provider.id,
        provider.name,
        () async => _customClientFor!(provider.toInferenceProvider(),
            model: provider.defaultModelId),
        close: true,
        missingSetup: () => 'Save the provider again',
      );

  Future<bool> _test(
    String id,
    String name,
    Future<InferenceClient> Function() build, {
    required bool close,
    required String Function() missingSetup,
  }) async {
    _tested[id] = ProviderKeyStatus.testing;
    _messages.remove(id);
    _notify();
    InferenceClient? client;
    try {
      client = await build();
      final accepted = await client.testConnection();
      _tested[id] =
          accepted ? ProviderKeyStatus.ready : ProviderKeyStatus.rejected;
      if (!accepted) {
        _messages[id] = '$name rejected the key';
      }
      return accepted;
    } on ArgumentError {
      // A setup value, such as an account ID, is missing.
      _tested[id] = ProviderKeyStatus.untested;
      _messages[id] = missingSetup();
      return false;
    } on InferenceException catch (error) {
      if (error.code == InferenceException.keyMissing) {
        _withKeys = {..._withKeys}..remove(id);
        _tested.remove(id);
        _messages[id] = 'No key is saved. Paste a key, then test it.';
      } else {
        _tested[id] = ProviderKeyStatus.untested;
        _messages[id] = error.message;
      }
      return false;
    } catch (_) {
      _tested[id] = ProviderKeyStatus.untested;
      _messages[id] = 'The key could not be tested';
      return false;
    } finally {
      if (client != null && close) client.close();
      _notify();
    }
  }

  /// Every provider ID in use, which a new custom provider's must not be.
  Set<String> get _takenIds => {
        SecureKeyStore.openRouterId,
        ...?_catalog?.providers.map((p) => p.id),
        ..._customs.map((p) => p.id),
      };

  /// Adds a custom provider, or changes the one with [id] (#447). Returns
  /// null when it was saved, or what to fix.
  ///
  /// [key] is optional: with [needsKey] off, no key is kept (any saved one
  /// is deleted) and none is sent. With it on, a key must be typed unless
  /// one is saved already; a blank [key] keeps the saved one. [models] are
  /// model IDs, one per line or separated by commas; at least one.
  Future<String?> saveCustom({
    String? id,
    required String name,
    required String baseUrl,
    required bool needsKey,
    required String key,
    required String models,
  }) async {
    final store = _customStore;
    if (store == null) return 'Custom providers cannot be saved here';
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return 'Enter a name';
    if (trimmedName.length > CustomProvider.maxNameLength) {
      return 'Use a shorter name (at most ${CustomProvider.maxNameLength} '
          'characters)';
    }
    final url = CustomProviderUrl.check(baseUrl);
    if (url.error case final error?) return error;
    final List<String> modelIds;
    try {
      modelIds = CustomProvider.parseModels(models);
    } on FormatException catch (error) {
      return error.message;
    }
    if (modelIds.isEmpty) {
      return 'Add at least one model ID, or get them from the server';
    }
    final existing =
        id == null ? null : _customs.where((p) => p.id == id).firstOrNull;
    if (id != null && existing == null) return 'This provider was removed';
    final typedKey = key.trim();
    if (needsKey && typedKey.isEmpty && !(id != null && hasKey(id))) {
      return 'Paste the key, or turn off "Needs a key"';
    }
    final provider = CustomProvider(
      id: existing?.id ?? CustomProvider.newId(trimmedName, _takenIds),
      name: trimmedName,
      baseUrl: url.url!,
      needsKey: needsKey,
      models: List.unmodifiable(modelIds),
    );
    try {
      await store.save(provider);
      _customs = [
        for (final p in _customs)
          if (p.id == provider.id) provider else p,
        if (existing == null) provider,
      ];
    } catch (_) {
      _notify();
      return 'The provider could not be saved';
    }
    try {
      if (!needsKey) {
        if (hasKey(provider.id)) await _keyStore.deleteProviderKey(provider.id);
        _withKeys = {..._withKeys}..remove(provider.id);
      } else if (typedKey.isNotEmpty) {
        await _keyStore.writeProviderKey(provider.id, typedKey);
        _withKeys = {..._withKeys, provider.id};
      }
    } catch (_) {
      return _storageErrorMessage;
    } finally {
      _tested.remove(provider.id);
      _messages.remove(provider.id);
      _notify();
    }
    return null;
  }

  /// Removes a custom provider and its key. Campaigns that used it are told
  /// before their next turn (#446's check), never part-way through one.
  Future<bool> removeCustom(CustomProvider provider) async {
    final store = _customStore;
    if (store == null) return false;
    try {
      // The key first: a definition without a key is harmless, a key
      // without its provider would be forgotten in storage.
      await _keyStore.deleteProviderKey(provider.id);
      _withKeys = {..._withKeys}..remove(provider.id);
      await store.remove(provider.id);
      _customs = [
        for (final p in _customs)
          if (p.id != provider.id) p,
      ];
      _tested.remove(provider.id);
      _messages.remove(provider.id);
      return true;
    } catch (_) {
      _messages[provider.id] = 'The provider could not be removed';
      return false;
    } finally {
      _notify();
    }
  }

  /// The model IDs a custom provider's server lists at [baseUrl], before or
  /// after it is saved: with [key] when one is typed, else the saved key of
  /// [id], else none.
  Future<FetchedModels> fetchCustomModels({
    String? id,
    required String name,
    required String baseUrl,
    required bool needsKey,
    required String key,
  }) async {
    final build = _customClientFor;
    if (build == null) {
      return (models: const <String>[], error: 'Not available here');
    }
    final url = CustomProviderUrl.check(baseUrl);
    if (url.error case final error?) {
      return (models: const <String>[], error: error);
    }
    final typedKey = key.trim();
    final provider = InferenceProvider(
      id: id ?? '${CustomProvider.idPrefix}new',
      name: name.trim().isEmpty ? 'The server' : name.trim(),
      baseUrl: url.url!,
      keyCheck: KeyCheck.modelListOrTinyRequest,
      needsKey: needsKey,
    );
    final client = build(provider,
        readKey: typedKey.isNotEmpty || id == null
            ? () async => typedKey
            : _keyStore.keyReaderFor(id));
    try {
      final models = await client.listModels();
      if (models.isEmpty) {
        return (
          models: const <String>[],
          error: 'The server listed no models. Type the model IDs instead.'
        );
      }
      return (models: [for (final model in models) model.id], error: null);
    } on InferenceException catch (error) {
      return (
        models: const <String>[],
        error: error.code == InferenceException.keyMissing
            ? 'Paste the key first, or turn off "Needs a key"'
            : '${error.message}. You can type the model IDs instead.'
      );
    } catch (_) {
      return (
        models: const <String>[],
        error: 'The model list could not be read. Type the model IDs '
            'instead.'
      );
    } finally {
      client.close();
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
