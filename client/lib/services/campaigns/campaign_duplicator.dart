import '../local_database_api.dart';
import '../portable/campaign_porter.dart';
import 'campaign_deleter.dart';
import 'campaign_store.dart' show CampaignApiException;

/// A campaign made by [CampaignDuplicator]: its ID and title.
typedef DuplicatedCampaign = ({String id, String title});

/// Duplicates a campaign, or branches it from one of its snapshots, as a
/// new campaign on this device (#563), so a player can try another path
/// and keep the story they have. The original is never changed.
class CampaignDuplicator {
  CampaignDuplicator(this._database, {CampaignPorter? porter})
    : _porter = porter ?? CampaignPorter(_database);

  final LocalDatabaseApi _database;
  final CampaignPorter _porter;

  /// A copy of campaign [campaignId] with all of its story: "Title (copy)".
  Future<DuplicatedCampaign> duplicate(String campaignId) async {
    final title = '${await _title(campaignId)} (copy)';
    return (
      id: await _porter.duplicate(campaignId, title: title),
      title: title,
    );
  }

  /// A copy of campaign [campaignId] as it was after turn [sequence]: its
  /// turns up to [sequence], and the state its snapshot there kept, as
  /// Restore snapshot puts it back. Titled "Title (from turn 12)", or
  /// "Title (from the start)" for the snapshot before the first turn.
  /// From the latest turn it is a whole copy.
  ///
  /// Throws a [CampaignApiException], having saved nothing, when the
  /// campaign has no snapshot at [sequence]. When the copy cannot be cut
  /// back to [sequence], it is deleted and the error rethrown, so a copy
  /// with every turn is never left under a branch's title.
  Future<DuplicatedCampaign> branch(
    String campaignId, {
    required int sequence,
  }) async {
    final snapshots = await _database.listCampaignFields(
      'snapshots',
      campaignId,
      const ['sequence'],
    );
    if (!snapshots.any((snapshot) => snapshot['sequence'] == sequence)) {
      throw CampaignApiException(
        sequence == 0
            ? 'This campaign has no restore point from before its first turn.'
            : 'This campaign has no restore point at turn $sequence.',
      );
    }
    final turns = await _database.listCampaignFields(
      'turns',
      campaignId,
      const ['sequence'],
    );
    final latest = turns.fold<int>(0, (latest, turn) {
      final at = turn['sequence'];
      return at is int && at > latest ? at : latest;
    });
    final point = sequence == 0 ? 'the start' : 'turn $sequence';
    final title = '${await _title(campaignId)} (from $point)';
    final id = await _porter.duplicate(campaignId, title: title);
    if (sequence < latest) {
      try {
        await _database.restoreCampaignTo(id, sequence);
      } catch (_) {
        await _database.applyChanges(CampaignDeleter.changesFor(id));
        rethrow;
      }
    }
    return (id: id, title: title);
  }

  Future<String> _title(String campaignId) async {
    final campaign =
        await _database.get('campaigns', campaignId) ??
        (throw const CampaignApiException(
          'This campaign is no longer on this device.',
        ));
    final title = campaign['title'];
    return title is String && title.trim().isNotEmpty
        ? title.trim()
        : 'Untitled campaign';
  }
}
