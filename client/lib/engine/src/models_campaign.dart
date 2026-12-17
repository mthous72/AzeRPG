// Campaign, check and turn models.
// Part of models.dart.

part of 'models.dart';

/// What kind of story a campaign tells (#779, ADR-018).
abstract final class StoryKind {
  /// The player plays one character, and the model plays everyone else. The
  /// default, and every campaign made before game master stories.
  static const player = 'player';

  /// The story is about NPCs only: the player directs it as the game
  /// master and has no character.
  static const gameMaster = 'game_master';

  static const values = [player, gameMaster];
}

class Campaign extends EngineModel {
  const Campaign.raw(super.json);
  factory Campaign.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => Campaign.raw(schema.validate(input, env));

  // Content boundaries live in prompt_settings.content_boundaries; the act,
  // location and active-scene references were never read.
  static final schema = Schema(
    'Campaign',
    [
      _newId(_ref),
      _schemaVersion(),
      _required('title', _title),
      _optional('premise', _text, ''),
      // Only a game master story has none (#779): see the check below.
      _nullable('user_character_id', _ref),
      // Optional on the device: a simple-mode campaign may have no primary NPC
      // (#432). The backend required it.
      _nullable('primary_npc_id', _ref),
      // Null reads as a player story, so a campaign saved before game master
      // stories keeps the form it had (#779).
      _nullable('story_kind', const EnumType(StoryKind.values)),
      _nullable('primary_npc_state', ModelType(() => NpcState.schema)),
      _model('prompt_settings', () => CampaignPromptSettings.schema),
    ],
    retired: const {
      'boundaries',
      'act_ids',
      'location_ids',
      'active_act_id',
      'active_scene_id',
    },
    requiredWhen: {
      'user_character_id': (raw) => raw['story_kind'] != StoryKind.gameMaster,
    },
    omittedWhenNull: const {'user_character_id', 'story_kind'},
    after: (value) {
      // The player character is required for a player story and absent for a
      // game master story (#779).
      final gameMaster = value['story_kind'] == StoryKind.gameMaster;
      final hasPlayer = value['user_character_id'] != null;
      if (gameMaster && hasPlayer) {
        return 'a game master story has no player character';
      }
      if (!gameMaster && !hasPlayer) {
        return 'a player story needs a player character';
      }
      return null;
    },
  );

  Campaign copyWith(Map<String, dynamic> changes) =>
      Campaign.raw(schema.updated(json, changes));

  String get id => json['id'] as String;
  int get schemaVersion => json['schema_version'] as int;
  String get title => json['title'] as String;
  String get premise => json['premise'] as String;

  /// The player's character; null in a game master story (#779).
  String? get userCharacterId => json['user_character_id'] as String?;

  /// [StoryKind.player] or [StoryKind.gameMaster].
  String get storyKind => json['story_kind'] as String? ?? StoryKind.player;
  bool get isGameMaster => storyKind == StoryKind.gameMaster;
  String? get primaryNpcId => json['primary_npc_id'] as String?;
  NpcState? get primaryNpcState => _maybe('primary_npc_state', NpcState.raw);
  CampaignPromptSettings get promptSettings => CampaignPromptSettings.raw(
    json['prompt_settings'] as Map<String, dynamic>,
  );
}

class RollBreakdown extends EngineModel {
  const RollBreakdown.raw(super.json);
  factory RollBreakdown.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => RollBreakdown.raw(schema.validate(input, env));

  static final schema = Schema('RollBreakdown', [
    _required('rolls', const ListType(_whole, min: 1)),
    _required('selected_roll', const IntType(ge: 1, le: 20)),
    _required('ability_modifier', _whole),
    _optional('proficiency_bonus', _whole, 0),
    _optional('other_modifier', _whole, 0),
    _required('total', _whole),
    _required('dc', const IntType(ge: 0, le: 100)),
    _required('success', _flag),
    _optional('natural_one', _flag, false),
    _optional('natural_twenty', _flag, false),
  ]);

  List<int> get rolls => (json['rolls'] as List).cast<int>();
  int get selectedRoll => json['selected_roll'] as int;
  int get abilityModifier => json['ability_modifier'] as int;
  int get proficiencyBonus => json['proficiency_bonus'] as int;
  int get otherModifier => json['other_modifier'] as int;
  int get total => json['total'] as int;
  int get dc => json['dc'] as int;
  bool get success => json['success'] as bool;
  bool get naturalOne => json['natural_one'] as bool;
  bool get naturalTwenty => json['natural_twenty'] as bool;
}

class NarrativeCheckRequest extends EngineModel {
  const NarrativeCheckRequest.raw(super.json);
  factory NarrativeCheckRequest.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => NarrativeCheckRequest.raw(schema.validate(input, env));

  static final schema = Schema('NarrativeCheckRequest', [
    _required('check_kind', const EnumType(CheckKind.values)),
    _required('ability', const StrType(min: 1, max: 50)),
    _nullable('skill_or_save', const StrType(max: 100)),
    _required('ability_score', const IntType(ge: 1, le: 30)),
    _required('dc', const IntType(ge: 0, le: 100)),
    _optional('proficiency_bonus', const IntType(ge: 0, le: 20), 0),
    _optional('proficient', _flag, false),
    _optional('other_modifier', const IntType(ge: -100, le: 100), 0),
    _optional(
      'advantage',
      const EnumType(AdvantageState.values),
      AdvantageState.normal,
    ),
    _nullable('seed', _whole),
  ]);

  String get checkKind => json['check_kind'] as String;
  String get ability => json['ability'] as String;
  String? get skillOrSave => json['skill_or_save'] as String?;
  int get abilityScore => json['ability_score'] as int;
  int get dc => json['dc'] as int;
  int get proficiencyBonus => json['proficiency_bonus'] as int;
  bool get proficient => json['proficient'] as bool;
  int get otherModifier => json['other_modifier'] as int;
  String get advantage => json['advantage'] as String;
  int? get seed => json['seed'] as int?;
}

class RuleCheckResult extends EngineModel {
  const RuleCheckResult.raw(super.json);
  factory RuleCheckResult.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => RuleCheckResult.raw(schema.validate(input, env));

  static final schema = Schema('RuleCheckResult', [
    _required('check_kind', const EnumType(CheckKind.values)),
    _required('ability', _text),
    _nullable('skill_or_save', _text),
    _required('breakdown', ModelType(() => RollBreakdown.schema)),
    _required('explanation', _text),
  ]);

  String get checkKind => json['check_kind'] as String;
  String get ability => json['ability'] as String;
  String? get skillOrSave => json['skill_or_save'] as String?;
  RollBreakdown get breakdown =>
      RollBreakdown.raw(json['breakdown'] as Map<String, dynamic>);
  String get explanation => json['explanation'] as String;
}

/// A model's suggestion. It changes state only after the engine has
/// validated it (ADR-003).
class TurnProposal extends EngineModel {
  const TurnProposal.raw(super.json);
  factory TurnProposal.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => TurnProposal.raw(schema.validate(input, env));

  static final schema = Schema(
    'TurnProposal',
    [
      _newId(),
      _required('type', const StrType(min: 1, max: 100)),
      _map('payload', _any),
      _optional('source', const StrType(min: 1, max: 100), 'llm'),
      _optional('reason', const StrType(max: 1000), ''),
    ],
    checks: const ['normalize_legacy_proposal'],
    // Models send {"type", "updates"}, and older ones {"type", "data"}.
    before: (input) {
      if (input is! Map || input.containsKey('payload')) return input;
      final result = Map<Object?, Object?>.of(input);
      final type = result.containsKey('type')
          ? result.remove('type')
          : 'unknown';
      final data = result.containsKey('data')
          ? result.remove('data')
          : const {};
      var payload = result.containsKey('updates')
          ? result.remove('updates')
          : data;
      if (payload is! Map) payload = {'value': payload};
      return result..addAll({'type': type, 'payload': payload});
    },
  );

  String get id => json['id'] as String;
  String get type => json['type'] as String;
  Map<String, dynamic> get payload => json['payload'] as Map<String, dynamic>;
  String get source => json['source'] as String;
  String get reason => json['reason'] as String;
}

/// A result the engine worked out while resolving a turn.
class TurnOutcome extends EngineModel {
  const TurnOutcome.raw(super.json);
  factory TurnOutcome.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => TurnOutcome.raw(schema.validate(input, env));

  static final schema = Schema('TurnOutcome', [
    _newId(),
    _required('kind', const StrType(min: 1, max: 100)),
    _map('payload', _any),
    _optional('authoritative', _flag, true),
  ]);

  String get id => json['id'] as String;
  String get kind => json['kind'] as String;
  Map<String, dynamic> get payload => json['payload'] as Map<String, dynamic>;
  bool get authoritative => json['authoritative'] as bool;
}

class JournalEntry extends EngineModel {
  const JournalEntry.raw(super.json);
  factory JournalEntry.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => JournalEntry.raw(schema.validate(input, env));

  static final schema = Schema('JournalEntry', [
    _newId(),
    _required('campaign_id', _ref),
    _required('turn_id', _ref),
    _required('title', const StrType(min: 1, max: journalTitleMaxLength)),
    _required('summary', const StrType(min: 1, max: journalSummaryMaxLength)),
    _required('event_type', const StrType(min: 1, max: 100)),
    _nullable('act_id', _uuid),
    _nullable('scene_id', _uuid),
    _nullable('beat_id', _uuid),
    _now('created_at'),
  ]);

  String get id => json['id'] as String;
  String get campaignId => json['campaign_id'] as String;
  String get turnId => json['turn_id'] as String;
  String get title => json['title'] as String;
  String get summary => json['summary'] as String;
  String get eventType => json['event_type'] as String;
  String? get actId => json['act_id'] as String?;
  String? get sceneId => json['scene_id'] as String?;
  String? get beatId => json['beat_id'] as String?;
  String get createdAt => json['created_at'] as String;
}

class SessionRecap extends EngineModel {
  const SessionRecap.raw(super.json);
  factory SessionRecap.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => SessionRecap.raw(schema.validate(input, env));

  static final schema = Schema('SessionRecap', [
    _required('campaign_id', _ref),
    _list('turn_ids', _ref),
    _optional('summary', _text, ''),
    _optional('current_objective', _text, ''),
    _list('unresolved_tensions', _text),
    _list('journal_entries', ModelType(() => JournalEntry.schema)),
  ]);

  String get campaignId => json['campaign_id'] as String;
  List<String> get turnIds => _texts('turn_ids');
  String get summary => json['summary'] as String;
  String get currentObjective => json['current_objective'] as String;
  List<String> get unresolvedTensions => _texts('unresolved_tensions');
  List<JournalEntry> get journalEntries =>
      _models('journal_entries', JournalEntry.raw);
}

class Turn extends EngineModel {
  const Turn.raw(super.json);
  factory Turn.validate(Object? input, [EngineEnv env = const EngineEnv()]) =>
      Turn.raw(schema.validate(input, env));

  static final schema = Schema('Turn', [
    _newId(_ref),
    _schemaVersion(),
    _required('campaign_id', _ref),
    _required('player_input', _someText),
    _nullable('request_fingerprint', _text),
    _optional('narration', _text, ''),
    _list('rules_results', ModelType(() => RuleCheckResult.schema)),
    _list('proposed_updates', ModelType(() => TurnProposal.schema)),
    _list('outcomes', ModelType(() => TurnOutcome.schema)),
    _list('applied_update_ids', _uuid),
    _now('created_at'),
  ]);

  Turn copyWith(Map<String, dynamic> changes) =>
      Turn.raw(schema.updated(json, changes));

  String get id => json['id'] as String;
  int get schemaVersion => json['schema_version'] as int;
  String get campaignId => json['campaign_id'] as String;
  String get playerInput => json['player_input'] as String;
  String? get requestFingerprint => json['request_fingerprint'] as String?;
  String get narration => json['narration'] as String;
  List<RuleCheckResult> get rulesResults =>
      _models('rules_results', RuleCheckResult.raw);
  List<TurnProposal> get proposedUpdates =>
      _models('proposed_updates', TurnProposal.raw);
  List<TurnOutcome> get outcomes => _models('outcomes', TurnOutcome.raw);
  List<String> get appliedUpdateIds => _texts('applied_update_ids');
  String get createdAt => json['created_at'] as String;
}
