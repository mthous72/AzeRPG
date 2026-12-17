/// The engine's models: a port of `backend/app/domain/schemas.py`.
///
/// Each class wraps the model as JSON in its normal form and adds typed
/// getters. `X.validate` checks input as the backend's `X.model_validate`
/// does; `X.raw` wraps JSON that is already valid; `copyWith` is the
/// backend's `model_copy(update=...)` and, like it, does not validate.
/// Treat the JSON as read-only.
///
/// `client/test/engine/schema_parity_test.dart` checks every schema here
/// against the backend's, field by field.
library;

import 'py_text.dart';
import 'schema.dart';

const schemaVersion = 1;

/// The longest player action a turn accepts.
const playerInputMaxLength = 10000;
const journalTitleMaxLength = 200;
const journalSummaryMaxLength = 2000;

/// The most acts an outline request may ask for (#410). Outlines saved
/// with more still load and play: `OutlineDraft` has no upper limit.
const maxOutlineActs = 3;

/// The model settings used when neither the campaign nor the app sets them.
/// Claude Haiku 5.5 since 2026-12-11: in play-tests gpt-4o-mini narrated in
/// a choose-your-own-adventure style and Haiku did not.
const defaultModel = 'anthropic/claude-haiku-5.5';
const defaultTemperature = 0.7;
const defaultMaxOutputTokens = 2048;

// --- Enumerations: the words the backend's enums hold ----------------------

abstract final class CharacterRole {
  static const user = 'user';
  static const npc = 'npc';
  static const values = [user, npc];
}

abstract final class BeatStatus {
  static const planned = 'planned';
  static const active = 'active';
  static const completed = 'completed';
  static const skipped = 'skipped';
  static const invalidated = 'invalidated';
  static const replaced = 'replaced';
  static const values = [
    planned,
    active,
    completed,
    skipped,
    invalidated,
    replaced,
  ];
}

abstract final class Visibility {
  static const player = 'player';
  static const director = 'director';
  static const values = [player, director];
}

abstract final class FactStatus {
  static const known = 'known';
  static const unknown = 'unknown';
  static const private = 'private';
  static const values = [known, unknown, private];
}

abstract final class PromptLayerName {
  static const engine = 'engine';
  static const sx5 = 'sx5';
  static const campaign = 'campaign';
  static const character = 'character';
  static const scene = 'scene';
  static const rules = 'rules';
  static const safety = 'safety';
  static const values = [
    engine,
    sx5,
    campaign,
    character,
    scene,
    rules,
    safety,
  ];
}

abstract final class SourceFormat {
  static const markdown = 'markdown';
  static const json = 'json';
  static const png = 'png';
  static const generated = 'generated';
  static const values = [markdown, json, png, generated];
}

abstract final class RepairStatus {
  static const original = 'original';
  static const inferred = 'inferred';
  static const repaired = 'repaired';
  static const needsReview = 'needs_review';
  static const values = [original, inferred, repaired, needsReview];
}

abstract final class MechanicalChangeType {
  static const damage = 'damage';
  static const healing = 'healing';
  static const conditionAdded = 'condition_added';
  static const conditionRemoved = 'condition_removed';
  static const values = [damage, healing, conditionAdded, conditionRemoved];
}

abstract final class NpcProposalStatus {
  static const pending = 'pending';
  static const approved = 'approved';
  static const rejected = 'rejected';
  static const values = [pending, approved, rejected];
}

abstract final class OutlineMode {
  static const guided = 'guided';
  static const freeform = 'freeform';
  static const surpriseMe = 'surprise_me';
  static const values = [guided, freeform, surpriseMe];
}

abstract final class OutlineReviewStatus {
  static const draft = 'draft';
  static const accepted = 'accepted';
  static const rejected = 'rejected';
  static const values = [draft, accepted, rejected];
}

abstract final class CheckKind {
  static const ability = 'ability';
  static const skill = 'skill';
  static const savingThrow = 'saving_throw';
  static const values = [ability, skill, savingThrow];
}

abstract final class AdvantageState {
  static const normal = 'normal';
  static const advantage = 'advantage';
  static const disadvantage = 'disadvantage';
  static const values = [normal, advantage, disadvantage];
}

// --- Field shorthands -------------------------------------------------------

const _text = StrType();
const _whole = IntType();
const _flag = BoolType();
const _uuid = UuidType();
const _ref = RefType();
const _time = TimeType();
const _any = AnyType();

/// Who or what asked for a change, and why.
const _source = StrType(min: 1, max: 100);
const _reason = StrType(min: 1, max: 2000);

/// An NPC's feeling about someone or something, from -1.0 to 1.0.
const _score = FloatType(ge: -1, le: 1);
const _unit = FloatType(ge: 0, le: 1);
const _someText = StrType(min: 1);
const _title = StrType(min: 1, max: 200);

Field _required(String name, FieldType type) => Field(name, type);

/// A field whose default is a value that cannot be changed.
Field _optional(String name, FieldType type, Object? value) =>
    Field(name, type, orElse: (_) => value);

Field _nullable(String name, FieldType type) =>
    Field(name, type.nullable, orElse: (_) => null);

Field _list(String name, FieldType item) =>
    Field(name, ListType(item), orElse: (_) => <dynamic>[]);

Field _map(String name, FieldType value) =>
    Field(name, MapType(value), orElse: (_) => <String, dynamic>{});

Field _newId([FieldType type = _uuid]) =>
    Field('id', type, orElse: (env) => env.newId());

Field _now(String name) => Field(name, _time, orElse: (env) => env.now());

Field _model(String name, Schema Function() schema) => Field(
  name,
  ModelType(schema),
  orElse: (env) => schema().validate(const {}, env),
);

const _version = IntType();
Field _schemaVersion() => _optional('schema_version', _version, schemaVersion);

// --- Models -----------------------------------------------------------------

/// A model as JSON in its normal form.
abstract class EngineModel {
  const EngineModel(this.json);

  final Map<String, dynamic> json;

  Map<String, dynamic> toJson() => json;

  List<String> _texts(String key) => (json[key] as List).cast<String>();

  Map<String, double> _numbers(String key) => {
    for (final entry in (json[key] as Map).entries)
      entry.key as String: (entry.value as num).toDouble(),
  };

  Map<String, int> _wholes(String key) =>
      (json[key] as Map).cast<String, int>();

  double _number(String key) => (json[key] as num).toDouble();

  List<T> _models<T>(String key, T Function(Map<String, dynamic>) wrap) => [
    for (final item in json[key] as List) wrap(item as Map<String, dynamic>),
  ];

  T? _maybe<T>(String key, T Function(Map<String, dynamic>) wrap) {
    final value = json[key];
    return value == null ? null : wrap(value as Map<String, dynamic>);
  }
}

class PromptLayer extends EngineModel {
  const PromptLayer.raw(super.json);
  factory PromptLayer.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => PromptLayer.raw(schema.validate(input, env));

  static final schema = Schema(
    'PromptLayer',
    [
      _required('name', const EnumType(PromptLayerName.values)),
      _optional('content', _text, ''),
      _optional('visible_to_player', _flag, false),
      _optional('protected', _flag, false),
    ],
    retired: const {'version'},
  );

  String get name => json['name'] as String;
  String get content => json['content'] as String;
  bool get visibleToPlayer => json['visible_to_player'] as bool;
  bool get protected => json['protected'] as bool;
}

/// A campaign's model choices. Null means "use the app's setting".
class ModelSettings extends EngineModel {
  const ModelSettings.raw(super.json);
  factory ModelSettings.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => ModelSettings.raw(schema.validate(input, env));

  static final schema = Schema('ModelSettings', [
    _nullable('model', const StrType(min: 1, max: 200)),
    _nullable('temperature', const FloatType(ge: 0, le: 2)),
    _nullable('max_output_tokens', const IntType(ge: 128, le: 32768)),
  ]);

  String? get model => json['model'] as String?;
  double? get temperature => (json['temperature'] as num?)?.toDouble();
  int? get maxOutputTokens => json['max_output_tokens'] as int?;
}

class CampaignPromptSettings extends EngineModel {
  const CampaignPromptSettings.raw(super.json);
  factory CampaignPromptSettings.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => CampaignPromptSettings.raw(schema.validate(input, env));

  static final schema = Schema('CampaignPromptSettings', [
    _optional('story_tone', _text, ''),
    _optional('world_rules', _text, ''),
    _optional('custom_instructions', _text, ''),
    _optional('content_boundaries', _text, ''),
    _model('model_settings', () => ModelSettings.schema),
    _optional('prompt_version', const IntType(ge: 1), 1),
  ]);

  String get storyTone => json['story_tone'] as String;
  String get worldRules => json['world_rules'] as String;
  String get customInstructions => json['custom_instructions'] as String;
  String get contentBoundaries => json['content_boundaries'] as String;
  ModelSettings get modelSettings =>
      ModelSettings.raw(json['model_settings'] as Map<String, dynamic>);
  int get promptVersion => json['prompt_version'] as int;
}

class AbilityScores extends EngineModel {
  const AbilityScores.raw(super.json);
  factory AbilityScores.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => AbilityScores.raw(schema.validate(input, env));

  static const _ability = IntType(ge: 1, le: 30);
  static final schema = Schema('AbilityScores', [
    _required('strength', _ability),
    _required('dexterity', _ability),
    _required('constitution', _ability),
    _required('intelligence', _ability),
    _required('wisdom', _ability),
    _required('charisma', _ability),
  ]);

  int get strength => json['strength'] as int;
  int get dexterity => json['dexterity'] as int;
  int get constitution => json['constitution'] as int;
  int get intelligence => json['intelligence'] as int;
  int get wisdom => json['wisdom'] as int;
  int get charisma => json['charisma'] as int;
}

class Provenance extends EngineModel {
  const Provenance.raw(super.json);
  factory Provenance.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => Provenance.raw(schema.validate(input, env));

  static final schema = Schema('Provenance', [
    _optional(
      'source_format',
      const EnumType(SourceFormat.values),
      SourceFormat.generated,
    ),
    _nullable('source_document_id', _ref),
    _nullable('source_name', const StrType(max: 300)),
    _nullable('imported_at', _time),
    _optional(
      'repair_status',
      const EnumType(RepairStatus.values),
      RepairStatus.original,
    ),
    _nullable('confidence', _unit),
  ]);

  String get sourceFormat => json['source_format'] as String;
  String? get sourceDocumentId => json['source_document_id'] as String?;
  String? get sourceName => json['source_name'] as String?;
  String? get importedAt => json['imported_at'] as String?;
  String get repairStatus => json['repair_status'] as String;
  double? get confidence => (json['confidence'] as num?)?.toDouble();
}

class MechanicalChangeRecord extends EngineModel {
  const MechanicalChangeRecord.raw(super.json);
  factory MechanicalChangeRecord.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => MechanicalChangeRecord.raw(schema.validate(input, env));

  static final schema = Schema('MechanicalChangeRecord', [
    _required('change_type', const EnumType(MechanicalChangeType.values)),
    _optional('amount', const IntType(ge: 0), 0),
    _nullable('condition', _text),
    _nullable('previous_value', _whole),
    _nullable('resulting_value', _whole),
    _required('source', _source),
    _required('reason', _reason),
    _now('created_at'),
  ]);

  String get changeType => json['change_type'] as String;
  int get amount => json['amount'] as int;
  String? get condition => json['condition'] as String?;
  int? get previousValue => json['previous_value'] as int?;
  int? get resultingValue => json['resulting_value'] as int?;
  String get source => json['source'] as String;
  String get reason => json['reason'] as String;
  String get createdAt => json['created_at'] as String;
}

class MechanicalState extends EngineModel {
  const MechanicalState.raw(super.json);
  factory MechanicalState.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => MechanicalState.raw(schema.validate(input, env));

  /// [json] without the device's own fields while they are unset (death
  /// saves, #568; what was spent, #569), as [schema] leaves them out, so a
  /// character who does not use them is stored, exported and read by older
  /// builds as before.
  static Map<String, dynamic> _stored(Map<String, dynamic> json) => {
    for (final entry in json.entries)
      if (entry.value != null || !schema.omittedWhenNull.contains(entry.key))
        entry.key: entry.value,
  };

  static const _count = IntType(ge: 0);
  static final schema = Schema(
    'MechanicalState',
    [
      _nullable('ability_scores', ModelType(() => AbilityScores.schema)),
      _nullable('armor_class', _count),
      _nullable('hit_points_current', _count),
      _nullable('hit_points_maximum', _count),
      _nullable('level', const IntType(ge: 1, le: 20)),
      _nullable('proficiency_bonus', const IntType(ge: 2, le: 6)),
      _nullable('hit_dice', const StrType(max: 50)),
      _nullable('speed', _count),
      _map('saving_throws', _whole),
      _map('skills', _whole),
      _list('languages', _text),
      _list('proficiencies', _text),
      _list('inventory', _text),
      _map('resources', _whole),
      _list('conditions', _text),
      _list('audit_history', ModelType(() => MechanicalChangeRecord.schema)),
      // A dying character's death saves (#568), device only: null unless
      // the character is dying.
      _nullable('death_save_successes', const IntType(ge: 0, le: 3)),
      _nullable('death_save_failures', const IntType(ge: 0, le: 3)),
      // What the story has spent of [resources] and of the hit dice (#569),
      // device only: null until something is spent. The card keeps the
      // maximums.
      _nullable('resources_spent', const MapType(_count)),
      _nullable('hit_dice_spent', _count),
      // The XP the story has awarded (#801), device only: null until the
      // first award; a character without it has the XP its level starts at.
      _nullable('experience_points', IntType(ge: 0, le: 1000000)),
    ],
    omittedWhenNull: const {
      'death_save_successes',
      'death_save_failures',
      'resources_spent',
      'hit_dice_spent',
      'experience_points',
    },
    checks: const ['validate_hit_points'],
    after: (value) {
      final current = value['hit_points_current'] as int?;
      final maximum = value['hit_points_maximum'] as int?;
      return current != null && maximum != null && current > maximum
          ? 'current hit points cannot exceed maximum hit points'
          : null;
    },
  );

  MechanicalState copyWith(Map<String, dynamic> changes) =>
      MechanicalState.raw(_stored(schema.updated(json, changes)));

  AbilityScores? get abilityScores =>
      _maybe('ability_scores', AbilityScores.raw);
  int? get armorClass => json['armor_class'] as int?;
  int? get hitPointsCurrent => json['hit_points_current'] as int?;
  int? get hitPointsMaximum => json['hit_points_maximum'] as int?;
  int? get level => json['level'] as int?;
  int? get proficiencyBonus => json['proficiency_bonus'] as int?;
  String? get hitDice => json['hit_dice'] as String?;
  int? get speed => json['speed'] as int?;
  Map<String, int> get savingThrows => _wholes('saving_throws');
  Map<String, int> get skills => _wholes('skills');
  List<String> get languages => _texts('languages');
  List<String> get proficiencies => _texts('proficiencies');
  List<String> get inventory => _texts('inventory');
  Map<String, int> get resources => _wholes('resources');
  List<String> get conditions => _texts('conditions');
  List<MechanicalChangeRecord> get auditHistory =>
      _models('audit_history', MechanicalChangeRecord.raw);

  /// The death saves a dying character has made (#568): null when they are
  /// not dying.
  int? get deathSaveSuccesses => json['death_save_successes'] as int?;
  int? get deathSaveFailures => json['death_save_failures'] as int?;

  /// What the story has spent of each of [resources] (#569); empty when
  /// nothing is.
  Map<String, int> get resourcesSpent => switch (json['resources_spent']) {
    final Map spent => spent.cast<String, int>(),
    _ => const {},
  };

  /// The XP the story has awarded (#801), or null before the first award;
  /// see `experienceOf`.
  int? get experiencePoints => json['experience_points'] as int?;

  /// The hit dice the story has spent (#569); 0 when none are.
  int get hitDiceSpent => json['hit_dice_spent'] as int? ?? 0;

  /// What is left of each of [resources]: its maximum less what was spent,
  /// never below 0.
  Map<String, int> get remainingResources {
    final spent = resourcesSpent;
    return {
      for (final MapEntry(:key, :value) in resources.entries)
        key: value - (spent[key] ?? 0) < 0 ? 0 : value - (spent[key] ?? 0),
    };
  }

  static final _dice = RegExp(
    r'^\s*(\d+)\s*d\s*(\d+)\s*$',
    caseSensitive: false,
  );

  /// How many hit dice [hitDice] gives, such as 3 for `3d8`; null when it
  /// is not in that form.
  int? get hitDiceTotal => switch (_dice.firstMatch(hitDice ?? '')) {
    final match? => int.parse(match.group(1)!),
    null => null,
  };

  /// The size of each hit die, such as 8 for `3d8`; null as for
  /// [hitDiceTotal].
  int? get hitDieSize => switch (_dice.firstMatch(hitDice ?? '')) {
    final match? => int.parse(match.group(2)!),
    null => null,
  };

  /// The hit dice left to spend; null as for [hitDiceTotal].
  int? get hitDiceRemaining => switch (hitDiceTotal) {
    final total? => total - hitDiceSpent < 0 ? 0 : total - hitDiceSpent,
    null => null,
  };
}

class Character extends EngineModel {
  const Character.raw(super.json);
  factory Character.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => Character.raw(schema.validate(input, env));

  static final schema = Schema(
    'Character',
    [
      _newId(_ref),
      _schemaVersion(),
      _required('name', _title),
      _required('role', const EnumType(CharacterRole.values)),
      _optional('description', _text, ''),
      _list('aliases', _text),
      _list('goals', _text),
      _list('personality', _text),
      _nullable('mechanical', ModelType(() => MechanicalState.schema)),
      _model('provenance', () => Provenance.schema),
      _map('extensions', _any),
    ],
    retired: const {'source_document_id'},
  );

  Character copyWith(Map<String, dynamic> changes) =>
      Character.raw(schema.updated(json, changes));

  String get id => json['id'] as String;
  int get schemaVersion => json['schema_version'] as int;
  String get name => json['name'] as String;
  String get role => json['role'] as String;
  String get description => json['description'] as String;
  List<String> get aliases => _texts('aliases');
  List<String> get goals => _texts('goals');
  List<String> get personality => _texts('personality');
  MechanicalState? get mechanical => _maybe('mechanical', MechanicalState.raw);
  Provenance get provenance =>
      Provenance.raw(json['provenance'] as Map<String, dynamic>);
  Map<String, dynamic> get extensions =>
      json['extensions'] as Map<String, dynamic>;
}

class Memory extends EngineModel {
  const Memory.raw(super.json);
  factory Memory.validate(Object? input, [EngineEnv env = const EngineEnv()]) =>
      Memory.raw(schema.validate(input, env));

  static final schema = Schema('Memory', [
    _newId(),
    _required('content', const StrType(min: 1, max: 2000)),
    _optional(
      'visibility',
      const EnumType(Visibility.values),
      Visibility.director,
    ),
    _optional('importance', _unit, 0.5),
    _optional('confidence', _unit, 1.0),
    _nullable('source_turn_id', _ref),
    _now('created_at'),
  ]);

  String get id => json['id'] as String;
  String get content => json['content'] as String;
  String get visibility => json['visibility'] as String;
  double get importance => _number('importance');
  double get confidence => _number('confidence');
  String? get sourceTurnId => json['source_turn_id'] as String?;
  String get createdAt => json['created_at'] as String;
}

/// The changes an NPC state proposal may make. Any other field is rejected.
///
/// Each entry of [fieldDescriptions] is what the turn prompt tells the
/// model it may send.
class NpcStateUpdates extends EngineModel {
  const NpcStateUpdates.raw(super.json);
  factory NpcStateUpdates.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => NpcStateUpdates.raw(schema.validate(input, env));

  static const _scores =
      'an object mapping a name to a number from -1.0 to 1.0';
  static const _texts_ = 'a list of non-empty strings';
  static const fieldDescriptions = {
    'emotions': _scores,
    'relationships': _scores,
    'goals': _texts_,
    'knowledge': _texts_,
    'private_notes': _texts_,
    'memory':
        '{"content": "<what the NPC remembers>", '
        '"visibility": "player" or "director"}',
  };

  static final schema = Schema(
    'NPCStateUpdates',
    [
      _nullable('emotions', const MapType(_score)),
      _nullable('relationships', const MapType(_score)),
      _nullable('goals', const ListType(_someText)),
      _nullable('knowledge', const ListType(_someText)),
      _nullable('private_notes', const ListType(_someText)),
      _nullable('memory', ModelType(() => Memory.schema)),
    ],
    checks: const ['_reject_nulls'],
    // A field that is sent must hold a value; leave it out to keep it.
    before: (input) {
      if (input is! Map) return input;
      final nulls = [
        for (final entry in input.entries)
          if (entry.value == null) '${entry.key}',
      ]..sort(pyCompare);
      if (nulls.isNotEmpty) {
        throw ModelCheckFailure(
          'NPC update fields must not be null: ${pyStringListRepr(nulls)}',
        );
      }
      return input;
    },
  );

  Map<String, double>? get emotions =>
      json['emotions'] == null ? null : _numbers('emotions');
  Map<String, double>? get relationships =>
      json['relationships'] == null ? null : _numbers('relationships');
  List<String>? get goals => json['goals'] == null ? null : _texts('goals');
  List<String>? get knowledge =>
      json['knowledge'] == null ? null : _texts('knowledge');
  List<String>? get privateNotes =>
      json['private_notes'] == null ? null : _texts('private_notes');
  Memory? get memory => _maybe('memory', Memory.raw);
}

class Relationship extends EngineModel {
  const Relationship.raw(super.json);
  factory Relationship.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => Relationship.raw(schema.validate(input, env));

  static final schema = Schema('Relationship', [
    _newId(),
    _required('subject_id', _ref),
    _required('object_id', _ref),
    // A whole number, as on the backend: a value that was never set prints
    // as "0" in the prompt, and one that was set as "0.0".
    _optional('value', _score, 0),
    _optional('label', const StrType(max: 100), ''),
    _optional(
      'visibility',
      const EnumType(Visibility.values),
      Visibility.director,
    ),
    _nullable('source_turn_id', _ref),
    _now('updated_at'),
  ]);

  String get id => json['id'] as String;
  String get subjectId => json['subject_id'] as String;
  String get objectId => json['object_id'] as String;
  double get value => _number('value');
  String get label => json['label'] as String;
  String get visibility => json['visibility'] as String;
  String? get sourceTurnId => json['source_turn_id'] as String?;
  String get updatedAt => json['updated_at'] as String;
}

class WorldFact extends EngineModel {
  const WorldFact.raw(super.json);
  factory WorldFact.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => WorldFact.raw(schema.validate(input, env));

  static final schema = Schema('WorldFact', [
    _newId(),
    _required('statement', const StrType(min: 1, max: 2000)),
    _optional('status', const EnumType(FactStatus.values), FactStatus.known),
    _optional(
      'visibility',
      const EnumType(Visibility.values),
      Visibility.director,
    ),
    _optional('confidence', _unit, 1.0),
    _nullable('source_turn_id', _ref),
    _now('created_at'),
  ]);

  String get id => json['id'] as String;
  String get statement => json['statement'] as String;
  String get status => json['status'] as String;
  String get visibility => json['visibility'] as String;
  double get confidence => _number('confidence');
  String? get sourceTurnId => json['source_turn_id'] as String?;
  String get createdAt => json['created_at'] as String;
}

class NpcStateUpdateProposal extends EngineModel {
  const NpcStateUpdateProposal.raw(super.json);
  factory NpcStateUpdateProposal.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => NpcStateUpdateProposal.raw(schema.validate(input, env));

  static final schema = Schema('NPCStateUpdateProposal', [
    _newId(),
    _map('updates', _any),
    _required('source', _source),
    _required('reason', _reason),
    _optional(
      'status',
      const EnumType(NpcProposalStatus.values),
      NpcProposalStatus.pending,
    ),
    _now('created_at'),
  ]);

  String get id => json['id'] as String;
  Map<String, dynamic> get updates => json['updates'] as Map<String, dynamic>;
  String get source => json['source'] as String;
  String get reason => json['reason'] as String;
  String get status => json['status'] as String;
  String get createdAt => json['created_at'] as String;
}

class NpcState extends EngineModel {
  const NpcState.raw(super.json);
  factory NpcState.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => NpcState.raw(schema.validate(input, env));

  static const _free = FloatType();
  static final schema = Schema('NPCState', [
    _required('character_id', _ref),
    _map('emotions', _free),
    _list('goals', _text),
    _list('knowledge', _text),
    _map('relationships', _free),
    _list('relationship_records', ModelType(() => Relationship.schema)),
    _list('world_facts', ModelType(() => WorldFact.schema)),
    _list('private_notes', _text),
    _list('memories', ModelType(() => Memory.schema)),
    _list('update_history', ModelType(() => NpcStateUpdateProposal.schema)),
  ]);

  String get characterId => json['character_id'] as String;
  Map<String, double> get emotions => _numbers('emotions');
  List<String> get goals => _texts('goals');
  List<String> get knowledge => _texts('knowledge');
  Map<String, double> get relationships => _numbers('relationships');
  List<Relationship> get relationshipRecords =>
      _models('relationship_records', Relationship.raw);
  List<WorldFact> get worldFacts => _models('world_facts', WorldFact.raw);
  List<String> get privateNotes => _texts('private_notes');
  List<Memory> get memories => _models('memories', Memory.raw);
  List<NpcStateUpdateProposal> get updateHistory =>
      _models('update_history', NpcStateUpdateProposal.raw);
}

class BeatTransition extends EngineModel {
  const BeatTransition.raw(super.json);
  factory BeatTransition.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => BeatTransition.raw(schema.validate(input, env));

  static final schema = Schema('BeatTransition', [
    _required('from_status', const EnumType(BeatStatus.values)),
    _required('to_status', const EnumType(BeatStatus.values)),
    _required('source', _source),
    _required('reason', _reason),
    _optional('outline_version', const IntType(ge: 1), 1),
    _now('created_at'),
    _nullable('related_beat_id', _uuid),
  ]);

  String get fromStatus => json['from_status'] as String;
  String get toStatus => json['to_status'] as String;
  String get source => json['source'] as String;
  String get reason => json['reason'] as String;
  int get outlineVersion => json['outline_version'] as int;
  String get createdAt => json['created_at'] as String;
  String? get relatedBeatId => json['related_beat_id'] as String?;
}

class PossibleOutcome extends EngineModel {
  const PossibleOutcome.raw(super.json);
  factory PossibleOutcome.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => PossibleOutcome.raw(schema.validate(input, env));

  static final schema = Schema('PossibleOutcome', [
    _required('label', _title),
    _optional('player_summary', _text, ''),
    _optional('director_notes', _text, ''),
  ]);

  String get label => json['label'] as String;
  String get playerSummary => json['player_summary'] as String;
  String get directorNotes => json['director_notes'] as String;
}

class Beat extends EngineModel {
  const Beat.raw(super.json);
  factory Beat.validate(Object? input, [EngineEnv env = const EngineEnv()]) =>
      Beat.raw(schema.validate(input, env));

  static final schema = Schema('Beat', [
    _newId(),
    _schemaVersion(),
    _required('title', _title),
    _required('objective', _someText),
    _optional('status', const EnumType(BeatStatus.values), BeatStatus.planned),
    _optional('player_summary', _text, ''),
    _optional('director_notes', _text, ''),
    _list('possible_outcomes', ModelType(() => PossibleOutcome.schema)),
    _nullable('parent_beat_id', _uuid),
    _list('transition_history', ModelType(() => BeatTransition.schema)),
    _nullable('revision_reason', _text),
  ]);

  Beat copyWith(Map<String, dynamic> changes) =>
      Beat.raw(schema.updated(json, changes));

  String get id => json['id'] as String;
  int get schemaVersion => json['schema_version'] as int;
  String get title => json['title'] as String;
  String get objective => json['objective'] as String;
  String get status => json['status'] as String;
  String get playerSummary => json['player_summary'] as String;
  String get directorNotes => json['director_notes'] as String;
  List<PossibleOutcome> get possibleOutcomes =>
      _models('possible_outcomes', PossibleOutcome.raw);
  String? get parentBeatId => json['parent_beat_id'] as String?;
  List<BeatTransition> get transitionHistory =>
      _models('transition_history', BeatTransition.raw);
  String? get revisionReason => json['revision_reason'] as String?;
}

class Scene extends EngineModel {
  const Scene.raw(super.json);
  factory Scene.validate(Object? input, [EngineEnv env = const EngineEnv()]) =>
      Scene.raw(schema.validate(input, env));

  static final schema = Schema(
    'Scene',
    [
      _newId(),
      _schemaVersion(),
      _required('title', _title),
      _nullable('location_id', _ref),
      _optional('objective', _text, ''),
      _list('beat_ids', _uuid),
      _nullable('active_beat_id', _uuid),
      _optional('director_notes', _text, ''),
      _list('possible_outcomes', ModelType(() => PossibleOutcome.schema)),
    ],
    checks: const ['validate_scene_references'],
    after: (value) {
      final beats = value['beat_ids'] as List;
      if (beats.length != beats.toSet().length) {
        return 'scene beat_ids must be unique';
      }
      final active = value['active_beat_id'];
      return active != null && !beats.contains(active)
          ? 'active_beat_id must reference a scene beat'
          : null;
    },
  );

  String get id => json['id'] as String;
  int get schemaVersion => json['schema_version'] as int;
  String get title => json['title'] as String;
  String? get locationId => json['location_id'] as String?;
  String get objective => json['objective'] as String;
  List<String> get beatIds => _texts('beat_ids');
  String? get activeBeatId => json['active_beat_id'] as String?;
  String get directorNotes => json['director_notes'] as String;
  List<PossibleOutcome> get possibleOutcomes =>
      _models('possible_outcomes', PossibleOutcome.raw);
}

class Act extends EngineModel {
  const Act.raw(super.json);
  factory Act.validate(Object? input, [EngineEnv env = const EngineEnv()]) =>
      Act.raw(schema.validate(input, env));

  static final schema = Schema(
    'Act',
    [
      _newId(),
      _schemaVersion(),
      _required('title', _title),
      _optional('purpose', _text, ''),
      _list('scene_ids', _uuid),
    ],
    checks: const ['validate_act_references'],
    after: (value) {
      final scenes = value['scene_ids'] as List;
      return scenes.length != scenes.toSet().length
          ? 'act scene_ids must be unique'
          : null;
    },
  );

  String get id => json['id'] as String;
  int get schemaVersion => json['schema_version'] as int;
  String get title => json['title'] as String;
  String get purpose => json['purpose'] as String;
  List<String> get sceneIds => _texts('scene_ids');
}

class OutlineChange extends EngineModel {
  const OutlineChange.raw(super.json);
  factory OutlineChange.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => OutlineChange.raw(schema.validate(input, env));

  static final schema = Schema('OutlineChange', [
    _required('source', _source),
    _required('reason', _reason),
    _required('version', const IntType(ge: 1)),
    _now('created_at'),
  ]);

  String get source => json['source'] as String;
  String get reason => json['reason'] as String;
  int get version => json['version'] as int;
  String get createdAt => json['created_at'] as String;
}

class PacingSuggestion extends EngineModel {
  const PacingSuggestion.raw(super.json);
  factory PacingSuggestion.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => PacingSuggestion.raw(schema.validate(input, env));

  static final schema = Schema('PacingSuggestion', [
    _required('message', const StrType(min: 1, max: 1000)),
    _nullable('scene_id', _uuid),
    _nullable('beat_id', _uuid),
    _optional('dismissible', _flag, true),
    _optional('generated', _flag, true),
  ]);

  String get message => json['message'] as String;
  String? get sceneId => json['scene_id'] as String?;
  String? get beatId => json['beat_id'] as String?;
  bool get dismissible => json['dismissible'] as bool;
  bool get generated => json['generated'] as bool;
}

List<Field> _outlineParameters() => [
  _required('mode', const EnumType(OutlineMode.values)),
  _required('brief', const StrType(min: 1, max: 10000)),
  _optional('act_count', const IntType(ge: 1, le: maxOutlineActs), 1),
  _optional('scenes_per_act', const IntType(ge: 1, le: 8), 2),
  _optional('beats_per_scene', const IntType(ge: 1, le: 12), 3),
  _list('constraints', _text),
];

/// How an outline should be generated.
class OutlineParameters extends EngineModel {
  const OutlineParameters.raw(super.json);
  factory OutlineParameters.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => OutlineParameters.raw(schema.validate(input, env));

  static final schema = Schema('OutlineParameters', _outlineParameters());

  String get mode => json['mode'] as String;
  String get brief => json['brief'] as String;
  int get actCount => json['act_count'] as int;
  int get scenesPerAct => json['scenes_per_act'] as int;
  int get beatsPerScene => json['beats_per_scene'] as int;
  List<String> get constraints => _texts('constraints');
}

class OutlineRequest extends OutlineParameters {
  const OutlineRequest.raw(super.json) : super.raw();
  factory OutlineRequest.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => OutlineRequest.raw(schema.validate(input, env));

  static final schema = Schema('OutlineRequest', [
    ..._outlineParameters(),
    _nullable('campaign_id', _ref),
  ]);

  OutlineRequest copyWith(Map<String, dynamic> changes) =>
      OutlineRequest.raw(schema.updated(json, changes));

  String? get campaignId => json['campaign_id'] as String?;
}

class OutlineDraft extends EngineModel {
  const OutlineDraft.raw(super.json);
  factory OutlineDraft.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => OutlineDraft.raw(schema.validate(input, env));

  static const _count = IntType(ge: 1);
  static final schema = Schema(
    'OutlineDraft',
    [
      _schemaVersion(),
      _required('campaign_id', _ref),
      _optional('version', _count, 1),
      _nullable('previous_version', _count),
      _required('mode', const EnumType(OutlineMode.values)),
      _required('brief', _text),
      _required('acts', ListType(ModelType(() => Act.schema), min: 1)),
      _required('scenes', ListType(ModelType(() => Scene.schema), min: 1)),
      _required('beats', ListType(ModelType(() => Beat.schema), min: 1)),
      _list('generation_notes', _text),
      _optional(
        'review_status',
        const EnumType(OutlineReviewStatus.values),
        OutlineReviewStatus.draft,
      ),
      _list('change_history', ModelType(() => OutlineChange.schema)),
    ],
    checks: const ['validate_hierarchy_and_version'],
    after: _checkOutline,
  );

  static String? _checkOutline(Map<String, dynamic> value) {
    final version = value['version'] as int;
    final previous = value['previous_version'] as int?;
    if (version == 1 && previous != null) {
      return 'version 1 cannot have a previous_version';
    }
    if (version > 1 && previous != version - 1) {
      return 'outline versions must link to the immediately previous version';
    }
    List<Map> items(String key) => (value[key] as List).cast<Map>();
    Set<Object?> ids(String key) => {for (final item in items(key)) item['id']};
    final acts = ids('acts');
    final scenes = ids('scenes');
    final beats = ids('beats');
    if (acts.length != items('acts').length ||
        scenes.length != items('scenes').length ||
        beats.length != items('beats').length) {
      return 'outline IDs must be unique';
    }
    if (items('acts')
        .any((act) => !scenes.containsAll(act['scene_ids'] as List))) {
      return 'act references a missing scene';
    }
    if (items('scenes')
        .any((scene) => !beats.containsAll(scene['beat_ids'] as List))) {
      return 'scene references a missing beat';
    }
    for (final beat in items('beats')) {
      final parent = beat['parent_beat_id'];
      if (parent != null && !beats.contains(parent)) {
        return 'beat parent_beat_id must reference a beat in the outline';
      }
      if (parent == beat['id']) return 'beat cannot be its own parent';
    }
    return null;
  }

  OutlineDraft copyWith(Map<String, dynamic> changes) =>
      OutlineDraft.raw(schema.updated(json, changes));

  /// A copy with [changes] applied and the change recorded in its history.
  ///
  /// The recorded change carries the copy's version, so a change that sets
  /// `version` is recorded against the new version.
  OutlineDraft withChange({
    required String source,
    required String reason,
    Map<String, dynamic> changes = const {},
    EngineEnv env = const EngineEnv(),
  }) {
    final updated = copyWith(changes);
    final change = OutlineChange.validate({
      'source': source,
      'reason': reason,
      'version': updated.json['version'],
    }, env);
    return updated.copyWith({
      'change_history': [
        ...updated.json['change_history'] as List,
        change.json,
      ],
    });
  }

  int get schemaVersion => json['schema_version'] as int;
  String get campaignId => json['campaign_id'] as String;
  int get version => json['version'] as int;
  int? get previousVersion => json['previous_version'] as int?;
  String get mode => json['mode'] as String;
  String get brief => json['brief'] as String;
  List<Act> get acts => _models('acts', Act.raw);
  List<Scene> get scenes => _models('scenes', Scene.raw);
  List<Beat> get beats => _models('beats', Beat.raw);
  List<String> get generationNotes => _texts('generation_notes');
  String get reviewStatus => json['review_status'] as String;
  List<OutlineChange> get changeHistory =>
      _models('change_history', OutlineChange.raw);
}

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

/// Every schema, by the backend's name for the model.
final Map<String, Schema> engineSchemas = {
  for (final schema in [
    PromptLayer.schema,
    ModelSettings.schema,
    CampaignPromptSettings.schema,
    AbilityScores.schema,
    Provenance.schema,
    MechanicalChangeRecord.schema,
    MechanicalState.schema,
    Character.schema,
    Memory.schema,
    NpcStateUpdates.schema,
    Relationship.schema,
    WorldFact.schema,
    NpcStateUpdateProposal.schema,
    NpcState.schema,
    BeatTransition.schema,
    PossibleOutcome.schema,
    Beat.schema,
    Scene.schema,
    Act.schema,
    OutlineChange.schema,
    PacingSuggestion.schema,
    OutlineParameters.schema,
    OutlineRequest.schema,
    OutlineDraft.schema,
    Campaign.schema,
    RollBreakdown.schema,
    NarrativeCheckRequest.schema,
    RuleCheckResult.schema,
    TurnProposal.schema,
    TurnOutcome.schema,
    JournalEntry.schema,
    SessionRecap.schema,
    Turn.schema,
  ])
    schema.name: schema,
};
