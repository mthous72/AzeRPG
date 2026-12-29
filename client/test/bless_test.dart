// Bless and Bane (#1134).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const env = EngineEnv();

MechanicalCharacter one(String name, {bool creature = false}) =>
    MechanicalCharacter(
      characterId: name,
      name: name,
      creature: creature,
      state: MechanicalState.validate({
        'hit_points_current': 20,
        'hit_points_maximum': 20,
        'resources': {'spell_slots_1': 2},
      }),
    );

ConcentrationResult cast(String spell, List<String> on, {String turn = 't'}) =>
    castSpells(
      [(by: 'Mira', spell: spell, on: on)],
      {
        'player': one('Mira'),
        'Bram': one('Bram'),
        'Ghoul': one('Ghoul', creature: true),
      },
      known: {
        'player': [spell],
      },
      turnId: turn,
      clock: 0,
      saves: SpellSaves(dc: (_, _) => 30, bonus: (_, _) => 0),
    );

void main() {
  test('Bless is on the caster\'s own side, with no save', () {
    final done = cast('Bless', const []);
    expect(isBlessed(done.characters['player']!.state), isTrue);
    expect(isBlessed(done.characters['Bram']!.state), isTrue);
    expect(isBlessed(done.characters['Ghoul']!.state), isFalse);
    expect(done.lines.map((line) => line.text), contains('Bram is blessed.'));
  });

  test('Bless names whom it helps, and ends with the concentration', () {
    final done = cast('Bless', const ['Bram']);
    expect(isBlessed(done.characters['player']!.state), isFalse);
    final over = castSpells(
      const [(by: 'Mira', spell: null, on: [])],
      done.characters,
      known: const {},
      turnId: 'u',
      clock: 0,
    );
    expect(isBlessed(over.characters['Bram']!.state), isFalse);
    expect(over.characters['Bram']!.state.conditions, isEmpty);
  });

  test('Bane takes a die from a foe that fails its save', () {
    final done = cast('Bane', const ['Ghoul']);
    expect(isBaned(done.characters['Ghoul']!.state), isTrue);
    final save = rollConditionSave(
      done.characters['Ghoul']!.state,
      ability: 'wisdom',
      dc: 10,
      bonus: 0,
      seed: 'x',
    );
    expect(save.roll, contains('(Bane)'));
  });

  test('a blessing only spoken of adds nothing', () {
    final state = one('Mira').state.copyWith({
      'conditions': ['blessed'],
    });
    expect(isBlessed(state), isFalse);
  });

  test('a die is one to four, and none without either spell', () {
    for (var seed = 0; seed < 40; seed++) {
      final total = spellDiceTotal(
        spellDice(blessed: true, baned: false, seed: seed),
      );
      expect(total, inInclusiveRange(1, 4));
    }
    expect(spellDice(blessed: false, baned: false, seed: 1), isEmpty);
  });
}
