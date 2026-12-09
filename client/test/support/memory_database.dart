import 'dart:convert';

import 'package:azerpg_client/services/local_database_api.dart';

/// An in-memory [LocalDatabaseApi]: a second "device" for export and import
/// tests. Payloads are copied through JSON, as the real database stores
/// them.
class MemoryDatabase implements LocalDatabaseApi {
  final tables = <String, Map<String, Map<String, dynamic>>>{};
  final settings = <String, Object?>{};

  /// Makes the next [applyChanges] fail, as a full disk would.
  bool failNextChanges = false;

  static T _copy<T>(T value) => jsonDecode(jsonEncode(value)) as T;

  @override
  Future<void> close() async {}

  @override
  Future<void> put(
          String table, String id, Map<String, dynamic> payload) async =>
      (tables[table] ??= {})[id] = _copy(payload);

  @override
  Future<List<Map<String, dynamic>>> list(String table) async =>
      [for (final row in (tables[table] ?? const {}).values) _copy(row)];

  @override
  Future<Map<String, dynamic>?> get(String table, String id) async =>
      switch (tables[table]?[id]) {
        final row? => _copy(row),
        null => null,
      };

  @override
  Future<List<Map<String, dynamic>>> listCampaignItems(
      String table, String campaignId) async {
    final rows = [
      for (final row in await list(table))
        if (row['campaign_id'] == campaignId) row,
    ];
    rows.sort((a, b) =>
        ((a['sequence'] as int?) ?? 0).compareTo((b['sequence'] as int?) ?? 0));
    return rows;
  }

  @override
  Future<void> putSetting(String key, Object value) async =>
      settings[key] = _copy(value);

  @override
  Future<T?> getSetting<T>(String key) async => _copy(settings[key]) as T?;

  @override
  Future<void> restoreCampaignTo(String campaignId, int sequence) async {
    for (final table in ['turns', 'snapshots']) {
      tables[table]?.removeWhere((_, row) =>
          row['campaign_id'] == campaignId &&
          (row['sequence'] as int) > sequence);
    }
    tables['recaps']?.remove(campaignId);
  }

  @override
  Future<void> applyChanges(LocalChanges changes) async {
    if (failNextChanges) {
      failNextChanges = false;
      throw StateError('disk full');
    }
    for (final campaignId in changes.clearedCampaigns) {
      for (final table in ['turns', 'snapshots', 'recaps']) {
        tables[table]
            ?.removeWhere((_, row) => row['campaign_id'] == campaignId);
      }
    }
    for (final row in changes.rows) {
      await put(row.table, row.id, row.payload);
    }
    for (final MapEntry(:key, :value) in changes.settings.entries) {
      await putSetting(key, value);
    }
  }
}
