import '../../engine/engine.dart' show CampaignType, RelationshipPace;
import '../engine_campaign.dart';
import '../local_database.dart';
import 'campaign_row_repository.dart';

export '../../engine/engine.dart' show RelationshipPace;

class RelationshipPaceException implements Exception {
  const RelationshipPaceException(this.message);

  /// Safe to show the player.
  final String message;

  @override
  String toString() => message;
}

/// Reads and changes how fast the relationship of a campaign on this device
/// moves (#1050). A change applies from the next turn.
class RelationshipPaceService {
  RelationshipPaceService(LocalDatabaseApi database)
    : _rows = CampaignRowRepository(database);

  final CampaignRowRepository _rows;

  /// [campaignId]'s pace, or null when it is not a relationship campaign.
  Future<String?> load(String campaignId) async {
    final row = await _rows.get(campaignId);
    return campaignTypeOf(row) == CampaignType.relationship
        ? campaignRelationshipPace(row)
        : null;
  }

  /// Stores [pace] as [campaignId]'s pace.
  Future<void> set(String campaignId, String pace) => _rows.update(
    campaignId,
    (campaign) {
      final changed = {...campaign}..remove(relationshipPaceKey);
      if (RelationshipPace.of(pace) != RelationshipPace.steady) {
        changed[relationshipPaceKey] = pace;
      }
      return changed;
    },
    notFound: () =>
        const RelationshipPaceException('This campaign is not on this device.'),
  );
}
