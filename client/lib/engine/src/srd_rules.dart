/// The fifth edition rules data a character sheet is built from (#406).
///
/// [SrdRules] reads the decoded `client/assets/srd/srd-5.2.1.json`, which
/// `tools/srd/convert_srd.py` makes from the SRD 5.2.1. It holds names and
/// numbers only: no spell, feature or item text. The attribution and license
/// are in `client/assets/srd/LICENSE.txt` (CC-BY-4.0).
///
/// This is pure Dart (ADR-009). The app loads the asset with
/// `SrdRulesLoader`; tests read the file. The backend had no counterpart, so
/// there are no parity fixtures (ADR-012).
library;

/// The ruleset the data and the sheets name.
const srdRuleset = 'srd-5.2.1';

/// The data format [SrdRules.fromJson] reads.
const srdFormat = 1;

/// The six abilities, in the order sheets list them.
const abilityKeys = [
  'strength',
  'dexterity',
  'constitution',
  'intelligence',
  'wisdom',
  'charisma',
];

List<String> _texts(Object? value) => (value as List).cast<String>();
List<int> _ints(Object? value) => (value as List).cast<int>();
List<Map<String, dynamic>> _maps(Object? value) =>
    (value as List).cast<Map<String, dynamic>>();

List<MulticlassSlotRow> _multiclassSlots(Object? value) {
  final rows = [
    for (final r in _maps(value))
      (
        casterLevel: r['caster_level'] as int,
        spellSlots: _ints(r['spell_slots']),
      ),
  ];
  if (rows.length != 20 ||
      [for (final r in rows) r.casterLevel].join(',') !=
          List.generate(20, (i) => i + 1).join(',') ||
      rows.any((r) => r.spellSlots.length != 9)) {
    throw const FormatException(
      'the multiclass spell slot table is not 20 rows of 9 counts',
    );
  }
  return rows;
}

/// A skill: its key (`sleight-of-hand`), name and ability.
class SrdSkill {
  SrdSkill._(Map<String, dynamic> json)
    : key = json['key'] as String,
      name = json['name'] as String,
      ability = json['ability'] as String;

  final String key;
  final String name;
  final String ability;
}

/// One item of an equipment option. [item] is null when the name matched no
/// item in the data (packs, foci).
class SrdOptionItem {
  SrdOptionItem._(Map<String, dynamic> json)
    : item = json['item'] as String?,
      name = json['name'] as String,
      quantity = json['quantity'] as int;

  final String? item;
  final String name;
  final int quantity;
}

/// One starting equipment choice: (A) these items and some gold, or (B)
/// only gold.
class SrdEquipmentOption {
  SrdEquipmentOption._(Map<String, dynamic> json)
    : label = json['label'] as String,
      items = [for (final item in _maps(json['items'])) SrdOptionItem._(item)],
      gold = json['gold'] as int;

  final String label;
  final List<SrdOptionItem> items;
  final int gold;
}

/// One row of a class's level table.
class SrdLevel {
  SrdLevel._(Map<String, dynamic> json)
    : level = json['level'] as int,
      proficiencyBonus = json['proficiency_bonus'] as int,
      features = _texts(json['features']),
      cantrips = json['cantrips'] as int,
      preparedSpells = json['prepared_spells'] as int,
      spellSlots = _ints(json['spell_slots']),
      asi = json['asi'] as bool;

  final int level;
  final int proficiencyBonus;
  final List<String> features;
  final int cantrips;
  final int preparedSpells;

  /// Nine counts: slots of spell levels 1 to 9.
  final List<int> spellSlots;

  /// Whether this level gives an Ability Score Improvement.
  final bool asi;

  /// The highest spell level with a slot, or 0 when there is none.
  int get highestSlotLevel {
    for (var i = spellSlots.length - 1; i >= 0; i--) {
      if (spellSlots[i] > 0) return i + 1;
    }
    return 0;
  }
}

/// A class's spellcasting: `full`, `half` or `pact`, and its ability.
class SrdSpellcasting {
  SrdSpellcasting._(Map<String, dynamic> json)
    : kind = json['kind'] as String,
      ability = json['ability'] as String;

  final String kind;
  final String ability;
}

/// A subclass. The SRD has one per class, gained at level 3.
class SrdSubclass {
  SrdSubclass._(Map<String, dynamic> json)
    : key = json['key'] as String,
      name = json['name'] as String,
      features = [
        for (final f in _maps(json['features']))
          (level: f['level'] as int, name: f['name'] as String),
      ];

  final String key;
  final String name;
  final List<({int level, String name})> features;
}

/// The skills a class lets a character choose: [count] of [from], or of any
/// skill when [from] is empty.
typedef SkillChoices = ({int count, List<String> from});

/// What a character needs to take a level in a class (ADR-021 point 3): a
/// score of at least [minimum] in [abilities], all of them when [any] is
/// false, one of them when it is true (Fighter: Strength or Dexterity).
class SrdMulticlassPrerequisites {
  SrdMulticlassPrerequisites._(Map<String, dynamic> json)
    : minimum = json['minimum'] as int,
      any = json['mode'] == 'any',
      abilities = _texts(json['abilities']);

  final int minimum;
  final bool any;
  final List<String> abilities;

  /// Whether [score] (an ability key to its score) meets the requirement.
  bool met(int Function(String ability) score) => any
      ? abilities.any((a) => score(a) >= minimum)
      : abilities.every((a) => score(a) >= minimum);
}

/// What a class gives a character who takes it as a later class (ADR-021
/// point 4): armor (`light`, `medium`, `shield`), weapon (`martial`) and tool
/// names, tools of the player's choice, and skills to pick. Names and counts
/// only.
class SrdMulticlassProficiencies {
  SrdMulticlassProficiencies._(Map<String, dynamic> json)
    : armor = _texts(json['armor']),
      weapons = _texts(json['weapons']),
      tools = _texts(json['tools']),
      toolChoices = [
        for (final c in _maps(json['tool_choices']))
          (count: c['count'] as int, kind: c['kind'] as String),
      ],
      skillChoices = (
        count: (json['skill_choices'] as Map)['count'] as int,
        from: _texts((json['skill_choices'] as Map)['from']),
      );

  final List<String> armor;
  final List<String> weapons;
  final List<String> tools;
  final List<({int count, String kind})> toolChoices;

  /// [count] skills of [SkillChoices.from], or of any skill when it is empty.
  /// A count of 0 means the class gives no skill.
  final SkillChoices skillChoices;

  bool get isEmpty =>
      armor.isEmpty &&
      weapons.isEmpty &&
      tools.isEmpty &&
      toolChoices.isEmpty &&
      skillChoices.count == 0;
}

/// A class's multiclassing data (#870).
class SrdMulticlass {
  SrdMulticlass._(Map<String, dynamic> json)
    : prerequisites = SrdMulticlassPrerequisites._(
        json['prerequisites'] as Map<String, dynamic>,
      ),
      proficiencies = SrdMulticlassProficiencies._(
        json['proficiencies'] as Map<String, dynamic>,
      ),
      casterContribution = json['caster_contribution'] as String {
    if (!const ['full', 'half', 'none'].contains(casterContribution)) {
      throw FormatException('unknown caster contribution $casterContribution');
    }
  }

  final SrdMulticlassPrerequisites prerequisites;
  final SrdMulticlassProficiencies proficiencies;

  /// How the class's levels count toward the Multiclass Spellcaster level:
  /// `full` (every level), `half` (half the levels, rounded up) or `none`.
  /// Warlock is `none`: Pact Magic is a separate pool.
  final String casterContribution;

  /// This class's contribution to the caster level for [level] levels in it.
  int casterLevelFor(int level) => switch (casterContribution) {
    'full' => level,
    'half' => (level + 1) ~/ 2,
    _ => 0,
  };
}

class SrdClass {
  SrdClass._(Map<String, dynamic> json)
    : key = json['key'] as String,
      name = json['name'] as String,
      hitDie = json['hit_die'] as int,
      primaryAbilities = _texts(json['primary_abilities']),
      savingThrows = _texts(json['saving_throws']),
      skillChoices = (
        count: (json['skill_choices'] as Map)['count'] as int,
        from: _texts((json['skill_choices'] as Map)['from']),
      ),
      weaponProficiencies = json['weapon_proficiencies'] as String,
      armorTraining = json['armor_training'] as String,
      toolProficiencies = json['tool_proficiencies'] as String?,
      startingEquipment = [
        for (final o in _maps(json['starting_equipment']))
          SrdEquipmentOption._(o),
      ],
      spellcasting = json['spellcasting'] == null
          ? null
          : SrdSpellcasting._(json['spellcasting'] as Map<String, dynamic>),
      multiclass = SrdMulticlass._(json['multiclass'] as Map<String, dynamic>),
      subclass = SrdSubclass._(json['subclass'] as Map<String, dynamic>),
      levels = [for (final l in _maps(json['levels'])) SrdLevel._(l)] {
    if (levels.length != 20 ||
        [for (final l in levels) l.level].join(',') !=
            List.generate(20, (i) => i + 1).join(',')) {
      throw FormatException('class $key does not have levels 1 to 20');
    }
  }

  final String key;
  final String name;
  final int hitDie;
  final List<String> primaryAbilities;
  final List<String> savingThrows;
  final SkillChoices skillChoices;
  final String weaponProficiencies;
  final String armorTraining;
  final String? toolProficiencies;
  final List<SrdEquipmentOption> startingEquipment;
  final SrdSpellcasting? spellcasting;
  final SrdMulticlass multiclass;
  final SrdSubclass subclass;
  final List<SrdLevel> levels;

  /// The level table's row for [n], 1 to 20.
  SrdLevel level(int n) {
    if (n < 1 || n > 20) throw RangeError.range(n, 1, 20, 'level');
    return levels[n - 1];
  }

  /// The option labelled [label], or null.
  SrdEquipmentOption? equipmentOption(String? label) {
    for (final option in startingEquipment) {
      if (option.label == label) return option;
    }
    return null;
  }
}

class SrdSpecies {
  SrdSpecies._(Map<String, dynamic> json)
    : key = json['key'] as String,
      name = json['name'] as String,
      size = json['size'] as String,
      speed = json['speed'] as int,
      traits = _texts(json['traits']),
      abilityBonuses = {
        for (final e in ((json['ability_bonuses'] as Map?) ?? const {}).entries)
          e.key as String: e.value as int,
      },
      abilityChoice = switch (json['ability_choice']) {
        final Map c => (
          count: c['count'] as int,
          amount: c['amount'] as int,
          exclude: _texts(c['exclude']),
        ),
        _ => null,
      },
      source = json['source'] as String?;

  final String key;
  final String name;

  /// The ability score increases the species gives, such as Half-Orc's +2
  /// Strength and +1 Constitution. Empty for the SRD 5.2.1 species, whose
  /// bonuses come from the background.
  final Map<String, int> abilityBonuses;

  /// A choice of other abilities to raise, such as Half-Elf's two +1s to
  /// abilities other than Charisma; null when the species has none.
  final ({int count, int amount, List<String> exclude})? abilityChoice;

  /// `srd-5.1` for a species from the SRD 5.1 (the 2014 rules); null for one
  /// from the SRD 5.2.1.
  final String? source;

  /// `Medium`, `Small`, or `Medium or Small`.
  final String size;

  /// In feet.
  final int speed;
  final List<String> traits;
}

class SrdBackground {
  SrdBackground._(Map<String, dynamic> json)
    : key = json['key'] as String,
      name = json['name'] as String,
      abilityOptions = _texts(json['ability_options']),
      feat = json['feat'] as String,
      skills = _texts(json['skills']),
      tool = json['tool'] as String,
      equipment = [
        for (final o in _maps(json['equipment'])) SrdEquipmentOption._(o),
      ];

  final String key;
  final String name;

  /// The three abilities its bonuses may go to.
  final List<String> abilityOptions;

  /// The origin feat, by name.
  final String feat;
  final List<String> skills;
  final String tool;
  final List<SrdEquipmentOption> equipment;

  SrdEquipmentOption? equipmentOption(String? label) {
    for (final option in equipment) {
      if (option.label == label) return option;
    }
    return null;
  }
}

class SrdFeat {
  SrdFeat._(Map<String, dynamic> json)
    : key = json['key'] as String,
      name = json['name'] as String,
      category = json['category'] as String;

  final String key;
  final String name;
  final String category;
}

/// What armor gives. A shield's [category] is `shield` and its [base] is
/// what it adds.
class SrdArmor {
  SrdArmor._(Map<String, dynamic> json)
    : category = json['category'] as String,
      base = json['base'] as int,
      addDex = json['add_dex'] as bool,
      dexCap = json['dex_cap'] as int?,
      strength = json['strength'] as int?,
      stealthDisadvantage = json['stealth_disadvantage'] as bool;

  final String category;
  final int base;
  final bool addDex;
  final int? dexCap;
  final int? strength;
  final bool stealthDisadvantage;

  bool get isShield => category == 'shield';
}

class SrdWeapon {
  SrdWeapon._(Map<String, dynamic> json)
    : damage = json['damage'] as String,
      damageType = json['damage_type'] as String,
      simple = json['simple'] as bool,
      ranged = json['ranged'] as bool,
      properties = _texts(json['properties']);

  final String damage;
  final String damageType;
  final bool simple;
  final bool ranged;
  final List<String> properties;
}

class SrdItem {
  SrdItem._(Map<String, dynamic> json)
    : key = json['key'] as String,
      name = json['name'] as String,
      category = json['category'] as String,
      costGp = (json['cost_gp'] as num).toDouble(),
      weight = (json['weight'] as num).toDouble(),
      armor = json['armor'] == null
          ? null
          : SrdArmor._(json['armor'] as Map<String, dynamic>),
      weapon = json['weapon'] == null
          ? null
          : SrdWeapon._(json['weapon'] as Map<String, dynamic>);

  final String key;
  final String name;
  final String category;
  final double costGp;
  final double weight;
  final SrdArmor? armor;
  final SrdWeapon? weapon;
}

/// A spell: name, level (0 for a cantrip), school and the classes whose list
/// has it. No text (an owner decision, #406).
class SrdSpell {
  SrdSpell._(Map<String, dynamic> json)
    : key = json['key'] as String,
      name = json['name'] as String,
      level = json['level'] as int,
      school = json['school'] as String,
      classes = _texts(json['classes']);

  final String key;
  final String name;
  final int level;
  final String school;
  final List<String> classes;
}

/// The SRD's Multiclass Spellcaster table (ADR-021 point 5): the nine slot
/// counts for one caster level, 1 to 20.
typedef MulticlassSlotRow = ({int casterLevel, List<int> spellSlots});

/// The SRD 5.2.1 rules data. Read-only.
class SrdRules {
  SrdRules._({
    required this.skills,
    required this.classes,
    required this.multiclassSpellSlots,
    required this.species,
    required this.backgrounds,
    required this.feats,
    required this.items,
    required this.spells,
  }) : _classes = {for (final c in classes) c.key: c},
       _species = {for (final s in species) s.key: s},
       _backgrounds = {for (final b in backgrounds) b.key: b},
       _items = {for (final i in items) i.key: i},
       _spells = {for (final s in spells) s.key: s},
       _skills = {for (final s in skills) s.key: s};

  /// The rules from the decoded asset. Throws a [FormatException] when it
  /// is not the SRD 5.2.1 data in format [srdFormat], or is not shaped as
  /// that format is.
  factory SrdRules.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'];
    if (meta is! Map ||
        meta['ruleset'] != srdRuleset ||
        meta['format'] != srdFormat) {
      throw const FormatException(
        'not the SRD 5.2.1 rules data in a known format',
      );
    }
    try {
      return SrdRules._(
        skills: [for (final s in _maps(json['skills'])) SrdSkill._(s)],
        classes: [for (final c in _maps(json['classes'])) SrdClass._(c)],
        multiclassSpellSlots: _multiclassSlots(json['multiclass_spell_slots']),
        species: [for (final s in _maps(json['species'])) SrdSpecies._(s)],
        backgrounds: [
          for (final b in _maps(json['backgrounds'])) SrdBackground._(b),
        ],
        feats: [for (final f in _maps(json['feats'])) SrdFeat._(f)],
        items: [for (final i in _maps(json['items'])) SrdItem._(i)],
        spells: [for (final s in _maps(json['spells'])) SrdSpell._(s)],
      );
    } on TypeError catch (error) {
      throw FormatException('the SRD rules data is malformed: $error');
    }
  }

  final List<SrdSkill> skills;
  final List<SrdClass> classes;

  /// The Multiclass Spellcaster table, one row per caster level 1 to 20.
  final List<MulticlassSlotRow> multiclassSpellSlots;
  final List<SrdSpecies> species;
  final List<SrdBackground> backgrounds;
  final List<SrdFeat> feats;
  final List<SrdItem> items;
  final List<SrdSpell> spells;

  final Map<String, SrdClass> _classes;
  final Map<String, SrdSpecies> _species;
  final Map<String, SrdBackground> _backgrounds;
  final Map<String, SrdItem> _items;
  final Map<String, SrdSpell> _spells;
  final Map<String, SrdSkill> _skills;

  SrdClass? classNamed(String key) => _classes[key];
  SrdSpecies? speciesNamed(String key) => _species[key];
  SrdBackground? backgroundNamed(String key) => _backgrounds[key];
  SrdItem? item(String key) => _items[key];
  SrdSpell? spell(String key) => _spells[key];
  SrdSkill? skill(String key) => _skills[key];

  /// The pooled spell slots (nine counts, spell levels 1 to 9) for a
  /// Multiclass Spellcaster level of [casterLevel], 1 to 20. Warlock's Pact
  /// Magic is not part of it.
  List<int> multiclassSlotsFor(int casterLevel) {
    if (casterLevel < 1 || casterLevel > 20) {
      throw RangeError.range(casterLevel, 1, 20, 'casterLevel');
    }
    return multiclassSpellSlots[casterLevel - 1].spellSlots;
  }

  /// The spells on [classKey]'s list, up to spell level [maxLevel] when it
  /// is given, ordered by level and then name.
  List<SrdSpell> spellsFor(String classKey, {int? maxLevel}) =>
      [
        for (final s in spells)
          if (s.classes.contains(classKey) &&
              (maxLevel == null || s.level <= maxLevel))
            s,
      ]..sort(
        (a, b) => a.level != b.level
            ? a.level.compareTo(b.level)
            : a.name.compareTo(b.name),
      );
}
