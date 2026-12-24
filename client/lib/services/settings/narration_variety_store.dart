import '../campaign_setting_keys.dart';
import '../local_database.dart';

/// Whether each campaign varies its narration: the engine draws how a story
/// opens, and tells the model what wording its last replies overused (see
/// `narration_variety.dart`).
///
/// On unless the player turns it off, with or without Advanced features;
/// the switch is offered with them. A setting of this device, like
/// `EncountersStore`.
class NarrationVarietyStore {
  NarrationVarietyStore(this._database);

  final LocalDatabaseApi _database;

  static String key(String campaignId) =>
      CampaignSettingKeys.narrationVariety.of(campaignId);

  /// Whether it is on for [campaignId]; on when it was never set, or when
  /// what is stored is not a yes or a no.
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
