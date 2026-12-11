import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'campaigns/campaign_store.dart';
import 'local_database.dart';

/// Small values the app keeps on the device so it can show something while
/// offline: the campaign list, conversation history and a pending turn. None
/// of it is secret, so it lives in the local database.
abstract interface class LocalCacheStore {
  /// The cache on [database].
  factory LocalCacheStore.forDevice({required LocalDatabaseApi database}) =>
      DatabaseCacheStore(database);

  Future<String?> read(String key);

  Future<void> write(String key, String value);
}

/// Keeps cached values in the local database's settings table.
class DatabaseCacheStore implements LocalCacheStore {
  DatabaseCacheStore(this._database);

  final LocalDatabaseApi _database;

  @override
  Future<String?> read(String key) => _database.getSetting<String>(key);

  @override
  Future<void> write(String key, String value) =>
      _database.putSetting(key, value);
}

/// Keeps cached values in secure storage. The app keeps its cache in the
/// database ([DatabaseCacheStore]); this one keeps a cache in memory-backed
/// storage for tests and tools.
class SecureStorageCacheStore implements LocalCacheStore {
  SecureStorageCacheStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
}

/// The campaigns last seen, newest first, shown when the campaign list cannot
/// be loaded.
class CampaignListCache {
  CampaignListCache(this._cache);

  static const key = 'campaign_list';

  final LocalCacheStore _cache;

  /// The cached campaigns; empty when none are cached or the cache is
  /// unreadable.
  Future<List<CampaignSummary>> load() async {
    try {
      final raw = await _cache.read(key);
      if (raw == null) return const [];
      return [
        for (final item in jsonDecode(raw) as List<dynamic>)
          CampaignSummary.fromJson(item as Map<String, dynamic>),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Replaces the cached list with [campaigns].
  Future<void> save(List<CampaignSummary> campaigns) => _cache.write(
      key, jsonEncode([for (final campaign in campaigns) campaign.toJson()]));

  /// Puts [campaign] at the top of the cached list. A cache that cannot be
  /// written is ignored: the campaign itself is already saved.
  Future<void> remember(CampaignSummary campaign) async {
    try {
      final campaigns = await load();
      await save([
        campaign,
        for (final item in campaigns)
          if (item.id != campaign.id) item,
      ]);
    } catch (_) {/* The list is only a cache. */}
  }

  /// Takes campaign [campaignId] off the cached list. A cache that cannot
  /// be written is ignored: the list is only a cache.
  Future<void> forget(String campaignId) async {
    try {
      final campaigns = await load();
      await save([
        for (final item in campaigns)
          if (item.id != campaignId) item,
      ]);
    } catch (_) {/* The list is only a cache. */}
  }
}
