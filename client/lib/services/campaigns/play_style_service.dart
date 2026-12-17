import '../../engine/engine.dart' show PlayStyle;
import '../engine_campaign.dart';
import '../local_database.dart';

export '../../engine/engine.dart' show PlayStyle;

class PlayStyleException implements Exception {
  const PlayStyleException(this.message);

  /// Safe to show the player.
  final String message;

  @override
  String toString() => message;
}

/// Reads and changes the play style of the campaigns on this device (see
/// [PlayStyle]).
///
/// Changing the style keeps everything the campaign has stored: hit points,
/// conditions and checks already rolled are only hidden and unused while
/// the campaign is Narrative.
class PlayStyleService {
  PlayStyleService(this._database);

  final LocalDatabaseApi _database;

  /// [campaignId]'s play style; D&D 5e (`rules`) for a campaign that has none stored.
  Future<String> load(String campaignId) async =>
      campaignPlayStyle(await _database.get('campaigns', campaignId));

  /// Whether [campaignId] is a game master story (#782): the player directs
  /// it and has no character.
  Future<bool> isGameMaster(String campaignId) async =>
      isGameMasterStory(await _database.get('campaigns', campaignId) ?? {});

  /// Plays [campaignId] in [style] from its next turn on.
  Future<void> set(String campaignId, String style) async {
    if (!PlayStyle.values.contains(style)) {
      throw const PlayStyleException('That is not a play style.');
    }
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const PlayStyleException('This campaign is not on this device.');
    }
    await _database.put('campaigns', campaignId, {
      ...campaign,
      playStyleKey: style,
    });
  }
}
