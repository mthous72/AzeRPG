import 'dart:convert';
import 'dart:math';

import '../../explicit_feature.dart';
import '../campaigns/player_switch.dart';
import '../../engine/engine.dart';
import '../../engine/src/proposal_applier.dart' show ProposalRejection;
import '../campaign_settings_randomizer.dart';
import '../characters/card_greetings.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database.dart';
import 'campaign_opening.dart';
import 'current_place.dart';
import 'local_turn_store.dart';
import 'turn_context.dart';
import 'turn_lookup.dart';
import 'turn_provider.dart';

export '../engine_campaign.dart' show enginePromptSettings;
export 'turn_context.dart';

/// The engine's part of a turn played on this device (ADR-009): the prompt
/// a direct turn sends, and what both direct and offline turns do with the
/// reply. It ports the retired backend's `TurnGenerator` and
/// `TurnApplicationService`.
///
/// A turn is played in three steps: [loadTurn], then for a turn that
/// calls a model [prompt], then [save] with the whole reply. The
/// [TurnContext] [loadTurn] gives is passed to each step, so the campaign
/// and its characters are read once a turn (#575).
class DeviceTurnEngine {
  /// What the player is told when a turn finished [finished] and play
  /// moved to [next], or to the end of the outline when [next] is null.
  static String beatSummary(Beat finished, OutlinePosition? next) {
    final what = switch (finished.status) {
      BeatStatus.completed => 'Beat completed',
      BeatStatus.skipped => 'Beat skipped',
      _ => 'Beat no longer possible',
    };
    final then = next == null
        ? 'The outline is finished.'
        : 'Next: ${next.beat.title}';
    return '$what: ${finished.title}. $then';
  }

  DeviceTurnEngine(
    this._store, {
    this.env = const EngineEnv(),
    this.explicitModeAllowed = explicitModeBuild,
    this.heatStyle,
    this.npcRules = true,
    this.dealPrompts = startingPromptsDefault,
    this.meaning,
  });

  /// Finds memories close in meaning to the action (#1088); null without
  /// an on-device model.
  final MeaningScores? meaning;

  /// The NPC behaviour rules in the narration style, and the starting
  /// points dealt each turn (#834).
  final bool npcRules;
  final bool dealPrompts;

  /// The campaign is not in the local database.
  static const campaignNotFound = 'campaign_not_found';

  /// The campaign, a character or its engine state is stored in a form the
  /// engine cannot read.
  static const campaignInvalid = 'campaign_invalid';

  /// The turn itself is not acceptable, such as an empty action on a
  /// player's turn. (An opening turn has no action: see [save].)
  static const turnInvalid = 'turn_invalid';

  static const _campaignInvalidMessage =
      "This campaign's saved data could not be read.";

  final LocalTurnStore _store;

  CharacterLookup _look(TurnContext context) =>
      CharacterLookup(context, _store.engineState, env);
  final EngineEnv env;

  /// Whether this build offers Explicit mode (#676); without it, a
  /// campaign with it on plays with the default limits.
  final bool explicitModeAllowed;

  /// Which wording Explicit mode's heat text uses (a `HeatStyle` value); the
  /// build's `AZERPG_HEAT_STYLE`, `standard` by default.
  final String? heatStyle;

  /// A turn of [campaignId] as it begins (see [TurnContext]): the stored
  /// campaign row, read once, the campaign the engine reads from it, with
  /// its primary NPC's state, and the campaign's characters and their
  /// cards.
  ///
  /// The stored row is the device's own shape, so only the fields the
  /// engine knows are passed on. Throws a [TurnStreamException] with the
  /// code [campaignNotFound] or [campaignInvalid]. A player character or
  /// primary NPC the engine cannot read does not throw here (see
  /// [TurnContext.charactersReadable]): the steps that need them do.
  Future<TurnContext> loadTurn(String campaignId, TurnTrace trace) async {
    final context = await _readable(trace, () => _contextOf(campaignId));
    if (context == null) {
      throw TurnStreamException(
        'This campaign is not on this device.',
        requestId: trace.requestId,
        code: campaignNotFound,
      );
    }
    return context;
  }

  /// [input] as the turn's input: a game master who sends nothing (#780)
  /// continues the story, which is sent, stored and shown as
  /// [gameMasterContinueDirection]. A player's input is as it is, and an
  /// empty one is still refused when the turn is saved.
  static String turnInput(TurnContext context, String input) =>
      context.campaign.isGameMaster && input.trim().isEmpty
      ? gameMasterContinueDirection
      : input;

  /// [campaignId]'s [TurnContext], or null when it is not stored. Throws an
  /// [EngineValueError] or a [TypeError] when the row cannot be read.
  Future<TurnContext?> _contextOf(String campaignId) async {
    final row = await _store.campaign(campaignId);
    if (row == null) return null;
    final campaign = await _store.engineCampaignOf(campaignId, row, env: env);
    final cards = <String, Map<String, dynamic>?>{};
    Future<Map<String, dynamic>?> card(String id) async => cards.containsKey(id)
        ? cards[id]
        : cards[id] = await _store.characterIn(row, id);
    var readable = true;
    Future<Character?> character(String? id) async {
      if (id == null) return null;
      try {
        return _characterOf(id, await card(id));
      } on EngineValueError {
        readable = false;
      } on TypeError {
        readable = false;
      }
      return null;
    }

    final user = await character(campaign.userCharacterId);
    final npc = await character(campaign.primaryNpcId);
    // Every character of the campaign, not only those a turn uses (#1049).
    final ages = castAges([
      for (final id in [
        ?campaign.userCharacterId,
        ?campaign.primaryNpcId,
        ...additionalNpcIds(row),
      ])
        (
          id: id,
          role: id == campaign.userCharacterId
              ? CastRole.player
              : id == campaign.primaryNpcId
              ? CastRole.primaryNpc
              : CastRole.npc,
          card: await card(id),
        ),
    ]);
    // Who of the children is there, from the turns so far.
    final presence = scenePresence(
      ages.minors,
      await _store.listTurns(campaignId),
      row[sceneEditKey],
    );
    return TurnContext(
      campaign: campaign,
      row: row,
      user: user,
      npc: npc,
      cast: await _cast(row, [user, npc], card),
      cards: cards,
      charactersReadable: readable,
      ages: ages,
      presence: presence,
      explicitModeAllowed: explicitModeAllowed,
      relationshipStatus: await _savedStatus(campaign),
    );
  }

  Future<String?> _savedStatus(Campaign campaign) async =>
      switch (campaign.primaryNpcId) {
        final id? => _store.engineState.relationshipStatus(campaign.id, id),
        null => null,
      };

  /// What an opening turn of [campaign] is made from: the two characters'
  /// names, the premise and opening hook, and a card greeting with its
  /// macros filled (see `fillGreetingMacros`), or null when neither card has
  /// one. Throws a [TurnStreamException] with `context_character_missing`
  /// when a character is gone, and [campaignInvalid] when stored data cannot
  /// be read.
  ///
  /// The greeting is from the player character's card when the campaign's
  /// `opening_user_greeting` is set and that card has one (#477), else from
  /// the primary NPC's card (with the campaign's `opening_greeting`), else
  /// from the player character's card. Within a card, `chooseCardGreeting`
  /// picks it. A campaign with no primary NPC (#432) has no NPC name.
  Future<OpeningContext> openingContext(TurnContext context, TurnTrace trace) =>
      _readable(trace, () async {
        if (!context.charactersReadable) throw _invalid(trace);
        final campaign = context.campaign;
        final user = context.user;
        final npcId = campaign.primaryNpcId;
        final npc = context.npc;
        if (campaign.isGameMaster) return _gameMasterOpening(context, trace);
        if (user == null || user.role != CharacterRole.user) {
          throw TurnStreamException(
            "The campaign's player character is missing.",
            requestId: trace.requestId,
            code: TurnContextError.characterMissing,
          );
        }
        if (npcId != null && (npc == null || npc.role != CharacterRole.npc)) {
          throw TurnStreamException(
            "The campaign's main NPC is missing.",
            requestId: trace.requestId,
            code: TurnContextError.characterMissing,
          );
        }
        final row = context.row;
        final chosen = openingCardGreeting(
          user: context.card(campaign.userCharacterId),
          npc: npcId == null || npc == null ? null : context.card(npcId),
          chosen: campaignOpeningGreeting(row),
          chosenFromUser: campaignOpeningUserGreeting(row),
        );
        final greeting = _allowedCardText(context, chosen?.text);
        final fromUser = chosen?.fromUser ?? false;
        return OpeningContext(
          userName: user.name,
          npcName: npc?.name,
          premise: campaign.premise,
          hook: CampaignSettingsRandomizer.openingHook(
            campaign.promptSettings.storyTone,
          ),
          cardGreeting: greeting == null
              ? null
              : fillGreetingMacros(
                  greeting,
                  fromUser: fromUser,
                  userName: user.name,
                  npcName: npc?.name,
                ),
          greetingFromUser: greeting != null && fromUser,
        );
      });

  /// [text], a card's greeting, example lines, personality or goals, or null
  /// when it is sexual and not every character is a known adult (#1049), or
  /// is explicit in a build without Explicit mode (#251).
  static String? _allowedCardText(TurnContext context, String? text) =>
      text == null ||
          (!context.ages.allAdults && hasSexualContent(text)) ||
          (!context.explicitModeAllowed && hasExplicitContent(text))
      ? null
      : text;

  /// What a game master story's opening is made from (#780): the premise
  /// and opening hook, and a card greeting with its macros filled, where
  /// `{{user}}` is another NPC's name. There is no player character, so no
  /// name for one.
  Future<OpeningContext> _gameMasterOpening(
    TurnContext context,
    TurnTrace trace,
  ) async {
    final campaign = context.campaign;
    final row = context.row;
    final npc = context.npc;
    if (campaign.primaryNpcId != null &&
        (npc == null || npc.role != CharacterRole.npc)) {
      throw TurnStreamException(
        "The campaign's main NPC is missing.",
        requestId: trace.requestId,
        code: TurnContextError.characterMissing,
      );
    }
    // A premise the game master wrote opens the story; a card greeting only
    // when there is none and one was chosen (#781); with neither, the model
    // opens it.
    final greeting =
        npc == null ||
            campaign.premise.trim().isNotEmpty ||
            campaignOpeningGreeting(row) == null
        ? null
        : chooseCardGreeting(
            cardGreetings(context.card(npc.id)),
            chosen: campaignOpeningGreeting(row),
          );
    final other = [for (final member in context.cast) member.character.name]
        .firstOrNull;
    return OpeningContext(
      userName: '',
      npcName: npc?.name,
      premise: campaign.premise,
      hook: CampaignSettingsRandomizer.openingHook(
        campaign.promptSettings.storyTone,
      ),
      cardGreeting: greeting == null
          ? null
          : fillGreetingMacros(
              greeting,
              fromUser: false,
              userName: other ?? 'someone',
              npcName: npc?.name,
            ),
      gameMaster: true,
    );
  }

  /// The prompt for the next turn of [campaign], after the turns
  /// [existing]: the engine's protected layers with [sx5Instructions], the
  /// campaign and its two characters, the active scene and beat, the
  /// earlier turns and [playerInput]. The scene and beat are where the
  /// campaign's approved outline is (see `outlinePosition`); a campaign
  /// with no approved outline has none. When a beat is active the prompt
  /// also asks the model to say when the beat is finished, and the result
  /// names that beat: pass it to [save]. The prompt also lists the
  /// campaign facts the player may know and asks the model to propose new
  /// ones (see `applyFactProposals`); pinned facts (#487) come first, the
  /// visible ones in the scene context and the hidden ones only in the
  /// engine's instructions. It lists the places the player knows
  /// in the scene context, and the hidden ones only in the engine's
  /// instructions, and asks the model to propose places (see
  /// `applyLocationProposals`). The scene context names the current place
  /// when the player may know it, and the model is asked to propose a move
  /// when the scene goes elsewhere (see `applyMoveProposals`). With [check], the result of the
  /// turn's narrative check (see [decideCheck]), the prompt ends by telling
  /// the model that the result is final and the narration must follow it.
  /// The engine's instructions also give both characters' hit points and
  /// conditions, and how to propose a change to them.
  ///
  /// With [opening], the prompt is for the campaign's opening turn: the
  /// final player action is replaced by the instruction to open the
  /// campaign (see `openingInstruction`), and [playerInput] is not used.
  /// With an [openingGreeting], a card's greeting from [openingContext],
  /// the instruction is instead to rewrite it (see
  /// `rewriteGreetingInstruction`, #477). Every other message is the same.
  ///
  /// A model setting the campaign leaves unset uses [defaults]. Throws a
  /// [TurnStreamException]: `context_character_missing` when a character is
  /// gone, [campaignInvalid] when stored data cannot be read.
  ///
  /// [turnLimit] is the most earlier turns quoted (#1162).
  /// [historyBudget] caps the earlier turns' tokens (see
  /// `TurnHistory.fromTurns`); a turn lowers it to fit its model's context
  /// (#531). At 0 the prompt has no history. The result's
  /// [DeviceTurnPrompt.historyTokens] says how much the history took.
  ///
  /// The primary NPC's example lines (see `exampleDialogueText`, #1031) are
  /// sent unless [exampleDialogue] is false, as a turn asks when the prompt
  /// does not fit its model's context. [DeviceTurnPrompt.hasExamples] says
  /// whether the prompt has them.
  Future<DeviceTurnPrompt> prompt({
    required TurnContext context,
    required List<Map<String, dynamic>> existing,
    required String playerInput,
    required String sx5Instructions,
    required ModelOverrides defaults,
    required TurnTrace trace,
    RuleCheckResult? check,
    CheckAdvantage checkAdvantage = CheckAdvantage.none,
    String? checkActor,
    List<String> groupRolls = const [],
    HazardRoll? hazard,
    FeatureRoll? feature,
    Noticed? noticed,
    DeathSaveRoll? deathSave,
    List<DeathSaveRoll> deathSaves = const [],
    bool opening = false,
    OpeningContext? openingGreeting,
    int historyBudget = appHistoryTokenBudget,
    int turnLimit = historyTurnLimit,
    String? turnId,
    String? openingIdea,
    bool variety = false,
    EncounterRoll? encounter,
    FightTurn? fight,
    List<Standing>? standing,
    List<String> about = const [],
    bool exampleDialogue = true,
  }) => _readable(trace, () async {
    final campaign = context.campaign;
    // The single [deathSave] is the one-element list (#847).
    final saves = [?deathSave, ...deathSaves];
    final inspired = fight?.inspired ?? const <String>[];
    final gear = fight?.gear ?? const <String>[];
    final spells = [...?fight?.cast, ...?fight?.held];
    final approved = await _store.engineState.approvedOutline(campaign.id);
    final position = outlinePosition(approved);
    if (!context.charactersReadable) throw _invalid(trace);
    // A strain nobody has opened is kept from the story (#1453).
    final strainHeld = _holdsStrain(context, existing, position?.beat);
    trace.strainHeld = strainHeld;
    final narrative = context.narrative;
    final relationship = context.relationship;
    final user = context.user;
    final npc = context.npc;
    final cast = context.cast;
    final places = await _placeMap(campaign.id);
    final history = _history(campaign, existing);
    final playNames = _playNames(cast, places);
    final facts = await _store.engineState.campaignFacts(campaign.id, env: env);
    final names = _names([
      user,
      npc,
      for (final other in cast) other.character,
    ]);
    // The lists start at the current place; with none, at the place
    // changed last.
    // The names this turn's window and the last turns' windows say
    // (#472, #473); lore facts match their own keywords there (#474).
    final inPlay = NamesInPlay.find(
      _windowText(opening ? '' : [playerInput, ...about].join('\n'), history),
      playNames,
    );
    final sticky = NamesInPlay.find(_stickyText(history), playNames);
    // Computed once for the four fact sections below (#588).
    final sentPinned = sentPinnedFacts(facts, names);
    final past = StoryLookup(existing);
    final stands = withStanding(
      past.standing,
      standingToldAt(standing ?? const [], past.placeId),
    );
    final current = past.placeId;
    final focus = places == null
        ? null
        : (current != null && places[current] != null
              ? current
              : latestChangedPlaceId(places.locations));
    // The story summary (#475) gives the older turns; one whose last
    // turn is not in the history is not used.
    final summary = await _store.engineState.storySummary(campaign.id);
    final turns = historyBudget <= 0
        ? null
        : TurnHistory.fromTurns(
            campaign,
            history,
            budget: historyBudget,
            turnLimit: turnLimit,
            env: env,
            summary: summary == null
                ? null
                : StorySummary(
                    summary.summary,
                    throughTurnId: summary.throughTurnId,
                  ),
          );
    final pinnedFacts = pinnedFactsText(facts, names, sentPinned: sentPinned);
    final knownFacts = knownFactsText(
      facts,
      names,
      inPlay: inPlay,
      sticky: sticky,
      sentPinned: sentPinned,
    );
    // The other NPCs, and those the action, the last turns or the scene name
    // (#1405), whom the prompt describes in full.
    final members = [
      for (final other in cast)
        await _withLines(
          context,
          other,
          // As this turn's death save or attacks left them (#1412).
          dead: await _isDeadNow(context, other, saves, fight),
        ),
    ];
    final named = castNamedIn(
      [
        if (!opening) (text: [playerInput, ...about].join('\n'), typed: true),
        for (final turn in history.reversed.take(factWindowTurns)) ...[
          (text: turn.narration, typed: false),
          (text: turn.playerInput, typed: true),
        ],
        // A scene that gives only a first name does not mark them as in it.
        (text: castSceneText(position?.scene, position?.beat), typed: false),
      ],
      members,
      others: [?user?.name, ?npc?.name],
    );
    final full = castInFull(
      members,
      scene: position?.scene,
      beat: position?.beat,
      named: named,
    );
    // Only the primary NPC's card is read for examples (#1031), and for a
    // personality and goals here (#1399): the cast section has the others'.
    // A game master story has no player, so `{{user}}` there is another NPC,
    // as in its greetings.
    final npcCard = npc == null ? null : context.card(campaign.primaryNpcId);
    String filled(String text, String npcName) => fillCardMacros(
      text,
      npcName: npcName,
      userName: user?.name ?? cast.firstOrNull?.character.name ?? 'someone',
    );
    String cardText(String text) => npc == null
        ? ''
        : filled(_allowedCardText(context, text) ?? '', npc.name);
    final examples = !exampleDialogue || npc == null
        ? ''
        : exampleDialogueText(npc.name, cardText(cardExampleDialogue(npcCard)));
    final npcState = campaign.primaryNpcState;
    final nature = npc == null
        ? ''
        : cardNatureText(
            npc.name,
            // Each field is refused whole, so no part of it is sent.
            personality: [
              cardText(jsonStrings(npcCard?['personality']).join('; ')),
            ],
            goals: [cardText(jsonStrings(npcCard?['goals']).join('; '))],
            liveGoals: npcState?.goals.isNotEmpty ?? false,
            livePursuit: npcState?.pursuit?.isNotEmpty ?? false,
          );
    // The core traits (#1400) of the primary NPC, and of the other NPCs
    // described in full; never the player character's. A character's are refused
    // whole, as the fields above are.
    ({String name, List<CoreTrait> traits}) traitsOf(
      String name,
      Map<String, dynamic>? card,
    ) {
      final traits = coreTraitsOf(card);
      final text = [for (final trait in traits) '${trait.name}: ${trait.shows}']
          .join('\n');
      return (
        name: name,
        traits: [
          if (_allowedCardText(context, text) != null)
            for (final trait in traits)
              (
                name: filled(trait.name, name),
                shows: filled(trait.shows, name),
              ),
        ],
      );
    }

    final coreTraits = coreTraitsText([
      if (npc != null) traitsOf(npc.name, npcCard),
      for (final member in [...full.present, ...full.named])
        traitsOf(member.name, context.card(member.characterId)),
    ]);
    // What the primary NPC does not talk about yet (#1401), refused whole as
    // the traits are. Most campaigns that are not relationship roleplay hold
    // no score, which reads as uncertain.
    final topics = guardedTopicsOf(npcCard);
    final topicText = [
      for (final topic in topics) '${topic.topic}: ${topic.instead}',
    ].join('\n');
    final guardedTopics =
        npc == null || _allowedCardText(context, topicText) == null
        ? ''
        : guardedTopicsText(
            npc.name,
            [
              for (final topic in topics)
                (
                  topic: filled(topic.topic, npc.name),
                  instead: filled(topic.instead, npc.name),
                  opens: topic.opens,
                ),
            ],
            RelationshipBand.of(
              playerScore(
                npcState?.relationships,
                user?.name ?? context.partner?.name ?? '',
              ),
            ),
          );
    final overused = variety && !opening
        ? overusedWording(
            [for (final turn in history) turn.narration],
            names: [
              campaign.title,
              ?user?.name,
              ?npc?.name,
              for (final other in cast) other.character.name,
              for (final place in places?.locations ?? const <Location>[])
                place.name,
            ],
            people: [
              ?user?.name,
              ?npc?.name,
              for (final other in cast) other.character.name,
            ],
            // A game master's directions are not something said (#780).
            actions: user == null
                ? const []
                : [for (final turn in history) turn.playerInput],
            action: playerInput,
          )
        : const OverusedWording();
    trace.overusedWordings = overused.count;
    // What the player's action names that the lists above left out
    // (#998): older turns are those the history does not quote.
    final older = turns == null
        ? history
        : history.sublist(0, history.length - turns.recent.length);
    final shown = '$pinnedFacts\n$knownFacts';
    final similarity = opening
        ? const <String, double>{}
        : await _similarity(campaign.id, playerInput, () {
            return searchCandidateTexts(
              facts: facts,
              names: names,
              olderTurns: older,
              shown: shown,
            );
          });
    final cards = [
      for (final id in [
        campaign.userCharacterId,
        ?campaign.primaryNpcId,
        for (final other in cast) other.character.id,
      ])
        context.card(id),
    ];
    final deadName = await deadPlayer(context);
    final promises = context.relationship
        ? savedCommitments(
            existing,
            removed: context.row[removedCommitmentsKey],
          )
        : const <Commitment>[];
    final LoadedCampaignContext loaded;
    try {
      loaded = loadCampaignContext(
        campaign: campaign,
        user: user,
        npc: npc,
        sx5Instructions: sx5Instructions,
        scene: strainHeld ? null : position?.scene,
        beat: strainHeld ? null : position?.beat,
        beatProgress: true,
        closingBeat: !opening && _closesBeat(context, position?.beat, existing),
        narrationStyle: true,
        npcRules: npcRules,
        npcActivity: true,
        openingIdea: openingIdeaText(openingIdea),
        sceneDanger: encounter == null
            ? ''
            : sceneDangerText(encounter, struck: fight?.struck),
        worldClock: worldClockText(savedWorldClock(existing)),
        // The promises still open, for relationship play (#1152).
        commitments: context.relationship
            ? commitmentsText(promises, savedWorldClock(existing))
            : null,
        commitmentCue: opening
            ? ''
            : commitmentCue(
                promises,
                savedWorldClock(existing),
                recent: [
                  for (final turn in existing)
                    stripSpeakerTags(_text(turn['narration'])),
                ],
                player: user?.name,
              ),
        deadPlayer: deadName == null ? '' : deadPlayerInstruction(deadName),
        // The fight and this turn's attacks, already rolled (#1081).
        fight: fight == null
            ? null
            : fightText(
                fight.fight,
                rolls: fight.round.rolls,
                broke: fight.round.broke.isNotEmpty,
                found: _coinOf(context, fight.fight, turnId),
              ),
        // The hazards here, as this turn's roll left them (#1128).
        hazards: fight == null
            ? null
            : hazardsHereText(
                hazardsAt(switch (noticed?.hazardsAfter(past.hazards) ??
                    past.hazards) {
                  final known => hazard?.after(known) ?? known,
                }, current),
              ),
        // And the locks and secrets.
        features: fight == null
            ? null
            : featuresHereText(
                past.featuresNear(
                  places,
                  player: user?.name,
                  standing: stands,
                  features: switch (noticed?.featuresAfter(past.features) ??
                      past.features) {
                    final known => feature?.after(known) ?? known,
                  },
                ),
              ),
        standing: opening
            ? ''
            : standingText(
                stands,
                action: playerInput,
                about: about,
                changes: standing ?? const [],
                here: current == null ? null : places?[current]?.name,
                party: [?user?.name],
              ),
        reportStanding: standing == null,
        startingPrompts: dealPrompts && turnId != null
            ? dealStartingPrompts(turnId)
            : const [],
        speakerCast: context.speakerCast,
        // A campaign with no primary NPC (#432) keeps its mechanics; one
        // whose named NPC is gone fails in loadCampaignContext.
        // A game master story (#784) has no player: under the rules its
        // layer lists the NPCs alone, by name, and has no XP.
        mechanics:
            narrative ||
                (user == null && !campaign.isGameMaster) ||
                (campaign.primaryNpcId != null && npc == null)
            ? ''
            : [
                mechanicsInstructions(
                  // As the turn's death save left them (#568, #847), or its
                  // attacks (#1081).
                  player: user == null
                      ? null
                      : switch (saves
                            .where((roll) => roll.characterId == null)
                            .firstOrNull) {
                          final roll? when fight == null => (await _look(
                            context,
                          ).characterOf(user)).withState(roll.state),
                          _ => _fought(
                            await _look(context).characterOf(user),
                            fight,
                          ),
                        },
                  npc: npc == null
                      ? null
                      : _fought(
                          _savedState(
                            await _look(context).characterOf(npc),
                            saves,
                            npc.id,
                          ),
                          fight,
                        ),
                  experience:
                      user != null && context.engineRules.usesExperience,
                  others: [
                    for (final other in cast)
                      _fought(
                        _savedState(
                          await _look(context).characterOf(other.character),
                          saves,
                          other.character.id,
                        ),
                        fight,
                      ),
                  ],
                ),
                // Harm a trap did is not proposed again (#1251).
                countedHarmText(existing, [
                  ?user?.name,
                  ?npc?.name,
                  for (final other in cast) other.character.name,
                ]),
              ].where((section) => section.isNotEmpty).join('\n'),
        campaignFacts: true,
        cast: castText(
          members,
          scene: position?.scene,
          beat: position?.beat,
          named: named,
          primaryNpc: npc != null,
        ),
        storyDetails: [
          storyDetailsText(cards.map(storyDetailsOf)),
          nature,
          coreTraits,
          pronounsText(cards),
        ].where((section) => section.isNotEmpty).join('\n'),
        exampleDialogue: examples,
        pinnedFacts: pinnedFacts,
        hiddenPinnedFacts: hiddenPinnedFactsText(
          facts,
          names,
          sentPinned: sentPinned,
        ),
        // The primary NPC is never a name in play (see _playNames), so
        // hidden facts about them have a tier of their own (#658).
        hiddenFacts: hiddenFactsText(
          facts,
          names,
          inPlay: inPlay,
          sticky: sticky,
          sentPinned: sentPinned,
          primaryNpc: npc == null
              ? NamesInPlay.none
              : NamesInPlay.of([PlayName(npc.name, characterId: npc.id)]),
        ),
        // Director-only, in the protected instructions (#522).
        npcPrivateNotes: npc == null
            ? ''
            : npcPrivateNotesText(
                campaign.primaryNpcState?.privateNotes ?? const [],
              ),
        guardedTopics: guardedTopics,
        knownFacts: knownFacts,
        searchedMemory: opening
            ? ''
            : searchedMemoryText(
                action: playerInput,
                facts: facts,
                names: names,
                olderTurns: older,
                shown: shown,
                similarity: similarity,
                about: aboutUnrecorded(
                  about,
                  stands,
                  changes: standing ?? const [],
                  quoted: turns?.recent.join('\n') ?? '',
                ),
              ),
        locations: true,
        currentPlace: currentPlaceText(places, current),
        knownPlaces: knownPlacesText(
          places,
          focusId: focus,
          inPlay: inPlay,
          sticky: sticky,
        ),
        hiddenPlaces: hiddenPlacesText(places, focusId: focus),
        scenePlace: scenePlaceText(places, position?.scene.locationId),
        continuity: true,
        narrative: narrative,
        relationship: relationship,
        relationshipStart: context.relationshipStart,
        relationshipPace: context.relationshipPace,
        relationshipKind: context.relationshipKind,
        relationshipStatus: context.relationshipStatus,
        // Every few turns the NPC comes back to their own aim (#1150), but
        // not in a fight.
        raisePursuit:
            !opening && fight?.fight == null && pursuitDue(existing.length + 1),
        partner: context.partner,
        partnerScore: switch ((context.partner, npc)) {
          (final partner?, final npc?) => _factScore(facts, partner.id, npc.id),
          _ => null,
        },
        partnerState: await _partnerState(context, facts),
        followed: [
          for (final other in _followed(context))
            (
              name: other.name,
              score: _factScore(facts, other.id, context.user!.id),
              state: await _feelingState(context, other, context.user!, facts),
            ),
        ],
        // The device's own settings: house rules (#670), content limits.
        houseRules: houseRulesText(context.houseRules),
        whosThere: sceneText(
          children: context.ages.minors,
          presence: context.presence,
          explicitChosen: context.explicitChosen,
        ),
        contentLimits: contentLimitsText(
          context.contentLimits,
          heatText: switch (explicitFeature) {
            final feature? => (heat) => feature.heatText(
              heat,
              style: heatStyle,
            ),
            null => null,
          },
        ),
        env: env,
      );
    } on TurnContextError catch (error) {
      throw TurnStreamException(
        error.message,
        requestId: trace.requestId,
        code: error.code,
      );
    }
    final model = effectiveModelSettings(campaign, defaults: defaults);
    trace.model = model.model;
    // The first turn after the player took over another character (#1330).
    final switched = opening ? null : playerSwitches(context.row).lastOrNull;
    final switchNote =
        switched == null || switched.after != _latestSequence(existing)
        ? null
        : newPlayerInstruction(
            jsonText(context.card(switched.from)?['name']),
            user?.name ?? '',
            joined: switched.joined,
          );
    TurnPrompt compose({String nameNote = ''}) => loaded.turnPrompt(
      nameNote: nameNote,
      opening ? openingAction : playerInput,
      model: model,
      history: turns,
      wordingNote: overusedWordingText(overused),
      // A game master's direction is not said to anyone (#780), and an
      // opening has no action to say back.
      actionNote: opening || user == null ? '' : echoDirective(user.name),
      // In place of "Player action: …": the player has not acted.
      action: opening
          ? switch (openingGreeting) {
              OpeningContext(gameMaster: true, :final cardGreeting?) =>
                gameMasterRewriteGreetingInstruction(
                  npcName: npc?.name,
                  greeting: cardGreeting,
                ),
              OpeningContext(gameMaster: true) => gameMasterOpeningInstruction(
                npcName: npc?.name,
                hasPremise: campaign.premise.trim().isNotEmpty,
              ),
              OpeningContext(:final cardGreeting?, :final greetingFromUser) =>
                rewriteGreetingInstruction(
                  userName: user!.name,
                  npcName: npc?.name,
                  greeting: cardGreeting,
                  fromUser: greetingFromUser,
                ),
              _ => openingInstruction(userName: user!.name, npcName: npc?.name),
            }
          : campaign.isGameMaster
          ? gameMasterAction(playerInput)
          : deadName != null
          ? deadPlayerAction(deadName, playerInput)
          : null,
      // The engine's own words, so in the system message: the result of
      // the check is not the player's to state (#527).
      // A death save (#568) comes first: it decides whether the
      // character can act at all.
      // The dice bards gave (#1086) come before the check they may be used on.
      checkResult:
          saves.isEmpty &&
              used == null &&
              check == null &&
              feature == null &&
              noticed == null &&
              inspired.isEmpty &&
              gear.isEmpty &&
              spells.isEmpty &&
              switchNote == null
          ? null
          : [
              ?switchNote,
              for (final roll in saves) '[death save]\n${roll.instruction}',
              if (used case final done?)
                usedInstruction(
                  [for (final one in done.outcomes) one.summary],
                  [
                    for (final one in done.rejected)
                      '${picked!.source} was not used: ${one.problem}.',
                  ],
                ),
              if (gear.isNotEmpty) gearInstruction(gear),
              if (spells.isNotEmpty)
                concentrationInstruction(
                  spells,
                  cast:
                      fight!.spellUnknown &&
                      !fight.spellWords.contains('broken'),
                  rolled: fight.spellsRolled.isNotEmpty,
                ),
              ?noticed?.instruction,
              if (inspired.isNotEmpty)
                '[bardic inspiration]\n${inspired.join('\n')}\n'
                    'This is final. Narrate it that way, and state no number.',
              if (hazard != null)
                hazard.instruction
              else if (feature != null)
                feature.instruction
              else if (groupRolls.isNotEmpty)
                groupResultInstruction(groupRolls)
              else if (check != null)
                checkResultInstruction(
                  check,
                  advantage: checkAdvantage,
                  actor: checkActor,
                ),
            ].join('\n\n'),
    );
    // The stock names (#1442) anywhere in the prompt are in use: everyone's,
    // the places', the facts', the history's and the player's own.
    final namesInUse = stockNamesIn([
      for (final message in compose().messages) message.content,
    ]);
    final prompt = compose(nameNote: stockNameNote(inUse: namesInUse));
    final beat = position?.beat;
    final historyText = turns?.text ?? '';
    return DeviceTurnPrompt(
      prompt.messages,
      prompt.model,
      beatId: beat?.status == BeatStatus.active ? beat?.id : null,
      strainHeld: strainHeld,
      historyTokens: historyText.isEmpty ? 0 : estimateTokens(historyText),
      hasExamples: examples.isNotEmpty,
      stockNamesInUse: namesInUse,
    );
  });

  /// The turn's roll for a random encounter, or null when the campaign has
  /// none. The scene is first scored from the last reply and [playerInput]
  /// through [askScore], with the campaign's model; without it, or when it
  /// fails, the score before stands. With [quiet], such as on an opening or
  /// while someone is dying, nothing is rolled. It never blocks the turn:
  /// with no monster list the narration chooses the creature.
  Future<EncounterRoll?> rollForEncounter({
    required TurnContext context,
    required List<Map<String, dynamic>> existing,
    required String turnId,
    required String playerInput,
    required ModelOverrides defaults,
    Future<String?> Function(List<ChatMessage> messages, String model)?
    askScore,
    bool quiet = false,
    FightPlan plan = FightPlan.none,
  }) async {
    if (!await _store.encountersOn(context.id)) return null;
    final saved = savedSceneDanger(existing);
    SceneScore? score;
    if (askScore != null) {
      final answer = await askScore(
        sceneScoreMessages(
          rest: !context.narrative,
          playerInput: playerInput,
          narration: existing.isEmpty
              ? ''
              : stripSpeakerTags(_text(existing.last['narration'])),
        ),
        effectiveModelSettings(context.campaign, defaults: defaults).model,
      );
      if (answer != null) score = readSceneScore(answer);
    }
    final scene = score == null
        ? saved
        : SceneDanger(
            danger: score.danger,
            terrain: score.terrain ?? saved?.terrain,
            quietTurns: saved?.quietTurns ?? 0,
            hadEncounter: saved?.hadEncounter ?? false,
          );
    if (quiet) return EncounterRoll(scene: scene, score: score);
    final requested = await _store.encounterRequested(context.id);
    // Nothing else comes while a fight is on (#1081), unless asked for.
    if (!requested &&
        !context.narrative &&
        (plan.foes.isNotEmpty || StoryLookup(existing).fight != null)) {
      return EncounterRoll(scene: scene, score: score);
    }
    if (scene == null && !requested) return const EncounterRoll();
    final party = await _encounterParty(context, existing, playerInput);
    // A rest the action starts is rolled for in the turn's place (#1326).
    final rest = context.narrative || await deadPlayer(context) != null
        ? null
        : score?.rest;
    return rollEncounter(
      scene,
      turnId,
      rest: rest,
      party: party.names,
      monsters: await _look(context).srdMonsters(),
      level: party.level,
      companions: party.companions,
      requested: requested,
    ).scored(score);
  }

  /// Whose encounter it is (#1130): the player character's level, and the
  /// levels of the companions counted as there. A companion is counted when
  /// they are standing and have fought beside the player before, or have a
  /// sheet and are named in the action or the last reply. A game master story
  /// has no player character, so the first counted stands for it.
  Future<({int? level, List<int> companions, List<String> names})>
  _encounterParty(
    TurnContext context,
    List<Map<String, dynamic>> existing,
    String playerInput,
  ) async {
    final present =
        (await orNull(() => _targets(context, const [])))?.characters ??
        const <String, MechanicalCharacter>{};
    final fought = foughtBeside(existing);
    final said =
        '$playerInput\n'
        '${existing.isEmpty ? '' : _text(existing.last['narration'])}';
    final level = await _look(context).playerLevel();
    final counted = [
      for (final MapEntry(:key, :value) in present.entries)
        if (key != MechanicalTarget.player &&
            !isDown(value.state) &&
            (fought.contains(value.name) ||
                value.sheet != null &&
                    SceneMember(
                      id: '',
                      name: value.name,
                      aliases: jsonStrings(
                        context.card(value.characterId)?['aliases'],
                      ),
                    ).namedIn(said)))
          value,
    ];
    final levels = [
      for (final one in counted)
        one.state.level ?? level ?? defaultEncounterLevel,
    ];
    // Who is there to rest (#1326): the player character and those counted.
    final names = [?context.user?.name, for (final one in counted) one.name];
    if (context.campaign.isGameMaster && levels.isNotEmpty) {
      return (level: levels.first, companions: levels.sublist(1), names: names);
    }
    return (level: level, companions: levels, names: names);
  }

  /// The save against [hazard] when it is not the turn's check: whether it was
  /// made, and as the player is shown it. No held die is used: one roll a turn
  /// may use that.
  (bool, String) _hazardSave(
    Hazard hazard, {
    required CheckStats stats,
    required EngineRules rules,
    required String turnId,
    String? actor,
  }) {
    final saving = HazardAnswer(hazard, HazardMeeting.triggers).decision(null);
    final effects = checkAdvantageOf(
      saving,
      stats: stats,
      rules: rules,
      seed: checkSeed('$turnId:hazard-save'),
    );
    final request = checkRequest(
      saving,
      stats: stats,
      rules: rules,
      seed: checkSeed('$turnId:hazard-save'),
      env: env,
    );
    final engine = NarrativeCheckEngine(env: env);
    final save = switch (effects.autoFail) {
      final reason? => engine.autoFail(request, reason),
      null => engine.resolve(request),
    };
    return (
      save.breakdown.success && effects.autoFail == null,
      describeCheck(save, advantage: effects, actor: actor),
    );
  }

  /// What the hazard an encounter brought does (#1128), and to which of
  /// [people]: the player character, or in a game master story one of its
  /// cast. Null when nobody it could strike is on their feet: the narration
  /// is then asked for it as in a story without dice.
  Future<({HazardRoll roll, String key})?> _strike(
    Hazard hazard, {
    required TurnContext context,
    required Map<String, MechanicalCharacter> people,
    required String turnId,
  }) async {
    final standing = [
      for (final MapEntry(:key, :value) in people.entries)
        if ((context.campaign.isGameMaster || key == MechanicalTarget.player) &&
            value.state.hitPointsCurrent != null &&
            !isDown(value.state))
          key,
    ];
    if (standing.isEmpty) return null;
    final key = standing[checkSeed('$turnId:hazard-who') % standing.length];
    final struck = people[key]!;
    final (saved, summary) = _hazardSave(
      hazard,
      // One with no sheet or state rolls with scores of 10.
      stats:
          await orNull(() => _look(context).statsOf(struck.characterId)) ??
          CheckStats.none,
      rules: context.engineRules,
      turnId: turnId,
      actor: key == MechanicalTarget.player ? null : struck.name,
    );
    return (
      key: key,
      roll: HazardRoll(
        hazard,
        HazardMeeting.triggers,
        who: struck.name,
        success: saved,
        saved: saved,
        saveSummary: summary,
      ),
    );
  }

  /// The fight this turn (#1081), with [plan]'s attacks and the foes' rolled
  /// and applied: null when the campaign is played with no rules. Nothing is
  /// stored until [save]. It needs no [encounter]: the setting is only about
  /// those the engine brings.
  ///
  /// A creature [encounter] brings joins after the attacks, so it neither
  /// strikes nor is struck before the story has shown it.
  /// The key in [people] of who made [check], when they failed it and [plan]
  /// says their attack needed it (#1112), else null.
  String? _stoppedAttacker(
    FightPlan plan,
    TurnCheck? check,
    Map<String, MechanicalCharacter> people,
  ) {
    if (check == null ||
        plan.attacksNeedCheck != true ||
        check.result.breakdown.success) {
      return null;
    }
    final actor = check.actor;
    if (actor == null) return MechanicalTarget.player;
    return people.entries
        .where((entry) => entry.value.name == actor)
        .firstOrNull
        ?.key;
  }

  Future<FightTurn?> playRound({
    required TurnContext context,
    required List<Map<String, dynamic>> existing,
    required EncounterRoll? encounter,
    required String turnId,
    FightPlan? plan,
    TurnCheck? check,
    List<DeathSaveRoll> deathSaves = const [],
    String action = '',
  }) async {
    if (context.narrative) return null;
    final before = StoryLookup(existing).fight;
    // The power the player picked, among those the reply names (#1132).
    final power = picked?.source.toLowerCase();
    if (context.user case final user?
        when power != null && classPowers.contains(power)) {
      plan = (plan ?? FightPlan.none).using(user.name, power);
    }
    final taken = _characterNames(context);
    final joining = plan?.foes ?? const <PlannedFoe>[];
    var fight = fightAtStart(
      existing,
      null,
      taken: taken,
      joining: joining,
      monsters: joining.isEmpty ? const [] : await _look(context).srdMonsters(),
      level: joining.isEmpty ? null : await _look(context).playerLevel(),
    );
    final loaded = await orNull(() => _targets(context, deathSaves));
    // The dice given this turn, and the one its check used, come first
    // (#1086).
    // What the action puts on or takes off counts from here on.
    final dressed = await _look(context).equip(
      loaded?.characters ?? const {},
      plan,
      fighting: fight?.standing.isNotEmpty ?? false,
    );
    final gifts = _look(context).inspire(dressed.characters, plan);
    final people = {
      for (final MapEntry(:key, :value) in gifts.characters.entries)
        key: value.characterId == check?.freedBy
            ? value.withState(check!.stateAfterEscape!)
            : value.characterId == check?.bonusUsedBy
            ? value.withState(check!.stateAfterBonus!)
            : value,
    };
    // A spell that needs concentration is cast before anything can hurt its
    // caster (#1134). Those it frees may be foes.
    final clock = _minutes(savedWorldClock(existing));
    Map<String, MechanicalCharacter> withFoes() => {
      ...people,
      for (final foe in fight?.standing ?? const <Foe>[])
        foe.name: foe.character(env),
    };
    final cast = await _look(context).cast(
      withFoes(),
      plan,
      turnId: turnId,
      clock: clock,
      stopped: plan == null ? null : _stoppedAttacker(plan, check, people),
      foes: fight?.standing ?? const [],
      action: action,
      env: env,
    );
    for (final key in cast.changed) {
      if (!cast.characters[key]!.creature) people[key] = cast.characters[key]!;
    }
    fight = _foesAfter(fight, cast);
    final started = cast.characters;
    // What this turn's harm does to the spells held.
    Future<ConcentrationResult> hold(
      Map<String, MechanicalCharacter> now,
    ) async {
      if (!now.values.any((one) => underSpell(one.state))) {
        return ConcentrationResult(now);
      }
      final fighters = await _look(context).fightersOf(now);
      return holdSpells(
        started,
        now,
        bonus: (key) =>
            CharacterLookup.saveBonus(key, 'constitution', fighters, const {}),
        turnId: turnId,
        phase: 'round',
        saves: await _look(context).spellSaves(now, fight?.foes ?? const []),
        rules: context.engineRules,
        env: env,
      );
    }

    // A hazard goes off before the attacks (#1128).
    var hazardLines = const <String>[];
    final hurt = <String>{};
    Future<void> harm(
      HazardRoll hazard,
      String key, {
      bool drawn = false,
    }) async {
      final harm = hazardHarm(
        hazard,
        key: key,
        characters: people,
        turnId: turnId,
        level: await _look(context).playerLevel(),
        drawn: drawn,
        npcsDie: context.campaign.isGameMaster,
        engineRules: context.engineRules,
        env: env,
      );
      hazardLines = harm.lines;
      people.addAll(harm.result?.characters ?? const {});
      hurt.addAll(harm.result?.changed ?? const {});
    }

    if (check?.hazard case final hazard? when hazard.wentOff) {
      final key = check!.actor == null
          ? (people.containsKey(MechanicalTarget.player)
                ? MechanicalTarget.player
                : null)
          : people.entries
                .where((entry) => entry.value.name == check.actor)
                .firstOrNull
                ?.key;
      if (key != null) await harm(hazard, key);
    }
    // So does one an encounter brought; a turn has one or the other.
    final struck = switch (encounter?.encounter?.hazard) {
      final hazard? when check?.hazard == null => await _strike(
        hazard,
        context: context,
        people: people,
        turnId: turnId,
      ),
      _ => null,
    };
    if (struck != null) await harm(struck.roll, struck.key, drawn: true);
    final touched = {
      ...dressed.changed,
      ...gifts.changed,
      for (final key in cast.changed)
        if (!cast.characters[key]!.creature) key,
      ...hurt,
      for (final MapEntry(:key, :value) in people.entries)
        if (value.characterId == check?.bonusUsedBy ||
            value.characterId == check?.freedBy)
          key,
    };
    // Each takes their place in the order as they come into the fight (#1116).
    // What initiative gives back, as told (#1376).
    final refilled = <String>[];
    final refills = <String, CharacterSheet?>{};
    Future<Fight?> inOrder(Fight? now) async {
      if (now == null || now.standing.isEmpty || loaded == null) return now;
      final fighters = await _look(context).fightersOf(people);
      final rules = await _look(context).srdRules();
      final ordered = rollInitiative(now, {
        for (final MapEntry(:key, :value) in people.entries)
          value.name: initiativeBonusOf(fighters[key]!, rules),
      }, turnId: turnId);
      for (final key in people.keys.toList()) {
        final name = people[key]!.name;
        if (now.initiative.containsKey(name)) continue;
        final back = restoredOnInitiative(people[key]!, fighters[key]?.sheet);
        if (back.lines.isEmpty) continue;
        people[key] = people[key]!.withState(back.state);
        touched.add(key);
        refilled.addAll(back.lines);
        refills[key] = fighters[key]?.sheet;
      }
      return ordered;
    }

    fight = await inOrder(fight);
    var held = ConcentrationResult(people);
    var round = FightRound(characters: people, changed: touched);
    var rolledAny = false;
    // Nothing is read for a turn with nobody to roll for.
    if (plan != null &&
        loaded != null &&
        (plan.attacks.isNotEmpty ||
            plan.powers.isNotEmpty ||
            (fight?.standing.isNotEmpty ?? false))) {
      final gameMaster = context.campaign.isGameMaster;
      final rules = await _look(context).srdRules();
      final spells = await _look(context).srdSpells();
      final rolled = rollRound(
        plan,
        fight: fight,
        // Those the player turns on strike in their turn, this one included.
        ready: {for (final foe in fight?.standing ?? const <Foe>[]) foe.name},
        characters: {
          ...people,
          for (final foe in fight?.standing ?? const <Foe>[])
            foe.name: foe.character(env),
        },
        sheets: await _look(context).fightersOf(people),
        turnId: turnId,
        rules: rules,
        spells: spells,
        env: env,
        npcsDie: gameMaster,
        engineRules: context.engineRules,
        // A saving throw is already the roll against a trap (#1237).
        trapsAttack:
            check?.hazard == null &&
            check?.result.checkKind != CheckKind.savingThrow,
        stopped: _stoppedAttacker(plan, check, people),
        // The main NPC and whoever has fought beside the player act for
        // themselves (#1137); a game master story has no player character.
        companions: gameMaster || context.user == null
            ? const {}
            : {?context.npc?.name, ...?fight?.allies},
        action: action,
      );
      rolledAny = true;
      held = await hold(rolled.characters);
      round = FightRound(
        characters: {
          for (final MapEntry(:key, :value) in held.characters.entries)
            if (!value.creature) key: value,
        },
        changed: {
          ...touched,
          for (final key in {...rolled.changed, ...held.changed})
            if (!held.characters[key]!.creature) key,
        },
        rolls: rolled.rolls,
        casters: {...cast.casters, ...rolled.casters},
        shooters: rolled.shooters,
        powersSpent: rolled.powersSpent,
        bonusesRolled: rolled.bonusesRolled,
        attacked: rolled.attacked,
        broke: rolled.broke,
        morale: rolled.morale,
        uses: rolled.uses,
      );
      if (fight != null) {
        fight = Fight(
          [
            for (final foe in fight.foes)
              switch (held.characters[foe.name]) {
                final after? when after.creature =>
                  foe
                      .after(after.state)
                      .copyWith(
                        spent: rolled.spent[foe.name],
                        target: rolled.targets[foe.name],
                        tried: rolled.tried.contains(foe.name) ? true : null,
                        broke: rolled.broke[foe.name],
                        left: rolled.broke.containsKey(foe.name) ? true : null,
                      ),
                _ => foe,
              },
          ],
          quietTurns: fight.quietTurns,
          heldBack: fight.heldBack,
          initiative: fight.initiative,
          allies: rolled.allies,
          tested: rolled.tested,
          fired: rolled.fired,
        );
      }
    }
    if (!rolledAny) {
      held = await hold(withFoes());
      fight = _foesAfter(fight, held);
      round = FightRound(
        characters: {
          for (final MapEntry(:key, :value) in held.characters.entries)
            if (!value.creature) key: value,
        },
        changed: {
          ...touched,
          for (final key in held.changed)
            if (!held.characters[key]!.creature) key,
        },
        casters: cast.casters,
      );
    }
    if (encounter?.encounter case final met?) {
      final told = {...refills.keys};
      fight = await inOrder(fightJoinedBy(fight, met, taken: taken));
      // The round is made up already, so it takes the encounter's too.
      for (final MapEntry(:key, value: sheet) in refills.entries) {
        if (told.contains(key)) continue;
        if (round.characters[key] case final one?) {
          round.characters[key] = one.withState(
            restoredOnInitiative(one, sheet).state,
          );
          round.changed.add(key);
        }
      }
    }
    return FightTurn(
      before: before,
      fight: fight,
      round: round,
      gear: [...dressed.lines, ...refilled],
      inspired: gifts.lines,
      inspirationGiven: gifts.given,
      inspiredBy: {
        for (final gift in plan?.inspire ?? const <PlannedInspiration>[])
          gift.by.toLowerCase(),
      },
      bonusesRolled: round.bonusesRolled + (check?.bonusUsedBy == null ? 0 : 1),
      hazardLines: hazardLines,
      struck: struck?.roll,
      cast: [for (final line in cast.lines) line.text],
      held: [for (final line in held.lines) line.text],
      spellWords: [...cast.words, ...held.words],
      spellsEnded: [...cast.ended, ...held.ended],
      spellsRolled: cast.rolled,
      spellUnknown: cast.unknown,
    );
  }

  /// [fight] with its foes as [spells] left them (#1134).
  static Fight? _foesAfter(Fight? fight, ConcentrationResult spells) =>
      fight == null ||
          !fight.foes.any((foe) => spells.changed.contains(foe.name))
      ? fight
      : Fight(
          [
            for (final foe in fight.foes)
              spells.changed.contains(foe.name)
                  ? foe.after(spells.characters[foe.name]!.state)
                  : foe,
          ],
          quietTurns: fight.quietTurns,
          heldBack: fight.heldBack,
          initiative: fight.initiative,
          allies: fight.allies,
          tested: fight.tested,
          fired: fight.fired,
        );

  /// [character] as what was used and this turn's attacks left them
  /// (#1317, #1081).
  MechanicalCharacter _fought(
    MechanicalCharacter character,
    FightTurn? fight,
  ) =>
      fight?.round.characters.values
          .where((after) => after.characterId == character.characterId)
          .firstOrNull ??
      used?.characters.values
          .where((after) => after.characterId == character.characterId)
          .firstOrNull ??
      character;

  /// The names no foe of a fight may have (#1081).
  static List<String> _characterNames(TurnContext context) => [
    ?context.user?.name,
    ?context.npc?.name,
    for (final other in context.cast) other.character.name,
  ];

  /// How the story opens, drawn from several openings [complete] is asked
  /// for, or null when its reply cannot be read. A failure of [complete]
  /// itself is the caller's to handle. Only for an opening with no card
  /// greeting or opening hook, which already say how it opens.
  Future<String?> decideOpening({
    required TurnContext context,
    required String turnId,
    required ModelOverrides defaults,
    required TurnTrace trace,
    required Future<String> Function(
      List<ChatMessage> messages,
      ModelOverrides model,
    )
    complete,
  }) async {
    final campaign = context.campaign;
    final settings = effectiveModelSettings(campaign, defaults: defaults);
    final messages = openingIdeaMessages(
      premise: cutText(campaign.premise, 2000),
      tone: cutText(campaign.promptSettings.storyTone, 500),
      player: context.user?.name,
      cast: [
        for (final character in [
          ?context.user,
          ?context.npc,
          for (final other in context.cast) other.character,
        ])
          '${character.name}: ${cutText(character.description, 300)}',
      ],
    );
    final text = await complete(
      messages,
      ModelOverrides(
        model: settings.model,
        temperature: 0.9,
        maxOutputTokens: 1200,
      ),
    );
    final drawn = drawOpeningIdea(readOpeningIdeas(text), turnId);
    // Swapped here (#1442), or the narration would take the name as given.
    final idea = StockNameSwapper([
      campaign.title,
      messages.last.content,
    ], seed: checkSeed('$turnId:stock-names')).clean(drawn) as String?;
    trace.openingDrawn = idea != null;
    trace.openingIdeaFailed = idea == null;
    return idea;
  }

  /// Asks a model whether [playerInput] needs a narrative check before it
  /// is narrated, and rolls the check when it does. Returns null when no
  /// check applies.
  ///
  /// [complete] sends the messages and returns the model's whole reply.
  /// The request is small: the scene, the last narration and the action.
  /// The model chooses only the kind of check, the ability and a
  /// difficulty; the engine sets the target number and the bonus, and
  /// rolls. The bonus comes from the character's current numbers (see
  /// `CharacterLookup.statsOf` and `checkRequest`, #565): a skill or saving throw adds
  /// its total from the current card, Expertise and overrides included, a
  /// skill using its own ability; an ability check adds the ability's
  /// modifier (from a score of 10 when none is recorded). The dice depend
  /// on [turnId] alone, so a turn that is tried again gets the same roll.
  ///
  /// A reply that cannot be read asks for no check, and the turn goes on.
  /// A failure of [complete] itself is the caller's to handle.
  ///
  /// [complete] also says whether the reply was cut off at the output
  /// limit (#517). A cut-off reply that can still be read is used. One that
  /// cannot is asked again once, with [checkDecisionRetryOutputTokens] and
  /// the same model; if that cannot be read either, no check is asked for.
  /// The dice depend on [turnId] alone, so the roll is the same whichever
  /// reply was used. [trace] records the cut-off and the retry.
  ///
  /// The same reply says (#1081)
  /// who attacks whom: [onPlan] gets it, for [playRound]. [onFeature] gets
  /// what the action did to a lock or secret (#1128): one opened with its key
  /// has no roll, and so no check. [onStanding] gets what the last narration
  /// changed about where people and things are; it is not called when the
  /// reply cannot be read.
  /// What the characters notice at the place without searching, by their
  /// passive Perception (#1127), or null when nothing. Only those with a
  /// sheet and on their feet are counted.
  Future<Noticed?> noticedAt({
    required TurnContext context,
    required List<Map<String, dynamic>> existing,
    List<DeathSaveRoll> deathSaves = const [],
  }) async {
    if (context.narrative) return null;
    final past = StoryLookup(existing);
    final hazards = past.hazardsHere;
    final features = [
      for (final one in past.featuresNear(
        past.features.isEmpty ? null : await _placeMap(context.campaign.id),
        player: context.user?.name,
        said: existing.isEmpty ? '' : _text(existing.last['narration']),
      ))
        if (!one.done) one,
    ];
    if (hazards.isEmpty && features.isEmpty) return null;
    final present =
        (await orNull(() => _targets(context, deathSaves)))?.characters ??
        const <String, MechanicalCharacter>{};
    final watchers = <({String name, int passive})>[];
    for (final MapEntry(:key, :value) in present.entries) {
      // A game master story has no player character.
      if (context.campaign.isGameMaster && key == MechanicalTarget.player) {
        continue;
      }
      if (value.sheet == null || isDown(value.state)) continue;
      final stats = CheckStats.of(
        value.state,
        sheet: await _look(context).sheetOf(value.characterId, value.state),
      );
      watchers.add((
        name: value.name,
        passive: passivePerception(stats, rules: context.engineRules, env: env),
      ));
    }
    return noticeHidden(
      watchers,
      hazards: hazards,
      features: features,
      rules: context.engineRules,
    );
  }

  Future<TurnCheck?> decideCheck({
    required TurnContext context,
    required List<Map<String, dynamic>> existing,
    required String playerInput,
    required String turnId,
    required ModelOverrides defaults,
    required TurnTrace trace,
    required Future<({String text, bool cutOff})> Function(
      List<ChatMessage> messages,
      ModelOverrides model,
    )
    complete,
    void Function(FightPlan plan)? onPlan,
    void Function(FeatureRoll roll)? onFeature,
    void Function(List<Standing> changes)? onStanding,
    void Function(List<String> names)? onAbout,
    List<DeathSaveRoll> deathSaves = const [],
    Noticed? noticed,
  }) async {
    // A Narrative campaign rolls nothing, and asks nothing.
    if (context.narrative) return null;
    final campaign = context.campaign;
    // A game master story's check belongs to a named character of its cast
    // (#848); with none there is nobody to roll for.
    final gameMaster = campaign.isGameMaster;
    final cast = [
      ?context.npc,
      for (final other in context.cast) other.character,
    ];
    if (gameMaster && cast.isEmpty) return null;
    // A character at 0 hit points cannot act: the model is not offered them,
    // and a check it names for one anyway rolls nothing (#858). One whose
    // death save has just woken them can.
    final down = gameMaster
        ? await orNull(
                () async => {
                  for (final character in cast)
                    if (isDown(
                      deathSaves
                              .where((roll) => roll.characterId == character.id)
                              .firstOrNull
                              ?.state ??
                          await _look(context).stateOf(character.id),
                    ))
                      character.name,
                },
              ) ??
              const <String>{}
        : const <String>{};
    if (gameMaster && down.length == cast.length) return null;
    // The check is decided without what could not be read.
    final read = await orNull(
      () async => (
        outlinePosition(await _store.engineState.approvedOutline(campaign.id)),
        gameMaster
            ? CheckStats.none
            : await _look(context).statsOf(campaign.userCharacterId),
      ),
    );
    final position = read?.$1;
    var stats = read?.$2 ?? CheckStats.none;
    final scene = position?.scene;
    final beat = position?.beat;
    final settings = effectiveModelSettings(campaign, defaults: defaults);
    trace.model = settings.model;
    // The device's own settings: house rules and engine rules (#670).
    final rules = context.engineRules;
    // Who is a bard and who holds a die (#1086): only then is a player
    // story's model asked for them, and whether a companion makes the check.
    final present =
        (await orNull(() => _targets(context, deathSaves)))?.characters ??
        const <String, MechanicalCharacter>{};
    final bards = [
      for (final key in _look(context).bardLevels(present).keys)
        present[key]!.name,
    ];
    final companions = [
      if (!gameMaster)
        for (final MapEntry(:key, :value) in present.entries)
          if (key != MechanicalTarget.player) value,
    ];
    final offered =
        bards.isNotEmpty ||
            companions.any((one) => one.state.heldBonuses.isNotEmpty)
        ? [
            for (final one in companions)
              if (!isDown(one.state)) one.name,
          ]
        : const <String>[];
    // What each has equipped, for those with a sheet who can act.
    final geared = [
      for (final one in present.values)
        if (one.sheet != null && !isDown(one.state))
          (
            name: one.name,
            equipped: [
              for (final item in itemsOf(one.state))
                if (one.wears(parseItem(item).name)) parseItem(item).name,
            ],
            carried: [
              for (final item in itemsOf(one.state))
                if (!one.wears(parseItem(item).name)) parseItem(item).name,
            ],
          ),
    ];
    // Who knows a spell the engine is told of, or holds one (#1134).
    final known = await _look(context).spellsOf(present);
    final casters = [
      for (final MapEntry(:key, :value) in present.entries)
        if (!isDown(value.state))
          if ([
                for (final spell in known[key] ?? const <String>[])
                  ?trackedSpell(spell)?.name,
              ]
              case final spells
              when spells.isNotEmpty || value.state.concentration != null)
            (
              name: value.name,
              spells: spells,
              holding: value.state.concentration?.spell,
            ),
    ];
    // Who could make a group check, who has tools, and who is grappled
    // (#1127).
    final party = [
      for (final MapEntry(:key, :value) in present.entries)
        if (!(gameMaster && key == MechanicalTarget.player) &&
            !isDown(value.state))
          (key: key, one: value),
    ];
    final tools = <String, List<String>>{};
    for (final (:key, :one) in party) {
      if (one.sheet == null) continue;
      final sheet = await _look(context).sheetOf(one.characterId, one.state);
      final srd = await _look(context).srdRules();
      if (sheet == null || srd == null) continue;
      final has = toolProficiencies(sheet, srd);
      if (has.isNotEmpty) tools[key] = has;
    }
    final toolUsers = [
      for (final (:key, :one) in party)
        if (tools[key] case final has?) (name: one.name, tools: has),
    ];
    final held = [
      for (final (key: _, :one) in party)
        if (hasCondition(one.state, 'grappled')) one.name,
    ];
    // Who can use which class power in a fight (#1132).
    final powers = <String, List<String>>{};
    for (final (key: _, :one) in party) {
      if (one.sheet == null) continue;
      final can = powersOf(
        one,
        await _look(context).sheetOf(one.characterId, one.state),
        await _look(context).srdRules(),
      );
      if (can.isNotEmpty) powers[one.name] = can;
    }
    // Who has an item to attune to, or is attuned (#1135).
    final attunable = [
      for (final (key: _, :one) in party)
        if (one.sheet != null) ?attunementChoices(one),
    ];
    // Who is friendly or hostile enough to change a roll to sway them (#1131).
    // Not in a fight, nor with no player character to be swayed by.
    final attitudes = gameMaster || StoryLookup(existing).foes.isNotEmpty
        ? const <String, AdvantageSource>{}
        : await _attitudes(context, [
            for (final character in cast)
              if (!down.contains(character.name)) character,
          ]);
    // The turn's attacks are asked for in the same reply (#1081).
    final past = StoryLookup(existing);
    final foes = past.foes;
    // Those who can be given orders (#1137): the main NPC and whoever has
    // fought beside the player.
    final followers = gameMaster
        ? const <String>[]
        : [
            for (final name in {?context.npc?.name, ...?past.fight?.allies})
              if (!down.contains(name)) name,
          ];
    // Those a trap or hazard here could meet (#1128), the noticed ones found.
    final hazards = noticed?.hazardsAfter(past.hazardsHere) ?? past.hazardsHere;
    // The locks still shut here, and the secrets still hidden.
    final features = [
      for (final one in past.featuresNear(
        past.features.isEmpty ? null : await _placeMap(campaign.id),
        player: context.user?.name,
        said: existing.isEmpty ? '' : _text(existing.last['narration']),
      ))
        if (!one.done && !(noticed?.secretIds.contains(one.id) ?? false)) one,
    ];
    final locks = features.where((one) => one.kind == FeatureKind.lock);
    // What the story says of keys, never the player's own lines.
    final keys = locks.isEmpty
        ? const <String>[]
        : keyLines([
            [
              for (final one in present.values)
                for (final item in itemsOf(one.state)) '${one.name}: $item',
            ],
            [
              for (final turn in existing.reversed)
                stripSpeakerTags(_text(turn['narration'])),
            ],
            [campaign.premise],
            await orNull(() => _knownFacts(context)) ?? const [],
          ], locks: locks);
    final lastNarration = existing.isEmpty
        ? ''
        : stripSpeakerTags(_text(existing.last['narration']));
    final standing = past.standing;
    final messages = checkDecisionMessages(
      fighting: [
        // First: it is about what came before the action, and after the others
        // it made one cheap model misread them.
        if (lastNarration.isNotEmpty)
          standingRequest(
            standing,
            player: context.user?.name,
            // Not with a lock here: a key the player only claims is believed
            // wherever it is read.
            before: locks.isEmpty ? _text(existing.last['player_input']) : '',
          ),
        // With no story yet there is nothing to look up.
        if (lastNarration.isNotEmpty) aboutRequest(player: context.user?.name),
        fightPlanRequest(
          allies: [
            ?context.user?.name,
            for (final character in cast)
              if (!down.contains(character.name)) character.name,
          ],
          foes: [for (final foe in foes) foe.name],
        ),
        if (bards.isNotEmpty) inspirationRequest(bards),
        if (geared.isNotEmpty) gearRequest(geared),
        // In a fight, only of an action that speaks of magic (#1134).
        if (casters.isNotEmpty &&
            (foes.isEmpty ||
                speaksOfMagic(playerInput, [
                  for (final one in casters) ...[...one.spells, ?one.holding],
                ])))
          castRequest(casters),
        if (offered.isNotEmpty) companionCheckRequest(offered),
        if (hazards.isNotEmpty)
          hazardRequest(hazards, player: context.user?.name),
        unsetHazardRequest(
          listed: hazards.isNotEmpty,
          player: context.user?.name,
        ),
        if (features.isNotEmpty) featureRequest(features, keys: keys),
        // Not in a fight: there it made cheap models drop the check that comes
        // before an attack, wherever it was asked.
        if (foes.isEmpty) obstacleRequest(past.obstacles),
        // Likewise the creature a Stealth check gets past (#1127).
        if (foes.isEmpty) sneakRequest,
        if (foes.isEmpty && toolUsers.isNotEmpty) toolRequest(toolUsers),
        if (foes.isEmpty && party.length > 1) groupRequest,
        if (held.isNotEmpty) escapeRequest(held),
        if (attitudes.isNotEmpty) swayRequest([...attitudes.keys]),
        if (powers.isNotEmpty) powerRequest(powers),
        if (attunable.isNotEmpty) attunementRequest(attunable),
        // Only of an action that speaks to one, in a fight (#1137).
        if (foes.isNotEmpty && speaksToCompanions(playerInput, followers))
          companionOrderRequest(followers),
      ].join('\n\n'),
      inFight: foes.isNotEmpty,
      playerInput: playerInput,
      sceneContext: _holdsStrain(context, existing, beat)
          ? ''
          : [
              if (scene != null)
                'Scene: ${scene.title}\nObjective: ${scene.objective}',
              if (beat != null)
                'Beat: ${beat.title}\nObjective: ${beat.objective}',
            ].join('\n'),
      lastNarration: lastNarration,
      houseRules: houseRulesText(context.houseRules),
      rules: rules,
      gameMaster: gameMaster,
      cast: [
        for (final character in cast)
          if (!down.contains(character.name)) character.name,
      ],
    );
    FightPlan? plan;
    HazardAnswer? met;
    FeatureAnswer? trying;
    List<Standing>? changed;
    var about = const <String>[];
    var answer = '';
    Future<(CheckDecisionReply, bool)> ask(int outputTokens) async {
      final reply = await complete(
        messages,
        ModelOverrides(
          model: settings.model,
          temperature: 0,
          maxOutputTokens: outputTokens,
        ),
      );
      if (reply.cutOff) trace.checkCutOff = true;
      answer = reply.text;
      plan = FightPlan.read(
        reply.text,
        ending: lettingGo(playerInput, [
          for (final one in casters) ?one.holding,
        ]),
      )?.heard(playerInput);
      changed = readStanding(
        reply.text,
        known: standing,
        said: lastNarration,
        player: context.user?.name,
        hidden: past.hidden,
      );
      about = readAbout(reply.text, player: context.user?.name);
      trace.hazardMet = '';
      met = HazardAnswer.read(
        reply.text,
        hazards,
        ignored: () => trace.hazardMet = 'ignored',
      );
      trace.featureTried = '';
      trying = FeatureAnswer.read(
        reply.text,
        features,
        keys: keys,
        ignored: () => trace.featureTried = 'ignored',
      );
      return (
        parseCheckDecision(
          reply.text,
          cast: gameMaster
              ? [for (final c in cast) c.name]
              : offered.isEmpty
              ? null
              : [
                  MechanicalTarget.player,
                  ?context.user?.name,
                  for (final one in companions) one.name,
                ],
        ),
        reply.cutOff,
      );
    }

    var (reply, cutOff) = await ask(checkDecisionOutputTokens);
    if (cutOff && !reply.readable && met == null && trying == null) {
      // The limit was too small for this model: asked once more, with room.
      trace.checkRetried = true;
      (reply, _) = await ask(checkDecisionRetryOutputTokens);
    }
    trace.checkDecisionUnreadable =
        !reply.readable && met == null && trying == null;
    // A check asked for beside an attack, with nothing said of how the two
    // go together, is kept when the action's own words put an obstacle first
    // (#1112).
    if (plan case final planned?
        when reply.decision != null &&
            planned.attacksNeedCheck == null &&
            planned.attacks.isNotEmpty &&
            obstacleBeforeAttack(playerInput)) {
      plan = planned.needingCheck();
    }
    if (plan case final planned?) onPlan?.call(planned);
    if (changed case final changes?) onStanding?.call(changes);
    onAbout?.call(about);
    var asked = reply.decision;
    // Noticed before the action, so the action does not walk into it.
    if (met case final one?
        when one.how == HazardMeeting.triggers &&
            (noticed?.hazardIds.contains(one.hazard.id) ?? false)) {
      met = null;
      trace.hazardMet = 'ignored';
    }
    final meeting = met;
    // One thing a turn: a hazard comes first.
    final attempt = meeting == null ? trying : null;
    if (meeting != null || attempt != null) {
      // Its roll is the turn's check (#1128).
      final named =
          (meeting?.character ?? attempt?.character)?.trim().toLowerCase() ??
          '';
      final isPlayer =
          !gameMaster &&
          (named.isEmpty ||
              named == MechanicalTarget.player ||
              named == context.user?.name.trim().toLowerCase());
      final name = isPlayer
          ? null
          : [
              if (gameMaster)
                for (final c in cast) c.name
              else
                for (final one in companions) one.name,
            ].where((name) => name.trim().toLowerCase() == named).firstOrNull;
      if (!isPlayer && name == null) {
        // An invented character rolls nothing, as for a check.
        trace.checkActorUnknown = true;
        if (meeting != null) trace.hazardMet = 'ignored';
        if (attempt != null) trace.featureTried = 'ignored';
        return null;
      }
      if (attempt != null && attempt.how == FeatureTry.unlocks) {
        // Its key opens it, and a key the story never gave does not: nothing
        // is rolled.
        if (down.contains(name) ||
            companions.any((one) => one.name == name && isDown(one.state))) {
          trace.checkActorDown = true;
          return null;
        }
        final roll = FeatureRoll(
          attempt.feature,
          attempt.how,
          who: name ?? context.user?.name ?? 'The character',
          success: attempt.fits,
        );
        trace.featureTried =
            '${attempt.how.name}: '
            '${attempt.fits ? attempt.feature.kind.after : 'no key'}';
        onFeature?.call(roll);
        return null;
      }
      asked =
          meeting?.decision(asked, character: name) ??
          attempt!.decision(asked, character: name);
    }
    if (asked == null) return null;
    // One the engine keeps itself has its difficulty already.
    final obstacle = meeting != null || attempt != null
        ? null
        : readObstacle(answer, decision: asked, known: past.obstacles);
    var wanted = obstacle == null ? asked : asked.at(obstacle.difficulty);
    trace.obstacle = switch (obstacle) {
      null => '',
      _ when obstacle.changed.isNotEmpty => 'changed',
      _ when wanted.difficulty != asked.difficulty => 'kept',
      _ => 'as asked',
    };
    // Sneaking past a listed creature beats its passive Perception (#1127).
    if (wanted.unseenBy case final creature?) {
      final monsters = await _look(context).srdMonsters();
      final singular = creature.replaceFirst(RegExp(r's$'), '');
      final passive =
          (monsterCalled(creature, monsters) ??
                  monsterCalled(singular, monsters))
              ?.passivePerception;
      if (passive != null) wanted = wanted.beating(passive);
    }
    // A friendly or hostile NPC is easier or harder to sway (#1131).
    if (wanted.sways?.trim().toLowerCase() case final swayed?) {
      for (final MapEntry(:key, :value) in attitudes.entries) {
        if (key.trim().toLowerCase() == swayed) wanted = wanted.meeting(value);
      }
    }
    // A lock is picked and a trap made safe with thieves' tools (#1127).
    if (wanted.ability == 'dexterity' &&
        (attempt?.how == FeatureTry.opens ||
            meeting?.how == HazardMeeting.disarms)) {
      wanted = wanted.using(thievesTools);
    }
    var decision = wanted;
    // An attack is rolled as one, and is not a check as well.
    final companion = companions
        .where((one) => one.name == decision.character)
        .firstOrNull;
    final acting = gameMaster
        ? decision.character
        : companion?.name ?? context.user?.name;
    // A save against a hazard is not their action, so they may attack too.
    // Nor is a check the reply says the attack follows (#1112).
    if (meeting?.how != HazardMeeting.triggers &&
        plan?.attacksNeedCheck == null &&
        (plan?.attacks.any(
              (attack) =>
                  attack.attacker.toLowerCase() ==
                      acting?.trim().toLowerCase() ||
                  (!gameMaster &&
                      companion == null &&
                      attack.attacker.toLowerCase() == MechanicalTarget.player),
            ) ??
            false)) {
      return null;
    }
    String? actor;
    if (gameMaster) {
      // Rolling for the wrong character is worse than no roll: a missing or
      // unknown name asks for no check (#848).
      final named = decision.character?.trim().toLowerCase();
      final npc = named == null
          ? null
          : cast.where((c) => c.name.trim().toLowerCase() == named).firstOrNull;
      if (npc == null) {
        trace.checkActorUnknown = true;
        return null;
      }
      if (down.contains(npc.name)) {
        trace.checkActorDown = true;
        return null;
      }
      actor = npc.name;
      // An NPC with no sheet or state rolls with scores of 10.
      stats =
          await orNull(() => _look(context).statsOf(npc.id)) ?? CheckStats.none;
    } else if (decision.characterUnknown) {
      // As above: not the player's roll either (#1086).
      trace.checkActorUnknown = true;
      return null;
    } else if (companion != null) {
      if (isDown(companion.state)) {
        trace.checkActorDown = true;
        return null;
      }
      actor = companion.name;
      stats =
          await orNull(() => _look(context).statsOf(companion.characterId)) ??
          CheckStats.none;
    }
    // The one who rolls, as this turn has them: awake after a death save that
    // woke them, and with what the action puts on or takes off.
    final dressed = await orNull(
      () => _look(
        context,
      ).equip(present, plan, fighting: StoryLookup(existing).foes.isNotEmpty),
    );
    final rolling = (dressed?.characters ?? present).entries
        .where(
          (entry) => actor == null
              ? entry.key == MechanicalTarget.player
              : entry.value.name == actor,
        )
        .firstOrNull
        ?.value;
    if (rolling != null) {
      stats = CheckStats.of(
        rolling.state,
        sheet: await _look(context).sheetOf(rolling.characterId, rolling.state),
      );
    }
    final rollerKey = actor == null
        ? MechanicalTarget.player
        : party.where((entry) => entry.one.name == actor).firstOrNull?.key;
    // The tool only when their sheet has it (#1127).
    final asking = decision;
    CheckDecision with_(String? key) => asking.using(
      asking.tool == null
          ? null
          : toolNamed(asking.tool!, tools[key] ?? const []),
    );
    decision = with_(rollerKey);
    // Each of the party, and half must succeed (#1127).
    if (decision.group &&
        meeting == null &&
        attempt == null &&
        party.length > 1) {
      final members = <({String name, CheckStats stats, CheckDecision ask})>[];
      final now = dressed?.characters ?? present;
      for (final (:key, :one) in party) {
        final state = now[key]?.state ?? one.state;
        members.add((
          name: one.name,
          stats: CheckStats.of(
            state,
            sheet: await _look(context).sheetOf(one.characterId, state),
          ),
          ask: with_(key),
        ));
      }
      trace.checkRolled = true;
      return _groupCheck(
        members,
        first: actor ?? context.user?.name,
        rules: rules,
        turnId: turnId,
        obstacle: obstacle,
      );
    }
    final request = checkRequest(
      decision,
      stats: stats,
      rules: rules,
      seed: checkSeed(turnId),
      env: env,
    );
    trace.checkRolled = true;
    final effects = checkAdvantageOf(
      decision,
      stats: stats,
      rules: rules,
      seed: checkSeed(turnId),
    );
    final engine = NarrativeCheckEngine(env: env);
    final result = switch (effects.autoFail) {
      // A condition fails the save: no roll (#877).
      final reason? => engine.autoFail(request, reason),
      null => engine.resolve(request),
    };
    // A die the character holds, one given this turn too, is rolled when the
    // check fails and could still succeed (#1086).
    final roller = _look(context)
        .inspire(dressed?.characters ?? present, plan)
        .characters
        .entries
        .where(
          (entry) => actor == null
              ? entry.key == MechanicalTarget.player
              : entry.value.name == actor,
        )
        .firstOrNull
        ?.value;
    final helped =
        roller == null || effects.autoFail != null || result.breakdown.success
        ? null
        : rollHeldBonus(
            roller.state,
            shortBy: result.breakdown.dc - result.breakdown.total,
            turnId: turnId,
            characterId: roller.characterId,
          );
    // What the roll does to the hazard, lock or secret it was for (#1128).
    HazardRoll? hazard(RuleCheckResult result) {
      final roll = result.breakdown;
      final who = actor ?? context.user?.name ?? 'The character';
      // A condition that fails the save fails it whatever its die shows.
      final success = roll.success && effects.autoFail == null;
      if (attempt != null) {
        trace.featureTried =
            '${attempt.how.name}: '
            '${success ? attempt.feature.kind.after : 'unchanged'}';
        onFeature?.call(
          FeatureRoll(attempt.feature, attempt.how, who: who, success: success),
        );
      }
      if (meeting == null) return null;
      bool? saved;
      String? summary;
      if (meeting.how == HazardMeeting.triggers) {
        saved = success;
      } else if (meeting.how == HazardMeeting.disarms &&
          !success &&
          roll.dc - roll.total >= disarmSetsOffBy) {
        (saved, summary) = _hazardSave(
          meeting.hazard,
          stats: stats,
          rules: rules,
          turnId: turnId,
          actor: actor,
        );
      }
      final rolled = HazardRoll(
        meeting.hazard,
        meeting.how,
        who: who,
        success: success,
        saved: saved,
        saveSummary: summary,
      );
      trace.hazardMet =
          '${meeting.unset ? 'unset' : meeting.how.name}: ${rolled.becomes?.name ?? 'unchanged'}';
      return rolled;
    }

    // A check that breaks a grapple ends it (#1127).
    MechanicalState? freed(RuleCheckResult rolled, MechanicalState? state) =>
        decision.escape &&
            state != null &&
            rolled.breakdown.success &&
            effects.autoFail == null &&
            hasCondition(state, 'grappled')
        ? state.copyWith({
            'conditions': [
              for (final one in state.conditions)
                if (parseCondition(one)?.key != 'grappled') one,
            ],
          })
        : null;

    if (helped == null) {
      final loose = freed(result, roller?.state);
      return TurnCheck(
        request,
        result,
        freedBy: loose == null ? null : roller!.characterId,
        stateAfterEscape: loose,
        advantage: effects,
        actor: actor,
        hazard: hazard(result),
        obstacle: obstacle,
      );
    }
    // The same seed, so the same d20, with the die among its modifiers.
    final raised = NarrativeCheckRequest.validate({
      ...request.json,
      'other_modifier': (request.otherModifier + helped.bonus.amount).clamp(
        -100,
        100,
      ),
    }, env);
    final again = engine.resolve(raised);
    final loose = freed(again, helped.state);
    return TurnCheck(
      raised,
      again,
      freedBy: loose == null ? null : roller!.characterId,
      stateAfterEscape: loose,
      hazard: hazard(again),
      advantage: effects.withAdjustment(helped.bonus),
      actor: actor,
      bonusUsedBy: roller!.characterId,
      stateAfterBonus: helped.state,
      obstacle: obstacle,
    );
  }

  /// A check the whole party makes (#1127): half of them succeeding is
  /// success. The result kept is that of [first], or of the first whose own
  /// roll went as the group's did.
  TurnCheck _groupCheck(
    List<({String name, CheckStats stats, CheckDecision ask})> members, {
    required String? first,
    required EngineRules rules,
    required String turnId,
    Obstacle? obstacle,
  }) {
    final engine = NarrativeCheckEngine(env: env);
    final rolled = [
      for (final one in members)
        () {
          final effects = checkAdvantageOf(
            one.ask,
            stats: one.stats,
            rules: rules,
            seed: checkSeed(
              one.name == first ? turnId : '$turnId:group:${one.name}',
            ),
          );
          final request = checkRequest(
            one.ask,
            stats: one.stats,
            rules: rules,
            seed: checkSeed(
              one.name == first ? turnId : '$turnId:group:${one.name}',
            ),
            env: env,
          );
          final result = switch (effects.autoFail) {
            final reason? => engine.autoFail(request, reason),
            null => engine.resolve(request),
          };
          return (
            name: one.name,
            request: request,
            result: result,
            effects: effects,
            success: result.breakdown.success && effects.autoFail == null,
          );
        }(),
    ];
    final made = rolled.where((one) => one.success).length;
    final success = made * 2 >= rolled.length;
    final kept =
        rolled
            .where((one) => one.name == first && one.success == success)
            .firstOrNull ??
        rolled.firstWhere((one) => one.success == success);
    return TurnCheck(
      kept.request,
      kept.result,
      advantage: kept.effects,
      actor: kept.name,
      obstacle: obstacle,
      group: [
        for (final one in rolled)
          describeCheck(one.result, advantage: one.effects, actor: one.name),
        'Group check: $made of ${rolled.length} succeed, so the group '
            '${success ? 'succeeds' : 'fails'}.',
      ],
    );
  }

  /// Saves the turn [id] of [campaign] from the model's whole reply, [raw],
  /// of which the player saw [shown]. The reply's NPC state proposals are
  /// validated and applied, and the new state is saved in the turn's own
  /// transaction.
  ///
  /// A proposal that fails validation, of any type, is left out and the
  /// turn is still saved: the story the player read stands either way
  /// (ADR-003, #519). That covers a proposal whose envelope is malformed or
  /// holds a number that cannot be stored, such as `1e999` (see
  /// `buildTurn`), and an NPC proposal the engine refuses, which is dropped
  /// whole while the others are applied (see `applyNpcProposals`). How many
  /// were left out is recorded on [trace].
  ///
  /// [beatId] is the active beat the turn's prompt named
  /// ([DeviceTurnPrompt.beatId]). A proposal to finish it moves the
  /// approved outline on (see `advanceOutline`), saved in the same
  /// transaction. A beat proposal that may not be applied is left out and
  /// the turn is still saved: the story the player read stands either way.
  ///
  /// [check] is the narrative check rolled for the turn, or null. It is
  /// recorded on the turn as a rules result and an outcome.
  ///
  /// Proposals to change a character's hit points or conditions are
  /// checked and applied (see `applyMechanicalProposals`), and each changed
  /// character's state is saved in the same transaction. One that may not
  /// be applied is left out, as a beat proposal is.
  ///
  /// Memory, relationship, world fact and location proposals are checked
  /// the same way (see `applyFactProposals` and `applyLocationProposals`).
  /// The places a turn creates or changes, and those the layout gives a
  /// position, are saved in the same transaction. A location proposal that
  /// may not be applied is left out, and the turn is still saved.
  ///
  /// A move proposal makes a known place the current one, revealed and
  /// visited (see `applyMoveProposals`); the turn is stored with the
  /// current place under `location_id`, carried from the last turn when it
  /// does not move.
  ///
  /// [opening] is the source of a campaign's opening turn (see
  /// `OpeningSource`), or null for a player's turn. An opening has no
  /// player input: the engine is given [openingAction] in its place, and
  /// the turn is stored with an empty `player_input` and the source under
  /// `opening`. A player's turn with an empty action is still refused.
  ///
  /// [raw] is read with `readTurnReply` (#407), which also reads a reply
  /// with a short lead-in or loose proposal envelopes, and what it found is
  /// recorded on [trace] first.
  ///
  /// Throws a [TurnStreamException] and saves nothing when the reply cannot
  /// be read or its narration is not what was shown (`model_invalid_output`),
  /// or the turn is not acceptable ([turnInvalid]). That includes a turn
  /// whose rows hold a value that cannot be stored as JSON, such as an
  /// infinity from the engine's own sums.
  Future<SavedTurn> save({
    required TurnContext context,
    required List<Map<String, dynamic>> existing,
    required String id,
    required String playerInput,
    required String raw,
    required String shown,
    required TurnTrace trace,
    String? beatId,
    bool strainHeld = false,
    TurnCheck? check,
    FeatureRoll? feature,
    Noticed? noticed,
    DeathSaveRoll? deathSave,
    List<DeathSaveRoll> deathSaves = const [],
    EncounterRoll? encounter,
    FightTurn? fight,
    List<Standing>? standing,
    String? opening,
    JudgeReply? judge,
    String? contradicted,
    ({List<int> asked, String reply})? healing,
  }) async {
    final saves = [?deathSave, ...deathSaves];
    final campaign = context.campaign;
    // Read loosely, as the reply was streamed (#407), and traced before
    // anything can fail.
    final reply = readTurnReply(raw);
    trace.recordReply(reply);
    if (reply.problem != null) {
      throw TurnStreamException(
        invalidOutputMessage,
        requestId: trace.requestId,
        code: invalidOutput,
      );
    }
    // The judge fills in what the story reply left out (#1185).
    // What the story did not say healed, as answered since (#1124).
    var proposals = healing == null
        ? reply.proposals
        : answeredHealing(reply.proposals, healing.asked, healing.reply);
    // The story was not told of a held beat, so it cannot finish it (#1453).
    if (strainHeld) proposals = _withoutBeatMoves(proposals);
    if (judge != null) {
      final relationship =
          context.relationship &&
          !campaign.isGameMaster &&
          context.npc != null &&
          context.user != null;
      final offered = beatId == null || !relationship
          ? null
          : await orNull(() => _store.engineState.approvedOutline(campaign.id));
      final judged = applyJudge(
        proposals,
        judge,
        offeredBeatId: beatId,
        playerName: context.user?.name ?? '',
        npcName: relationship ? context.npc!.name : null,
        direction: offered?.beats
            .where((beat) => beat.id == beatId)
            .firstOrNull
            ?.relationshipDirection,
        relationships: campaign.primaryNpcState?.relationships ?? const {},
        step: RelationshipPace.step(context.relationshipPace),
        rise: RelationshipPace.rise(context.relationshipPace),
        activityAsked:
            !campaign.isGameMaster &&
            campaign.primaryNpcState?.currentActivity != null,
        bondable:
            !relationship ||
            !bondedRecently(campaign.primaryNpcState, context.user!.name),
        endedStatus: relationship
            ? endedRelationshipStatus(
                context.relationshipKind,
                context.relationshipStatus,
              )
            : null,
      );
      proposals = judged.proposals;
      trace.judgeFilledBeat = judged.filledBeat;
      trace.judgeFilledScore = judged.filledScore;
      trace.judgeFilledStatus = judged.filledStatus;
      trace.judgeRefused = judged.refused;
    }
    // A promise the player broke lowers how the NPC feels (#1152).
    if (context.relationship && context.npc != null && context.user != null) {
      proposals = withBrokenPromises(
        proposals,
        known: savedCommitments(
          existing,
          removed: context.row[removedCommitmentsKey],
        ),
        said:
            '${opening != null ? '' : playerInput}\n'
            '${stripSpeakerTags(reply.narration)}',
        playerName: context.user!.name,
        npcName: context.npc!.name,
        relationships: campaign.primaryNpcState?.relationships ?? const {},
        step: RelationshipPace.step(context.relationshipPace),
        rise: RelationshipPace.rise(context.relationshipPace),
      );
    }
    // Whether this turn opened the strain the story was not told of (#1453).
    final opened =
        strainHeld &&
        opensStrain(judge, movedColder: _movedApart(context, proposals, judge));
    if (strainHeld) {
      trace.strainOpened = opened;
      trace.strainBy = judge?.strain;
      if (!opened) proposals = _withoutBeatMoves(proposals);
    }
    if (await _passesOver(
      context,
      existing,
      proposals,
      beatId,
      movedColder: strainHeld ? opened : _movedApart(context, proposals, judge),
    )) {
      trace.beatPassedOver = true;
      proposals = [
        ...proposals,
        {
          'type': beatTransitionProposal,
          'updates': {'status': BeatStatus.skipped},
          'source': outlineEngineSource,
          'reason': passedOverReason,
        },
      ];
    }
    final AppliedTurn applied;
    var envelopesRejected = 0;
    final npcRejections = <String>[];
    try {
      applied = applyTurn(
        buildTurn(
          campaign: campaign,
          playerInput: opening != null ? openingAction : playerInput,
          raw: raw,
          shown: shown,
          turnId: id,
          env: env,
          parsed: (
            // As the stream put names back in what was shown (#1406).
            narration: nameTaggedSubjects(reply.narration, context.speakerCast),
            proposals: proposals,
          ),
          onDropped: (_) => envelopesRejected++,
        ),
        campaign,
        // Seeded, so this is the roll the narration was given.
        ruleChecks: [if (check != null) check.request],
        // How far a relationship moves in a turn is limited (#1046).
        relationshipWith: context.relationship
            ? (context.user ?? context.partner)?.name
            : null,
        step: RelationshipPace.step(context.relationshipPace),
        rise: RelationshipPace.rise(context.relationshipPace),
        env: env,
        onRejected: (_, rejection) => npcRejections.add(rejection.problem),
      );
    } on TurnGenerationError catch (error) {
      throw TurnStreamException(
        error.message,
        requestId: trace.requestId,
        code: error.code,
      );
    } on EngineValueError {
      throw TurnStreamException(
        'This turn could not be played.',
        requestId: trace.requestId,
        code: turnInvalid,
      );
    }
    final turn = applied.turn;
    final npcIds = turn.appliedUpdateIds;
    final advance = await _advance(turn, beatId);
    // The feelings kept with a history besides the primary NPC's: a game
    // master pair's second (#783, #1159) and each followed character's
    // (#1158). Each is limited as the first is; the fact then records the
    // limited score.
    final step = RelationshipPace.step(context.relationshipPace);
    final rise = RelationshipPace.rise(context.relationshipPace);
    final followed = _followed(context);
    final pair =
        context.relationship &&
        context.user == null &&
        context.partner != null &&
        context.npc != null;
    final feelings = <(Character, Character)>[
      if (pair) (context.partner!, context.npc!),
      for (final other in followed) (other, context.user!),
    ];
    var factTurn = turn;
    final before = <String, NpcState>{};
    NpcState after(Character from, Character to, Set<String>? only) =>
        partnerFeelingAfter(
          turn,
          before[from.id]!,
          partner: from,
          primary: to,
          step: step,
          rise: rise,
          only: only,
          env: env,
        );
    if (feelings.isNotEmpty) {
      final known = await _store.engineState.campaignFacts(
        context.id,
        env: env,
      );
      // What the followed and the primary NPC feel about each other.
      if (followed.isNotEmpty) {
        factTurn = withCappedFeelings(
          factTurn,
          [context.npc!, ...followed],
          known,
          step: step,
          rise: rise,
        );
      }
      for (final (from, to) in feelings) {
        before[from.id] =
            await _feelingState(context, from, to, known) ??
            NpcState.validate({'character_id': from.id}, env);
        factTurn = withPartnerFeeling(
          factTurn,
          after(from, to, null),
          partner: from,
          primary: to,
        );
      }
    }
    final (facts, names) = await _facts(context, factTurn);
    final moved = <({Character from, Character to, NpcState state})>[];
    for (final (from, to) in feelings) {
      final state = after(from, to, {...facts.appliedIds});
      // Not by the history's length, which stops growing at its cap (#577).
      if (!identical(state, before[from.id])) {
        moved.add((from: from, to: to, state: state));
      }
    }
    // New places ask the player first only when the campaign says so and
    // the device shows the map (#804).
    final ask =
        context.engineRules.asksAboutPlaces &&
        await _store.advancedFeaturesOn();
    final places = await _locations(campaign, turn, ask: ask);
    final move = await _move(campaign, turn, existing, places);
    // A Narrative campaign keeps its stored hit points and conditions as
    // they are, unused, and warns of none.
    final narrative = context.narrative;
    final continuity = narrative ? null : await _continuity(context);
    final played = fight;
    final started = played == null
        ? null
        : startFights(
            turn,
            played.fight,
            monsters:
                turn.proposedUpdates.any(
                  (proposal) => proposal.type == fightProposal,
                )
                ? await _look(context).srdMonsters()
                : const [],
            taken: _characterNames(context),
            level: await _look(context).playerLevel(),
          );
    var mechanics = narrative
        ? null
        : await _mechanics(
            turn,
            context,
            saves,
            foes: started?.fight?.standing ?? const [],
            fight: played,
            clock: savedWorldClock(existing),
            brokenRest: encounter?.broken,
            quest: _questPays(context, advance),
          );
    // Time in the story (#1110): what the reply says passed, or a rest took.
    final time = timePassed(
      turn.proposedUpdates,
      from: savedWorldClock(existing),
      applied: {...?mechanics?.appliedIds},
      // The opening has no line of the player's.
      playerLine: opening != null ? '' : playerInput,
      inFight: played?.fight != null,
      brokenRest: encounter?.broken?.minutes,
    );
    // What the story's harm and the time do to the spells held (#1134), and
    // what the turn's end does to the timed conditions (#1123).
    final spellWords = [...?played?.spellWords];
    if (!narrative) {
      mechanics = await _holdSpells(
        mechanics,
        context,
        turnId: turn.id,
        deathSaves: saves,
        clock: savedWorldClock(existing).add(time.minutes),
        moved: time.minutes > 0,
        fight: played,
        foes: started?.fight?.standing ?? const [],
        words: spellWords,
      );
      mechanics = await _tickConditions(
        mechanics,
        context,
        turnId: turn.id,
        deathSaves: saves,
        clock: savedWorldClock(existing).add(time.minutes),
        moved: time.minutes > 0,
        fight: played,
      );
      // Those who shook a spell off may have been all it held (#1134).
      if (mechanics != null) {
        final freed = releaseSpells(mechanics.characters, env: env);
        spellWords.addAll(freed.words);
        if (freed.changed.isNotEmpty) {
          mechanics = _withChanges(mechanics, freed.characters, freed.changed, [
            for (final line in freed.lines)
              MechanicalOutcome(line.key, line.text),
          ]);
        }
      }
    }
    final castActivity = await _castActivity(turn, context, mechanics);
    final warnings = continuityWarnings(
      turn,
      player: continuity,
      mechanics: mechanics,
    );
    // A relationship campaign journals the turning points of the
    // relationship, up and down (#1148). It does not list the NPC's changes below the story
    // (#479): the story shows them, and the NPC state page has them.
    final relationship = context.relationship;
    final other = context.user ?? context.partner;
    final standings = <String, RelationshipStanding>{};
    final turningPoints = <String>{};
    for (final (from, to, state) in [
      if (npcIds.isNotEmpty &&
          relationship &&
          context.npc != null &&
          other != null)
        (
          context.campaign.primaryNpcState,
          other.name,
          applied.campaign.primaryNpcState!,
        ),
      for (final m in moved) (before[m.from.id], m.to.name, m.state),
    ]) {
      final id = state.characterId;
      final (:event, :standing) = relationshipTurningPoint(
        from,
        state,
        to,
        saved: await _store.engineState.relationshipStanding(campaign.id, id),
      );
      if (event != null) turningPoints.add(event);
      if (standing != null) standings[id] = standing;
    }
    // An entry has one: the most notable of the turn's.
    final turningPoint = const [
      JournalEventType.relationshipMilestone,
      JournalEventType.relationshipSetback,
      JournalEventType.relationshipRecovery,
    ].where(turningPoints.contains).firstOrNull;
    // What the two are to each other (#1146), against the feeling the turn
    // leaves. One the player set while the reply was written stays.
    final npcState = applied.campaign.primaryNpcState;
    final savedStatus = await _savedStatus(campaign);
    final status = relationshipStatusAfter(
      turn,
      kind:
          context.npc == null ||
              other == null ||
              savedStatus != context.relationshipStatus
          ? RelationshipKind.open
          : context.relationshipKind,
      from: savedStatus,
      band: RelationshipBand.of(
        playerScore(npcState?.relationships, other?.name ?? ''),
      ),
    );
    trace.relationshipStatusRejectionReason = status.problem;
    // The first one names what they already were: nothing changed.
    final changedStatus =
        RelationshipStatus.read(savedStatus, context.relationshipKind) == null
        ? null
        : status.status;
    final danger = encounter == null ? null : sceneDangerAfter(encounter);
    final fought = played == null
        ? null
        : fightAfter(
            turn,
            started!.fight,
            before: played.before,
            mechanics: mechanics,
            rolls: played.round.rolls,
            morale: played.round.morale,
            attacked: played.round.attacked,
            moved: move.moved,
            helpless: _helpless(
              (mechanics?.characters[MechanicalTarget.player] ??
                      played.round.characters[MechanicalTarget.player])
                  ?.state,
            ),
            danger: switch (danger?['danger']) {
              final num score => score.toDouble(),
              _ => null,
            },
          );
    // Those of a minute end with the fight (#1123).
    if (fought?.ended != null) {
      mechanics = _recovered(
        _endFightConditions(
          _endFightSpells(mechanics, turnId: turn.id, words: spellWords),
        ),
        fought!.fight.fired,
      );
    }
    // What a fight that has just ended gives (#1119).
    mechanics = await _withSpoils(
      mechanics,
      fought,
      context,
      deathSaves: saves,
      turnId: turn.id,
    );
    // What finishing a quest beat gives (#1345).
    if (_questPays(context, advance)) {
      mechanics = await _withReward(mechanics, context, deathSaves: saves);
    }
    final past = StoryLookup(existing);
    // The traps the story set (#1128), at the place the turn ended at. The
    // player is told of none.
    final hazards = narrative
        ? const HazardChanges()
        : setHazards(
            turn,
            known: past.hazards,
            placeId: move.placeId,
            changed: {
              // One nobody set has no ID, and is not kept.
              if (check?.hazard case final met? when met.hazard.id.isNotEmpty)
                met.hazard.id: ?met.becomes,
            },
            noticed: noticed?.hazardIds ?? const {},
            rolls: [...?noticed?.lines, ...?played?.hazardLines],
            met:
                check?.hazard != null ||
                played?.struck != null ||
                (noticed?.hazards.isNotEmpty ?? false),
          );
    // And the locks and secrets.
    final features = narrative
        ? const FeatureChanges()
        : setFeatures(
            turn,
            known: past.features,
            fromId: past.placeId,
            placeId: move.placeId,
            moved: await _lockedElsewhere(
              past,
              withStanding(
                past.standing,
                standingToldAt(standing ?? const [], past.placeId),
              ),
              context,
              endId: move.placeId,
              said: turn.narration,
            ),
            tried: feature?.feature.id,
            succeeded: feature?.success ?? false,
            noticed: noticed?.secretIds ?? const {},
          );
    // Where people and things are: what the check decision read in the last
    // narration, then what this reply reports of its own.
    final told = proposedStanding(
      turn.proposedUpdates,
      known: withStanding(past.standing, standing ?? const []),
      said: turn.narration,
      player: context.user?.name,
      hidden: past.hidden,
    );
    final stands = [...?standing, ...told.changes];
    // The promises made, moved, kept or broken (#1152).
    final promises = context.relationship
        ? commitmentChanges(
            turn.proposedUpdates,
            existing: existing,
            removed: context.row[removedCommitmentsKey],
            said:
                '${opening != null ? '' : playerInput}\n'
                '${stripSpeakerTags(turn.narration)}',
            player: context.user?.name,
            names: [
              ?context.npc?.name,
              ?context.partner?.name,
              for (final other in context.cast) other.character.name,
            ],
            clock: savedWorldClock(existing),
          )
        : const CommitmentChanges();
    final shownWarnings = [
      ...places.warnings,
      ...warnings.warnings,
      if (contradicted != null)
        ContinuityWarning(
          contradictionWarning(contradicted),
          source: WarningSource.model,
        ),
      // Once, not on every turn that asks for it again.
      if (status.refused case final refused?
          when existing.isEmpty ||
              proposedRelationshipStatus(existing.last['proposed_updates']) !=
                  refused)
        ContinuityWarning(
          relationshipStatusWarning(
            context.npc!.name,
            other!.name,
            refused,
            status.problem!,
          ),
          source: WarningSource.engine,
        ),
    ];
    final outcomes = [
      if (turn.rulesResults.isNotEmpty)
        for (final outcome in turn.outcomes)
          // What gave the check advantage, disadvantage or a penalty (#571),
          // and the engine rules that changed it (#670), so the saved turn
          // shows it as it was shown in play.
          if (outcome.kind == ruleCheckOutcomeKind &&
              check != null &&
              (!check.advantage.isEmpty ||
                  check.actor != null ||
                  check.obstacle != null ||
                  check.group.isNotEmpty))
            {
              ...outcome.json,
              'payload': {
                ...outcome.payload,
                ...check.advantage.json,
                // Whose check it was, in a game master story (#848).
                'actor': ?check.actor,
                // What it was against, whose difficulty is kept.
                obstacleKey: ?check.obstacle?.json,
                if (check.group.isNotEmpty) groupKey: check.group,
              },
            }
          else
            outcome.json,
      for (final warning in shownWarnings) warning.outcome(env: env).json,
      if (!narrative)
        for (final roll in saves) roll.turnOutcome(env: env).json,
      // What the player used, for the transcript and for Regenerate.
      if (used case final done? when done.outcomes.isNotEmpty)
        TurnOutcome.validate({
          'kind': itemUseOutcomeKind,
          'payload': {
            'source': picked!.source,
            'target': picked!.target,
            'by': picked!.by,
            'lines': [for (final one in done.outcomes) one.summary],
          },
          'authoritative': false,
        }, env).json,
      if (used == null && classPowers.contains(picked?.source.toLowerCase()))
        TurnOutcome.validate({
          'kind': itemUseOutcomeKind,
          'payload': {
            'source': picked!.source,
            'target': picked!.target,
            'by': picked!.by,
            'lines': const <String>[],
          },
          'authoritative': false,
        }, env).json,
      // The scene's danger and the encounter roll, for the director only.
      // Kept on the turn, so Undo brings back the score before it.
      if (danger case final payload?)
        TurnOutcome.validate({
          'kind': sceneDangerOutcomeKind,
          'payload': payload,
          'authoritative': false,
        }, env).json,
      // The strain this turn opened, so the next ones play it (#1453).
      if (opened && beatId != null)
        TurnOutcome.validate({
          ...strainOpenedOutcome(beatId),
          'authoritative': false,
        }, env).json,
      // The story's day and time, kept on the turn that moved it (#1110).
      if (time.minutes > 0)
        TurnOutcome.validate({
          'kind': worldClockOutcomeKind,
          'payload': savedWorldClock(existing).add(time.minutes).payload,
          'authoritative': false,
        }, env).json,
      // The fight as this turn left it (#1081), for the next turn.
      if (fought != null &&
          (fought.fight.foes.isNotEmpty || fought.rolls.isNotEmpty))
        TurnOutcome.validate({
          'kind': fightOutcomeKind,
          'payload': fought.payload,
          'authoritative': false,
        }, env).json,
      // What the turn did to the traps and hazards (#1128).
      if (!hazards.isEmpty)
        TurnOutcome.validate({
          'kind': hazardOutcomeKind,
          'payload': hazards.payload,
          'authoritative': false,
        }, env).json,
      if (!features.isEmpty)
        TurnOutcome.validate({
          'kind': featureOutcomeKind,
          'payload': features.payload,
          'authoritative': false,
        }, env).json,
      if (stands.isNotEmpty)
        TurnOutcome.validate({
          'kind': standingOutcomeKind,
          'payload': standingPayload(stands),
          'authoritative': false,
        }, env).json,
      if (!promises.isEmpty)
        TurnOutcome.validate({
          'kind': commitmentOutcomeKind,
          'payload': promises.payload,
          'authoritative': false,
        }, env).json,
    ];
    // An NPC state proposal that also carries a memory is applied twice, as
    // the state change and as the memory fact (#600); its ID is listed once.
    final appliedIds = {
      ...npcIds,
      ?advance?.appliedId,
      ...?mechanics?.appliedIds,
      ...?castActivity?.appliedIds,
      ?status.appliedId,
      ...facts.appliedIds,
      ...places.appliedIds,
      ...move.appliedIds,
      ...?started?.appliedIds,
      ...?fought?.appliedIds,
      ...hazards.appliedIds,
      ...features.appliedIds,
      ...told.appliedIds,
      ...promises.appliedIds,
      ?time.appliedId,
    }.toList();
    // The move's version of a place wins: it ran on the places after the
    // location proposals.
    final placeRows = {
      for (final place in places.rows) place.id: place,
      for (final place in move.added) place.id: place,
      ?move.place?.id: ?move.place,
    };
    final engineRows = <LocalRow>[
      if (npcIds.isNotEmpty || status.status != null)
        EngineStateStore.npcStateRow(
          campaign.id,
          npcState ?? NpcState.validate({'character_id': context.npc!.id}, env),
          standing:
              standings[campaign.primaryNpcId] ??
              await _store.engineState.relationshipStanding(
                campaign.id,
                campaign.primaryNpcId!,
              ),
          status: status.status ?? savedStatus,
        ),
      for (final m in moved)
        EngineStateStore.npcStateRow(
          campaign.id,
          m.state,
          standing: standings[m.state.characterId],
          status: await _store.engineState.relationshipStatus(
            campaign.id,
            m.state.characterId,
          ),
        ),
      if (advance != null && advance.changed)
        EngineStateStore.outlineRow(advance.outline),
      for (final target in mechanics?.changed ?? const <String>{})
        // A cast member whose lines the turn also changed is saved once
        // below, with both (#923), and a foe with the fight (#1081).
        if (!mechanics!.characters[target]!.creature &&
            !(castActivity?.changed.contains(
                  mechanics.characters[target]!.characterId,
                ) ??
                false))
          EngineStateStore.mechanicalStateRow(
            campaign.id,
            mechanics.characters[target]!.characterId,
            mechanics.characters[target]!.state,
          ),
      for (final id in castActivity?.changed ?? const <String>{})
        EngineStateStore.mechanicalStateRow(
          campaign.id,
          id,
          castActivity!.characters[id]!.state,
        ),
      ?await _journalRow(
        turn.copyWith({'applied_update_ids': appliedIds}),
        advance,
        relationshipEvent: turningPoint,
        relationshipStatus: changedStatus,
        promiseBroken: promises.broken.isNotEmpty,
      ),
      for (final fact in facts.recorded) EngineStateStore.campaignFactRow(fact),
      for (final place in placeRows.values)
        EngineStateStore.locationRow(campaign.id, place),
    ];
    final engineTurn = <String, dynamic>{
      'proposed_updates': [
        for (final proposal in turn.proposedUpdates) proposal.json,
      ],
      'applied_update_ids': appliedIds,
      'created_at': turn.createdAt,
      if (turn.rulesResults.isNotEmpty)
        'rules_results': [for (final result in turn.rulesResults) result.json],
      if (outcomes.isNotEmpty) 'outcomes': outcomes,
      openingKey: ?opening,
      placeKey: ?move.placeId,
    };
    try {
      // A last-resort guard: proposals that cannot be stored are already
      // left out in buildTurn (#519), but the rows the engine works out
      // itself, such as positions, mechanics and the outline, are checked
      // here so a NaN or infinity fails the turn cleanly instead of in the
      // middle of the database write.
      jsonEncode([engineTurn, for (final row in engineRows) row.payload]);
    } on JsonUnsupportedObjectError {
      throw TurnStreamException(
        'This turn could not be played.',
        requestId: trace.requestId,
        code: turnInvalid,
      );
    }
    await _store.saveTurn(
      campaignId: campaign.id,
      existing: existing,
      id: id,
      playerInput: opening != null ? '' : playerInput,
      narration: turn.narration,
      engineRows: engineRows,
      engineTurn: engineTurn,
    );
    if (encounter?.requested ?? false) {
      // The turn is saved: failing to clear the request must not fail it.
      await orNull(() async => _store.encounterDone(campaign.id));
    }
    if (opening != null) trace.opening = opening;
    trace.beatAdvanced = advance?.changed ?? false;
    trace.proposalEnvelopesRejected = envelopesRejected;
    trace.npcProposalsRejected = npcRejections.length;
    // Fixed words only, never the model's text (#916).
    trace.npcRejectionReasons = TurnTrace.joinedWords(
      npcRejections,
      separator: '; ',
    );
    trace.mechanicalApplied = mechanics?.appliedIds.length ?? 0;
    trace.mechanicalRejected = mechanics?.rejected.length ?? 0;
    trace.foes = fought == null || fought.ended != null
        ? 0
        : fought.fight.standing.length;
    trace.fightEnded = fought?.ended ?? '';
    trace.attacksRolled = played?.round.rolls.length ?? 0;
    trace.inspirationGiven = played?.inspirationGiven ?? 0;
    trace.concentration = spellWords.join(', ');
    trace.heldBonusesRolled = played?.bonusesRolled ?? 0;
    // Fixed words only, never the model's text.
    trace.fightRejectionReasons = TurnTrace.joinedWords([
      ...?started?.rejected,
      ...?fought?.rejected,
    ], separator: '; ');
    trace.hazardsSet = hazards.set.length;
    // Fixed words only, never the model's text.
    trace.hazardRejectionReasons = TurnTrace.joinedWords(
      hazards.rejected,
      separator: '; ',
    );
    trace.featuresSet = features.set.length;
    trace.featuresOpened = features.openedByStory;
    trace.featureRejectionReasons = TurnTrace.joinedWords(
      features.rejected,
      separator: '; ',
    );
    trace.beatProposalsRejected = advance?.rejected.length ?? 0;
    trace.factsRecorded = facts.appliedIds.length;
    trace.factProposalsRejected = facts.rejected.length;
    trace.placesCreated = places.created.length;
    trace.placesUpdated = places.updated.length;
    trace.locationProposalsRejected = places.rejected.length;
    trace.locationPartsDropped = places.dropped.length;
    trace.locationContradictions = places.contradictions.length;
    trace.moved = move.moved;
    trace.moveProposalsRejected = move.rejected.length;
    // Fixed words only, never the model's text (#407).
    trace.locationRejectionReasons = TurnTrace.joinedWords([
      for (final rejected in places.rejected) rejected.problem,
    ], separator: '; ');
    trace.locationDropReasons = TurnTrace.joinedWords([
      for (final part in places.dropped) part.problem,
    ], separator: '; ');
    trace.moveRejectionReasons = TurnTrace.joinedWords([
      for (final rejected in move.rejected) rejected.problem,
    ], separator: '; ');
    trace.castActivityRejectionReasons = TurnTrace.joinedWords([
      ...?castActivity?.rejected.map((rejected) => rejected.problem),
    ], separator: '; ');
    trace.mechanicalRejectionReasons = TurnTrace.joinedWords([
      for (final rejected in mechanics?.rejected ?? const [])
        '${mechanicalChangeWord(rejected)}: ${rejected.problem}',
    ], separator: '; ');
    trace.factRejectionReasons = TurnTrace.joinedWords([
      for (final rejected in facts.rejected) rejected.problem,
    ], separator: '; ');
    trace.locationRepairs = TurnTrace.joinedWords(places.repairs);
    trace.moveRepairs = TurnTrace.joinedWords(move.repairs);
    trace.continuityWarnings = shownWarnings.length;
    trace.continuityWarningsRejected = warnings.rejected.length;
    return SavedTurn(
      stateUpdates: npcIds.length,
      relationship: relationship,
      finishedBeat: advance?.finished,
      next: advance?.next,
      mechanicalChanges: [
        for (final outcome in mechanics?.outcomes ?? const []) outcome.summary,
        ...?fought?.summaries,
      ],
      rejectedBeatProposals: [
        for (final rejected in advance?.rejected ?? const []) rejected.problem,
      ],
      factSummaries: facts.summaries(names),
      placeSummaries: [...places.summaries, ...move.summaries],
    );
  }

  /// What [turn]'s move proposals do, on [places], the places after its
  /// location proposals, from the place the latest of [existing] ended at
  /// (see `applyMoveProposals`). When the stored places cannot be read the
  /// campaign has no current place and no move is applied; the turn is
  /// still saved.
  Future<MoveChanges> _move(
    Campaign campaign,
    Turn turn,
    List<Map<String, dynamic>> existing,
    LocationChanges places,
  ) async {
    // LocationMapError is an EngineValueError.
    return await orNull(() async {
          var map = places.map;
          if (map == null) {
            final stored = await _store.engineState.locations(campaign.id);
            map = stored.isEmpty ? null : LocationMap(stored);
          }
          // The places only suggested or skipped, so a move may add one.
          final pending = [
            ...await _store.engineState.suggestedLocations(campaign.id),
            ...places.suggested,
          ];
          return applyMoveProposals(
            turn,
            map: map,
            pending: pending,
            currentId: latestPlaceId(existing),
            env: env,
          );
        }) ??
        const MoveChanges();
  }

  /// The places of [campaignId], checked, for the turn prompt; null when
  /// it has none or they cannot be read or do not fit together. The prompt
  /// then lists no places, and the turn goes on.
  // LocationMapError is an EngineValueError.
  Future<LocationMap?> _placeMap(String campaignId) => orNull(() async {
    final places = await _store.engineState.locations(campaignId);
    return places.isEmpty ? null : LocationMap(places);
  });

  /// The locks of other places whose box is at the place the turn began at, or
  /// at [endId], where it ended, or was named by its narration, [said].
  Future<List<PlaceFeature>> _lockedElsewhere(
    StoryLookup past,
    List<Standing> standing,
    TurnContext context, {
    required String? endId,
    required String said,
  }) async {
    if (past.features.isEmpty) return const [];
    final places = placeNames(await _placeMap(context.campaign.id));
    return {
      for (final placeId in {past.placeId, endId})
        for (final one in featuresNow(
          past.features,
          placeId: placeId,
          standing: standing,
          places: places,
          player: context.user?.name,
          said: said,
        ))
          if (one.placeId != past.placeId && one.placeId != endId) one.id: one,
    }.values.toList();
  }

  /// What [turn]'s location proposals change. A proposal that may not be
  /// applied is left out and the turn is still saved, as a fact proposal
  /// is; so is every one when the stored places cannot be read.
  Future<LocationChanges> _locations(
    Campaign campaign,
    Turn turn, {
    bool ask = false,
  }) async {
    if (!turn.proposedUpdates.any(
      (proposal) => proposal.type == locationProposal,
    )) {
      return const LocationChanges();
    }
    return await orNull(
          () async => applyLocationProposals(
            turn,
            existing: await _store.engineState.locations(campaign.id),
            pending: ask
                ? await _store.engineState.suggestedLocations(campaign.id)
                : const [],
            ask: ask,
            env: env,
          ),
        ) ??
        const LocationChanges();
  }

  /// What [turn]'s memory, relationship and world fact proposals change,
  /// and the names of the characters they may name, by ID. A proposal that
  /// may not be applied is left out and the turn is still saved, as a beat
  /// proposal is; so is every one when the campaign's characters cannot be
  /// read. A stored fact that cannot be read is left out (see
  /// `EngineStateStore.campaignFacts`).
  /// How the second NPC of a game master relationship story feels about the
  /// first, with its history (#1159), agreeing with their relationship fact;
  /// null for any other campaign, or before either has said anything.
  Future<NpcState?> _feelingState(
    TurnContext context,
    Character from,
    Character to,
    Iterable<CampaignFact> facts,
  ) async => syncedFeeling(
    await _store.engineState.npcState(context.id, from.id),
    from.id,
    to.name,
    _factScore(facts, from.id, to.id),
    env: env,
  );

  /// The characters [context]'s campaign follows besides its primary NPC
  /// (#1158). A child is never followed.
  List<Character> _followed(TurnContext context) {
    if (!context.relationship || context.user == null || context.npc == null) {
      return const [];
    }
    final ids = followedNpcIds(context.row);
    final children = {for (final child in context.ages.minors) child.id};
    return [
      for (final other in context.cast)
        if (ids.contains(other.character.id) &&
            !children.contains(other.character.id))
          other.character,
    ];
  }

  Future<NpcState?> _partnerState(
    TurnContext context,
    Iterable<CampaignFact> facts,
  ) async {
    final npc = context.npc;
    final partner = context.partner;
    if (!context.relationship ||
        context.user != null ||
        npc == null ||
        partner == null) {
      return null;
    }
    return _feelingState(context, partner, npc, facts);
  }

  Future<(FactChanges, Map<String, String>)> _facts(
    TurnContext context,
    Turn turn,
  ) async {
    if (!context.charactersReadable ||
        !turn.proposedUpdates.any(
          (proposal) =>
              factProposalTypes.contains(proposal.type) ||
              isNpcMemoryAlias(proposal),
        )) {
      return (const FactChanges(), const <String, String>{});
    }
    final characters = [
      ?context.user,
      ?context.npc,
      for (final other in context.cast) other.character,
    ];
    final changes = applyFactProposals(
      turn,
      characters: characters,
      primaryNpcId: context.campaign.primaryNpcId,
      existing: await _store.engineState.campaignFacts(context.id, env: env),
      env: env,
    );
    return (changes, _names(characters));
  }

  /// The player character of [campaign] as [turn] found them, before its
  /// changes, for its continuity warnings; null when they cannot be read,
  /// which gives no warning of its own.
  Future<MechanicalCharacter?> _continuity(TurnContext context) async =>
      switch (context.user) {
        final user? => await orNull(() => _look(context).characterOf(user)),
        null => null,
      };

  /// Whether [campaignId] is played as a story alone (see [PlayStyle]). A
  /// campaign that cannot be read counts as Rules.
  Future<bool> isNarrative(String campaignId) async {
    try {
      return campaignPlayStyle(await _store.campaign(campaignId)) ==
          PlayStyle.narrative;
    } on TypeError {
      return false;
    }
  }

  /// Whether [campaignId] is relationship roleplay (see [CampaignType]).
  /// A campaign that cannot be read counts as an adventure.
  Future<bool> isRelationship(String campaignId) async {
    try {
      return campaignTypeOf(await _store.campaign(campaignId)) ==
          CampaignType.relationship;
    } on TypeError {
      return false;
    }
  }

  /// The names of [characters] by ID.
  /// The names campaign facts are described with in [campaignId]'s turn
  /// prompt, by character ID: the player character, the primary NPC and
  /// the other NPCs, as [prompt] names them. The NPC state page uses them
  /// to tell which pinned facts are sent (#487). Empty when the campaign is
  /// not stored.
  Future<Map<String, String>> factNames(String campaignId) async {
    final context = await _contextOf(campaignId);
    if (context == null) return const {};
    return _names([
      context.user,
      context.npc,
      for (final other in context.cast) other.character,
    ]);
  }

  static Map<String, String> _names(Iterable<Character?> characters) => {
    for (final character in characters)
      if (character != null) character.id: character.name,
  };

  /// The row of [turn]'s journal entry, which names the act, scene and
  /// beat the campaign was at when the turn was played. The outline is not
  /// saved until the turn is, so the stored one is still that place.
  ///
  /// The journal is extra: an outline that cannot be read gives an entry
  /// with no place, and an entry that cannot be made gives no row, so the
  /// turn is saved either way.
  Future<LocalRow?> _journalRow(
    Turn turn,
    OutlineAdvance? advance, {
    String? relationshipEvent,
    String? relationshipStatus,
    bool promiseBroken = false,
  }) async {
    final position = await orNull(
      () async => outlinePosition(
        await _store.engineState.approvedOutline(turn.campaignId),
      ),
    );
    try {
      return EngineStateStore.journalEntryRow(
        turnJournalEntry(
          turn,
          position: position,
          beatFinished: advance?.changed ?? false,
          relationshipEvent: relationshipEvent,
          relationshipStatus: relationshipStatus,
          promiseBroken: promiseBroken,
          env: env,
        ),
      );
    } on EngineValueError {
      return null;
    }
  }

  /// [other] with the lines the story has set for them (#923).
  Future<CastMember> _withLines(
    TurnContext context,
    CastCharacter other, {
    bool dead = false,
  }) async {
    final state = await _look(context).stateOf(other.character.id);
    return other.member.withLines(
      currentActivity: state.currentActivity,
      pursuit: state.pursuit,
      dead: dead,
    );
  }

  /// Whether [other] is dead as this turn starts (#1412): false for one
  /// whose state cannot be read.
  Future<bool> _isDeadNow(
    TurnContext context,
    CastCharacter other,
    List<DeathSaveRoll> saves,
    FightTurn? fight,
  ) async =>
      await orNull(() async {
        final saved = await _look(context).characterOf(other.character);
        return isDead(
          _fought(_savedState(saved, saves, other.character.id), fight).state,
        );
      }) ??
      false;

  /// What [turn]'s `cast_activity` proposals do to the campaign's other
  /// NPCs (#923), or null when it has none. Each member starts from the
  /// state [mechanics] left them in, so a turn that hurts a member and sets
  /// their activity keeps both.
  Future<CastActivityChanges?> _castActivity(
    Turn turn,
    TurnContext context,
    MechanicalResult? mechanics,
  ) async {
    if (context.cast.isEmpty ||
        !turn.proposedUpdates.any(
          (proposal) => proposal.type == castActivityProposal,
        )) {
      return null;
    }
    final members = <MechanicalCharacter>[];
    for (final other in context.cast) {
      final after = mechanics?.characters[other.character.name];
      members.add(
        after != null && after.characterId == other.character.id
            ? after
            : await _look(context).characterOf(other.character),
      );
    }
    return applyCastActivity(turn, members);
  }

  /// What [turn]'s mechanical proposals do to the campaign's two
  /// characters, or null when it has none and no [deathSaves].
  ///
  /// With the turn's death saves (#568), each character that rolled starts
  /// from the state it left them in, and their row is saved even when no
  /// proposal changes it. A game master story (#847) has no player: its
  /// NPCs are keyed by name and follow the dying rules (`npcsDie`).
  /// The healing in [proposals] that does not say what heals, to be asked
  /// about before the turn is saved (#1124), or null when there is none.
  Future<List<({int index, String name})>?> healingToAsk(
    TurnContext context,
    List<Map<String, dynamic>> proposals,
  ) async {
    if (context.narrative ||
        !proposals.any(
          (proposal) =>
              proposal['updates'] is Map &&
              (proposal['updates'] as Map)['change'] ==
                  MechanicalChangeType.healing,
        )) {
      return null;
    }
    final loaded = await _targets(context, const []);
    if (loaded == null) return null;
    final unclear = [
      for (final one in unclearHealing(
        proposals,
        loaded.characters,
        await _look(context).fightersOf(loaded.characters),
      ))
        // Not what was already used (#1317).
        if (picked == null ||
            !repeatsUse(
              proposals[one.index]['updates'] as Map,
              picked!,
              loaded.characters,
            ))
          one,
    ];
    return unclear.isEmpty ? null : unclear;
  }

  Future<MechanicalResult?> _mechanics(
    Turn turn,
    TurnContext context,
    List<DeathSaveRoll> deathSaves, {
    List<Foe> foes = const [],
    FightTurn? fight,
    WorldClock clock = const WorldClock(),
    BrokenRest? brokenRest,
    // A finished beat pays this turn (#1345).
    bool quest = false,
  }) async {
    final round = fight?.round;
    // The app keeps the money the player's action states (#1275).
    final payments = !context.campaign.isGameMaster;
    if (deathSaves.isEmpty &&
        used == null &&
        brokenRest == null &&
        !(payments &&
            (statedPayment(turn.playerInput) != null ||
                statedReceipt(turn.playerInput) != null)) &&
        (round?.changed.isEmpty ?? true) &&
        !turn.proposedUpdates.any(
          (proposal) => proposal.type == mechanicalChangeProposal,
        )) {
      return null;
    }
    final loaded = await _targets(context, deathSaves);
    if (loaded == null) return null;
    final gameMaster = context.campaign.isGameMaster;
    // As this turn's attacks left them (#1081).
    final saved = {...loaded.saved, ...?round?.changed};
    final level = context.user == null
        ? null
        : await _look(context).playerLevel();
    final characters = {...loaded.characters, ...?round?.characters};
    final fighters = await _look(context).fightersOf(characters);
    final heals = turn.proposedUpdates.any(
      (proposal) => proposal.payload['change'] == MechanicalChangeType.healing,
    );
    // What the story awards is limited, and listed items go for their price
    // (#1122).
    final limits = !gameMaster && context.engineRules.awardLimits;
    final trades =
        limits &&
        turn.proposedUpdates.any(
          (proposal) => const {
            itemGainedChange,
            itemLostChange,
          }.contains(proposal.payload['change']),
        );
    // A spell that gives a condition sets its own save DC (#1123).
    final sourced = turn.proposedUpdates.any(
      (proposal) => proposal.payload['from'] != null,
    );
    final rules = heals || trades || sourced
        ? await _look(context).srdRules()
        : null;
    characters.addAll({for (final foe in foes) foe.name: foe.character(env)});
    final foeSaves = {
      for (final foe in [...?fight?.fight?.foes, ...foes]) foe.name: foe.saves,
    };
    final result = applyMechanicalProposals(
      turn,
      characters,
      env: env,
      experience: !gameMaster && context.engineRules.usesExperience,
      fightPaysExperience:
          quest ||
          (fight?.fight?.foes.any((foe) => foe.challenge != null) ?? false),
      questPaysCoin: quest,
      fightPaysCoin:
          fight?.fight != null &&
          _coinOf(context, fight!.fight!, turn.id) != null,
      npcsDie: gameMaster,
      used: used == null ? null : picked,
      alsoUsed: round?.uses ?? const [],
      // As this turn's attacks left the foes (#1125).
      inFight: foes.isNotEmpty,
      clock: _minutes(clock),
      brokenRest: brokenRest,
      aid: Aid(
        turnId: turn.id,
        sheets: fighters,
        clock: _minutes(clock),
        rules: context.engineRules,
      ),
      rules: context.engineRules,
      payments: payments,
      limits: limits,
      priced: rules?.items ?? const [],
      saves: ConditionSaves(
        turnId: turn.id,
        clock: _minutes(clock),
        bonus: (target, ability) =>
            CharacterLookup.saveBonus(target, ability, fighters, foeSaves),
        spellDc: (from, target) {
          for (final MapEntry(:key, :value) in fighters.entries) {
            if (key == target) continue;
            if (spellSaveDc(value, from, rules) case final dc?) return dc;
          }
          return null;
        },
      ),
      harm: RolledHarm(
        roll: (severity, index) => rollHarm(
          severity,
          seed: checkSeed('${turn.id}:harm:$index'),
          level: level,
        ),
        heal: (using, by, caster, index, {paidLevel, size, missing = 0}) =>
            healingDose(
              using,
              fighters[by] ?? const FighterSheet(),
              caster,
              index,
              turnId: turn.id,
              rules: rules,
              paidLevel: paidLevel,
              size: size,
              missing: missing,
            ),
        // Nor is a hazard's damage done twice (#1128).
        attacksRolled:
            (round?.rolls.isNotEmpty ?? false) ||
            (fight?.hazardLines.isNotEmpty ?? false),
        slotsSpentBy: round?.casters ?? const {},
        spellsRolled: fight?.spellsRolled ?? const {},
        powersSpent: round?.powersSpent ?? const {},
        shooters: round?.shooters ?? const {},
        ownSpells: {
          ...?fight?.spellsEnded,
          for (final MapEntry(:key, value: one) in characters.entries) ...[
            if (one.state.concentration case final held?) ...[
              held.spell,
              one.name,
            ],
            if (round?.casters.contains(key) ?? false) one.name,
          ],
        },
        foesStand: foes.isNotEmpty,
        inspiredBy: {
          for (final MapEntry(:key, :value) in characters.entries)
            if ({key, value.name}.any(
              (name) => fight?.inspiredBy.contains(name.toLowerCase()) ?? false,
            ))
              key,
        },
      ),
    );
    final refused = used?.rejected ?? const <RejectedMechanicalProposal>[];
    if (saved.isEmpty && refused.isEmpty) return result;
    return MechanicalResult(
      characters: result.characters,
      changed: {...result.changed, ...saved},
      appliedIds: result.appliedIds,
      outcomes: result.outcomes,
      // What the player picked and could not use is warned of (#1317).
      rejected: [...refused, ...result.rejected],
      missingConditions: result.missingConditions,
      unknownConditions: result.unknownConditions,
      flags: result.flags,
    );
  }

  static int _minutes(WorldClock clock) =>
      (clock.day - 1) * 24 * 60 + clock.minute;

  /// [mechanics] after the turn's end has run down each timed condition
  /// (#1123): a repeat save, or its time running out.
  Future<MechanicalResult?> _tickConditions(
    MechanicalResult? mechanics,
    TurnContext context, {
    required String turnId,
    required List<DeathSaveRoll> deathSaves,
    required WorldClock clock,
    required bool moved,
    FightTurn? fight,
  }) async {
    final loaded = mechanics == null
        ? await _targets(context, deathSaves)
        : null;
    final characters = <String, MechanicalCharacter>{
      ...?loaded?.characters,
      ...?fight?.round.characters,
      ...?mechanics?.characters,
    };
    if (characters.values.every(
      (one) =>
          one.state.conditionTimers.isEmpty &&
          !isDead(one.state) &&
          !one.state.conditions.contains(stableCondition),
    )) {
      return mechanics;
    }
    final fighters = await _look(context).fightersOf(characters);
    final foeSaves = {
      for (final foe in fight?.fight?.foes ?? const <Foe>[])
        foe.name: foe.saves,
    };
    final changed = <String>{};
    final outcomes = <MechanicalOutcome>[];
    for (final MapEntry(:key, :value) in characters.entries.toList()) {
      if (isDead(value.state)) {
        // When they died and how long ago, for revival (#1126).
        final since = value.state.deadTurns;
        if (!value.creature && (since ?? 0) <= revivifyTurns) {
          characters[key] = value.withState(
            value.state.copyWith({
              'died_at': value.state.diedAt ?? _minutes(clock),
              'dead_turns': since == null ? 0 : since + 1,
            }),
          );
          changed.add(key);
        }
        continue;
      }
      // The stable have their hours counted from now (#1332).
      final lying = value.creature
          ? null
          : timeStable(
              value.state,
              target: key,
              turnId: turnId,
              clock: _minutes(clock),
            );
      if (lying != null) {
        characters[key] = value.withState(lying);
        changed.add(key);
        continue;
      }
      final ticked = tickConditions(
        value.state,
        name: value.name,
        target: key,
        turnId: turnId,
        clock: _minutes(clock),
        moved: moved,
        bonus: (ability) =>
            CharacterLookup.saveBonus(key, ability, fighters, foeSaves),
        rules: context.engineRules,
        env: env,
      );
      if (ticked == null) continue;
      characters[key] = value.withState(ticked.state);
      changed.add(key);
      outcomes.addAll([
        for (final line in ticked.ended) MechanicalOutcome(key, line),
      ]);
    }
    if (changed.isEmpty) return mechanics;
    return _withChanges(mechanics, characters, {
      ...?loaded?.saved,
      ...?fight?.round.changed,
      ...changed,
    }, outcomes);
  }

  /// [mechanics] after what the story did to those who hold a spell, and the
  /// time that passed (#1134). [words] gets what happened, for logs.
  Future<MechanicalResult?> _holdSpells(
    MechanicalResult? mechanics,
    TurnContext context, {
    required String turnId,
    required List<DeathSaveRoll> deathSaves,
    required WorldClock clock,
    required bool moved,
    required List<Foe> foes,
    required List<String> words,
    FightTurn? fight,
  }) async {
    final loaded = await _targets(context, deathSaves);
    final before = <String, MechanicalCharacter>{
      ...?loaded?.characters,
      ...?fight?.round.characters,
      for (final foe in foes) foe.name: foe.character(env),
    };
    final after = {...before, ...?mechanics?.characters};
    final ended = fight?.spellsEnded ?? const <String>[];
    if (ended.isEmpty && !after.values.any((one) => underSpell(one.state))) {
      return mechanics;
    }
    final fighters = await _look(context).fightersOf(after);
    final held = holdSpells(
      before,
      after,
      bonus: (key) =>
          CharacterLookup.saveBonus(key, 'constitution', fighters, const {}),
      turnId: turnId,
      phase: 'story',
      saves: await _look(context).spellSaves(after, foes),
      over: ended,
      rules: context.engineRules,
      env: env,
    );
    final ticked = tickSpells(
      held.characters,
      turnId: turnId,
      clock: _minutes(clock),
      moved: moved,
      env: env,
    );
    words.addAll([...held.words, ...ticked.words]);
    return _withChanges(
      mechanics,
      ticked.characters,
      {
        ...?loaded?.saved,
        ...?fight?.round.changed,
        ...held.changed,
        ...ticked.changed,
      },
      [
        for (final line in [...held.lines, ...ticked.lines])
          MechanicalOutcome(line.key, line.text),
      ],
    );
  }

  /// [mechanics] without the spells of a minute, at the end of a fight.
  MechanicalResult? _endFightSpells(
    MechanicalResult? mechanics, {
    required String turnId,
    required List<String> words,
  }) {
    if (mechanics == null) return null;
    final ended = tickSpells(
      mechanics.characters,
      turnId: turnId,
      clock: 0,
      moved: false,
      fightEnded: true,
      env: env,
    );
    if (ended.changed.isEmpty) return mechanics;
    words.addAll(ended.words);
    return _withChanges(mechanics, ended.characters, ended.changed, [
      for (final line in ended.lines) MechanicalOutcome(line.key, line.text),
    ]);
  }

  /// [mechanics] with half the ammunition [fired] in a fight just ended back
  /// with who fired it, rounded down (#1135). The SRD takes a minute for it;
  /// AzeRPG's own is that it is always done.
  MechanicalResult? _recovered(
    MechanicalResult? mechanics,
    Map<String, Map<String, int>> fired,
  ) {
    if (mechanics == null || fired.isEmpty) return mechanics;
    final characters = {...mechanics.characters};
    final changed = <String>{};
    final outcomes = <MechanicalOutcome>[];
    for (final MapEntry(:key, :value) in mechanics.characters.entries) {
      var state = value.state;
      final back = <String>[];
      for (final MapEntry(key: name, value: count)
          in (fired[value.name] ?? const <String, int>{}).entries) {
        if (value.creature || count < 2) continue;
        try {
          state = addItem(state, name, count ~/ 2);
          back.add('${count ~/ 2} of the $name');
        } on InventoryRejection {
          continue;
        }
      }
      if (back.isEmpty) continue;
      characters[key] = value.withState(state);
      changed.add(key);
      outcomes.add(
        MechanicalOutcome(key, '${value.name} recovers ${back.join(' and ')}.'),
      );
    }
    return changed.isEmpty
        ? mechanics
        : _withChanges(mechanics, characters, changed, outcomes);
  }

  MechanicalResult? _endFightConditions(MechanicalResult? mechanics) {
    if (mechanics == null) return null;
    final characters = {...mechanics.characters};
    final changed = <String>{};
    final outcomes = <MechanicalOutcome>[];
    for (final MapEntry(:key, :value) in mechanics.characters.entries) {
      if (value.creature) continue;
      final ended = endFightConditions(value.state, name: value.name, env: env);
      if (ended == null) continue;
      characters[key] = value.withState(ended.state);
      changed.add(key);
      outcomes.addAll([
        for (final line in ended.ended) MechanicalOutcome(key, line),
      ]);
    }
    return changed.isEmpty
        ? mechanics
        : _withChanges(mechanics, characters, changed, outcomes);
  }

  static MechanicalResult _withChanges(
    MechanicalResult? mechanics,
    Map<String, MechanicalCharacter> characters,
    Set<String> changed,
    List<MechanicalOutcome> outcomes,
  ) => MechanicalResult(
    characters: characters,
    changed: {...?mechanics?.changed, ...changed},
    appliedIds: mechanics?.appliedIds ?? const [],
    outcomes: [...?mechanics?.outcomes, ...outcomes],
    rejected: mechanics?.rejected ?? const [],
    missingConditions: mechanics?.missingConditions ?? const [],
    unknownConditions: mechanics?.unknownConditions ?? const [],
    flags: mechanics?.flags ?? const [],
  );

  /// The coin [fight] gives when this turn's attacks have won it, in words
  /// (#1119), or null. A game master story has no player character to take it.
  static String? _coinOf(TurnContext context, Fight? fight, String? turnId) =>
      context.campaign.isGameMaster ||
          context.user == null ||
          turnId == null ||
          fight == null ||
          fight.foes.isEmpty ||
          fight.standing.isNotEmpty
      ? null
      : coinFound(spoilsOf(fight, turnId));

  /// [mechanics] with the XP and coin of [fought], when it has just ended
  /// (#1119): the player character's, in a player's story. The XP is their
  /// share, split evenly with those who fought beside them (#1130).
  Future<MechanicalResult?> _withSpoils(
    MechanicalResult? mechanics,
    FightAfter? fought,
    TurnContext context, {
    required List<DeathSaveRoll> deathSaves,
    required String turnId,
  }) async {
    if (fought?.ended == null ||
        context.campaign.isGameMaster ||
        context.user == null) {
      return mechanics;
    }
    final spoils = spoilsOf(fought!.fight, turnId);
    final share = spoils.experience ~/ (1 + fought.fight.allies.length);
    final changes = [
      if (share > 0 && context.engineRules.usesExperience)
        {'change': experienceGainedChange, 'amount': share},
      for (final (coin, amount) in [
        ('gold', spoils.gold),
        ('silver', spoils.silver),
      ])
        if (amount > 0)
          {'change': goldChangedChange, 'amount': amount, 'coin': coin},
    ];
    return _paid(
      mechanics,
      context,
      changes,
      reason: 'a fight won',
      deathSaves: deathSaves,
    );
  }

  /// Whether what [advance] did to the outline pays: a beat completed, in a
  /// player's story played with dice.
  static bool _questPays(TurnContext context, OutlineAdvance? advance) =>
      !context.narrative &&
      !context.campaign.isGameMaster &&
      context.user != null &&
      advance?.finished?.status == BeatStatus.completed;

  /// [mechanics] with what a finished beat pays the player character (#1345).
  Future<MechanicalResult?> _withReward(
    MechanicalResult? mechanics,
    TurnContext context, {
    required List<DeathSaveRoll> deathSaves,
  }) async {
    final player =
        mechanics?.characters[MechanicalTarget.player] ??
        (await _targets(
          context,
          deathSaves,
        ))?.characters[MechanicalTarget.player];
    if (player == null || isDead(player.state)) return mechanics;
    final level = await _look(context).playerLevel() ?? 1;
    return _paid(
      mechanics,
      context,
      [
        if (context.engineRules.usesExperience)
          {'change': experienceGainedChange, 'amount': questExperience(level)},
        {
          'change': goldChangedChange,
          'amount': questGold(level),
          'coin': 'gold',
        },
      ],
      reason: 'a quest beat finished',
      deathSaves: deathSaves,
    );
  }

  /// [mechanics] with [changes] to the player character that the engine
  /// itself pays.
  Future<MechanicalResult?> _paid(
    MechanicalResult? mechanics,
    TurnContext context,
    List<Map<String, Object>> changes, {
    required String reason,
    required List<DeathSaveRoll> deathSaves,
  }) async {
    if (changes.isEmpty) return mechanics;
    final characters =
        mechanics?.characters ??
        (await _targets(context, deathSaves))?.characters;
    if (characters == null ||
        !characters.containsKey(MechanicalTarget.player)) {
      return mechanics;
    }
    final paid = applyMechanicalProposals(
      Turn.validate({
        'campaign_id': 'engine',
        'player_input': '-',
        'narration': '-',
        'proposed_updates': [
          for (final change in changes)
            {
              'type': mechanicalChangeProposal,
              'payload': {'character': MechanicalTarget.player, ...change},
              'source': engineMechanicalSource,
              'reason': reason,
            },
        ],
      }, env),
      characters,
      env: env,
      experience: context.engineRules.usesExperience,
      rules: context.engineRules,
    );
    return MechanicalResult(
      characters: paid.characters,
      changed: {...?mechanics?.changed, ...paid.changed},
      appliedIds: mechanics?.appliedIds ?? const [],
      outcomes: [...?mechanics?.outcomes, ...paid.outcomes],
      rejected: mechanics?.rejected ?? const [],
      missingConditions: mechanics?.missingConditions ?? const [],
      unknownConditions: mechanics?.unknownConditions ?? const [],
      flags: mechanics?.flags ?? const [],
    );
  }

  /// The turn's characters as [deathSaves] left them (see
  /// [CharacterLookup.people]), with what the player used already done
  /// (#1317).
  Future<({Map<String, MechanicalCharacter> characters, Set<String> saved})?>
  _targets(TurnContext context, List<DeathSaveRoll> deathSaves) async {
    final loaded = await _look(context).people(deathSaves);
    final done = used;
    if (loaded == null || done == null) return loaded;
    for (final key in done.changed) {
      loaded.characters[key] = done.characters[key]!;
      loaded.saved.add(key);
    }
    return loaded;
  }

  /// What the player picked for this turn, and what using it did (#1317).
  ItemUse? picked;
  MechanicalResult? used;

  /// Uses [use] for the turn [turnId] before it is narrated, so that the
  /// prompt, a fight and the save all see it done. Returns what it did, or
  /// null where nothing is kept score of.
  Future<MechanicalResult?> useItem(
    TurnContext context,
    ItemUse use,
    String turnId, {
    List<DeathSaveRoll> deathSaves = const [],
    WorldClock clock = const WorldClock(),
  }) async {
    if (context.narrative || context.campaign.isGameMaster) return null;
    used = null;
    final loaded = await orNull(() => _targets(context, deathSaves));
    if (loaded?.characters[MechanicalTarget.player] == null) return null;
    // A class power is used in the fight's round (#1132).
    if (classPowers.contains(use.source.toLowerCase())) {
      picked = use;
      return null;
    }
    final fighters = await _look(context).fightersOf(loaded!.characters);
    final result = applyItemUse(
      use,
      loaded.characters,
      campaignId: context.campaign.id,
      turnId: turnId,
      by: fighters[MechanicalTarget.player] ?? const FighterSheet(),
      rules: await _look(context).srdRules(),
      env: env,
      aid: Aid(
        turnId: turnId,
        sheets: fighters,
        clock: _minutes(clock),
        rules: context.engineRules,
      ),
    );
    picked = use;
    used = result;
    return result;
  }

  /// The shop as the player of [context] finds it (#1344), or null when
  /// there is none: in a story without their mechanics, in a fight, and for
  /// the dead. With [buy], an item's key, or [sell], a carried item's name,
  /// that is done first and saved.
  Future<ShopView?> shop(
    TurnContext context, {
    bool fighting = false,
    String? buy,
    String? sell,
  }) async {
    final user = context.user;
    if (fighting ||
        context.narrative ||
        context.campaign.isGameMaster ||
        user == null) {
      return null;
    }
    final rules = await orNull(() => _look(context).srdRules());
    if (rules == null) return null;
    final player = await _look(context).characterOf(user);
    if (isDead(player.state)) return null;
    var state = player.state;
    if (buy != null) {
      final item = rules.item(buy);
      if (item != null && item.costGp > 0) state = buyItem(state, item);
    }
    if (sell != null) state = sellItem(state, rules.items, sell);
    if (!identical(state, player.state)) {
      await _store.engineState.saveMechanicalState(
        context.campaign.id,
        user.id,
        state,
      );
    }
    return shopView(state, rules.items);
  }

  /// What the player of [context] can use before a turn, and who else it can
  /// be for, or null when there is nothing to pick from (#1317).
  Future<UseMenu?> useMenu(
    TurnContext context, {
    WorldClock clock = const WorldClock(),
  }) async {
    final user = context.user;
    if (context.narrative || context.campaign.isGameMaster || user == null) {
      return null;
    }
    return orNull(() async {
      final player = await _look(context).characterOf(user);
      final sheet = await _look(context).sheetOf(user.id, player.state);
      final options = useOptions(
        player,
        FighterSheet(
          sheet: sheet,
          stats: CheckStats.of(player.state, sheet: sheet),
        ),
      );
      final dead = isDead(player.state);
      if (options.isEmpty && !dead) return null;
      return UseMenu(
        options: dead ? const [] : options,
        dead: dead,
        revivals: dead
            ? await _revivals(context, player, _minutes(clock))
            : const [],
        successors: dead && !context.relationship
            ? await _successors(context)
            : const [],
        canBringNew: dead && !context.relationship,
        self: player.name,
        others: [
          ?context.npc?.name,
          for (final other in context.cast) other.character.name,
        ],
      );
    });
  }

  /// The living characters of [context] the player could carry on as.
  Future<List<({String id, String name})>> _successors(
    TurnContext context,
  ) async {
    final found = <({String id, String name})>[];
    for (final other in [
      ?context.npc,
      for (final one in context.cast) one.character,
    ]) {
      final state = (await _look(context).characterOf(other)).state;
      if (!isDead(state)) found.add((id: other.id, name: other.name));
    }
    return found;
  }

  /// The revival spells someone with the player could cast on them now.
  Future<List<ItemUse>> _revivals(
    TurnContext context,
    MechanicalCharacter player,
    int clock,
  ) async {
    final found = <ItemUse>[];
    for (final other in [
      ?context.npc,
      for (final one in context.cast) one.character,
    ]) {
      final caster = await _look(context).characterOf(other);
      final sheet = await _look(context).sheetOf(other.id, caster.state);
      for (final spell in revivalSpells.keys) {
        try {
          revive(
            spell,
            caster,
            FighterSheet(sheet: sheet),
            player,
            clock: clock,
            env: env,
          );
          found.add(
            ItemUse(
              spell == 'revivify' ? 'Revivify' : 'Raise Dead',
              ItemUse.self,
              caster.name,
            ),
          );
        } on ProposalRejection {
          // Not theirs to cast.
        }
      }
    }
    return found;
  }

  /// The death save of [campaign]'s player character for the turn [turnId]
  /// (#568), rolled before the turn is narrated: null unless the campaign
  /// is played with D&D 5e's rules and the character is dying. Seeded by
  /// [turnId] (`deathSaveSeed`), so a turn tried again rolls the same die.
  /// A character that cannot be read rolls none.
  ///
  /// [deathSaves] is the list form (#847): the same single roll for a player
  /// campaign, one per dying NPC for a game master story played with the
  /// rules, in cast order (the primary NPC first), each seeded by its own
  /// character ID; none for a narrative game master story.
  Future<List<DeathSaveRoll>> deathSaves({
    required TurnContext context,
    required String turnId,
  }) async {
    if (context.narrative) return const [];
    if (!context.campaign.isGameMaster) {
      return [?await deathSave(context: context, turnId: turnId)];
    }
    final rolls = <DeathSaveRoll>[];
    final dying = [?context.npc, for (final c in context.cast) c.character];
    for (final character in dying) {
      final roll = await orNull(() async {
        final loaded = await _look(context).characterOf(character);
        return rollDeathSave(
          loaded.name,
          loaded.state,
          seed: deathSaveSeed(turnId, characterId: character.id),
          characterId: character.id,
          env: env,
        );
      });
      if (roll != null) rolls.add(roll);
    }
    return rolls;
  }

  /// [character] as [saves] left it: a game master story's NPC that rolled a
  /// death save this turn (#847) is listed in the state the roll gave it.
  /// A player story's saves name no NPC, so it is [character] as it is.
  MechanicalCharacter _savedState(
    MechanicalCharacter character,
    List<DeathSaveRoll> saves,
    String id,
  ) => switch (saves.where((roll) => roll.characterId == id).firstOrNull) {
    final roll? => character.withState(roll.state),
    null => character,
  };

  /// The player character's name when a player story's character is dead,
  /// so their turn rolls nothing and the narrator is told (#1208).
  Future<String?> deadPlayer(TurnContext context) async {
    final user = context.user;
    if (context.narrative || context.campaign.isGameMaster || user == null) {
      return null;
    }
    return orNull(() async {
      final player =
          used?.characters[MechanicalTarget.player] ??
          await _look(context).characterOf(user);
      return isDead(player.state) ? player.name : null;
    });
  }

  /// The player character's death save (see [deathSaves]).
  Future<DeathSaveRoll?> deathSave({
    required TurnContext context,
    required String turnId,
  }) async {
    final user = context.user;
    if (context.narrative || user == null) return null;
    return orNull(() async {
      final player = await _look(context).characterOf(user);
      return rollDeathSave(
        player.name,
        player.state,
        seed: deathSaveSeed(turnId),
        env: env,
      );
    });
  }

  /// The other NPCs that a turn of the campaign stored as [row] can use,
  /// in the order it lists them, at most `maxCampaignNpcs`: each a stored
  /// NPC whose name is not that of one of [named] or an earlier one,
  /// without regard to case, so a proposal that names one names only one.
  /// [card] reads a character's card.
  ///
  /// They are extra, like the journal: a row that cannot be read is left
  /// out.
  Future<List<CastCharacter>> _cast(
    Map<String, dynamic> row,
    Iterable<Character?> named,
    Future<Map<String, dynamic>?> Function(String id) card,
  ) async {
    final cast = <CastCharacter>[];
    final names = {
      for (final character in named)
        if (character != null) character.name.trim().toLowerCase(),
      MechanicalTarget.player,
      MechanicalTarget.npc,
    };
    for (final id in additionalNpcIds(row)) {
      if (cast.length >= maxCampaignNpcs) break;
      if (named.any((character) => character?.id == id)) continue;
      final other = await orNull(() async {
        final stored = await card(id);
        if (stored == null || stored['role'] != CharacterRole.npc) return null;
        final character = _characterOf(id, stored);
        if (character == null ||
            !names.add(character.name.trim().toLowerCase())) {
          return null;
        }
        return (
          member: CastMember(
            characterId: id,
            name: character.name,
            description: character.description,
            aliases: jsonStrings(stored['aliases']),
            personality: jsonStrings(stored['personality']),
            goals: jsonStrings(stored['goals']),
          ),
          character: character,
        );
      });
      if (other != null) cast.add(other);
    }
    return cast;
  }

  /// What [context]'s campaign holds as known to the player, latest first.
  Future<List<String>> _knownFacts(TurnContext context) async {
    final facts = [
      for (final fact in await _store.engineState.campaignFacts(
        context.campaign.id,
        env: env,
      ))
        if (fact.playerVisible) fact,
    ]..sort((a, b) => compareTimestamps(b.changedAt, a.changedAt));
    final names = _names([
      context.user,
      context.npc,
      for (final other in context.cast) other.character,
    ]);
    return [for (final fact in facts) ?factPromptLine(fact, names)];
  }

  /// The hit points and conditions of [campaignId]'s characters worth
  /// showing the player: a line for each character below their maximum hit
  /// points or with a condition. Empty when there is nothing to show or the
  /// stored state cannot be read. A game master story (#784) shows its NPCs'
  /// lines, as it has no player character.
  ///
  /// A relationship campaign's first line says how the primary NPC feels
  /// about the player character and how the last turn moved it (see
  /// `relationshipStatusLine`).
  Future<List<String>> status(String campaignId) async {
    // Read once, for both kinds of line (#575).
    final context = await orNull(() => _contextOf(campaignId));
    if (context == null) return const [];
    final relationship = [
      ?await _relationshipStatus(context),
      ...await _pairStatus(context),
      ...await _followedStatus(context),
    ];
    if (context.narrative) return relationship;
    final mechanics = await _mechanicsStatus(context);
    return [...relationship, ...mechanics, ...await _fightStatus(campaignId)];
  }

  /// The relationship line of a relationship campaign, or null for an
  /// adventure or a campaign that cannot be read.
  Future<String?> _relationshipStatus(TurnContext context) async {
    final user = context.user;
    final npc = context.npc;
    if (!context.relationship || user == null || npc == null) return null;
    return orNull(() async {
      final turns = await _store.listTurns(context.id);
      int sequence(Map<String, dynamic> row) =>
          row['sequence'] is num ? (row['sequence'] as num).toInt() : 0;
      turns.sort((a, b) => sequence(a).compareTo(sequence(b)));
      final lastIds = turns.isEmpty
          ? const <String>[]
          : [
              for (final id
                  in turns.last['applied_update_ids'] is List
                      ? turns.last['applied_update_ids'] as List
                      : const [])
                if (id is String) id,
            ];
      return relationshipStatusLine(
        npc.name,
        lastRelationshipMove(
          context.campaign.primaryNpcState,
          user.name,
          lastIds,
        ),
        kind: context.relationshipKind,
      );
    });
  }

  /// A line for each followed character (#1158): how they feel about the
  /// player character, and how the last turn moved it. The campaign's kind is
  /// about the primary NPC, so theirs has the words of an open one.
  Future<List<String>> _followedStatus(TurnContext context) async {
    final followed = _followed(context);
    if (followed.isEmpty) return const [];
    return await orNull(() async {
          final turns = await _store.listTurns(context.id);
          int sequence(Map<String, dynamic> row) =>
              row['sequence'] is num ? (row['sequence'] as num).toInt() : 0;
          turns.sort((a, b) => sequence(a).compareTo(sequence(b)));
          final lastIds = turns.isEmpty
              ? const <String>[]
              : [
                  for (final id
                      in turns.last['applied_update_ids'] is List
                          ? turns.last['applied_update_ids'] as List
                          : const [])
                    if (id is String) id,
                ];
          final facts = await _store.engineState.campaignFacts(
            context.id,
            env: env,
          );
          return [
            for (final other in followed)
              relationshipStatusLine(
                other.name,
                lastRelationshipMove(
                  await _feelingState(context, other, context.user!, facts),
                  context.user!.name,
                  lastIds,
                ),
              ),
          ];
        }) ??
        const [];
  }

  /// What each of [npcs] gives a check to sway them, by name; those who are
  /// indifferent are left out (#1131). The primary NPC's score is the one the
  /// story keeps in their state; anyone else's, or theirs without one, is the
  /// relationship fact the player may know, so that a roll shows no feeling
  /// kept from them.
  Future<Map<String, AdvantageSource>> _attitudes(
    TurnContext context,
    List<Character> npcs,
  ) async {
    final user = context.user;
    if (user == null) return const {};
    final facts = await orNull(
      () => _store.engineState.campaignFacts(context.id, env: env),
    );
    final known = [
      for (final fact in facts ?? const <CampaignFact>[])
        if (fact.playerVisible) fact,
    ];
    final attitudes = <String, AdvantageSource>{};
    for (final npc in npcs) {
      // The charmer has advantage (SRD 5.2.1, Charmed).
      if (isCharmedBy(await _look(context).stateOf(npc.id), user.name)) {
        attitudes[npc.name] = AdvantageSource(
          AdvantageState.advantage,
          '${npc.name} is charmed by you',
        );
        continue;
      }
      final kept = npc.id == context.npc?.id
          ? playerScore(
              context.campaign.primaryNpcState?.relationships ?? const {},
              user.name,
            )
          : null;
      final source = attitudeSource(
        npc.name,
        kept ?? _factScore(known, npc.id, user.id),
      );
      if (source != null) attitudes[npc.name] = source;
    }
    return attitudes;
  }

  /// The value of the relationship fact from [from] to [to], or null.
  static double? _factScore(
    Iterable<CampaignFact> facts,
    String from,
    String to,
  ) {
    double? score;
    for (final fact in facts) {
      if (fact.record case final Relationship relationship
          when relationship.subjectId == from && relationship.objectId == to) {
        score = relationship.value;
      }
    }
    return score;
  }

  /// The lines of a game master relationship story (#783): how [npc] feels
  /// about [partner], then how [partner] feels about [npc], each with how
  /// the last turn moved it. The first is the primary NPC's state, the
  /// second the state kept of the partner (#1159).
  Future<List<String>> _pairStatus(TurnContext context) async {
    final npc = context.npc;
    final partner = context.partner;
    if (!context.relationship ||
        context.user != null ||
        npc == null ||
        partner == null) {
      return const [];
    }
    return await orNull(() async {
          final turns = await _store.listTurns(context.id);
          int sequence(Map<String, dynamic> row) =>
              row['sequence'] is num ? (row['sequence'] as num).toInt() : 0;
          turns.sort((a, b) => sequence(a).compareTo(sequence(b)));
          final lastIds = turns.isEmpty
              ? const <String>[]
              : [
                  for (final id
                      in turns.last['applied_update_ids'] is List
                          ? turns.last['applied_update_ids'] as List
                          : const [])
                    if (id is String) id,
                ];
          final facts = await _store.engineState.campaignFacts(
            context.id,
            env: env,
          );
          final back = _factScore(facts, partner.id, npc.id);
          final forward = relationshipStatusLine(
            npc.name,
            lastRelationshipMove(
              context.campaign.primaryNpcState,
              partner.name,
              lastIds,
            ),
            about: partner.name,
            kind: context.relationshipKind,
          );
          final kept = await _partnerState(context, facts);
          final reverse = relationshipStatusLine(
            partner.name,
            kept == null
                ? RelationshipMove(back, back)
                : lastRelationshipMove(kept, npc.name, lastIds),
            about: npc.name,
            kind: context.relationshipKind,
          );
          return [forward, reverse];
        }) ??
        const [];
  }

  /// A line for each foe still up in the fight (#1081), with exact hit
  /// points.
  Future<List<String>> _fightStatus(String campaignId) async =>
      await orNull(() async {
        final fight = savedFight(await _store.listTurns(campaignId));
        return [
          for (final foe in fight?.standing ?? const <Foe>[])
            '${foe.name}: ${foe.status}',
        ];
      }) ??
      const [];

  Future<List<String>> _mechanicsStatus(TurnContext context) async {
    if (!context.charactersReadable) return const [];
    return await orNull(() async {
          final lines = <String>[];
          for (final character in [
            context.user,
            context.npc,
            for (final other in context.cast) other.character,
          ]) {
            if (character == null) continue;
            final state = await _look(context).stateOf(character.id);
            final current = state.hitPointsCurrent;
            final maximum = state.hitPointsMaximum;
            final hurt =
                current != null && (maximum == null || current < maximum);
            if (!hurt && state.conditions.isEmpty) continue;
            lines.add(statusLine(character.name, state));
          }
          return lines;
        }) ??
        const [];
  }

  /// [name]'s hit points and conditions in one line, such as
  /// `Ari: 6/10 hit points · poisoned`.
  static String statusLine(String name, MechanicalState state) {
    final current = state.hitPointsCurrent;
    final maximum = state.hitPointsMaximum;
    final parts = [
      if (current != null)
        maximum == null
            ? '$current hit points'
            : '$current/$maximum hit points',
      ...state.conditions,
    ];
    return '$name: ${parts.join(' · ')}';
  }

  /// Whether [beat] is a strain between the player and the primary NPC that
  /// no turn of [existing] has opened (see `holdsStrain`, #1453).
  static bool _holdsStrain(
    TurnContext context,
    List<Map<String, dynamic>> existing,
    Beat? beat,
  ) {
    final campaign = context.campaign;
    final user = context.user;
    return beat != null &&
        beat.status == BeatStatus.active &&
        context.relationship &&
        !campaign.isGameMaster &&
        context.npc != null &&
        user != null &&
        holdsStrain(
          direction: beat.relationshipDirection,
          score: playerScore(
            campaign.primaryNpcState?.relationships,
            user.name,
          ),
          opened: strainOpened(existing, beat.id),
        );
  }

  /// The request that judges a turn once its story is written (#1185), or
  /// null when there is nothing to judge: no beat was offered and the
  /// campaign is no relationship. With [held], the beat was kept from the
  /// story, and the judge is asked who opened a strain (#1453).
  Future<({List<ChatMessage> messages, Map<String, Object?> schema})?>
  judgeRequest({
    required TurnContext context,
    required String? beatId,
    required String playerInput,
    required String narration,
    bool held = false,
  }) async {
    final campaign = context.campaign;
    final npc =
        context.relationship && !campaign.isGameMaster && context.user != null
        ? context.npc
        : null;
    final outline = beatId == null
        ? null
        : await orNull(() => _store.engineState.approvedOutline(campaign.id));
    final beats = outline?.beats ?? const <Beat>[];
    final at = beats.indexWhere((beat) => beat.id == beatId);
    final beat = at < 0 ? null : beats[at];
    if (beat == null && npc == null) return null;
    // What the NPC was doing, for the judge to bring up to date (#1150).
    final doing = campaign.isGameMaster || context.npc == null
        ? null
        : campaign.primaryNpcState?.currentActivity;
    final next = at < 0
        ? null
        : beats
              .skip(at + 1)
              .where((one) => one.status == BeatStatus.planned)
              .firstOrNull;
    final activity = doing == null
        ? null
        : (name: context.npc!.name, doing: doing);
    // Asked whether it ended only when it can (#1422).
    final ends =
        endedRelationshipStatus(
          context.relationshipKind,
          context.relationshipStatus,
        ) !=
        null;
    final status = ends ? context.relationshipStatus : null;
    return (
      messages: judgeMessages(
        playerInput: playerInput,
        narration: narration,
        playerName: context.user?.name ?? 'The player',
        beat: beat?.objective,
        next: next?.objective,
        npcName: npc?.name,
        direction: beat?.relationshipDirection,
        status: status,
        held: held,
        activity: activity,
      ),
      schema: judgeReplySchema(
        beat: beat?.objective,
        npcName: npc?.name,
        direction: beat?.relationshipDirection,
        status: status,
        held: held,
        activity: activity,
      ),
    );
  }

  /// Whether this turn is asked to bring [beat], of a relationship between the
  /// player and an NPC, to its point (#1454). Turns are counted as in
  /// [_passesOver].
  static bool _closesBeat(
    TurnContext context,
    Beat? beat,
    List<Map<String, dynamic>> existing,
  ) =>
      beat != null &&
      _limitsBeats(context) &&
      closesBeat(
        direction: beat.relationshipDirection,
        turns: _turnsWithThis(beat, existing),
      );

  /// Whether a beat of the campaign may be passed over: only in a relationship
  /// between the player and an NPC (#1306).
  static bool _limitsBeats(TurnContext context) =>
      context.relationship &&
      !context.campaign.isGameMaster &&
      context.npc != null &&
      context.user != null;

  /// The turns played on [beat], the one being played included.
  static int _turnsWithThis(Beat beat, List<Map<String, dynamic>> existing) =>
      1 + turnsOnBeat(beat, existing.map((turn) => turn['created_at']));

  /// Whether the beat [beatId] of a relationship between the player and an
  /// NPC has had its turns and [proposals] do not move it on (#1306). A strain
  /// goes on while the turn [movedColder], or opened it (#1453). The
  /// turns are counted from [existing], so an undone turn does not count.
  Future<bool> _passesOver(
    TurnContext context,
    List<Map<String, dynamic>> existing,
    List<Map<String, dynamic>> proposals,
    String? beatId, {
    required bool movedColder,
  }) async {
    final campaign = context.campaign;
    if (beatId == null ||
        !_limitsBeats(context) ||
        proposals.any((one) => one['type'] == beatTransitionProposal)) {
      return false;
    }
    final outline = await orNull(
      () => _store.engineState.approvedOutline(campaign.id),
    );
    final beat = outline?.beats.where((beat) => beat.id == beatId).firstOrNull;
    if (beat == null) return false;
    return passesOver(
      direction: beat.relationshipDirection,
      turns: _turnsWithThis(beat, existing),
      movedColder: movedColder,
    );
  }

  /// Whether [proposals] move the player and the primary NPC apart.
  static bool _movedApart(
    TurnContext context,
    List<Map<String, dynamic>> proposals,
    JudgeReply? judge,
  ) => movedApart(
    proposals,
    playerName: context.user?.name ?? '',
    relationships: context.campaign.primaryNpcState?.relationships ?? const {},
    judge: judge,
  );

  static List<Map<String, dynamic>> _withoutBeatMoves(
    List<Map<String, dynamic>> proposals,
  ) => [
    for (final one in proposals)
      if (one['type'] != beatTransitionProposal) one,
  ];

  /// What [turn]'s beat proposals do to the approved outline, or null when
  /// it has none or there is no outline to move.
  Future<OutlineAdvance?> _advance(Turn turn, String? beatId) async {
    if (!turn.proposedUpdates.any(
      (proposal) => proposal.type == beatTransitionProposal,
    )) {
      return null;
    }
    final outline = await orNull(
      () => _store.engineState.approvedOutline(turn.campaignId),
    );
    if (outline == null) return null;
    return advanceOutline(outline, turn, offeredBeatId: beatId, env: env);
  }

  /// Where [campaignId] is in its approved outline, as the player is shown
  /// it, or null when it has no approved outline, every beat is finished,
  /// or the stored outline cannot be read. It carries a pacing suggestion
  /// when the scene has stalled (see `stalledSuggestion`).
  Future<CurrentScene?> currentScene(String campaignId) async {
    final position = await orNull(
      () async =>
          outlinePosition(await _store.engineState.approvedOutline(campaignId)),
    );
    if (position == null) return null;
    final objective = position.beat.objective.trim();
    return CurrentScene(
      title: position.scene.title,
      objective: objective.isEmpty
          ? position.scene.objective.trim()
          : objective,
      pacing: await _pacing(campaignId, position),
    );
  }

  /// The name of the place [campaignId]'s latest turn ended at, or null
  /// when there is none, the player may not know it, or it cannot be read.
  /// Like the scene, it is extra.
  Future<String?> currentPlace(String campaignId) => orNull(() async {
    final id = latestPlaceId(await _store.listTurns(campaignId));
    if (id == null) return null;
    for (final place in await _store.engineState.locations(campaignId)) {
      if (place.id == id) return place.playerVisible ? place.name : null;
    }
    return null;
  });

  /// The suggestion for a stalled scene, or null. Like the scene itself
  /// it is extra: when it cannot be worked out there is none.
  Future<PacingPrompt?> _pacing(
    String campaignId,
    OutlinePosition position,
  ) => orNull(() async {
    final turnTimes = [
      for (final turn in await _store.listTurns(campaignId)) turn['created_at'],
    ];
    final suggestion = await isRelationship(campaignId)
        ? stalledRelationshipSuggestion(position, turnTimes, env: env)
        : stalledSuggestion(position, turnTimes, env: env);
    if (suggestion == null) return null;
    return PacingPrompt(beatId: position.beat.id, message: suggestion.message);
  });

  /// What the player is told when [applied] proposals changed the NPC's
  /// state, as the backend words it, or null when none did.
  static String? outcomeSummary(int applied) =>
      applied > 0 ? 'Applied state updates: $applied' : null;

  /// The character [id] stored as [row] as the engine reads it, or null
  /// when it is not stored. Throws an [EngineValueError] or a [TypeError]
  /// when [row] cannot be read.
  Character? _characterOf(String id, Map<String, dynamic>? row) {
    if (row == null) return null;
    return Character.validate({
      'id': id,
      'name': engineTitle(row['name'], 'Unnamed'),
      'role': row['role'],
      'description': _text(row['description']),
    }, env);
  }

  /// What a turn's prompt reads for names in play (#472): its [action] and
  /// the last [factWindowTurns] of the turns [before] it, input and
  /// narration.
  static String _windowText(String action, List<Turn> before) => [
    action,
    for (final turn in before.skip(
      max(0, before.length - factWindowTurns),
    )) ...[turn.playerInput, turn.narration],
  ].join('\n');

  /// The windows of the last [stickyFactTurns] turns of [history], each as
  /// that turn's prompt read it (#473). Facts naming what these name stay
  /// in the prompt for a few turns after the name was last said.
  static String _stickyText(List<Turn> history) => [
    for (
      var k = max(0, history.length - stickyFactTurns);
      k < history.length;
      k++
    )
      _windowText(history[k].playerInput, history.sublist(0, k)),
  ].join('\n');

  /// The names that can be in play for a turn's facts (#472): the other
  /// NPCs and the places the player knows. The player character and the
  /// primary NPC are not counted: they are named nearly every turn. Hidden
  /// places are not counted either.
  /// What [meaning] says of the search's candidates. The turn goes on
  /// with the word matches alone when it cannot say.
  Future<Map<String, double>> _similarity(
    String campaignId,
    String action,
    List<String> Function() candidates,
  ) async {
    final score = meaning;
    if (score == null) return const {};
    try {
      return await score(campaignId, action, candidates());
    } on Object {
      return const {};
    }
  }

  static List<PlayName> _playNames(
    List<({CastMember member, Character character})> cast,
    LocationMap? places,
  ) => [
    for (final other in cast)
      PlayName(
        other.member.name,
        aliases: other.member.aliases,
        characterId: other.member.characterId,
      ),
    if (places != null)
      for (final place in places.locations)
        if (place.playerVisible) PlayName(place.name, aliases: place.aliases),
  ];

  /// The turns a prompt's history reads from the stored [existing] turns,
  /// oldest first, for the story summary (#475).
  List<Turn> storyTurns(
    Campaign campaign,
    List<Map<String, dynamic>> existing,
  ) => _history(campaign, existing);

  /// The stored turns the engine can read, oldest first. The campaign's
  /// opening turn, which has no player input, is read as [openingAction];
  /// other turns with no input are left out.
  List<Turn> _history(Campaign campaign, List<Map<String, dynamic>> existing) {
    int sequence(Map<String, dynamic> row) =>
        row['sequence'] is num ? (row['sequence'] as num).toInt() : 0;
    final sorted = [...existing]
      ..sort((a, b) => sequence(a).compareTo(sequence(b)));
    return [
      for (final row in sorted)
        if (row['id'] is String)
          if (_text(row['player_input']).isNotEmpty)
            Turn.validate({
              'id': row['id'],
              'campaign_id': campaign.id,
              'player_input': row['player_input'],
              'narration': _text(row['narration']),
            }, env)
          else if (row[openingKey] is String)
            Turn.validate({
              'id': row['id'],
              'campaign_id': campaign.id,
              'player_input': openingAction,
              'narration': _text(row['narration']),
            }, env),
    ];
  }

  /// The [TurnStreamException] for stored data the engine cannot read.
  static TurnStreamException _invalid(TurnTrace trace) => TurnStreamException(
    _campaignInvalidMessage,
    requestId: trace.requestId,
    code: campaignInvalid,
  );

  /// Runs [read]; stored data the engine refuses becomes a
  /// [TurnStreamException] with the code [campaignInvalid].
  Future<T> _readable<T>(TurnTrace trace, Future<T> Function() read) async {
    try {
      return await read();
    } on EngineValueError {
      throw _invalid(trace);
    } on TypeError {
      throw _invalid(trace);
    }
  }
}

/// [value] as stored text, or ''.
String _text(Object? value) => value is String ? value : '';

/// What an opening turn is made from (see [DeviceTurnEngine.openingContext]).
class OpeningContext {
  const OpeningContext({
    required this.userName,
    required this.npcName,
    this.gameMaster = false,
    this.premise = '',
    this.hook,
    this.cardGreeting,
    this.greetingFromUser = false,
  });

  /// The player character's name; '' in a game master story (#780).
  final String userName;

  /// Whether the campaign is a game master story, which has no player
  /// character (#780).
  final bool gameMaster;

  /// The primary NPC's name, or null for a campaign with none (#432).
  final String? npcName;

  /// The campaign's premise, or ''.
  final String premise;

  /// The "Opening hook:" line of the campaign's story and tone, or null.
  final String? hook;

  /// The card greeting the campaign opens from, macros filled, or null when
  /// neither card has one.
  final String? cardGreeting;

  /// Whether [cardGreeting] is from the player character's card rather than
  /// the primary NPC's (#477).
  final bool greetingFromUser;
}

/// Whether [state] is down but alive, so holding back was not a choice
/// (#1237).
bool _helpless(MechanicalState? state) =>
    state != null && isDown(state) && !isDead(state);

/// The fight in one turn (#1081), as the story is told it.
class FightTurn {
  const FightTurn({
    required this.before,
    required this.fight,
    required this.round,
    this.gear = const [],
    this.inspired = const [],
    this.inspirationGiven = 0,
    this.inspiredBy = const {},
    this.bonusesRolled = 0,
    this.hazardLines = const [],
    this.struck,
    this.cast = const [],
    this.held = const [],
    this.spellWords = const [],
    this.spellsEnded = const [],
    this.spellsRolled = const {},
    this.spellUnknown = false,
  });

  /// The fight the turn before left, or null.
  final Fight? before;

  /// The fight after this turn's attacks, with those who joined, or null.
  final Fight? fight;

  /// The attacks, with the campaign's characters after them.
  final FightRound round;

  /// What the action put on or took off, as the player and the narration are
  /// told.
  final List<String> gear;

  /// Each Bardic Inspiration die given or refused this turn (#1086), as the
  /// player and the narration are told, and how many were given.
  final List<String> inspired;
  final int inspirationGiven;

  /// The names, in lower case, of the bards the plan had give one.
  final Set<String> inspiredBy;

  /// How many held dice were rolled, for the check and the attacks.
  final int bonusesRolled;

  /// What a hazard that went off did (#1128), as the player is shown it.
  final List<String> hazardLines;

  /// The hazard an encounter brought (#1128), rolled, or null.
  final HazardRoll? struck;

  /// The spells that need concentration cast or let go of this turn (#1134),
  /// and what its harm did to those held, as the player and the narration are
  /// told.
  final List<String> cast;
  final List<String> held;

  /// What happened to them in fixed words, and the names of those that ended.
  final List<String> spellWords;
  final List<String> spellsEnded;

  /// The conditions of the spells whose saves were rolled, and whether one was
  /// cast whose targets the engine cannot tell.
  final Set<String> spellsRolled;
  final bool spellUnknown;
}

/// A narrative check rolled for a turn: what was rolled and the result.
class TurnCheck {
  const TurnCheck(
    this.request,
    this.result, {
    this.advantage = CheckAdvantage.none,
    this.actor,
    this.bonusUsedBy,
    this.stateAfterBonus,
    this.hazard,
    this.obstacle,
    this.group = const [],
    this.freedBy,
    this.stateAfterEscape,
  });

  final NarrativeCheckRequest request;
  final RuleCheckResult result;

  /// What gave the check advantage, disadvantage or a penalty (#571).
  final CheckAdvantage advantage;

  /// The name of the character the check was rolled for, in a game master
  /// story (#848), or a player story's companion (#1086); null for a player's
  /// check.
  final String? actor;

  /// The ID of the character whose held die the check used (#1086), and their
  /// state without it; null when it used none.
  final String? bonusUsedBy;
  final MechanicalState? stateAfterBonus;

  /// The hazard the check was rolled for (#1128), or null for any other.
  final HazardRoll? hazard;

  /// What it was rolled against, or null when the model did not say, and for
  /// a hazard, lock or secret.
  final Obstacle? obstacle;

  /// Each roll of a group check and what came of them (#1127); empty for one
  /// character's.
  final List<String> group;

  /// Who broke out of a grapple with it, and their state without it.
  final String? freedBy;
  final MechanicalState? stateAfterEscape;

  /// The result as the player is shown it.
  String get summary => group.isNotEmpty
      ? group.join('\n')
      : describeCheck(result, advantage: advantage, actor: actor);
}

/// A turn's prompt, and the active beat it asked the model about.
/// What the narrator is told on the first turn after the player of [dead]
/// carried on as [name] (#1330), who [joined] the story only now or was with
/// them.
String newPlayerInstruction(String dead, String name, {bool joined = false}) {
  final arrival = joined
      ? 'who was not with them until now. Bring $name into the scene in a way '
            'that fits the story.'
      : 'who was with them.';
  return '[new player character]\n'
      '$dead has died and stays dead. $dead is dead even if the story so far '
      'did not say so outright. From this turn the player plays $name, '
      '$arrival Write $name as the player\'s character, as you wrote $dead '
      'until now: do not decide what $name says or does beyond the player\'s '
      'action. Do not bring $dead back, and do not have $dead speak or act.';
}

class DeviceTurnPrompt extends TurnPrompt {
  const DeviceTurnPrompt(
    super.messages,
    super.model, {
    this.beatId,
    this.strainHeld = false,
    this.historyTokens = 0,
    this.hasExamples = false,
    this.stockNamesInUse = const {},
  });

  /// The beat the prompt named as active and asked the model to say is
  /// finished, or null when the campaign has no active beat.
  final String? beatId;

  /// Whether the prompt left [beatId] out: a strain nobody has opened (see
  /// `holdsStrain`, #1453).
  final bool strainHeld;

  /// The tokens the earlier turns took in the prompt, as `estimateTokens`
  /// counts them; 0 with no history (#531).
  final int historyTokens;

  /// Whether the prompt has the primary NPC's example lines (#1031).
  final bool hasExamples;

  /// The stock names the story may use, in lower case (#1442).
  final Set<String> stockNamesInUse;
}

/// What saving a turn changed.
class SavedTurn {
  const SavedTurn({
    this.stateUpdates = 0,
    this.relationship = false,
    this.finishedBeat,
    this.next,
    this.rejectedBeatProposals = const [],
    this.factSummaries = const [],
    this.placeSummaries = const [],
    this.mechanicalChanges = const [],
  });

  /// Each change to a character's hit points or conditions, as the player
  /// is shown it.
  final List<String> mechanicalChanges;

  /// How many proposals changed the NPC's state.
  final int stateUpdates;

  /// Whether the turn is a relationship campaign's. Its NPC state changes
  /// are not told below the story, not even as a count (#479): the heart
  /// line above it and the NPC state page show the relationship.
  final bool relationship;

  /// The beat the turn finished, in its new status, or null.
  final Beat? finishedBeat;

  /// Where play goes after [finishedBeat], or null at the outline's end.
  final OutlinePosition? next;

  /// Why each beat proposal that was left out was refused.
  final List<String> rejectedBeatProposals;

  /// The campaign facts the turn recorded that the player may know, in
  /// plain words (see `describeFact`).
  final List<String> factSummaries;

  /// The places the turn added or revealed that the player may know (see
  /// `LocationChanges.summaries`).
  final List<String> placeSummaries;

  /// What the player is told the turn changed.
  List<String> get summaries => [
    if (!relationship) ?DeviceTurnEngine.outcomeSummary(stateUpdates),
    ...mechanicalChanges,
    if (finishedBeat case final beat?) DeviceTurnEngine.beatSummary(beat, next),
    ...factSummaries,
    ...placeSummaries,
  ];
}

/// The highest sequence of [turns], or 0 with none.
int _latestSequence(Iterable<Map<String, dynamic>> turns) => turns.fold(
  0,
  (latest, turn) => switch (turn['sequence']) {
    final num at when at > latest => at.toInt(),
    _ => latest,
  },
);
