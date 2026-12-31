/// A fifth edition character sheet built from the SRD 5.2.1 (#406).
///
/// A [CharacterSheet] holds a player's choices (class, level, species,
/// background, ability scores, skills, equipment and spells) and the
/// derived values they chose to override, with a record of each override.
/// It is kept on the character card at `extensions.character_sheet`
/// ([characterSheetKey]). The values derived from it (`sheet_derivation.dart`)
/// are written into the card's ordinary `mechanical` state, so code that
/// knows nothing of sheets sees an ordinary character.
///
/// The backend has no counterpart (ADR-009, ADR-012), so this has no parity
/// fixtures and its schemas are not in `engineSchemas`.
library;

import 'ability_generation.dart';
import 'engine_rules.dart';
import 'feats.dart';
import 'history_cap.dart';
import 'models.dart';
import 'schema.dart';
import 'srd_rules.dart';

/// Where a card keeps its sheet, under `extensions`.
const characterSheetKey = 'character_sheet';

/// The ruleset every sheet names.
const characterSheetRuleset = srdRuleset;

/// How a sheet's base ability scores were made.
abstract final class AbilityMethod {
  static const standardArray = 'standard_array';
  static const pointBuy = 'point_buy';

  /// 4d6, dropping the lowest die, once per ability.
  static const rolled = 'rolled';
  static const manual = 'manual';
  static const values = [standardArray, pointBuy, rolled, manual];
}

/// Derived values a player may override. A save (`saving_throws.<ability>`)
/// and a skill (`skills.<skill key>`) may be overridden too.
const overridableStats = [
  'armor_class',
  'hit_points_maximum',
  'speed',
  'spell_save_dc',
  'spell_attack_bonus',
];

final _skillPath = RegExp(r'^skills\.[a-z]+(?:-[a-z]+)*$');

/// Whether [stat] names a value a sheet may override.
bool isOverridableStat(String stat) =>
    overridableStats.contains(stat) ||
    (stat.startsWith('saving_throws.') &&
        abilityKeys.contains(stat.substring('saving_throws.'.length))) ||
    _skillPath.hasMatch(stat);

/// Whether [bonuses] has the shape background bonuses take: +2 and +1, or
/// +1 three times, on different abilities.
bool isBonusShape(Map<String, int> bonuses) {
  final values = bonuses.values.where((v) => v != 0).toList()..sort();
  final shape = values.join(',');
  return shape == '1,2' || shape == '1,1,1';
}

Field _nullable(String name, FieldType type) =>
    Field(name, type.nullable, orElse: (_) => null);
Field _list(String name, FieldType item) =>
    Field(name, ListType(item), orElse: (_) => <dynamic>[]);
Field _map(String name, FieldType value) =>
    Field(name, MapType(value), orElse: (_) => <String, dynamic>{});

/// One thing a sheet's character carries. [item] is the SRD item key, or
/// null for something the data has no item for.
class SheetItem extends EngineModel {
  const SheetItem.raw(super.json);
  factory SheetItem.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => SheetItem.raw(schema.validate(input, env));

  static final schema = Schema('SheetItem', [
    _nullable('item', const StrType(min: 1, max: 100)),
    Field('name', const StrType(min: 1, max: 200)),
    Field('quantity', const IntType(ge: 1), orElse: (_) => 1),
    Field('equipped', const BoolType(), orElse: (_) => false),
  ]);

  String? get item => json['item'] as String?;
  String get name => json['name'] as String;
  int get quantity => json['quantity'] as int;
  bool get equipped => json['equipped'] as bool;
}

/// A spell a sheet's character has: a cantrip, or a prepared spell.
class SheetSpell extends EngineModel {
  const SheetSpell.raw(super.json);
  factory SheetSpell.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => SheetSpell.raw(schema.validate(input, env));

  static final schema = Schema('SheetSpell', [
    Field('spell', const StrType(min: 1, max: 100)),
    Field('prepared', const BoolType(), orElse: (_) => true),
  ]);

  String get spell => json['spell'] as String;
  bool get prepared => json['prepared'] as bool;
}

/// What was chosen for Magic Initiate (#1364, SRD 5.2.1 `feats.md`): the
/// class list, the casting ability, two cantrips and a level 1 spell.
class SheetInitiate extends EngineModel {
  const SheetInitiate.raw(super.json);

  static final schema = Schema('SheetInitiate', [
    Field('list', const StrType(max: 20)),
    Field('ability', const StrType(max: 20)),
    Field('cantrips', const ListType(StrType())),
    Field('spell', const StrType(max: 100)),
  ]);

  String get list => json['list'] as String;
  String get ability => json['ability'] as String;
  List<String> get cantrips => (json['cantrips'] as List).cast<String>();

  /// The level 1 spell, or empty before one is chosen.
  String get spell => json['spell'] as String;
}

/// A record of one override: the derived value, the value set (null when
/// the override was removed), who set it, why and when.
class SheetOverride extends EngineModel {
  const SheetOverride.raw(super.json);
  factory SheetOverride.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => SheetOverride.raw(schema.validate(input, env));

  static final schema = Schema('SheetOverride', [
    Field('stat', const StrType(min: 1, max: 60)),
    _nullable('derived', const IntType()),
    _nullable('value', const IntType()),
    Field('source', const StrType(min: 1, max: 100), orElse: (_) => 'player'),
    Field('reason', const StrType(max: 2000), orElse: (_) => ''),
    Field('created_at', const TimeType(), orElse: (env) => env.now()),
  ]);

  String get stat => json['stat'] as String;
  int? get derived => json['derived'] as int?;
  int? get value => json['value'] as int?;
  String get source => json['source'] as String;
  String get reason => json['reason'] as String;
  String get createdAt => json['created_at'] as String;
}

const _key = StrType(min: 1, max: 50);

/// One class of a multiclass sheet: its key, its subclass key (from level 3,
/// none below) and the levels taken in it (ADR-021 point 1).
class SheetClass extends EngineModel {
  const SheetClass.raw(super.json);
  factory SheetClass.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => SheetClass.raw(schema.validate(input, env));

  static final schema = Schema(
    'SheetClass',
    [
      Field('class', _key),
      _nullable('subclass', const StrType(max: 50)),
      Field('level', const IntType(ge: 1, le: 20)),
    ],
    after: (value) =>
        _subclassProblem(value['level'] as int, value['subclass'] as String?),
  );

  String get classKey => json['class'] as String;
  String? get subclass => json['subclass'] as String?;
  int get level => json['level'] as int;
}

/// The subclass rule for one class: from level 3 it has one, below it none.
String? _subclassProblem(int level, String? subclass) {
  final hasSubclass = subclass != null && subclass.isNotEmpty;
  if (level >= 3 && !hasSubclass) {
    return 'a character of level 3 or higher has a subclass';
  }
  if (level < 3 && hasSubclass) {
    return 'a character below level 3 has no subclass';
  }
  return null;
}

/// The most levels a character has in all classes together.
const maxSheetLevel = 20;

/// One feat taken: its key, and what was picked for it (#1136).
class SheetFeat extends EngineModel {
  const SheetFeat.raw(super.json);

  static final schema = Schema(
    'SheetFeat',
    [
      Field('feat', _key),
      _nullable('ability', _key),
      _nullable('skills', const ListType(_key)),
      _nullable('tools', const ListType(_key)),
    ],
    omittedWhenNull: const {'ability', 'skills', 'tools'},
  );

  String get feat => json['feat'] as String;

  /// The ability the feat raises by 1, if it raises one.
  String? get ability => json['ability'] as String?;

  /// The skills it gives, if it gives any.
  List<String> get skills =>
      ((json['skills'] as List?) ?? const []).cast<String>();

  /// The tools it gives in place of skills (#1364), by their item keys.
  List<String> get tools =>
      ((json['tools'] as List?) ?? const []).cast<String>();
}

/// Where [CharacterSheet.hitRolls] keeps the roll for [level] of [classKey].
String hitRollKey(String classKey, int level) => '$classKey:$level';

class CharacterSheet extends EngineModel {
  const CharacterSheet.raw(super.json);
  factory CharacterSheet.validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) => CharacterSheet.raw(schema.validate(input, env));

  static final schema = Schema(
    'CharacterSheet',
    [
      Field('schema_version', const IntType(), orElse: (_) => 1),
      Field('ruleset', const EnumType([characterSheetRuleset])),
      // One class: `class`, `subclass` and `level`, as before multiclassing.
      // Two or more: `classes` instead, with schema_version 2 (ADR-021).
      _nullable('class', _key),
      _nullable('subclass', const StrType(max: 50)),
      _nullable('level', const IntType(ge: 1, le: maxSheetLevel)),
      _nullable('classes', ListType(ModelType(() => SheetClass.schema))),
      // The class the player last took a level in (#873), so a level-up
      // offers it first. Only a multiclass sheet has one.
      _nullable('last_levelled_class', _key),
      Field('species', _key),
      Field('species_detail', const StrType(max: 100), orElse: (_) => ''),
      Field('background', _key),
      Field('ability_method', const EnumType(AbilityMethod.values)),
      Field('base_scores', ModelType(() => AbilityScores.schema)),
      _list('rolled_sets', const ListType(IntType(ge: 1, le: 6))),
      _map('background_bonuses', const IntType(ge: 0, le: 2)),
      // The species' ability score increases (SRD 5.1 species only): its
      // fixed ones and the player's picks. Absent for an SRD 5.2.1
      // species, so such a sheet is stored as before.
      _nullable('species_bonuses', const MapType(IntType(ge: 0, le: 2))),
      _map('improvements', const IntType(ge: 0, le: 20)),
      // Feats taken in place of an Ability Score Improvement (#1136). Absent
      // with none, so such a sheet is stored as before.
      _nullable('feats', ListType(ModelType(() => SheetFeat.schema))),
      // Hit die rolls taken in place of the average, by `class:level`
      // (#1136). Absent with none.
      _nullable('hit_rolls', const MapType(IntType(ge: 1, le: 12))),
      // The Fighting Style feats chosen (#1348). Absent with none.
      _nullable('fighting_styles', const ListType(StrType())),
      // The weapons whose mastery is used (#1348). Absent with none.
      _nullable('weapon_masteries', const ListType(StrType())),
      // Magic Initiate's choices (#1364). Absent with none.
      _nullable('magic_initiate', ModelType(() => SheetInitiate.schema)),
      _list('skill_proficiencies', _key),
      _list('saving_throw_proficiencies', _key),
      _nullable('class_equipment', const StrType(max: 5)),
      _nullable('background_equipment', const StrType(max: 5)),
      _list('equipment', ModelType(() => SheetItem.schema)),
      Field('gold', const IntType(ge: 0), orElse: (_) => 0),
      // Coins below gold (#1470). Absent with none, so such a sheet is
      // stored as before.
      _nullable('silver', const IntType(ge: 0)),
      _nullable('copper', const IntType(ge: 0)),
      _list('spells', ModelType(() => SheetSpell.schema)),
      _list('other_proficiencies', const StrType(min: 1, max: 200)),
      _map('overrides', const IntType()),
      _list('override_history', ModelType(() => SheetOverride.schema)),
    ],
    omittedWhenNull: const {
      'class',
      'level',
      'classes',
      'last_levelled_class',
      'species_bonuses',
      'feats',
      'hit_rolls',
      'fighting_styles',
      'weapon_masteries',
      'magic_initiate',
      'silver',
      'copper',
    },
    after: (value) {
      final classes = value['classes'] as List?;
      if (classes != null) {
        if (classes.isEmpty) return 'a sheet has at least one class';
        if (value['class'] != null || value['level'] != null) {
          return 'a sheet gives class and level, or a list of classes, '
              'not both';
        }
        final seen = <String>{};
        var total = 0;
        for (final entry in classes) {
          final c = entry as Map;
          if (!seen.add(c['class'] as String)) {
            return 'a class appears once in a sheet';
          }
          total += c['level'] as int;
        }
        final last = value['last_levelled_class'];
        if (last != null && !seen.contains(last)) {
          return 'the class last levelled is one of the sheet\'s classes';
        }
        if (total > maxSheetLevel) {
          return 'a character has at most $maxSheetLevel levels in all '
              'classes together';
        }
      } else {
        if (value['last_levelled_class'] != null) {
          return 'only a sheet with a list of classes has a class last '
              'levelled';
        }
        if (value['class'] == null || value['level'] == null) {
          return 'a sheet has a class and a level';
        }
        final problem = _subclassProblem(
          value['level'] as int,
          value['subclass'] as String?,
        );
        if (problem != null) return problem;
      }
      for (final key in (value['background_bonuses'] as Map).keys) {
        if (!abilityKeys.contains(key)) return 'unknown ability $key';
      }
      for (final key in ((value['species_bonuses'] as Map?) ?? const {}).keys) {
        if (!abilityKeys.contains(key)) return 'unknown ability $key';
      }
      for (final key in (value['improvements'] as Map).keys) {
        if (!abilityKeys.contains(key)) return 'unknown ability $key';
      }
      for (final key in (value['overrides'] as Map).keys) {
        if (!isOverridableStat(key as String)) {
          return '$key cannot be overridden';
        }
      }
      return null;
    },
  );

  CharacterSheet copyWith(Map<String, dynamic> changes) =>
      CharacterSheet.raw(schema.updated(json, changes));

  int get schemaVersion => json['schema_version'] as int;
  String get ruleset => json['ruleset'] as String;

  /// Every class, the starting class first. A one-class sheet has one.
  List<({String classKey, String? subclass, int level})> get classes {
    final list = json['classes'] as List?;
    if (list == null) {
      return [
        (
          classKey: json['class'] as String,
          subclass: json['subclass'] as String?,
          level: json['level'] as int,
        ),
      ];
    }
    return [
      for (final c in list)
        (
          classKey: (c as Map)['class'] as String,
          subclass: c['subclass'] as String?,
          level: c['level'] as int,
        ),
    ];
  }

  /// The class the player last took a level in, or null when unknown or in
  /// a one-class sheet (#873).
  String? get lastLevelledClass => json['last_levelled_class'] as String?;

  /// Whether the sheet holds two or more classes.
  bool get isMulticlass => classes.length > 1;

  /// The starting class's key (ADR-021 point 1).
  String get classKey => classes.first.classKey;

  /// The starting class's subclass key.
  String? get subclass => classes.first.subclass;

  /// The total level in all classes, 1 to 20.
  int get level => classes.fold(0, (sum, c) => sum + c.level);

  /// [sheet] with its classes replaced by [list], in the form ADR-021 point
  /// 1 gives: one class in today's form, two or more as `classes` with
  /// schema version 2. Throws a [ValidationError] when the result is not a
  /// sheet.
  ///
  /// [lastLevelled] names the class the player last took a level in; the
  /// sheet keeps the one it had when it is null and still a class.
  CharacterSheet withClasses(
    List<({String classKey, String? subclass, int level})> list, {
    String? lastLevelled,
  }) {
    final next = Map<String, dynamic>.of(json)
      ..remove('class')
      ..remove('subclass')
      ..remove('level')
      ..remove('classes');
    if (lastLevelled != null) next['last_levelled_class'] = lastLevelled;
    if (list.length == 1 ||
        !list.any((c) => c.classKey == next['last_levelled_class'])) {
      next.remove('last_levelled_class');
    }
    if (list.length == 1) {
      next['schema_version'] = 1;
      next['class'] = list.first.classKey;
      next['subclass'] = list.first.subclass;
      next['level'] = list.first.level;
    } else {
      next['schema_version'] = 2;
      next['classes'] = [
        for (final c in list)
          {'class': c.classKey, 'subclass': c.subclass, 'level': c.level},
      ];
    }
    return CharacterSheet.validate(next);
  }

  String get species => json['species'] as String;
  String get speciesDetail => json['species_detail'] as String;
  String get background => json['background'] as String;
  String get abilityMethod => json['ability_method'] as String;
  Map<String, int> get baseScores =>
      (json['base_scores'] as Map).cast<String, int>();
  List<List<int>> get rolledSets => [
    for (final set in json['rolled_sets'] as List) (set as List).cast<int>(),
  ];
  Map<String, int> get backgroundBonuses =>
      (json['background_bonuses'] as Map).cast<String, int>();

  /// The species' ability score increases, fixed and chosen; empty for a
  /// species that gives none.
  Map<String, int> get speciesBonuses =>
      ((json['species_bonuses'] as Map?) ?? const {}).cast<String, int>();
  Map<String, int> get improvements =>
      (json['improvements'] as Map).cast<String, int>();
  List<String> get skillProficiencies =>
      (json['skill_proficiencies'] as List).cast<String>();

  /// The feats taken in place of an Ability Score Improvement (#1136).
  List<SheetFeat> get feats => [
    for (final one in (json['feats'] as List?) ?? const [])
      SheetFeat.raw(one as Map<String, dynamic>),
  ];

  /// The Fighting Style feats chosen (#1348).
  List<String> get fightingStyles =>
      ((json['fighting_styles'] as List?) ?? const []).cast<String>();

  SheetInitiate? get magicInitiate => switch (json['magic_initiate']) {
    final Map<String, dynamic> chosen => SheetInitiate.raw(chosen),
    _ => null,
  };

  /// The spells that can be cast: the classes' and Magic Initiate's.
  List<SheetSpell> get knownSpells => [
    ...spells,
    if (magicInitiate case final one?)
      for (final key in [...one.cantrips, one.spell])
        if (key.isNotEmpty && !spells.any((s) => s.spell == key))
          SheetSpell.raw({'spell': key, 'prepared': true}),
  ];

  /// The spells that can be cast now: the known ones that are prepared
  /// (#1134).
  List<SheetSpell> get castableSpells => [
    for (final spell in knownSpells)
      if (spell.prepared) spell,
  ];

  /// The keys of the weapons whose mastery is used (#1348).
  List<String> get weaponMasteries =>
      ((json['weapon_masteries'] as List?) ?? const []).cast<String>();

  /// The hit die rolled for a level, by [hitRollKey]; a level without one
  /// takes the average (#1136).
  Map<String, int> get hitRolls =>
      ((json['hit_rolls'] as Map?) ?? const {}).cast<String, int>();

  /// Every skill the sheet is proficient in: those chosen, and those a
  /// Skilled feat gives.
  List<String> get allSkills =>
      {...skillProficiencies, for (final one in feats) ...one.skills}.toList();
  List<String> get savingThrowProficiencies =>
      (json['saving_throw_proficiencies'] as List).cast<String>();
  String? get classEquipment => json['class_equipment'] as String?;
  String? get backgroundEquipment => json['background_equipment'] as String?;
  List<SheetItem> get equipment => [
    for (final item in json['equipment'] as List)
      SheetItem.raw(item as Map<String, dynamic>),
  ];
  int get gold => json['gold'] as int;
  int get silver => json['silver'] as int? ?? 0;
  int get copper => json['copper'] as int? ?? 0;

  /// All the sheet's money, in copper pieces.
  int get purse => gold * 100 + silver * 10 + copper;
  List<SheetSpell> get spells => [
    for (final spell in json['spells'] as List)
      SheetSpell.raw(spell as Map<String, dynamic>),
  ];
  List<String> get otherProficiencies =>
      (json['other_proficiencies'] as List).cast<String>();
  Map<String, int> get overrides =>
      (json['overrides'] as Map).cast<String, int>();
  List<SheetOverride> get overrideHistory => [
    for (final record in json['override_history'] as List)
      SheetOverride.raw(record as Map<String, dynamic>),
  ];
}

/// The sheet kept on [character] (a card's character as JSON), or null when
/// it has none, or has one that does not validate. Never throws: an old
/// card, imported data or a sheet from a later format is simply not a
/// sheet here, and is kept as it is by whoever saves the card.
CharacterSheet? characterSheetOf(Map<String, dynamic>? character) {
  if (character == null) return null;
  final extensions = character['extensions'];
  if (extensions is! Map) return null;
  final sheet = extensions[characterSheetKey];
  if (sheet is! Map) return null;
  try {
    return CharacterSheet.validate(sheet);
  } on Object {
    return null;
  }
}

/// [sheet] with [stat] overridden to [value], and the change recorded.
///
/// A null [value], or one equal to [derived], removes the override (and is
/// recorded with a null value) when there is one; otherwise nothing
/// changes. Setting the value the override already has changes nothing.
CharacterSheet withOverride(
  CharacterSheet sheet,
  String stat,
  int? value,
  int derived, {
  String reason = '',
  required String now,
}) {
  if (!isOverridableStat(stat)) {
    throw ArgumentError.value(stat, 'stat', 'cannot be overridden');
  }
  final overrides = Map<String, int>.of(sheet.overrides);
  final current = overrides[stat];
  final removing = value == null || value == derived;
  if (removing ? current == null : current == value) return sheet;
  if (removing) {
    overrides.remove(stat);
  } else {
    overrides[stat] = value;
  }
  return sheet.copyWith({
    'overrides': overrides,
    'override_history': capRecent([
      ...sheet.json['override_history'] as List,
      SheetOverride.validate({
        'stat': stat,
        'derived': derived,
        'value': removing ? null : value,
        'source': 'player',
        'reason': reason,
        'created_at': now,
      }).json,
    ], maxOverrideHistory),
  });
}

/// A short identity for the prompt, such as `level 3 elf wizard (Evoker)`,
/// made from the sheet's keys alone so the turn engine needs no rules data.
String sheetIdentity(CharacterSheet sheet) {
  String words(String key) => key.replaceAll('-', ' ');
  String title(String key) => [
    for (final word in key.split('-'))
      if (word.isNotEmpty) '${word[0].toUpperCase()}${word.substring(1)}',
  ].join(' ');
  if (sheet.isMulticlass) {
    // Each class with its own level and subclass, then the total level
    // (#874): `level 5 elf fighter 3 (Champion) / wizard 2`.
    return 'level ${sheet.level} ${words(sheet.species)} '
        '${[for (final c in sheet.classes) '${words(c.classKey)} ${c.level}'
              '${c.subclass != null && c.subclass!.isNotEmpty ? ' (${title(c.subclass!)})' : ''}'].join(' / ')}';
  }
  final subclass = sheet.subclass;
  return [
    'level ${sheet.level} ${words(sheet.species)} ${words(sheet.classKey)}',
    if (subclass != null && subclass.isNotEmpty) ' (${title(subclass)})',
  ].join();
}

// --- Checking a sheet against the rules -------------------------------------

/// The skills an Elf may take with Keen Senses.
const keenSensesSkills = ['insight', 'perception', 'survival'];

/// How many Ability Score Improvement points [cls] gives by [level].
int improvementPoints(SrdClass cls, int level) =>
    2 *
    [for (var n = 1; n <= level; n++) cls.level(n)].where((l) => l.asi).length;

/// How many skills a species adds: Human (Skillful) and Elf (Keen Senses)
/// each add one.
int speciesSkillCount(String species) =>
    species == 'human' || species == 'elf' ? 1 : 0;

/// What is wrong with [sheet]'s choices under [rules], in words a player can
/// act on. Empty when the sheet is complete.
///
/// A level in a class after the first needs a score of 13 in the primary
/// abilities of the new class and of each class before it (ADR-021 point 3);
/// [engineRules] may turn that off.
List<String> checkSheet(
  CharacterSheet sheet,
  SrdRules rules, {
  EngineRules engineRules = EngineRules.standard,
}) {
  final problems = <String>[];
  final entries = sheet.classes;
  final multi = entries.length > 1;
  final taken = <({SrdClass cls, String? subclass, int level})>[];
  for (final entry in entries) {
    final found = rules.classNamed(entry.classKey);
    if (found == null) {
      problems.add('Unknown class "${entry.classKey}".');
    } else {
      taken.add((cls: found, subclass: entry.subclass, level: entry.level));
    }
  }
  final allKnown = taken.length == entries.length;
  final cls = allKnown ? taken.first.cls : null;
  final species = rules.speciesNamed(sheet.species);
  final background = rules.backgroundNamed(sheet.background);
  if (species == null) problems.add('Unknown species "${sheet.species}".');
  if (background == null) {
    problems.add('Unknown background "${sheet.background}".');
  }
  for (final c in taken) {
    if (c.subclass != null && c.subclass != c.cls.subclass.key) {
      problems.add('${c.cls.name} has no subclass "${c.subclass}".');
    }
  }

  // Multiclass prerequisites: 13 in the primary abilities of the new class
  // and of every class the character already has.
  if (multi && allKnown && !engineRules.ignoreMulticlassPrerequisites) {
    final scores = finalScores(sheet);
    int score(String ability) => scores[ability] ?? 0;
    for (var i = 1; i < taken.length; i++) {
      for (var j = 0; j <= i; j++) {
        final need = taken[j].cls.multiclass.prerequisites;
        if (!need.met(score)) {
          problems.add(
            'Taking ${taken[i].cls.name} needs a score of '
            '${need.minimum} in '
            '${need.abilities.map(_title).join(need.any ? ' or ' : ' and ')}'
            ' for ${taken[j].cls.name}.',
          );
        }
      }
    }
  }

  // Species ability bonuses (SRD 5.1 species).
  if (species != null) {
    final bonuses = sheet.speciesBonuses;
    final fixed = species.abilityBonuses;
    final choice = species.abilityChoice;
    final picked = {
      for (final e in bonuses.entries)
        if (!fixed.containsKey(e.key)) e.key: e.value,
    };
    String plus(Map<String, int> m) =>
        m.entries.map((e) => '+${e.value} ${_title(e.key)}').join(', ');
    if (!fixed.entries.every((e) => bonuses[e.key] == e.value)) {
      problems.add('${species.name} gives ${plus(fixed)}.');
    } else if (choice == null) {
      if (picked.isNotEmpty) {
        problems.add('${species.name} has no ability choices.');
      }
    } else if (picked.length != choice.count ||
        picked.values.any((v) => v != choice.amount) ||
        picked.keys.any(choice.exclude.contains)) {
      problems.add(
        'Choose ${choice.count} abilities other than '
        '${choice.exclude.map(_title).join(' or ')} for +${choice.amount} '
        '(${species.name}).',
      );
    }
  }

  // Background ability bonuses.
  if (background != null) {
    final bonuses = sheet.backgroundBonuses;
    final outside = bonuses.entries.where(
      (e) => e.value != 0 && !background.abilityOptions.contains(e.key),
    );
    if (outside.isNotEmpty) {
      problems.add(
        '${background.name} bonuses may only go to '
        '${background.abilityOptions.map(_title).join(', ')}.',
      );
    } else if (!isBonusShape(bonuses)) {
      problems.add(
        'Give the background bonuses as +2 and +1, or +1 to all '
        'three of its abilities.',
      );
    }
  }

  // Base scores.
  final base = sheet.baseScores;
  switch (sheet.abilityMethod) {
    case AbilityMethod.pointBuy:
      if (base.values.any((v) => v < 8 || v > 15)) {
        problems.add('Point buy scores are 8 to 15.');
      } else if (pointBuyCost(base) > pointBuyBudget) {
        problems.add(
          'Point buy spends at most $pointBuyBudget points '
          '(${pointBuyCost(base)} spent).',
        );
      }
    case AbilityMethod.standardArray:
      final sorted = base.values.toList()..sort((a, b) => b.compareTo(a));
      if (sorted.join(',') != standardArray.join(',')) {
        problems.add(
          'Assign each standard array score '
          '(${standardArray.join(', ')}) once.',
        );
      }
    case AbilityMethod.rolled:
      final sets = sheet.rolledSets;
      final valid =
          sets.length == 6 &&
          sets.every((s) => s.length == 4) &&
          [
            for (var i = 0; i < 6; i++)
              keepHighestThree(sets[i]) == base[abilityKeys[i]],
          ].every((ok) => ok);
      if (!valid) {
        problems.add(
          'Each rolled score is the highest three of its four '
          'dice.',
        );
      }
  }

  // Ability Score Improvements.
  if (cls != null) {
    final allowed = taken.fold(
      0,
      (sum, c) => sum + improvementPoints(c.cls, c.level),
    );
    final spent = sheet.improvements.values.fold(0, (a, b) => a + b);
    if (spent > allowed) {
      problems.add(
        allowed == 0
            ? 'Ability Score Improvements start at level 4.'
            : 'Spend at most $allowed Ability Score Improvement points '
                  '($spent spent).',
      );
    }
  }

  problems.addAll(featProblems(sheet, rules));
  for (final c in taken) {
    for (var n = 1; n <= c.level; n++) {
      final roll = sheet.hitRolls[hitRollKey(c.cls.key, n)];
      if (roll != null && roll > c.cls.hitDie) {
        problems.add(
          'A ${c.cls.name} rolls a d${c.cls.hitDie} for hit points.',
        );
      }
    }
  }

  // Skills.
  if (cls != null && background != null) {
    final chosen = sheet.skillProficiencies.toSet();
    final unknown = chosen.where((k) => rules.skill(k) == null);
    if (unknown.isNotEmpty) problems.add('Unknown skill "${unknown.first}".');
    final missing = background.skills
        .where((k) => !chosen.contains(k))
        .toList();
    if (missing.isNotEmpty) {
      problems.add('${background.name} gives ${missing.join(', ')}.');
    }
    final extra = chosen.difference(background.skills.toSet());
    final speciesCount = speciesSkillCount(sheet.species);
    final laterSkills = taken
        .skip(1)
        .fold<int>(
          0,
          (sum, c) => sum + c.cls.multiclass.proficiencies.skillChoices.count,
        );
    final expected = cls.skillChoices.count + laterSkills + speciesCount;
    if (extra.length != expected ||
        chosen.length != sheet.skillProficiencies.length) {
      problems.add(
        multi
            ? 'Choose $expected class skills in all (the starting class '
                  'and each later class give theirs)'
                  '${speciesCount == 0 ? '' : ' and 1 ${species?.name ?? sheet.species} skill'}.'
            : 'Choose ${cls.skillChoices.count} ${cls.name} '
                  'skill${cls.skillChoices.count == 1 ? '' : 's'}'
                  '${speciesCount == 0 ? '' : ' and 1 ${species?.name ?? sheet.species} skill'}.',
      );
    } else {
      // A class that lets any skill be chosen (empty list) allows all.
      final lists = [
        cls.skillChoices.from,
        for (final c in taken.skip(1))
          if (c.cls.multiclass.proficiencies.skillChoices.count > 0)
            c.cls.multiclass.proficiencies.skillChoices.from,
      ];
      final from = lists.any((l) => l.isEmpty)
          ? <String>[]
          : {for (final l in lists) ...l}.toList();
      final offList = from.isEmpty
          ? <String>[]
          : extra.where((k) => !from.contains(k)).toList();
      if (offList.length > speciesCount) {
        problems.add('${cls.name} skills come from its list.');
      } else if (sheet.species == 'elf' &&
          (offList.any((k) => !keenSensesSkills.contains(k)) ||
              !extra.any(keenSensesSkills.contains))) {
        problems.add('Keen Senses gives Insight, Perception or Survival.');
      }
    }
  }

  // Spells.
  if (cls != null) {
    final casters = [
      for (final c in taken)
        if (c.cls.spellcasting != null) c,
    ];
    final spells = sheet.spells;
    final names = multi ? 'Your classes do' : '${cls.name} does';
    if (casters.isEmpty && spells.isNotEmpty) {
      problems.add('$names not cast spells.');
    } else if (spells.isNotEmpty) {
      final highest = _highestSlotLevel(taken, rules);
      var cantrips = 0;
      var prepared = 0;
      for (final chosen in spells) {
        final spell = rules.spell(chosen.spell);
        if (spell == null) {
          problems.add('Unknown spell "${chosen.spell}".');
          continue;
        }
        if (!casters.any((c) => spell.classes.contains(c.cls.key))) {
          problems.add(
            multi
                ? '${spell.name} is on none of your classes\' spell lists.'
                : '${spell.name} is not on the ${cls.name} list.',
          );
        }
        if (spell.level == 0) {
          cantrips++;
        } else {
          prepared++;
          if (spell.level > highest) {
            problems.add(
              multi
                  ? '${spell.name} is level ${spell.level}; your classes '
                        'cast up to level $highest.'
                  : '${spell.name} is level ${spell.level}; a level '
                        '${sheet.level} ${cls.name} casts up to level '
                        '$highest.',
            );
          }
        }
      }
      final cantripLimit = casters.fold(
        0,
        (sum, c) => sum + c.cls.level(c.level).cantrips,
      );
      final preparedLimit = casters.fold(
        0,
        (sum, c) => sum + c.cls.level(c.level).preparedSpells,
      );
      if (cantrips > cantripLimit) {
        problems.add(
          'Choose at most $cantripLimit cantrips '
          '($cantrips chosen).',
        );
      }
      if (prepared > preparedLimit) {
        problems.add(
          'Prepare at most $preparedLimit spells '
          '($prepared chosen).',
        );
      }
    }
  }

  // Equipment options.
  if (cls != null &&
      sheet.classEquipment != null &&
      cls.equipmentOption(sheet.classEquipment) == null) {
    problems.add(
      '${cls.name} has no equipment option '
      '"${sheet.classEquipment}".',
    );
  }
  if (background != null &&
      sheet.backgroundEquipment != null &&
      background.equipmentOption(sheet.backgroundEquipment) == null) {
    problems.add(
      '${background.name} has no equipment option '
      '"${sheet.backgroundEquipment}".',
    );
  }
  return problems;
}

/// The highest spell level a character with [taken] classes has a slot for:
/// a lone slot-casting class's own table, the Multiclass Spellcaster table
/// for two or more, and Pact Magic's slots apart (ADR-021 point 5).
int _highestSlotLevel(
  List<({SrdClass cls, String? subclass, int level})> taken,
  SrdRules rules,
) {
  int highestOf(List<int> slots) {
    for (var i = slots.length - 1; i >= 0; i--) {
      if (slots[i] > 0) return i + 1;
    }
    return 0;
  }

  if (taken.length == 1) {
    return taken.first.cls.level(taken.first.level).highestSlotLevel;
  }
  var highest = 0;
  final slotCasters = [
    for (final c in taken)
      if (c.cls.spellcasting != null && c.cls.spellcasting!.kind != 'pact') c,
  ];
  if (slotCasters.length == 1) {
    final c = slotCasters.first;
    highest = c.cls.level(c.level).highestSlotLevel;
  } else if (slotCasters.length > 1) {
    final level = slotCasters
        .fold(0, (sum, c) => sum + c.cls.multiclass.casterLevelFor(c.level))
        .clamp(1, 20);
    highest = highestOf(rules.multiclassSlotsFor(level));
  }
  for (final c in taken) {
    if (c.cls.spellcasting?.kind == 'pact') {
      final pact = c.cls.level(c.level).highestSlotLevel;
      if (pact > highest) highest = pact;
    }
  }
  return highest;
}

String _title(String key) =>
    key.isEmpty ? key : '${key[0].toUpperCase()}${key.substring(1)}';
