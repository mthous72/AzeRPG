/// A character's numbers for checks (#565): ability scores, proficiency
/// bonus, and skill and saving throw totals, all from one current
/// mechanical state.
///
/// The state is the character's current one in a campaign (see
/// `campaignMechanicalState`, #515): the campaign card's sheet values, which
/// a level-up or an override changes at once, with the hit points and
/// conditions the story left. A fifth edition sheet (#406) writes its skill
/// and saving throw totals into that state, overrides included (see
/// `sheetMechanical`), so Expertise, Jack of All Trades and any other bonus
/// the player typed in count.
///
/// Meant as the one source of these numbers, for the check the engine rolls
/// and for what a turn's prompt says the character can do (#566).
library;

import 'check_decision.dart' show checkAbilities;
import 'magic_items.dart' show itemSaveBonus;
import 'ability_generation.dart';
import 'character_sheet.dart';
import 'check_advantage.dart';
import 'models.dart';
import 'spell_dice.dart';

/// The ability score used for a character with no scores recorded.
const defaultAbilityScore = 10;

/// The ability each skill of the SRD 5.2.1 rules uses, by skill key (see
/// [skillKey]). The same as the bundled rules data's skills.
const skillAbilities = <String, String>{
  'acrobatics': 'dexterity',
  'animal-handling': 'wisdom',
  'arcana': 'intelligence',
  'athletics': 'strength',
  'deception': 'charisma',
  'history': 'intelligence',
  'insight': 'wisdom',
  'intimidation': 'charisma',
  'investigation': 'intelligence',
  'medicine': 'wisdom',
  'nature': 'intelligence',
  'perception': 'wisdom',
  'performance': 'charisma',
  'persuasion': 'charisma',
  'religion': 'intelligence',
  'sleight-of-hand': 'dexterity',
  'stealth': 'dexterity',
  'survival': 'wisdom',
};

/// The name the SRD 5.2.1 rules give each skill of [skillAbilities], by
/// skill key: the form a check is shown with (#686).
const skillNames = <String, String>{
  'acrobatics': 'Acrobatics',
  'animal-handling': 'Animal Handling',
  'arcana': 'Arcana',
  'athletics': 'Athletics',
  'deception': 'Deception',
  'history': 'History',
  'insight': 'Insight',
  'intimidation': 'Intimidation',
  'investigation': 'Investigation',
  'medicine': 'Medicine',
  'nature': 'Nature',
  'perception': 'Perception',
  'performance': 'Performance',
  'persuasion': 'Persuasion',
  'religion': 'Religion',
  'sleight-of-hand': 'Sleight of Hand',
  'stealth': 'Stealth',
  'survival': 'Survival',
};

const _abilityAbbreviations = {
  'str': 'strength',
  'dex': 'dexterity',
  'con': 'constitution',
  'int': 'intelligence',
  'wis': 'wisdom',
  'cha': 'charisma',
};

/// [name] as a skill key of the SRD data: lower case, with runs of spaces,
/// hyphens and underscores made one hyphen (`Sleight of Hand` is
/// `sleight-of-hand`).
String skillKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '-');

/// [name] as an ability key (`Dexterity` and `DEX` are `dexterity`).
String abilityKey(String name) {
  final key = name.trim().toLowerCase();
  return _abilityAbbreviations[key] ?? key;
}

/// A character's numbers for checks. See the library comment.
class CheckStats {
  const CheckStats._({
    required this.abilityScores,
    required this.proficiencyBonus,
    required this.skills,
    required this.savingThrows,
    required this.skillProficiencies,
    required this.savingThrowProficiencies,
    required this.conditions,
    required this.stealthArmor,
    this.overrides = const {},
    this.revivalPenalty = 0,
    this.blessed = false,
    this.baned = false,
  });

  /// No numbers: every score is [defaultAbilityScore] and nothing adds.
  static const none = CheckStats._(
    abilityScores: null,
    proficiencyBonus: null,
    skills: {},
    savingThrows: {},
    skillProficiencies: {},
    savingThrowProficiencies: {},
    conditions: [],
    stealthArmor: null,
  );

  /// The numbers of [state], a character's current mechanical state, with
  /// the proficiencies [sheet] marks, when the character has a fifth edition
  /// sheet. Skill and saving throw names are matched as [skillKey] and
  /// [abilityKey] make them. Its conditions and the sheet's worn armor
  /// give a check advantage or disadvantage (see `checkAdvantage`, #571).
  factory CheckStats.of(
    MechanicalState state, {
    CharacterSheet? sheet,
  }) => CheckStats._(
    abilityScores: state.abilityScores,
    proficiencyBonus: state.proficiencyBonus,
    skills: {
      for (final MapEntry(:key, :value) in state.skills.entries)
        skillKey(key): value,
    },
    savingThrows: _saves(state),
    skillProficiencies: {
      for (final skill in sheet?.allSkills ?? const <String>[]) skillKey(skill),
    },
    savingThrowProficiencies: {
      for (final ability in sheet?.savingThrowProficiencies ?? const <String>[])
        abilityKey(ability),
    },
    conditions: state.conditions,
    stealthArmor: _stealthArmor(sheet),
    overrides: {...?sheet?.overrides.keys},
    revivalPenalty: state.revivalPenalty,
    blessed: isBlessed(state),
    baned: isBaned(state),
  );

  /// The stats the sheet's player overrides (#879), by the sheet's own
  /// names, such as `skills.stealth` and `saving_throws.dexterity`: a
  /// skill or save total that holds one is the player's number, not the
  /// derived one.
  final Set<String> overrides;

  /// What Raise Dead still takes from each d20 roll (#1331).
  final int revivalPenalty;

  /// Under Bless or Bane (#1134), which change a saving throw.
  final bool blessed;
  final bool baned;

  /// The character's scores, or null when none are recorded.
  final AbilityScores? abilityScores;

  /// The character's proficiency bonus, or null when none is recorded.
  final int? proficiencyBonus;

  /// Skill totals by skill key: modifier, proficiency and any override.
  final Map<String, int> skills;

  /// Saving throw totals by ability key, likewise.
  final Map<String, int> savingThrows;

  /// The skill keys the sheet marks proficient; empty without a sheet.
  final Set<String> skillProficiencies;

  /// The abilities whose saving throws the sheet marks proficient.
  final Set<String> savingThrowProficiencies;

  /// The score of [ability], or [defaultAbilityScore] when none is recorded.
  int score(String ability) =>
      abilityScores?.json[abilityKey(ability)] as int? ?? defaultAbilityScore;

  /// The modifier of [ability]'s [score].
  int modifier(String ability) => abilityModifier(score(ability));

  /// The total of the skill [name], or null when the state has none.
  int? skill(String name) => skills[skillKey(name)];

  /// The total of [ability]'s saving throw, or null when the state has none.
  int? save(String ability) => savingThrows[abilityKey(ability)];

  /// The character's conditions, as the story left them.
  final List<String> conditions;

  /// The name of the worn armor that gives disadvantage on Dexterity
  /// (Stealth) checks (see [stealthDisadvantageArmor]), or null when the
  /// character wears none or has no sheet.
  final String? stealthArmor;
}

/// [state]'s saving throw totals, with what its attuned items add to every
/// one of them (#1135).
Map<String, int> _saves(MechanicalState state) {
  final saves = {
    for (final MapEntry(:key, :value) in state.savingThrows.entries)
      abilityKey(key): value,
  };
  final bonus = itemSaveBonus(state);
  if (bonus == 0) return saves;
  return {
    for (final ability in checkAbilities)
      ability:
          (saves[ability] ??
              abilityModifier(
                state.abilityScores?.json[ability] as int? ??
                    defaultAbilityScore,
              )) +
          bonus,
  };
}

/// The name of the first equipped item of [sheet] that is armor in
/// [stealthDisadvantageArmor], or null.
String? _stealthArmor(CharacterSheet? sheet) {
  for (final item in sheet?.equipment ?? const <SheetItem>[]) {
    if (item.equipped && stealthDisadvantageArmor.contains(item.item)) {
      return item.name;
    }
  }
  return null;
}
