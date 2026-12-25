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

// Split by area; the parts share this library's private names.
part 'models_vocabulary.dart';
part 'models_settings.dart';
part 'models_characters.dart';
part 'models_outline.dart';
part 'models_campaign.dart';

const schemaVersion = 1;

/// The longest player action a turn accepts.
const playerInputMaxLength = 10000;
const journalTitleMaxLength = 200;
const journalSummaryMaxLength = 2000;

/// The most acts an outline request may ask for (#410). Outlines saved
/// with more still load and play: `OutlineDraft` has no upper limit.
const maxOutlineActs = 3;

/// The model settings used when neither the campaign nor the app sets them.
/// DeepSeek V4.1 Flash since 2026-12-25, the owner's choice (#1164), after
/// it played full campaigns in the #1141 playtest. Claude Haiku 5.5 before,
/// and gpt-4o-mini until 2026-12-11.
const defaultModel = 'deepseek/deepseek-v4.1-flash-1214';
const defaultTemperature = 0.7;
const defaultMaxOutputTokens = 2048;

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
