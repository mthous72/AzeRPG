import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../engine/engine.dart'
    show
        AbilityMethod,
        CharacterSheet,
        MechanicalState,
        PyRandom,
        SheetItem,
        SheetStats,
        SrdClass,
        SrdEquipmentOption,
        SrdRules,
        SrdSpell,
        abilityKeys,
        characterSheetRuleset,
        checkSheet,
        deriveSheet,
        formatTimestamp,
        improvementPoints,
        keenSensesSkills,
        keepHighestThree,
        pointBuyBudget,
        pointBuyCost,
        pointBuyCosts,
        rollAbilitySets,
        standardArray,
        withOverride;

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
  })  : _seed = seed ?? (() => DateTime.now().microsecondsSinceEpoch),
        _now = now ?? (() => formatTimestamp(DateTime.now())) {
    if (initial != null) {
      _json = Map<String, dynamic>.of(initial.json);
      _loadSkills(initial);
      _classItems = _optionLength(
          _class.equipmentOption(initial.classEquipment), initial.equipment, 0);
      _backgroundItems = _optionLength(
          rules
              .backgroundNamed(initial.background)
              ?.equipmentOption(initial.backgroundEquipment),
          initial.equipment,
          _classItems);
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
        'ability_method':
            scores == null ? AbilityMethod.standardArray : AbilityMethod.manual,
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
                'name': name.trim().length > 200
                    ? name.trim().substring(0, 200)
                    : name.trim(),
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

  SrdClass get _class => rules.classNamed(_json['class'] as String)!;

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

  int get level => _json['level'] as int;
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

  /// Ability Score Improvement points not yet spent.
  int get improvementPointsLeft =>
      improvementPoints(_class, level) -
      improvements.values.fold(0, (a, b) => a + b);

  /// The class skills chosen, and how many more may be.
  Set<String> get classSkills => Set.unmodifiable(_classSkills);
  int get skillChoicesLeft => _class.skillChoices.count - _classSkills.length;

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

  int get cantripsLeft => _class.level(level).cantrips - _count(true);
  int get preparedLeft => _class.level(level).preparedSpells - _count(false);

  /// The class's spells of spell level [spellLevel] the character may
  /// choose: cantrips, or levels up to its highest slot level.
  List<SrdSpell> availableSpells(int spellLevel) {
    if (_class.spellcasting == null) return const [];
    if (spellLevel > 0 && spellLevel > _class.level(level).highestSlotLevel) {
      return const [];
    }
    return [
      for (final s in rules.spellsFor(_class.key))
        if (s.level == spellLevel) s,
    ];
  }

  // --- Class, level, species, background -------------------------------

  void setClass(String key) {
    final cls = rules.classNamed(key);
    if (cls == null || key == _json['class']) return;
    _json['class'] = key;
    _json['subclass'] = level >= 3 ? cls.subclass.key : null;
    _json['saving_throw_proficiencies'] = [...cls.savingThrows];
    _json['spells'] = <dynamic>[];
    _classSkills.clear();
    _replaceOption(classOption: true, option: null);
    _json['class_equipment'] = null;
    _updateGold();
    _trimImprovements();
    _syncSkills();
    notifyListeners();
  }

  void setLevel(int value) {
    if (value < 1 || value > 20 || value == level) return;
    _json['level'] = value;
    _json['subclass'] = value >= 3 ? _class.subclass.key : null;
    _trimSpells();
    _trimImprovements();
    notifyListeners();
  }

  void setSpecies(String key) {
    if (rules.speciesNamed(key) == null || key == _json['species']) return;
    _json['species'] = key;
    _speciesSkill = null;
    _syncSkills();
    notifyListeners();
  }

  void setSpeciesDetail(String text) {
    final value = text.length > 100 ? text.substring(0, 100) : text;
    if (value == _json['species_detail']) return;
    _json['species_detail'] = value;
    notifyListeners();
  }

  void setBackground(String key) {
    final background = rules.backgroundNamed(key);
    if (background == null || key == _json['background']) return;
    _json['background'] = key;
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

  Map<String, int> _arrayFor(SrdClass cls) {
    final order = [
      ...cls.primaryAbilities,
      for (final a in abilityKeys)
        if (!cls.primaryAbilities.contains(a)) a,
    ];
    return {for (var i = 0; i < 6; i++) order[i]: standardArray[i]};
  }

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
    if (spent > improvementPoints(_class, level)) return;
    _json['improvements'] = next;
    notifyListeners();
  }

  void _trimImprovements() {
    final spent = improvements.values.fold(0, (a, b) => a + b);
    if (spent > improvementPoints(_class, level)) {
      _json['improvements'] = <String, dynamic>{};
    }
  }

  // --- Skills --------------------------------------------------------------

  void _loadSkills(CharacterSheet sheet) {
    final background = rules.backgroundNamed(sheet.background);
    final extras = sheet.skillProficiencies
        .where((k) => !(background?.skills.contains(k) ?? false))
        .toList();
    final from = _class.skillChoices.from;
    if (sheet.species == 'human' || sheet.species == 'elf') {
      final offList = from.isEmpty
          ? <String>[]
          : extras.where((k) => !from.contains(k)).toList();
      if (offList.isNotEmpty) {
        _speciesSkill = offList.first;
      } else if (extras.length > _class.skillChoices.count) {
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
    final from = _class.skillChoices.from;
    return from.isEmpty || from.contains(key);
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
      SrdEquipmentOption? option, List<SheetItem> items, int start) {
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

  void _replaceOption(
      {required bool classOption, required SrdEquipmentOption? option}) {
    final items = _items;
    final classPart = items.sublist(0, _classItems);
    final backgroundPart =
        items.sublist(_classItems, _classItems + _backgroundItems);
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
    final match = rules.item(text) ??
        rules.items.where((i) => i.name.toLowerCase() == lower).firstOrNull;
    final name = match?.name ?? text;
    _json['equipment'] = [
      ..._items,
      {
        'item': match?.key,
        'name': name.length > 200 ? name.substring(0, 200) : name,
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
    final row = _class.level(level);
    var cantrips = 0;
    var prepared = 0;
    _json['spells'] = [
      for (final s in _json['spells'] as List)
        if (rules.spell((s as Map)['spell'] as String) case final spell?)
          if (spell.level == 0
              ? ++cantrips <= row.cantrips
              : spell.level <= row.highestSlotLevel &&
                  ++prepared <= row.preparedSpells)
            s,
    ];
  }

  // --- Overrides -------------------------------------------------------------

  /// Overrides [stat] with [value], or removes its override when [value] is
  /// null or the derived value. Recorded in the sheet's override history.
  void override(String stat, int? value, {String reason = ''}) {
    final derived = stats?.derived[stat];
    if (derived == null) return;
    final next =
        withOverride(sheet, stat, value, derived, reason: reason, now: _now());
    _json = Map<String, dynamic>.of(next.json);
    notifyListeners();
  }
}
