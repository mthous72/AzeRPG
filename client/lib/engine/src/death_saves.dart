/// Death saves (#568): a player character at 0 hit points in a D&D 5e
/// campaign is dying, and rolls a death save at the start of each of the
/// player's turns, as the 5e SRD has it.
///
/// - A d20 with no modifiers: 10 or more is a success, less a failure. A 1
///   counts as two failures; a 20 restores 1 hit point, and the character
///   wakes.
/// - Three successes make the character stable: unconscious at 0 hit
///   points, rolling no more saves. Three failures kill them.
///
/// The counts are on the character's [MechanicalState] while they are
/// dying; [stableCondition] and [deadCondition] are conditions, added by
/// the engine and recorded in the audit history like
/// [unconsciousCondition]. The backend had no death saves (ADR-009), so
/// this has no parity fixtures.
library;

import 'check_decision.dart' show checkSeed;
import 'mechanics.dart';
import 'models.dart';
import 'py_random.dart';
import 'schema.dart';
import 'spell_dice.dart';
import 'turn_mechanics.dart'
    show engineMechanicalSource, hasCondition, unconsciousCondition;

/// The condition of a dying character whose saves reached three successes,
/// or whom someone stabilized.
const stableCondition = 'stable';

/// The condition of a character whose saves reached three failures, or who
/// took massive damage.
const deadCondition = 'dead';

/// How many successes, or failures, end the saves.
const deathSaveLimit = 3;

/// The lowest roll that is a success.
const deathSaveTarget = 10;

/// What one death save did.
abstract final class DeathSaveOutcome {
  static const success = 'success';
  static const failure = 'failure';

  /// A natural 1: two failures.
  static const twoFailures = 'two_failures';

  /// A natural 20: 1 hit point back, awake.
  static const revived = 'revived';

  /// The third success.
  static const stable = 'stable';

  /// The third failure.
  static const dead = 'dead';
}

/// Whether [state] is dying: at 0 hit points, unconscious, and neither
/// stable nor dead.
bool isDying(MechanicalState state) =>
    state.hitPointsCurrent == 0 &&
    hasCondition(state, unconsciousCondition) &&
    !hasCondition(state, stableCondition) &&
    !hasCondition(state, deadCondition);

/// Whether [state] is dead.
bool isDead(MechanicalState state) => hasCondition(state, deadCondition);

/// What the narrator is told on a turn of a player story whose character,
/// [name], is dead (#1208).
String deadPlayerInstruction(String name) =>
    '$name is dead. They cannot act, speak or move, and nothing in this turn '
    'brings them back. Their body does not breathe, stir or make a sound, not '
    'even slightly. Narrate what happens without them.';

/// The player's action on such a turn: [playerInput] is what the player
/// wrote, and the narrator is told beside it that none of it happens, where
/// a model that follows the action line heeds it.
String deadPlayerAction(String name, String playerInput) =>
    'The player wrote: $playerInput\n'
    'None of it happens, because $name is dead. Do not narrate any of it as '
    'done, tried or half done. $name does not breathe, move, speak, see or '
    'feel. Narrate only what the other characters and the world do now.';

/// Whether [state] is down: dead, dying, stable or otherwise at 0 hit points
/// or unconscious. A character who is down cannot act (#858).
bool isDown(MechanicalState state) =>
    isDead(state) ||
    state.hitPointsCurrent == 0 ||
    hasCondition(state, unconsciousCondition);

/// [state] with its saves started at none, as a character falls to 0.
MechanicalState startDeathSaves(MechanicalState state) =>
    state.copyWith({'death_save_successes': 0, 'death_save_failures': 0});

/// [state] with no death saves, as a character who is not dying has.
MechanicalState clearDeathSaves(MechanicalState state) =>
    state.copyWith({'death_save_successes': null, 'death_save_failures': null});

/// [state] after [count] failures, such as damage while dying: dead, with
/// its saves cleared, at the third. [reason] is recorded with
/// [deadCondition].
MechanicalState addDeathSaveFailures(
  MechanicalState state,
  int count, {
  required String reason,
  EngineEnv env = const EngineEnv(),
}) {
  final failures = (state.deathSaveFailures ?? 0) + count;
  if (failures >= deathSaveLimit) {
    return killed(state, reason: reason, env: env);
  }
  return state.copyWith({
    'death_save_successes': state.deathSaveSuccesses ?? 0,
    'death_save_failures': failures,
  });
}

/// [state] dead: [deadCondition] added for [reason], its saves cleared.
MechanicalState killed(
  MechanicalState state, {
  required String reason,
  EngineEnv env = const EngineEnv(),
}) => clearDeathSaves(
  MechanicalStateEngine(env: env).addCondition(
    state,
    deadCondition,
    source: engineMechanicalSource,
    reason: reason,
  ),
);

/// [state] stable: [stableCondition] added for [reason], its saves cleared.
MechanicalState stabilized(
  MechanicalState state, {
  required String reason,
  EngineEnv env = const EngineEnv(),
}) => clearDeathSaves(
  MechanicalStateEngine(env: env).addCondition(
    state,
    stableCondition,
    source: engineMechanicalSource,
    reason: reason,
  ),
);

/// The seed of the death save of turn [turnId]: the same for the same turn,
/// so a turn tried again rolls the same die, and not the turn's check's.
///
/// With a [characterId] (an NPC of a game master story, #847) the seed is the
/// character's own, so each dying NPC rolls its own die. Without one it is
/// exactly the player's seed.
int deathSaveSeed(String turnId, {String? characterId}) => checkSeed(
  characterId == null
      ? '$turnId:death-save'
      : '$turnId:death-save:$characterId',
);

/// One death save, rolled by the engine for the character [name] (the player
/// character, or with a [characterId] an NPC of a game master story).
class DeathSaveRoll {
  const DeathSaveRoll({
    required this.name,
    this.characterId,
    required this.die,
    required this.outcome,
    required this.successes,
    required this.failures,
    required this.state,
    this.penalty = 0,
    this.dice = '',
  });

  final String name;

  /// The ID of the NPC that rolled, or null for the player character.
  final String? characterId;

  /// The d20, 1 to 20.
  final int die;

  /// What Raise Dead takes from it (#1331).
  final int penalty;

  /// Bless's and Bane's dice (#1134), as the line shows them.
  final String dice;

  String get _rolled => '${penalty > 0 ? '$die - $penalty' : '$die'}$dice';

  /// One of [DeathSaveOutcome].
  final String outcome;

  /// The successes and failures after the roll, before a third clears
  /// them.
  final int successes;
  final int failures;

  /// The character's state after the roll.
  final MechanicalState state;

  String get _tally =>
      '${_count(successes, 'success', 'successes')}, '
      '${_count(failures, 'failure', 'failures')}';

  /// The result as the player is shown it, such as "Death save: 7, a
  /// failure (1 success, 2 failures)."
  String get summary => switch (outcome) {
    DeathSaveOutcome.success => 'Death save: $_rolled, a success ($_tally).',
    DeathSaveOutcome.failure => 'Death save: $_rolled, a failure ($_tally).',
    DeathSaveOutcome.twoFailures => 'Death save: 1, two failures ($_tally).',
    DeathSaveOutcome.stable =>
      'Death save: $_rolled, a third success: $name is stable.',
    DeathSaveOutcome.dead =>
      'Death save: $_rolled, a third failure: $name has died.',
    _ => 'Death save: 20! $name regains 1 hit point and wakes.',
  };

  /// What the model is told: the result is final, and what it means for
  /// the narration.
  String get instruction {
    final then = switch (outcome) {
      DeathSaveOutcome.stable =>
        '$name is stable: still unconscious at 0 hit points, but no longer '
            'dying. They cannot act until healed.',
      DeathSaveOutcome.dead =>
        '$name has died. Narrate their death. They take no further action, '
            'and nothing in this turn brings them back.',
      DeathSaveOutcome.revived =>
        '$name regains 1 hit point and wakes: they can act again.',
      _ =>
        '$name is unconscious and dying: they cannot act this turn. '
            'Three failures kill them; three successes, healing or someone '
            'stabilizing them saves them.',
    };
    return 'Death save this turn, rolled by the engine (final; the narration '
        'must follow it): $summary $then';
  }

  /// Kept on the saved turn as an outcome's payload.
  Map<String, dynamic> get json => {
    'character_id': ?characterId,
    'die': die,
    'outcome': outcome,
    'successes': successes,
    'failures': failures,
    'summary': summary,
  };

  /// The outcome the saved turn keeps, of kind [deathSaveOutcomeKind].
  TurnOutcome turnOutcome({EngineEnv env = const EngineEnv()}) =>
      TurnOutcome.validate({
        'kind': deathSaveOutcomeKind,
        'payload': json,
      }, env);
}

/// The kind of a saved turn's death save outcome.
const deathSaveOutcomeKind = 'death_save';

/// The summaries of the death saves in a saved turn's [outcomes], as the
/// player was shown them.
List<String> savedDeathSaves(Object? outcomes) => [
  if (outcomes is List)
    for (final outcome in outcomes)
      if (outcome is Map && outcome['kind'] == deathSaveOutcomeKind)
        if (outcome['payload'] case {'summary': final String summary}) summary,
];

/// The NPC IDs of the death saves in a saved turn's [outcomes], in the order
/// of [savedDeathSaves]: null for the player character's (#847).
List<String?> savedDeathSaveCharacters(Object? outcomes) => [
  if (outcomes is List)
    for (final outcome in outcomes)
      if (outcome is Map && outcome['kind'] == deathSaveOutcomeKind)
        if (outcome['payload'] case {'summary': String _})
          switch (outcome['payload']) {
            {'character_id': final String id} when id.isNotEmpty => id,
            _ => null,
          },
];

String _count(int count, String one, String many) =>
    '$count ${count == 1 ? one : many}';

/// The death save of the dying player character [name], whose state is
/// [state], rolled with [seed]; null when they are not dying.
DeathSaveRoll? rollDeathSave(
  String name,
  MechanicalState state, {
  required int seed,
  String? characterId,
  EngineEnv env = const EngineEnv(),
}) {
  if (!isDying(state)) return null;
  final die = PyRandom(seed).randint(1, 20);
  final dice = spellDice(
    blessed: isBlessed(state),
    baned: isBaned(state),
    seed: seed,
  );
  final engine = MechanicalStateEngine(env: env);
  var successes = state.deathSaveSuccesses ?? 0;
  var failures = state.deathSaveFailures ?? 0;
  String outcome;
  MechanicalState after;
  if (die == 20) {
    outcome = DeathSaveOutcome.revived;
    after = state.hitPointsMaximum == null
        ? state.copyWith({'hit_points_current': 1})
        : engine.heal(
            state,
            1,
            source: engineMechanicalSource,
            reason: 'death save of 20',
          );
    after = clearDeathSaves(
      engine.removeCondition(
        after,
        _stored(after, unconsciousCondition),
        source: engineMechanicalSource,
        reason: 'death save of 20',
      ),
    );
  } else if (die != 1 &&
      die - state.revivalPenalty + spellDiceTotal(dice) >= deathSaveTarget) {
    successes++;
    if (successes >= deathSaveLimit) {
      outcome = DeathSaveOutcome.stable;
      after = stabilized(state, reason: 'three death save successes', env: env);
    } else {
      outcome = DeathSaveOutcome.success;
      after = state.copyWith({
        'death_save_successes': successes,
        'death_save_failures': failures,
      });
    }
  } else {
    failures = (failures + (die == 1 ? 2 : 1)).clamp(0, deathSaveLimit);
    if (failures >= deathSaveLimit) {
      outcome = DeathSaveOutcome.dead;
      after = killed(state, reason: 'three death save failures', env: env);
    } else {
      outcome = die == 1
          ? DeathSaveOutcome.twoFailures
          : DeathSaveOutcome.failure;
      after = state.copyWith({
        'death_save_successes': successes,
        'death_save_failures': failures,
      });
    }
  }
  return DeathSaveRoll(
    penalty: state.revivalPenalty,
    dice: spellDiceText(dice),
    name: name,
    characterId: characterId,
    die: die,
    outcome: outcome,
    successes: successes,
    failures: failures,
    state: after,
  );
}

/// The stored spelling of [condition] in [state].
String _stored(MechanicalState state, String condition) =>
    state.conditions.firstWhere(
      (item) => item.toLowerCase() == condition,
      orElse: () => condition,
    );
