import 'dart:convert';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'campaign_setting_keys.dart';
import 'campaigns/player_switch.dart';
import '../engine/engine.dart' show LocationSource;
import 'engine_state_store.dart' show EngineStateStore;
import 'local_database_api.dart';
import 'local_database_io.dart' show LocalDatabase;
import 'snapshot_chain.dart';

/// Rolls a campaign's rows back to a turn, in one transaction. The rules are
/// the contract `MemoryDatabase`, the tests' double, restores over maps; the
/// contract test (test/database_contract_test.dart) runs every rule on both
/// (#582).
abstract final class CampaignRestorer {
  static Future<void> restore(
    Database database,
    String campaignId,
    int sequence,
  ) async {
    await database.transaction((txn) async {
      // The snapshot kept, rebuilt from the later ones when it keeps only
      // its changes (#564).
      final kept = wholeSnapshotAt([
        for (final row in await txn.query(
          'snapshots',
          columns: ['payload'],
          where:
              "campaign_id = ? AND json_extract(payload, '\$.sequence') >= ?",
          whereArgs: [campaignId, sequence],
        ))
          jsonDecode(row['payload']! as String) as Map<String, dynamic>,
      ], sequence);
      // A row of another campaign is skipped (#556).
      final state = SnapshotState.restoring(
        kept ?? (sequence == 0 ? await _startState(txn, campaignId) : null),
        campaignId,
      );
      // The house rules and engine rules put back (#670), read before the
      // latest snapshot is removed.
      var campaign = await _restoredCampaign(txn, campaignId, state);
      // A switch of the player's character made after this turn is taken
      // back (#1330).
      var mechanicalStates = state.mechanicalStates;
      final saved =
          campaign ??
          await txn
              .query(
                'campaigns',
                columns: ['payload'],
                where: 'id = ?',
                whereArgs: [campaignId],
              )
              .then(
                (rows) => rows.isEmpty
                    ? null
                    : jsonDecode(rows.single['payload']! as String)
                          as Map<String, dynamic>,
              );
      if (saved != null && playerSwitches(saved).isNotEmpty) {
        final switched = restoredPlayerSwitches(
          saved,
          sequence,
          mechanicalStates,
        );
        campaign = switched.campaign;
        mechanicalStates = switched.mechanicalStates;
      }
      for (final table in ['turns', 'snapshots']) {
        await txn.delete(
          table,
          where: "campaign_id = ? AND json_extract(payload, '\$.sequence') > ?",
          whereArgs: [campaignId, sequence],
        );
      }
      // The kept snapshot is now the latest, which keeps its state whole.
      if (kept case {'id': final String id}) {
        await txn.insert(
          'snapshots',
          LocalDatabase.rowFor(id, kept),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      // The recap described the removed turns.
      await txn.delete(
        'recaps',
        where: 'campaign_id = ?',
        whereArgs: [campaignId],
      );
      // A summary that covers removed turns gives way to an earlier one.
      final summaries = await txn.query(
        EngineTables.storySummaries,
        columns: ['payload'],
        where: 'campaign_id = ?',
        whereArgs: [campaignId],
      );
      await txn.delete(
        EngineTables.storySummaries,
        where: 'campaign_id = ?',
        whereArgs: [campaignId],
      );
      for (final row in summaries) {
        final kept = EngineStateStore.restoredStorySummary(
          jsonDecode(row['payload']! as String) as Map<String, dynamic>,
          sequence,
        );
        if (kept == null) continue;
        await txn.insert(
          EngineTables.storySummaries,
          LocalDatabase.rowFor(kept['id'] as String, kept),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.delete(
        EngineTables.journalEntries,
        where:
            "campaign_id = ? AND json_extract(payload, '\$.turn_id') "
            'NOT IN (SELECT id FROM turns WHERE campaign_id = ?)',
        whereArgs: [campaignId, campaignId],
      );
      await txn.delete(
        EngineTables.outlines,
        where: "campaign_id = ? AND json_extract(payload, '\$.version') > ?",
        whereArgs: [campaignId, state.outlineVersion],
      );
      for (final table in [
        EngineTables.npcStates,
        EngineTables.mechanicalStates,
      ]) {
        await txn.delete(
          table,
          where: 'campaign_id = ?',
          whereArgs: [campaignId],
        );
      }
      // Lore is kept, and the player's pins on the facts put back (#554).
      final liveFacts = [
        for (final row in await txn.query(
          EngineTables.campaignFacts,
          columns: ['payload'],
          where: 'campaign_id = ?',
          whereArgs: [campaignId],
        ))
          jsonDecode(row['payload']! as String) as Map<String, dynamic>,
      ];
      await txn.delete(
        EngineTables.campaignFacts,
        where: "campaign_id = ? AND json_extract(payload, '\$.lore') IS NULL",
        whereArgs: [campaignId],
      );
      // Only places from play roll back; the rest are kept as they are.
      await txn.delete(
        EngineTables.locations,
        where: "campaign_id = ? AND json_extract(payload, '\$.location.source') = ?",
        whereArgs: [campaignId, LocationSource.play],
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
          await txn.insert(
            table,
            LocalDatabase.rowFor(row['id'] as String, row),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      // A kept place may point at one the restore removed.
      final places = await txn.query(
        EngineTables.locations,
        columns: ['payload'],
        where: 'campaign_id = ?',
        whereArgs: [campaignId],
      );
      for (final row in LocationRows.repairedAfterRestore([
        for (final place in places)
          jsonDecode(place['payload']! as String) as Map<String, dynamic>,
      ])) {
        await txn.insert(
          row.table,
          LocalDatabase.rowFor(row.id, row.payload),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (campaign != null) {
        await txn.insert(
          'campaigns',
          LocalDatabase.rowFor(campaignId, campaign),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      // The history and pending turn described the removed turns (#555).
      for (final key in CampaignSettingKeys.clearedBy(
        CampaignKeyOperation.restore,
        campaignId,
      )) {
        await txn.delete('settings', where: 'key = ?', whereArgs: [key]);
      }
    });
  }

  /// The campaign row a restore to [state] writes back, or null when it
  /// stays as it is (see [SnapshotState.campaignAfterRestore], #670). Only
  /// the latest snapshot's house rules and engine rules are read, not its
  /// whole state.
  static Future<Map<String, dynamic>?> _restoredCampaign(
    Transaction txn,
    String campaignId,
    SnapshotState state,
  ) async {
    if (state.houseRules == null && state.engineRules == null) return null;
    final rows = await txn.query(
      'campaigns',
      columns: ['payload'],
      where: 'id = ?',
      whereArgs: [campaignId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final latest = await txn.query(
      'snapshots',
      columns: [
        "json_type(payload, '\$.state') AS state_type",
        "json_extract(payload, '\$.state.house_rules') AS house_rules",
        "json_extract(payload, '\$.state.engine_rules') AS engine_rules",
      ],
      where: 'campaign_id = ?',
      whereArgs: [campaignId],
      orderBy: "json_extract(payload, '\$.sequence') DESC",
      limit: 1,
    );
    return state.campaignAfterRestore(
      jsonDecode(rows.single['payload']! as String) as Map<String, dynamic>,
      latestState: latest.isEmpty || latest.single['state_type'] != 'object'
          ? null
          : {
              'house_rules': latest.single['house_rules'],
              // An object is extracted as its JSON text.
              'engine_rules': switch (latest.single['engine_rules']) {
                final String text => jsonDecode(text),
                _ => null,
              },
            },
    );
  }

  /// The campaign's [CampaignStartState], when it was saved before its
  /// current first turn (#546).
  static Future<Map<String, dynamic>?> _startState(
    Transaction txn,
    String campaignId,
  ) async {
    final setting = await txn.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [CampaignStartState.key(campaignId)],
      limit: 1,
    );
    if (setting.isEmpty) return null;
    final first = await txn.query(
      'turns',
      columns: ['id'],
      where: "campaign_id = ? AND json_extract(payload, '\$.sequence') = 1",
      whereArgs: [campaignId],
      limit: 1,
    );
    return CampaignStartState.matching(
      jsonDecode(setting.single['value']! as String),
      first.isEmpty ? null : first.single['id'],
    );
  }
}
