import '../campaign_setting_keys.dart';
import '../local_database.dart';

/// Whether each campaign has random encounters: the story scores how
/// dangerous the scene is, and the engine rolls against it before each turn.
///
/// Off unless the player turns it on, and only offered with Advanced
/// features. A setting of this device, like `NarrationVarietyStore`.
class EncountersStore {
  EncountersStore(this._database);

  final LocalDatabaseApi _database;

  static String key(String campaignId) =>
      CampaignSettingKeys.encounters.of(campaignId);

  /// Whether they are on for [campaignId]; off when what is stored is not a
  /// yes or a no.
  Future<bool> isOn(String campaignId) => _flag(key(campaignId));

  /// Whether the player asked for an encounter on the next turn. It stays
  /// until a turn with it is saved, so one that fails and is tried again
  /// still has it.
  Future<bool> isRequested(String campaignId) =>
      _flag(CampaignSettingKeys.encounterRequest.of(campaignId));

  Future<void> request(String campaignId, {required bool on}) => _database
      .putSetting(CampaignSettingKeys.encounterRequest.of(campaignId), on);

  Future<bool> _flag(String key) async {
    try {
      return await _database.getSetting<Object>(key) == true;
    } on TypeError {
      return false;
    } on FormatException {
      return false;
    }
  }

  /// Turning them off also drops a request for one.
  Future<void> set(String campaignId, {required bool on}) async {
    await _database.putSetting(key(campaignId), on);
    if (!on) await request(campaignId, on: false);
  }
}
