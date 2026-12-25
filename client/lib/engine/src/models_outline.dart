// Beat, scene, act and outline models.
// Part of models.dart.

part of 'models.dart';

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

/// Which way a relationship has to move for a beat to be finished (#1185).
abstract final class BeatDirection {
  static const warmer = 'warmer';
  static const colder = 'colder';
  static const either = 'either';

  static const values = [warmer, colder, either];
}

class Beat extends EngineModel {
  const Beat.raw(super.json);
  factory Beat.validate(Object? input, [EngineEnv env = const EngineEnv()]) =>
      Beat.raw(schema.validate(input, env));

  static final schema = Schema(
    'Beat',
    [
      _newId(),
      _schemaVersion(),
      _required('title', _title),
      _required('objective', _someText),
      _optional(
        'status',
        const EnumType(BeatStatus.values),
        BeatStatus.planned,
      ),
      _optional('player_summary', _text, ''),
      _optional('director_notes', _text, ''),
      _list('possible_outcomes', ModelType(() => PossibleOutcome.schema)),
      _nullable('parent_beat_id', _uuid),
      _list('transition_history', ModelType(() => BeatTransition.schema)),
      _nullable('revision_reason', _text),
      _nullable('relationship_direction', const EnumType(BeatDirection.values)),
    ],
    omittedWhenNull: const {'relationship_direction'},
  );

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

  /// A [BeatDirection], or null on a beat planned without one.
  String? get relationshipDirection =>
      json['relationship_direction'] as String?;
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
