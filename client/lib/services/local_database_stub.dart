import 'local_database_api.dart';

/// The web build's stand-in: no storage.
class LocalDatabase implements LocalDatabaseApi {
  const LocalDatabase._();

  static Future<LocalDatabase> open() async => const LocalDatabase._();

  @override
  Future<void> close() async {}

  @override
  Future<void> put(
      String table, String id, Map<String, dynamic> payload) async {}

  @override
  Future<List<Map<String, dynamic>>> list(String table) async => [];

  @override
  Future<Map<String, dynamic>?> get(String table, String id) async => null;

  @override
  Future<List<Map<String, dynamic>>> listCampaignItems(
          String table, String campaignId) async =>
      [];

  @override
  Future<void> putSetting(String key, Object value) async {}

  @override
  Future<T?> getSetting<T>(String key) async => null;

  @override
  Future<void> restoreCampaignTo(String campaignId, int sequence) async {}

  @override
  Future<void> applyChanges(LocalChanges changes) async {}
}
