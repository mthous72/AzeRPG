// Rage, Action Surge and Divine Smite (#1132), from the SRD 5.2.1 class
// tables and the spell of that name.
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
  int hitPoints = 40,
  Map<String, int> resources = const {},
  List<String> conditions = const [],
}) => MechanicalCharacter(
  characterId: 'id-$name',
  name: name,
  state: MechanicalState.validate({
    'level': 5,
    'proficiency_bonus': 3,
    'armor_class': 14,
    'hit_points_current': hitPoints,
    'hit_points_maximum': 40,
    'inventory': ['Greataxe'],
    'conditions': conditions,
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

Foe ogre({
  bool unholy = false,
  String attack = 'Club +19, 2d8+4 bludgeoning',
}) => Foe(
  name: 'Ogre',
  armorClass: 1,
  hitPoints: 500,
  maximum: 500,
  attack: attack,
  saves: const [2, 2, 1, -4, 1, -2],
  unholy: unholy,
);

CharacterSheet of(String cls, {int level = 5}) => srd.sheet(
  cls: cls,
  level: level,
  subclass: level < 3 ? null : srd.loadSrdRules().classNamed(cls)!.subclass.key,
);

FightRound round(
  String cls,
  MechanicalCharacter who, {
  List<String> powers = const [],
  bool attacks = true,
  Foe? foe,
  bool fighting = true,
  String turnId = 't',
}) {
  final sheet = of(cls);
  final against = foe ?? ogre();
  return rollRound(
    FightPlan(
      attacks: [
        if (attacks) (attacker: who.name, target: against.name, using: null),
      ],
      powers: [for (final power in powers) (name: who.name, power: power)],
    ),
    fight: fighting ? Fight([against]) : null,
    ready: {against.name},
    characters: {
      'player': who,
      if (fighting) against.name: against.character(env),
    },
    sheets: {
      'player': FighterSheet(
        sheet: sheet,
        stats: CheckStats.of(who.state, sheet: sheet),
      ),
    },
    turnId: turnId,
    rules: rules,
    spells: const [],
  );
}

String lines(FightRound round) => round.rolls.join('\n');

/// The first turn id whose round matches: the dice come from it.
FightRound find(
  FightRound Function(String) make,
  bool Function(String) wanted,
) {
  for (var at = 0; at < 200; at++) {
    final rolled = make('t$at');
    if (wanted(lines(rolled))) return rolled;
  }
  throw StateError('no such round');
}

int left(FightRound round, String resource) =>
    round.characters['player']!.state.remainingResources[resource]!;

void main() {
  group('Rage', () {
    test('is spent, adds damage and halves what the club does', () {
      final rolled = find(
        (id) => round(
          'barbarian',
          hero('Ari', resources: {'rage': 3}),
          powers: [ragePower],
          turnId: id,
        ),
        (text) => text.contains('Rage +2') && text.contains('raging:'),
      );
      final ari = rolled.characters['player']!;
      expect(lines(rolled), contains('Ari flies into a Rage.'));
      expect(left(rolled, 'rage'), 2);
      expect(ari.state.conditions, contains(ragingCondition));
      expect(rolled.powersSpent['player'], {'rage'});
    });

    test('holds in later rounds without being spent again', () {
      final rolled = find(
        (id) => round(
          'barbarian',
          hero('Ari', resources: {'rage': 3}, conditions: ['raging']),
          powers: [ragePower],
          turnId: id,
        ),
        (text) => text.contains('Rage +2'),
      );
      expect(left(rolled, 'rage'), 3);
    });

    test('ends with the one who goes down', () {
      final rolled = find(
        (id) => round(
          'barbarian',
          hero('Ari', hitPoints: 1, conditions: ['raging']),
          attacks: false,
          turnId: id,
        ),
        (text) => text.contains('Rage ends'),
      );
      expect(
        rolled.characters['player']!.state.conditions,
        isNot(contains(ragingCondition)),
      );
    });

    test('is not used with no fight, or with none left', () {
      final quiet = round(
        'barbarian',
        hero('Ari', resources: {'rage': 3}),
        powers: [ragePower],
        attacks: false,
        fighting: false,
      );
      expect(lines(quiet), contains('no fight, so Rage is not used'));
      expect(left(quiet, 'rage'), 3);
      final spent = round(
        'barbarian',
        hero('Ari', resources: {'rage': 0}),
        powers: [ragePower],
      );
      expect(lines(spent), isNot(contains('flies into a Rage')));
    });

    test('gives advantage on Strength checks, and ends with the fight', () {
      final ari = hero('Ari', conditions: ['raging']);
      expect(
        checkAdvantage(
          kind: CheckKind.savingThrow,
          ability: 'strength',
          stats: CheckStats.of(ari.state),
        ).state,
        AdvantageState.advantage,
      );
      final ended = endFightConditions(ari.state, name: 'Ari', env: env);
      expect(ended!.state.conditions, isEmpty);
    });
  });

  test('a Rage ends concentration and allows no such spell (#1134)', () {
    final held = hero('Ari', conditions: ['raging']);
    final keeping = held.withState(
      held.state.copyWith({
        'concentration': Concentration.raw({
          'spell': 'Bless',
          'since': 'before',
          'turns': 5,
        }).json,
      }),
    );
    final ended = holdSpells(
      {'player': keeping},
      {'player': keeping},
      bonus: (_) => 0,
      turnId: 't',
      phase: 'p',
    );
    expect(ended.characters['player']!.state.concentration, isNull);
    final refused = castSpells(
      [(by: 'Ari', spell: 'Bless', on: const [])],
      {'player': held},
      known: {
        'player': ['Bless'],
      },
      turnId: 't',
      clock: 0,
    );
    expect(refused.characters['player']!.state.concentration, isNull);
  });

  test('Action Surge doubles the attacks, once', () {
    int hits(FightRound rolled) =>
        RegExp('Ari[^\n]*Ogre[^\n]*Greataxe|Ari[^\n]*Greataxe[^\n]*Ogre')
            .allMatches(lines(rolled))
            .length;
    final plain = round('fighter', hero('Ari', resources: {'action_surge': 1}));
    final surged = round(
      'fighter',
      hero('Ari', resources: {'action_surge': 1}),
      powers: [actionSurgePower],
    );
    expect(lines(surged), contains('Ari surges into a second action.'));
    expect(hits(surged), hits(plain) * 2);
    expect(left(surged, 'action_surge'), 0);
  });

  group('Divine Smite', () {
    test('spends the free use first, on a hit', () {
      final rolled = find(
        (id) => round(
          'paladin',
          hero('Ari', resources: {'divine_smite': 1, 'spell_slots_1': 4}),
          powers: [divineSmitePower],
          turnId: id,
        ),
        (text) => text.contains('Divine Smite'),
      );
      expect(lines(rolled), contains('radiant'));
      expect(left(rolled, 'divine_smite'), 0);
      expect(left(rolled, 'spell_slots_1'), 4);
      expect(rolled.casters, {'player'});
    });

    test('then the lowest slot, and nothing when nothing is hit', () {
      final rolled = find(
        (id) => round(
          'paladin',
          hero('Ari', resources: {'divine_smite': 0, 'spell_slots_2': 2}),
          powers: [divineSmitePower],
          turnId: id,
        ),
        (text) => text.contains('Divine Smite'),
      );
      expect(left(rolled, 'spell_slots_2'), 1);
      final none = round(
        'paladin',
        hero('Ari', resources: {'divine_smite': 1}),
        powers: [divineSmitePower],
        attacks: false,
      );
      expect(left(none, 'divine_smite'), 1);
    });
  });

  test('the powers each class can use, and what is asked', () {
    expect(powersOf(hero('A'), of('barbarian'), rules), [ragePower]);
    expect(powersOf(hero('A'), of('fighter', level: 1), rules), isEmpty);
    expect(
      powersOf(hero('A', resources: {'action_surge': 0}), of('fighter'), rules),
      isEmpty,
    );
    expect(powersOf(hero('A'), of('paladin'), rules), isEmpty);
    expect(
      powersOf(hero('A', resources: {'divine_smite': 1}), of('paladin'), rules),
      [divineSmitePower],
    );
    expect(
      powerRequest({
        'Ari': ['rage'],
      }),
      contains('Ari can use: rage.'),
    );
    expect(
      FightPlan.read(
        '{"powers": [{"who": "Ari", "power": "Rage"}, {"who": "Ari", "power": "fly"}]}',
      )!.powers,
      [(name: 'Ari', power: 'rage')],
    );
  });
}
