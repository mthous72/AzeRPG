import '../campaign_setting_keys.dart';
import '../local_database.dart';

/// Each campaign's director mode: whether this device shows the campaign's
/// director-only layer (director notes, the NPC's private notes, and the
/// memories, relationships and facts hidden from the player). It also
/// gates the play screen's Last prompt view (#471), since the prompt can
/// name hidden places.
///
/// It is off unless the player turns it on. It is a setting of this
/// device, kept beside the campaign in the local database: it is not part
/// of the campaign, so an exported bundle does not carry it and an
/// imported campaign starts with it off.
///
/// It changes only what the screens show. A turn's prompt is the same
/// either way.
class DirectorModeStore {
  DirectorModeStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key that holds [campaignId]'s director mode.
  static String key(String campaignId) =>
      CampaignSettingKeys.directorMode.of(campaignId);

  /// Whether director mode is on for [campaignId]. Off when it was never
  /// set, or when what is stored is not a yes or a no.
  Future<bool> isOn(String campaignId) async {
    final Object? stored;
    try {
      stored = await _database.getSetting<Object>(key(campaignId));
    } on TypeError {
      return false;
    } on FormatException {
      return false;
    }
    return stored == true;
  }

  /// Turns director mode on or off for [campaignId].
  Future<void> set(String campaignId, {required bool on}) =>
      _database.putSetting(key(campaignId), on);
}
