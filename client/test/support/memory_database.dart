import 'dart:convert';

import 'package:azerpg_client/services/campaign_setting_keys.dart';
import 'package:azerpg_client/services/campaigns/player_switch.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/snapshot_chain.dart';

/// An in-memory [LocalDatabaseApi]: a second "device" for export and import
/// tests. Payloads are copied through JSON, as the real database stores
/// them.
///
/// Its restore, [listCampaignFields] and [campaignIdsOf] repeat the device
/// database's SQL over maps. `database_contract_test.dart` runs both on the
/// same cases (#582): change one, and that test says whether the other
/// still matches.
class MemoryDatabase implements LocalDatabaseApi {
  final tables = <String, Map<String, Map<String, dynamic>>>{};
  final settings = <String, Object?>{};

  /// When each row was last written, by table and ID, as the real
  /// database's `updated_at` (#547). Rows put into [tables] directly have
  /// none, and read as written at the epoch.
  final updatedAt = <String, Map<String, DateTime>>{};

  /// The time each write is stamped with; tests set it to order writes.
  DateTime Function() clock = DateTime.now;

  /// Makes the next [applyChanges] fail, as a full disk would.
  bool failNextChanges = false;

  /// Makes the next [restoreCampaignTo] fail before it changes anything.
  bool failNextRestore = false;

  static T _copy<T>(T value) => jsonDecode(jsonEncode(value)) as T;

  @override
  Future<void> close() async {}

  @override
  Future<void> put(
    String table,
    String id,
    Map<String, dynamic> payload,
  ) async {
    (tables[table] ??= {})[id] = _copy(payload);
    (updatedAt[table] ??= {})[id] = clock().toUtc();
  }

  DateTime _stamp(String table, String id) =>
      updatedAt[table]?[id] ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  @override
  Future<Map<String, CampaignActivity>> campaignActivity() async {
    final turns = <String, CampaignActivity>{};
    for (final MapEntry(key: id, value: row)
        in (tables['turns'] ?? const {}).entries) {
      final campaignId = row['campaign_id'];
      if (campaignId is! String) continue;
      final stamp = _stamp('turns', id);
      turns[campaignId] = switch (turns[campaignId]) {
        final seen? => (
          lastPlayed: stamp.isAfter(seen.lastPlayed) ? stamp : seen.lastPlayed,
          turnCount: seen.turnCount + 1,
        ),
        null => (lastPlayed: stamp, turnCount: 1),
      };
    }
    return {
      for (final id in (tables['campaigns'] ?? const {}).keys)
        id: turns[id] ?? (lastPlayed: _stamp('campaigns', id), turnCount: 0),
    };
  }

  @override
  Future<List<Map<String, dynamic>>> list(String table) async => [
    for (final row in (tables[table] ?? const {}).values) _copy(row),
  ];

  @override
  Future<Map<String, dynamic>?> get(String table, String id) async =>
      switch (tables[table]?[id]) {
        final row? => _copy(row),
        null => null,
      };

  @override
  Future<List<Map<String, dynamic>>> listCampaignItems(
    String table,
    String campaignId,
  ) async {
    // Only the campaign's rows are copied, as the real database reads only
    // them: a test that counts reads (#557) sees no other campaign's.
    final rows = [
      for (final row in (tables[table] ?? const {}).values)
        if (row['campaign_id'] == campaignId) _copy(row),
    ];
    rows.sort(
      (a, b) => ((a['sequence'] as int?) ?? 0).compareTo(
        (b['sequence'] as int?) ?? 0,
      ),
    );
    return rows;
  }

  @override
  Future<List<Map<String, dynamic>>> listCampaignFields(
    String table,
    String campaignId,
    List<String> fields,
  ) async {
    checkFieldNames(fields);
    // Only the fields are copied, as the real database reads only them: a
    // test with large snapshots (#552) does not copy every engine state.
    final rows =
        [
          for (final row in (tables[table] ?? const {}).values)
            if (row['campaign_id'] == campaignId) row,
        ]..sort(
          (a, b) => ((a['sequence'] as int?) ?? 0).compareTo(
            (b['sequence'] as int?) ?? 0,
          ),
        );
    return [
      for (final row in rows)
        _copy({
          for (final field in fields)
            if (row.containsKey(field)) field: row[field],
        }),
    ];
  }

  /// The batches of IDs each [campaignIdsOf] call looked up, by table, as
  /// the real database queries them ([idBatches]).
  final idLookups = <({String table, List<String> ids})>[];

  @override
  Future<Map<String, String>> campaignIdsOf(
    String table,
    Iterable<String> ids,
  ) async {
    final owners = <String, String>{};
    for (final batch in idBatches(ids)) {
      idLookups.add((table: table, ids: batch));
      for (final id in batch) {
        if (tables[table]?[id]?['campaign_id'] case final String campaignId) {
          owners[id] = campaignId;
        }
      }
    }
    return owners;
  }

  @override
  Future<void> putSetting(String key, Object value) async =>
      settings[key] = _copy(value);

  @override
  Future<T?> getSetting<T>(String key) async => _copy(settings[key]) as T?;

  @override
  Future<void> restoreCampaignTo(String campaignId, int sequence) async {
    if (failNextRestore) {
      failNextRestore = false;
      throw StateError('disk full');
    }
    bool inCampaign(Map<String, dynamic> row) =>
        row['campaign_id'] == campaignId;
    // Rebuilt from the later snapshots when it keeps only its changes
    // (#564).
    final kept = wholeSnapshotAt([
      for (final row in (tables['snapshots'] ?? const {}).values)
        if (inCampaign(row) && (row['sequence'] as int) >= sequence) _copy(row),
    ], sequence);
    final state = SnapshotState.restoring(
      kept ??
          (sequence == 0
              ? CampaignStartState.matching(
                  _copy(settings[CampaignStartState.key(campaignId)]),
                  (tables['turns'] ?? const {}).values
                      .where((row) => inCampaign(row) && row['sequence'] == 1)
                      .firstOrNull?['id'],
                )
              : null),
      campaignId,
    );
    // The house rules and engine rules put back (#670), read before the
    // latest snapshot is removed.
    final latest = (tables['snapshots'] ?? const {}).values
        .where(inCampaign)
        .fold<Map<String, dynamic>?>(
          null,
          (last, row) =>
              last == null ||
                  (row['sequence'] as int) > (last['sequence'] as int)
              ? row
              : last,
        );
    final campaign = state.campaignAfterRestore(
      await get('campaigns', campaignId),
      latestState: latest?['state'],
    );
    // A switch of the player's character made after this turn is taken back
    // (#1330).
    var mechanicalStates = state.mechanicalStates;
    var saved = campaign ?? await get('campaigns', campaignId);
    if (saved != null && playerSwitches(saved).isNotEmpty) {
      final switched = restoredPlayerSwitches(
        saved,
        sequence,
        mechanicalStates,
      );
      saved = switched.campaign;
      mechanicalStates = switched.mechanicalStates;
    }
    if (saved != null) await put('campaigns', campaignId, saved);
    for (final table in ['turns', 'snapshots']) {
      tables[table]?.removeWhere(
        (_, row) => inCampaign(row) && (row['sequence'] as int) > sequence,
      );
    }
    // The kept snapshot is now the latest, which keeps its state whole.
    if (kept case {'id': final String id}) await put('snapshots', id, kept);
    tables['recaps']?.remove(campaignId);
    // A summary that covers removed turns gives way to an earlier one.
    final summaries = tables[EngineTables.storySummaries];
    for (final MapEntry(:key, value: row) in [...?summaries?.entries]) {
      if (!inCampaign(row)) continue;
      final kept = EngineStateStore.restoredStorySummary(row, sequence);
      if (kept == null) {
        summaries!.remove(key);
      } else {
        summaries![key] = kept;
      }
    }
    final turnIds = {
      for (final row in (tables['turns'] ?? const {}).values)
        if (inCampaign(row)) row['id'],
    };
    tables[EngineTables.journalEntries]?.removeWhere(
      (_, row) => inCampaign(row) && !turnIds.contains(row['turn_id']),
    );
    tables[EngineTables.outlines]?.removeWhere(
      (_, row) =>
          inCampaign(row) && (row['version'] as int) > state.outlineVersion,
    );
    for (final table in [
      EngineTables.npcStates,
      EngineTables.mechanicalStates,
    ]) {
      tables[table]?.removeWhere((_, row) => inCampaign(row));
    }
    final liveFacts = [
      for (final row in (tables[EngineTables.campaignFacts] ?? const {}).values)
        if (inCampaign(row)) _copy(row),
    ];
    tables[EngineTables.campaignFacts]?.removeWhere(
      (_, row) => inCampaign(row) && CampaignFactRows.rollsBack(row),
    );
    tables[EngineTables.locations]?.removeWhere(
      (_, row) => inCampaign(row) && LocationRows.rollsBack(row),
    );
    for (final (table, rows) in [
      (EngineTables.outlines, state.outlines),
      (EngineTables.npcStates, state.npcStates),
      (EngineTables.mechanicalStates, mechanicalStates),
      (
        EngineTables.campaignFacts,
        CampaignFactRows.restored(state.campaignFacts, liveFacts),
      ),
      (EngineTables.locations, state.locations),
    ]) {
      for (final row in rows) {
        await put(table, row['id'] as String, row);
      }
    }
    for (final row in LocationRows.repairedAfterRestore([
      for (final row in (tables[EngineTables.locations] ?? const {}).values)
        if (inCampaign(row)) _copy(row),
    ])) {
      await put(row.table, row.id, row.payload);
    }
    // The history and pending turn described the removed turns (#555).
    CampaignSettingKeys.clearedBy(
      CampaignKeyOperation.restore,
      campaignId,
    ).forEach(settings.remove);
  }

  @override
  Future<void> applyChanges(LocalChanges changes) async {
    if (failNextChanges) {
      failNextChanges = false;
      throw StateError('disk full');
    }
    for (final campaignId in changes.clearedCampaigns) {
      for (final table in [
        'turns',
        'snapshots',
        'recaps',
        ...EngineTables.all,
      ]) {
        tables[table]?.removeWhere(
          (_, row) => row['campaign_id'] == campaignId,
        );
      }
    }
    for (final row in changes.deletedRows) {
      tables[row.table]?.remove(row.id);
    }
    for (final row in changes.rows) {
      await put(row.table, row.id, row.payload);
    }
    for (final key in changes.deletedSettings) {
      settings.remove(key);
    }
    for (final MapEntry(:key, :value) in changes.settings.entries) {
      await putSetting(key, value);
    }
  }
}
