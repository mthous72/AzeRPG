/// A campaign's engine rules (#670, part 2): the D&D 5e rules the engine
/// computes itself for a check, which house rules text cannot change, each
/// with a setting whose default is the SRD 5.2.1 rule.
///
/// - [EngineRules.conditionDisadvantage]: poisoned and frightened give
///   disadvantage on ability checks (#571).
/// - [EngineRules.autoFailSaves]: paralyzed, petrified, stunned and
///   unconscious characters automatically fail Strength and Dexterity saving
///   throws (#877).
/// - [EngineRules.armorStealthDisadvantage]: worn armor whose rules say so
///   gives disadvantage on Dexterity (Stealth) checks (#571).
/// - [EngineRules.exhaustionPenalty]: exhaustion takes 2 per level from
///   every d20 test (#571).
/// - [EngineRules.exhaustionRecovery]: a long rest lowers exhaustion by one
///   level (#878).
/// - [EngineRules.situationalAdvantage]: the model may say the situation
///   gives a check advantage or disadvantage (#571).
/// - [EngineRules.dcAdjustment]: added to every check's target number, from
///   [minDcAdjustment] to [maxDcAdjustment].
/// - [EngineRules.levelUpBy]: whether the player character levels up when the
///   story finishes an act ([LevelUpBy.milestones]) or when its experience
///   points reach the next threshold ([LevelUpBy.experience], #801).
/// - [EngineRules.awardLimits]: the story's gold and XP a turn are limited by
///   the player character's level, and listed items go for their price
///   (#1122).
/// - [EngineRules.encumbrance]: carrying too much, or armor too heavy for
///   one's Strength, slows a character (#1135). Off by default.
///
/// The default, [EngineRules.standard], plays exactly as before engine
/// rules: a campaign stores them only when they differ from it. A check
/// made under a changed rule says so (see `CheckAdvantage.houseRules`).
///
/// The backend has no engine rules (ADR-009), so this has no parity
/// fixtures.
library;

/// The lowest [EngineRules.dcAdjustment].
const minDcAdjustment = -5;

/// The highest [EngineRules.dcAdjustment].
const maxDcAdjustment = 5;

/// How a campaign levels the player character up (#801).
abstract final class LevelUpBy {
  /// One level for each act the story finishes (#572).
  static const milestones = 'milestones';

  /// The story awards XP, and each threshold is a level.
  static const experience = 'experience';

  static const values = [milestones, experience];
}

/// Whether a turn's new places go on the map by themselves or ask the
/// player first (#804).
abstract final class NewPlaces {
  /// Every new place the player may know goes on the map.
  static const auto = 'auto';

  /// A new place the player may know is only suggested; the player adds it
  /// to the map or skips it.
  static const ask = 'ask';

  static const values = [auto, ask];
}

/// A campaign's engine rules. See the library comment.
class EngineRules {
  const EngineRules({
    this.conditionDisadvantage = true,
    this.autoFailSaves = true,
    this.armorStealthDisadvantage = true,
    this.exhaustionPenalty = true,
    this.exhaustionRecovery = true,
    this.situationalAdvantage = true,
    this.dcAdjustment = 0,
    this.levelUpBy = LevelUpBy.milestones,
    this.newPlaces = NewPlaces.auto,
    this.ignoreMulticlassPrerequisites = false,
    this.awardLimits = true,
    this.encumbrance = false,
  });

  /// The rules as written: every rule on, and no change to the target.
  static const standard = EngineRules();

  /// The rules [json] holds, as [toJson] writes them. A key that is
  /// missing, unknown or of the wrong type keeps the default, and a
  /// [dcAdjustment] out of range is brought into it; anything that is not
  /// a map is [standard]. So any stored value reads.
  factory EngineRules.fromJson(Object? json) {
    if (json is! Map) return standard;
    bool flag(String key) => switch (json[key]) {
      final bool value => value,
      _ => true,
    };
    final dc = json[_dcAdjustment];
    return EngineRules(
      conditionDisadvantage: flag(_conditions),
      autoFailSaves: flag(_autoFail),
      armorStealthDisadvantage: flag(_armor),
      exhaustionPenalty: flag(_exhaustion),
      exhaustionRecovery: flag(_exhaustionRecovery),
      situationalAdvantage: flag(_situation),
      dcAdjustment: dc is num && dc.isFinite
          ? dc.round().clamp(minDcAdjustment, maxDcAdjustment)
          : 0,
      levelUpBy: json[_levelUpBy] == LevelUpBy.experience
          ? LevelUpBy.experience
          : LevelUpBy.milestones,
      newPlaces: json[_newPlaces] == NewPlaces.ask
          ? NewPlaces.ask
          : NewPlaces.auto,
      ignoreMulticlassPrerequisites: json[_ignorePrerequisites] == true,
      awardLimits: flag(_awardLimits),
      encumbrance: json[_encumbrance] == true,
    );
  }

  static const _conditions = 'condition_disadvantage';
  static const _autoFail = 'auto_fail_saves';
  static const _armor = 'armor_stealth_disadvantage';
  static const _exhaustion = 'exhaustion_penalty';
  static const _exhaustionRecovery = 'exhaustion_recovery';
  static const _situation = 'situational_advantage';
  static const _dcAdjustment = 'dc_adjustment';
  static const _levelUpBy = 'level_up_by';
  static const _newPlaces = 'new_places';
  static const _ignorePrerequisites = 'ignore_multiclass_prerequisites';
  static const _awardLimits = 'award_limits';
  static const _encumbrance = 'encumbrance';

  /// Whether poisoned and frightened give disadvantage on ability checks.
  final bool conditionDisadvantage;

  /// Whether paralyzed, petrified, stunned and unconscious characters
  /// automatically fail Strength and Dexterity saving throws (#877).
  final bool autoFailSaves;

  /// Whether armor with stealth disadvantage gives it on Dexterity
  /// (Stealth) checks.
  final bool armorStealthDisadvantage;

  /// Whether exhaustion takes 2 per level from every check.
  final bool exhaustionPenalty;

  /// Whether finishing a long rest lowers exhaustion by one level (#878).
  final bool exhaustionRecovery;

  /// Whether the model may give a check advantage or disadvantage for the
  /// situation.
  final bool situationalAdvantage;

  /// What is added to every check's target number: negative is easier.
  final int dcAdjustment;

  /// How the player character levels up: a [LevelUpBy] value.
  final String levelUpBy;

  /// What a turn's new places do: a [NewPlaces] value (#804).
  final String newPlaces;

  /// Whether a sheet may take a level in a class without the 13 in the
  /// primary abilities the SRD asks for (ADR-021 point 3). Off by default.
  final bool ignoreMulticlassPrerequisites;

  /// Whether what the story awards is limited, and listed items go for
  /// their price (#1122).
  final bool awardLimits;

  /// Whether carrying too much, or armor too heavy to bear well, slows a
  /// character (#1135). Off by default.
  final bool encumbrance;

  /// Whether a turn's new places ask the player first (#804).
  bool get asksAboutPlaces => newPlaces == NewPlaces.ask;

  /// Whether the campaign levels up by experience points (#801).
  bool get usesExperience => levelUpBy == LevelUpBy.experience;

  /// Whether these are the rules as written.
  bool get isStandard => this == standard;

  /// The rules that differ from [standard], by key; empty for [standard].
  Map<String, dynamic> toJson() => {
    if (!conditionDisadvantage) _conditions: false,
    if (!autoFailSaves) _autoFail: false,
    if (!armorStealthDisadvantage) _armor: false,
    if (!exhaustionPenalty) _exhaustion: false,
    if (!exhaustionRecovery) _exhaustionRecovery: false,
    if (!situationalAdvantage) _situation: false,
    if (dcAdjustment != 0) _dcAdjustment: dcAdjustment,
    if (usesExperience) _levelUpBy: levelUpBy,
    if (asksAboutPlaces) _newPlaces: newPlaces,
    if (ignoreMulticlassPrerequisites) _ignorePrerequisites: true,
    if (!awardLimits) _awardLimits: false,
    if (encumbrance) _encumbrance: true,
  };

  EngineRules copyWith({
    bool? conditionDisadvantage,
    bool? autoFailSaves,
    bool? armorStealthDisadvantage,
    bool? exhaustionPenalty,
    bool? exhaustionRecovery,
    bool? situationalAdvantage,
    int? dcAdjustment,
    String? levelUpBy,
    String? newPlaces,
    bool? ignoreMulticlassPrerequisites,
    bool? awardLimits,
    bool? encumbrance,
  }) => EngineRules(
    conditionDisadvantage: conditionDisadvantage ?? this.conditionDisadvantage,
    autoFailSaves: autoFailSaves ?? this.autoFailSaves,
    armorStealthDisadvantage:
        armorStealthDisadvantage ?? this.armorStealthDisadvantage,
    exhaustionPenalty: exhaustionPenalty ?? this.exhaustionPenalty,
    exhaustionRecovery: exhaustionRecovery ?? this.exhaustionRecovery,
    situationalAdvantage: situationalAdvantage ?? this.situationalAdvantage,
    dcAdjustment: (dcAdjustment ?? this.dcAdjustment).clamp(
      minDcAdjustment,
      maxDcAdjustment,
    ),
    levelUpBy: LevelUpBy.values.contains(levelUpBy)
        ? levelUpBy!
        : this.levelUpBy,
    newPlaces: NewPlaces.values.contains(newPlaces)
        ? newPlaces!
        : this.newPlaces,
    ignoreMulticlassPrerequisites:
        ignoreMulticlassPrerequisites ?? this.ignoreMulticlassPrerequisites,
    awardLimits: awardLimits ?? this.awardLimits,
    encumbrance: encumbrance ?? this.encumbrance,
  );

  @override
  bool operator ==(Object other) =>
      other is EngineRules &&
      other.conditionDisadvantage == conditionDisadvantage &&
      other.autoFailSaves == autoFailSaves &&
      other.armorStealthDisadvantage == armorStealthDisadvantage &&
      other.exhaustionPenalty == exhaustionPenalty &&
      other.exhaustionRecovery == exhaustionRecovery &&
      other.situationalAdvantage == situationalAdvantage &&
      other.dcAdjustment == dcAdjustment &&
      other.levelUpBy == levelUpBy &&
      other.newPlaces == newPlaces &&
      other.ignoreMulticlassPrerequisites == ignoreMulticlassPrerequisites &&
      other.awardLimits == awardLimits &&
      other.encumbrance == encumbrance;

  @override
  int get hashCode => Object.hash(
    conditionDisadvantage,
    autoFailSaves,
    armorStealthDisadvantage,
    exhaustionPenalty,
    exhaustionRecovery,
    situationalAdvantage,
    dcAdjustment,
    levelUpBy,
    newPlaces,
    ignoreMulticlassPrerequisites,
    awardLimits,
    encumbrance,
  );

  @override
  String toString() => 'EngineRules(${toJson()})';
}
