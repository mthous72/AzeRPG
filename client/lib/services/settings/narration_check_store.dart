import '../campaign_setting_keys.dart';
import '../local_database.dart';

/// Whether each campaign has the story compared with its dice (#1111). Off
/// unless the player turns it on. A setting of this device, like
/// `OutlineJudgeStore`.
class NarrationCheckStore {
  NarrationCheckStore(this._database);

  final LocalDatabaseApi _database;

  static String key(String campaignId) =>
      CampaignSettingKeys.narrationCheck.of(campaignId);

  /// Whether it is on for [campaignId]; off when nothing readable is stored.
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
