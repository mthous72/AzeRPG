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
/// Not modelled (the player overrides the values these change):
/// multiclassing; feats beyond the background's origin feat by name; Epic
/// Boons, Fighting Styles, Metamagic, Eldritch Invocations, Weapon Mastery
/// and Expertise; Jack of All Trades; speed bonuses (Fast Movement,
/// Unarmored Movement, Wood Elf); species lineages; weapon attacks and
/// damage; encumbrance; spell text, slot spending and always-prepared
/// subclass spells.
library;

import 'ability_generation.dart';
import 'character_sheet.dart';
import 'errors.dart';
import 'models.dart';
import 'srd_rules.dart';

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

  /// Nine counts: slots of spell levels 1 to 9.
  final List<int> spellSlots;
  final List<String> proficiencies;

  /// `Name`, `Name (x20)`, then `<n> GP`; equipped items first.
  final List<String> inventory;

  /// Species traits and the origin feat.
  final List<String> features;

  /// Class and subclass features up to the sheet's level, by level.
  final List<({int level, String name})> levelFeatures;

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

/// [sheet]'s numbers under [rules]. Throws an [InvalidInputError] when the
/// sheet names a class, species or background the rules do not have.
SheetStats deriveSheet(CharacterSheet sheet, SrdRules rules) {
  final cls = rules.classNamed(sheet.classKey);
  final species = rules.speciesNamed(sheet.species);
  final background = rules.backgroundNamed(sheet.background);
  if (cls == null || species == null || background == null) {
    throw const InvalidInputError(
      'the character sheet names a class, species or background the SRD '
      'rules do not have',
    );
  }
  final row = cls.level(sheet.level);
  final scores = finalScores(sheet);
  final mods = {
    for (final ability in abilityKeys)
      ability: abilityModifier(scores[ability]!),
  };
  final prof = row.proficiencyBonus;
  final draconic = sheet.subclass == 'draconic-sorcery' && sheet.level >= 3;

  final derived = <String, int>{};
  final overrides = sheet.overrides;
  int pick(String stat, int value) {
    derived[stat] = value;
    return overrides[stat] ?? value;
  }

  final saveProficient = sheet.savingThrowProficiencies.toSet();
  final savingThrows = {
    for (final ability in abilityKeys)
      ability: pick(
        'saving_throws.$ability',
        mods[ability]! + (saveProficient.contains(ability) ? prof : 0),
      ),
  };
  final skillProficient = sheet.skillProficiencies.toSet();
  final skills = {
    for (final skill in rules.skills)
      skill.key: pick(
        'skills.${skill.key}',
        mods[skill.ability]! + (skillProficient.contains(skill.key) ? prof : 0),
      ),
  };

  var hp = hitPointsFor(cls.hitDie, sheet.level, mods['constitution']!);
  if (species.key == 'dwarf') hp += sheet.level;
  if (draconic) hp += sheet.level;

  final hitPointsMaximum = pick('hit_points_maximum', hp);
  final armorClass = pick('armor_class', _armorClass(sheet, rules, cls, mods));
  final speed = pick('speed', species.speed);

  int? spellSaveDc;
  int? spellAttackBonus;
  final casting = cls.spellcasting;
  if (casting != null) {
    final castingMod = mods[casting.ability]!;
    spellSaveDc = pick('spell_save_dc', 8 + prof + castingMod);
    spellAttackBonus = pick('spell_attack_bonus', prof + castingMod);
  }

  final proficiencies = <String>[];
  void addProficiency(String? text) {
    final value = text?.trim() ?? '';
    if (value.isEmpty || value == 'None' || proficiencies.contains(value)) {
      return;
    }
    proficiencies.add(value);
  }

  addProficiency(cls.weaponProficiencies);
  addProficiency(cls.armorTraining);
  addProficiency(cls.toolProficiencies);
  addProficiency(background.tool);
  sheet.otherProficiencies.forEach(addProficiency);

  final items = sheet.equipment;
  final inventory = [
    for (final item in [
      ...items.where((i) => i.equipped),
      ...items.where((i) => !i.equipped),
    ])
      item.quantity > 1 ? '${item.name} (x${item.quantity})' : item.name,
    if (sheet.gold > 0) '${sheet.gold} GP',
  ];

  final levelFeatures = [
    for (var n = 1; n <= sheet.level; n++) ...[
      for (final name in cls.level(n).features) (level: n, name: name),
      for (final f in cls.subclass.features)
        if (f.level == n && sheet.subclass == cls.subclass.key) f,
    ],
  ];

  return SheetStats(
    level: sheet.level,
    abilityScores: AbilityScores.validate(scores),
    modifiers: mods,
    proficiencyBonus: prof,
    savingThrows: savingThrows,
    skills: skills,
    armorClass: armorClass,
    hitPointsMaximum: hitPointsMaximum,
    hitDice: '${sheet.level}d${cls.hitDie}',
    speed: speed,
    initiative: mods['dexterity']!,
    spellSaveDc: spellSaveDc,
    spellAttackBonus: spellAttackBonus,
    spellSlots: List.unmodifiable(row.spellSlots),
    proficiencies: proficiencies,
    inventory: inventory,
    features: [...species.traits, 'Origin feat: ${background.feat}'],
    levelFeatures: levelFeatures,
    derived: derived,
  );
}

int _armorClass(
  CharacterSheet sheet,
  SrdRules rules,
  SrdClass cls,
  Map<String, int> mods,
) {
  SrdArmor? armor;
  SrdArmor? shield;
  for (final item in sheet.equipment) {
    if (!item.equipped || item.item == null) continue;
    final worn = rules.item(item.item!)?.armor;
    if (worn == null) continue;
    if (worn.isShield) {
      shield ??= worn;
    } else {
      armor ??= worn;
    }
  }
  final dex = mods['dexterity']!;
  int ac;
  if (armor != null) {
    final cap = armor.dexCap;
    ac =
        armor.base +
        (armor.addDex ? (cap != null && dex > cap ? cap : dex) : 0);
  } else {
    ac = 10 + dex;
    if (cls.key == 'barbarian') {
      ac += mods['constitution']!;
    } else if (cls.key == 'monk' && shield == null) {
      ac += mods['wisdom']!;
    } else if (sheet.subclass == 'draconic-sorcery' && sheet.level >= 3) {
      ac += mods['charisma']!;
    }
  }
  if (shield != null) ac += shield.base;
  return ac;
}

/// The prefix of the resource keys that hold spell slots, one per level:
/// `spell_slots_1` to `spell_slots_9`.
const spellSlotResourcePrefix = 'spell_slots_';

/// A card's new `mechanical` state from [stats], starting from [existing]
/// (which may be empty). Conditions, languages, the audit history, other
/// resources and unknown keys are kept. Current hit points become the
/// maximum when they were not set or are above it. The result passes
/// `MechanicalState.validate`.
Map<String, dynamic> sheetMechanical(
  SheetStats stats,
  Map<String, dynamic> existing,
) {
  final resources = <String, dynamic>{
    for (final entry in ((existing['resources'] as Map?) ?? const {}).entries)
      if (!(entry.key as String).startsWith(spellSlotResourcePrefix))
        entry.key as String: entry.value,
    for (var i = 0; i < stats.spellSlots.length; i++)
      if (stats.spellSlots[i] > 0)
        '$spellSlotResourcePrefix${i + 1}': stats.spellSlots[i],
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
    'speed': stats.speed < 0 ? 0 : stats.speed,
    'saving_throws': stats.savingThrows,
    'skills': stats.skills,
    'proficiencies': stats.proficiencies,
    'inventory': stats.inventory,
    'resources': resources,
  };
}
