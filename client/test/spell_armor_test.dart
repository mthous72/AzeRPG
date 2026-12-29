// Shield of Faith, Mage Armor and Barkskin (#1134).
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
        'armor_class': 12,
        'resources': {'spell_slots_1': 2, 'spell_slots_2': 2},
      }),
    );

Map<String, MechanicalCharacter> party() => {
  'player': one('Mira'),
  'Bram': one('Bram'),
  'Ghoul': one('Ghoul', creature: true),
};

ConcentrationResult cast(
  List<(String, List<String>)> spells, {
  Map<String, MechanicalCharacter>? on,
  int? Function(String target)? mageArmor,
  String turn = 't',
}) => castSpells(
  [for (final (spell, names) in spells) (by: 'Mira', spell: spell, on: names)],
  on ?? party(),
  known: {
    'player': ['Shield of Faith', 'Mage Armor', 'Barkskin'],
  },
  turnId: turn,
  clock: 100,
  saves: SpellSaves(
    dc: (_, _) => 12,
    bonus: (_, _) => 0,
    mageArmor: mageArmor ?? (_) => 3,
  ),
);

int armor(ConcentrationResult done, String key) =>
    armorClassWith(done.characters[key]!.state, 12);

int slots(ConcentrationResult done, [int level = 1]) =>
    done.characters['player']!.state.remainingResources['spell_slots_$level']!;

void main() {
  test('Shield of Faith adds 2 to one ally while it is held', () {
    final done = cast([
      ('Shield of Faith', ['Bram']),
    ]);
    expect(armor(done, 'Bram'), 14);
    expect(armor(done, 'player'), 12);
    final over = castSpells(
      const [(by: 'Mira', spell: null, on: [])],
      done.characters,
      known: const {},
      turnId: 'u',
      clock: 100,
    );
    expect(armor(over, 'Bram'), 12);
  });

  test('Mage Armor lasts eight hours and needs no concentration', () {
    final done = cast([
      ('Mage Armor', const []),
      ('Shield of Faith', const []),
    ]);
    expect(armor(done, 'player'), 17);
    expect(slots(done), 0);
    final state = done.characters['player']!.state;
    expect(state.concentration?.spell, 'Shield of Faith');
    final timer = state.conditionTimers.firstWhere(
      (timer) => timer.condition == mageArmoredCondition,
    );
    expect(timer.until, 100 + 480);
    expect(timer.turns, isNull);
  });

  test('Mage Armor is not cast on one in armor, and costs no slot', () {
    final done = cast([('Mage Armor', const [])], mageArmor: (_) => null);
    expect(armor(done, 'player'), 12);
    expect(slots(done), 2);
    expect(done.lines.single.text, contains('does nothing for Mira'));
  });

  test('a spell already on its target is not cast again', () {
    final first = cast([('Mage Armor', const [])]);
    final again = cast(
      [('Mage Armor', const [])],
      on: first.characters,
      turn: 'u',
    );
    expect(slots(again), 1);
    expect(again.lines, isEmpty);
  });

  test('Barkskin raises a low armor class to 17 and no higher', () {
    final done = cast([('Barkskin', const [])]);
    expect(armor(done, 'player'), 17);
    expect(slots(done, 2), 1);
    expect(armorClassWith(done.characters['player']!.state, 19), 19);
  });

  test('a mark only spoken of changes nothing', () {
    final state = one('Mira').state.copyWith({
      'conditions': [shieldedCondition, barkSkinnedCondition],
    });
    expect(armorClassWith(state, 12), 12);
  });

  test('putting on armor ends Mage Armor', () {
    final done = cast([('Mage Armor', const [])]);
    final state = withoutMageArmor(done.characters['player']!.state);
    expect(state.conditions, isEmpty);
    expect(state.conditionTimers, isEmpty);
  });

  test('the request excepts each helping spell someone can cast', () {
    String request(List<String> spells) =>
        castRequest([(name: 'Mira', spells: spells, holding: null)]);
    expect(request(['Bless']), contains('Bless is the exception: its "on"'));
    expect(
      request(['Bless', 'Mage Armor']),
      contains('Bless, Mage Armor are the exceptions: their "on"'),
    );
    expect(request(['Web']), isNot(contains('exception')));
  });
}
