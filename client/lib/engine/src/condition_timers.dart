/// How a condition is put on and how long it lasts (#1123): the story names
/// a saving throw, a source and a duration, and the engine rolls the save and
/// ends the condition.
///
/// The SRD 5.2.1 gives each spell and monster its own save and duration;
/// AzeRPG keeps no table of them. The three difficulties are its own, as is
/// ending a condition of a minute after ten turns, when the story's clock
/// moves or when a fight ends.
library;

import 'dart:math' as math;

import 'check_advantage.dart';
import 'check_decision.dart' show checkSeed;
import 'check_stats.dart';
import 'conditions.dart';
import 'death_saves.dart' show isDead, stableCondition;
import 'engine_rules.dart';
import 'mechanics.dart';
import 'models.dart';
import 'py_random.dart';
import 'schema.dart';
import 'spell_dice.dart';
import 'turn_mechanics.dart' show engineMechanicalSource, unconsciousCondition;

/// The target number of each difficulty the story may name.
const saveDifficulties = {'easy': 10, 'moderate': 13, 'hard': 16};

/// How long each duration the story may name lasts in the story's clock, in
/// minutes. A `minute` is counted in turns instead, and `removed` lasts until
/// something removes it.
const conditionMinutes = {'hour': 60, 'day': 24 * 60};

/// The turns a condition of a minute lasts.
const minuteTurns = 10;

/// What the engine rolls a condition's saving throw with.
class ConditionSaves {
  const ConditionSaves({
    required this.turnId,
    required this.clock,
    required this.bonus,
    this.spellDc,
  });

  final String turnId;

  /// The story's clock, in minutes since its first midnight.
  final int clock;

  /// The bonus of [target]'s saving throw of [ability].
  final int Function(String target, String ability) bonus;

  /// The spell save DC of whoever has the spell [from] names, other than
  /// [target]; null when nobody has.
  final int? Function(String from, String target)? spellDc;
}

/// A saving throw [state] makes: whether it is [saved], and the roll in
/// words.
({bool saved, String roll}) rollConditionSave(
  MechanicalState state, {
  required String ability,
  required int dc,
  required int bonus,
  required String seed,
  // Advantage from outside the state, such as a spell's own words.
  bool helped = false,
  EngineRules rules = EngineRules.standard,
}) {
  final advantage = checkAdvantage(
    kind: CheckKind.savingThrow,
    ability: ability,
    stats: CheckStats.of(state),
    rules: rules,
  );
  final named = '${ability[0].toUpperCase()}${ability.substring(1)} save';
  if (advantage.autoFail != null) {
    return (saved: false, roll: '$named failed without a roll');
  }
  final random = PyRandom(checkSeed(seed));
  final first = random.randint(1, 20);
  final worse = advantage.sources.any(
    (source) => source.state == AdvantageState.disadvantage,
  );
  final second = worse != helped ? random.randint(1, 20) : first;
  final die = helped ? math.max(first, second) : math.min(first, second);
  final added =
      bonus +
      advantage.penalties.fold(0, (sum, penalty) => sum + penalty.amount);
  final dice = spellDice(
    blessed: isBlessed(state),
    baned: isBaned(state),
    seed: seed,
  );
  final total = die + added + spellDiceTotal(dice);
  return (
    saved: total >= dc,
    roll:
        '$named $die ${added < 0 ? '- ${-added}' : '+ $added'}'
        '${spellDiceText(dice)} = $total '
        'against $dc',
  );
}

/// Whether [timer] names the condition [condition] of a state's list.
bool timesCondition(ConditionTimer timer, String condition) =>
    timer.condition.toLowerCase() == condition.toLowerCase();

/// [state] with its timers [timers].
MechanicalState withTimers(
  MechanicalState state,
  List<ConditionTimer> timers,
) => state.copyWith({
  'condition_timers': timers.isEmpty
      ? null
      : [for (final timer in timers) timer.json],
});

/// [state] with the hours a stable character has to lie (#1332): one not
/// healed regains 1 hit point after 1d4 hours of the story's clock (SRD 5.2.1,
/// Stabilizing a Character). Null when there are none to start.
MechanicalState? timeStable(
  MechanicalState state, {
  required String target,
  required String turnId,
  required int clock,
}) {
  if (state.hitPointsCurrent != 0 || isDead(state)) return null;
  final stable = state.conditions
      .where((one) => one.toLowerCase() == stableCondition)
      .firstOrNull;
  if (stable == null ||
      state.conditionTimers.any((one) => timesCondition(one, stable))) {
    return null;
  }
  final hours = PyRandom(checkSeed('$turnId:stable:$target')).randint(1, 4);
  return withTimers(state, [
    ...state.conditionTimers,
    ConditionTimer.raw({
      'condition': stable,
      'until': clock + hours * 60,
      'since': turnId,
    }),
  ]);
}

/// [state] come round with 1 hit point, its [stable] hours over.
MechanicalState _comeRound(
  MechanicalState state,
  String stable,
  EngineEnv env,
) {
  final engine = MechanicalStateEngine(env: env);
  var after = state.hitPointsMaximum == null
      ? state.copyWith({'hit_points_current': 1})
      : engine.heal(
          state,
          1,
          source: engineMechanicalSource,
          reason: 'stable for long enough',
        );
  for (final condition in [
    stable,
    ...after.conditions.where(
      (one) => one.toLowerCase() == unconsciousCondition,
    ),
  ]) {
    after = engine.removeCondition(
      after,
      condition,
      source: engineMechanicalSource,
      reason: 'stable for long enough',
    );
  }
  return after;
}

/// [state] after the turn [turnId], with what its end does to each timed
/// condition: a repeat save, or its time running out. [clock] is the story's
/// clock after the turn and [moved] whether the turn moved it. A condition
/// put on this turn is left alone. Null when nothing changes.
({MechanicalState state, List<String> ended})? tickConditions(
  MechanicalState state, {
  required String name,
  required String target,
  required String turnId,
  required int clock,
  required bool moved,
  required int Function(String ability) bonus,
  EngineRules rules = EngineRules.standard,
  EngineEnv env = const EngineEnv(),
}) {
  if (state.conditionTimers.isEmpty) return null;
  var after = state;
  final kept = <ConditionTimer>[];
  final ended = <String>[];
  var changed = false;
  for (final (index, timer) in state.conditionTimers.indexed) {
    final condition = after.conditions
        .where((one) => timesCondition(timer, one))
        .firstOrNull;
    if (condition == null) {
      changed = true;
      continue;
    }
    if (timer.since == turnId) {
      kept.add(timer);
      continue;
    }
    final turns = timer.turns;
    var over =
        turns != null && (turns <= 1 || moved) ||
        timer.until != null && clock >= timer.until!;
    var how = '$name is no longer $condition';
    final ability = timer.save;
    final dc = timer.dc;
    final then = timer.then;
    if (!over && then != null && ability != null && dc != null) {
      // Sleep's second save: failed, the target sleeps and saves no more.
      final rolled = rollConditionSave(
        after,
        ability: ability,
        dc: dc,
        bonus: bonus(ability),
        seed: '$turnId:repeat:$target:$index',
        rules: rules,
      );
      final engine = MechanicalStateEngine(env: env);
      after = engine.removeCondition(
        after,
        condition,
        source: engineMechanicalSource,
        reason: rolled.saved ? 'it ended' : 'a second failed save',
      );
      changed = true;
      if (rolled.saved) {
        ended.add('$how (${rolled.roll}).');
        continue;
      }
      after = engine.addCondition(
        after,
        then,
        source: engineMechanicalSource,
        reason: 'a second failed save',
      );
      ended.add('$name: ${rolled.roll}, failed: $then.');
      kept.add(
        ConditionTimer.raw({
          for (final MapEntry(:key, :value) in timer.json.entries)
            if (!const {'then', 'repeats', 'save', 'dc'}.contains(key))
              key: value,
          'condition': then,
          if (turns != null) 'turns': turns - 1,
        }),
      );
      continue;
    }
    if (!over && timer.repeats && ability != null && dc != null) {
      final rolled = rollConditionSave(
        after,
        ability: ability,
        dc: dc,
        bonus: bonus(ability),
        seed: '$turnId:repeat:$target:$index',
        rules: rules,
      );
      over = rolled.saved;
      if (over) how = '$how (${rolled.roll})';
    }
    if (over && condition.toLowerCase() == stableCondition) {
      after = _comeRound(after, condition, env);
      ended.add('$name comes round with 1 hit point.');
      changed = true;
    } else if (over) {
      after = MechanicalStateEngine(env: env).removeCondition(
        after,
        condition,
        source: engineMechanicalSource,
        reason: 'it ended',
      );
      ended.add('$how.');
      changed = true;
    } else if (turns != null) {
      kept.add(ConditionTimer.raw({...timer.json, 'turns': turns - 1}));
      changed = true;
    } else {
      kept.add(timer);
    }
  }
  return changed ? (state: withTimers(after, kept), ended: ended) : null;
}

/// [state] without the conditions that last a minute, at the end of a fight;
/// null when it has none.
({MechanicalState state, List<String> ended})? endFightConditions(
  MechanicalState state, {
  required String name,
  EngineEnv env = const EngineEnv(),
}) {
  final short = state.conditionTimers.where((t) => t.turns != null).toList();
  // A Rage lasts as long as the fight (#1132).
  final rage = state.conditions
      .where((one) => one.trim().toLowerCase() == 'raging')
      .firstOrNull;
  if (short.isEmpty && rage == null) return null;
  var after = state;
  final ended = <String>[];
  if (rage != null) {
    after = MechanicalStateEngine(env: env).removeCondition(
      after,
      rage,
      source: engineMechanicalSource,
      reason: 'the fight ended',
    );
    ended.add('$name\'s Rage ends.');
  }
  for (final timer in short) {
    final condition = after.conditions
        .where((one) => timesCondition(timer, one))
        .firstOrNull;
    if (condition == null) continue;
    after = MechanicalStateEngine(env: env).removeCondition(
      after,
      condition,
      source: engineMechanicalSource,
      reason: 'the fight ended',
    );
    ended.add('$name is no longer $condition.');
  }
  return (
    state: withTimers(after, [
      for (final timer in state.conditionTimers)
        if (timer.turns == null) timer,
    ]),
    ended: ended,
  );
}

/// The kind of thing [name] is: `Wolf 2` and `Wolf` are both `wolf`.
String _kind(String name) =>
    name.trim().toLowerCase().replaceFirst(RegExp(r' \d+$'), '');

/// The names that put the condition [key] on [state], in lower case and
/// without a foe's number.
Set<String> conditionSources(MechanicalState state, String key) => {
  for (final timer in state.conditionTimers)
    if (timer.from case final from?
        when parseCondition(timer.condition)?.key == key &&
            state.conditions.any((one) => timesCondition(timer, one)))
      _kind(from),
};

/// Whether [state] is charmed by the one named [name], who it cannot attack.
bool isCharmedBy(MechanicalState state, String name) =>
    conditionSources(state, 'charmed').contains(_kind(name));

/// Whether [state] is grappled by the one named [name].
bool isGrappledBy(MechanicalState state, String name) =>
    conditionSources(state, 'grappled').contains(_kind(name));

/// Whether [state] is grappled by someone other than [name], which gives its
/// attack on them disadvantage.
bool isGrappledAwayFrom(MechanicalState state, String name) {
  final holders = conditionSources(state, 'grappled');
  return holders.isNotEmpty && !holders.contains(_kind(name));
}
