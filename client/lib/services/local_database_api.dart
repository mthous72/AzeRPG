/// What every local database offers, so the native database and the web
/// stub cannot drift apart.
abstract interface class LocalDatabaseApi {
  Future<void> close();

  Future<void> put(String table, String id, Map<String, dynamic> payload);

  Future<List<Map<String, dynamic>>> list(String table);

  /// The row of [table] with [id], or null when there is none.
  Future<Map<String, dynamic>?> get(String table, String id);

  Future<List<Map<String, dynamic>>> listCampaignItems(
      String table, String campaignId);

  Future<void> putSetting(String key, Object value);

  Future<T?> getSetting<T>(String key);

  Future<void> restoreCampaignTo(String campaignId, int sequence);

  /// Applies [changes] in one transaction: all of them, or none.
  Future<void> applyChanges(LocalChanges changes);
}

/// One stored row: its table, id and payload.
typedef LocalRow = ({String table, String id, Map<String, dynamic> payload});

/// Writes applied together by [LocalDatabaseApi.applyChanges].
class LocalChanges {
  const LocalChanges({
    this.clearedCampaigns = const {},
    this.rows = const [],
    this.settings = const {},
  });

  /// Campaigns whose turns, snapshots and recap are deleted first.
  final Set<String> clearedCampaigns;

  /// Rows to insert or replace, after the deletions.
  final List<LocalRow> rows;

  /// Settings to save.
  final Map<String, Object> settings;

  bool get isEmpty =>
      clearedCampaigns.isEmpty && rows.isEmpty && settings.isEmpty;
}
