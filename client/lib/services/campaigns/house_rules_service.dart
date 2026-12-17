import '../../engine/engine.dart' show EngineRules, PlayStyle;
import '../engine_campaign.dart';
import '../local_database.dart';

export '../../engine/engine.dart' show EngineRules;

class HouseRulesException implements Exception {
  const HouseRulesException(this.message);

  /// Safe to show the player.
  final String message;

  @override
  String toString() => message;
}

/// A campaign's house rules text and engine rules (#670), as the House
/// rules dialog edits them.
class CampaignHouseRules {
  const CampaignHouseRules(this.text, [this.engineRules]);

  /// The house rules text; empty when there are none.
  final String text;

  /// The engine rules, or null for a campaign played as Story (no dice),
  /// which rolls nothing, so has none to change.
  final EngineRules? engineRules;
}

/// Reads and changes the house rules of the campaigns on this device
/// (#670, see `houseRulesText`), and their D&D 5e engine rules (see
/// `EngineRules`). A change applies from the next turn. Undo and restore
/// points put back the rules a removed turn was played under (see
/// `SnapshotState.houseRules` and `SnapshotState.engineRules`).
class HouseRulesService {
  HouseRulesService(this._database);

  final LocalDatabaseApi _database;

  /// [campaignId]'s house rules; empty when it has none.
  Future<String> load(String campaignId) async =>
      campaignHouseRules(await _database.get('campaigns', campaignId));

  /// [campaignId]'s house rules, and its engine rules when it is played
  /// with D&D 5e rules.
  Future<CampaignHouseRules> loadAll(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    return CampaignHouseRules(
      campaignHouseRules(campaign),
      campaignPlayStyle(campaign) == PlayStyle.rules
          ? campaignEngineRules(campaign)
          : null,
    );
  }

  /// [campaignId]'s engine rules; the standard ones when it has none.
  Future<EngineRules> loadEngineRules(String campaignId) async =>
      campaignEngineRules(await _database.get('campaigns', campaignId));

  /// Stores [rules], cleaned, as [campaignId]'s house rules; empty removes
  /// them.
  Future<void> set(String campaignId, String rules) async {
    final campaign = await _campaign(campaignId);
    await _database.put(
      'campaigns',
      campaignId,
      campaignWithHouseRules(campaign, rules),
    );
  }

  /// Stores [rules] as [campaignId]'s engine rules; the standard ones
  /// remove them.
  Future<void> setEngineRules(String campaignId, EngineRules rules) async {
    final campaign = await _campaign(campaignId);
    await _database.put(
      'campaigns',
      campaignId,
      campaignWithEngineRules(campaign, rules),
    );
  }

  Future<Map<String, dynamic>> _campaign(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const HouseRulesException('This campaign is not on this device.');
    }
    return campaign;
  }
}
