// A held spell keeps the level of the slot it was cast with (#1134).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

const env = EngineEnv();

Map<String, dynamic> asset(String name) =>
    jsonDecode(File('assets/srd/$name').readAsStringSync())
        as Map<String, dynamic>;

final rules = SrdRules.fromJson(asset('srd-5.2.1.json'));
final spells = [
  for (final spell in asset('spell_damage.json')['spells'] as List)
    SpellDamage.fromJson(spell as Map<String, dynamic>),
];

final sheet = CharacterSheet.validate({
  ...sheetJson(cls: 'cleric', level: 7, subclass: 'life'),
  'spells': [
    for (final spell in ['spirit-guardians', 'hold-person', 'bless'])
      {'spell': spell, 'prepared': true},
  ],
});

final ari = MechanicalCharacter(
  characterId: 'ari',
  name: 'Ari',
  state: MechanicalState.validate({
    'level': 7,
    'hit_points_current': 40,
    'hit_points_maximum': 40,
    'resources': {'spell_slots_1': 1, 'spell_slots_3': 1, 'spell_slots_4': 1},
  }),
);

final wolf = Foe(
  name: 'Wolf',
  armorClass: 12,
  hitPoints: 200,
  maximum: 200,
  saves: const [0, 0, 0, 0, 0, 0],
);

ConcentrationResult cast(String spell, String action) => castSpells(
  [
    (by: 'Ari', spell: spell, on: const ['Wolf']),
  ],
  {'player': ari, 'Wolf': wolf.character(env)},
  known: {
    'player': [for (final one in sheet.spells) one.spell],
  },
  turnId: 't',
  clock: 0,
  action: action,
);

int left(ConcentrationResult done, int level) =>
    done.characters['player']!.state.remainingResources['spell_slots_$level']!;

/// The line of the damage Spirit Guardians does the wolf.
String struck(ConcentrationResult done, String turnId) => rollRound(
  const FightPlan(
    attacks: [(attacker: 'Ari', target: 'Wolf', using: 'Spirit Guardians')],
  ),
  fight: Fight([wolf]),
  ready: const {},
  characters: done.characters,
  sheets: {'player': FighterSheet(sheet: sheet)},
  turnId: turnId,
  rules: rules,
  spells: spells,
).rolls.join('\n');

void main() {
  test('the slot asked for is spent and kept with the spell', () {
    final done = cast('Spirit Guardians', 'I cast it with a 4th-level slot.');
    expect(left(done, 4), 0);
    expect(left(done, 3), 1);
    expect(done.characters['player']!.state.concentration!.level, 4);
    // Saved and read back, as a campaign does.
    final read = MechanicalState.validate(
      done.characters['player']!.state.json,
    );
    expect(read.concentration!.level, 4);
  });

  test('without asking, the lowest slot goes', () {
    final done = cast('Spirit Guardians', 'I call my guardians.');
    expect(left(done, 3), 0);
    expect(left(done, 4), 1);
  });

  test('a held spell strikes with the dice of its slot', () {
    int most(ConcentrationResult done) => [
      for (var turn = 0; turn < 300; turn++)
        int.parse(
          RegExp(r'(\d+) radiant damage')
              .firstMatch(struck(done, '$turn'))![1]!,
        ),
    ].reduce(math.max);
    // 3d8 can do no more than 24, and 4d8 can.
    expect(most(cast('Spirit Guardians', 'guardians')), lessThanOrEqualTo(24));
    expect(most(cast('Spirit Guardians', 'at level 4')), greaterThan(24));
  });

  test('a spell on a target takes the slot asked for too', () {
    final done = cast('Bless', 'I cast Bless at 3rd level.');
    expect(left(done, 3), 0);
    expect(left(done, 1), 1);
  });
}
