// Hex, Hunter's Mark and Shield (#1134), from the SRD 5.2.1 spells of those
// names.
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

MechanicalCharacter hero(
  String name, {
  Map<String, int> resources = const {},
  int armor = 14,
}) => MechanicalCharacter(
  characterId: 'id-$name',
  name: name,
  state: MechanicalState.validate({
    'level': 5,
    'proficiency_bonus': 3,
    'armor_class': armor,
    'hit_points_current': 200,
    'hit_points_maximum': 200,
    'inventory': ['Longsword'],
    'resources': resources,
    'ability_scores': {
      'strength': 16,
      'dexterity': 10,
      'constitution': 10,
      'intelligence': 10,
      'wisdom': 10,
      'charisma': 10,
    },
  }, env),
);

Foe ogre(String name, {int attack = 4, int hitPoints = 500}) => Foe(
  name: name,
  armorClass: 1,
  hitPoints: hitPoints,
  maximum: hitPoints,
  attack: 'Club +$attack, 2d8+4 bludgeoning',
  saves: const [2, 2, 1, -4, 1, -2],
);

CharacterSheet sheetOf(String cls, List<String> spells) => CharacterSheet.raw({
  ...srd
      .sheet(
        cls: cls,
        level: 5,
        subclass: srd.loadSrdRules().classNamed(cls)!.subclass.key,
      )
      .json,
  'spells': [
    for (final spell in spells) {'spell': spell, 'prepared': true},
  ],
});

ConcentrationResult cast(
  String spell,
  Map<String, MechanicalCharacter> people, {
  List<String> on = const [],
  String turnId = 'c',
  String action = '',
}) => castSpells(
  [(by: 'Ari', spell: spell, on: on)],
  people,
  known: {
    'player': [spell],
  },
  turnId: turnId,
  clock: 100,
  action: action,
);

FightRound round(
  Map<String, MechanicalCharacter> people,
  List<Foe> foes, {
  String? target,
  CharacterSheet? sheet,
  String turnId = 't',
  Set<String> holding = const {},
}) => rollRound(
  FightPlan(
    attacks: [
      if (target != null) (attacker: 'Ari', target: target, using: null),
    ],
    holding: holding,
  ),
  fight: Fight(foes),
  ready: {for (final foe in foes) foe.name},
  characters: {
    for (final MapEntry(:key, :value) in people.entries)
      if (!value.creature) key: value,
    for (final foe in foes) foe.name: people[foe.name] ?? foe.character(env),
  },
  sheets: {
    'player': FighterSheet(
      sheet: sheet,
      stats: CheckStats.of(people['player']!.state, sheet: sheet),
    ),
  },
  turnId: turnId,
  rules: rules,
  spells: const [],
);

void main() {
  for (final (spell, type, condition) in [
    ('Hex', 'necrotic', hexedCondition),
    ("Hunter's Mark", 'force', quarryCondition),
  ]) {
    group(spell, () {
      Map<String, MechanicalCharacter> start(List<String> on) => cast(spell, {
        'player': hero('Ari', resources: {'spell_slots_1': 2}),
        'Ogre 1': ogre('Ogre 1').character(env),
        'Ogre 2': ogre('Ogre 2').character(env),
      }, on: on).characters;

      test('adds its die to each hit on the one it is on', () {
        final people = start(['Ogre 1']);
        expect(people['Ogre 1']!.state.conditions, contains(condition));
        expect(people['player']!.state.remainingResources['spell_slots_1'], 1);
        final foes = [ogre('Ogre 1'), ogre('Ogre 2')];
        final on = round(people, foes, target: 'Ogre 1').rolls.join('\n');
        expect(on, contains(' $type damage'));
        // Another target gets none while the first is still up.
        final other = round(people, foes, target: 'Ogre 2').rolls.join('\n');
        expect(other, isNot(contains(type)));
      });

      test('cast on nobody, goes on whom the caster attacks', () {
        final people = start(const []);
        expect(people['player']!.state.concentration!.spell, spell);
        final rolled = round(people, [ogre('Ogre 1')], target: 'Ogre 1');
        expect(rolled.characters['player'], isNotNull);
        expect(rolled.rolls.join('\n'), contains(' $type damage'));
      });

      test('moves on when its target is down, with no new slot', () {
        final people = start(['Ogre 1']);
        people['Ogre 1'] = people['Ogre 1']!.withState(
          people['Ogre 1']!.state.copyWith({'hit_points_current': 0}),
        );
        final rolled = round(people, [
          ogre('Ogre 1'),
          ogre('Ogre 2'),
        ], target: 'Ogre 2');
        expect(rolled.rolls.join('\n'), contains(' $type damage'));
        expect(
          rolled.characters['player']!.state.remainingResources,
          people['player']!.state.remainingResources,
        );
        // Cast again while held costs nothing either.
        final again = cast(spell, people, on: ['Ogre 2'], turnId: 'd');
        expect(again.casters, isEmpty);
      });
    });
  }

  test('a shot given as made with the mark is still made', () {
    final reply = jsonEncode({
      'check': null,
      'attacks': [
        {'attacker': 'Ari', 'target': 'Ogre', 'with': "Hunter's Mark"},
      ],
    });
    final shot = FightPlan.read(reply)!.heard('I mark it and shoot.');
    expect(shot.attacks.single.using, isNull);
    expect(shot.casts.single.on, ['Ogre']);
    final quiet = FightPlan.read(reply)!.heard('I mark the ogre.');
    expect(quiet.attacks, isEmpty);
    expect(quiet.casts.single.spell, "Hunter's Mark");
  });

  test('a higher slot holds the two of them longer', () {
    int? until(String spell, int slot) =>
        cast(spell, {
              'player': hero('Ari', resources: {'spell_slots_$slot': 1}),
            }).characters['player']!.state.concentration!.json['until']
            as int?;

    expect(until('Hex', 1), 160);
    expect(until('Hex', 2), 340);
    expect(until('Hex', 3), 580);
    expect(until("Hunter's Mark", 2), 160);
    expect(until("Hunter's Mark", 3), 580);
    expect(until("Hunter's Mark", 5), 1540);
  });

  test('a ranger casts the mark free before spending a slot', () {
    expect(
      classResourcesOf(sheetOf('ranger', const []))[favoredEnemyResource],
      3,
    );
    final result = cast("Hunter's Mark", {
      'player': hero(
        'Ari',
        resources: {favoredEnemyResource: 2, 'spell_slots_1': 2},
      ),
    });
    final left = result.characters['player']!.state.remainingResources;
    expect(left[favoredEnemyResource], 1);
    expect(left['spell_slots_1'], 2);
    expect(result.lines.single.text, contains('Favored Enemy'));
  });

  group('Shield', () {
    final wizard = sheetOf('wizard', ['shield']);
    FightRound struck(
      String id, {
      CharacterSheet? sheet,
      Map<String, int> resources = const {'spell_slots_1': 2},
    }) => round(
      {'player': hero('Ari', resources: resources)},
      [ogre('Ogre')],
      sheet: sheet,
      turnId: id,
    );

    test('is cast only when 5 more armor class stops the hit', () {
      final seen = <String>{};
      for (var at = 0; at < 300; at++) {
        final bare = struck('t$at').rolls.join('\n');
        final guarded = struck('t$at', sheet: wizard);
        final text = guarded.rolls.join('\n');
        final ari = guarded.characters['player']!;
        final found = RegExp(r': (\d+) \+ ?4 = (\d+) against')
            .firstMatch(bare)!;
        final die = int.parse(found[1]!);
        final total = int.parse(found[2]!);
        final stops = die != 20 && die != 1 && total >= 14 && total < 19;
        expect(text.contains('casts Shield'), stops, reason: bare);
        expect(ari.state.remainingResources['spell_slots_1'], stops ? 1 : 2);
        if (stops) {
          expect(text, contains('against armor class 19'));
          expect(text, contains('a miss'));
          expect(ari.state.conditions, contains(shieldRaisedCondition));
          expect(guarded.casters, contains('player'));
          seen.add('cast');
        } else {
          seen.add('not');
        }
      }
      expect(seen, {'cast', 'not'});
    });

    test('is not cast with no slot, and ends at its caster\'s turn', () {
      var at = 0;
      FightRound cast_;
      do {
        cast_ = struck('t${at++}', sheet: wizard);
      } while (!cast_.rolls.join().contains('casts Shield'));
      expect(
        struck(
          't${at - 1}',
          sheet: wizard,
          resources: const {'spell_slots_1': 0},
        ).rolls.join(),
        isNot(contains('Shield')),
      );
      final next = round(
        {'player': cast_.characters['player']!},
        [ogre('Ogre')],
        sheet: wizard,
        turnId: 'next',
        holding: {'ogre'},
      );
      expect(
        next.characters['player']!.state.conditions,
        isNot(contains(shieldRaisedCondition)),
      );
    });
  });
}
