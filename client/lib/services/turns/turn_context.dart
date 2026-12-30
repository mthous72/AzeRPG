import '../../engine/engine.dart';
import '../campaign_prompt_settings.dart' as device;
import '../engine_campaign.dart';
import '../json_coerce.dart';
import '../speech/campaign_speakers.dart' show buildSpeakerCast;

/// One of a campaign's other NPCs as a turn reads it: what the prompt says
/// of them, and the character the engine plays.
typedef CastCharacter = ({CastMember member, Character character});

/// A campaign as a turn found it when it began (#575): the stored row, the
/// settings read from it, and its characters and their cards, each read
/// once and passed to every step of the turn (see
/// `DeviceTurnEngine.loadTurn`).
///
/// Engine state the turn changes as it goes (mechanical states, facts,
/// places, the outline) is not kept here: each step reads it when it needs
/// it.
class TurnContext {
  const TurnContext({
    required this.campaign,
    required this.row,
    required this.user,
    required this.npc,
    this.cast = const [],
    this.cards = const {},
    this.charactersReadable = true,
    this.ages = CastAges.unread,
    this.presence = const ScenePresence(),
    this.explicitModeAllowed = false,
    this.relationshipStatus,
  });

  /// The campaign as the engine reads it, with its primary NPC's state.
  final Campaign campaign;

  /// The stored campaign row, in the device's own shape.
  final Map<String, dynamic> row;

  /// The player character, or null when it is not stored.
  final Character? user;

  /// The primary NPC, or null for a campaign with none (#432) or when it is
  /// not stored.
  final Character? npc;

  /// The other NPCs a turn can use (see `DeviceTurnEngine` for which).
  final List<CastCharacter> cast;

  /// The card each of [user], [npc] and [cast] plays with, by character ID
  /// (see `CampaignCards`); null for one that is not stored.
  final Map<String, Map<String, dynamic>?> cards;

  /// False when the player character or the primary NPC is stored in a form
  /// the engine cannot read. They are then null, and the steps that need
  /// them fail or go on without them as they did before #575.
  final bool charactersReadable;

  /// Whether this build offers Explicit mode (#676).
  final bool explicitModeAllowed;

  /// What the two of a relationship campaign were to each other as the turn
  /// began (#1146), as it is saved.
  final String? relationshipStatus;

  /// The campaign's characters under 18 or of unknown age (#1049).
  final CastAges ages;

  /// The children in the scene as the turn began (#1049).
  final ScenePresence presence;

  /// Whether the campaign chose Explicit mode, whether or not this turn may
  /// play it.
  bool get explicitChosen =>
      campaignContentLimits(
        row,
        explicitModeAllowed: explicitModeAllowed,
      )?.explicitMode ??
      false;

  /// Whether a child is in the scene, or [text] names one of the campaign's.
  bool childInScene(String text) =>
      presence.hasChild || ages.minors.any((child) => child.namedIn(text));

  String get id => campaign.id;

  /// The handles the story model tags spoken lines with (#895): the primary
  /// NPC, then the other NPCs, in prompt order. The player character is
  /// accepted by the parser but not listed in the prompt.
  SpeakerCast get speakerCast => buildSpeakerCast(
    npc: npc == null ? null : (id: npc!.id, name: npc!.name),
    others: [
      for (final other in cast)
        (id: other.character.id, name: other.character.name),
    ],
    player: user == null ? null : (id: user!.id, name: user!.name),
  );

  /// Whether the campaign is played as a story alone (see [PlayStyle]).
  bool get narrative => campaignPlayStyle(row) == PlayStyle.narrative;

  /// Whether the campaign is relationship roleplay (see [CampaignType]).
  bool get relationship => campaignTypeOf(row) == CampaignType.relationship;

  /// The campaign's house rules (#670), or ''.
  String get houseRules => campaignHouseRules(row);

  /// The campaign's engine rules (#670).
  EngineRules get engineRules => campaignEngineRules(row);

  /// The campaign's content limits as this build plays them, or null.
  ContentLimits? get contentLimits => limitsForAges(
    campaignContentLimits(row, explicitModeAllowed: explicitModeAllowed),
    ages,
    childInScene: presence.hasChild,
  );

  /// The NPC a game master relationship story follows with its primary NPC
  /// (#783), or null for any other campaign or when it is not in [cast].
  Character? get partner {
    final id = campaignRelationshipPartner(row);
    if (id == null) return null;
    for (final other in cast) {
      if (other.character.id == id) return other.character;
    }
    return null;
  }

  /// Where a relationship campaign's relationship starts (#648).
  String get relationshipStart => campaignRelationshipStart(row);

  /// How fast the relationship moves (#1050).
  String get relationshipPace => campaignRelationshipPace(row);

  /// The kind of relationship the campaign is played as (#1146).
  String get relationshipKind => playedRelationshipKind(row, [
    card(campaign.primaryNpcId),
    card(campaignRelationshipPartner(row) ?? campaign.userCharacterId),
  ]);

  /// Whether a model that reasons first is asked to reason as little as it
  /// can: unless the campaign lets it (#481).
  bool get lightReasoning =>
      !device.CampaignPromptSettings.fromJson(jsonMap(row['prompt_settings']))
          .modelSettings
          .reasoning;

  /// The card of [characterId], or null.
  Map<String, dynamic>? card(String? characterId) =>
      characterId == null ? null : cards[characterId];
}
