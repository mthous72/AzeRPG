/// Feats (#1136, SRD 5.2.1 `feats.md`): which a character has, which they
/// may take, what they do in play and what is still to choose.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'dart:math' as math;

import 'ability_generation.dart';
import 'character_sheet.dart';
import 'srd_rules.dart';

const alertFeat = 'alert';
const savageAttackerFeat = 'savage-attacker';
const skilledFeat = 'skilled';
const grapplerFeat = 'grappler';

/// How many skills one Skilled feat gives.
const skilledSkillCount = 3;

/// The abilities the Grappler feat may raise by 1.
const grapplerAbilities = ['strength', 'dexterity'];

const combatProwessBoon = 'boon-of-combat-prowess';
const irresistibleBoon = 'boon-of-irresistible-offense';
const spellRecallBoon = 'boon-of-spell-recall';

/// The Epic Boons (#1364, SRD 5.2.1 `feats.md`), from level 19. Each raises
/// a score by 1; beyond that the engine rolls only Combat Prowess and
/// Irresistible Offense.
const epicBoons = [
  combatProwessBoon,
  'boon-of-dimensional-travel',
  'boon-of-fate',
  irresistibleBoon,
  spellRecallBoon,
  'boon-of-the-night-spirit',
  'boon-of-truesight',
];

/// The abilities the feat [key] may raise by 1; empty when it raises none.
List<String> featAbilities(String key) => switch (key) {
  grapplerFeat || irresistibleBoon => grapplerAbilities,
  spellRecallBoon => const ['intelligence', 'wisdom', 'charisma'],
  _ when epicBoons.contains(key) => abilityKeys,
  _ => const [],
};

/// The feats [sheet]'s classes give at level 19 beside their score points.
int boonSlots(CharacterSheet sheet, SrdRules rules) => [
  for (final one in sheet.classes)
    if (one.level >= 19 &&
        (rules
                .classNamed(one.classKey)
                ?.level(19)
                .features
                .contains('Epic Boon') ??
            false))
      one,
].length;

const magicInitiateFeat = 'magic-initiate';

/// The class lists Magic Initiate draws from, and the abilities it casts
/// with.
const initiateLists = ['cleric', 'druid', 'wizard'];
const initiateAbilities = ['intelligence', 'wisdom', 'charisma'];

/// The list [sheet]'s background fixes for Magic Initiate, such as
/// `Magic Initiate (Cleric)`, or null.
String? backgroundInitiateList(CharacterSheet sheet, SrdRules rules) {
  if (backgroundFeatKey(sheet, rules) != magicInitiateFeat) return null;
  final name = rules.backgroundNamed(sheet.background)?.feat ?? '';
  final list = RegExp(r'\((\w+)\)').firstMatch(name)?.group(1)?.toLowerCase();
  return initiateLists.contains(list) ? list : null;
}

/// The feats that can be picked in place of an Ability Score Improvement.
/// The Fighting Styles are chosen apart. Alert's initiative swap is not
/// modelled (#1364): initiative is rolled as the fight starts, with no
/// point at which to ask for a swap.
const pickableFeats = [
  alertFeat,
  savageAttackerFeat,
  skilledFeat,
  grapplerFeat,
  magicInitiateFeat,
  ...epicBoons,
];

const archeryStyle = 'archery';
const defenseStyle = 'defense';
const greatWeaponStyle = 'great-weapon-fighting';

/// The Fighting Styles that can be picked (#1348). Two-Weapon Fighting is
/// left out, the engine rolling no off-hand attack.
const pickableStyles = [archeryStyle, defenseStyle, greatWeaponStyle];

/// How many Fighting Styles [sheet]'s classes give (SRD 5.2.1,
/// `classes.md`): a Champion a second at level 7.
int fightingStyleAllowance(CharacterSheet sheet) => [
  for (final one in sheet.classes)
    switch (one.classKey) {
      'fighter' => one.subclass == 'champion' && one.level >= 7 ? 2 : 1,
      'paladin' || 'ranger' => one.level >= 2 ? 1 : 0,
      _ => 0,
    },
].fold(0, (a, b) => a + b);

/// Whether [sheet] fights in the style [key], which its classes must still
/// give it.
bool hasStyle(CharacterSheet? sheet, String key) =>
    sheet != null &&
    sheet.fightingStyles.take(fightingStyleAllowance(sheet)).contains(key);

/// The weapons whose mastery property the engine rolls (#1348, SRD 5.2.1
/// `equipment.md`). Cleave, Push, Slow and Nick need places, movement or
/// an off-hand attack, which it does not track.
const weaponMasteries = {
  'glaive': 'graze',
  'greatsword': 'graze',
  'flail': 'sap',
  'longsword': 'sap',
  'mace': 'sap',
  'morningstar': 'sap',
  'spear': 'sap',
  'war-pick': 'sap',
  'battleaxe': 'topple',
  'lance': 'topple',
  'maul': 'topple',
  'quarterstaff': 'topple',
  'trident': 'topple',
  'blowgun': 'vex',
  'dart': 'vex',
  'hand-crossbow': 'vex',
  'handaxe': 'vex',
  'pistol': 'vex',
  'rapier': 'vex',
  'shortbow': 'vex',
  'shortsword': 'vex',
};

/// How many weapons' masteries [sheet]'s classes let it use (SRD 5.2.1,
/// `classes.md`, Weapon Mastery).
int weaponMasteryAllowance(CharacterSheet sheet) => [
  for (final one in sheet.classes)
    switch (one.classKey) {
      'barbarian' => one.level >= 10 ? 4 : (one.level >= 4 ? 3 : 2),
      'fighter' =>
        one.level >= 16 ? 6 : (one.level >= 10 ? 5 : (one.level >= 4 ? 4 : 3)),
      'paladin' || 'ranger' || 'rogue' => 2,
      _ => 0,
    },
].fold(0, (a, b) => a + b);

/// The mastery property [sheet] uses with the weapon [key], or null.
String? masteryOf(CharacterSheet? sheet, String key) =>
    sheet != null &&
        sheet.weaponMasteries.take(weaponMasteryAllowance(sheet)).contains(key)
    ? weaponMasteries[key]
    : null;

/// The key of the feat [sheet]'s background gives, or null. A background's
/// feat may name a choice, as in `Magic Initiate (Cleric)`.
String? backgroundFeatKey(CharacterSheet sheet, SrdRules? rules) {
  final name = rules?.backgroundNamed(sheet.background)?.feat;
  if (name == null) return null;
  return name
      .replaceFirst(RegExp(r'\s*\(.*\)$'), '')
      .toLowerCase()
      .replaceAll(' ', '-');
}

/// Whether [sheet] has the feat [key], from its background or a choice.
bool hasFeat(CharacterSheet? sheet, String key, SrdRules? rules) =>
    sheet != null &&
    (backgroundFeatKey(sheet, rules) == key ||
        sheet.feats.any((one) => one.feat == key));

/// The name of the feat [key], as the rules data has it.
String featName(String key, SrdRules rules) {
  for (final feat in rules.feats) {
    if (feat.key == key) return feat.name;
  }
  return key;
}

/// Why [sheet] may not take the feat [key], or null when it may.
String? featBar(CharacterSheet sheet, String key, SrdRules rules) {
  if (!pickableFeats.contains(key)) return 'That feat cannot be picked.';
  if (key != skilledFeat && hasFeat(sheet, key, rules)) {
    return '${featName(key, rules)} can be taken once.';
  }
  if (key == grapplerFeat) {
    final scores = finalScores(sheet);
    if (sheet.level < 4 || grapplerAbilities.every((a) => scores[a]! < 13)) {
      return 'Grappler needs level 4 and Strength or Dexterity 13.';
    }
  }
  return _boonBar(sheet, key, rules);
}

String? _boonBar(CharacterSheet sheet, String key, SrdRules rules) {
  if (!epicBoons.contains(key)) return null;
  if (sheet.level < 19) return '${featName(key, rules)} needs level 19.';
  if (key == spellRecallBoon &&
      !sheet.classes.any(
        (one) => rules.classNamed(one.classKey)?.spellcasting != null,
      )) {
    return '${featName(key, rules)} needs Spellcasting.';
  }
  return null;
}

/// The Ability Score Improvement points [sheet]'s classes give: two for each
/// time one is offered.
int improvementAllowance(CharacterSheet sheet, SrdRules rules) => [
  for (final one in sheet.classes)
    if (rules.classNamed(one.classKey) case final cls?)
      improvementPoints(cls, one.level),
].fold(0, (a, b) => a + b);

/// The points still to spend: each feat taken beyond the level 19 ones uses
/// two.
int unspentImprovementPoints(CharacterSheet sheet, SrdRules rules) =>
    improvementAllowance(sheet, rules) -
    2 * math.max<int>(0, sheet.feats.length - boonSlots(sheet, rules)) -
    sheet.improvements.values.fold(0, (a, b) => a + b);

/// What is wrong with the feats [sheet] has taken.
List<String> featProblems(CharacterSheet sheet, SrdRules rules) {
  final problems = <String>[];
  final taken = sheet.feats;
  if (taken.isEmpty) return problems;
  final allowed = improvementAllowance(sheet, rules);
  final spent =
      2 * math.max<int>(0, taken.length - boonSlots(sheet, rules)) +
      sheet.improvements.values.fold(0, (a, b) => a + b);
  if (spent > allowed) {
    problems.add(
      'Too many feats and Ability Score Improvement points: a feat takes '
      'the place of two points.',
    );
  }
  final background = backgroundFeatKey(sheet, rules);
  final seen = <String>{?background};
  for (final one in taken) {
    final name = featName(one.feat, rules);
    if (!pickableFeats.contains(one.feat)) {
      problems.add('$name cannot be picked.');
      continue;
    }
    if (!seen.add(one.feat) && one.feat != skilledFeat) {
      problems.add('$name can be taken once.');
    }
    if (_boonBar(sheet, one.feat, rules) case final bar?) problems.add(bar);
    if (epicBoons.contains(one.feat) &&
        !featAbilities(one.feat).contains(one.ability)) {
      problems.add('$name: choose the score it raises.');
    }
    if (one.feat == grapplerFeat) {
      final scores = finalScores(sheet);
      if (sheet.level < 4 || grapplerAbilities.every((a) => scores[a]! < 13)) {
        problems.add('Grappler needs level 4 and Strength or Dexterity 13.');
      }
    }
    if (one.feat == skilledFeat &&
        (one.skills.length + one.tools.length > skilledSkillCount ||
            one.skills.any((k) => rules.skill(k) == null) ||
            one.tools.any((k) => rules.item(k)?.category != 'tools'))) {
      problems.add('Skilled gives $skilledSkillCount skills or tools.');
    }
  }
  return problems;
}

/// What [sheet] has still to choose (#1136): score points or a feat, a
/// feat's own picks, and spells. A sheet with these can still be used.
List<String> unspentChoices(CharacterSheet sheet, SrdRules rules) {
  final left = <String>[];
  final points = unspentImprovementPoints(sheet, rules);
  if (points > 0) {
    left.add(
      points >= 2
          ? 'Choose an Ability Score Improvement or a feat '
                '($points points unspent).'
          : 'Spend $points Ability Score Improvement point.',
    );
  }
  for (final one in sheet.feats) {
    if (one.feat == grapplerFeat && one.ability == null) {
      left.add('Grappler: choose Strength or Dexterity.');
    }
    if (epicBoons.contains(one.feat) && one.ability == null) {
      left.add('${featName(one.feat, rules)}: choose the score it raises.');
    }
    final picked = one.skills.length + one.tools.length;
    if (one.feat == skilledFeat && picked < skilledSkillCount) {
      left.add(
        'Skilled: choose ${skilledSkillCount - picked} more '
        'skill${picked == skilledSkillCount - 1 ? '' : 's'} or '
        'tool${picked == skilledSkillCount - 1 ? '' : 's'}.',
      );
    }
  }
  var cantrips = 0;
  var prepared = 0;
  for (final one in sheet.classes) {
    final cls = rules.classNamed(one.classKey);
    if (cls?.spellcasting == null) continue;
    cantrips += cls!.level(one.level).cantrips;
    prepared += cls.level(one.level).preparedSpells;
  }
  for (final chosen in sheet.spells) {
    final spell = rules.spell(chosen.spell);
    if (spell == null) continue;
    spell.level == 0 ? cantrips-- : prepared--;
  }
  if (cantrips > 0) {
    left.add('Choose $cantrips more cantrip${cantrips == 1 ? '' : 's'}.');
  }
  if (prepared > 0) {
    left.add('Choose $prepared more spell${prepared == 1 ? '' : 's'}.');
  }
  return left;
}
