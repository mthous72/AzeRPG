import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../engine/engine.dart'
    show
        AbilityMethod,
        CharacterSheet,
        fightingStyleAllowance,
        EngineRules,
        cutText,
        sheetCoins,
        pickableStyles,
        hasFeat,
        magicInitiateFeat,
        backgroundInitiateList,
        initiateLists,
        initiateAbilities,
        boonSlots,
        weaponMasteries,
        weaponMasteryAllowance,
        MechanicalState,
        PyRandom,
        SheetFeat,
        SheetItem,
        SheetStats,
        SrdClass,
        SrdEquipmentOption,
        SrdRules,
        SrdSpell,
        abilityKeys,
        characterSheetRuleset,
        checkSeed,
        checkSheet,
        deriveSheet,
        featBar,
        finalScores,
        pickableFeats,
        skilledSkillCount,
        unspentChoices,
        formatTimestamp,
        hitRollKey,
        improvementPoints,
        keenSensesSkills,
        keepHighestThree,
        maxSheetLevel,
        pointBuyBudget,
        pointBuyCost,
        pointBuyCosts,
        rollAbilitySets,
        standardArray,
        withOverride;

import 'card_sheet_hints.dart';

/// One class on the sheet: its key, subclass and level.
typedef ClassEntry = ({String classKey, String? subclass, int level});

/// Each class's abilities from the highest score to the lowest: the SRD 5.2.1
/// "Standard Array by Class" table.
const _classAbilityOrder = {
  'barbarian': [
    'strength',
    'constitution',
    'dexterity',
    'wisdom',
    'intelligence',
    'charisma',
  ],
  'bard': [
    'charisma',
    'dexterity',
    'intelligence',
    'constitution',
    'wisdom',
    'strength',
  ],
  'cleric': [
    'wisdom',
    'strength',
    'constitution',
    'charisma',
    'intelligence',
    'dexterity',
  ],
  'druid': [
    'wisdom',
    'constitution',
    'intelligence',
    'dexterity',
    'charisma',
    'strength',
  ],
  'fighter': [
    'strength',
    'dexterity',
    'constitution',
    'charisma',
    'wisdom',
    'intelligence',
  ],
  'monk': [
    'dexterity',
    'wisdom',
    'constitution',
    'strength',
    'intelligence',
    'charisma',
  ],
  'paladin': [
    'strength',
    'charisma',
    'constitution',
    'wisdom',
    'dexterity',
    'intelligence',
  ],
  'ranger': [
    'dexterity',
    'wisdom',
    'constitution',
    'strength',
    'charisma',
    'intelligence',
  ],
  'rogue': [
    'dexterity',
    'intelligence',
    'constitution',
    'strength',
    'wisdom',
    'charisma',
  ],
  'sorcerer': [
    'charisma',
    'constitution',
    'dexterity',
    'wisdom',
    'strength',
    'intelligence',
  ],
  'warlock': [
    'charisma',
    'dexterity',
    'constitution',
    'intelligence',
    'wisdom',
    'strength',
  ],
  'wizard': [
    'intelligence',
    'wisdom',
    'constitution',
    'dexterity',
    'charisma',
    'strength',
  ],
};

String _title(String key) =>
    key.isEmpty ? key : '${key[0].toUpperCase()}${key.substring(1)}';

/// The spells a filled sheet takes first, the most useful first: AzeRPG's own
/// pick, not a rule. Spells a class cannot cast are passed over, and any the
/// list lacks make up the numbers.
const _favouredSpells = [
  // Cantrips.
  'eldritch-blast', 'fire-bolt', 'sacred-flame', 'vicious-mockery',
  'starry-wisp', 'guidance', 'mage-hand', 'light', 'prestidigitation',
  'produce-flame', 'ray-of-frost', 'toll-the-dead', 'mending', 'minor-illusion',
  // Level 1.
  'healing-word', 'cure-wounds', 'shield', 'magic-missile', 'mage-armor',
  'bless', 'hex', 'hunters-mark', 'guiding-bolt', 'faerie-fire', 'sleep',
  'detect-magic', 'entangle', 'thunderwave', 'command', 'shield-of-faith',
  // Levels 2 to 9.
  'spiritual-weapon', 'misty-step', 'hold-person', 'lesser-restoration',
  'invisibility', 'scorching-ray', 'pass-without-trace', 'aid',
  'spirit-guardians', 'fireball', 'counterspell', 'revivify', 'haste',
  'hypnotic-pattern', 'dispel-magic', 'fly',
  'polymorph', 'greater-invisibility', 'banishment', 'dimension-door',
  'death-ward',
  'mass-cure-wounds', 'greater-restoration', 'wall-of-force', 'hold-monster',
  'cone-of-cold',
  'heal', 'chain-lightning', 'disintegrate', 'mass-suggestion',
  'forcecage', 'resurrection', 'teleport', 'fire-storm',
  'mind-blank', 'sunburst', 'dominate-monster',
  'wish', 'meteor-swarm', 'mass-heal', 'foresight',
];

/// The choices of a fifth edition character sheet as the builder page
/// makes them (#406, ADR-012). The page shows this; every rule lives here or
/// in the engine, so it is tested without widgets.
///
/// It starts from [initial], or from defaults: the first class, species and
/// background, level 1, and the standard array in the class's primary
/// abilities' order. A card without a sheet ([existing]) gives its level,
/// its ability scores (typed in), its other proficiencies, and its
/// inventory as items.
class CharacterSheetBuilder extends ChangeNotifier {
  CharacterSheetBuilder({
    required this.rules,
    CharacterSheet? initial,
    MechanicalState? existing,
    int Function()? seed,
    String Function()? now,
    this.engineRules = EngineRules.standard,
  }) : _seed = seed ?? (() => DateTime.now().microsecondsSinceEpoch),
       _now = now ?? (() => formatTimestamp(DateTime.now())) {
    if (initial != null) {
      _json = Map<String, dynamic>.of(initial.json);
      _loadSkills(initial);
      _classItems = _optionLength(
        _class.equipmentOption(initial.classEquipment),
        initial.equipment,
        0,
      );
      _backgroundItems = _optionLength(
        rules
            .backgroundNamed(initial.background)
            ?.equipmentOption(initial.backgroundEquipment),
        initial.equipment,
        _classItems,
      );
    } else {
      final cls = rules.classes.first;
      final level = (existing?.level ?? 1).clamp(1, 20);
      final scores = existing?.abilityScores?.json;
      _json = {
        'schema_version': 1,
        'ruleset': characterSheetRuleset,
        'class': cls.key,
        'subclass': level >= 3 ? cls.subclass.key : null,
        'level': level,
        'species': rules.species.first.key,
        'species_detail': '',
        'background': rules.backgrounds.first.key,
        'ability_method': scores == null
            ? AbilityMethod.standardArray
            : AbilityMethod.manual,
        'base_scores': scores == null
            ? _arrayFor(cls)
            : {for (final a in abilityKeys) a: scores[a] as int},
        'rolled_sets': <dynamic>[],
        'background_bonuses': <String, dynamic>{},
        'improvements': <String, dynamic>{},
        'skill_proficiencies': <dynamic>[],
        'saving_throw_proficiencies': [...cls.savingThrows],
        'class_equipment': null,
        'background_equipment': null,
        'equipment': [
          for (final name in existing?.inventory ?? const <String>[])
            if (name.trim().isNotEmpty)
              {
                'item': null,
                'name': cutText(name.trim(), 200),
                'quantity': 1,
                'equipped': false,
              },
        ],
        'gold': 0,
        'spells': <dynamic>[],
        'other_proficiencies': [
          for (final p in existing?.proficiencies ?? const <String>[])
            if (p.trim().isNotEmpty && p.trim().length <= 200) p.trim(),
        ],
        'overrides': <String, dynamic>{},
        'override_history': <dynamic>[],
      };
      _syncSkills();
    }
    _opened = _canonical(_json);
  }

  final SrdRules rules;

  /// The campaign's rule switches; the builder reads whether multiclass
  /// prerequisites apply (#873).
  final EngineRules engineRules;
  final int Function() _seed;
  final String Function() _now;
  late Map<String, dynamic> _json;

  /// The skills chosen from the class's list.
  final Set<String> _classSkills = {};

  /// The Human's Skillful or the Elf's Keen Senses skill, or null.
  String? _speciesSkill;

  /// How many of the first equipment items came from the class's option,
  /// and how many after them from the background's.
  int _classItems = 0;
  int _backgroundItems = 0;

  // --- Reading -------------------------------------------------------------

  /// The sheet as it opened, to tell whether it changed (#537).
  late final String _opened;

  /// The sheet as it stands. It may still have [problems].
  CharacterSheet get sheet => CharacterSheet.raw(_json);

  /// Whether the sheet differs from the one the builder opened with
  /// (#537). Choices changed and changed back leave it clean.
  bool get isDirty => _canonical(_json) != _opened;

  /// [value] as JSON with every map's keys sorted, so the order choices
  /// were made in does not count as a change.
  static String _canonical(Object? value) => jsonEncode(_sorted(value));

  static Object? _sorted(Object? value) => switch (value) {
    Map() => {
      for (final key in value.keys.map((k) => '$k').toList()..sort())
        key: _sorted(value[key]),
    },
    List() => [for (final item in value) _sorted(item)],
    _ => value,
  };

  /// The starting class.
  SrdClass get _class => rules.classNamed(sheet.classKey)!;

  /// The sheet's numbers, or null if they cannot be worked out.
  SheetStats? get stats {
    try {
      return deriveSheet(sheet, rules);
    } on Object {
      return null;
    }
  }

  /// What still stops the sheet from being used.
  List<String> get problems {
    try {
      return checkSheet(CharacterSheet.validate(_json), rules);
    } on Object catch (error) {
      return ['The sheet is not complete: $error'];
    }
  }

  /// Whether the sheet can be used.
  bool get isComplete => problems.isEmpty && stats != null;

  /// The total level in all classes.
  int get level => sheet.level;
  String get method => _json['ability_method'] as String;
  Map<String, int> get baseScores =>
      (_json['base_scores'] as Map).cast<String, int>();
  Map<String, int> get backgroundBonuses =>
      (_json['background_bonuses'] as Map).cast<String, int>();
  Map<String, int> get improvements =>
      (_json['improvements'] as Map).cast<String, int>();

  /// Point-buy points not yet spent.
  int get pointsLeft {
    try {
      return pointBuyBudget - pointBuyCost(baseScores);
    } on ArgumentError {
      return 0;
    }
  }

  /// Ability Score Improvement points not yet spent; each feat uses two.
  int get improvementPointsLeft =>
      _improvementAllowance -
      2 * sheet.feats.length -
      improvements.values.fold(0, (a, b) => a + b);

  /// The Fighting Styles chosen, as many as the classes give (#1348).
  List<String> get fightingStyles =>
      sheet.fightingStyles.take(fightingStyleAllowance(sheet)).toList();

  /// Takes or gives back the Fighting Style [key]. Nothing changes when no
  /// more may be taken.
  void toggleStyle(String key) {
    final list = fightingStyles;
    if (!list.remove(key)) {
      if (list.length >= fightingStyleAllowance(sheet) ||
          !pickableStyles.contains(key)) {
        return;
      }
      list.add(key);
    }
    if (list.isEmpty) {
      _json.remove('fighting_styles');
    } else {
      _json['fighting_styles'] = list;
    }
    notifyListeners();
  }

  /// The weapons whose mastery is used, as many as the classes allow
  /// (#1348).
  List<String> get masteries =>
      sheet.weaponMasteries.take(weaponMasteryAllowance(sheet)).toList();

  /// Takes or gives back the mastery of the weapon [key].
  void toggleMastery(String key) {
    final list = masteries;
    if (!list.remove(key)) {
      if (list.length >= weaponMasteryAllowance(sheet) ||
          !weaponMasteries.containsKey(key)) {
        return;
      }
      list.add(key);
    }
    if (list.isEmpty) {
      _json.remove('weapon_masteries');
    } else {
      _json['weapon_masteries'] = list;
    }
    notifyListeners();
  }

  /// Magic Initiate's choices (#1364): the list, as the background fixes it
  /// or as chosen, and the rest. Null without the feat.
  ({String list, String ability, List<String> cantrips, String spell})?
  get initiate {
    if (!hasFeat(sheet, magicInitiateFeat, rules)) return null;
    final fixed = backgroundInitiateList(sheet, rules);
    final chosen = sheet.magicInitiate;
    final list = fixed ?? chosen?.list ?? initiateLists.first;
    // Spells of another list are not this one's.
    final kept = chosen?.list == list ? chosen : null;
    return (
      list: list,
      ability: chosen?.ability ?? initiateAbilities.first,
      cantrips: kept?.cantrips ?? const [],
      spell: kept?.spell ?? '',
    );
  }

  /// Changes Magic Initiate's choices. A third cantrip is not taken.
  void setInitiate({
    String? list,
    String? ability,
    String? cantrip,
    String? spell,
  }) {
    final now = initiate;
    if (now == null) return;
    final fresh = list != null && list != now.list;
    final cantrips = fresh ? <String>[] : [...now.cantrips];
    if (cantrip != null && !cantrips.remove(cantrip)) {
      if (cantrips.length >= 2) return;
      cantrips.add(cantrip);
    }
    _json['magic_initiate'] = {
      'list': list ?? now.list,
      'ability': ability ?? now.ability,
      'cantrips': cantrips,
      'spell': fresh ? '' : spell ?? now.spell,
    };
    notifyListeners();
  }

  /// The feats taken in place of an Ability Score Improvement (#1136).
  List<SheetFeat> get feats => sheet.feats;

  /// The feats that may be taken now.
  List<String> get featChoices =>
      improvementPointsLeft < 2 && sheet.feats.length >= boonSlots(sheet, rules)
      ? const []
      : [
          for (final key in pickableFeats)
            if (featBar(sheet, key, rules) == null) key,
        ];

  /// Takes the feat [key] in place of two points. Returns false, changing
  /// nothing, when it may not be taken.
  bool addFeat(String key) {
    if (!featChoices.contains(key)) return false;
    _setFeats([
      ..._featJson,
      {'feat': key},
    ]);
    return true;
  }

  void removeFeat(int index) => _setFeats([..._featJson]..removeAt(index));

  /// Picks the ability the feat at [index] raises.
  void setFeatAbility(int index, String ability) {
    final list = [..._featJson];
    list[index] = {...list[index], 'ability': ability};
    _setFeats(list);
  }

  /// Gives or takes back a skill of the Skilled feat at [index].
  void toggleFeatSkill(int index, String key) {
    final list = [..._featJson];
    final skills = [...feats[index].skills];
    if (!skills.remove(key)) {
      if (skills.length + feats[index].tools.length >= skilledSkillCount ||
          sheet.allSkills.contains(key)) {
        return;
      }
      skills.add(key);
    }
    list[index] = {...list[index], 'skills': skills};
    _setFeats(list);
  }

  /// Gives or takes back a tool of the Skilled feat at [index] (#1364).
  void toggleFeatTool(int index, String key) {
    final list = [..._featJson];
    final tools = [...feats[index].tools];
    if (!tools.remove(key)) {
      if (tools.length + feats[index].skills.length >= skilledSkillCount) {
        return;
      }
      tools.add(key);
    }
    list[index] = {...list[index], 'tools': tools};
    _setFeats(list);
  }

  List<Map<String, dynamic>> get _featJson => [
    for (final one in (_json['feats'] as List?) ?? const [])
      Map<String, dynamic>.of(one as Map<String, dynamic>),
  ];

  /// Drops Magic Initiate's choices once the feat is gone, or its list is
  /// no longer the background's, so their spells are not kept (#1364).
  void _syncInitiate() {
    final chosen = sheet.magicInitiate;
    if (chosen == null) return;
    final fixed = backgroundInitiateList(sheet, rules);
    if (!hasFeat(sheet, magicInitiateFeat, rules) ||
        (fixed != null && fixed != chosen.list)) {
      _json.remove('magic_initiate');
    }
  }

  void _setFeats(List<Map<String, dynamic>> list) {
    if (list.isEmpty) {
      _json.remove('feats');
    } else {
      _json['feats'] = list;
    }
    _syncInitiate();
    notifyListeners();
  }

  /// What is still to choose (#1136). It stops a level-up, not a sheet.
  List<String> get unspent {
    try {
      return unspentChoices(CharacterSheet.validate(_json), rules);
    } on Object {
      return const [];
    }
  }

  /// The Ability Score Improvement points all the classes give.
  int get _improvementAllowance => [
    for (final e in classEntries)
      if (rules.classNamed(e.classKey) case final cls?)
        improvementPoints(cls, e.level),
  ].fold(0, (a, b) => a + b);

  /// The class skills chosen, and how many more may be.
  Set<String> get classSkills => Set.unmodifiable(_classSkills);
  int get skillChoicesLeft => skillChoiceTotal - _classSkills.length;

  /// How many class skills the classes give in all: the starting class's
  /// and each later class's "As a Multiclass Character" picks (ADR-021).
  int get skillChoiceTotal => _skillCount;

  int get _skillCount => [
    _class.skillChoices.count,
    for (final c in laterClasses) c.multiclass.proficiencies.skillChoices.count,
  ].fold(0, (a, b) => a + b);

  /// The skills the class picks come from; empty when any skill will do.
  List<String> get _skillPool {
    final lists = [
      _class.skillChoices.from,
      for (final c in laterClasses)
        if (c.multiclass.proficiencies.skillChoices.count > 0)
          c.multiclass.proficiencies.skillChoices.from,
    ];
    if (lists.any((l) => l.isEmpty)) return const [];
    return {for (final l in lists) ...l}.toList();
  }

  /// The species' extra skill, or null.
  String? get speciesSkill => _speciesSkill;

  /// Whether the species gives a skill choice: Human (any skill) or Elf
  /// (Insight, Perception or Survival).
  bool get hasSpeciesSkill =>
      _json['species'] == 'human' || _json['species'] == 'elf';

  /// The skills the species choice may take.
  List<String> get speciesSkillOptions => _json['species'] == 'elf'
      ? keenSensesSkills
      : [for (final s in rules.skills) s.key];

  List<String> get _chosenSpells => [
    for (final s in _json['spells'] as List) (s as Map)['spell'] as String,
  ];

  /// Whether [key] is chosen.
  bool hasSpell(String key) => _chosenSpells.contains(key);

  int _count(bool cantrip) => _chosenSpells
      .where((k) => (rules.spell(k)?.level == 0) == cantrip)
      .length;

  int get cantripsLeft => _cantripLimit - _count(true);
  int get preparedLeft => _preparedLimit - _count(false);

  /// The classes that cast spells, with their levels, in sheet order.
  List<({SrdClass cls, int level})> get casters => [
    for (final e in classEntries)
      if (rules.classNamed(e.classKey) case final cls?)
        if (cls.spellcasting != null) (cls: cls, level: e.level),
  ];

  int get _cantripLimit =>
      casters.fold(0, (sum, c) => sum + c.cls.level(c.level).cantrips);
  int get _preparedLimit =>
      casters.fold(0, (sum, c) => sum + c.cls.level(c.level).preparedSpells);

  /// The most cantrips and prepared spells the casting classes allow.
  int get cantripLimit => _cantripLimit;
  int get preparedLimit => _preparedLimit;

  /// The highest spell level the sheet has a slot for: the class's own
  /// table for one class, the pooled and Pact slots for more.
  int get highestSpellLevel {
    final list = casters;
    if (list.isEmpty) return 0;
    if (!isMulticlass) {
      return list.first.cls.level(list.first.level).highestSlotLevel;
    }
    final derived = stats;
    if (derived == null) return 0;
    var highest = 0;
    for (final slots in [derived.spellSlots, derived.pactSlots]) {
      for (var i = 0; i < slots.length; i++) {
        if (slots[i] > 0 && i + 1 > highest) highest = i + 1;
      }
    }
    return highest;
  }

  /// The spells of spell level [spellLevel] the character may choose from
  /// any casting class's list: cantrips, or levels up to its highest slot
  /// level.
  List<SrdSpell> availableSpells(int spellLevel) {
    final list = casters;
    if (list.isEmpty) return const [];
    if (spellLevel > 0 && spellLevel > highestSpellLevel) return const [];
    final seen = <String>{};
    return [
      for (final c in list)
        for (final s in rules.spellsFor(c.cls.key))
          if (s.level == spellLevel && seen.add(s.key)) s,
    ];
  }

  // --- Class, level, species, background -------------------------------

  /// Every class on the sheet, the starting class first.
  List<ClassEntry> get classEntries => sheet.classes;

  /// Whether the sheet holds two or more classes.
  bool get isMulticlass => classEntries.length > 1;

  /// The classes after the starting class.
  List<SrdClass> get laterClasses => [
    for (final e in classEntries.skip(1)) ?rules.classNamed(e.classKey),
  ];

  /// Puts [entries] on the sheet, in one-class or multiclass form.
  void _setClasses(List<ClassEntry> entries, {String? lastLevelled}) {
    _json = Map<String, dynamic>.of(
      sheet.withClasses(entries, lastLevelled: lastLevelled).json,
    );
  }

  String? _subclassKey(String classKey, int level) =>
      level >= 3 ? rules.classNamed(classKey)?.subclass.key : null;

  /// Changes the starting class. Another class already on the sheet cannot
  /// be chosen.
  void setClass(String key) {
    final cls = rules.classNamed(key);
    final entries = classEntries;
    if (cls == null || entries.any((e) => e.classKey == key)) return;
    final untouched = _hasClassArray;
    entries[0] = (
      classKey: key,
      subclass: _subclassKey(key, entries.first.level),
      level: entries.first.level,
    );
    _setClasses(entries);
    if (untouched) _json['base_scores'] = _arrayFor(cls);
    _json['saving_throw_proficiencies'] = [...cls.savingThrows];
    _json['spells'] = <dynamic>[];
    _classSkills.clear();
    _replaceOption(classOption: true, option: null);
    _json['class_equipment'] = null;
    _updateGold();
    _trimImprovements();
    _trimSkills();
    notifyListeners();
  }

  /// Sets the starting class's level.
  void setLevel(int value) => setClassLevel(classEntries.first.classKey, value);

  /// Sets the level in the class [key], 1 up to what leaves the total at
  /// 20 or less.
  void setClassLevel(String key, int value) {
    final entries = classEntries;
    final i = entries.indexWhere((e) => e.classKey == key);
    if (i < 0) return;
    final others = level - entries[i].level;
    if (value < 1 || value > maxSheetLevel - others) return;
    if (value == entries[i].level) return;
    final raised = value > entries[i].level;
    entries[i] = (
      classKey: key,
      subclass: _subclassKey(key, value),
      level: value,
    );
    _setClasses(
      entries,
      lastLevelled: raised && entries.length > 1 ? key : null,
    );
    _afterLevelsChanged();
    notifyListeners();
  }

  void _afterLevelsChanged() {
    _trimHitRolls();
    _trimSpells();
    _trimImprovements();
    _trimSkills();
  }

  // --- Hit points at a level-up (#1136) ------------------------------------

  /// The class level the level-up gives, or null outside a level-up.
  ({SrdClass cls, int level})? get levelUpLevel {
    final target = _levelUpTarget;
    if (target == null) return null;
    final cls = rules.classNamed(target);
    final entry = classEntries.where((e) => e.classKey == target).firstOrNull;
    return cls == null || entry == null ? null : (cls: cls, level: entry.level);
  }

  /// The die rolled for the level-up's level, or null with the average.
  int? get levelUpRoll => switch (levelUpLevel) {
    final now? => sheet.hitRolls[hitRollKey(now.cls.key, now.level)],
    null => null,
  };

  /// Rolls the hit die for the level-up's level, once: the same character
  /// gets the same roll however often the builder is opened, and it stays.
  void rollHitDie() {
    final now = levelUpLevel;
    if (now == null || levelUpRoll != null) return;
    final seed = checkSeed(
      'hp:${jsonEncode(baseScores)}:${sheet.species}:${sheet.background}:'
      '${now.cls.key}:${now.level}',
    );
    _json['hit_rolls'] = {
      ...sheet.hitRolls,
      hitRollKey(now.cls.key, now.level): PyRandom(seed)
          .randint(1, now.cls.hitDie),
    };
    notifyListeners();
  }

  /// Drops the rolls of levels the sheet no longer has.
  void _trimHitRolls() {
    final held = {
      for (final e in classEntries)
        for (var n = 1; n <= e.level; n++) hitRollKey(e.classKey, n),
    };
    final kept = {
      for (final MapEntry(:key, :value) in sheet.hitRolls.entries)
        if (held.contains(key)) key: value,
    };
    if (kept.isEmpty) {
      _json.remove('hit_rolls');
    } else {
      _json['hit_rolls'] = kept;
    }
  }

  // --- Taking and dropping classes (#873) ------------------------------------

  /// Whether the class [key] can be added now, and what stops it: [reason]
  /// is the missing prerequisite in words, set even when the campaign's
  /// rules let the class be taken anyway.
  ({bool canTake, String? reason}) classAvailability(String key) =>
      _availability(key, classEntries);

  ({bool canTake, String? reason}) _availability(
    String key,
    List<ClassEntry> entries,
  ) {
    final cls = rules.classNamed(key);
    if (cls == null) return (canTake: false, reason: 'not in the rules');
    if (entries.any((e) => e.classKey == key)) {
      return (canTake: false, reason: 'already on the sheet');
    }
    if (entries.fold(0, (sum, e) => sum + e.level) >= maxSheetLevel) {
      return (canTake: false, reason: 'the sheet is at level $maxSheetLevel');
    }
    final scores = finalScores(sheet);
    int score(String ability) => scores[ability] ?? 0;
    String words(SrdClass c) {
      final need = c.multiclass.prerequisites;
      return '${need.abilities.map(_title).join(need.any ? ' or ' : ' and ')} '
          '${need.minimum}';
    }

    final unmet = [
      if (!cls.multiclass.prerequisites.met(score)) 'needs ${words(cls)}',
      for (final e in entries)
        if (rules.classNamed(e.classKey) case final held?)
          if (!held.multiclass.prerequisites.met(score))
            '${held.name} needs ${words(held)}',
    ];
    if (unmet.isEmpty) return (canTake: true, reason: null);
    return (
      canTake: engineRules.ignoreMulticlassPrerequisites,
      reason: unmet.join('; '),
    );
  }

  /// Adds the class [key] at level 1 and makes it the class last levelled.
  /// Returns false, changing nothing, when it cannot be taken. During a
  /// level-up the new class takes the level instead.
  bool addClass(String key) {
    if (_levelUpTarget != null) return raiseLevelIn(key);
    if (!classAvailability(key).canTake) return false;
    _setClasses([
      ...classEntries,
      (classKey: key, subclass: null, level: 1),
    ], lastLevelled: key);
    _afterLevelsChanged();
    notifyListeners();
    return true;
  }

  /// Takes the class [key] off the sheet with all its levels. The starting
  /// class stays.
  bool removeClass(String key) {
    final entries = classEntries;
    if (entries.length < 2 || entries.first.classKey == key) return false;
    if (!entries.any((e) => e.classKey == key)) return false;
    _setClasses([
      for (final e in entries)
        if (e.classKey != key) e,
    ]);
    if (_levelUpTarget == key) {
      _levelUpTarget = null;
      _levelUpAdded = false;
    }
    _afterLevelsChanged();
    notifyListeners();
    return true;
  }

  // --- Import from a card ---------------------------------------------

  /// Puts what a card says on the sheet: its classes and levels (more than one
  /// for a multiclass character), species and background. Each name is matched
  /// to the rules by its key or name, ignoring case, spaces and hyphens, and
  /// never to a near miss. What is not in the rules, or does not fit, keeps the
  /// builder's choice and is named in [CardSheetImport.notes].
  ///
  /// A multiclass card is taken as written: the classes' prerequisites are
  /// reported, not enforced, as the sheet is the card's own (the sheet's
  /// problems list them too when the campaign enforces them). The total is cut
  /// at level [maxSheetLevel], the last classes first.
  CardSheetImport importCardHints(CardSheetHints hints) {
    final applied = <String>[];
    final notes = <String>[];

    final entries = <ClassEntry>[];
    var total = 0;
    for (final hint in hints.classes) {
      final cls = _matchName(
        hint.name,
        rules.classes,
        (SrdClass c) => (c.key, c.name),
      );
      if (cls == null) {
        notes.add(
          'The card says ${hint.name}'
          '${hint.level == null ? '' : ' ${hint.level}'}, which is not a '
          'class in the rules.',
        );
        continue;
      }
      if (entries.any((e) => e.classKey == cls.key)) {
        notes.add('The card names ${cls.name} twice; it is on the sheet once.');
        continue;
      }
      final wanted = hint.level ?? 1;
      final room = maxSheetLevel - total;
      if (room < 1) {
        notes.add(
          '${cls.name} is left off: the sheet stops at level '
          '$maxSheetLevel.',
        );
        continue;
      }
      final level = wanted > room ? room : wanted;
      if (level < wanted) {
        notes.add(
          '${cls.name} is cut to level $level: the sheet stops at '
          'level $maxSheetLevel.',
        );
      }
      entries.add((
        classKey: cls.key,
        subclass: _subclassKey(cls.key, level),
        level: level,
      ));
      total += level;
    }
    if (entries.isNotEmpty) {
      _applyEntries(entries);
      applied.add(
        [
          for (final e in entries)
            '${rules.classNamed(e.classKey)!.name} ${e.level}',
        ].join(' / '),
      );
      if (entries.length > 1) {
        final scores = finalScores(sheet);
        for (final e in entries) {
          final cls = rules.classNamed(e.classKey)!;
          final need = cls.multiclass.prerequisites;
          if (!need.met((a) => scores[a] ?? 0)) {
            notes.add(
              '${cls.name} needs ${need.abilities.map(_title).join(need.any ? ' or ' : ' and ')} '
              '${need.minimum}; check the ability scores.',
            );
          }
        }
      }
    }

    final species = hints.species;
    if (species != null && species.isNotEmpty) {
      final match = _matchName(species, rules.species, (s) => (s.key, s.name));
      if (match == null) {
        notes.add(
          'The card says $species, which is not a species in the '
          'rules.',
        );
      } else {
        setSpecies(match.key);
        applied.add(match.name);
      }
    }
    final background = hints.background;
    if (background != null && background.isNotEmpty) {
      final match = _matchName(
        background,
        rules.backgrounds,
        (b) => (b.key, b.name),
      );
      if (match == null) {
        notes.add(
          'The card says $background, which is not a background in '
          'the rules.',
        );
      } else {
        setBackground(match.key);
        applied.add(match.name);
      }
    }
    if (hints.abilities.isNotEmpty || hints.skills.isNotEmpty) {
      applied.addAll(_completeFrom(hints));
    }
    if (hints.reason case final reason?) notes.add(reason);
    notifyListeners();
    return CardSheetImport(applied: applied, notes: notes);
  }

  /// Makes every choice left on the sheet: ability scores in the best order,
  /// the background's +2 and +1, ability score improvements, skills, starting
  /// equipment, cantrips and prepared spells. [hints] orders the abilities and
  /// skills when it can; otherwise the starting class does. Scores the card
  /// gave are kept.
  CardSheetImport completeSheet([
    CardSheetHints hints = const CardSheetHints(),
  ]) {
    final applied = _completeFrom(hints);
    notifyListeners();
    return CardSheetImport(applied: applied);
  }

  List<String> _completeFrom(CardSheetHints hints) {
    final applied = <String>[];
    final wanted = [...hints.abilities];
    final table = _orderFor(_class);
    final order = [
      ...wanted,
      for (final a in table)
        if (!wanted.contains(a)) a,
    ];
    // The class's main ability is never left low: the best placed of them
    // moves to the front unless it is already one of the top two.
    final main = order.where(_class.primaryAbilities.contains).firstOrNull;
    if (main != null && order.indexOf(main) > 1) {
      order
        ..remove(main)
        ..insert(0, main);
    }
    if (method != AbilityMethod.manual) {
      if (method == AbilityMethod.rolled) {
        // The best roll goes to the best ability.
        final sets = [for (final s in _json['rolled_sets'] as List) s as List]
          ..sort(
            (a, b) =>
                keepHighestThree(b.cast<int>())
                    .compareTo(keepHighestThree(a.cast<int>())),
          );
        _json['rolled_sets'] = [
          for (final a in abilityKeys) sets[order.indexOf(a)],
        ];
        _json['base_scores'] = {
          for (final a in abilityKeys)
            a: keepHighestThree(sets[order.indexOf(a)].cast<int>()),
        };
      } else {
        // The standard array also spends point buy's 27 points exactly.
        _json['base_scores'] = {
          for (var i = 0; i < 6; i++) order[i]: standardArray[i],
        };
      }
      final background = rules.backgroundNamed(sheet.background);
      if (background != null) {
        final options = order.where(background.abilityOptions.contains);
        if (options.length >= 2) {
          _json['background_bonuses'] = {
            options.first: 2,
            options.elementAt(1): 1,
          };
        }
      }
      setSpeciesChoices(order);
    }

    // Improvements go to the best ability up to 20, then the next.
    _json['improvements'] = <String, dynamic>{};
    var points = _improvementAllowance - 2 * sheet.feats.length;
    if (points > 0) {
      final scores = finalScores(sheet);
      final spent = <String, int>{};
      for (final ability in order) {
        final room = (20 - (scores[ability] ?? 20)).clamp(0, points);
        if (room > 0) spent[ability] = room;
        points -= room;
      }
      _json['improvements'] = spent;
    }
    final totals = finalScores(sheet);
    applied.add(
      'ability scores (${[for (final a in order) '${_title(a)} ${totals[a]}'].join(', ')})',
    );

    // The card's skills first, then those of the best abilities.
    final skills = [
      for (final key in hints.skills)
        if (rules.skill(key) != null) key,
      for (final ability in order)
        for (final s in rules.skills)
          if (s.ability == ability && !hints.skills.contains(s.key)) s.key,
    ];
    final given =
        rules.backgroundNamed(sheet.background)?.skills ?? const <String>[];
    _classSkills.clear();
    _speciesSkill = null;
    for (final key in skills) {
      if (skillChoicesLeft <= 0) break;
      if (isClassSkill(key) && !given.contains(key)) _classSkills.add(key);
    }
    if (hasSpeciesSkill) {
      _speciesSkill = skills
          .where(
            (k) =>
                speciesSkillOptions.contains(k) &&
                !given.contains(k) &&
                !_classSkills.contains(k),
          )
          .firstOrNull;
    }
    _syncSkills();
    final chosen = [
      for (final k in sheet.skillProficiencies) rules.skill(k)?.name ?? k,
    ];
    if (chosen.isNotEmpty) applied.add('skills (${chosen.join(', ')})');

    // The first option that gives things rather than gold alone.
    String? kit(List<SrdEquipmentOption> options) =>
        options.where((o) => o.items.isNotEmpty).firstOrNull?.label;
    if (_json['class_equipment'] == null) {
      if (kit(_class.startingEquipment) case final label?) {
        chooseClassEquipment(label);
      }
    }
    if (_json['background_equipment'] == null) {
      if (rules.backgroundNamed(sheet.background) case final background?) {
        if (kit(background.equipment) case final label?) {
          chooseBackgroundEquipment(label);
        }
      }
    }
    if (casters.isNotEmpty) {
      applied.add('starting equipment');
      _chooseSpells();
      final spells = [
        for (final key in _chosenSpells) rules.spell(key)?.name ?? key,
      ];
      if (spells.isNotEmpty) applied.add('spells (${spells.join(', ')})');
    } else {
      applied.add('starting equipment');
    }
    return applied;
  }

  /// Makes only the choices a level left open (#1136): unspent score points
  /// go to the class's best abilities with room, and new spells are added.
  /// What was already chosen stays.
  void fillNewChoices() {
    var points = improvementPointsLeft;
    if (points > 0) {
      final scores = finalScores(sheet);
      final spent = {...improvements};
      for (final ability in _orderFor(_class)) {
        final room = (20 - (scores[ability] ?? 20)).clamp(0, points);
        if (room > 0) spent[ability] = (spent[ability] ?? 0) + room;
        points -= room;
      }
      _json['improvements'] = spent;
    }
    if (casters.isNotEmpty) _fillSpells();
    notifyListeners();
  }

  /// Replaces the spells with the favoured ones the classes allow, the
  /// highest spell levels first after the cantrips.
  void _chooseSpells() {
    _json['spells'] = <dynamic>[];
    _fillSpells();
  }

  /// Adds favoured spells until the classes' numbers are met.
  void _fillSpells() {
    int rank(SrdSpell s) {
      final i = _favouredSpells.indexOf(s.key);
      return i < 0 ? _favouredSpells.length : i;
    }

    // Without those held, which toggling would take off.
    List<SrdSpell> ranked(int level) => [
      for (final spell in availableSpells(level))
        if (!hasSpell(spell.key)) spell,
    ]..sort((a, b) => rank(a).compareTo(rank(b)));

    for (final spell in ranked(0)) {
      if (cantripsLeft <= 0) break;
      toggleSpell(spell.key);
    }
    // One level at a time from the highest down, so every level it can cast
    // gets a spell and the low ones are not left out.
    final levels = [
      for (var level = highestSpellLevel; level >= 1; level--) ranked(level),
    ];
    for (var round = 0; preparedLeft > 0; round++) {
      final row = [
        for (final spells in levels)
          if (round < spells.length) spells[round],
      ];
      if (row.isEmpty) break;
      for (final spell in row) {
        if (preparedLeft <= 0) break;
        toggleSpell(spell.key);
      }
    }
  }

  /// The item of [items] whose key or name is [text], ignoring case, spaces
  /// and hyphens, or null.
  T? _matchName<T>(
    String text,
    Iterable<T> items,
    (String, String) Function(T) names,
  ) {
    String norm(String v) =>
        v.toLowerCase().replaceAll(RegExp(r'[\s\-_]+'), '');
    final wanted = norm(text);
    if (wanted.isEmpty) return null;
    for (final item in items) {
      final (key, name) = names(item);
      if (norm(key) == wanted || norm(name) == wanted) return item;
    }
    return null;
  }

  /// Replaces the sheet's classes with [entries] and clears what hangs on the
  /// starting class, as [setClass] does.
  void _applyEntries(List<ClassEntry> entries) {
    final first = rules.classNamed(entries.first.classKey)!;
    final untouched = _hasClassArray;
    _setClasses(
      entries,
      lastLevelled: entries.length > 1 ? entries.last.classKey : null,
    );
    if (untouched) _json['base_scores'] = _arrayFor(first);
    _json['saving_throw_proficiencies'] = [...first.savingThrows];
    _json['spells'] = <dynamic>[];
    _classSkills.clear();
    _replaceOption(classOption: true, option: null);
    _json['class_equipment'] = null;
    _updateGold();
    _afterLevelsChanged();
  }

  // --- Level-up (#572, #801, #873) -----------------------------------------

  String? _levelUpTarget;
  bool _levelUpAdded = false;

  /// The class the level-up level goes to, or null outside a level-up.
  String? get levelUpTarget => _levelUpTarget;

  /// Whether the level-up's class is new on the sheet.
  bool get levelUpAddsClass => _levelUpAdded;

  /// The class a level-up offers first: the one last levelled, else the
  /// latest class on the sheet.
  String get defaultLevelUpClass {
    final entries = classEntries;
    final last = sheet.lastLevelledClass;
    if (last != null && entries.any((e) => e.classKey == last)) return last;
    return entries.last.classKey;
  }

  /// The classes as they were before the level-up's level.
  List<ClassEntry> get _entriesBeforeLevelUp {
    final target = _levelUpTarget;
    final entries = classEntries;
    if (target == null) return entries;
    if (_levelUpAdded) {
      return [
        for (final e in entries)
          if (e.classKey != target) e,
      ];
    }
    return [
      for (final e in entries)
        if (e.classKey == target)
          (
            classKey: e.classKey,
            subclass: _subclassKey(e.classKey, e.level - 1),
            level: e.level - 1,
          )
        else
          e,
    ];
  }

  /// Whether the level-up's level can go to the class [key]: one already on
  /// the sheet, or another that [classAvailability] allows.
  ({bool canTake, String? reason}) levelUpAvailability(String key) {
    final before = _entriesBeforeLevelUp;
    if (before.any((e) => e.classKey == key)) {
      return (canTake: true, reason: null);
    }
    return _availability(key, before);
  }

  /// Opens a level-up: the next level goes to [defaultLevelUpClass].
  void startLevelUp() {
    if (level >= maxSheetLevel) return;
    raiseLevelIn(defaultLevelUpClass);
  }

  /// Gives the level-up's level to the class [key], taking back the level
  /// from the class chosen before. Returns false, changing nothing, when
  /// the level cannot go there.
  bool raiseLevelIn(String key) {
    if (key == _levelUpTarget) return true;
    final before = _entriesBeforeLevelUp;
    if (before.fold(0, (sum, e) => sum + e.level) >= maxSheetLevel) {
      return false;
    }
    final held = before.indexWhere((e) => e.classKey == key);
    if (held < 0 && !_availability(key, before).canTake) return false;
    final List<ClassEntry> next;
    if (held >= 0) {
      next = [...before];
      next[held] = (
        classKey: key,
        subclass: _subclassKey(key, before[held].level + 1),
        level: before[held].level + 1,
      );
    } else {
      next = [...before, (classKey: key, subclass: null, level: 1)];
    }
    _setClasses(next, lastLevelled: next.length > 1 ? key : null);
    _levelUpTarget = key;
    _levelUpAdded = held < 0;
    _afterLevelsChanged();
    notifyListeners();
    return true;
  }

  void setSpecies(String key) {
    if (rules.speciesNamed(key) == null || key == _json['species']) return;
    _json['species'] = key;
    _setSpeciesBonuses(rules.speciesNamed(key)!.abilityBonuses);
    _speciesSkill = null;
    _syncSkills();
    notifyListeners();
  }

  void _setSpeciesBonuses(Map<String, int> bonuses) {
    if (bonuses.isEmpty) {
      _json.remove('species_bonuses');
    } else {
      _json['species_bonuses'] = Map<String, dynamic>.of(bonuses);
    }
  }

  /// The abilities the species raises, fixed and chosen, with the amounts;
  /// empty for an SRD 5.2.1 species, whose bonuses come from the background.
  Map<String, int> get speciesBonuses => sheet.speciesBonuses;

  /// The abilities the player picked for the species' choice (Half-Elf's two
  /// +1s), or none.
  List<String> get speciesChoices {
    final fixed = rules.speciesNamed(sheet.species)?.abilityBonuses ?? const {};
    return [
      for (final key in speciesBonuses.keys)
        if (!fixed.containsKey(key)) key,
    ];
  }

  /// Puts the species' choice on [abilities]: the first few that the species
  /// allows, up to its count. Abilities the species fixes or excludes are
  /// ignored. Does nothing for a species with no choice.
  void setSpeciesChoices(Iterable<String> abilities) {
    final species = rules.speciesNamed(sheet.species);
    final choice = species?.abilityChoice;
    if (species == null || choice == null) return;
    final picks = <String>[];
    for (final a in abilities) {
      if (!abilityKeys.contains(a) ||
          choice.exclude.contains(a) ||
          species.abilityBonuses.containsKey(a) ||
          picks.contains(a)) {
        continue;
      }
      if (picks.length < choice.count) picks.add(a);
    }
    _setSpeciesBonuses({
      ...species.abilityBonuses,
      for (final a in picks) a: choice.amount,
    });
    _trimImprovements();
    notifyListeners();
  }

  void setSpeciesDetail(String text) {
    final value = cutText(text, 100);
    if (value == _json['species_detail']) return;
    _json['species_detail'] = value;
    notifyListeners();
  }

  void setBackground(String key) {
    final background = rules.backgroundNamed(key);
    if (background == null || key == _json['background']) return;
    _json['background'] = key;
    _syncInitiate();
    _json['background_bonuses'] = <String, dynamic>{};
    _replaceOption(classOption: false, option: null);
    _json['background_equipment'] = null;
    _updateGold();
    _classSkills.removeAll(background.skills);
    if (background.skills.contains(_speciesSkill)) _speciesSkill = null;
    _syncSkills();
    notifyListeners();
  }

  void setBackgroundBonuses(Map<String, int> bonuses) {
    _json['background_bonuses'] = {
      for (final entry in bonuses.entries)
        if (entry.value > 0) entry.key: entry.value,
    };
    notifyListeners();
  }

  // --- Ability scores ------------------------------------------------------

  List<String> _orderFor(SrdClass cls) =>
      _classAbilityOrder[cls.key] ??
      [
        ...cls.primaryAbilities,
        for (final a in abilityKeys)
          if (!cls.primaryAbilities.contains(a)) a,
      ];

  Map<String, int> _arrayFor(SrdClass cls) {
    final order = _orderFor(cls);
    return {for (var i = 0; i < 6; i++) order[i]: standardArray[i]};
  }

  /// Whether the scores are still the standard array as the starting class
  /// places it, so a new class may place it again.
  bool get _hasClassArray =>
      method == AbilityMethod.standardArray &&
      mapEquals(baseScores, _arrayFor(_class));

  void setMethod(String value) {
    if (!AbilityMethod.values.contains(value) || value == method) return;
    _json['ability_method'] = value;
    _json['rolled_sets'] = <dynamic>[];
    switch (value) {
      case AbilityMethod.standardArray:
        _json['base_scores'] = _arrayFor(_class);
      case AbilityMethod.pointBuy:
        _json['base_scores'] = {for (final a in abilityKeys) a: 8};
      case AbilityMethod.rolled:
        _roll();
    }
    notifyListeners();
  }

  void _roll() {
    final sets = rollAbilitySets(PyRandom(_seed()));
    _json['rolled_sets'] = sets;
    _json['base_scores'] = {
      for (var i = 0; i < 6; i++) abilityKeys[i]: keepHighestThree(sets[i]),
    };
  }

  /// Rolls six new sets (4d6 method only).
  void reroll() {
    if (method != AbilityMethod.rolled) return;
    _roll();
    notifyListeners();
  }

  /// Gives [ability] the score [value] from the standard array or the
  /// rolls, swapping with the ability that had it.
  void assignScore(String ability, int value) {
    if (method != AbilityMethod.standardArray &&
        method != AbilityMethod.rolled) {
      return;
    }
    final scores = Map<String, int>.of(baseScores);
    final holder = abilityKeys
        .where((a) => a != ability && scores[a] == value)
        .firstOrNull;
    if (holder == null || scores[ability] == value) return;
    scores[holder] = scores[ability]!;
    scores[ability] = value;
    _json['base_scores'] = scores;
    if (method == AbilityMethod.rolled) {
      final sets = [for (final s in _json['rolled_sets'] as List) s as List];
      final a = abilityKeys.indexOf(ability);
      final b = abilityKeys.indexOf(holder);
      final swap = sets[a];
      sets[a] = sets[b];
      sets[b] = swap;
      _json['rolled_sets'] = sets;
    }
    notifyListeners();
  }

  /// Sets a point-buy score. Returns false, changing nothing, when point
  /// buy does not allow [value] or it would spend more than the budget.
  bool setPointBuyScore(String ability, int value) {
    if (method != AbilityMethod.pointBuy || !pointBuyCosts.containsKey(value)) {
      return false;
    }
    final scores = {...baseScores, ability: value};
    if (pointBuyCost(scores) > pointBuyBudget) return false;
    _json['base_scores'] = scores;
    notifyListeners();
    return true;
  }

  /// Sets a typed-in score, 1 to 30 (Type in method only).
  void setManualScore(String ability, int value) {
    if (method != AbilityMethod.manual || value < 1 || value > 30) return;
    _json['base_scores'] = {...baseScores, ability: value};
    notifyListeners();
  }

  /// Puts [points] of Ability Score Improvement on [ability]. Does nothing
  /// when that spends more points than the level gives.
  void setImprovement(String ability, int points) {
    if (points < 0 || !abilityKeys.contains(ability)) return;
    final next = {...improvements, ability: points}
      ..removeWhere((_, v) => v == 0);
    final spent = next.values.fold(0, (a, b) => a + b);
    if (spent > _improvementAllowance) return;
    _json['improvements'] = next;
    notifyListeners();
  }

  void _trimImprovements() {
    final spent = improvements.values.fold(0, (a, b) => a + b);
    if (spent > _improvementAllowance) {
      _json['improvements'] = <String, dynamic>{};
    }
  }

  // --- Skills --------------------------------------------------------------

  void _loadSkills(CharacterSheet sheet) {
    final background = rules.backgroundNamed(sheet.background);
    final extras = sheet.skillProficiencies
        .where((k) => !(background?.skills.contains(k) ?? false))
        .toList();
    final from = _skillPool;
    if (sheet.species == 'human' || sheet.species == 'elf') {
      final offList = from.isEmpty
          ? <String>[]
          : extras.where((k) => !from.contains(k)).toList();
      if (offList.isNotEmpty) {
        _speciesSkill = offList.first;
      } else if (extras.length > _skillCount) {
        _speciesSkill = sheet.species == 'elf'
            ? extras.where(keenSensesSkills.contains).lastOrNull
            : extras.last;
      }
    }
    _classSkills
      ..clear()
      ..addAll(extras.where((k) => k != _speciesSkill));
  }

  void _syncSkills() {
    final background = rules.backgroundNamed(_json['background'] as String);
    if (!hasSpeciesSkill ||
        (_speciesSkill != null &&
            !speciesSkillOptions.contains(_speciesSkill))) {
      _speciesSkill = null;
    }
    _json['skill_proficiencies'] = [
      ...?background?.skills,
      for (final k in _classSkills)
        if (!(background?.skills.contains(k) ?? false)) k,
      if (_speciesSkill case final s?
          when !(background?.skills.contains(s) ?? false) &&
              !_classSkills.contains(s))
        s,
    ];
  }

  /// Whether [key] may be chosen as a class skill.
  bool isClassSkill(String key) {
    final from = _skillPool;
    return from.isEmpty || from.contains(key);
  }

  /// Drops class skills the classes no longer give.
  void _trimSkills() {
    _classSkills.removeWhere((k) => !isClassSkill(k));
    while (_classSkills.length > _skillCount) {
      _classSkills.remove(_classSkills.last);
    }
    _syncSkills();
  }

  /// Chooses or unchooses a class skill. The background's skills are always
  /// on and are not toggled.
  void toggleSkill(String key) {
    final background = rules.backgroundNamed(_json['background'] as String);
    if (!isClassSkill(key) || (background?.skills.contains(key) ?? false)) {
      return;
    }
    if (_classSkills.contains(key)) {
      _classSkills.remove(key);
    } else {
      if (skillChoicesLeft <= 0 || key == _speciesSkill) return;
      _classSkills.add(key);
    }
    _syncSkills();
    notifyListeners();
  }

  /// The Elf's Keen Senses skill.
  void setKeenSenses(String? key) {
    if (_json['species'] != 'elf') return;
    _setSpeciesSkill(key);
  }

  /// The Human's Skillful skill.
  void setSkillfulSkill(String? key) {
    if (_json['species'] != 'human') return;
    _setSpeciesSkill(key);
  }

  void _setSpeciesSkill(String? key) {
    if (key != null &&
        (!speciesSkillOptions.contains(key) || _classSkills.contains(key))) {
      return;
    }
    _speciesSkill = key;
    _syncSkills();
    notifyListeners();
  }

  // --- Equipment -----------------------------------------------------------

  List<Map<String, dynamic>> get _items => [
    for (final i in _json['equipment'] as List)
      Map<String, dynamic>.of(i as Map<String, dynamic>),
  ];

  /// The items, in order: the class option's, the background option's,
  /// then those added.
  List<SheetItem> get equipment => sheet.equipment;

  static int _optionLength(
    SrdEquipmentOption? option,
    List<SheetItem> items,
    int start,
  ) {
    if (option == null) return 0;
    final names = [for (final i in option.items) i.name];
    final have = [for (final i in items.skip(start)) i.name];
    var n = 0;
    while (n < names.length && n < have.length && names[n] == have[n]) {
      n++;
    }
    return n;
  }

  List<Map<String, dynamic>> _optionItems(SrdEquipmentOption? option) => [
    for (final i in option?.items ?? const [])
      {
        'item': i.item,
        'name': i.name,
        'quantity': i.quantity,
        'equipped': false,
      },
  ];

  void _replaceOption({
    required bool classOption,
    required SrdEquipmentOption? option,
  }) {
    final items = _items;
    final classPart = items.sublist(0, _classItems);
    final backgroundPart = items.sublist(
      _classItems,
      _classItems + _backgroundItems,
    );
    final rest = items.sublist(_classItems + _backgroundItems);
    final fresh = _optionItems(option);
    final next = classOption
        ? [...fresh, ...backgroundPart, ...rest]
        : [...classPart, ...fresh, ...rest];
    if (classOption) {
      _classItems = fresh.length;
    } else {
      _backgroundItems = fresh.length;
    }
    _json['equipment'] = next;
    _equipDefaults();
  }

  /// Equips the first armor and the first shield when none is equipped.
  void _equipDefaults() {
    final items = _items;
    bool isShield(Map<String, dynamic> i) =>
        rules.item(i['item'] as String? ?? '')?.armor?.isShield ?? false;
    bool isArmor(Map<String, dynamic> i) =>
        (rules.item(i['item'] as String? ?? '')?.armor != null) && !isShield(i);
    for (final test in [isArmor, isShield]) {
      if (items.any((i) => test(i) && i['equipped'] == true)) continue;
      final first = items.where(test).firstOrNull;
      if (first != null) first['equipped'] = true;
    }
    _json['equipment'] = items;
  }

  void _updateGold() {
    final cls = _class.equipmentOption(_json['class_equipment'] as String?);
    final background = rules
        .backgroundNamed(_json['background'] as String)
        ?.equipmentOption(_json['background_equipment'] as String?);
    _json['gold'] = (cls?.gold ?? 0) + (background?.gold ?? 0);
  }

  /// Sets the money the character has, exchanging it to the fewest coins.
  void setMoney({int gold = 0, int silver = 0, int copper = 0}) {
    final coins = sheetCoins(gold * 100 + silver * 10 + copper);
    for (final MapEntry(:key, :value) in coins.entries) {
      if (value == null) {
        _json.remove(key);
      } else {
        _json[key] = value;
      }
    }
    notifyListeners();
  }

  void chooseClassEquipment(String label) {
    final option = _class.equipmentOption(label);
    if (option == null) return;
    _json['class_equipment'] = label;
    _replaceOption(classOption: true, option: option);
    _updateGold();
    notifyListeners();
  }

  void chooseBackgroundEquipment(String label) {
    final option = rules
        .backgroundNamed(_json['background'] as String)
        ?.equipmentOption(label);
    if (option == null) return;
    _json['background_equipment'] = label;
    _replaceOption(classOption: false, option: option);
    _updateGold();
    notifyListeners();
  }

  void toggleEquipped(int index) {
    final items = _items;
    if (index < 0 || index >= items.length) return;
    items[index]['equipped'] = !(items[index]['equipped'] as bool? ?? false);
    _json['equipment'] = items;
    notifyListeners();
  }

  /// Adds an item by SRD key or name; a name the data does not know is kept
  /// as text.
  void addItem(String nameOrKey, {int quantity = 1}) {
    final text = nameOrKey.trim();
    if (text.isEmpty || quantity < 1) return;
    final lower = text.toLowerCase();
    final match =
        rules.item(text) ??
        rules.items.where((i) => i.name.toLowerCase() == lower).firstOrNull;
    final name = match?.name ?? text;
    _json['equipment'] = [
      ..._items,
      {
        'item': match?.key,
        'name': cutText(name, 200),
        'quantity': quantity,
        'equipped': false,
      },
    ];
    notifyListeners();
  }

  void removeItem(int index) {
    final items = _items;
    if (index < 0 || index >= items.length) return;
    items.removeAt(index);
    if (index < _classItems) {
      _classItems--;
    } else if (index < _classItems + _backgroundItems) {
      _backgroundItems--;
    }
    _json['equipment'] = items;
    notifyListeners();
  }

  // --- Spells ----------------------------------------------------------------

  /// Chooses or unchooses a spell, within the level's limits.
  void toggleSpell(String key) {
    final spell = rules.spell(key);
    if (spell == null) return;
    final chosen = [for (final s in _json['spells'] as List) s];
    final index = _chosenSpells.indexOf(key);
    if (index >= 0) {
      chosen.removeAt(index);
    } else {
      if (!availableSpells(spell.level).any((s) => s.key == key)) return;
      if (spell.level == 0 ? cantripsLeft <= 0 : preparedLeft <= 0) return;
      chosen.add({'spell': key, 'prepared': true});
    }
    _json['spells'] = chosen;
    notifyListeners();
  }

  void _trimSpells() {
    final casting = casters;
    final highest = highestSpellLevel;
    var cantrips = 0;
    var prepared = 0;
    final cantripLimit = _cantripLimit;
    final preparedLimit = _preparedLimit;
    _json['spells'] = [
      for (final s in _json['spells'] as List)
        if (rules.spell((s as Map)['spell'] as String) case final spell?)
          if (casting.any((c) => spell.classes.contains(c.cls.key)))
            if (spell.level == 0
                ? ++cantrips <= cantripLimit
                : spell.level <= highest && ++prepared <= preparedLimit)
              s,
    ];
  }

  // --- Overrides -------------------------------------------------------------

  /// Overrides [stat] with [value], or removes its override when [value] is
  /// null or the derived value. Recorded in the sheet's override history.
  void override(String stat, int? value, {String reason = ''}) {
    final derived = stats?.derived[stat];
    if (derived == null) return;
    final next = withOverride(
      sheet,
      stat,
      value,
      derived,
      reason: reason,
      now: _now(),
    );
    _json = Map<String, dynamic>.of(next.json);
    notifyListeners();
  }
}

/// What [CharacterSheetBuilder.importCardHints] did: what it put on the sheet
/// and what it could not.
class CardSheetImport {
  const CardSheetImport({this.applied = const [], this.notes = const []});

  /// The choices set from the card, such as "Fighter 3 / Wizard 2" or "Elf".
  final List<String> applied;

  /// What the card said that the rules do not hold or that did not fit.
  final List<String> notes;

  bool get isEmpty => applied.isEmpty && notes.isEmpty;
}
