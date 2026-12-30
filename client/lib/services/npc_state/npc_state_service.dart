import '../../engine/engine.dart';
import '../campaigns/campaign_cards.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database.dart';
import '../settings/director_mode_store.dart';
import '../turns/device_turn_engine.dart';
import '../turns/local_turn_store.dart';

/// A campaign's NPC state could not be shown. [message] is safe to show
/// the player; [code] is the category for diagnostics.
class NpcStateException implements Exception {
  const NpcStateException(this.message, {required this.code});

  /// The campaign is not in the local database.
  static const campaignNotFound = 'campaign_not_found';

  /// The campaign or its NPC's state is stored in a form that cannot be
  /// read.
  static const campaignInvalid = 'campaign_invalid';

  final String message;
  final String code;

  @override
  String toString() => 'NpcStateException($code): $message';
}

/// A named score from -1.0 to 1.0, such as an emotion.
typedef NpcScore = ({String name, double value});

/// A listed campaign fact's pin (#487).
class FactPin {
  const FactPin({
    required this.factId,
    required this.pinned,
    required this.sent,
  });

  /// The record's ID ([CampaignFact.id]).
  final String factId;

  final bool pinned;

  /// Pinned and among the facts every prompt sends (see `sentPinnedFacts`).
  final bool sent;
}

/// A memory or world fact as the page lists it. [pin] is null for an entry
/// of the NPC's own state, which is not a campaign fact and cannot be
/// pinned.
typedef NpcEntry = ({String text, FactPin? pin});

/// A relationship as the page lists it, with its [pin] as [NpcEntry] has.
typedef NpcScoreEntry = ({String name, double value, FactPin? pin});

/// A guarded topic (#1401), and whether it is still [guarded].
typedef NpcGuardedTopic = ({GuardedTopic topic, bool guarded});

/// What the player may know of a campaign's primary NPC: the same parts of
/// the state a turn's prompt gives the model as public.
///
/// Unless director mode is on ([director]), it never holds the NPC's
/// private notes, an entry whose visibility is `director`, or a world fact
/// whose status is `private`. With director mode on those are held apart
/// from the public parts, in the `director…` fields and [privateNotes], so
/// a screen cannot show one as the other.
class NpcStateView {
  const NpcStateView({
    required this.name,
    this.currentActivity,
    this.pursuit,
    this.goals = const [],
    this.knowledge = const [],
    this.emotions = const [],
    this.relationships = const [],
    this.memories = const [],
    this.worldFacts = const [],
    this.director = false,
    this.privateNotes = const [],
    this.guardedTopics = const [],
    this.directorRelationships = const [],
    this.directorMemories = const [],
    this.directorWorldFacts = const [],
    this.pinnedCount = 0,
    this.sentPinnedCount = 0,
    this.relationshipBand,
    this.relationshipKind = RelationshipKind.open,
  });

  /// What the player may know of [state], the state of the NPC [name],
  /// and with [director] the director-only parts as well. A null [state]
  /// is that of an NPC nothing has happened to yet.
  ///
  /// An item whose record ID is in [pins] is a campaign fact and gets that
  /// pin (#487); the counts of pinned facts are of the items listed.
  ///
  /// [relationshipBand] is how the NPC feels about the player character in
  /// a relationship campaign (#648), and null in an adventure.
  /// [relationshipKind] is the kind of that relationship (#1146).
  factory NpcStateView.of(
    String name,
    NpcState? state, {
    bool director = false,
    Map<String, FactPin> pins = const {},
    String? relationshipBand,
    String relationshipKind = RelationshipKind.open,
    List<NpcGuardedTopic> guardedTopics = const [],
  }) {
    if (state == null) {
      return NpcStateView(
        name: name,
        director: director,
        guardedTopics: director ? guardedTopics : const [],
        relationshipBand: relationshipBand,
        relationshipKind: relationshipKind,
      );
    }
    FactPin? pinOf(EngineModel item) => pins[item.json['id']];
    NpcEntry entry(EngineModel item, String text) =>
        (text: text, pin: pinOf(item));
    List<NpcScore> scores(Map<String, double> values) => [
      for (final key in values.keys.toList()..sort())
        (name: key, value: values[key]!),
    ];
    bool publicFact(WorldFact fact) =>
        fact.visibility == Visibility.player &&
        fact.status != FactStatus.private;
    NpcScoreEntry record(Relationship record) => (
      name: record.label.trim().isEmpty ? unnamedRelationship : record.label,
      value: record.value,
      pin: pinOf(record),
    );
    final directorRelationships = [
      if (director)
        for (final item in state.relationshipRecords)
          if (item.visibility != Visibility.player) record(item),
    ];
    final directorMemories = [
      if (director)
        for (final memory in state.memories)
          if (memory.visibility != Visibility.player)
            entry(memory, memory.content),
    ];
    final directorWorldFacts = [
      if (director)
        for (final fact in state.worldFacts)
          if (!publicFact(fact)) entry(fact, fact.statement),
    ];
    final relationships = <NpcScoreEntry>[
      for (final (:name, :value) in scores(state.relationships))
        (name: name, value: value, pin: null),
      for (final item in state.relationshipRecords)
        if (item.visibility == Visibility.player) record(item),
    ];
    final memories = [
      for (final memory in state.memories)
        if (memory.visibility == Visibility.player)
          entry(memory, memory.content),
    ];
    final worldFacts = [
      for (final fact in state.worldFacts)
        if (publicFact(fact)) entry(fact, fact.statement),
    ];
    final listed = [
      for (final item in [...relationships, ...directorRelationships]) item.pin,
      for (final item in [
        ...memories,
        ...worldFacts,
        ...directorMemories,
        ...directorWorldFacts,
      ])
        item.pin,
    ];
    return NpcStateView(
      name: name,
      director: director,
      privateNotes: director ? state.privateNotes : const [],
      guardedTopics: director ? guardedTopics : const [],
      directorRelationships: directorRelationships,
      directorMemories: directorMemories,
      directorWorldFacts: directorWorldFacts,
      currentActivity: state.currentActivity,
      pursuit: state.pursuit,
      goals: state.goals,
      knowledge: state.knowledge,
      emotions: scores(state.emotions),
      relationships: relationships,
      memories: memories,
      worldFacts: worldFacts,
      pinnedCount: listed.where((pin) => pin?.pinned ?? false).length,
      sentPinnedCount: listed.where((pin) => pin?.sent ?? false).length,
      relationshipBand: relationshipBand,
      relationshipKind: relationshipKind,
    );
  }

  /// Shown for a relationship record that has no label.
  static const unnamedRelationship = 'Relationship';

  /// The NPC's name.
  final String name;

  /// What the NPC is doing now, and what they are pursuing (#836): null
  /// until the story sets one. Public, like the goals.
  final String? currentActivity;
  final String? pursuit;

  final List<String> goals;
  final List<String> knowledge;

  /// In name order.
  final List<NpcScore> emotions;

  /// The NPC's feelings about others, in name order, then the recorded
  /// relationships the player may see.
  final List<NpcScoreEntry> relationships;

  final List<NpcEntry> memories;
  final List<NpcEntry> worldFacts;

  /// Whether director mode is on for the campaign. The fields below are
  /// empty when it is off.
  final bool director;

  /// The NPC's private notes.
  final List<String> privateNotes;

  /// What the NPC's card has them guard (#1401). Not counted by [isEmpty]:
  /// the story did not record it.
  final List<NpcGuardedTopic> guardedTopics;

  /// The recorded relationships hidden from the player.
  final List<NpcScoreEntry> directorRelationships;

  /// The memories hidden from the player.
  final List<NpcEntry> directorMemories;

  /// The world facts hidden from the player.
  final List<NpcEntry> directorWorldFacts;

  /// How many of the listed campaign facts are pinned (#487): the visible
  /// ones, and the hidden ones only with director mode on, so the count
  /// does not tell of hidden facts.
  final int pinnedCount;

  /// How many of those [pinnedCount] every prompt sends; the rest are over
  /// `maxPinnedFacts`.
  final int sentPinnedCount;

  /// How the NPC feels about the player character (one of
  /// [RelationshipBand.values]) when the campaign is relationship roleplay
  /// and the NPC is its primary NPC (#648): the player may set it on the
  /// page. Null in an adventure, which has no relationship to set.
  final String? relationshipBand;

  /// The kind of relationship it is played as (one of
  /// [RelationshipKind.values]), which picks the words for it (#1147).
  final String relationshipKind;

  /// Whether there is nothing to show.
  bool get isEmpty =>
      currentActivity == null &&
      pursuit == null &&
      goals.isEmpty &&
      knowledge.isEmpty &&
      emotions.isEmpty &&
      relationships.isEmpty &&
      memories.isEmpty &&
      worldFacts.isEmpty &&
      privateNotes.isEmpty &&
      directorRelationships.isEmpty &&
      directorMemories.isEmpty &&
      directorWorldFacts.isEmpty;
}

/// Reads what the player may know of a campaign's primary NPC from the
/// local database (ADR-009), where direct turns keep the NPC's state.
class NpcStateService {
  NpcStateService(LocalDatabaseApi database, {this.env = const EngineEnv()})
    : _database = database,
      _state = EngineStateStore(database),
      directorMode = DirectorModeStore(database);

  /// Each campaign's director mode, which [load] follows.
  final DirectorModeStore directorMode;

  /// Shown for an NPC whose character has no name or is gone.
  static const unnamedNpc = 'The NPC';

  /// Thrown by [load] for a campaign with no primary NPC (#432).
  static const noMainNpc = NpcStateException(
    'This campaign has no main NPC.',
    code: NpcStateException.campaignInvalid,
  );

  static const _invalid = NpcStateException(
    "This campaign's saved data could not be read.",
    code: NpcStateException.campaignInvalid,
  );

  final LocalDatabaseApi _database;
  final EngineStateStore _state;
  final EngineEnv env;

  /// The primary NPC of [campaignId] as the player may know them now,
  /// with the director-only parts when the campaign's director mode is on.
  /// The campaign facts that belong to the NPC are shown with its state:
  /// its memories, its relationships and the world's facts (see
  /// [withCampaignFacts]). Each campaign fact listed has its pin, and
  /// whether the prompt sends it (#487), as the turn prompt picks them with
  /// the same character names (`DeviceTurnEngine.factNames`).
  ///
  /// Throws an [NpcStateException]: `campaign_not_found` when the campaign
  /// is not on this device, `campaign_invalid` when it has no main NPC
  /// ([noMainNpc]) or the stored state cannot be read.
  Future<NpcStateView> load(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const NpcStateException(
        'This campaign is not on this device.',
        code: NpcStateException.campaignNotFound,
      );
    }
    final npcId = campaign['primary_npc_id'];
    // A simple-mode campaign may have no primary NPC (#432).
    if (npcId == null || npcId == '') throw noMainNpc;
    if (npcId is! String) throw _invalid;
    final character = await CampaignCards(_database).cardIn(campaign, npcId);
    final name = jsonText(character?['name']);
    final NpcState? state;
    final Map<String, FactPin> pins;
    final String? band;
    final String feels;
    try {
      final facts = await _state.campaignFacts(campaignId, env: env);
      final own = await _state.npcState(campaignId, npcId);
      // In a game master story, which has no player character, it is about
      // the NPC the story follows with this one, as a turn reads it.
      final about = isGameMasterStory(campaign)
          ? campaignRelationshipPartner(campaign)
          : campaign['user_character_id'];
      feels = RelationshipBand.of(
        playerScore(own?.relationships, await _nameOf(campaign, about)),
      );
      // The band is how the NPC feels about the player character, so a
      // game master story, which has none, shows none (#783).
      band =
          campaignTypeOf(campaign) == CampaignType.relationship &&
              !isGameMasterStory(campaign)
          ? feels
          : null;
      state = withCampaignFacts(
        npcId,
        own,
        facts,
        names: await _names(campaignId),
      );
      final sent = {
        if (facts.any((fact) => fact.pinned))
          for (final fact in sentPinnedFacts(
            facts,
            await _promptNames(campaignId),
          ))
            fact.id,
      };
      pins = {
        for (final fact in facts)
          fact.id: FactPin(
            factId: fact.id,
            pinned: fact.pinned,
            sent: sent.contains(fact.id),
          ),
      };
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
    final director = await directorMode.isOn(campaignId);
    return NpcStateView.of(
      name.isEmpty ? unnamedNpc : name,
      state,
      director: director,
      guardedTopics: [
        if (director)
          for (final topic in guardedTopicsOf(character))
            (topic: topic, guarded: isGuarded(topic, feels)),
      ],
      pins: pins,
      relationshipBand: band,
      relationshipKind: playedRelationshipKind(campaign, [
        character,
        await CampaignCards(_database)
            .cardIn(campaign, campaign['user_character_id']),
      ]),
    );
  }

  /// Thrown by [setRelationship] for a campaign that is not relationship
  /// roleplay.
  static const notRelationship = NpcStateException(
    'This campaign has no relationship to set.',
    code: NpcStateException.campaignInvalid,
  );

  /// Sets how [campaignId]'s primary NPC feels about the player character
  /// to [band], one of [RelationshipBand.values], as the player chose
  /// during play (#648), like a director's change (see
  /// [setRelationshipBand]): the score becomes the band's middle, and the
  /// next turn plays from it.
  ///
  /// The change is saved to the NPC's state alone, with no restore point
  /// of its own: the next turn's snapshot keeps it, and the snapshots
  /// before it keep the status as it was, so Undo and restore bring that
  /// back. It is no turn, so it is told as no move and writes no journal
  /// entry. A band the relationship is already in changes nothing.
  ///
  /// Throws an [NpcStateException] as [load] does, and [notRelationship]
  /// for an adventure.
  Future<void> setRelationship(String campaignId, String band) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const NpcStateException(
        'This campaign is not on this device.',
        code: NpcStateException.campaignNotFound,
      );
    }
    if (campaignTypeOf(campaign) != CampaignType.relationship ||
        isGameMasterStory(campaign)) {
      throw notRelationship;
    }
    final npcId = campaign['primary_npc_id'];
    if (npcId == null || npcId == '') throw noMainNpc;
    if (npcId is! String) throw _invalid;
    final playerName = await _playerName(campaign);
    final NpcState? state;
    try {
      state = await _state.npcState(campaignId, npcId);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
    if (RelationshipBand.of(playerScore(state?.relationships, playerName)) ==
        band) {
      return;
    }
    await _state.saveNpcState(
      campaignId,
      setRelationshipBand(state, npcId, playerName, band, env: env),
    );
  }

  /// The name of [campaign]'s player character, as the turns read how the
  /// NPC feels about them (as `DeviceTurnEngine` names the character).
  Future<String> _playerName(Map<String, dynamic> campaign) =>
      _nameOf(campaign, campaign['user_character_id']);

  Future<String> _nameOf(Map<String, dynamic> campaign, Object? id) async =>
      engineTitle(
        (await CampaignCards(_database).cardIn(campaign, id))?['name'],
        'Unnamed',
      );

  /// Thrown by [setPinned] for a hidden fact while director mode is off.
  static const hiddenFact = NpcStateException(
    'Turn on director mode to pin or unpin a hidden fact.',
    code: NpcStateException.campaignInvalid,
  );

  /// Thrown by [setPinned] for a fact that is not recorded.
  static const unknownFact = NpcStateException(
    'That fact is no longer recorded.',
    code: NpcStateException.campaignInvalid,
  );

  /// Pins or unpins the campaign fact [factId] of [campaignId] as the
  /// player chose (#487). A pin is as of now; an unpin stands, so no later
  /// proposal pins the fact again. A fact hidden from the player is
  /// refused ([hiddenFact]) unless director mode is on, and an unknown one
  /// too ([unknownFact]).
  Future<void> setPinned(
    String campaignId,
    String factId, {
    required bool pinned,
  }) async {
    final List<CampaignFact> facts;
    try {
      facts = await _state.campaignFacts(campaignId, env: env);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
    final fact = facts.where((fact) => fact.id == factId).firstOrNull;
    if (fact == null) throw unknownFact;
    if (!fact.playerVisible && !await directorMode.isOn(campaignId)) {
      throw hiddenFact;
    }
    await _state.saveCampaignFact(
      pinned ? fact.pinnedByPlayer(env.now()) : fact.unpinnedByPlayer(),
    );
  }

  /// The names the turn prompt describes [campaignId]'s facts with (see
  /// `DeviceTurnEngine.factNames`), so the page tells which pinned facts
  /// the prompt sends. When a character cannot be read, the prompt cannot
  /// be built either; the page's own [_names] are used then.
  Future<Map<String, String>> _promptNames(String campaignId) async {
    try {
      return await DeviceTurnEngine(
        LocalTurnStore(_database, recapLabel: ''),
        env: env,
      ).factNames(campaignId);
    } on EngineValueError {
      return _names(campaignId);
    } on TypeError {
      return _names(campaignId);
    }
  }

  /// The names of the characters of [campaignId] by ID.
  Future<Map<String, String>> _names(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    final cards = CampaignCards(_database);
    return {
      for (final key in ['user_character_id', 'primary_npc_id'])
        if (campaign?[key] case final String id)
          if (jsonText((await cards.cardIn(campaign, id))?['name'])
              case final name when name.isNotEmpty)
            id: name,
    };
  }

  /// [state], the state of NPC [npcId], with the campaign [facts] that
  /// belong to it added, each keeping its visibility: the NPC's memories,
  /// its relationships, labelled with the other character's name from
  /// [names], and every world fact. Null when there is neither a state nor
  /// such a fact. The NPC's memories are only the campaign facts (#600),
  /// whatever the stored state still holds of its own.
  NpcState? withCampaignFacts(
    String npcId,
    NpcState? state,
    List<CampaignFact> facts, {
    Map<String, String> names = const {},
  }) {
    final memories = <Map<String, dynamic>>[];
    final relationships = <Map<String, dynamic>>[];
    final worldFacts = <Map<String, dynamic>>[];
    for (final fact in facts) {
      switch (fact.record) {
        case final Memory memory when fact.ownerId == npcId:
          memories.add(memory.json);
        case final Relationship relationship
            when relationship.subjectId == npcId:
          final other = names[relationship.objectId] ?? unnamedCharacter;
          final label = relationship.label.trim();
          relationships.add({
            ...relationship.json,
            'label': label.isEmpty ? other : '$other: $label',
          });
        case final WorldFact worldFact:
          worldFacts.add(worldFact.json);
      }
    }
    if (memories.isEmpty && relationships.isEmpty && worldFacts.isEmpty) {
      return state == null || state.memories.isEmpty
          ? state
          : NpcState.raw({...state.json, 'memories': const []});
    }
    final base =
        (state ?? NpcState.validate({'character_id': npcId}, env)).json;
    return NpcState.raw({
      ...base,
      'memories': memories,
      'relationship_records': [
        ...base['relationship_records'] as List,
        ...relationships,
      ],
      'world_facts': [...base['world_facts'] as List, ...worldFacts],
    });
  }

  /// Names a character in a relationship when it has no name or is gone.
  static const unnamedCharacter = 'Someone';
}
