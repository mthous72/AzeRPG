import '../campaign_setting_keys.dart';
import '../local_database.dart';

/// Each campaign's NPC action draw (#835): whether a turn first asks the
/// model for candidate actions for each NPC that is due to act, and draws
/// one before the narration is written.
///
/// It is on unless the player turns it off, and only used and offered with
/// Advanced features. It is a setting of this device, kept beside the
/// campaign in the local database like director mode: an exported bundle
/// does not carry it and an imported campaign starts with it on.
class NpcIntentStore {
  NpcIntentStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key that holds [campaignId]'s choice.
  static String key(String campaignId) =>
      CampaignSettingKeys.npcIntent.of(campaignId);

  /// Whether the draw is on for [campaignId]. On when it was never set, or
  /// when what is stored is not a yes or a no.
  Future<bool> isOn(String campaignId) async {
    final Object? stored;
    try {
      stored = await _database.getSetting<Object>(key(campaignId));
    } on TypeError {
      return true;
    } on FormatException {
      return true;
    }
    return stored != false;
  }

  /// Turns the draw on or off for [campaignId].
  Future<void> set(String campaignId, {required bool on}) =>
      _database.putSetting(key(campaignId), on);
}
