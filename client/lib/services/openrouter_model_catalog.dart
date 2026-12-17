import 'dart:convert';

import 'local_cache.dart';
import 'inference_client.dart';
import 'openrouter_models.dart';

/// OpenRouter's model list for the model picker, fetched with the player's
/// key and kept on the device so the picker opens without waiting (#324).
///
/// Offline builds have no catalog: they make no network requests.
class OpenRouterModelCatalog {
  OpenRouterModelCatalog({
    required ChatClient client,
    required LocalCacheStore cache,
    DateTime Function() now = DateTime.now,
  }) : _client = client,
       _cache = cache,
       _now = now;

  /// Where the list is kept in the device cache.
  static const cacheKey = 'openrouter_models';

  final ChatClient _client;
  final LocalCacheStore _cache;
  final DateTime Function() _now;

  /// The list kept on the device, or null when none is kept or it cannot be
  /// read.
  Future<OpenRouterModelList?> cached() async {
    try {
      final raw = await _cache.read(cacheKey);
      if (raw == null) return null;
      return OpenRouterModelList.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  /// Fetches the list from OpenRouter and keeps it on the device. Throws an
  /// [InferenceException] when it cannot be fetched, with
  /// [InferenceException.keyMissing] when no key is saved.
  Future<OpenRouterModelList> refresh() async {
    final list = OpenRouterModelList(
      models: await _client.listModels(),
      fetchedAt: _now(),
    );
    try {
      await _cache.write(cacheKey, jsonEncode(list.toJson()));
    } catch (_) {
      /* The list is only a cache: show it anyway. */
    }
    return list;
  }

  /// The kept list, or a fresh one when none is kept.
  Future<OpenRouterModelList> load() async => await cached() ?? await refresh();
}
