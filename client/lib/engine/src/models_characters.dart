// Mechanical state, characters, memories and NPC models.
// Part of models.dart.

part of 'models.dart';

/// When a [HeldBonus] ends, if it is not used first.
abstract final class BonusEnd {
  /// After an hour: a short or long rest ends it too.
  static const hour = 'hour';
}

/// A die a character holds from someone else, to add to a d20 roll (#1086),
/// such as Bardic Inspiration. Device only.
class HeldBonus extends EngineModel {
  const HeldBonus.raw(super.json);
  factory HeldBonus.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => HeldBonus.raw(schema.validate(input, env));

  static final schema = Schema('HeldBonus', [
    _required('source', const StrType(min: 1, max: 100)),
    _required('die', const IntType(ge: 2, le: 20)),
    _required('from', _someText),
    _required('ends', const StrType(min: 1, max: 50)),
  ]);

  /// What gives it, such as `Bardic Inspiration`.
  String get source => json['source'] as String;

  /// The size of the die.
  int get die => json['die'] as int;

  /// The name of who gave it.
  String get from => json['from'] as String;

  /// One of [BonusEnd].
  String get ends => json['ends'] as String;

  /// Such as `a Bardic Inspiration d6 from Ari`.
  String get words => 'a $source d$die from $from';
}

/// How long a condition on a character lasts and what ends it (#1123).
class ConditionTimer extends EngineModel {
  const ConditionTimer.raw(super.json);

  static final schema = Schema(
    'ConditionTimer',
    [
      _required('condition', _someText),
      _nullable('from', _someText),
      _nullable('save', _someText),
      _nullable('dc', const IntType(ge: 1, le: 40)),
      _nullable('repeats', const BoolType()),
      // The story minute it ends at.
      _nullable('until', IntType(ge: 0)),
      // The turns it has left.
      _nullable('turns', IntType(ge: 0)),
      // The turn that put it on.
      _nullable('since', _someText),
      // What Mage Armor adds to the armor class (#1134).
      _nullable('ac', IntType(ge: 0)),
      // Whether damage ends it, as it does Charm Person's (#1134).
      _nullable('ends_on_harm', const BoolType()),
      // What a failed repeat save puts in the condition's place (#1134).
      _nullable('then', _someText),
    ],
    omittedWhenNull: const {
      'ac',
      'ends_on_harm',
      'then',
      'from',
      'save',
      'dc',
      'repeats',
      'until',
      'turns',
      'since',
    },
  );

  String get condition => json['condition'] as String;

  int? get armorBonus => json['ac'] as int?;

  bool get endsOnHarm => json['ends_on_harm'] == true;

  String? get then => json['then'] as String?;

  /// Who or what caused it, by name.
  String? get from => json['from'] as String?;

  /// The ability of the save that put it on.
  String? get save => json['save'] as String?;
  int? get dc => json['dc'] as int?;

  /// Whether a new save each turn can end it.
  bool get repeats => json['repeats'] == true;
  int? get until => json['until'] as int?;
  int? get turns => json['turns'] as int?;
  String? get since => json['since'] as String?;
}

/// The spell a character concentrates on (#1134).
class Concentration extends EngineModel {
  const Concentration.raw(super.json);

  static final schema = Schema(
    'Concentration',
    [
      _required('spell', _someText),
      // The turn it was cast.
      _nullable('since', _someText),
      // The story minute it ends at.
      _nullable('until', const IntType(ge: 0)),
      // The turns it has left.
      _nullable('turns', const IntType(ge: 0)),
      // Whether the engine rolled its targets' saves and keeps who it holds.
      _nullable('rolled', _flag),
      // The level of the slot it was cast with.
      _nullable('level', const IntType(ge: 1, le: 9)),
    ],
    omittedWhenNull: const {'since', 'until', 'turns', 'rolled', 'level'},
  );

  String get spell => json['spell'] as String;
  String? get since => json['since'] as String?;
  int? get until => json['until'] as int?;
  int? get turns => json['turns'] as int?;
  bool get rolled => json['rolled'] == true;
  int? get level => json['level'] as int?;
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
      // What a cast member is doing and pursuing (#923), device only: null
      // until the story sets them. The primary NPC's are in its NPC state
      // (#836).
      _nullable('current_activity', _activity),
      _nullable('pursuit', _activity),
      // The dice others have given the character (#1086), device only: null
      // unless they hold one.
      _nullable('held_bonuses', ListType(ModelType(() => HeldBonus.schema))),
      // Temporary hit points (#1133), device only: null when there are none.
      _nullable('temporary_hit_points', _count),
      // What the story had the character put on or take off, by name, device
      // only: null until it does. The sheet says what they start with.
      _nullable('gear_worn', const MapType(BoolType())),
      // How long conditions last (#1123), device only: null when none is
      // timed.
      _nullable(
        'condition_timers',
        ListType(ModelType(() => ConditionTimer.schema)),
      ),
      // The spell the character concentrates on (#1134), device only: null
      // when there is none.
      _nullable('concentration', ModelType(() => Concentration.schema)),
      // The magic items attuned to, by name, and the charges spent of those
      // that have them (#1135), device only: null when there are none.
      _nullable('attuned', const ListType(StrType())),
      _nullable('charges_spent', const MapType(_count)),
      // When the last long rest ended, in minutes of the story (#1125),
      // device only: null before the first.
      _nullable('long_rest_ended', _count),
      // When the character died, in minutes of the story, and the turns
      // since (#1126), device only: null while they live.
      _nullable('died_at', _count),
      _nullable('dead_turns', _count),
      // What Raise Dead still takes from each d20 roll (#1331), device
      // only: null when nothing.
      _nullable('revival_penalty', _count),
    ],
    omittedWhenNull: const {
      'death_save_successes',
      'death_save_failures',
      'resources_spent',
      'hit_dice_spent',
      'experience_points',
      'current_activity',
      'pursuit',
      'held_bonuses',
      'temporary_hit_points',
      'gear_worn',
      'condition_timers',
      'concentration',
      'attuned',
      'charges_spent',
      'long_rest_ended',
      'died_at',
      'dead_turns',
      'revival_penalty',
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

  /// What a cast member is doing now and pursuing (#923): '' when unset.
  String get currentActivity => json['current_activity'] as String? ?? '';
  String get pursuit => json['pursuit'] as String? ?? '';

  /// The dice the character holds from others (#1086).
  List<HeldBonus> get heldBonuses => json['held_bonuses'] == null
      ? const []
      : _models('held_bonuses', HeldBonus.raw);

  /// What the story had the character put on (true) or take off (false), by
  /// `gearKey`, the latest last.
  Map<String, bool> get gearWorn =>
      (json['gear_worn'] as Map?)?.cast<String, bool>() ?? const {};

  /// How long each timed condition lasts (#1123).
  List<ConditionTimer> get conditionTimers => json['condition_timers'] == null
      ? const []
      : _models('condition_timers', ConditionTimer.raw);

  /// The spell the character concentrates on (#1134), or null.
  List<String> get attuned =>
      (json['attuned'] as List?)?.cast<String>() ?? const [];

  Map<String, int> get chargesSpent =>
      (json['charges_spent'] as Map?)?.cast<String, int>() ?? const {};

  Concentration? get concentration =>
      _maybe('concentration', Concentration.raw);

  /// What Raise Dead still takes from each d20 roll (#1331).
  int get revivalPenalty => json['revival_penalty'] as int? ?? 0;

  /// When the last long rest ended, in minutes of the story (#1125).
  int? get longRestEnded => json['long_rest_ended'] as int?;

  /// When the character died, in minutes of the story, and the turns since
  /// (#1126).
  int? get diedAt => json['died_at'] as int?;
  int? get deadTurns => json['dead_turns'] as int?;

  /// The hit points that damage takes first (#1133); 0 when there are none.
  int get temporaryHitPoints => json['temporary_hit_points'] as int? ?? 0;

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

  static final _diceTerm = RegExp(r'(\d+)\s*d\s*(\d+)', caseSensitive: false);
  static final _dice = RegExp(
    r'^\s*\d+\s*d\s*\d+(\s*\+\s*\d+\s*d\s*\d+)*\s*$',
    caseSensitive: false,
  );

  /// The hit dice [hitDice] gives by die size, largest die first, such as
  /// `{10: 3, 6: 2}` for `3d10+2d6` (ADR-021 point 7); terms of one size are
  /// added. Empty when [hitDice] is not in that form.
  Map<int, int> get hitDiceBySize {
    final text = hitDice ?? '';
    if (!_dice.hasMatch(text)) return const {};
    final counts = <int, int>{};
    for (final match in _diceTerm.allMatches(text)) {
      final size = int.parse(match.group(2)!);
      counts[size] = (counts[size] ?? 0) + int.parse(match.group(1)!);
    }
    final sizes = counts.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final size in sizes) size: counts[size]!};
  }

  /// The hit dice spent by size. A one-size character keeps one count
  /// ([hitDiceSpent]); with several sizes each size's count is
  /// `hit_dice_d<size>` in `resources_spent` (ADR-021 point 7).
  Map<int, int> get hitDiceSpentBySize {
    final sizes = hitDiceBySize;
    if (sizes.length == 1) return {sizes.keys.first: hitDiceSpent};
    final spent = resourcesSpent;
    return {
      for (final size in sizes.keys) size: spent['$hitDiceKeyPrefix$size'] ?? 0,
    };
  }

  /// The hit dice left by size, never below 0, in the order of
  /// [hitDiceBySize].
  Map<int, int> get hitDiceRemainingBySize {
    final spent = hitDiceSpentBySize;
    return {
      for (final MapEntry(:key, :value) in hitDiceBySize.entries)
        key: value - (spent[key] ?? 0) < 0 ? 0 : value - (spent[key] ?? 0),
    };
  }

  /// How many hit dice [hitDice] gives, such as 3 for `3d8` and 5 for
  /// `3d10+2d6`; null when it is not in that form.
  int? get hitDiceTotal {
    final sizes = hitDiceBySize;
    return sizes.isEmpty ? null : sizes.values.fold<int>(0, (a, b) => a + b);
  }

  /// The size of each hit die, such as 8 for `3d8`; the largest size for
  /// several, such as 10 for `3d10+2d6`; null as for [hitDiceTotal].
  int? get hitDieSize {
    final sizes = hitDiceBySize;
    return sizes.isEmpty ? null : sizes.keys.first;
  }

  /// The hit dice left to spend, of every size; null as for [hitDiceTotal].
  int? get hitDiceRemaining => switch (hitDiceTotal) {
    null => null,
    _ => hitDiceRemainingBySize.values.fold<int>(0, (a, b) => a + b),
  };
}

/// The prefix of the `resources` and `resources_spent` keys that hold hit
/// dice by size when a character has more than one size: `hit_dice_d10`
/// (ADR-021 point 7).
const hitDiceKeyPrefix = 'hit_dice_d';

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
/// model it may send. `memory` is not offered (#600): an NPC's memory is a
/// campaign fact, proposed as a `memory` proposal. It is still accepted, as
/// an alias the engine records as such a fact (see `isNpcMemoryAlias`).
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
      // What the NPC is doing and pursuing (#836), device only: an empty
      // string clears the field.
      _nullable('current_activity', _activity),
      _nullable('pursuit', _activity),
    ],
    omittedWhenNull: const {'current_activity', 'pursuit'},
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
  String? get currentActivity => json['current_activity'] as String?;
  String? get pursuit => json['pursuit'] as String?;
}

/// The longest `current_activity` or `pursuit` line (#836), so the campaign
/// row stays bounded.
const maxNpcActivityLength = 200;

const _activity = StrType(max: maxNpcActivityLength);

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
  static final schema = Schema(
    'NPCState',
    [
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
      // What the NPC is doing now, and what they are pursuing in this scene
      // (#836), device only: null until the story sets one.
      _nullable('current_activity', _activity),
      _nullable('pursuit', _activity),
    ],
    omittedWhenNull: const {'current_activity', 'pursuit'},
  );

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

  /// What the NPC is doing now, or null (#836).
  String? get currentActivity => json['current_activity'] as String?;

  /// What the NPC is trying to get or protect in this scene, or null (#836).
  String? get pursuit => json['pursuit'] as String?;
  List<NpcStateUpdateProposal> get updateHistory =>
      _models('update_history', NpcStateUpdateProposal.raw);
}
