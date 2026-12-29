/// Help for the dying and the dead (#1126): stabilising takes a DC 10 Wisdom
/// (Medicine) check, a Healer's Kit or Spare the Dying, and only Revivify or
/// Raise Dead, cast by someone who has the spell, a slot and a diamond,
/// brings the dead back (SRD 5.2.1).
library;

import 'check_advantage.dart';
import 'check_decision.dart' show checkSeed;
import 'check_stats.dart';
import 'death_saves.dart';
import 'engine_rules.dart';
import 'fight_round.dart' show FighterSheet;
import 'inventory.dart';
import 'mechanics.dart';
import 'models.dart';
import 'proposal_applier.dart';
import 'py_random.dart';
import 'rests.dart';
import 'schema.dart';
import 'sheet_derivation.dart'
    show pactSlotResourcePrefix, spellSlotResourcePrefix;
import 'turn_mechanics.dart'
    show MechanicalCharacter, engineMechanicalSource, unconsciousCondition;

/// What the engine needs to judge aid: the turn's seed, the story's clock in
/// minutes, and each character's sheet by the name the turn knows them by.
class Aid {
  const Aid({
    required this.turnId,
    required this.sheets,
    this.clock = 0,
    this.rules = EngineRules.standard,
  });

  final String turnId;
  final Map<String, FighterSheet> sheets;
  final int clock;
  final EngineRules rules;
}

/// The DC of the Medicine check that stabilises.
const stabilizeDifficulty = 10;

/// The spells that bring the dead back, and their levels.
const revivalSpells = <String, int>{'revivify': 3, 'raise dead': 5};

/// How long Raise Dead still works, in minutes.
const _raiseDeadMinutes = 10 * 24 * 60;

/// How long Revivify still works: a minute, ten turns, with no story time
/// passed.
const revivifyTurns = 10;

/// The revival spell [using] names, or null.
String? revivalSpell(Object? using) {
  if (using is! String) return null;
  final name = using.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), ' ');
  return revivalSpells.containsKey(name) ? name : null;
}

bool _hasSpell(FighterSheet by, String spell) =>
    by.sheet?.castableSpells.any(
      (one) => skillKey(one.spell) == skillKey(spell),
    ) ??
    false;

/// Whether [helper] stabilises the dying [name] with [using], and the line
/// the player is shown. Throws a [ProposalRejection] when they have not got
/// what they use. Whoever has no sheet rolls with no bonus, and has what the
/// story says they use.
({bool stable, String line}) tryStabilize(
  String name,
  MechanicalCharacter? helper,
  FighterSheet by, {
  required Object? using,
  required String seed,
  EngineRules rules = EngineRules.standard,
}) {
  final how = '${using ?? ''}'.toLowerCase();
  final who = helper?.name ?? 'Someone';
  if (helper != null && isDown(helper.state)) {
    throw ProposalRejection('$who cannot act');
  }
  if (how.contains('spare the dying')) {
    if (by.sheet != null && !_hasSpell(by, 'spare the dying')) {
      throw ProposalRejection('$who does not have Spare the Dying');
    }
    return (stable: true, line: '$who casts Spare the Dying: $name is stable.');
  }
  if (how.contains('kit')) {
    final carried = helper?.state.inventory ?? const <String>[];
    if ((by.sheet != null || carried.isNotEmpty) &&
        !carried.any((item) => item.toLowerCase().contains("healer's kit"))) {
      throw ProposalRejection("$who does not have a Healer's Kit");
    }
    return (stable: true, line: "$who uses a Healer's Kit: $name is stable.");
  }
  final stats = helper == null
      ? CheckStats.none
      : CheckStats.of(helper.state, sheet: by.sheet);
  final advantage = checkAdvantage(
    kind: CheckKind.skill,
    ability: 'wisdom',
    skill: 'medicine',
    stats: stats,
    rules: rules,
  );
  final random = PyRandom(checkSeed(seed));
  final first = random.randint(1, 20);
  final worse = advantage.sources.any(
    (source) => source.state == AdvantageState.disadvantage,
  );
  final second = worse ? random.randint(1, 20) : first;
  final die = second < first ? second : first;
  final bonus =
      (by.stats.skill('medicine') ?? by.stats.modifier('wisdom')) +
      advantage.penalties.fold(0, (sum, penalty) => sum + penalty.amount);
  final total = die + bonus;
  final stable = total >= stabilizeDifficulty;
  return (
    stable: stable,
    line:
        "$who's Medicine check: $die ${bonus < 0 ? '- ${-bonus}' : '+ $bonus'} "
        '= $total against $stabilizeDifficulty. '
        '${stable ? '$name is stable.' : '$name is still dying.'}',
  );
}

/// [caster] after casting [spell] over the dead [dead], and [dead] alive at 1
/// hit point. Throws a [ProposalRejection] when the spell cannot do it.
({MechanicalState caster, MechanicalState dead}) revive(
  String spell,
  MechanicalCharacter caster,
  FighterSheet by,
  MechanicalCharacter dead, {
  int clock = 0,
  EngineEnv env = const EngineEnv(),
}) {
  if (isDown(caster.state)) {
    throw ProposalRejection('${caster.name} cannot act');
  }
  if (!_hasSpell(by, spell)) {
    throw ProposalRejection('${caster.name} does not have that spell');
  }
  final died = dead.state.diedAt;
  if (died != null) {
    final tooLate = spell == 'revivify'
        ? clock > died || (dead.state.deadTurns ?? 0) >= revivifyTurns
        : clock - died > _raiseDeadMinutes;
    if (tooLate) {
      throw ProposalRejection('${dead.name} has been dead too long for it');
    }
  }
  String? slot;
  for (var level = revivalSpells[spell]!; level <= 9 && slot == null; level++) {
    for (final prefix in [spellSlotResourcePrefix, pactSlotResourcePrefix]) {
      if ((caster.state.remainingResources['$prefix$level'] ?? 0) > 0) {
        slot ??= '$prefix$level';
      }
    }
  }
  if (slot == null) {
    throw ProposalRejection('${caster.name} has no spell slot left for it');
  }
  // The diamond the spell consumes: the caster's, or one among the dead's
  // own things.
  String? diamondIn(MechanicalState state) =>
      [for (final entry in itemsOf(state)) parseItem(entry).name]
          .where((name) => name.toLowerCase().contains('diamond'))
          .firstOrNull;
  final mine = diamondIn(caster.state);
  final theirs = diamondIn(dead.state);
  if (mine == null && theirs == null) {
    throw const ProposalRejection('there is no diamond for it');
  }
  var spent = spendResource(caster.state, slot, 1);
  if (mine != null) spent = removeItem(spent, mine, 1);

  final engine = MechanicalStateEngine(env: env);
  var back = mine == null ? removeItem(dead.state, theirs!, 1) : dead.state;
  for (final condition in [
    deadCondition,
    unconsciousCondition,
    stableCondition,
    if (spell == 'raise dead') 'poisoned',
  ]) {
    for (final held in back.conditions.where(
      (one) => one.toLowerCase() == condition,
    )) {
      back = engine.removeCondition(
        back,
        held,
        source: engineMechanicalSource,
        reason: spell,
      );
    }
  }
  back = back.hitPointsMaximum == null
      ? back.copyWith({'hit_points_current': 1})
      : engine.heal(
          back,
          (1 - (back.hitPointsCurrent ?? 0)).toInt(),
          source: engineMechanicalSource,
          reason: spell,
        );
  back = clearDeathSaves(back).copyWith({
    'died_at': null,
    'dead_turns': null,
    // Raise Dead leaves them weak (SRD 5.2.1, `spells.md`).
    'revival_penalty': spell == 'raise dead' ? 4 : null,
  });
  return (caster: spent, dead: back);
}
