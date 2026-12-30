import '../engine/engine.dart';
import 'campaign_prompt_settings.dart' as device;
import 'engine_state_store.dart';
import 'json_coerce.dart';
import 'local_database.dart';

/// The stored campaign [campaignId] as the engine reads it, with its
/// primary NPC's state, or null when it is not in [database].
///
/// The stored row is the device's own shape, so only the fields the engine
/// knows are passed on. A row with no primary NPC (absent, null or empty,
/// #432) gives a campaign whose `primaryNpcId` is null. Throws an
/// [EngineValueError] or a [TypeError] when the row or the stored state is
/// not in a form the engine can read.
Future<Campaign?> loadEngineCampaign(
  LocalDatabaseApi database,
  String campaignId, {
  EngineEnv env = const EngineEnv(),
}) async {
  final row = await database.get('campaigns', campaignId);
  if (row == null) return null;
  return engineCampaignOf(database, campaignId, row, env: env);
}

/// The campaign [campaignId] as the engine reads it from its stored [row],
/// already read (#575), with its primary NPC's state from [database]. Reads
/// [row] as [loadEngineCampaign] does, and throws as it does.
Future<Campaign> engineCampaignOf(
  LocalDatabaseApi database,
  String campaignId,
  Map<String, dynamic> row, {
  EngineEnv env = const EngineEnv(),
}) async {
  final npcId = row['primary_npc_id'];
  final state = npcId is String && npcId.isNotEmpty
      ? await EngineStateStore(database).npcState(campaignId, npcId)
      : null;
  return Campaign.validate({
    'id': campaignId,
    'title': engineTitle(row['title'], 'Untitled campaign'),
    'premise': row['premise'] is String ? row['premise'] : '',
    // A game master story has none (#779).
    if (row['user_character_id'] case final String id) 'user_character_id': id,
    if (row[storyKindKey] case final String kind) 'story_kind': kind,
    if (npcId != null && npcId != '') 'primary_npc_id': npcId,
    if (state != null) 'primary_npc_state': state.json,
    'prompt_settings': enginePromptSettings(row['prompt_settings']),
  }, env);
}

/// The key of a campaign row that holds its story kind (see [StoryKind]).
/// Like [playStyleKey], it is the device's own shape. It is stored only for
/// a game master story (#779, ADR-018): a row without it is a player story,
/// so every campaign made before it reads as one.
const storyKindKey = 'story_kind';

/// [campaign]'s story kind: [StoryKind.gameMaster] when it says so,
/// otherwise [StoryKind.player].
String campaignStoryKind(Map<String, dynamic>? campaign) =>
    campaign?[storyKindKey] == StoryKind.gameMaster
    ? StoryKind.gameMaster
    : StoryKind.player;

/// Whether [campaign] is a game master story (#779).
bool isGameMasterStory(Map<String, dynamic>? campaign) =>
    campaignStoryKind(campaign) == StoryKind.gameMaster;

/// What is wrong with the story kind of the stored campaign [row], or null.
///
/// A player story needs a player character. A game master story has none,
/// and plays either play style, as an adventure or, with two of its NPCs to
/// follow ([relationshipPartnerKey], #783), as a relationship. Under the
/// D&D 5e rules style its NPCs roll checks and have hit points (#784).
String? storyKindProblem(Map<String, dynamic> row) {
  final kind = row[storyKindKey];
  if (kind != null && !StoryKind.values.contains(kind)) {
    return 'its story kind is not known';
  }
  final player = row['user_character_id'];
  if (kind != StoryKind.gameMaster) {
    return player is String && player.isNotEmpty
        ? null
        : 'a player story needs a player character';
  }
  if (player != null) return 'a game master story has no player character';
  final type = row[campaignTypeKey];
  if (type != null && !CampaignType.values.contains(type)) {
    return 'its campaign type is not known';
  }
  if (type == CampaignType.relationship) {
    final primary = row['primary_npc_id'];
    final partner = row[relationshipPartnerKey];
    if (primary is! String || primary.isEmpty) {
      return 'a relationship story needs a main NPC to follow';
    }
    if (partner is! String ||
        partner.isEmpty ||
        partner == primary ||
        !additionalNpcIds(row).contains(partner)) {
      return 'a relationship story needs a second NPC, from its cast, to follow';
    }
  }
  return null;
}

/// The key of a game master relationship story's row that names the second
/// NPC whose relationship the story follows, by character ID (#783). The
/// first is the primary NPC. The device's own, like [playStyleKey].
const relationshipPartnerKey = 'relationship_partner_id';

/// The NPC [campaign]'s relationship story follows with its primary NPC
/// (#783): the stored ID, when the row is a game master relationship story
/// and the ID is another NPC of its cast. Null otherwise.
String? campaignRelationshipPartner(Map<String, dynamic>? campaign) {
  if (!isGameMasterStory(campaign) ||
      campaignTypeOf(campaign) != CampaignType.relationship) {
    return null;
  }
  final partner = campaign?[relationshipPartnerKey];
  return partner is String &&
          partner.isNotEmpty &&
          partner != campaign?['primary_npc_id'] &&
          additionalNpcIds(campaign).contains(partner)
      ? partner
      : null;
}

/// The key of a player relationship campaign's row that names the other
/// NPCs followed besides the primary one (#1158), by character ID. The
/// device's own, like [playStyleKey].
const followedNpcIdsKey = 'followed_npc_ids';

/// The NPCs [campaign] follows besides its primary NPC (#1158): those of its
/// cast it names, at most [maxFollowedNpcs], in a player's relationship
/// campaign. Empty for any other.
List<String> followedNpcIds(Map<String, dynamic>? campaign) {
  final stored = campaign?[followedNpcIdsKey];
  if (stored is! List ||
      isGameMasterStory(campaign) ||
      campaignTypeOf(campaign) != CampaignType.relationship) {
    return const [];
  }
  final others = additionalNpcIds(campaign);
  return [
    for (final id in {...stored.whereType<String>()})
      if (id != campaign?['primary_npc_id'] && others.contains(id)) id,
  ].take(maxFollowedNpcs).toList();
}

/// The key of a campaign row that lists its other NPCs, by character ID.
/// The row is the device's own shape: the engine's campaign has only its
/// two characters, and reads this list through [additionalNpcIds].
const additionalNpcIdsKey = 'additional_npc_ids';

/// The other NPCs [campaign] lists, by character ID, in order: each ID
/// once, and none that is not a non-empty string. Empty for a campaign
/// that lists none, or a row that is null.
List<String> additionalNpcIds(Map<String, dynamic>? campaign) {
  final listed = campaign?[additionalNpcIdsKey];
  if (listed is! List) return const [];
  final ids = <String>[];
  for (final id in listed) {
    if (id is String && id.isNotEmpty && !ids.contains(id)) ids.add(id);
  }
  return ids;
}

/// The key of a campaign row that holds its play style (see [PlayStyle]).
/// Like [additionalNpcIdsKey], it is the device's own: the engine's
/// campaign has no play style.
const playStyleKey = 'play_style';

/// [campaign]'s play style: Story (no dice) only when the row says so, and
/// D&D 5e (`rules`) for a row with none, or a value this app does not know.
String campaignPlayStyle(Map<String, dynamic>? campaign) =>
    campaign?[playStyleKey] == PlayStyle.narrative
    ? PlayStyle.narrative
    : PlayStyle.rules;

/// The key of a campaign row that holds its structured content limits
/// (see [ContentLimits]). Like [playStyleKey], it is the device's own.
const contentLimitsKey = 'content_limits';

/// [campaign]'s content limits, or null when it has none stored or the row
/// is null. Without [explicitModeAllowed] (a build without Explicit mode,
/// #676) it is never null, and always fades to black (see
/// [playableContentLimits]).
ContentLimits? campaignContentLimits(
  Map<String, dynamic>? campaign, {
  bool explicitModeAllowed = explicitModeBuild,
}) {
  final stored = campaign?[contentLimitsKey];
  return playableContentLimits(
    stored is Map ? ContentLimits.fromJson(stored) : null,
    explicitModeAllowed: explicitModeAllowed,
  );
}

/// The key of a campaign row that holds its house rules (#670, see
/// `houseRulesText`). Like [playStyleKey], it is the device's own. A
/// campaign with none has no key.
const houseRulesKey = 'house_rules';

/// [campaign]'s house rules as `cleanHouseRules` keeps them; empty when it
/// has none, the value is not text, or the row is null.
String campaignHouseRules(Map<String, dynamic>? campaign) =>
    cleanHouseRules(campaign?[houseRulesKey]);

/// [campaign] with [rules] as its house rules, cleaned; with none, the key
/// is removed, so the row is as one made before house rules.
Map<String, dynamic> campaignWithHouseRules(
  Map<String, dynamic> campaign,
  String rules,
) {
  final cleaned = cleanHouseRules(rules);
  return {
    for (final entry in campaign.entries)
      if (entry.key != houseRulesKey) entry.key: entry.value,
    if (cleaned.isNotEmpty) houseRulesKey: cleaned,
  };
}

/// The key of a campaign row that holds its engine rules (#670, see
/// [EngineRules]) as `EngineRules.toJson` writes them: only the rules that
/// differ from the standard ones. Like [playStyleKey], it is the device's
/// own. A campaign with the standard rules has no key.
const engineRulesKey = 'engine_rules';

/// [campaign]'s engine rules; [EngineRules.standard] when it has none, the
/// row is null, or the value cannot be read (see `EngineRules.fromJson`).
EngineRules campaignEngineRules(Map<String, dynamic>? campaign) =>
    EngineRules.fromJson(campaign?[engineRulesKey]);

/// [campaign] with [rules] as its engine rules; with the standard ones,
/// the key is removed, so the row is as one made before engine rules.
Map<String, dynamic> campaignWithEngineRules(
  Map<String, dynamic> campaign,
  EngineRules rules,
) => {
  for (final entry in campaign.entries)
    if (entry.key != engineRulesKey) entry.key: entry.value,
  if (!rules.isStandard) engineRulesKey: rules.toJson(),
};

/// The key of a campaign row that holds its type (see [CampaignType]).
/// Like [playStyleKey], it is the device's own.
const campaignTypeKey = 'campaign_type';

/// [campaign]'s type: Relationship only when the row says so and it has a
/// primary NPC to have the relationship with (#729), and Adventure for a row
/// with none, or a value this app does not know.
String campaignTypeOf(Map<String, dynamic>? campaign) {
  final npc = campaign?['primary_npc_id'];
  return campaign?[campaignTypeKey] == CampaignType.relationship &&
          npc is String &&
          npc.isNotEmpty
      ? CampaignType.relationship
      : CampaignType.adventure;
}

/// The key of a campaign row that holds where a relationship campaign's
/// relationship starts (#648): one of [RelationshipBand]'s values. Like
/// [playStyleKey], it is the device's own. It is stored only for a start
/// other than [RelationshipBand.uncertain] (Strangers), so a campaign that
/// starts between strangers is stored as before.
const relationshipStartKey = 'relationship_start';

/// The key of a campaign row that holds how fast its relationship moves
/// (#1050, see [RelationshipPace]). Like [playStyleKey], it is the device's
/// own. A steady campaign has no key.
const relationshipPaceKey = 'relationship_pace';

/// The key of a campaign row that holds what kind of relationship it is about
/// (#1146, see [RelationshipKind]). Like [playStyleKey], it is the device's
/// own. A campaign with no kind has no key.
const relationshipKindKey = 'relationship_kind';

/// The key of a campaign row that holds what the player chose when the
/// arc of a relationship campaign finished (#1156): the outline version,
/// the choice and the last turn before it. Like [playStyleKey], it is the
/// device's own.
const arcEndKey = 'arc_end';

/// [campaign]'s stored kind of relationship; [RelationshipKind.open] when it
/// has none. A romance here has not been checked for the characters' ages: see
/// [playedRelationshipKind].
String campaignRelationshipKind(Map<String, dynamic>? campaign) =>
    RelationshipKind.of(campaign?[relationshipKindKey]);

/// Why [campaign] cannot be a romance (see [romanceProblem]), or null when it
/// can. [cards] are those of the two characters it is about.
String? campaignRomanceProblem(
  Map<String, dynamic>? campaign,
  List<Map<String, dynamic>?> cards,
) => romanceProblem(
  cards,
  allowed: campaignContentLimits(campaign)?.romance ?? true,
);

/// The kind of relationship [campaign] is played as: its stored kind, but
/// [RelationshipKind.open] for a romance that may not be one, such as after an
/// age was taken off a card, and for any other type of campaign.
String playedRelationshipKind(
  Map<String, dynamic>? campaign,
  List<Map<String, dynamic>?> cards,
) {
  if (campaignTypeOf(campaign) != CampaignType.relationship) {
    return RelationshipKind.open;
  }
  final stored = campaignRelationshipKind(campaign);
  return stored == RelationshipKind.romance &&
          campaignRomanceProblem(campaign, cards) != null
      ? RelationshipKind.open
      : stored;
}

/// [campaign]'s relationship pace; steady when it has none stored.
String campaignRelationshipPace(Map<String, dynamic>? campaign) =>
    RelationshipPace.of(campaign?[relationshipPaceKey]);

/// Where [campaign]'s relationship starts: the stored band, or
/// [RelationshipBand.uncertain] (Strangers) for a row with none, a value
/// this app does not know, or a campaign that is not a relationship.
String campaignRelationshipStart(Map<String, dynamic>? campaign) =>
    campaignTypeOf(campaign) == CampaignType.relationship
    ? RelationshipBand.start(campaign?[relationshipStartKey])
    : RelationshipBand.uncertain;

/// The key of a campaign row that holds which of its primary NPC card's
/// greetings opens the campaign: an index into `cardGreetings`. Like
/// [playStyleKey], it is the device's own.
const openingGreetingKey = 'opening_greeting';

/// The key of a campaign row that holds which of the player character's
/// card greetings opens the campaign (#477): an index into `cardGreetings`.
/// A campaign stores this or [openingGreetingKey], not both. Older apps
/// ignore it and open from the primary NPC card.
const openingUserGreetingKey = 'opening_user_greeting';

/// [campaign]'s chosen opening greeting, or null when none is stored or the
/// value is not a non-negative whole number.
int? campaignOpeningGreeting(Map<String, dynamic>? campaign) =>
    _greetingIndex(campaign?[openingGreetingKey]);

/// [campaign]'s chosen greeting from the player character's card (#477),
/// read like [campaignOpeningGreeting].
int? campaignOpeningUserGreeting(Map<String, dynamic>? campaign) =>
    _greetingIndex(campaign?[openingUserGreetingKey]);

int? _greetingIndex(Object? stored) {
  if (stored is int) return stored >= 0 ? stored : null;
  if (stored is double &&
      stored.isFinite &&
      stored >= 0 &&
      stored == stored.truncateToDouble()) {
    return stored.toInt();
  }
  return null;
}

/// [value] as a name the engine accepts: trimmed, at most 200 characters,
/// and [fallback] when it is empty.
String engineTitle(Object? value, String fallback) {
  final text = jsonText(value);
  if (text.isEmpty) return fallback;
  return cutText(text, 200);
}

/// A campaign's stored prompt settings as the engine's
/// `CampaignPromptSettings` JSON.
///
/// The player's text, content boundaries included, is passed on unchanged.
/// A model setting outside the engine's limits is left unset, so the turn
/// uses the default instead of failing.
Map<String, dynamic> enginePromptSettings(Object? stored) {
  final settings = device.CampaignPromptSettings.fromJson(jsonMap(stored));
  final model = settings.modelSettings;
  final name = model.model?.trim();
  final temperature = model.temperature;
  final tokens = model.maxOutputTokens;
  return {
    ...settings.toJson(),
    'model_settings': {
      'model': name == null || name.isEmpty || name.length > 200 ? null : name,
      'temperature':
          temperature != null &&
              temperature >= device.minTemperature &&
              temperature <= device.maxTemperature
          ? temperature
          : null,
      'max_output_tokens':
          tokens != null &&
              tokens >= device.minOutputTokens &&
              tokens <= device.maxOutputTokensLimit
          ? tokens
          : null,
    },
    'prompt_version': settings.promptVersion < 1 ? 1 : settings.promptVersion,
  };
}
