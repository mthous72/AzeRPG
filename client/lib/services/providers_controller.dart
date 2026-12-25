// The state behind the Providers page (#445, epic #449): the bundled
// catalog, which providers have a saved key, their setup values and the
// result of each key test. Keys are read only by the client that tests them;
// this controller never holds a key value.
import 'package:flutter/foundation.dart';

import 'campaign_prompt_settings.dart';
import 'custom_providers.dart';
import 'inference_client.dart';
import 'paid_providers.dart';
import 'paid_providers.dart' as paid_providers show paidProviders;
import 'provider_catalog.dart';
import 'secure_key_store.dart';
import 'settings/default_prompt_settings_store.dart';
import 'settings/my_providers_store.dart';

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
/// values: with [readKey] for a key typed but not saved yet (#1164), else the
/// saved key. In the app: [AppServices.clientForCatalog].
typedef CatalogClientFactory = Future<ChatClient> Function(
  CatalogProvider provider, {
  ProviderKeyReader? readKey,
});

/// The same for a built-in paid provider (#508). In the app:
/// [AppServices.clientForPaid].
typedef PaidClientFactory = ChatClient Function(
  PaidProvider provider, {
  ProviderKeyReader? readKey,
});

/// Builds a client for a custom provider's description (#447): with
/// [readKey] for a key typed but not saved yet, else the saved key; [model]
/// for the one-token key test. In the app:
/// [AppServices.clientForDescription].
typedef CustomClientFactory = ChatClient Function(
  InferenceProvider provider, {
  ProviderKeyReader? readKey,
  String? model,
});

/// The models a custom provider's server lists, or why they could not be
/// read.
typedef FetchedModels = ({List<String> models, String? error});

/// The IDs of voice-only providers (#770): their keys are kept like any
/// provider's, but they cannot tell a story.
const voiceProviderIds = ['elevenlabs'];

const _storageErrorMessage =
    'Secure key storage is not available on this device';

class ProvidersController extends ChangeNotifier {
  ProvidersController({
    required this._keyStore,
    required this._loadCatalog,
    required this._clientFor,
    this._customStore,
    this._customClientFor,
    this._defaults,
    this._paidClientFor,
    this._myProviders,
  });

  final SecureKeyStore _keyStore;
  final Future<ProviderCatalog> Function() _loadCatalog;
  final CatalogClientFactory _clientFor;
  final CustomProviderStore? _customStore;
  final CustomClientFactory? _customClientFor;

  final PaidClientFactory? _paidClientFor;

  /// The default campaign settings, where "Use for stories" is kept (#449).
  final DefaultPromptSettingsStore? _defaults;

  /// Where the added providers are kept (#1057); null keeps them for this
  /// controller's life only.
  final MyProvidersStore? _myProviders;
  Set<String> _added = {...recommendedProviderIds};
  List<CustomProvider> _customs = const [];
  String _storyProvider = openRouterProviderId;
  String? _storyError;
  CampaignModelSettings? _defaultModels;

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

  /// Whether the built-in paid providers are offered here (#508).
  bool get supportsPaid => _paidClientFor != null;

  /// The built-in paid providers (#508), when [supportsPaid].
  List<PaidProvider> get paidProviders =>
      supportsPaid ? paid_providers.paidProviders : const [];

  /// The name shown for [providerId]: OpenRouter's, a paid provider's, the
  /// catalog's or a custom provider's; the ID itself when none is known.
  String providerNameOf(String providerId) {
    if (providerId == 'elevenlabs') return 'ElevenLabs';
    if (providerId == openRouterProviderId) {
      return InferenceProvider.openRouter.name;
    }
    if (paidProvider(providerId) case final paid? when supportsPaid) {
      return paid.name;
    }
    for (final custom in _customs) {
      if (custom.id == providerId) return custom.name;
    }
    return _catalog?.provider(providerId)?.name ?? providerId;
  }

  /// The player's custom providers, in the order they were added.
  List<CustomProvider> get customProviders => _customs;

  /// Whether [providerId] has a saved key.
  bool hasKey(String providerId) => _withKeys.contains(providerId);

  /// Whether the page offers "Use for stories": the default campaign
  /// settings can be read and written (#449).
  bool get supportsStoryChoice => _defaults != null;

  /// The provider new campaigns tell their story with: the default campaign
  /// settings' provider, OpenRouter when none is saved (as before).
  String get storyProvider => _storyProvider;

  /// Whether [providerId] is marked "Used for stories".
  bool isStoryProvider(String providerId) =>
      supportsStoryChoice && providerId == _storyProvider;

  /// Why the story choice could not be read or saved, or null.
  String? get storyError => _storyError;

  /// The default campaign settings' model settings, whose story turns,
  /// outline and character-card choices are the default models (#510).
  /// Null until [load] reads them, or when they cannot be read. A new
  /// instance after every save.
  CampaignModelSettings? get defaultModels => _defaultModels;

  /// Saves [models]' choices (story turns, outline, character cards) as the
  /// default models (#510), keeping the defaults' other settings. The
  /// provider marked "Used for stories" follows the story turns' choice.
  Future<bool> saveDefaultModels(CampaignModelSettings models) async {
    final store = _defaults;
    if (store == null) return false;
    try {
      final saved = await store.saveModels(models);
      _defaultModels = saved;
      _storyProvider = saved.provider;
      _storyError = null;
      return true;
    } catch (_) {
      _storyError = 'The default models could not be saved';
      return false;
    } finally {
      _notify();
    }
  }

  /// Whether [providerId] can tell a story now: it has a model, and a key
  /// is saved, or it is a custom provider that needs none. A catalog
  /// provider also needs its setup values, such as Cloudflare's account ID.
  ///
  /// A key the provider rejected does not count (#1164). One that could not
  /// be tested does: the player may continue without a connection.
  bool canPlay(String providerId) {
    if (_tested[providerId] == ProviderKeyStatus.rejected) return false;
    if (CustomProvider.isCustomId(providerId)) {
      final custom = _customs.where((p) => p.id == providerId).firstOrNull;
      return custom != null &&
          custom.models.isNotEmpty &&
          (!custom.needsKey || hasKey(providerId));
    }
    if (!hasKey(providerId)) return false;
    // OpenRouter plays with its key, whatever the catalog says.
    if (providerId == openRouterProviderId) return true;
    // A paid provider (#508) plays with its key and default model.
    if (supportsPaid && paidProvider(providerId) != null) return true;
    final provider = _catalog?.provider(providerId);
    if (provider == null || provider.models.isEmpty) return false;
    final values = setup(providerId);
    return provider.setupFields.every(
      (field) => (values[field] ?? '').trim().isNotEmpty,
    );
  }

  /// Whether the provider marked "Used for stories" can tell a story now.
  bool get storyProviderReady => canPlay(_storyProvider);

  /// What a story turn costs with the provider and model new campaigns use,
  /// or null when it is not known to be paid (#1164).
  String? get storyCostNote {
    final name = providerNameOf(_storyProvider);
    if (paidProvider(_storyProvider) != null) {
      return '$name is paid: every turn is charged to your $name account.';
    }
    if (_storyProvider != openRouterProviderId) return null;
    final model = _defaultModels?.model ?? defaultModel;
    if (model.endsWith(':free')) return null;
    final modelName = model == defaultModel ? defaultModelName : model;
    return '$modelName is paid: every turn uses your $name credit, and with '
        'no credit it fails.';
  }

  /// Makes [providerId] the provider new campaigns use (#449): the default
  /// campaign settings name it with its default model (OpenRouter's default
  /// model, or the provider's first free model in the catalog). The rest
  /// of the defaults, and every existing campaign, are kept as they are.
  Future<bool> useForStories(String providerId) async {
    final store = _defaults;
    if (store == null) return false;
    try {
      final current = await store.load() ?? const CampaignPromptSettings();
      final model = current.modelSettings;
      var saved = model;
      if (model.provider != providerId) {
        saved = CampaignModelSettings(
          // The old model belongs to the old provider.
          temperature: model.temperature,
          maxOutputTokens: model.maxOutputTokens,
          provider: providerId,
          tasks: model.tasks,
          backup: model.backup,
          reasoning: model.reasoning,
        );
        await store.save(
          CampaignPromptSettings(
            storyTone: current.storyTone,
            worldRules: current.worldRules,
            customInstructions: current.customInstructions,
            contentBoundaries: current.contentBoundaries,
            promptVersion: current.promptVersion,
            modelSettings: saved,
          ),
        );
      }
      _defaultModels = saved;
      _storyProvider = providerId;
      _storyError = null;
      return true;
    } catch (_) {
      _storyError = 'The provider for stories could not be saved';
      return false;
    } finally {
      _notify();
    }
  }

  /// After a key or a custom provider is saved: when the provider for
  /// stories cannot play, [providerId] takes its place, so the first key a
  /// player saves is the one stories use.
  Future<void> _chooseIfNoneReady(String providerId) async {
    if (supportsStoryChoice && !storyProviderReady && canPlay(providerId)) {
      await useForStories(providerId);
    }
  }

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

  /// Whether [providerId] is in **My providers** (#1057): added, with a key,
  /// used for stories, or the player's own.
  bool isListed(String providerId) =>
      _added.contains(providerId) || isKept(providerId);

  /// Whether [providerId] is listed whatever the player ticks: it has a key,
  /// tells the stories, or is one of their own.
  bool isKept(String providerId) =>
      hasKey(providerId) ||
      isStoryProvider(providerId) ||
      CustomProvider.isCustomId(providerId);

  /// Adds [providerId] to **My providers**, or takes it out. One that has a
  /// key, or tells the stories, stays listed (see [removeFromList]).
  Future<void> setAdded(String providerId, bool added) async {
    if (added == _added.contains(providerId)) return;
    _added = {..._added};
    added ? _added.add(providerId) : _added.remove(providerId);
    _notify();
    try {
      await _myProviders?.save(_added);
    } catch (_) {
      // The list is a convenience: it still holds for this visit.
    }
  }

  /// Takes [providerId] out of **My providers**, deleting its key. False,
  /// with the key kept, when it tells the stories or storage fails.
  Future<bool> removeFromList(String providerId) async {
    if (isStoryProvider(providerId)) return false;
    if (hasKey(providerId) && !await removeKeyFor(providerId)) return false;
    await setAdded(providerId, false);
    return true;
  }

  /// Reads the catalog, which providers have a key and the setup values of
  /// the providers that need them.
  Future<void> load() async {
    try {
      _added = await _myProviders?.load() ?? {...recommendedProviderIds};
    } catch (_) {
      _added = {...recommendedProviderIds};
    }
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
          if (supportsPaid) ...paidProviderIds,
          ...voiceProviderIds,
          ...catalog.providers.map((p) => p.id),
          ..._customs.map((p) => p.id),
        ]);
        for (final provider in catalog.providers) {
          if (provider.setupFields.isNotEmpty) {
            _setups[provider.id] = await _keyStore.readProviderSetup(
              provider.id,
            );
          }
        }
      } catch (_) {
        _withKeys = {};
        _loadError = _storageErrorMessage;
      }
    } catch (_) {
      _loadError = 'The provider list could not be read';
    }
    if (_defaults case final defaults?) {
      try {
        final models =
            (await defaults.load())?.modelSettings ??
            const CampaignModelSettings();
        _defaultModels = models;
        _storyProvider = models.provider;
        _storyError = null;
      } catch (_) {
        // As a new campaign does with unreadable defaults.
        _defaultModels = null;
        _storyProvider = openRouterProviderId;
        _storyError = 'The provider for stories could not be read';
      }
    }
    _notify();
  }

  /// Tests [key] for [provider], then saves it, replacing any saved one.
  ///
  /// A key the provider rejects is not saved (#1164), and one saved before is
  /// kept. A key that could not be tested, such as with no connection, is
  /// saved and [message] says so. Returns false and sets [message] when the
  /// key is blank or rejected, or storage fails.
  Future<bool> saveKey(CatalogProvider provider, String key) =>
      saveKeyFor(provider.id, key);

  /// Saves [key] for the provider with [id], a catalog or built-in paid
  /// provider (#508), as [saveKey] does.
  Future<bool> saveKeyFor(String id, String key) async {
    final typed = key.trim();
    if (typed.isEmpty) {
      _messages[id] = 'Paste a key first';
      _notify();
      return false;
    }
    final build = _clientToTest(id, () async => typed);
    if (build != null) {
      final before = hasKey(id) ? _tested[id] : null;
      await _test(
        id,
        providerNameOf(id),
        build,
        close: true,
        missingSetup: () => _missingSetup(_catalog!.provider(id)!),
      );
      if (_tested[id] == ProviderKeyStatus.rejected) {
        _messages[id] =
            '${providerNameOf(id)} rejected this key, so it was not saved. '
            'Copy the whole key and paste it again, or get a new one.'
            '${hasKey(id) ? ' Your saved key was kept.' : ''}';
        if (hasKey(id)) {
          before == null ? _tested.remove(id) : _tested[id] = before;
        }
        _notify();
        return false;
      }
    }
    final tested = _tested[id];
    final message = _messages[id];
    try {
      await _keyStore.writeProviderKey(id, typed);
      _withKeys = {..._withKeys, id};
      if (build == null) {
        _tested.remove(id);
        _messages.remove(id);
      } else if (tested == ProviderKeyStatus.untested) {
        _messages[id] =
            'The key is saved, but it could not be tested. $message';
      }
      // Stays listed if the key is later removed.
      await setAdded(id, true);
      // A voice-only key can never become the story provider (#770).
      if (!voiceProviderIds.contains(id)) await _chooseIfNoneReady(id);
      return true;
    } catch (_) {
      _tested.remove(id);
      _messages[id] = _storageErrorMessage;
      return false;
    } finally {
      _notify();
    }
  }

  /// Builds the client that tests a key read by [readKey] for the provider
  /// with [id], or null when its keys cannot be tested (a voice provider).
  Future<ChatClient> Function()? _clientToTest(
    String id,
    ProviderKeyReader readKey,
  ) {
    if (voiceProviderIds.contains(id)) return null;
    if (_paidClientFor case final build? when paidProvider(id) != null) {
      return () async => build(paidProvider(id)!, readKey: readKey);
    }
    final provider = _catalog?.provider(id);
    return provider == null
        ? null
        : () => _clientFor(provider, readKey: readKey);
  }

  static String _missingSetup(CatalogProvider provider) =>
      'Save the ${setupLabel(provider.setupFields.firstOrNull ?? 'setup')} '
      'first';

  /// Saves [provider]'s setup values. Returns false and sets [message] when
  /// a value is not valid or storage fails.
  Future<bool> saveSetup(
    CatalogProvider provider,
    Map<String, String> values,
  ) async {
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
  Future<bool> removeKey(CatalogProvider provider) => removeKeyFor(provider.id);

  /// Removes the key, and any setup values, of the provider with [id], a
  /// catalog or built-in paid provider (#508), as [removeKey] does.
  Future<bool> removeKeyFor(String id) async {
    try {
      await _keyStore.deleteProviderKey(id);
      _withKeys = {..._withKeys}..remove(id);
      _setups.remove(id);
      _tested.remove(id);
      _messages.remove(id);
      return true;
    } catch (_) {
      _messages[id] = _storageErrorMessage;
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
    missingSetup: () => _missingSetup(provider),
  );

  /// Tests a custom provider (#447): `GET /models`, or a one-token request
  /// with its first model when the server lists none. With no key needed,
  /// this tests only that the server answers.
  Future<bool> testCustom(CustomProvider provider) => _test(
    provider.id,
    provider.name,
    () async => _customClientFor!(
      provider.toInferenceProvider(),
      model: provider.defaultModelId,
    ),
    close: true,
    missingSetup: () => 'Save the provider again',
  );

  /// Tests a built-in paid provider's saved key (#508): an authenticated
  /// model list, which uses no quota.
  Future<bool> testPaid(PaidProvider provider) => _test(
    provider.id,
    provider.name,
    () async => _paidClientFor!(provider),
    close: true,
    missingSetup: () => 'Save the key again',
  );

  Future<bool> _test(
    String id,
    String name,
    Future<ChatClient> Function() build, {
    required bool close,
    required String Function() missingSetup,
  }) async {
    _tested[id] = ProviderKeyStatus.testing;
    _messages.remove(id);
    _notify();
    ChatClient? client;
    try {
      client = await build();
      final accepted = await client.testConnection();
      _tested[id] = accepted
          ? ProviderKeyStatus.ready
          : ProviderKeyStatus.rejected;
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
    ...paidProviderIds,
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
    final existing = id == null
        ? null
        : _customs.where((p) => p.id == id).firstOrNull;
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
    await _chooseIfNoneReady(provider.id);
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
    final client = build(
      provider,
      readKey: typedKey.isNotEmpty || id == null
          ? () async => typedKey
          : _keyStore.keyReaderFor(id),
    );
    try {
      final models = await client.listModels();
      if (models.isEmpty) {
        return (
          models: const <String>[],
          error: 'The server listed no models. Type the model IDs instead.',
        );
      }
      return (models: [for (final model in models) model.id], error: null);
    } on InferenceException catch (error) {
      return (
        models: const <String>[],
        error: error.code == InferenceException.keyMissing
            ? 'Paste the key first, or turn off "Needs a key"'
            : '${error.message}. You can type the model IDs instead.',
      );
    } catch (_) {
      return (
        models: const <String>[],
        error:
            'The model list could not be read. Type the model IDs '
            'instead.',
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
