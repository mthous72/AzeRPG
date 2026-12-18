import '../../engine/engine.dart'
    show CharacterRole, SpeakerCast, maxCampaignNpcs;
import '../campaigns/campaign_cards.dart';
import '../engine_campaign.dart';
import '../local_database_api.dart';

/// The speaker cast of a turn, from its characters in prompt order: the
/// primary NPC, then the other NPCs, then the player (#895). The one place
/// the order is made, so the prompt's handles (`c1`, `c2`, ...) and the
/// handles read back for speech (#772) cannot diverge.
SpeakerCast buildSpeakerCast({
  ({String id, String name})? npc,
  Iterable<({String id, String name})> others = const [],
  ({String id, String name})? player,
}) => SpeakerCast.of([
  if (npc != null) (characterId: npc.id, name: npc.name),
  for (final other in others) (characterId: other.id, name: other.name),
], player: player == null ? null : (characterId: player.id, name: player.name));

/// A story's speakers as read-aloud needs them (#772).
class CampaignSpeakers {
  const CampaignSpeakers({required this.cast, required this.npcs});

  /// The handles of the cast, in the order a turn's prompt gives them.
  final SpeakerCast cast;

  /// The NPCs, primary first, as the cast lists them.
  final List<({String id, String name})> npcs;

  List<String> get npcIds => [for (final npc in npcs) npc.id];

  static final none = CampaignSpeakers(cast: SpeakerCast.empty, npcs: const []);
}

/// Reads a campaign's speakers from the database, in the order and with the
/// filters a turn's cast uses (`DeviceTurnEngine._cast`): the primary NPC,
/// then the other NPCs that are stored as NPCs and whose name is not one
/// already listed, at most [maxCampaignNpcs].
class CampaignSpeakersLoader {
  CampaignSpeakersLoader(LocalDatabaseApi database)
    : _database = database,
      _cards = CampaignCards(database);

  final LocalDatabaseApi _database;
  final CampaignCards _cards;

  /// [campaignId]'s speakers, or [CampaignSpeakers.none] when it is not
  /// stored or cannot be read. Never throws.
  Future<CampaignSpeakers> load(String campaignId) async {
    try {
      final row = await _database.get('campaigns', campaignId);
      if (row == null) return CampaignSpeakers.none;
      Future<({String id, String name, String? role})?> read(Object? id) async {
        if (id is! String || id.isEmpty) return null;
        final card = await _cards.cardIn(row, id);
        if (card == null) return null;
        final name = card['name'];
        return (
          id: id,
          name: name is String && name.trim().isNotEmpty
              ? name.trim()
              : 'Unnamed',
          role: card['role'] as String?,
        );
      }

      final user = await read(row['user_character_id']);
      final primary = await read(row['primary_npc_id']);
      final names = {
        ?user?.name.toLowerCase(),
        ?primary?.name.toLowerCase(),
        'player',
        'npc',
      };
      final others = <({String id, String name})>[];
      for (final id in additionalNpcIds(row)) {
        if (others.length >= maxCampaignNpcs) break;
        if (id == user?.id || id == primary?.id) continue;
        final other = await read(id);
        if (other == null ||
            other.role != CharacterRole.npc ||
            !names.add(other.name.toLowerCase())) {
          continue;
        }
        others.add((id: other.id, name: other.name));
      }
      final npc = primary == null ? null : (id: primary.id, name: primary.name);
      return CampaignSpeakers(
        cast: buildSpeakerCast(
          npc: npc,
          others: others,
          player: user == null ? null : (id: user.id, name: user.name),
        ),
        npcs: [?npc, ...others],
      );
    } catch (_) {
      return CampaignSpeakers.none;
    }
  }
}
