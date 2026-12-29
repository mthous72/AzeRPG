/// The die Bless adds to attack rolls and saving throws, and Bane takes from
/// them (#1134, SRD 5.2.1 `spells.md`). The engine knows of either from the
/// timer it put on with the spell's condition, so a blessing the story only
/// speaks of adds nothing.
library;

import 'check_advantage.dart' show CheckPenalty;
import 'check_decision.dart' show checkSeed;
import 'concentration.dart' show comesFrom;
import 'condition_timers.dart' show timesCondition;
import 'models.dart';
import 'py_random.dart';

const blessedCondition = 'blessed';
const banedCondition = 'baned';

bool _under(MechanicalState state, String condition, String spell) =>
    state.conditionTimers.any(
      (timer) =>
          timer.condition == condition &&
          comesFrom(timer.from ?? '', spell) &&
          state.conditions.any((text) => timesCondition(timer, text)),
    );

bool isBlessed(MechanicalState state) =>
    _under(state, blessedCondition, 'Bless');

bool isBaned(MechanicalState state) => _under(state, banedCondition, 'Bane');

/// The dice of one d20 roll, rolled from [seed]: none for one under neither.
/// Their own seed, so the other dice of a turn roll as they did.
List<CheckPenalty> spellDice({
  required bool blessed,
  required bool baned,
  required Object seed,
}) {
  if (!blessed && !baned) return const [];
  final random = PyRandom(checkSeed('$seed:spell-dice'));
  return [
    if (blessed) CheckPenalty('Bless d4', random.randint(1, 4)),
    if (baned) CheckPenalty('Bane d4', -random.randint(1, 4)),
  ];
}

/// What [dice] add up to.
int spellDiceTotal(List<CheckPenalty> dice) =>
    dice.fold(0, (sum, die) => sum + die.amount);

/// [dice] as a roll's line shows them, such as ` + 3 (Bless)`.
String spellDiceText(List<CheckPenalty> dice) => [
  for (final die in dice)
    ' ${die.amount < 0 ? '-' : '+'} ${die.amount.abs()} '
        '(${die.reason.split(' ').first})',
].join();
