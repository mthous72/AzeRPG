/// Custom OpenAI-compatible providers the player adds (#447, epic #449),
/// such as a local Ollama or LM Studio server, or a provider the bundled
/// catalog does not list yet.
///
/// A definition (name, base URL, whether it needs a key, model IDs) is user
/// data: it is kept in the app's database under [CustomProviderStore.key]
/// and travels in exports. Its key, when it has one, is in secure storage
/// with the other providers' keys (#444) and is never exported.
library;

import 'campaign_prompt_settings.dart' show defaultModel;
import 'inference_provider.dart';
import 'local_repositories.dart';
import 'provider_catalog.dart';

/// One custom provider.
class CustomProvider {
  const CustomProvider({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.needsKey,
    required this.models,
  });

  /// Every custom provider's ID starts with this. The bundled catalog's IDs
  /// never do, so the two cannot collide.
  static const idPrefix = CatalogProvider.customIdPrefix;

  /// The longest name kept.
  static const maxNameLength = 60;

  /// The most model IDs kept for one provider.
  static const maxModels = 200;

  /// What a model ID may hold, as the catalog's: printable ASCII, no spaces.
  static final modelIdPattern = RegExp(r'^[\x21-\x7e]{1,128}$');

  /// Starts with [idPrefix] and matches [InferenceProvider.idPattern].
  final String id;
  final String name;

  /// The OpenAI-compatible API root, checked by [CustomProviderUrl.check],
  /// with no trailing slash.
  final String baseUrl;

  /// Whether requests carry a key. A local server often needs none; then no
  /// `Authorization` header is sent and no key is asked for (#446's "no
  /// key" checks pass).
  final bool needsKey;

  /// The model IDs the player saved, the first being the default.
  final List<String> models;

  /// Whether [id] can be a custom provider's ID.
  static bool isCustomId(String id) =>
      id.startsWith(idPrefix) && InferenceProvider.idPattern.hasMatch(id);

  /// The model asked when a choice names none: the first saved model.
  String get defaultModelId => models.isEmpty ? defaultModel : models.first;

  /// The description the one chat client (ADR-014) uses. Its key is tested
  /// with `GET /models`, falling back to a one-token request; usage is asked
  /// for with `stream_options`; no cost is read.
  InferenceProvider toInferenceProvider() => InferenceProvider(
        id: id,
        name: name,
        baseUrl: baseUrl,
        keyCheck: KeyCheck.modelListOrTinyRequest,
        needsKey: needsKey,
      );

  CustomProvider copyWith({
    String? name,
    String? baseUrl,
    bool? needsKey,
    List<String>? models,
  }) =>
      CustomProvider(
        id: id,
        name: name ?? this.name,
        baseUrl: baseUrl ?? this.baseUrl,
        needsKey: needsKey ?? this.needsKey,
        models: models ?? this.models,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'base_url': baseUrl,
        'needs_key': needsKey,
        'models': models,
      };

  /// The provider in [json], or null when any part of it is not valid: a
  /// damaged or hand-edited entry is dropped, never trusted.
  static CustomProvider? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final url = json['base_url'];
    final needsKey = json['needs_key'];
    final models = json['models'];
    if (id is! String || !isCustomId(id)) return null;
    if (name is! String || needsKey is! bool || models is! List) return null;
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > maxNameLength) return null;
    if (url is! String) return null;
    final checked = CustomProviderUrl.check(url);
    if (checked.error != null) return null;
    final ids = <String>[];
    for (final model in models) {
      if (model is! String || !modelIdPattern.hasMatch(model)) return null;
      if (!ids.contains(model)) ids.add(model);
    }
    if (ids.length > maxModels) return null;
    return CustomProvider(
      id: id,
      name: trimmedName,
      baseUrl: checked.url!,
      needsKey: needsKey,
      models: List.unmodifiable(ids),
    );
  }

  /// The model IDs in [text], one per line or separated by commas, without
  /// repeats. Throws a [FormatException] naming the first bad one.
  static List<String> parseModels(String text) {
    final ids = <String>[];
    for (final part in text.split(RegExp(r'[\n,]'))) {
      final id = part.trim();
      if (id.isEmpty) continue;
      if (!modelIdPattern.hasMatch(id)) {
        throw FormatException('"$id" is not a model ID');
      }
      if (!ids.contains(id)) ids.add(id);
    }
    if (ids.length > maxModels) {
      throw const FormatException('Too many models (at most $maxModels)');
    }
    return ids;
  }

  /// A new ID for a provider called [name]: `custom-` and the name in
  /// lower-case letters, digits and `-`, with a number added when [taken]
  /// (custom and catalog IDs) already has it.
  static String newId(String name, Iterable<String> taken) {
    final used = taken.toSet();
    var slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.isEmpty) slug = 'provider';
    // Room for the prefix and a "-NN" suffix within the 64-character ID.
    const room = 64 - idPrefix.length - 4;
    if (slug.length > room) {
      slug = slug.substring(0, room).replaceAll(RegExp(r'-+$'), '');
    }
    final base = '$idPrefix$slug';
    if (!used.contains(base)) return base;
    for (var n = 2;; n++) {
      final id = '$base-$n';
      if (!used.contains(id)) return id;
    }
  }
}

/// A checked base URL.
class CustomProviderUrl {
  const CustomProviderUrl._({this.url, this.error, this.warning});

  /// The URL with no trailing slash; null when it is not valid.
  final String? url;

  /// Why the URL cannot be used, in words a player can act on.
  final String? error;

  /// Set when the URL is plain `http` to another machine: the key and the
  /// story travel unencrypted. A warning only; the URL can be saved.
  final String? warning;

  static const cleartextWarning =
      'This address uses plain http to another machine, so your key and '
      'your story travel unencrypted. Use it only on a network you trust, '
      'or use https.';

  /// Checks [text]: http or https, a host, no user name or password in the
  /// URL (a key goes in the key field), no query or fragment.
  static CustomProviderUrl check(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const CustomProviderUrl._(error: 'Enter the base URL');
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        trimmed.contains(RegExp(r'\s')) ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return const CustomProviderUrl._(
          error: 'Enter an http:// or https:// address, such as '
              'http://localhost:11434/v1');
    }
    if (uri.userInfo.isNotEmpty) {
      return const CustomProviderUrl._(
          error: 'Leave the user name and password out of the address. Put '
              'a key in the key field.');
    }
    if (uri.hasQuery || uri.hasFragment) {
      return const CustomProviderUrl._(
          error: 'Leave ? and # parts out of the address');
    }
    final url = trimmed.replaceAll(RegExp(r'/+$'), '');
    return CustomProviderUrl._(
      url: url,
      warning: uri.scheme == 'http' && !isThisDevice(uri.host)
          ? cleartextWarning
          : null,
    );
  }

  /// Whether [host] is this device: `localhost`, `127.x.x.x` or `::1`.
  static bool isThisDevice(String host) {
    final lower = host.toLowerCase();
    return lower == 'localhost' ||
        lower.endsWith('.localhost') ||
        lower == '::1' ||
        lower == '[::1]' ||
        RegExp(r'^127\.\d{1,3}\.\d{1,3}\.\d{1,3}$').hasMatch(lower);
  }
}

/// The custom providers, in the app's database.
class CustomProviderStore {
  const CustomProviderStore(this._settings);

  final SettingsRepository _settings;

  /// The setting that holds them: `{"providers": [...]}`. Exports carry it
  /// (portable-bundle.md).
  static const key = 'custom_inference_providers';

  /// The saved providers, in the order they were added. A damaged entry is
  /// dropped.
  Future<List<CustomProvider>> load() async =>
      parse(await _settings.read<Map<String, dynamic>>(key));

  /// The providers in a stored [value], damaged entries and repeated IDs
  /// dropped.
  static List<CustomProvider> parse(Object? value) {
    final list = value is Map ? value['providers'] : null;
    if (list is! List) return const [];
    final providers = <CustomProvider>[];
    for (final item in list) {
      final provider = CustomProvider.tryParse(item);
      if (provider != null && providers.every((p) => p.id != provider.id)) {
        providers.add(provider);
      }
    }
    return providers;
  }

  /// [providers] as stored.
  static Map<String, dynamic> encode(List<CustomProvider> providers) => {
        'providers': [for (final provider in providers) provider.toJson()],
      };

  /// Saves [provider], replacing the one with its ID.
  Future<void> save(CustomProvider provider) async {
    final providers = await load();
    final index = providers.indexWhere((p) => p.id == provider.id);
    final updated = [...providers];
    if (index < 0) {
      updated.add(provider);
    } else {
      updated[index] = provider;
    }
    await _settings.save(key, encode(updated));
  }

  /// Removes the provider with [id]. Its key is the caller's to delete.
  Future<void> remove(String id) async {
    final providers = await load();
    await _settings.save(
        key,
        encode([
          for (final p in providers)
            if (p.id != id) p
        ]));
  }
}
