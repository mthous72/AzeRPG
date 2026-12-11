import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'inference_provider.dart';
import 'provider_catalog.dart';

/// The players' API keys, one per provider ID (#444, ADR-014), in platform
/// secure storage.
///
/// A key is read only when a request is sent, through [keyReaderFor], which
/// reads that one provider's key. A provider's extra setup values, such as
/// Cloudflare's account ID, are kept next to its key. They are not secret,
/// but they belong to the key.
///
/// The OpenRouter methods are the same calls for [openRouterId], kept for
/// the OpenRouter settings page and the play screen.
abstract class SecureKeyStore {
  /// The ID of OpenRouter, whose key was the only one before #444.
  static const openRouterId = 'openrouter';

  /// Saves [key] for [providerId], replacing any key saved for it. The key is
  /// trimmed; a blank key is refused.
  Future<void> writeProviderKey(String providerId, String key);

  /// The key saved for [providerId], or null.
  Future<String?> readProviderKey(String providerId);

  /// Deletes [providerId]'s key and its setup values. Other providers' keys
  /// are left alone.
  Future<void> deleteProviderKey(String providerId);

  /// Which of [providerIds] have a saved key. The keys themselves are not
  /// read.
  Future<Set<String>> providersWithKeys(Iterable<String> providerIds);

  /// Saves [providerId]'s setup values, such as `{account_id: ...}`,
  /// replacing the ones saved before. An empty map deletes them. Names must
  /// match [CatalogProvider.setupFieldPattern] and values
  /// [CatalogProvider.setupValuePattern], as the catalog checks them.
  Future<void> writeProviderSetup(String providerId, Map<String, String> setup);

  /// [providerId]'s setup values; empty when none are saved.
  Future<Map<String, String>> readProviderSetup(String providerId);

  /// Reads [providerId]'s key, and no other, at request time. This is what
  /// an [InferenceClient] for that provider is given.
  Future<String?> Function() keyReaderFor(String providerId) {
    checkProviderId(providerId);
    return () => readProviderKey(providerId);
  }

  Future<void> writeOpenRouterKey(String key) =>
      writeProviderKey(openRouterId, key);

  Future<String?> readOpenRouterKey() => readProviderKey(openRouterId);

  Future<void> deleteOpenRouterKey() => deleteProviderKey(openRouterId);

  /// Throws an [ArgumentError] unless [providerId] is a provider ID.
  static void checkProviderId(String providerId) {
    if (!InferenceProvider.idPattern.hasMatch(providerId)) {
      throw ArgumentError.value(providerId, 'providerId', 'Not a provider ID');
    }
  }

  /// [key] trimmed. Throws an [ArgumentError] when it is blank. The key is
  /// never put in the error.
  static String normalizeKey(String key) {
    final normalized = key.trim();
    if (normalized.isEmpty) {
      throw ArgumentError('An API key cannot be empty', 'key');
    }
    return normalized;
  }

  /// [setup] with its values trimmed. Throws an [ArgumentError] for a bad
  /// name or value.
  static Map<String, String> normalizeSetup(Map<String, String> setup) {
    final normalized = <String, String>{};
    for (final MapEntry(:key, :value) in setup.entries) {
      if (!CatalogProvider.setupFieldPattern.hasMatch(key)) {
        throw ArgumentError.value(key, 'setup', 'Not a setup field');
      }
      final trimmed = value.trim();
      if (!CatalogProvider.setupValuePattern.hasMatch(trimmed)) {
        throw ArgumentError.value(trimmed, key, 'Not valid');
      }
      normalized[key] = trimmed;
    }
    return normalized;
  }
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

/// The [SecureKeyStore] in platform secure storage.
///
/// Storage names, which must not change:
/// - OpenRouter's key stays at `openrouter_api_key`, its name before #444,
///   so a key saved by an older version is read as it is, with no migration
///   (#389 was a lost OpenRouter key);
/// - every other provider's key is at `provider_api_key_<id>`;
/// - a provider's setup values are JSON at `provider_setup_<id>`.
class FlutterSecureKeyStore extends SecureKeyStore {
  FlutterSecureKeyStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  /// Where [providerId]'s key is stored.
  static String keyName(String providerId) {
    SecureKeyStore.checkProviderId(providerId);
    return providerId == SecureKeyStore.openRouterId
        ? 'openrouter_api_key'
        : 'provider_api_key_$providerId';
  }

  /// Where [providerId]'s setup values are stored.
  static String setupName(String providerId) {
    SecureKeyStore.checkProviderId(providerId);
    return 'provider_setup_$providerId';
  }

  @override
  Future<void> writeProviderKey(String providerId, String key) async {
    final name = keyName(providerId);
    await _storage.write(key: name, value: SecureKeyStore.normalizeKey(key));
  }

  @override
  Future<String?> readProviderKey(String providerId) =>
      _storage.read(key: keyName(providerId));

  @override
  Future<void> deleteProviderKey(String providerId) async {
    await _storage.delete(key: keyName(providerId));
    await _storage.delete(key: setupName(providerId));
  }

  @override
  Future<Set<String>> providersWithKeys(Iterable<String> providerIds) async {
    final found = <String>{};
    for (final id in providerIds) {
      if (await _storage.containsKey(key: keyName(id))) found.add(id);
    }
    return found;
  }

  @override
  Future<void> writeProviderSetup(
      String providerId, Map<String, String> setup) async {
    final name = setupName(providerId);
    final normalized = SecureKeyStore.normalizeSetup(setup);
    if (normalized.isEmpty) {
      await _storage.delete(key: name);
    } else {
      await _storage.write(key: name, value: jsonEncode(normalized));
    }
  }

  @override
  Future<Map<String, String>> readProviderSetup(String providerId) async {
    final stored = await _storage.read(key: setupName(providerId));
    if (stored == null) return {};
    try {
      final decoded = jsonDecode(stored);
      if (decoded is! Map) return {};
      // Saved values were checked when written; a damaged entry is dropped
      // rather than trusted, and the provider then asks for it again.
      return SecureKeyStore.normalizeSetup(
          {for (final e in decoded.entries) '${e.key}': '${e.value}'});
    } on FormatException {
      return {};
    } on ArgumentError {
      return {};
    }
  }
}
