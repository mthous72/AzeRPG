// Fights the engine keeps (#1081): who joins with what numbers, what damage
// does, and when a fight is over.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const env = EngineEnv();
  final monsters = [
    for (final m
        in (jsonDecode(File('assets/srd/monsters.json').readAsStringSync())
                as Map<String, dynamic>)['monsters']
            as List)
      SrdMonster.fromJson(m as Map<String, dynamic>),
  ];
  SrdMonster listed(String name) => monsters.firstWhere((m) => m.name == name);

  Turn turn(List<Map<String, dynamic>> updates, {String type = 'fight'}) =>
      Turn.validate({
        'campaign_id': 'c',
        'player_input': 'x',
        'narration': 'y',
        'proposed_updates': [
          for (final payload in updates)
            {
              'type':
                  payload.containsKey('amount') ||
                      payload.containsKey('condition') ||
                      payload.containsKey('item')
                  ? 'mechanical_change'
                  : type,
              'payload': payload,
              'reason': 'r',
              'source': 'model',
            },
        ],
      }, env);

  Map<String, dynamic> saved(Map<String, dynamic> payload) => {
    'outcomes': [
      {'kind': fightOutcomeKind, 'payload': payload},
    ],
  };

  Fight wolves(int count) => fightAtStart(
    const [],
    Encounter(EncounterKind.creature, monster: listed('Wolf'), count: count),
    taken: const ['Ari'],
  )!;

  /// [fight] after the updates of one turn, as `save` works it out.
  FightAfter? play(
    Fight? fight,
    List<Map<String, dynamic>> updates, {
    double? danger,
  }) {
    final played = turn(updates);
    final started = startFights(
      played,
      fight,
      monsters: monsters,
      taken: const ['Ari'],
      level: 5,
    );
    final mechanics = applyMechanicalProposals(played, {
      MechanicalTarget.player: MechanicalCharacter(
        characterId: 'a',
        name: 'Ari',
        state: MechanicalState.validate(const {
          'hit_points_current': 10,
          'hit_points_maximum': 10,
        }, env),
      ),
      for (final foe in started.fight?.standing ?? const <Foe>[])
        foe.name: foe.character(env),
    });
    return fightAfter(
      played,
      started.fight,
      before: fight,
      mechanics: mechanics,
      danger: danger,
    );
  }

  Map<String, dynamic> hurt(String foe, int amount) => {
    'character': foe,
    'change': 'damage',
    'amount': amount,
  };

  test('every listed creature has usable numbers', () {
    for (final monster in monsters) {
      expect(monster.armorClass, inInclusiveRange(5, 25), reason: monster.name);
      expect(monster.hitPoints, greaterThan(0), reason: monster.name);
    }
    expect(listed('Wolf').attack, 'Bite +4, 1d6+2 piercing');
  });

  test('creatures the engine brings are named and numbered', () {
    expect(wolves(1).foes.single.name, 'Wolf');
    final pack = wolves(3);
    expect(pack.foes.map((foe) => foe.name), ['Wolf 1', 'Wolf 2', 'Wolf 3']);
    expect(pack.foes.first.armorClass, 12);
    expect(pack.foes.first.hitPoints, 11);
    // A character called Wolf keeps the name.
    final other = fightAtStart(
      const [],
      Encounter(EncounterKind.creature, monster: listed('Wolf')),
      taken: const ['wolf'],
    )!;
    expect(other.foes.single.name, 'Wolf 1');
    expect(fightAtStart(const [], null), isNull);
    expect(fightAtStart(const [], const Encounter(EncounterKind.foes)), isNull);
  });

  test('each foe has its own hit points, and dies at 0', () {
    final after = play(wolves(2), [hurt('Wolf 1', 4), hurt('Wolf 2', 30)])!;
    expect(after.fight.foes.map((foe) => foe.hitPoints), [7, 0]);
    expect(after.fight.foes.map((foe) => foe.status), [
      '7/11 hit points',
      'dead',
    ]);
    expect(after.ended, isNull);
    final next = savedFight([saved(after.payload)])!;
    expect(next.standing.single.name, 'Wolf 1');
    // Without its number: the first one still up.
    final last = play(next, [hurt('wolf', 7)])!;
    expect(last.ended, FightEnd.won);
    expect(last.summaries, ['The fight is over.']);
    expect(savedFight([saved(last.payload)]), isNull);
  });

  test('a foe is no character: no items, and no character changes with it', () {
    final result = applyMechanicalProposals(
      turn([
        hurt('Wolf', 20),
        {'character': 'Wolf', 'change': 'item_gained', 'item': 'Rope'},
      ]),
      {'Wolf': wolves(1).foes.single.character(env)},
      npcsDie: true,
    );
    final wolf = result.characters['Wolf']!.state;
    expect(isDead(wolf), isTrue);
    expect(wolf.deathSaveFailures, isNull);
    expect(wolf.conditions, isNot(contains(unconsciousCondition)));
    expect(result.outcomes.single.summary, 'Wolf takes 20 damage and dies.');
    expect(
      result.rejected.single.problem,
      'a creature keeps no items or resources',
    );
  });

  test('the story starts a fight, with the numbers of a listed creature', () {
    Foe only(Map<String, dynamic> foe) => play(null, [
      {
        'change': 'started',
        'foes': [foe],
      },
    ])!.fight.foes.first;
    expect(only({'name': 'Drow scout', 'like': 'Scout'}).like, 'Scout');
    expect(only({'name': 'scarred boar'}).like, 'Boar');
    expect(only({'name': 'Goblin'}).like, 'Goblin Warrior');
    final unknown = only({'name': 'Hollow one', 'count': 2});
    expect((unknown.name, unknown.like), ('Hollow one 1', null));
    expect(unknown.armorClass, inInclusiveRange(10, 16));
    expect(unknown.maximum, inInclusiveRange(8, 60));
  });

  test('a fight can be started and struck in the same turn', () {
    final after = play(null, [
      {
        'change': 'started',
        'foes': [
          {'name': 'Bandit', 'count': 2},
        ],
      },
      hurt('Bandit 1', 5),
    ])!;
    expect(after.fight.foes.map((foe) => foe.hitPoints), [6, 11]);
    expect(after.summaries, ['A fight begins: Bandit 1, Bandit 2.']);
  });

  test('a trap is no foe, and a saved one is dropped (#1237)', () {
    Fight? joined(String name) => joinFight(
      null,
      [(name: name, like: null, count: 1)],
      monsters: monsters,
      taken: const [],
      level: 5,
    );
    for (final name in [
      'Dart Trap',
      'poison dart trap 2',
      'Trap (crypt wall)',
      'darts from the wall',
      'Pressure plates',
      'trap of the old king',
    ]) {
      expect(joined(name), isNull, reason: name);
    }
    for (final name in [
      'Trapper',
      'Trap Master',
      'Goblin in the trap',
      'Wolf',
    ]) {
      expect(joined(name)?.foes, hasLength(1), reason: name);
    }

    // A campaign that already fights one is rid of it.
    const trap = Foe(
      name: 'Dart Trap',
      armorClass: 12,
      hitPoints: 18,
      maximum: 18,
    );
    final wolf = wolves(1).foes.single;
    Fight? read(List<Foe> foes) =>
        savedFight([saved(FightAfter(fight: Fight(foes)).payload)]);
    expect(read([trap]), isNull);
    expect(read([trap, wolf])!.foes.single.name, 'Wolf');
  });

  test('those already there, and characters, do not join', () {
    final after = play(wolves(2), [
      {
        'change': 'started',
        'foes': [
          {'name': 'Wolf', 'count': 2},
          {'name': 'Ari'},
        ],
      },
    ])!;
    expect(after.fight.foes, hasLength(2));
    final many = fightAtStart([
      saved(play(wolves(6), const [])!.payload),
    ], Encounter(EncounterKind.creature, monster: listed('Boar'), count: 6))!;
    expect(many.standing, hasLength(maxFoes));
  });

  test('bad proposals are refused and change nothing', () {
    for (final bad in <Map<String, dynamic>>[
      {'change': 'left', 'foe': 'Bear'},
      {'change': 'left'},
      {'change': 'won'},
    ]) {
      final after = play(wolves(1), [bad])!;
      expect(after.rejected, hasLength(1), reason: '$bad');
      expect(after.fight.standing, hasLength(1));
    }
    for (final foes in <Object?>[
      null,
      const [],
      [
        {'name': ''},
      ],
      [
        {'name': 'x' * 61},
      ],
      [
        {'name': 'Wolf', 'count': 7},
      ],
      ['Wolf'],
    ]) {
      final started = startFights(
        turn([
          {'change': 'started', 'foes': foes},
        ]),
        null,
        monsters: monsters,
        taken: const [],
      );
      expect(started.fight, isNull, reason: '$foes');
      expect(started.rejected, hasLength(1), reason: '$foes');
    }
  });

  test('a fight ends when all are gone, when told, or when safe', () {
    final left = play(wolves(2), [
      {'change': 'left', 'foe': 'Wolf 2'},
    ])!;
    expect(left.ended, isNull);
    expect(left.summaries, contains('Wolf 2 leaves the fight.'));
    expect(left.fight.foes.last.status, 'gone');
    expect(
      play(wolves(1), [
        {'change': 'left', 'foe': 'Wolf'},
      ])!.ended,
      FightEnd.won,
    );
    expect(
      play(wolves(1), [
        {'change': 'ended'},
      ])!.ended,
      FightEnd.story,
    );
    expect(play(wolves(1), const [], danger: -0.9)!.ended, FightEnd.safe);
    expect(play(wolves(1), const [], danger: -0.5)!.ended, isNull);
    // With no fight there is nothing to end.
    expect(
      play(null, [
        {'change': 'ended'},
      ])!.rejected,
      ['there is no fight'],
    );
    expect(play(null, const []), isNull);
  });

  test('a forgotten fight ends after quiet turns, and damage resets them', () {
    var fight = savedFight([
      saved(
        play(null, [
          {
            'change': 'started',
            'foes': [
              {'name': 'Wolf'},
            ],
          },
        ])!.payload,
      ),
    ])!;
    for (var quiet = 1; quiet < quietTurnsToEnd; quiet++) {
      final after = play(fight, const [])!;
      expect((after.ended, after.fight.quietTurns), (null, quiet));
      fight = savedFight([saved(after.payload)])!;
    }
    expect(play(fight, [hurt('player', 2)])!.fight.quietTurns, 0);
    expect(play(fight, const [])!.ended, FightEnd.quiet);
  });

  test('a fight nobody attacks in is left behind, though the foes do', () {
    Fight start() => savedFight([
      saved(
        play(null, [
          {
            'change': 'started',
            'foes': [
              {'name': 'Wolf'},
            ],
          },
        ])!.payload,
      ),
    ])!;
    const bite = ['The wolf attacks: a miss.'];
    FightAfter turn(
      Fight fight, {
      bool attacked = false,
      bool moved = false,
      bool helpless = false,
    }) => fightAfter(
      Turn.validate({
        'campaign_id': 'c1',
        'player_input': 'I walk on.',
        'narration': 'The road goes on.',
      }),
      fight,
      before: fight,
      rolls: bite,
      attacked: attacked,
      moved: moved,
      helpless: helpless,
    )!;

    var fight = start();
    for (var held = 1; held < turnsWithoutAnAttack; held++) {
      final after = turn(fight);
      expect((after.ended, after.fight.heldBack), (null, held));
      fight = savedFight([saved(after.payload)])!;
    }
    expect(turn(fight).ended, FightEnd.leftBehind);
    // An attack starts the count again, and a character who is down is not
    // holding back.
    expect(turn(fight, attacked: true).fight.heldBack, 0);
    expect(turn(fight, helpless: true).ended, isNull);
    expect(turn(start(), moved: true).ended, FightEnd.leftBehind);
    expect(turn(start(), moved: true, attacked: true).ended, isNull);
    expect(turn(start(), moved: true, helpless: true).ended, isNull);
  });

  test('an unreadable saved fight is passed over', () {
    for (final bad in <Map<String, dynamic>>[
      {},
      {'foes': 'x'},
      {
        'foes': [
          {
            'name': 'Wolf',
            'armor_class': 12,
            'hit_points': 20,
            'hit_points_maximum': 11,
          },
        ],
      },
    ]) {
      expect(savedFight([saved(bad)]), isNull);
    }
    expect(savedFight(const []), isNull);
  });

  test('the director is told when a foe\'s numbers are a guess', () {
    String line(Map<String, dynamic> foe) {
      final fought = play(null, [
        {
          'change': 'started',
          'foes': [foe],
        },
      ])!;
      return savedFightLine([
        {'kind': fightOutcomeKind, 'payload': fought.payload},
      ])!;
    }

    expect(
      line({'name': 'Ash wight', 'like': 'Wolf'}),
      isNot(contains('guessed')),
    );
    expect(line({'name': 'Hollow one'}), contains('numbers guessed'));
  });
}
