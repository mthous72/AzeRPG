import 'local_database.dart';

abstract interface class CharacterRepository {
  Future<void> save(Map<String, dynamic> character);
  Future<List<Map<String, dynamic>>> list();
}

abstract interface class CampaignRepository {
  Future<void> save(Map<String, dynamic> campaign);
  Future<List<Map<String, dynamic>>> list();
}

abstract interface class SettingsRepository {
  Future<void> save(String key, Object value);
  Future<T?> read<T>(String key);
}

class LocalCharacterRepository implements CharacterRepository {
  LocalCharacterRepository(this.database);
  final LocalDatabase database;

  @override
  Future<void> save(Map<String, dynamic> character) =>
      database.put('characters', character['id'] as String, character);

  @override
  Future<List<Map<String, dynamic>>> list() => database.list('characters');
}

class LocalCampaignRepository implements CampaignRepository {
  LocalCampaignRepository(this.database);
  final LocalDatabase database;

  @override
  Future<void> save(Map<String, dynamic> campaign) =>
      database.put('campaigns', campaign['id'] as String, campaign);

  @override
  Future<List<Map<String, dynamic>>> list() => database.list('campaigns');
}

class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository(this.database);
  final LocalDatabase database;

  @override
  Future<void> save(String key, Object value) =>
      database.putSetting(key, value);

  @override
  Future<T?> read<T>(String key) => database.getSetting<T>(key);
}
