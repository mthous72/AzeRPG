import '../campaign_setting_keys.dart';
import '../local_database.dart';

/// Whether each campaign has a finished turn judged, so its outline and
/// relationship follow the story (#1185). On unless the player turns it off.
/// A setting of this device, like `NarrationVarietyStore`.
class OutlineJudgeStore {
  OutlineJudgeStore(this._database);

  final LocalDatabaseApi _database;

  static String key(String campaignId) =>
      CampaignSettingKeys.outlineJudge.of(campaignId);

  /// Whether it is on for [campaignId]; on when what is stored is not a yes
  /// or a no.
  Future<bool> isOn(String campaignId) async {
    try {
      return await _database.getSetting<Object>(key(campaignId)) != false;
    } on TypeError {
      return true;
    } on FormatException {
      return true;
    }
  }

  Future<void> set(String campaignId, {required bool on}) =>
      _database.putSetting(key(campaignId), on);
}
