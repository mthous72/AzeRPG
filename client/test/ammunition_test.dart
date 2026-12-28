// Ammunition counted by the engine, and +1 to +3 armor and shields (#1135),
// from the SRD 5.2.1 (`equipment.md`, Ammunition; `magic-items.md`).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

const env = EngineEnv();

final rules = SrdRules.fromJson(
  jsonDecode(File('assets/srd/srd-5.2.1.json').readAsStringSync())
      as Map<String, dynamic>,
);

MechanicalState state(List<String> items) => MechanicalState.validate({
  'level': 5,
  'proficiency_bonus': 3,
  'armor_class': 14,
  'hit_points_current': 40,
  'hit_points_maximum': 40,
  'inventory': items,
  'ability_scores': {
    'strength': 10,
    'dexterity': 16,
    'constitution': 10,
    'intelligence': 10,
    'wisdom': 10,
    'charisma': 10,
  },
}, env);

FightRound shoot(List<String> items, {String? using = 'Longbow'}) {
  final sheet = srd.sheet(level: 5, subclass: 'champion');
  final foe = Foe(
    name: 'Ogre',
    armorClass: 1,
    hitPoints: 500,
    maximum: 500,
    saves: const [2, 2, 1, -4, 1, -2],
  );
  final who = MechanicalCharacter(
    characterId: 'ari',
    name: 'Ari',
    state: state(items),
  );
  return rollRound(
    FightPlan(
      attacks: [(attacker: 'Ari', target: 'Ogre', using: using)],
      holding: const {'Ogre'},
    ),
    fight: Fight([foe]),
    ready: {'Ogre'},
    characters: {'player': who, 'Ogre': foe.character(env)},
    sheets: {
      'player': FighterSheet(
        sheet: sheet,
        stats: CheckStats.of(who.state, sheet: sheet),
      ),
    },
    turnId: 't',
    rules: rules,
    spells: const [],
  );
}

List<String> left(FightRound round) =>
    round.characters['player']!.state.inventory;

void main() {
  test('what counts as ammunition, and how many', () {
    expect(ammunitionOf('Arrows (20)'), (kind: 'arrow', each: 20));
    expect(ammunitionOf('Bullets, Sling (20)'), (kind: 'bullet', each: 20));
    expect(ammunitionOf('Crossbow Bolt'), (kind: 'bolt', each: 1));
    expect(ammunitionOf('+1 Arrows'), (kind: 'arrow', each: 1));
    expect(ammunitionOf('Quiver of Arrows'), (kind: 'arrow', each: 20));
    expect(ammunitionOf('Case, Crossbow Bolt'), isNull);
    expect(ammunitionOf('Scroll of Fire Bolt'), isNull);
    expect(ammunitionOf('Arrow-Catching Shield'), isNull);
  });

  test('a bundle is opened, and magic pieces are fired last', () {
    final first = fireAmmunition(
      state(['+1 Arrows', 'Arrows (20) (x2)']),
      'arrow',
    )!;
    expect(first.name, 'Arrows');
    expect(first.state.inventory, ['+1 Arrows', 'Arrows (x39)']);
    final last = fireAmmunition(state(['+1 Arrows']), 'arrow')!;
    expect(last.name, '+1 Arrows');
    expect(last.state.inventory, isEmpty);
    expect(fireAmmunition(state(['Rope']), 'arrow'), isNull);
  });

  test('each shot takes an arrow, and the fight keeps count', () {
    final round = shoot(['Longbow', 'Arrows (20)']);
    expect(left(round), ['Longbow', 'Arrows (x18)']);
    expect(round.fired, {
      'Ari': {'Arrows': 2},
    });
    expect(round.shooters, {'player'});
  });

  test('with one arrow there is one shot', () {
    final round = shoot(['Longbow', 'Arrows']);
    expect(left(round), ['Longbow']);
    expect(round.rolls.join('\n'), contains('Ari has no arrows left.'));
    expect(
      RegExp('attacks Ogre with').allMatches(round.rolls.join('\n')),
      hasLength(1),
    );
  });

  test('with none, another weapon is used and the line says why', () {
    final round = shoot(['Longbow', 'Longsword']);
    expect(
      round.rolls.join('\n'),
      allOf(
        contains('Ari has no arrows for the Longbow, and uses the Longsword.'),
        contains('attacks Ogre with Longsword'),
      ),
    );
    expect(round.fired, isEmpty);
  });

  test('magic armor and shields add their bonus', () {
    int armorClass(List<String> names) => deriveSheet(
      srd.sheet(
        equipment: [
          for (final name in names)
            {'item': null, 'name': name, 'quantity': 1, 'equipped': true},
        ],
      ),
      rules,
    ).armorClass;
    final bare = armorClass(const []);
    expect(armorClass(['+1 Chain Mail']), 17);
    expect(armorClass(['Chain Mail +2', 'Shield +1']), 18 + 3);
    expect(armorClass(['+1 Shield']), bare + 3);
  });

  test('a shield found in play raises armor class by 2', () {
    final sheet = srd.sheet();
    for (final (name, more) in [('Shield', 2), ('+1 Shield', 3)]) {
      final found = withGear(state([name]), name, worn: true);
      expect(
        armorClassChange(sheet, wornSheet(sheet, found, rules: rules), rules),
        more,
      );
    }
  });
}
