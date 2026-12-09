/// What every local database offers, so the native database and the web
/// stub cannot drift apart.
abstract interface class LocalDatabaseApi {
  Future<void> close();

  Future<void> put(String table, String id, Map<String, dynamic> payload);

  Future<List<Map<String, dynamic>>> list(String table);

  Future<List<Map<String, dynamic>>> listCampaignItems(
      String table, String campaignId);

  Future<void> putSetting(String key, Object value);

  Future<T?> getSetting<T>(String key);

  Future<void> restoreCampaignTo(String campaignId, int sequence);
}
