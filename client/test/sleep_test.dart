// Sleep (#1134): incapacitated, then asleep on a second failed save.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

MechanicalCharacter one(String name, {bool creature = false}) =>
    MechanicalCharacter(
      characterId: name,
      name: name,
      creature: creature,
      state: MechanicalState.validate({
        'hit_points_current': 20,
        'hit_points_maximum': 20,
        'resources': {'spell_slots_1': 1},
      }),
    );

ConcentrationResult cast({bool Function(String)? sleepless}) => castSpells(
  [
    (by: 'Mira', spell: 'Sleep', on: const ['Thug']),
  ],
  {'player': one('Mira'), 'Thug': one('Thug', creature: true)},
  known: {
    'player': ['sleep'],
  },
  turnId: 't',
  clock: 0,
  saves: SpellSaves(dc: (_, _) => 30, bonus: (_, _) => 0, sleepless: sleepless),
);

({MechanicalState state, List<String> ended})? tick(
  MechanicalState state, {
  int bonus = 0,
}) => tickConditions(
  state,
  name: 'Thug',
  target: 'Thug',
  turnId: 'u',
  clock: 0,
  moved: false,
  bonus: (_) => bonus,
);

ConcentrationResult asleep() {
  final first = cast();
  final thug = first.characters['Thug']!;
  return ConcentrationResult({
    ...first.characters,
    'Thug': thug.withState(tick(thug.state)!.state),
  });
}

void main() {
  test('a failed save incapacitates, and a second puts to sleep', () {
    final done = cast();
    expect(done.characters['Thug']!.state.conditions, ['incapacitated']);
    final ticked = tick(done.characters['Thug']!.state)!;
    expect(ticked.state.conditions, ['unconscious']);
    expect(ticked.ended.single, contains('failed: unconscious'));
    final timer = ticked.state.conditionTimers.single;
    expect(timer.repeats, isFalse);
    expect(timer.turns, minuteTurns - 1);
  });

  test('a second save made ends it', () {
    final ticked = tick(cast().characters['Thug']!.state, bonus: 40)!;
    expect(ticked.state.conditions, isEmpty);
    expect(ticked.state.conditionTimers, isEmpty);
  });

  test('one asleep is still held, and wakes with the spell', () {
    final slept = asleep();
    final released = releaseSpells(slept.characters);
    final caster = released.characters['player'] ?? slept.characters['player']!;
    expect(caster.state.concentration?.spell, 'Sleep');
    final over = castSpells(
      const [(by: 'Mira', spell: null, on: [])],
      slept.characters,
      known: const {},
      turnId: 'v',
      clock: 0,
    );
    expect(over.characters['Thug']!.state.conditions, isEmpty);
  });

  test('damage wakes the sleeper', () {
    final slept = asleep();
    final thug = slept.characters['Thug']!;
    final after = holdSpells(
      slept.characters,
      {
        ...slept.characters,
        'Thug': thug.withState(
          MechanicalStateEngine().damage(
            thug.state,
            3,
            source: engineMechanicalSource,
            reason: 'a blow',
          ),
        ),
      },
      bonus: (_) => 0,
      turnId: 'v',
      phase: 'round',
      saves: SpellSaves(dc: (_, _) => 30, bonus: (_, _) => 0),
    );
    expect(after.characters['Thug']!.state.conditions, isEmpty);
  });

  test('one who cannot sleep is not touched', () {
    final done = cast(sleepless: (_) => true);
    expect(done.characters['Thug']!.state.conditions, isEmpty);
    expect(done.lines.map((line) => line.text), [
      contains('casts Sleep'),
      contains('no effect on Thug'),
      contains('holds nobody'),
    ]);
  });

  test('every creature that never sleeps is one of the monsters', () {
    final json = jsonDecode(
      File('assets/srd/monsters.json').readAsStringSync(),
    );
    final list = json is Map ? json['monsters'] as List : json as List;
    final names = {for (final one in list) (one as Map)['name']};
    expect(neverSleeps.difference(names), isEmpty);
  });
}
