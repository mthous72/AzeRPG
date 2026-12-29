// Blindness/Deafness and Charm Person (#1134).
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
        'resources': {
          'spell_slots_1': 1,
          'spell_slots_2': 1,
          'spell_slots_3': 1,
        },
      }),
    );

ConcentrationResult cast(
  String spell,
  List<String> on, {
  Map<String, MechanicalCharacter>? among,
  String action = '',
  int dc = 30,
}) => castSpells(
  [(by: 'Mira', spell: spell, on: on)],
  among ??
      {
        'player': one('Mira'),
        'Thug 1': one('Thug 1', creature: true),
        'Thug 2': one('Thug 2', creature: true),
      },
  // As a sheet lists them.
  known: {
    'player': ['blindnessdeafness', 'charm-person'],
  },
  turnId: 't',
  clock: 100,
  action: action,
  saves: SpellSaves(dc: (_, _) => dc, bonus: (_, _) => 0),
);

int slots(ConcentrationResult done, int level) =>
    done.characters['player']!.state.remainingResources['spell_slots_$level']!;

List<String> on(ConcentrationResult done, String key) =>
    done.characters[key]!.state.conditions;

void main() {
  test('Blindness blinds for a minute, with a repeat save', () {
    final done = cast('Blindness/Deafness', ['Thug 1']);
    expect(on(done, 'Thug 1'), ['blinded']);
    expect(on(done, 'Thug 2'), isEmpty);
    expect(slots(done, 2), 0);
    expect(done.characters['player']!.state.concentration, isNull);
    final timer = done.characters['Thug 1']!.state.conditionTimers.single;
    expect(timer.repeats, isTrue);
    expect(timer.save, 'constitution');
    expect(timer.turns, minuteTurns);
  });

  test('it deafens when the words ask for that', () {
    final done = cast('Deafness', [
      'Thug 1',
    ], action: 'I deafen the first thug.');
    expect(on(done, 'Thug 1'), ['deafened']);
  });

  test('a higher slot takes one more target', () {
    final among = {
      'player': one('Mira').withState(
        one('Mira').state.copyWith({
          'resources': {'spell_slots_3': 1},
        }),
      ),
      'Thug 1': one('Thug 1', creature: true),
      'Thug 2': one('Thug 2', creature: true),
    };
    final done = cast('Blindness/Deafness', ['Thug 1', 'Thug 2'], among: among);
    expect(on(done, 'Thug 1'), ['blinded']);
    expect(on(done, 'Thug 2'), ['blinded']);
  });

  test('a save shakes off the spell, and the slot is still spent', () {
    final done = cast('Charm Person', ['Thug 1'], dc: 1);
    expect(on(done, 'Thug 1'), isEmpty);
    expect(slots(done, 1), 0);
  });

  test('a charm keeps the caster safe, and ends on harm', () {
    final done = cast('Charm Person', ['Thug 1']);
    final thug = done.characters['Thug 1']!;
    expect(isCharmedBy(thug.state, 'Mira'), isTrue);
    expect(underSpell(thug.state), isTrue);
    expect(thug.state.conditionTimers.single.until, 160);
    final hurt = {
      ...done.characters,
      'Thug 1': thug.withState(
        MechanicalStateEngine().damage(
          thug.state,
          3,
          source: engineMechanicalSource,
          reason: 'a blow',
        ),
      ),
    };
    final after = holdSpells(
      done.characters,
      hurt,
      bonus: (_) => 0,
      turnId: 'u',
      phase: 'round',
    );
    expect(on(after, 'Thug 1'), isEmpty);
    expect(underSpell(after.characters['Thug 1']!.state), isFalse);
  });

  test('in a fight, what the spell does asks about it', () {
    const spells = ['Blindness/Deafness', 'Charm Person'];
    expect(speaksOfMagic('I deafen the shaman.', spells), isTrue);
    expect(speaksOfMagic('I charm the raider.', spells), isTrue);
    expect(speaksOfMagic('I deafen the shaman.', ['Bless']), isFalse);
    expect(speaksOfMagic('I stab the raider.', spells), isFalse);
  });

  test('no slot goes on a target already under it', () {
    final first = cast('Charm Person', ['Thug 1']);
    final again = castSpells(
      const [
        (by: 'Mira', spell: 'Charm Person', on: ['Thug 1']),
      ],
      {...first.characters, 'player': one('Mira')},
      known: {
        'player': ['charm-person'],
      },
      turnId: 'u',
      clock: 101,
      saves: SpellSaves(dc: (_, _) => 30, bonus: (_, _) => 0),
    );
    expect(again.lines, isEmpty);
    expect(slots(again, 1), 1);
  });
}
