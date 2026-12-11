import '../../engine/engine.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database.dart';
import '../settings/director_mode_store.dart';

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
    this.goals = const [],
    this.knowledge = const [],
    this.emotions = const [],
    this.relationships = const [],
    this.memories = const [],
    this.worldFacts = const [],
    this.director = false,
    this.privateNotes = const [],
    this.directorRelationships = const [],
    this.directorMemories = const [],
    this.directorWorldFacts = const [],
  });

  /// What the player may know of [state], the state of the NPC [name],
  /// and with [director] the director-only parts as well. A null [state]
  /// is that of an NPC nothing has happened to yet.
  factory NpcStateView.of(String name, NpcState? state,
      {bool director = false}) {
    if (state == null) return NpcStateView(name: name, director: director);
    List<NpcScore> scores(Map<String, double> values) => [
          for (final key in values.keys.toList()..sort())
            (name: key, value: values[key]!),
        ];
    bool publicFact(WorldFact fact) =>
        fact.visibility == Visibility.player &&
        fact.status != FactStatus.private;
    NpcScore record(Relationship record) => (
          name:
              record.label.trim().isEmpty ? unnamedRelationship : record.label,
          value: record.value,
        );
    return NpcStateView(
      name: name,
      director: director,
      privateNotes: director ? state.privateNotes : const [],
      directorRelationships: [
        if (director)
          for (final item in state.relationshipRecords)
            if (item.visibility != Visibility.player) record(item),
      ],
      directorMemories: [
        if (director)
          for (final memory in state.memories)
            if (memory.visibility != Visibility.player) memory.content,
      ],
      directorWorldFacts: [
        if (director)
          for (final fact in state.worldFacts)
            if (!publicFact(fact)) fact.statement,
      ],
      goals: state.goals,
      knowledge: state.knowledge,
      emotions: scores(state.emotions),
      relationships: [
        ...scores(state.relationships),
        for (final item in state.relationshipRecords)
          if (item.visibility == Visibility.player) record(item),
      ],
      memories: [
        for (final memory in state.memories)
          if (memory.visibility == Visibility.player) memory.content,
      ],
      worldFacts: [
        for (final fact in state.worldFacts)
          if (publicFact(fact)) fact.statement,
      ],
    );
  }

  /// Shown for a relationship record that has no label.
  static const unnamedRelationship = 'Relationship';

  /// The NPC's name.
  final String name;

  final List<String> goals;
  final List<String> knowledge;

  /// In name order.
  final List<NpcScore> emotions;

  /// The NPC's feelings about others, in name order, then the recorded
  /// relationships the player may see.
  final List<NpcScore> relationships;

  final List<String> memories;
  final List<String> worldFacts;

  /// Whether director mode is on for the campaign. The fields below are
  /// empty when it is off.
  final bool director;

  /// The NPC's private notes.
  final List<String> privateNotes;

  /// The recorded relationships hidden from the player.
  final List<NpcScore> directorRelationships;

  /// The memories hidden from the player.
  final List<String> directorMemories;

  /// The world facts hidden from the player.
  final List<String> directorWorldFacts;

  /// Whether there is nothing to show.
  bool get isEmpty =>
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
  static const noMainNpc = NpcStateException('This campaign has no main NPC.',
      code: NpcStateException.campaignInvalid);

  static const _invalid = NpcStateException(
      "This campaign's saved data could not be read.",
      code: NpcStateException.campaignInvalid);

  final LocalDatabaseApi _database;
  final EngineStateStore _state;
  final EngineEnv env;

  /// The primary NPC of [campaignId] as the player may know them now,
  /// with the director-only parts when the campaign's director mode is on.
  /// The campaign facts that belong to the NPC are shown with its state:
  /// its memories, its relationships and the world's facts (see
  /// [withCampaignFacts]).
  ///
  /// Throws an [NpcStateException]: `campaign_not_found` when the campaign
  /// is not on this device, `campaign_invalid` when it has no main NPC
  /// ([noMainNpc]) or the stored state cannot be read.
  Future<NpcStateView> load(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const NpcStateException('This campaign is not on this device.',
          code: NpcStateException.campaignNotFound);
    }
    final npcId = campaign['primary_npc_id'];
    // A simple-mode campaign may have no primary NPC (#432).
    if (npcId == null || npcId == '') throw noMainNpc;
    if (npcId is! String) throw _invalid;
    final character = await _database.get('characters', npcId);
    final name = jsonText(character?['name']);
    final NpcState? state;
    try {
      state = withCampaignFacts(
        npcId,
        await _state.npcState(campaignId, npcId),
        await _state.campaignFacts(campaignId, env: env),
        names: await _names(campaignId),
      );
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
    return NpcStateView.of(name.isEmpty ? unnamedNpc : name, state,
        director: await directorMode.isOn(campaignId));
  }

  /// The names of the characters of [campaignId] by ID.
  Future<Map<String, String>> _names(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    return {
      for (final key in ['user_character_id', 'primary_npc_id'])
        if (campaign?[key] case final String id)
          if (jsonText((await _database.get('characters', id))?['name'])
              case final name when name.isNotEmpty)
            id: name,
    };
  }

  /// [state], the state of NPC [npcId], with the campaign [facts] that
  /// belong to it added, each keeping its visibility: the NPC's memories,
  /// its relationships, labelled with the other character's name from
  /// [names], and every world fact. Null when there is neither a state nor
  /// such a fact.
  NpcState? withCampaignFacts(
      String npcId, NpcState? state, List<CampaignFact> facts,
      {Map<String, String> names = const {}}) {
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
      return state;
    }
    final base =
        (state ?? NpcState.validate({'character_id': npcId}, env)).json;
    return NpcState.raw({
      ...base,
      'memories': [...base['memories'] as List, ...memories],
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
