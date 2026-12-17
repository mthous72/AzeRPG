import 'dart:convert';

import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/snapshot_chain.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Every snapshot's whole state in [db] by ID, rebuilt from the later ones
/// where it keeps only its changes (#564); null for one that holds none.
Future<Map<String, Map<String, dynamic>?>> snapshotStates(Database db) async {
  final byCampaign = <Object?, List<Map<String, dynamic>>>{};
  for (final row in await db.query('snapshots')) {
    (byCampaign[row['campaign_id']] ??= []).add(
      jsonDecode(row['payload']! as String) as Map<String, dynamic>,
    );
  }
  final states = <String, Map<String, dynamic>?>{};
  for (final snapshots in byCampaign.values) {
    final newestFirst = [...snapshots]..sort((a, b) => compareSnapshots(b, a));
    final rebuilt = snapshotStatesNewestFirst(newestFirst);
    for (var i = 0; i < newestFirst.length; i++) {
      states[newestFirst[i]['id'] as String] = rebuilt[i];
    }
  }
  return states;
}

/// Campaign [campaignId]'s snapshots in [database], oldest first, each with
/// its whole state, rebuilt where it keeps only its changes (#564): what
/// each snapshot keeps.
Future<List<Map<String, dynamic>>> wholeSnapshots(
  LocalDatabaseApi database,
  String campaignId,
) async {
  final newestFirst = await database.listCampaignItems('snapshots', campaignId)
    ..sort((a, b) => compareSnapshots(b, a));
  final states = snapshotStatesNewestFirst(newestFirst);
  return [
    for (var i = newestFirst.length - 1; i >= 0; i--)
      wholeSnapshot(newestFirst[i], states[i]),
  ];
}
