import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'local_database.dart';

/// Small values the app keeps on the device so it can show something while
/// offline: a pending turn, crash reports and the model list. None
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
