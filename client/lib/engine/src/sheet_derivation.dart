/// The statistics a fifth edition character sheet gives (#406).
///
/// [deriveSheet] works out a sheet's numbers from the SRD 5.2.1 rules data,
/// and [sheetMechanical] writes them into a card's ordinary `mechanical`
/// state. Device-only (ADR-012).
///
/// Modelled:
/// - ability scores: base + background bonuses + Ability Score Improvement
///   points, at most 20; modifiers (score - 10) / 2 rounded down;
/// - proficiency bonus, spell slots, cantrip and prepared counts from the
///   class's level row;
/// - saving throws and skills: the modifier, plus the proficiency bonus when
///   proficient;
/// - hit points: the hit die's maximum at level 1, then the fixed average
///   (die / 2 + 1) per level, each level plus the Constitution modifier and
///   at least 1; Dwarven Toughness (+1 per level); Draconic Resilience
///   (+1 per level from Sorcerer level 3, Draconic Sorcery);
/// - armor class: worn armor (with the Dexterity modifier and its cap), or
///   10 + Dexterity unarmored, with Barbarian (+Constitution, shield
///   allowed), Monk (+Wisdom, no shield) and Draconic Sorcery (+Charisma,
///   from level 3) Unarmored Defense; an equipped shield adds 2; only the
///   first equipped armor and shield count;
/// - speed: the species speed;
/// - spell save DC (8 + proficiency + casting modifier) and spell attack
///   bonus (proficiency + casting modifier) for casters;
/// - overrides: the player's value replaces the derived one, which is kept.
///
/// Multiclassing (#871, ADR-021): a sheet holds one or more classes. The
/// proficiency bonus comes from the total level; saving throws from the
/// starting class only; proficiencies from the starting class plus each later
/// class's "As a Multiclass Character" list; hit points take the die's
/// maximum only for the starting class's first level; armor class is the
/// highest way the classes give; spell slots are the class's own table for
/// one slot-casting class, the Multiclass Spellcaster table for two or more,
/// and Pact Magic is a separate pool; the spell save DC, attack bonus and
/// spell counts are worked out per casting class.
///
/// Not modelled (the player overrides the values these change):
/// feats beyond the background's origin feat by name; Epic
/// Boons, Two-Weapon Fighting, Metamagic, Eldritch Invocations, Weapon Mastery
/// and Expertise; Jack of All Trades; speed bonuses (Fast Movement,
/// Unarmored Movement, Wood Elf); species lineages; weapon attacks and
/// damage; encumbrance; spell text, slot spending and always-prepared
/// subclass spells.
library;

import 'inventory.dart' show moneyEntries;
import 'ability_generation.dart';
import 'character_sheet.dart';
import 'feats.dart';
import 'class_resources.dart';
import 'errors.dart';
import 'held_bonuses.dart';
import 'models.dart';
import 'srd_rules.dart';

/// One casting class's spellcasting numbers (ADR-021 point 6).
typedef ClassCasting = ({
  String classKey,
  String ability,
  int saveDc,
  int attackBonus,
  int cantrips,
  int preparedSpells,
});

/// A sheet's numbers. Overridden values are in the typed fields; [derived]
/// keeps every overridable value before its override.
class SheetStats {
  const SheetStats({
    required this.level,
    required this.abilityScores,
    required this.modifiers,
    required this.proficiencyBonus,
    required this.savingThrows,
    required this.skills,
    required this.armorClass,
    required this.hitPointsMaximum,
    required this.hitDice,
    required this.speed,
    required this.initiative,
    required this.spellSaveDc,
    required this.spellAttackBonus,
    required this.spellSlots,
    this.pactSlots = const [0, 0, 0, 0, 0, 0, 0, 0, 0],
    this.hitDiceBySize = const {},
    this.armorClassSource = 'armor',
    this.casting = const [],
    this.casterLevel = 0,
    this.bardicInspiration,
    this.classResources = const {},
    required this.proficiencies,
    required this.inventory,
    required this.features,
    required this.levelFeatures,
    required this.derived,
  });

  /// The character level, 1 to 20.
  final int level;
  final AbilityScores abilityScores;
  final Map<String, int> modifiers;
  final int proficiencyBonus;

  /// Ability key to bonus.
  final Map<String, int> savingThrows;

  /// Skill key to bonus.
  final Map<String, int> skills;
  final int armorClass;
  final int hitPointsMaximum;

  /// `<level>d<die>`, such as `3d6`.
  final String hitDice;
  final int speed;

  /// The Dexterity modifier. Shown only; the mechanical state has no field
  /// for it.
  final int initiative;
  final int? spellSaveDc;
  final int? spellAttackBonus;

  /// Nine counts: slots of spell levels 1 to 9. A one-class Warlock's Pact
  /// Magic slots are here, as before multiclassing.
  final List<int> spellSlots;

  /// Nine counts: Pact Magic slots in a sheet with two or more classes, a
  /// pool apart from [spellSlots] (ADR-021 point 5). All zero otherwise.
  final List<int> pactSlots;

  /// Hit dice by die size: `{10: 5, 6: 2}`. A sheet's [hitDice] string is
  /// these, largest die first.
  final Map<int, int> hitDiceBySize;

  /// Which way of working out armor class was used: `armor`, `unarmored`,
  /// `barbarian-unarmored-defense`, `monk-unarmored-defense` or
  /// `draconic-sorcery` (ADR-021 point 8).
  final String armorClassSource;

  /// The spellcasting numbers of each casting class, in sheet order. The
  /// first one's save DC and attack bonus are [spellSaveDc] and
  /// [spellAttackBonus].
  final List<ClassCasting> casting;

  /// The Multiclass Spellcaster level, or 0 when fewer than two classes
  /// cast with the ordinary slot table.
  final int casterLevel;

  /// A bard's uses of Bardic Inspiration and the size of its die (#1086);
  /// null for a character who is no bard.
  final ({int uses, int die})? bardicInspiration;

  /// The most uses of each limited-use class feature (#1133), by resource
  /// key.
  final Map<String, int> classResources;
  final List<String> proficiencies;

  /// `Name`, `Name (x20)`, then `<n> GP`; equipped items first.
  final List<String> inventory;

  /// Species traits and the origin feat.
  final List<String> features;

  /// Class and subclass features of every class up to that class's level,
  /// in sheet order, [classKey] naming the class.
  final List<({String classKey, int level, String name})> levelFeatures;

  /// Every overridable value before any override, by stat path
  /// (`armor_class`, `saving_throws.dexterity`, `skills.stealth`, ...).
  final Map<String, int> derived;
}

/// Hit points at [level] for a [hitDie] class with Constitution modifier
/// [con]: the die's maximum at level 1, then die / 2 + 1 per level, each
/// level plus [con] and at least 1.
int hitPointsFor(int hitDie, int level, int con) {
  var total = 0;
  for (var n = 1; n <= level; n++) {
    final roll = n == 1 ? hitDie : hitDie ~/ 2 + 1;
    total += roll + con < 1 ? 1 : roll + con;
  }
  return total;
}

/// Hit points for [classes] (hit die and level, the starting class first)
/// with Constitution modifier [con]: the starting class's level 1 takes the
/// die's maximum, every other level of every class die / 2 + 1, each level
/// plus [con] and at least 1 (ADR-021 point 2). [rolled] gives the die
/// rolled for a level in place of the average (#1136, SRD 5.2.1,
/// `character-creation.md`, Gaining a Level).
int hitPointsForClasses(
  List<({int hitDie, int level})> classes,
  int con, {
  int? Function(int index, int level)? rolled,
}) {
  var total = 0;
  for (final (index, c) in classes.indexed) {
    for (var n = 1; n <= c.level; n++) {
      final roll = index == 0 && n == 1
          ? c.hitDie
          : rolled?.call(index, n) ?? c.hitDie ~/ 2 + 1;
      total += roll + con < 1 ? 1 : roll + con;
    }
  }
  return total;
}

/// [sheet]'s numbers under [rules]. Throws an [InvalidInputError] when the
/// sheet names a class, species or background the rules do not have.
SheetStats deriveSheet(CharacterSheet sheet, SrdRules rules) {
  final species = rules.speciesNamed(sheet.species);
  final background = rules.backgroundNamed(sheet.background);
  final entries = sheet.classes;
  final taken = <({SrdClass cls, String? subclass, int level})>[];
  for (final entry in entries) {
    final cls = rules.classNamed(entry.classKey);
    if (cls != null) {
      taken.add((cls: cls, subclass: entry.subclass, level: entry.level));
    }
  }
  if (taken.length != entries.length || species == null || background == null) {
    throw const InvalidInputError(
      'the character sheet names a class, species or background the SRD '
      'rules do not have',
    );
  }
  final multi = taken.length > 1;
  final start = taken.first.cls;
  final totalLevel = sheet.level;
  final scores = finalScores(sheet);
  final mods = {
    for (final ability in abilityKeys)
      ability: abilityModifier(scores[ability]!),
  };
  // Every class shares the proficiency bonus table; it is read at the total
  // level (ADR-021 point 1).
  final prof = start.level(totalLevel).proficiencyBonus;

  final derived = <String, int>{};
  final overrides = sheet.overrides;
  int pick(String stat, int value) {
    derived[stat] = value;
    return overrides[stat] ?? value;
  }

  // Saving throws: the starting class only once there is a second class.
  final saveProficient = multi
      ? start.savingThrows.toSet()
      : sheet.savingThrowProficiencies.toSet();
  final savingThrows = {
    for (final ability in abilityKeys)
      ability: pick(
        'saving_throws.$ability',
        mods[ability]! + (saveProficient.contains(ability) ? prof : 0),
      ),
  };
  final skillProficient = sheet.allSkills.toSet();
  final skills = {
    for (final skill in rules.skills)
      skill.key: pick(
        'skills.${skill.key}',
        mods[skill.ability]! + (skillProficient.contains(skill.key) ? prof : 0),
      ),
  };

  final rolls = sheet.hitRolls;
  var hp = hitPointsForClasses(
    [for (final c in taken) (hitDie: c.cls.hitDie, level: c.level)],
    mods['constitution']!,
    rolled: (index, level) => rolls[hitRollKey(taken[index].cls.key, level)],
  );
  // Dwarven Toughness: the SRD 5.2.1 Dwarf, and the SRD 5.1 Hill Dwarf.
  if (species.key == 'dwarf' || species.key == 'hill-dwarf') hp += totalLevel;
  for (final c in taken) {
    // Draconic Resilience counts Sorcerer levels only.
    if (c.cls.key == 'sorcerer' &&
        c.subclass == 'draconic-sorcery' &&
        c.level >= 3) {
      hp += c.level;
    }
  }
  final hitDiceBySize = <int, int>{};
  for (final c in taken) {
    hitDiceBySize[c.cls.hitDie] = (hitDiceBySize[c.cls.hitDie] ?? 0) + c.level;
  }
  final sizes = hitDiceBySize.keys.toList()..sort((a, b) => b.compareTo(a));
  final hitDice = [for (final d in sizes) '${hitDiceBySize[d]}d$d'].join('+');

  final hitPointsMaximum = pick('hit_points_maximum', hp);
  final ac = _armorClass(sheet, rules, taken, mods);
  final armorClass = pick('armor_class', ac.value);
  final speed = pick('speed', species.speed);

  // Spellcasting, per casting class (ADR-021 point 6). The first one's save
  // DC and attack bonus are the sheet's.
  final casting = <ClassCasting>[];
  for (final c in taken) {
    final spellcasting = c.cls.spellcasting;
    if (spellcasting == null) continue;
    final castingMod = mods[spellcasting.ability]!;
    final row = c.cls.level(c.level);
    final first = casting.isEmpty;
    casting.add((
      classKey: c.cls.key,
      ability: spellcasting.ability,
      saveDc: first
          ? pick('spell_save_dc', 8 + prof + castingMod)
          : 8 + prof + castingMod,
      attackBonus: first
          ? pick('spell_attack_bonus', prof + castingMod)
          : prof + castingMod,
      cantrips: row.cantrips,
      preparedSpells: row.preparedSpells,
    ));
  }
  final int? spellSaveDc = casting.isEmpty ? null : casting.first.saveDc;
  final int? spellAttackBonus = casting.isEmpty
      ? null
      : casting.first.attackBonus;

  // Spell slots (ADR-021 point 5). A one-class sheet is its class's own row,
  // as before multiclassing, Warlock's Pact slots included.
  var spellSlots = List<int>.filled(9, 0);
  var pactSlots = List<int>.filled(9, 0);
  var casterLevel = 0;
  if (!multi) {
    spellSlots = List.of(taken.first.cls.level(taken.first.level).spellSlots);
  } else {
    final slotCasters = [
      for (final c in taken)
        if (c.cls.spellcasting != null && c.cls.spellcasting!.kind != 'pact') c,
    ];
    if (slotCasters.length == 1) {
      final c = slotCasters.first;
      spellSlots = List.of(c.cls.level(c.level).spellSlots);
    } else if (slotCasters.length > 1) {
      casterLevel = [
        for (final c in slotCasters) c.cls.multiclass.casterLevelFor(c.level),
      ].fold(0, (a, b) => a + b).clamp(1, 20);
      spellSlots = List.of(rules.multiclassSlotsFor(casterLevel));
    }
    for (final c in taken) {
      if (c.cls.spellcasting?.kind == 'pact') {
        pactSlots = List.of(c.cls.level(c.level).spellSlots);
      }
    }
  }

  // Proficiencies: the starting class's, then what each later class gives.
  final proficiencies = <String>[];
  void addProficiency(String? text) {
    final value = text?.trim() ?? '';
    if (value.isEmpty || value == 'None' || proficiencies.contains(value)) {
      return;
    }
    proficiencies.add(value);
  }

  bool covered(String word) =>
      proficiencies.any((p) => p.toLowerCase().contains(word));

  addProficiency(start.weaponProficiencies);
  addProficiency(start.armorTraining);
  addProficiency(start.toolProficiencies);
  for (final c in taken.skip(1)) {
    final gain = c.cls.multiclass.proficiencies;
    for (final weapon in gain.weapons) {
      if (!covered(weapon.toLowerCase())) {
        addProficiency('${_title(weapon)} weapons');
      }
    }
    for (final armor in gain.armor) {
      if (!covered(armor.toLowerCase())) {
        addProficiency(
          armor == 'shield' ? 'Shields' : '${_title(armor)} armor',
        );
      }
    }
    gain.tools.forEach(addProficiency);
  }
  addProficiency(background.tool);
  // Tools taken with the Skilled feat (#1364).
  for (final one in sheet.feats) {
    for (final key in one.tools) {
      addProficiency(rules.item(key)?.name);
    }
  }
  sheet.otherProficiencies.forEach(addProficiency);

  final items = sheet.equipment;
  final inventory = [
    for (final item in [
      ...items.where((i) => i.equipped),
      ...items.where((i) => !i.equipped),
    ])
      item.quantity > 1 ? '${item.name} (x${item.quantity})' : item.name,
    ...moneyEntries(sheet.purse),
  ];

  final levelFeatures = [
    for (final c in taken)
      for (var n = 1; n <= c.level; n++) ...[
        for (final name in c.cls.level(n).features)
          (classKey: c.cls.key, level: n, name: name),
        for (final f in c.cls.subclass.features)
          if (f.level == n && c.subclass == c.cls.subclass.key)
            (classKey: c.cls.key, level: f.level, name: f.name),
      ],
  ];

  return SheetStats(
    level: totalLevel,
    abilityScores: AbilityScores.validate(scores),
    modifiers: mods,
    proficiencyBonus: prof,
    savingThrows: savingThrows,
    skills: skills,
    armorClass: armorClass,
    hitPointsMaximum: hitPointsMaximum,
    hitDice: hitDice,
    speed: speed,
    // Alert adds the proficiency bonus (#1136).
    initiative:
        mods['dexterity']! + (hasFeat(sheet, alertFeat, rules) ? prof : 0),
    spellSaveDc: spellSaveDc,
    spellAttackBonus: spellAttackBonus,
    spellSlots: List.unmodifiable(spellSlots),
    pactSlots: List.unmodifiable(pactSlots),
    hitDiceBySize: Map.unmodifiable(hitDiceBySize),
    armorClassSource: ac.source,
    casting: List.unmodifiable(casting),
    casterLevel: casterLevel,
    bardicInspiration: switch (bardLevelOf(sheet)) {
      0 => null,
      final level => (
        uses: bardicInspirationUses(scores['charisma']!),
        die: bardicInspirationDie(level),
      ),
    },
    classResources: classResourcesOf(sheet),
    proficiencies: proficiencies,
    inventory: inventory,
    features: [
      ...species.traits,
      'Origin feat: ${background.feat}',
      for (final one in sheet.feats) 'Feat: ${featName(one.feat, rules)}',
    ],
    levelFeatures: levelFeatures,
    derived: derived,
  );
}

String _title(String key) =>
    key.isEmpty ? key : '${key[0].toUpperCase()}${key.substring(1)}';

final _bonusInName = RegExp(r'^\+([1-3])\s+|,?\s*\+([1-3])$');

/// The `+1` to `+3` of an item's [name] (SRD 5.2.1, `magic-items.md`, Armor,
/// Shield and Weapon), or 0.
int magicBonus(String name) {
  final found = _bonusInName.firstMatch(name.trim());
  return int.parse(found?.group(1) ?? found?.group(2) ?? '0');
}

/// The listed item [item] is: its own, or for `+1 Chain Mail` the one its
/// name has under the bonus.
SrdItem? listedItem(SheetItem item, SrdRules rules) => item.item != null
    ? rules.item(item.item!)
    : enchantedBase(item.name, rules);

/// The listed item under the bonus of [name], or null without a bonus.
SrdItem? enchantedBase(String name, SrdRules rules) {
  if (magicBonus(name) == 0) return null;
  final plain = name.trim().replaceFirst(_bonusInName, '').toLowerCase();
  return rules.items
      .where((item) => item.name.toLowerCase() == plain)
      .firstOrNull;
}

/// The highest way of working out armor class the classes give, and which
/// it was (ADR-021 point 8). Worn armor is one way; without it, each class's
/// Unarmored Defense that applies is another and the highest is used. A
/// shield is added to any way that allows it.
({int value, String source}) _armorClass(
  CharacterSheet sheet,
  SrdRules rules,
  List<({SrdClass cls, String? subclass, int level})> taken,
  Map<String, int> mods,
) {
  SrdArmor? armor;
  SrdArmor? shield;
  var armorMagic = 0;
  var shieldMagic = 0;
  for (final item in sheet.equipment) {
    if (!item.equipped) continue;
    final worn = listedItem(item, rules)?.armor;
    if (worn == null) continue;
    if (worn.isShield) {
      if (shield != null) continue;
      shield = worn;
      shieldMagic = magicBonus(item.name);
    } else if (armor == null) {
      armor = worn;
      armorMagic = magicBonus(item.name);
    }
  }
  final dex = mods['dexterity']!;
  final shieldBonus = (shield?.base ?? 0) + shieldMagic;
  if (armor != null) {
    final cap = armor.dexCap;
    return (
      value:
          armor.base +
          (armor.addDex ? (cap != null && dex > cap ? cap : dex) : 0) +
          armorMagic +
          shieldBonus +
          // Defense, while wearing armor (#1348).
          (hasStyle(sheet, defenseStyle) ? 1 : 0),
      source: 'armor',
    );
  }
  final ways = <({int value, String source})>[];
  for (final c in taken) {
    if (c.cls.key == 'barbarian') {
      ways.add((
        value: 10 + dex + mods['constitution']!,
        source: 'barbarian-unarmored-defense',
      ));
    } else if (c.cls.key == 'monk' && shield == null) {
      ways.add((
        value: 10 + dex + mods['wisdom']!,
        source: 'monk-unarmored-defense',
      ));
    } else if (c.cls.key == 'sorcerer' &&
        c.subclass == 'draconic-sorcery' &&
        c.level >= 3) {
      ways.add((
        value: 10 + dex + mods['charisma']!,
        source: 'draconic-sorcery',
      ));
    }
  }
  var best = (value: 10 + dex, source: 'unarmored');
  if (ways.isNotEmpty) {
    best = ways.reduce((a, b) => b.value > a.value ? b : a);
  }
  return (value: best.value + shieldBonus, source: best.source);
}

/// The prefix of the resource keys that hold spell slots, one per level:
/// `spell_slots_1` to `spell_slots_9`.
const spellSlotResourcePrefix = 'spell_slots_';

/// The prefix of the resource keys that hold Pact Magic slots in a sheet
/// with two or more classes (ADR-021 point 5): `pact_slots_<n>`.
const pactSlotResourcePrefix = 'pact_slots_';

/// The prefix of the resource keys that hold hit dice by size when a sheet
/// has more than one size: `hit_dice_d10` (ADR-021 point 7).
const hitDiceResourcePrefix = hitDiceKeyPrefix;

/// A card's new `mechanical` state from [stats], starting from [existing]
/// (which may be empty). Conditions, languages, the audit history, other
/// resources and unknown keys are kept. Current hit points become the
/// maximum when they were not set or are above it. The result passes
/// `MechanicalState.validate`.
Map<String, dynamic> sheetMechanical(
  SheetStats stats,
  Map<String, dynamic> existing,
) {
  final multiSize = stats.hitDiceBySize.length > 1;
  bool derivedKey(String key) =>
      key.startsWith(spellSlotResourcePrefix) ||
      key.startsWith(pactSlotResourcePrefix) ||
      key.startsWith(hitDiceResourcePrefix) ||
      key == bardicInspirationResource ||
      classResourceKeys.contains(key) ||
      key.startsWith(initiateResourcePrefix) ||
      // One typed by hand under another spelling.
      stats.classResources.containsKey(
        key.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_'),
      );
  final resources = <String, dynamic>{
    for (final entry in ((existing['resources'] as Map?) ?? const {}).entries)
      if (!derivedKey(entry.key as String)) entry.key as String: entry.value,
    for (var i = 0; i < stats.spellSlots.length; i++)
      if (stats.spellSlots[i] > 0)
        '$spellSlotResourcePrefix${i + 1}': stats.spellSlots[i],
    for (var i = 0; i < stats.pactSlots.length; i++)
      if (stats.pactSlots[i] > 0)
        '$pactSlotResourcePrefix${i + 1}': stats.pactSlots[i],
    if (multiSize)
      for (final entry in stats.hitDiceBySize.entries)
        '$hitDiceResourcePrefix${entry.key}': entry.value,
    bardicInspirationResource: ?stats.bardicInspiration?.uses,
    ...stats.classResources,
  };
  final current = existing['hit_points_current'];
  final maximum = stats.hitPointsMaximum < 0 ? 0 : stats.hitPointsMaximum;
  return {
    ...existing,
    'ability_scores': stats.abilityScores.json,
    'level': stats.level,
    'proficiency_bonus': stats.proficiencyBonus,
    'armor_class': stats.armorClass < 0 ? 0 : stats.armorClass,
    'hit_points_maximum': maximum,
    'hit_points_current': current is int && current >= 0 && current <= maximum
        ? current
        : maximum,
    'hit_dice': stats.hitDice,
    if (multiSize) 'hit_dice_spent': null,
    'speed': stats.speed < 0 ? 0 : stats.speed,
    'saving_throws': stats.savingThrows,
    'skills': stats.skills,
    'proficiencies': stats.proficiencies,
    'inventory': stats.inventory,
    'resources': resources,
  };
}
