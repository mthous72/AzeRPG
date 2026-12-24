import '../campaign_setting_keys.dart';
import '../local_database.dart';

/// Whether each campaign has random encounters: the story scores how
/// dangerous the scene is, and the engine rolls against it before each turn.
///
/// Off unless the player turns it on, and only offered with Advanced
/// features. A setting of this device, like `NpcIntentStore`.
class EncountersStore {
  EncountersStore(this._database);

  final LocalDatabaseApi _database;

  static String key(String campaignId) =>
      CampaignSettingKeys.encounters.of(campaignId);

  /// Whether they are on for [campaignId]; off when what is stored is not a
  /// yes or a no.
  Future<bool> isOn(String campaignId) async {
    try {
      return await _database.getSetting<Object>(key(campaignId)) == true;
    } on TypeError {
      return false;
    } on FormatException {
      return false;
    }
  }

  Future<void> set(String campaignId, {required bool on}) =>
      _database.putSetting(key(campaignId), on);
}
