// Prompt layers, settings and provenance models.
// Part of models.dart.

part of 'models.dart';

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
