/// Spending and restoring resources, and short and long rests (#569), per
/// the SRD 5.2.1.
///
/// A character's `resources` and `hit_dice` are the card's maximums; the
/// story keeps only what was spent (`resources_spent`, `hit_dice_spent`),
/// so a sheet change reaches play and a long rest is "nothing spent".
library;

import 'ability_generation.dart';
import 'check_decision.dart';
import 'class_resources.dart';
import 'conditions.dart';
import 'death_saves.dart';
import 'held_bonuses.dart'
    show bardicInspirationResource, fontOfInspirationLevel;
import 'mechanics.dart';
import 'models.dart';
import 'proposal_applier.dart';
import 'py_random.dart';
import 'py_text.dart';
import 'schema.dart';
import 'sheet_derivation.dart';

/// The `change` of a `mechanical_change` proposal that spends [amount] of
/// a resource, such as a spell slot (`spell_slots_1`).
const resourceSpentChange = 'resource_spent';

/// The `change` that gives back [amount] of a spent resource.
const resourceRestoredChange = 'resource_restored';

/// The `change` of a short rest, its `amount` the hit dice to spend.
const shortRestChange = 'short_rest';

/// The `change` of a long rest.
const longRestChange = 'long_rest';

/// The changes this file applies, beside `MechanicalChangeType.values`.
const restChangeTypes = [
  resourceSpentChange,
  resourceRestoredChange,
  shortRestChange,
  longRestChange,
];

/// The SRD 5.2.1 classes whose spell slots (Pact Magic) return on a short
/// rest.
const pactMagicClasses = {'warlock'};

/// The resource keys a short rest restores in [state] (SRD 5.2.1, Warlock
/// Pact Magic): every `pact_slots_<n>`, the Pact pool of a list-form sheet
/// (ADR-021 point 5), whatever the character's classes are. The pooled
/// `spell_slots_<n>` return only on a long rest.
///
/// A sheet in today's one-class form keeps a Warlock's slots as
/// `spell_slots_<n>`, so a character whose only class is [classKey] `warlock`
/// and who has no `pact_slots_<n>` also restores those. [multiclass] says the
/// sheet has two or more classes, whose `spell_slots_<n>` are never Pact slots.
///
/// From [bardLevel] 5 a bard's Bardic Inspiration returns too (Font of
/// Inspiration, #1086).
Set<String> shortRestResourcesOf(
  String? classKey,
  MechanicalState state, {
  bool multiclass = false,
  int bardLevel = 0,
}) {
  final keys = state.resources.keys;
  final restored = {
    if (bardLevel >= fontOfInspirationLevel &&
        keys.contains(bardicInspirationResource))
      bardicInspirationResource,
    for (final key in keys)
      if (key.startsWith(pactSlotResourcePrefix)) key,
  };
  if (multiclass || !pactMagicClasses.contains(classKey)) {
    return restored;
  }
  if (restored.any((key) => key.startsWith(pactSlotResourcePrefix))) {
    return restored;
  }
  return {
    ...restored,
    for (final key in keys)
      if (key.startsWith(spellSlotResourcePrefix)) key,
  };
}

/// The most of a resource one proposal may spend or restore.
const maxResourceChange = 20;

/// The most hit dice one short rest may spend.
const maxHitDiceSpent = 20;

/// A resource or rest change the engine refuses; [problem] never holds the
/// model's own text.
class RestRejection extends ProposalRejection {
  const RestRejection(super.problem);
}

/// The key of [state]'s resources that [named] names: the same key without
/// regard to case, or with spaces in place of underscores. Null when it
/// names none.
String? resourceKey(MechanicalState state, String named) {
  String plain(String text) =>
      pyStrip(text).toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
  final wanted = plain(named);
  if (wanted.isEmpty) return null;
  for (final key in state.resources.keys) {
    if (plain(key) == wanted) return key;
  }
  return null;
}

/// [state] with [amount] of [resource] spent. Throws a [RestRejection] when
/// less than [amount] is left.
MechanicalState spendResource(
  MechanicalState state,
  String resource,
  int amount,
) {
  final left = state.remainingResources[resource] ?? 0;
  if (left < amount) throw const RestRejection('not enough of it is left');
  return _withSpent(state, {
    ...state.resourcesSpent,
    resource: (state.resourcesSpent[resource] ?? 0) + amount,
  });
}

/// [state] with up to [amount] of [resource] given back; the same state
/// when none of it was spent.
MechanicalState restoreResource(
  MechanicalState state,
  String resource,
  int amount,
) {
  final spent = state.resourcesSpent[resource] ?? 0;
  if (spent == 0) return state;
  final left = spent - amount;
  return _withSpent(state, {
    for (final MapEntry(:key, :value) in state.resourcesSpent.entries)
      if (key != resource) key: value,
    if (left > 0) resource: left,
  });
}

MechanicalState _withSpent(MechanicalState state, Map<String, int> spent) =>
    state.copyWith({
      'resources_spent': spent.values.any((value) => value > 0)
          ? {
              for (final MapEntry(:key, :value) in spent.entries)
                if (value > 0) key: value,
            }
          : null,
    });

/// The seed of a short rest's hit dice: the [index]th proposal of the turn
/// [turnId], so a turn tried again rolls the same.
int hitDiceSeed(String turnId, int index) =>
    checkSeed('$turnId:hit-dice:$index');

/// What a short rest did: [dice] hit dice of [sizes] (die size to how many)
/// were spent, [healed] hit points.
typedef ShortRest = ({
  MechanicalState state,
  int dice,
  int healed,
  Map<int, int> sizes,
});

/// [state] after a short rest that spends up to [hitDice] of its hit dice
/// (SRD 5.2.1): each is rolled with [seed] and adds the Constitution
/// modifier, at least 1 hit point a die, up to the maximum hit points. The
/// healing is recorded as `healing`. The keys in [restores] (a Pact Magic
/// caster's Pact slots) are restored too, and the class features that return
/// on a short rest (#1133).
///
/// With several die sizes (ADR-021 point 7) [dieSize] is the size the player
/// picked, and only dice of that size are spent. Without it the largest die
/// left is spent first, then the next. A size the character has none of left
/// spends nothing.
///
/// Throws a [RestRejection] at 0 hit points or dead: getting up from 0 is
/// for death saves and healing (#568).
ShortRest shortRest(
  MechanicalState state, {
  required int hitDice,
  required int seed,
  int? dieSize,
  Set<String> restores = const {},
  String source = 'engine',
  String reason = 'short rest',
  EngineEnv env = const EngineEnv(),
}) {
  if (isDead(state)) throw const RestRejection('the character is dead');
  // A rest needs at least 1 hit point to start (SRD 5.2.1).
  if (state.hitPointsCurrent == 0) {
    throw const RestRejection('the character is at 0 hit points');
  }
  var after = state;
  for (final key in {...restores, ...shortRestRegainsAll}) {
    after = restoreResource(after, key, after.resourcesSpent[key] ?? 0);
  }
  for (final key in shortRestRegainsOne) {
    after = restoreResource(after, key, 1);
  }
  final current = state.hitPointsCurrent;
  final maximum = state.hitPointsMaximum;
  final remaining = state.hitDiceRemainingBySize;
  if (current == null ||
      maximum == null ||
      remaining.isEmpty ||
      current >= maximum ||
      hitDice < 1) {
    return (state: after, dice: 0, healed: 0, sizes: const {});
  }
  // The dice to spend, die size to count: the picked size, else the largest
  // sizes first.
  final spend = <int, int>{};
  var wanted = hitDice;
  for (final MapEntry(key: size, value: left) in remaining.entries) {
    if (wanted < 1) break;
    if (dieSize != null && dieSize != size) continue;
    final count = wanted < left ? wanted : left;
    if (count < 1) continue;
    spend[size] = count;
    wanted -= count;
  }
  if (spend.isEmpty) {
    return (state: after, dice: 0, healed: 0, sizes: const {});
  }
  final random = PyRandom(seed);
  final constitution = abilityModifier(state.abilityScores?.constitution ?? 10);
  var rolled = 0;
  for (final MapEntry(key: size, value: count) in spend.entries) {
    for (var die = 0; die < count; die++) {
      final roll = random.randint(1, size) + constitution;
      rolled += roll < 1 ? 1 : roll;
    }
  }
  final dice = spend.values.fold<int>(0, (a, b) => a + b);
  if (remaining.length == 1) {
    after = after.copyWith({'hit_dice_spent': state.hitDiceSpent + dice});
  } else {
    var spent = after.resourcesSpent;
    for (final MapEntry(key: size, value: count) in spend.entries) {
      final key = '$hitDiceKeyPrefix$size';
      spent = {...spent, key: (spent[key] ?? 0) + count};
    }
    after = _withSpent(after, spent);
  }
  after = MechanicalStateEngine(env: env)
      .heal(after, rolled, source: source, reason: reason);
  return (
    state: after,
    dice: dice,
    healed: (after.hitPointsCurrent ?? 0) - current,
    sizes: spend,
  );
}

/// The Exhaustion level [state]'s conditions give: the highest of its
/// exhaustion conditions, 0 when it has none.
int exhaustionLevelOf(MechanicalState state) {
  var level = 0;
  for (final text in state.conditions) {
    final found = parseCondition(text);
    if (found?.level case final own? when own > level) level = own;
  }
  return level;
}

final _firstNumber = RegExp(r'\d+');

/// [state] with its Exhaustion lowered by one level (SRD 5.2.1: finishing
/// a long rest removes one level), recorded as the condition removed and
/// the lowered one added. With several exhaustion conditions the highest
/// is lowered, the first if they tie. Level 1 is removed; a lower level
/// keeps the text around its number (`exhaustion 3 from the curse` becomes
/// `exhaustion 2 from the curse`). The same state when it has none.
MechanicalState lowerExhaustion(
  MechanicalState state, {
  String source = 'engine',
  String reason = 'long rest',
  EngineEnv env = const EngineEnv(),
}) {
  String? chosen;
  var level = 0;
  for (final text in state.conditions) {
    final found = parseCondition(text);
    if (found?.level case final own? when own > level) {
      chosen = text;
      level = own;
    }
  }
  if (chosen == null) return state;
  final engine = MechanicalStateEngine(env: env);
  var after = engine.removeCondition(
    state,
    chosen,
    source: source,
    reason: reason,
  );
  if (level > 1) {
    final lowered = _firstNumber.hasMatch(chosen)
        ? chosen.replaceFirst(_firstNumber, '${level - 1}')
        : 'exhaustion ${level - 1}';
    after = engine.addCondition(after, lowered, source: source, reason: reason);
  }
  return after;
}

/// [state] after a long rest (SRD 5.2.1): hit points to the maximum, the
/// healing recorded as `healing`, and every hit die (of every size) and
/// resource restored, the Pact slots and the pooled spell slots alike, and
/// one level of Exhaustion removed (see [lowerExhaustion]) unless
/// [exhaustionRecovery] is off (#878).
/// Throws a [RestRejection] at 0 hit points or dead.
MechanicalState longRest(
  MechanicalState state, {
  bool exhaustionRecovery = true,
  String source = 'engine',
  String reason = 'long rest',
  EngineEnv env = const EngineEnv(),
}) {
  if (isDead(state)) throw const RestRejection('the character is dead');
  final current = state.hitPointsCurrent;
  final maximum = state.hitPointsMaximum;
  if (current == 0) {
    throw const RestRejection('the character is at 0 hit points');
  }
  var after = state;
  if (current != null && maximum != null && current < maximum) {
    after = MechanicalStateEngine(env: env)
        .heal(after, maximum - current, source: source, reason: reason);
  }
  after = after.copyWith({
    'resources_spent': null,
    'hit_dice_spent': null,
    'temporary_hit_points': null,
    // Raise Dead's penalty lessens by 1 (#1331).
    'revival_penalty': state.revivalPenalty > 1
        ? state.revivalPenalty - 1
        : null,
  });
  return exhaustionRecovery
      ? lowerExhaustion(after, source: source, reason: reason, env: env)
      : after;
}

/// [key] in words: "a level 1 spell slot" for `spell_slots_1`, or the key
/// with its underscores as spaces.
String resourceWords(String key, int amount) {
  if (key.startsWith(spellSlotResourcePrefix)) {
    final level = key.substring(spellSlotResourcePrefix.length);
    return amount == 1
        ? 'a level $level spell slot'
        : '$amount level $level spell slots';
  }
  final name = key.replaceAll('_', ' ');
  return amount == 1 ? name : '$amount $name';
}
