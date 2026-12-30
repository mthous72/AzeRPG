import '../../engine/engine.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../local_database.dart';
import 'campaign_cards.dart';
import 'campaign_row_repository.dart';

class RelationshipKindException implements Exception {
  const RelationshipKindException(this.message);

  /// Safe to show the player.
  final String message;

  @override
  String toString() => message;
}

/// What a campaign's two characters are to each other, as it is played.
typedef RelationshipKindView = ({
  String kind,

  /// One of the kind's [RelationshipStatus]es, or null when none is set.
  String? status,

  /// Why the kind cannot be a romance, or null when it can.
  String? romanceProblem,
});

/// Reads and changes the kind of relationship a campaign on this device is
/// about, and its status (#1146).
///
/// The kind is a setting on the campaign's row. The status is what play
/// changes, so it is kept with the primary NPC's state, and Undo and restore
/// put it back with the feeling.
class RelationshipKindService {
  RelationshipKindService(this._database);

  final LocalDatabaseApi _database;
  late final _rows = CampaignRowRepository(_database);
  late final _state = EngineStateStore(_database);

  /// [campaignId]'s kind and status, or null when it is not a relationship
  /// campaign. A stored romance that may not be one, such as after an age was
  /// taken off a card, is played as [RelationshipKind.open].
  Future<RelationshipKindView?> load(String campaignId) async {
    final row = await _rows.get(campaignId);
    if (campaignTypeOf(row) != CampaignType.relationship) return null;
    final problem = await _romanceProblem(row!);
    final stored = campaignRelationshipKind(row);
    final kind = stored == RelationshipKind.romance && problem != null
        ? RelationshipKind.open
        : stored;
    return (
      kind: kind,
      status: RelationshipStatus.read(
        await _state.relationshipStatus(
          campaignId,
          row['primary_npc_id'] as String,
        ),
        kind,
      ),
      romanceProblem: problem,
    );
  }

  /// Stores [kind] as [campaignId]'s kind. A status the kind does not have is
  /// not read while it is the kind.
  Future<void> setKind(String campaignId, String kind) => _rows.update(
    campaignId,
    (campaign) async {
      if (campaignTypeOf(campaign) != CampaignType.relationship) {
        throw _notRelationship;
      }
      if (kind == RelationshipKind.romance) {
        if (await _romanceProblem(campaign) case final problem?) {
          throw RelationshipKindException(problem);
        }
      }
      final changed = {...campaign}..remove(relationshipKindKey);
      if (RelationshipKind.of(kind) != RelationshipKind.open) {
        changed[relationshipKindKey] = kind;
      }
      return changed;
    },
    notFound: () =>
        const RelationshipKindException('This campaign is not on this device.'),
  );

  /// Sets what the two are to each other, as the player chose: any status of
  /// the campaign's kind, or null for none.
  Future<void> setStatus(String campaignId, String? status) async {
    final view = await load(campaignId);
    if (view == null) throw _notRelationship;
    if (status != null && !RelationshipStatus.of(view.kind).contains(status)) {
      throw const RelationshipKindException(
        'That does not fit this kind of relationship.',
      );
    }
    final row = await _rows.get(campaignId);
    await _state.saveRelationshipStatus(
      campaignId,
      row!['primary_npc_id'] as String,
      status,
    );
  }

  Future<String?> _romanceProblem(Map<String, dynamic> row) async {
    final cards = CampaignCards(_database);
    return romanceProblem([
      await cards.cardIn(row, row['primary_npc_id']),
      await cards.cardIn(
        row,
        campaignRelationshipPartner(row) ?? row['user_character_id'],
      ),
    ], allowed: campaignContentLimits(row)?.romance ?? true);
  }

  static const _notRelationship = RelationshipKindException(
    'This campaign has no relationship to set.',
  );
}
