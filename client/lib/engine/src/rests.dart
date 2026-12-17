/// Spending and restoring resources, and short and long rests (#569), per
/// the SRD 5.2.1.
///
/// A character's `resources` and `hit_dice` are the card's maximums; the
/// story keeps only what was spent (`resources_spent`, `hit_dice_spent`),
/// so a sheet change reaches play and a long rest is "nothing spent".
library;

import 'ability_generation.dart';
import 'check_decision.dart';
import 'death_saves.dart';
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

/// The resource keys a short rest restores for a character of [classKey]
/// with [state]: a Pact Magic caster's spell slots, else none.
Set<String> shortRestResourcesOf(String? classKey, MechanicalState state) =>
    pactMagicClasses.contains(classKey)
        ? {
            for (final key in state.resources.keys)
              if (key.startsWith(spellSlotResourcePrefix)) key,
          }
        : const {};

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
    MechanicalState state, String resource, int amount) {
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
    MechanicalState state, String resource, int amount) {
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

/// What a short rest did.
typedef ShortRest = ({MechanicalState state, int dice, int healed});

/// [state] after a short rest that spends up to [hitDice] of its hit dice
/// (SRD 5.2.1): each is rolled with [seed] and adds the Constitution
/// modifier, at least 1 hit point a die, up to the maximum hit points. The
/// healing is recorded as `healing`. The keys in [restores] (a Pact Magic
/// caster's spell slots) are restored too.
///
/// A character at 0 hit points spends no hit dice: getting up from 0 is
/// for death saves and healing (#568). The dead take no rest.
ShortRest shortRest(
  MechanicalState state, {
  required int hitDice,
  required int seed,
  Set<String> restores = const {},
  String source = 'engine',
  String reason = 'short rest',
  EngineEnv env = const EngineEnv(),
}) {
  if (isDead(state)) throw const RestRejection('the character is dead');
  var after = state;
  for (final key in restores) {
    after = restoreResource(after, key, after.resourcesSpent[key] ?? 0);
  }
  final current = state.hitPointsCurrent;
  final maximum = state.hitPointsMaximum;
  final size = state.hitDieSize;
  final left = state.hitDiceRemaining ?? 0;
  if (current == null ||
      maximum == null ||
      size == null ||
      current == 0 ||
      current >= maximum ||
      hitDice < 1 ||
      left < 1) {
    return (state: after, dice: 0, healed: 0);
  }
  final dice = hitDice < left ? hitDice : left;
  final random = PyRandom(seed);
  final constitution = abilityModifier(state.abilityScores?.constitution ?? 10);
  var rolled = 0;
  for (var die = 0; die < dice; die++) {
    final roll = random.randint(1, size) + constitution;
    rolled += roll < 1 ? 1 : roll;
  }
  after = after.copyWith({'hit_dice_spent': state.hitDiceSpent + dice});
  after = MechanicalStateEngine(env: env)
      .heal(after, rolled, source: source, reason: reason);
  return (
    state: after,
    dice: dice,
    healed: (after.hitPointsCurrent ?? 0) - current,
  );
}

/// [state] after a long rest (SRD 5.2.1): hit points to the maximum, the
/// healing recorded as `healing`, and every hit die and resource restored.
/// Throws a [RestRejection] at 0 hit points or dead.
MechanicalState longRest(
  MechanicalState state, {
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
  return after.copyWith({'resources_spent': null, 'hit_dice_spent': null});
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
