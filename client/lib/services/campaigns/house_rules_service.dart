import '../engine_campaign.dart';
import '../local_database.dart';

class HouseRulesException implements Exception {
  const HouseRulesException(this.message);

  /// Safe to show the player.
  final String message;

  @override
  String toString() => message;
}

/// Reads and changes the house rules of the campaigns on this device
/// (#670, see `houseRulesText`). A change applies from the next turn.
/// Undo and restore points put back the house rules a removed turn was
/// played under (see `SnapshotState.houseRules`).
class HouseRulesService {
  HouseRulesService(this._database);

  final LocalDatabaseApi _database;

  /// [campaignId]'s house rules; empty when it has none.
  Future<String> load(String campaignId) async =>
      campaignHouseRules(await _database.get('campaigns', campaignId));

  /// Stores [rules], cleaned, as [campaignId]'s house rules; empty removes
  /// them.
  Future<void> set(String campaignId, String rules) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const HouseRulesException('This campaign is not on this device.');
    }
    await _database.put(
        'campaigns', campaignId, campaignWithHouseRules(campaign, rules));
  }
}
