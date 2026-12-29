/// Advantage, disadvantage and penalties on a narrative check (#571): what
/// the character's state and the situation do to a check, and how they
/// combine.
///
/// The sources follow the SRD 5.2.1 rules, as far as a check (an ability
/// check, a skill check or a saving throw; the engine rolls no attacks) is
/// concerned:
///
/// - Poisoned: disadvantage on ability checks.
/// - Frightened: disadvantage on ability checks. The rules say "while the
///   source of fear is within line of sight", which the engine cannot know,
///   so it applies while the condition is recorded.
/// - Exhaustion: every d20 test (ability check, skill check or saving
///   throw) takes a penalty of 2 per level, added to the check's other
///   modifier and shown on its own (`exhaustion 2: -4`). It gives no
///   disadvantage. The level is the first number in the condition
///   (`exhaustion 2`); with none it is 1, and it is at most 6. With several
///   exhaustion conditions the highest level counts. What level 6 does
///   besides is not the engine's to apply.
/// - Prone: disadvantage on the prone creature's attack rolls only, so no
///   check.
/// - Worn armor whose rules give stealth disadvantage (see
///   [stealthDisadvantageArmor]): disadvantage on Dexterity (Stealth)
///   checks. That is a skill check of Stealth: `parseCheckDecision` makes
///   an ability check of Dexterity naming Stealth one (#686). An ability
///   check of another ability naming Stealth, 5e's variant rule, is not a
///   Dexterity (Stealth) check, so armor does not touch it.
/// - The model's own call, when it asks for advantage or disadvantage
///   because of the situation (see `CheckDecision.advantage`).
///
/// Conditions are found by `parseCondition` (#876), by the words they start
/// with, in any case, so `Poisoned` and `frightened of the dragon` count. Any advantage and any
/// disadvantage cancel to a normal roll; several of one kind still give one.
/// A penalty counts whatever the roll.
///
/// A campaign's engine rules (#670, see [EngineRules]) may turn each
/// source off, and change the target number. A check they changed says
/// so (see [CheckAdvantage.houseRules]).
///
/// The backend has no counterpart (ADR-009), so this has no parity
/// fixtures.
library;

import 'check_stats.dart';
import 'conditions.dart';
import 'engine_rules.dart';
import 'models.dart';
import 'py_text.dart';

/// The armor of the SRD 5.2.1 rules that gives disadvantage on Dexterity
/// (Stealth) checks, by item key: the bundled rules data's armor with
/// `stealth_disadvantage`. Kept here so a turn needs no rules data; a test
/// checks it against the data.
const stealthDisadvantageArmor = {
  'padded-armor',
  'scale-mail',
  'half-plate-armor',
  'ring-mail',
  'chain-mail',
  'splint-armor',
  'plate-armor',
};

/// The source the model's own call is shown as.
const situationAdvantageSource = 'the situation';

/// What one exhaustion level takes from a d20 test.
const exhaustionPenaltyPerLevel = 2;

/// A penalty (or bonus) the character's state adds to a check, such as
/// exhaustion's.
class CheckPenalty {
  const CheckPenalty(this.reason, this.amount);

  /// What gives it, as the player is shown it, such as `exhaustion 2`.
  final String reason;

  /// What it adds to the check: negative for a penalty.
  final int amount;
}

/// One reason a check has advantage or disadvantage.
class AdvantageSource {
  const AdvantageSource(this.state, this.reason);

  /// [AdvantageState.advantage] or [AdvantageState.disadvantage].
  final String state;

  /// What gives it, as the player is shown it, such as `poisoned`.
  final String reason;
}

/// The advantage and disadvantage of one check, with their sources, the
/// labelled modifiers (#879), the penalties the character's state adds to it, and the campaign's engine
/// rules that changed it (#670).
class CheckAdvantage {
  const CheckAdvantage([
    this.sources = const [],
    this.penalties = const [],
    this.houseRules = const [],
    this.autoFail,
    this.effects = const [],
    this.adjustments = const [],
  ]);

  /// Nothing gives the check advantage or disadvantage.
  static const none = CheckAdvantage();

  /// The sources as a rule check outcome stores them (see [json]). Any
  /// that cannot be read is left out, so a stored turn always reads.
  factory CheckAdvantage.fromJson(Object? payload) {
    if (payload is! Map) return none;
    final sources = payload['advantage_sources'];
    final penalties = payload['penalties'];
    final rules = payload['house_rules'];
    final autoFail = payload['auto_fail'];
    final effects = payload['condition_effects'];
    final adjustments = payload['modifier_sources'];
    return CheckAdvantage(
      [
        if (sources is List)
          for (final source in sources)
            if (source is Map &&
                (source['state'] == AdvantageState.advantage ||
                    source['state'] == AdvantageState.disadvantage) &&
                source['reason'] is String &&
                pyStrip(source['reason'] as String).isNotEmpty)
              AdvantageSource(
                source['state'] as String,
                pyStrip(source['reason'] as String),
              ),
      ],
      [
        if (penalties is List)
          for (final penalty in penalties)
            if (penalty is Map &&
                penalty['reason'] is String &&
                pyStrip(penalty['reason'] as String).isNotEmpty &&
                penalty['amount'] is int &&
                penalty['amount'] != 0 &&
                (penalty['amount'] as int).abs() <= 100)
              CheckPenalty(
                pyStrip(penalty['reason'] as String),
                penalty['amount'] as int,
              ),
      ],
      [
        if (rules is List)
          for (final rule in rules.take(_maxHouseRules))
            if (rule is String &&
                pyStrip(rule).isNotEmpty &&
                pyStrip(rule).length <= _maxHouseRuleLength)
              pyStrip(rule),
      ],
      autoFail is String &&
              pyStrip(autoFail).isNotEmpty &&
              pyStrip(autoFail).length <= _maxHouseRuleLength * 2
          ? pyStrip(autoFail)
          : null,
      [
        if (effects is List)
          for (final effect in effects.take(_maxHouseRules))
            if (effect is String &&
                pyStrip(effect).isNotEmpty &&
                pyStrip(effect).length <= _maxHouseRuleLength)
              pyStrip(effect),
      ],
      [
        if (adjustments is List)
          for (final adjustment in adjustments)
            if (adjustment is Map &&
                adjustment['reason'] is String &&
                pyStrip(adjustment['reason'] as String).isNotEmpty &&
                adjustment['amount'] is int &&
                adjustment['amount'] != 0 &&
                (adjustment['amount'] as int).abs() <= 100)
              CheckPenalty(
                pyStrip(adjustment['reason'] as String),
                adjustment['amount'] as int,
              ),
      ],
    );
  }

  /// This with [source] too, such as a tool (#1127).
  CheckAdvantage withSource(AdvantageSource source) => CheckAdvantage(
    [...sources, source],
    penalties,
    houseRules,
    autoFail,
    effects,
    adjustments,
  );

  /// This with [effect] too.
  CheckAdvantage withEffect(String effect) => CheckAdvantage(
    sources,
    penalties,
    houseRules,
    autoFail,
    [...effects, effect],
    adjustments,
  );

  /// This with [penalty] too, such as Bless's die (#1134).
  CheckAdvantage withPenalty(CheckPenalty penalty) => CheckAdvantage(
    sources,
    [...penalties, penalty],
    houseRules,
    autoFail,
    effects,
    adjustments,
  );

  /// This with [adjustment] too, such as a die the character held (#1086).
  CheckAdvantage withAdjustment(CheckPenalty adjustment) => CheckAdvantage(
    sources,
    penalties,
    houseRules,
    autoFail,
    effects,
    [...adjustments, adjustment],
  );

  static const _maxHouseRules = 10;
  static const _maxHouseRuleLength = 100;

  final List<AdvantageSource> sources;

  /// What the character's state adds to the check, each on its own.
  final List<CheckPenalty> penalties;

  /// Each of the campaign's engine rules (#670) that changed this check
  /// from the rules as written, as the player is shown it, such as `no
  /// armor disadvantage` or `DC +2`. Empty when none did.
  final List<String> houseRules;

  /// Why the check fails without a roll (#877), such as `paralyzed:
  /// automatically fails Strength and Dexterity saves`; null when it is
  /// rolled.
  final String? autoFail;

  /// What the character's conditions do beyond their names (#877), such as
  /// `incapacitated (from paralyzed)`; shown, never stored as conditions.
  final List<String> effects;

  /// What the character's own numbers add to the check beyond its ability
  /// modifier and proficiency bonus (#879), each with its source, such as
  /// `sheet override +2`. Together with [penalties] they are everything the
  /// check's other modifier holds; empty when it holds nothing.
  final List<CheckPenalty> adjustments;

  /// Whether nothing gives the check advantage, disadvantage or a penalty,
  /// it is not failed automatically, the conditions imply nothing, and no
  /// engine rule changed it.
  bool get isEmpty =>
      sources.isEmpty &&
      penalties.isEmpty &&
      houseRules.isEmpty &&
      autoFail == null &&
      effects.isEmpty &&
      adjustments.isEmpty;

  /// What [penalties] add up to.
  int get penaltyTotal =>
      penalties.fold(0, (total, penalty) => total + penalty.amount);

  /// What [adjustments] add up to.
  int get adjustmentTotal =>
      adjustments.fold(0, (total, adjustment) => total + adjustment.amount);

  List<String> _reasons(String state) => [
    for (final source in sources)
      if (source.state == state) source.reason,
  ];

  /// What gives the check advantage.
  List<String> get advantages => _reasons(AdvantageState.advantage);

  /// What gives the check disadvantage.
  List<String> get disadvantages => _reasons(AdvantageState.disadvantage);

  /// How the check is rolled: one of [AdvantageState.values]. Advantage and
  /// disadvantage together cancel to [AdvantageState.normal].
  String get state =>
      switch ((advantages.isNotEmpty, disadvantages.isNotEmpty)) {
        (true, false) => AdvantageState.advantage,
        (false, true) => AdvantageState.disadvantage,
        _ => AdvantageState.normal,
      };

  /// The state, the sources and the penalties, as a rule check outcome
  /// stores them.
  Map<String, dynamic> get json => {
    'advantage': state,
    'advantage_sources': [
      for (final source in sources)
        {'state': source.state, 'reason': source.reason},
    ],
    if (penalties.isNotEmpty)
      'penalties': [
        for (final penalty in penalties)
          {'reason': penalty.reason, 'amount': penalty.amount},
      ],
    if (houseRules.isNotEmpty) 'house_rules': houseRules,
    'auto_fail': ?autoFail,
    if (effects.isNotEmpty) 'condition_effects': effects,
    if (adjustments.isNotEmpty)
      'modifier_sources': [
        for (final adjustment in adjustments)
          {'reason': adjustment.reason, 'amount': adjustment.amount},
      ],
  };

  /// The conditions' effects for the player and the model, such as
  /// `Effects: incapacitated (from paralyzed).`; null when there are none.
  String? get effectsDescription =>
      effects.isEmpty ? null : 'Effects: ${effects.join(', ')}.';

  /// The engine rules that changed the check, for the player, such as
  /// `House rule: no armor disadvantage.`; null when none did.
  String? get houseRulesDescription => switch (houseRules) {
    [] => null,
    [final rule] => 'House rule: $rule.',
    _ => 'House rules: ${houseRules.join('; ')}.',
  };

  /// How the check was rolled, for the player, such as `with disadvantage
  /// (poisoned)`; null when nothing gave advantage or disadvantage.
  String? get description {
    final up = advantages.join(', ');
    final down = disadvantages.join(', ');
    return switch (state) {
      AdvantageState.advantage => 'with advantage ($up)',
      AdvantageState.disadvantage => 'with disadvantage ($down)',
      _ when sources.isNotEmpty =>
        'with advantage ($up) and disadvantage ($down), which cancel',
      _ => null,
    };
  }
}

/// The advantage, disadvantage and penalties of a check of [kind] (one of
/// [CheckKind.values]), naming [skill] for a skill check, for a character
/// with [stats], when the model asked for [requested] (one of
/// [AdvantageState.values]). See the library comment for the rules.
///
/// [rules] are the campaign's engine rules (#670): a source they turn off
/// gives nothing, and the check names each rule that changed it, in
/// [CheckAdvantage.houseRules]. A rule that changed nothing this time,
/// such as no armor disadvantage for a check that is not Stealth, is not
/// named. A change to the target number always is.
CheckAdvantage checkAdvantage({
  required String kind,
  String? ability,
  String? skill,
  String requested = AdvantageState.normal,
  CheckStats stats = CheckStats.none,
  EngineRules rules = EngineRules.standard,
  CheckPenalty? adjustment,
}) {
  final save = kind == CheckKind.savingThrow;
  final sources = <AdvantageSource>[];
  final changed = <String>[];
  var exhaustion = 0;
  var conditionsIgnored = false;
  String? autoFail;
  var autoFailIgnored = false;
  // Rage (#1132): advantage on Strength checks and saves.
  if (ability == 'strength' &&
      stats.conditions.any((one) => one.trim().toLowerCase() == 'raging')) {
    sources.add(const AdvantageSource(AdvantageState.advantage, 'raging'));
  }
  void disadvantage(String reason) {
    if (sources.any((source) => source.reason == reason)) return;
    sources.add(AdvantageSource(AdvantageState.disadvantage, reason));
  }

  for (final condition in stats.conditions) {
    final parsed = parseCondition(condition);
    if (parsed == null) continue;
    if (save && parsed.rule.autoFailSaves.contains(ability?.toLowerCase())) {
      if (rules.autoFailSaves) {
        autoFail ??=
            '${parsed.key}: automatically fails '
            '${parsed.rule.autoFailSaves.map(_capital).join(' and ')} saves';
      } else {
        autoFailIgnored = true;
      }
    }
    // Restrained: disadvantage on Dexterity saves (#1123).
    if (save &&
        parsed.key == 'restrained' &&
        ability?.toLowerCase() == 'dexterity') {
      if (rules.conditionDisadvantage) {
        disadvantage(pyStrip(condition));
      } else {
        conditionsIgnored = true;
      }
    }
    if (parsed.rule.disadvantageOnChecks) {
      if (save) continue;
      if (rules.conditionDisadvantage) {
        disadvantage(pyStrip(condition));
      } else {
        conditionsIgnored = true;
      }
    } else if (parsed.level case final level? when level > exhaustion) {
      exhaustion = level;
    }
  }
  if (conditionsIgnored) changed.add(noConditionDisadvantageRule);
  if (autoFailIgnored) changed.add(noAutoFailSavesRule);
  final armor = stats.stealthArmor;
  if (kind == CheckKind.skill &&
      skill != null &&
      skillKey(skill) == 'stealth' &&
      armor != null) {
    if (rules.armorStealthDisadvantage) {
      disadvantage(armor);
    } else {
      changed.add(noArmorDisadvantageRule);
    }
  }
  if (exhaustion > maxExhaustionLevel) exhaustion = maxExhaustionLevel;
  if (exhaustion > 0 && !rules.exhaustionPenalty) {
    changed.add(noExhaustionPenaltyRule);
    exhaustion = 0;
  }
  if (requested == AdvantageState.advantage ||
      requested == AdvantageState.disadvantage) {
    if (rules.situationalAdvantage) {
      sources.add(AdvantageSource(requested, situationAdvantageSource));
    } else {
      changed.add('no $requested from the situation');
    }
  }
  if (rules.dcAdjustment != 0) {
    changed.add(dcAdjustmentRule(rules.dcAdjustment));
  }
  return CheckAdvantage(
    List.unmodifiable(sources),
    [
      if (exhaustion > 0)
        CheckPenalty(
          'exhaustion $exhaustion',
          -exhaustionPenaltyPerLevel * exhaustion,
        ),
      if (stats.revivalPenalty > 0)
        CheckPenalty('raised from the dead', -stats.revivalPenalty),
    ],
    List.unmodifiable(changed),
    autoFail,
    conditionEffects(stats.conditions).descriptions,
    [if (adjustment != null && adjustment.amount != 0) adjustment],
  );
}

String _capital(String text) => text[0].toUpperCase() + text.substring(1);

/// How a check names the engine rule that let a save succeed that its
/// conditions would have failed (#877).
const noAutoFailSavesRule = 'no automatic save failures';

/// How a check names the engine rule that took away its disadvantage from
/// conditions (#670).
const noConditionDisadvantageRule = 'no disadvantage from conditions';

/// How a check names the engine rule that took away its armor's
/// disadvantage (#670).
const noArmorDisadvantageRule = 'no armor disadvantage';

/// How a check names the engine rule that took away its exhaustion
/// penalty (#670).
const noExhaustionPenaltyRule = 'no exhaustion penalty';

/// How a check names the engine rule that changed its target number by
/// [adjustment] (#670), such as `DC +2`.
String dcAdjustmentRule(int adjustment) =>
    'DC ${adjustment < 0 ? '$adjustment' : '+$adjustment'}';
