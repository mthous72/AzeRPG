import '../../engine/engine.dart' show PlayStyle;
import 'campaign_row_repository.dart';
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
/// the campaign is Narrative. A game master story takes either style too
/// (#784): under D&D 5e its NPCs roll checks and have hit points.
class PlayStyleService {
  PlayStyleService(this._database);

  final LocalDatabaseApi _database;
  late final _rows = CampaignRowRepository(_database);

  /// [campaignId]'s play style; D&D 5e (`rules`) for a campaign that has none stored.
  Future<String> load(String campaignId) async =>
      campaignPlayStyle(await _rows.get(campaignId));

  /// Whether [campaignId] is a game master story (#782): the player directs
  /// it and has no character.
  Future<bool> isGameMaster(String campaignId) async =>
      isGameMasterStory(await _rows.get(campaignId) ?? {});

  /// Plays [campaignId] in [style] from its next turn on.
  Future<void> set(String campaignId, String style) async {
    if (!PlayStyle.values.contains(style)) {
      throw const PlayStyleException('That is not a play style.');
    }
    await _rows.update(
      campaignId,
      (campaign) => {...campaign, playStyleKey: style},
      notFound: () =>
          const PlayStyleException('This campaign is not on this device.'),
    );
  }
}
