/// Hex and Hunter's Mark (#1134, SRD 5.2.1 `spells.md`): the target each
/// is on, kept with it as a condition and a timer that names the caster. The
/// extra die is rolled in `rollRound`.
library;

import 'check_stats.dart' show skillKey;
import 'condition_timers.dart';
import 'models.dart';

const hexedCondition = 'hexed';
const quarryCondition = 'marked as quarry';

/// A spell that adds a die to its caster's hits on one target.
typedef MarkSpell = ({String condition, String type});

const _markSpells = <String, MarkSpell>{
  'hex': (condition: hexedCondition, type: 'necrotic'),
  "hunter's-mark": (condition: quarryCondition, type: 'force'),
};

/// The one [held] is, or null.
MarkSpell? markSpell(Concentration? held) =>
    held == null ? null : _markSpells[skillKey(held.spell)];

/// Whether [target] bears [mark] from the one named [caster].
bool bearsMark(MechanicalState target, MarkSpell mark, String caster) =>
    target.conditionTimers.any(
      (timer) =>
          timer.condition == mark.condition &&
          timer.from == caster &&
          target.conditions.any((text) => timesCondition(timer, text)),
    );

/// [target] with [mark], moved to it by [caster], who holds [held].
MechanicalState marked(
  MechanicalState target,
  MarkSpell mark,
  String caster,
  Concentration held,
) => withTimers(
  target.copyWith({
    'conditions': [
      for (final text in target.conditions)
        if (text != mark.condition) text,
      mark.condition,
    ],
  }),
  [
    for (final timer in target.conditionTimers)
      if (timer.condition != mark.condition) timer,
    ConditionTimer.raw({
      'condition': mark.condition,
      'from': caster,
      'since': held.since,
      if (held.json['until'] case final Object until) 'until': until,
      if (held.json['until'] == null) 'turns': minuteTurns,
    }),
  ],
);

/// How many minutes a cast of [spell] with a slot of [level] may be held,
/// where a higher slot makes it last longer; else [minutes].
int minutesAt(String spell, int minutes, int? level) {
  final at = level ?? 1;
  return switch (skillKey(spell)) {
    'hex' when at >= 5 => 1440,
    'hex' when at >= 3 => 480,
    'hex' when at == 2 => 240,
    "hunter's-mark" when at >= 5 => 1440,
    "hunter's-mark" when at >= 3 => 480,
    _ => minutes,
  };
}
