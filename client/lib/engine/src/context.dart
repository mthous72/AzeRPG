/// The prompt for a turn: a port of `backend/app/engine/context.py`,
/// `campaign_context.py` and the prompt types of `providers/protocol.py`.
library;

import 'campaign_facts.dart';
import 'content_limits.dart';
import 'continuity_warnings.dart';
import 'errors.dart';
import 'followed.dart';
import 'house_rules.dart';
import 'location_proposals.dart';
import 'models.dart';
import 'move_proposals.dart';
import 'narration_style.dart';
import 'outline_progress.dart';
import 'campaign_type.dart';
import 'npc_activity.dart';
import 'play_style.dart';
import 'relationship_kind.dart';
import 'relationship_pace.dart';
import 'relationship_status.dart';
import 'fight.dart' show fightContract;
import 'feature_play.dart' show featureContract;
import 'hazard_play.dart' show hazardContract;
import 'py_text.dart';
import 'commitments.dart' show commitmentContract;
import 'standing.dart' show standingContract;
import 'schema.dart';
import 'speaker_tags.dart';
import 'world_clock.dart';
import 'starting_prompts.dart' show startingPromptsText;
import 'turn_history.dart';
import 'turn_output.dart';

/// A rough size for display: about four characters per token.
const charsPerToken = 4;

/// An approximate token count for [text], at least 1.
int estimateTokens(String text) {
  final tokens = pyLen(text) ~/ charsPerToken;
  return tokens < 1 ? 1 : tokens;
}

const engineInstructions =
    'You are the campaign director. Preserve player agency: continue the scene '
    "without deciding the player's actions.\n\n$structuredOutputContract";

const rulesInstructions =
    'Use authoritative rules results; do not invent mechanical state changes.';

class ChatMessage {
  const ChatMessage(this.role, this.content)
    : _parts = null,
      cachedPrefixLength = 0;

  /// One message holding [parts] in order, each one separated from the next
  /// by a blank line; empty parts are left out (#527).
  ///
  /// The first [cachedParts] of [parts] are the message's fixed text, the
  /// same on every turn, which a provider that supports it is asked to
  /// cache (#532): see [cachedPrefix].
  factory ChatMessage.joined(
    String role,
    Iterable<String> parts, {
    int cachedParts = 0,
  }) {
    final given = parts.toList();
    final kept = List<String>.unmodifiable(
      given.where((part) => part.isNotEmpty),
    );
    final cached = given
        .take(cachedParts)
        .where((part) => part.isNotEmpty)
        .join('\n\n');
    return ChatMessage._(role, kept.join('\n\n'), kept, cached.length);
  }

  const ChatMessage._(
    this.role,
    this.content,
    this._parts,
    this.cachedPrefixLength,
  );

  /// `system` or `user`.
  final String role;
  final String content;
  final List<String>? _parts;

  /// How many characters at the start of [content] are its fixed text, to
  /// be cached (#532); 0 for none.
  final int cachedPrefixLength;

  /// The pieces [content] was joined from (see [ChatMessage.joined]), or
  /// [content] alone (#527). The Last prompt view splits each one into its
  /// layers on its own, so text with no heading, such as the player's
  /// action, is not read as part of the layer before it.
  List<String> get parts => _parts ?? [content];

  /// The fixed text at the start of [content], the same on every turn of a
  /// campaign, or null when the message has none (#532). A client whose
  /// provider supports it marks it for caching; [content] after it is the
  /// per-turn text, never marked.
  String? get cachedPrefix =>
      cachedPrefixLength == 0 ? null : content.substring(0, cachedPrefixLength);

  /// The key, in [toRequest], that holds [cachedPrefixLength] (#532). Only
  /// the app's own clients read it; they never send it.
  static const cachedPrefixKey = 'azerpg_cached_prefix_length';

  /// The message as stored in fixtures and compared in tests: its role and
  /// its content.
  Map<String, String> toJson() => {'role': role, 'content': content};

  /// The message as given to a chat client: [toJson], and the length of
  /// its [cachedPrefix] when it has one, under [cachedPrefixKey] (#532).
  Map<String, String> toRequest() => {
    ...toJson(),
    if (cachedPrefixLength > 0) cachedPrefixKey: '$cachedPrefixLength',
  };
}

/// Model settings for one request.
class ModelOverrides {
  const ModelOverrides({
    required this.model,
    required this.temperature,
    required this.maxOutputTokens,
  });

  final String model;
  final double temperature;
  final int maxOutputTokens;
}

/// A role-separated prompt (ADR-006).
///
/// Protected layers travel as `system` messages; campaign context and the
/// player's input are `user` messages, so they cannot pose as
/// instructions. A story turn's prompt is one of each (#527).
class TurnPrompt {
  const TurnPrompt(this.messages, [this.model]);

  final List<ChatMessage> messages;
  final ModelOverrides? model;

  String get text =>
      [for (final message in messages) '<${message.role}>\n${message.content}']
          .join('\n\n');
}

class ContextAssembly {
  const ContextAssembly(this.layers, {this.turnText = ''});

  final List<PromptLayer> layers;

  /// The engine's per-turn instructions (see [ProtectedInstructions.turn],
  /// #532): protected, sent last in the system message, under the heading
  /// [turnHeading]. Empty when there are none.
  final String turnText;

  /// The heading of [turnText] (#532).
  static const turnHeading = 'this turn';

  String get text => [
    _join(layers),
    _turnSection,
  ].where((part) => part.isNotEmpty).join('\n\n');

  /// Engine, SX-5, rules and safety layers, then [turnText]: sent as the
  /// system message.
  String get protectedText =>
      [fixedText, _turnSection].where((part) => part.isNotEmpty).join('\n\n');

  /// The engine, SX-5, rules and safety layers alone: the protected text
  /// that is the same on every turn of a campaign, which a provider can
  /// cache (#532). [turnText] follows it.
  String get fixedText => _join(layers.where((layer) => layer.protected));

  /// Campaign, character and scene layers: written by the player, sent as
  /// user content.
  String get contextText => _join(layers.where((layer) => !layer.protected));

  String get _turnSection =>
      turnText.isEmpty ? '' : '[$turnHeading]\n$turnText';

  static String _join(Iterable<PromptLayer> layers) => [
    for (final layer in layers)
      if (layer.content.isNotEmpty) '[${layer.name}]\n${layer.content}',
  ].join('\n\n');
}

/// The protected layers' text: sent as the system message, never edited by
/// players.
class ProtectedInstructions {
  const ProtectedInstructions({
    required this.engine,
    required this.sx5,
    required this.rules,
    required this.safety,
    this.turn = '',
  });

  /// The engine's instructions that are the same on every turn of a
  /// campaign.
  final String engine;
  final String sx5;
  final String rules;
  final String safety;

  /// The engine's instructions that change from turn to turn, such as the
  /// hidden facts and places this turn names and the active beat's
  /// contract (#532). They go after every other protected layer, so the
  /// text before them stays the same and can be cached.
  final String turn;
}

class ContextAssembler {
  const ContextAssembler(this.instructions, {this.env = const EngineEnv()});

  final ProtectedInstructions instructions;
  final EngineEnv env;

  /// The prompt layers for a turn; the NPC state comes from the campaign.
  /// [primaryNpc] is null for a campaign with no primary NPC (#432).
  ContextAssembly assemble(
    Campaign campaign,
    Character? userCharacter,
    Character? primaryNpc, {
    String sceneContext = '',
  }) {
    final settings = campaign.promptSettings;
    PromptLayer layer(String name, String content, {bool protected = false}) =>
        PromptLayer.validate({
          'name': name,
          'content': content,
          'protected': protected,
        }, env);
    final campaignText = [
      campaign.title,
      campaign.premise,
      settings.storyTone,
      settings.worldRules,
      settings.customInstructions,
    ].where((part) => part.isNotEmpty).join('\n');
    return ContextAssembly(turnText: instructions.turn, [
      layer(PromptLayerName.engine, instructions.engine, protected: true),
      layer(PromptLayerName.sx5, instructions.sx5, protected: true),
      layer(PromptLayerName.campaign, campaignText),
      layer(
        PromptLayerName.character,
        _characterLayer(userCharacter, primaryNpc, campaign.primaryNpcState),
      ),
      layer(PromptLayerName.scene, sceneContext),
      layer(PromptLayerName.rules, instructions.rules, protected: true),
      layer(PromptLayerName.safety, instructions.safety, protected: true),
    ]);
  }

  /// The two characters, plus only what the player may know of the NPC's
  /// state. With no primary NPC, only the user character. The NPC's
  /// memories are campaign facts (#600), listed with the others (see
  /// `knownFactsText`), so they are not repeated here.
  static String _characterLayer(
    Character? userCharacter,
    Character? primaryNpc,
    NpcState? state,
  ) {
    // A game master story has no user character (#780).
    final user = userCharacter == null
        ? ''
        : 'User character: ${userCharacter.name}\n'
              '${userCharacter.description}';
    if (primaryNpc == null) return user;
    final text =
        '${user.isEmpty ? '' : '$user\n'}'
        'Primary NPC: ${primaryNpc.name}\n'
        '${primaryNpc.description}';
    if (state == null) return text;
    final relationships = [
      for (final item in state.relationshipRecords)
        if (item.visibility == Visibility.player)
          '${item.label}: ${_pyNumber(item.json['value'] as num)}',
    ].join('\n');
    final facts = [
      for (final fact in state.worldFacts)
        if (fact.visibility == Visibility.player) fact.statement,
    ].join('\n');
    // Only when the story has set them (#836), so a state without them
    // reads as before.
    final activity = state.currentActivity;
    final pursuit = state.pursuit;
    return '$text\n'
        'NPC public goals: ${state.goals.join(', ')}\n'
        'NPC public knowledge: ${state.knowledge.join(', ')}\n'
        // Written as Python prints a dict, as the backend's prompt has it.
        'NPC emotions: ${pyFloatMapRepr(state.emotions)}\n'
        'Public relationships: $relationships\n'
        'Public world facts: $facts'
        '${activity == null ? '' : '\nNPC current activity: $activity'}'
        '${pursuit == null ? '' : '\nNPC current pursuit: $pursuit'}';
  }
}

/// [value] as Python prints it: a whole number without a decimal point.
String _pyNumber(num value) =>
    value is int ? '$value' : pyFloatRepr(value.toDouble());

class LoadedCampaignContext {
  const LoadedCampaignContext(this.assembly);

  final ContextAssembly assembly;

  /// The exact prompt sent for a turn: one system message, then one user
  /// message (#527), so a server whose chat template wants a single leading
  /// system message and alternating roles takes it.
  ///
  /// The user message is the campaign context, then [history] (the earlier
  /// turns, as player content), then the player's action, each separated
  /// by a blank line. [action] is sent in place of "Player action: …", as
  /// the opening turn does.
  ///
  /// [checkResult], the engine's result of a check rolled for this turn
  /// (see `checkResultInstruction`), is engine authority, so it goes in the
  /// system message: last, after the protected layers, as its own part
  /// (#527).
  ///
  /// [actionNote] (see `echoDirective`, #1241) follows the player's action,
  /// then [nameNote] (see `stockNameNote`, #1442), and [wordingNote] (see
  /// `overusedWordingText`) goes last of all.
  ///
  /// The system message starts with the fixed protected text
  /// ([ContextAssembly.fixedText]), the same on every turn of the campaign,
  /// marked as its cached prefix (#532); the per-turn instructions and the
  /// check result follow it.
  TurnPrompt turnPrompt(
    String playerInput, {
    ModelOverrides? model,
    TurnHistory? history,
    String? action,
    String? checkResult,
    String wordingNote = '',
    String actionNote = '',
    String nameNote = '',
  }) {
    return TurnPrompt([
      ChatMessage.joined('system', [
        assembly.fixedText,
        if (assembly.turnText.isNotEmpty)
          '[${ContextAssembly.turnHeading}]\n${assembly.turnText}',
        ?checkResult,
      ], cachedParts: 1),
      ChatMessage.joined('user', [
        assembly.contextText,
        history?.text ?? '',
        action ?? 'Player action: $playerInput',
        actionNote,
        nameNote,
        wordingNote,
      ]),
    ], model);
  }
}

/// The campaign's model settings; a field the campaign leaves unset uses
/// [defaults].
ModelOverrides effectiveModelSettings(
  Campaign campaign, {
  ModelOverrides defaults = const ModelOverrides(
    model: defaultModel,
    temperature: defaultTemperature,
    maxOutputTokens: defaultMaxOutputTokens,
  ),
}) {
  final chosen = campaign.promptSettings.modelSettings;
  return ModelOverrides(
    model: chosen.model ?? defaults.model,
    temperature: chosen.temperature ?? defaults.temperature,
    maxOutputTokens: chosen.maxOutputTokens ?? defaults.maxOutputTokens,
  );
}

/// The context for a turn of [campaign].
///
/// [user] and [npc] are the campaign's two characters, or null where one
/// cannot be found. [sx5Instructions] is the SX-5 framework's text, which
/// the caller has already loaded. Throws a [TurnContextError] when a
/// character is missing or has the wrong role. A campaign with no primary
/// NPC (#432) needs no [npc], and its prompt names none.
///
/// With [beatProgress], a turn whose [beat] is active also asks the model
/// to say when the beat is finished (see `advanceOutline`). The backend's
/// prompt has no such part, so it is off unless asked for. [mechanics]
/// (see `mechanicsInstructions`) is added to the engine's instructions the
/// same way.
///
/// With [campaignFacts], the model is also told how to propose campaign
/// facts (see `applyFactProposals`), and [knownFacts], the facts the
/// player may know (see `knownFactsText`), ends the scene context. Both
/// are the device's own, like [beatProgress]. [pinnedFacts], the visible
/// pinned facts (see `pinnedFactsText`, #487), goes just before
/// [knownFacts]; [searchedMemory], the matches of a search of the stored
/// facts and older turns by the player's action (see `searchedMemoryText`,
/// #998), follows [knownFacts]; [hiddenPinnedFacts], the hidden ones (see
/// `hiddenPinnedFactsText`), follows the facts contract in the engine's
/// protected instructions, only with [campaignFacts], so it never reaches
/// the player's context. [hiddenFacts], the hidden facts this turn names,
/// lore or not, then those about the primary NPC (see `hiddenFactsText`,
/// #474, #522, #658), follows [hiddenPinnedFacts] the same way. [npcPrivateNotes], the primary NPC's
/// private notes (see `npcPrivateNotesText`, #522), follows [hiddenFacts]
/// in the protected instructions, only when the campaign has a primary NPC,
/// so it never reaches the player's context either. [guardedTopics], what the
/// primary NPC does not talk about (see `guardedTopicsText`, #1401), follows
/// them the same way.
/// With [continuity], the model
/// is also asked to report contradictions (see `continuityWarnings`).
/// [cast], the campaign's other NPCs (see `castText`), goes in the scene
/// context before the known facts; it is the device's own too.
/// [storyDetails], the characters' backgrounds and speech styles, the
/// primary NPC's card personality and goals, core traits, and everyone's
/// pronouns (see `storyDetailsText`, `cardNatureText`, `coreTraitsText` and
/// `pronounsText`), goes after the cast, the same way.
/// [exampleDialogue], the primary NPC's example lines (see
/// `exampleDialogueText`, #1031), goes after [storyDetails].
///
/// With [locations], the model is also told how to propose places (see
/// `applyLocationProposals`), and [knownPlaces], the places the player may
/// know (see `knownPlacesText`), ends the scene context, after the known
/// facts. [hiddenPlaces], the places the player does not know yet (see
/// `hiddenPlacesText`), follows the location contract in the engine's
/// protected instructions, so it never reaches the player's context.
/// [currentPlace], the place the scene is at (see `currentPlaceText`), goes
/// just before [knownPlaces], and the model is also told how to propose a
/// move (see `applyMoveProposals`). [scenePlace], where the outline plans
/// the active scene (see `scenePlaceText`, #352), follows [hiddenPlaces] in
/// the engine's protected instructions too. All of these are the device's
/// own, like [campaignFacts].
///
/// With [narrative], the campaign is played with no game mechanics (see
/// [PlayStyle]): [narrativeInstructions] take the rules layer's place, and
/// the contradictions asked for name no hit points. The caller passes no
/// [mechanics] for it.
///
/// [houseRules], the campaign's house rules (see `houseRulesText`, #670),
/// follow the play style's rules in the protected rules layer, which is in
/// the fixed text (#532). They come before the safety layer and cannot
/// change it. Empty, the rules layer is as before.
///
/// [contentLimits], the campaign's structured content limits (see
/// `contentLimitsText`), follows the content boundaries in the protected
/// safety layer, so campaign instructions cannot override it. It is the
/// device's own, so it is empty unless given.
///
/// With [relationship], the campaign is relationship roleplay (see
/// [CampaignType]): [relationshipInstructions] join the engine's
/// instructions, and an active beat is finished when the relationship
/// changes ([relationshipBeatContract]). The model is also told where to
/// keep how the NPC feels about the player character
/// ([relationshipScoreContract]), so the player can be shown it.
/// [relationshipStart], the band the relationship started in (#648), adds
/// [relationshipStartInstructions] when it is not
/// [RelationshipBand.uncertain], so the model narrates an existing
/// relationship. While the relationship is one the player set during play,
/// [relationshipSetInstructions] join the turn's instructions; otherwise
/// [relationshipNowInstructions] do, so every turn states how the NPC feels
/// now (#1045). [relationshipRecentInstructions] follows, with why it stands
/// there (#1047).
///
/// A game master story that is a relationship follows [npc] and [partner],
/// two NPCs (#783): [gameMasterRelationshipInstructions] take
/// [relationshipInstructions]' place, and how each feels about the other is
/// kept ([relationshipScoreContract] for [npc], and
/// [gameMasterRelationshipReverseContract] for [partner]). Each turn states
/// both feelings; [partnerScore] is how [partner] feels about [npc], from
/// their relationship fact, or null when there is none.
///
/// [relationshipKind] and [relationshipStatus] are what the two are to each
/// other (#1146): with a kind, the model is told both and may propose a change
/// ([relationshipStatusContract]).
///
/// With [narrationStyle], the model is told how to write the narration
/// ([narrationStyleContract]): third person, answering the action, with no
/// closing question or list of choices, and how to read the player's
/// action ([playerInputConventions], #745): asterisks for actions and
/// thoughts, parentheses for notes to the narrator. Both follow the
/// engine's own instructions, in either play style. They are the device's
/// own, so they are off unless asked for.
///
/// [startingPrompts], dealt for the turn (see `dealStartingPrompts`, #834),
/// are offered to the model in the turn text. [npcRules] false leaves the
/// NPC behaviour rules out of [narrationStyleContract]. With [npcActivity]
/// the model is told about the NPC's `current_activity` and `pursuit`
/// (#836, see `npcActivityContract`). [openingIdea], how the story opens
/// (see `openingIdeaText`), goes last in the turn text. [sceneDanger], any
/// encounter (see `sceneDangerText`), goes after it.
/// [fight], the fight under way (see `fightText`, #1081) or '' for none, adds
/// [fightContract]; null when the campaign keeps none.
/// [hazards], those at the current place (see `hazardsHereText`, #1128) or ''
/// for none, adds [hazardContract]; null when the campaign keeps none.
/// [features] does the same for the locks and secrets (`featuresHereText`),
/// with [featureContract]. [standing] is how people and things stand (see
/// `standingText`); [reportStanding] adds [standingContract], for a turn with no
/// check decision to say what changed. [commitments], the promises still open
/// (see `commitmentsText`, #1152) or '' for none, adds [commitmentContract];
/// null when the campaign keeps none. [commitmentCue] goes last.
LoadedCampaignContext loadCampaignContext({
  required Campaign campaign,
  required Character? user,
  required Character? npc,
  required String sx5Instructions,
  Character? partner,
  Scene? scene,
  Beat? beat,
  bool beatProgress = false,
  String mechanics = '',
  bool campaignFacts = false,
  String cast = '',
  String storyDetails = '',
  String exampleDialogue = '',
  String pinnedFacts = '',
  String knownFacts = '',
  String searchedMemory = '',
  String hiddenPinnedFacts = '',
  String hiddenFacts = '',
  String npcPrivateNotes = '',
  String guardedTopics = '',
  bool locations = false,
  String currentPlace = '',
  String knownPlaces = '',
  String hiddenPlaces = '',
  String scenePlace = '',
  bool continuity = false,
  bool narrative = false,
  String houseRules = '',
  String contentLimits = '',
  String whosThere = '',
  bool relationship = false,
  String relationshipStart = RelationshipBand.uncertain,
  double? partnerScore,
  NpcState? partnerState,
  List<FollowedFeeling> followed = const [],
  String relationshipPace = RelationshipPace.steady,
  String relationshipKind = RelationshipKind.open,
  String? relationshipStatus,
  bool arcEnding = false,
  bool raisePursuit = false,
  bool narrationStyle = false,
  bool npcRules = true,
  bool npcActivity = false,
  String openingIdea = '',
  String sceneDanger = '',
  String worldClock = '',
  String deadPlayer = '',
  String? fight,
  String? hazards,
  String? features,
  String standing = '',
  bool reportStanding = false,
  String? commitments,
  String commitmentCue = '',
  List<String> startingPrompts = const [],
  SpeakerCast? speakerCast,
  EngineEnv env = const EngineEnv(),
}) {
  final gameMaster = campaign.isGameMaster;
  if (gameMaster
      ? user != null
      : user == null || user.role != CharacterRole.user) {
    throw const TurnContextError(
      "The campaign's player character is missing.",
      code: TurnContextError.characterMissing,
    );
  }
  // A campaign may have no primary NPC (#432); one it names must be there.
  final primary = campaign.primaryNpcId == null ? null : npc;
  if (campaign.primaryNpcId != null &&
      (npc == null || npc.role != CharacterRole.npc)) {
    throw const TurnContextError(
      "The campaign's primary NPC is missing.",
      code: TurnContextError.characterMissing,
    );
  }
  final sceneContext = [
    if (scene != null) 'Scene: ${scene.title}\nObjective: ${scene.objective}',
    if (beat != null) 'Beat: ${beat.title}\nObjective: ${beat.objective}',
    if (cast.isNotEmpty) cast,
    if (storyDetails.isNotEmpty) storyDetails,
    if (exampleDialogue.isNotEmpty) exampleDialogue,
    if (pinnedFacts.isNotEmpty) pinnedFacts,
    if (knownFacts.isNotEmpty) knownFacts,
    if (searchedMemory.isNotEmpty) searchedMemory,
    if (locations && currentPlace.isNotEmpty) currentPlace,
    if (locations && knownPlaces.isNotEmpty) knownPlaces,
    if (standing.isNotEmpty) standing,
  ].join('\n');
  final activeBeat = beatProgress && beat?.status == BeatStatus.active;
  final speakers = speakerCast == null || speakerCast.isEmpty
      ? null
      : speakerCast;
  final pair = gameMaster && relationship && primary != null && partner != null;
  final other = user ?? partner;
  final hasKind =
      relationship &&
      primary != null &&
      other != null &&
      relationshipKind != RelationshipKind.open;
  final protected = ProtectedInstructions(
    // The same on every turn of the campaign (#532).
    engine: [
      gameMaster
          ? gameMasterEngineInstructions(gameMasterStructuredOutputContract)
          : engineInstructions,
      if (narrationStyle && user != null)
        narrationStyleContract(user.name, npcRules: npcRules),
      if (narrationStyle && user != null) playerInputConventions(user.name),
      if (narrationStyle && gameMaster) gameMasterNarrationContract,
      if (narrationStyle && gameMaster) gameMasterInputConventions,
      // Hidden tags saying who speaks each quoted line (#895).
      if (speakers != null) speakerTagContract,
      if (relationship && !gameMaster) relationshipInstructions,
      if (pair) gameMasterRelationshipInstructions(primary.name, partner.name),
      if (pair) relationshipScoreContract(primary.name, partner.name),
      if (pair)
        gameMasterRelationshipReverseContract(primary.name, partner.name),
      if (relationship && primary != null && user != null)
        relationshipScoreContract(primary.name, user.name),
      if (relationship && primary != null && user != null)
        if (relationshipStartInstructions(
              primary.name,
              user.name,
              relationshipStart,
            )
            case final start when start.isNotEmpty)
          start,
      if (relationship &&
          primary != null &&
          RelationshipPace.instructions(relationshipPace).isNotEmpty)
        RelationshipPace.instructions(relationshipPace),
      if (hasKind)
        relationshipStatusContract(
          primary.name,
          other.name,
          relationshipKind,
          playerIsOne: user != null,
        ),
      // More characters the player follows (#1158).
      if (relationship &&
          primary != null &&
          user != null &&
          followed.isNotEmpty) ...[
        followedInstructions([
          for (final other in followed) other.name,
        ], user.name),
        for (final other in followed)
          followedScoreContract(other.name, user.name),
        followedBetweenContract([
          primary.name,
          for (final other in followed) other.name,
        ]),
      ],
      if (npcActivity && primary != null) npcActivityContract,
      if (campaignFacts) campaignFactsContract,
      if (locations) locationContract,
      if (locations) moveContract,
      if (fight != null) fightContract,
      if (hazards != null) hazardContract,
      if (features != null) featureContract,
      if (reportStanding) standingContract,
      // Time in the story (#1110).
      if (worldClock.isNotEmpty) worldClockContract,
      if (commitments != null) commitmentContract,
      if (continuity)
        narrative ? narrativeContinuityContract : continuityContract,
    ].join('\n\n'),
    // What changes from turn to turn, after every other protected layer,
    // so the text before it can be cached (#532). The mechanics hold the
    // characters' current hit points and the cast in the scene.
    turn: [
      if (speakers != null) speakerListText(speakers),
      if (activeBeat) beatProgressContract,
      if (relationship && activeBeat) relationshipBeatContract,
      if (relationship &&
          activeBeat &&
          user != null &&
          primary != null &&
          beat?.relationshipDirection == BeatDirection.colder)
        strainBeatInstructions(primary.name),
      // How the relationship stands now (#1045), per turn so the fixed text
      // does not change with it. Until a turn moves it on, a status the
      // player set during play (#648) is stated as theirs.
      if (relationship && primary != null && user != null)
        switch (relationshipSetInstructions(
          campaign.primaryNpcState,
          primary.name,
          user.name,
        )) {
          '' => relationshipNowInstructions(
            primary.name,
            user.name,
            playerScore(campaign.primaryNpcState?.relationships, user.name),
          ),
          final set => set,
        },
      // Why it stands there (#1047). Director only: the reasons are not the
      // player's to read.
      if (relationship && primary != null && (user ?? partner) != null)
        if (relationshipRecentInstructions(
              campaign.primaryNpcState,
              primary.name,
              (user ?? partner)!.name,
            )
            case final recent when recent.isNotEmpty)
          recent,
      if (relationship && primary != null && user != null)
        ...followedNowInstructions(followed, user.name),
      if (pair) ...[
        relationshipNowInstructions(
          primary.name,
          partner.name,
          playerScore(campaign.primaryNpcState?.relationships, partner.name),
        ),
        relationshipNowInstructions(partner.name, primary.name, partnerScore),
        // Why the second stands there too (#1159).
        if (relationshipRecentInstructions(
              partnerState,
              partner.name,
              primary.name,
            )
            case final recent when recent.isNotEmpty)
          recent,
      ],
      if (hasKind)
        relationshipStatusNowInstructions(
          primary.name,
          other.name,
          RelationshipStatus.read(relationshipStatus, relationshipKind),
        ),
      if (mechanics.isNotEmpty) mechanics,
      if (deadPlayer.isNotEmpty) deadPlayer,
      if (worldClock.isNotEmpty) worldClock,
      if (commitments != null && commitments.isNotEmpty) commitments,
      // Who is in the scene, when a child could be (#1049).
      if (whosThere.isNotEmpty) whosThere,
      if (campaignFacts && hiddenPinnedFacts.isNotEmpty) hiddenPinnedFacts,
      if (campaignFacts && hiddenFacts.isNotEmpty) hiddenFacts,
      if (primary != null && npcPrivateNotes.isNotEmpty) npcPrivateNotes,
      if (primary != null && guardedTopics.isNotEmpty) guardedTopics,
      if (locations && hiddenPlaces.isNotEmpty) hiddenPlaces,
      if (hazards != null && hazards.isNotEmpty) hazards,
      if (features != null && features.isNotEmpty) features,
      if (locations && scenePlace.isNotEmpty) scenePlace,
      // The engine's draw of what the NPCs do (#835), chosen for this turn.
      if (openingIdea.isNotEmpty) openingIdea,
      if (sceneDanger.isNotEmpty) sceneDanger,
      if (fight != null && fight.isNotEmpty) fight,
      // The ending the player chose once the arc finished (#1156).
      if (arcEnding && relationship && primary != null && user != null)
        arcEndingInstructions(primary.name, user.name),
      // Dealt each turn, so after everything that is cached (#834).
      if (startingPrompts.isNotEmpty) startingPromptsText(startingPrompts),
      // The NPC comes back to their own aim (#1150): last, where a small
      // model heeds it, and not on the turn that ends the story.
      if (raisePursuit &&
          commitmentCue.isEmpty &&
          !arcEnding &&
          npcActivity &&
          primary != null)
        if (campaign.primaryNpcState?.pursuit case final pursuit?)
          pursuitCue(primary.name, pursuit),
      // Or to a promise whose time has come (#1152), in its place.
      if (commitmentCue.isNotEmpty && !arcEnding) commitmentCue,
    ].join('\n\n'),
    sx5: sx5Instructions,
    rules: withHouseRules(
      narrative ? narrativeInstructions : rulesInstructions,
      houseRules,
    ),
    safety: withContentLimits(
      campaign.promptSettings.contentBoundaries,
      contentLimits,
    ),
  );
  // A game master story has no player: the protected text written for one
  // says reader, character or game master instead (#780).
  final instructions = gameMaster
      ? ProtectedInstructions(
          engine: gameMasterWording(protected.engine),
          turn: gameMasterWording(protected.turn),
          sx5: gameMasterWording(protected.sx5),
          rules: gameMasterWording(protected.rules),
          safety: gameMasterWording(protected.safety),
        )
      : protected;
  return LoadedCampaignContext(
    ContextAssembler(
      instructions,
      env: env,
    ).assemble(campaign, user, primary, sceneContext: sceneContext),
  );
}
