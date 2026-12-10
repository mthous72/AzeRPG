import '../../engine/engine.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database.dart';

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
/// It never holds the NPC's private notes, an entry whose visibility is
/// `director`, or a world fact whose status is `private`.
class NpcStateView {
  const NpcStateView({
    required this.name,
    this.goals = const [],
    this.knowledge = const [],
    this.emotions = const [],
    this.relationships = const [],
    this.memories = const [],
    this.worldFacts = const [],
  });

  /// What the player may know of [state], the state of the NPC [name].
  /// A null [state] is that of an NPC nothing has happened to yet.
  factory NpcStateView.of(String name, NpcState? state) {
    if (state == null) return NpcStateView(name: name);
    List<NpcScore> scores(Map<String, double> values) => [
          for (final key in values.keys.toList()..sort())
            (name: key, value: values[key]!),
        ];
    return NpcStateView(
      name: name,
      goals: state.goals,
      knowledge: state.knowledge,
      emotions: scores(state.emotions),
      relationships: [
        ...scores(state.relationships),
        for (final record in state.relationshipRecords)
          if (record.visibility == Visibility.player)
            (
              name: record.label.trim().isEmpty
                  ? unnamedRelationship
                  : record.label,
              value: record.value,
            ),
      ],
      memories: [
        for (final memory in state.memories)
          if (memory.visibility == Visibility.player) memory.content,
      ],
      worldFacts: [
        for (final fact in state.worldFacts)
          if (fact.visibility == Visibility.player &&
              fact.status != FactStatus.private)
            fact.statement,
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

  /// Whether there is nothing to show.
  bool get isEmpty =>
      goals.isEmpty &&
      knowledge.isEmpty &&
      emotions.isEmpty &&
      relationships.isEmpty &&
      memories.isEmpty &&
      worldFacts.isEmpty;
}

/// Reads what the player may know of a campaign's primary NPC from the
/// local database (ADR-009), where direct turns keep the NPC's state.
class NpcStateService {
  NpcStateService(LocalDatabaseApi database, {this.env = const EngineEnv()})
      : _database = database,
        _state = EngineStateStore(database);

  /// Shown for an NPC whose character has no name or is gone.
  static const unnamedNpc = 'The NPC';

  static const _invalid = NpcStateException(
      "This campaign's saved data could not be read.",
      code: NpcStateException.campaignInvalid);

  final LocalDatabaseApi _database;
  final EngineStateStore _state;
  final EngineEnv env;

  /// The primary NPC of [campaignId] as the player may know them now.
  ///
  /// Throws an [NpcStateException]: `campaign_not_found` when the campaign
  /// is not on this device, `campaign_invalid` when it names no NPC or the
  /// stored state cannot be read.
  Future<NpcStateView> load(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const NpcStateException('This campaign is not on this device.',
          code: NpcStateException.campaignNotFound);
    }
    final npcId = campaign['primary_npc_id'];
    if (npcId is! String || npcId.isEmpty) throw _invalid;
    final character = await _database.get('characters', npcId);
    final name = jsonText(character?['name']);
    final NpcState? state;
    try {
      state = await _state.npcState(campaignId, npcId);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }
    return NpcStateView.of(name.isEmpty ? unnamedNpc : name, state);
  }
}
