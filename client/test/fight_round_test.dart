// The attacks the engine rolls in a fight (#1081): to hit, damage, saves,
// spells and what each needs, from numbers and dice alone.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show item, sheetJson;

const env = EngineEnv();

Map<String, dynamic> asset(String name) =>
    jsonDecode(File('assets/srd/$name').readAsStringSync())
        as Map<String, dynamic>;

final rules = SrdRules.fromJson(asset('srd-5.2.1.json'));
final spells = [
  for (final spell in asset('spell_damage.json')['spells'] as List)
    SpellDamage.fromJson(spell as Map<String, dynamic>),
];

MechanicalCharacter hero(
  String name, {
  int hitPoints = 40,
  int armorClass = 14,
  int strength = 10,
  int dexterity = 16,
  int wisdom = 10,
  List<String> items = const ['Shortsword', 'Shortbow', 'Arrows (x20)', '7 GP'],
  List<String> conditions = const [],
  Map<String, int> resources = const {},
}) => MechanicalCharacter(
  characterId: 'id-$name',
  name: name,
  state: MechanicalState.validate({
    'level': 5,
    'proficiency_bonus': 3,
    'armor_class': armorClass,
    'hit_points_current': hitPoints,
    'hit_points_maximum': 40,
    'inventory': items,
    'conditions': conditions,
    'resources': resources,
    'ability_scores': {
      'strength': strength,
      'dexterity': dexterity,
      'constitution': 10,
      'intelligence': 10,
      'wisdom': wisdom,
      'charisma': 10,
    },
  }, env),
);

Foe wolf(
  String name, {
  int hitPoints = 200,
  int armorClass = 12,
  String? attack = 'Bite +4, 1d6+2 piercing',
  DamageDefenses defenses = DamageDefenses.none,
  SaveAttack? special,
  bool spent = false,
}) => Foe(
  name: name,
  armorClass: armorClass,
  hitPoints: hitPoints,
  maximum: 200,
  attack: attack,
  saves: const [2, 2, 1, -4, 1, -2],
  defenses: defenses,
  special: special,
  spent: spent,
);

FightRound roll(
  List<PlannedAttack> attacks, {
  required List<Foe> foes,
  Map<String, MechanicalCharacter>? heroes,
  Map<String, CharacterSheet> sheets = const {},
  Set<String> holding = const {},
  bool ready = true,
  String turnId = 't',
  Set<String> allies = const {},
}) {
  final characters = heroes ?? {'player': hero('Ari')};
  return rollRound(
    FightPlan(attacks: attacks, holding: holding),
    fight: Fight(foes, allies: allies),
    ready: {
      if (ready)
        for (final foe in foes) foe.name,
    },
    characters: {
      ...characters,
      for (final foe in foes) foe.name: foe.character(env),
    },
    sheets: {
      for (final MapEntry(:key, :value) in characters.entries)
        key: FighterSheet(
          sheet: sheets[key],
          stats: CheckStats.of(value.state, sheet: sheets[key]),
        ),
    },
    turnId: turnId,
    rules: rules,
    spells: spells,
  );
}

PlannedAttack on(String attacker, String target, [String? using]) =>
    (attacker: attacker, target: target, using: using);

CharacterSheet sheet(
  List<(String, int)> classes, [
  List<String> known = const [],
]) => CharacterSheet.validate({
  for (final MapEntry(:key, :value) in sheetJson().entries)
    if (!const {'class', 'level', 'subclass'}.contains(key)) key: value,
  'classes': [
    for (final (key, level) in classes)
      {'class': key, 'level': level, 'subclass': level >= 3 ? 'any' : null},
  ],
  'last_levelled_class': classes.last.$1,
  'spells': [
    for (final spell in known) {'spell': skillKey(spell)},
  ],
});

int hp(FightRound round, String key) =>
    round.characters[key]!.state.hitPointsCurrent!;

void main() {
  group('feats (#1136)', () {
    CharacterSheet built(String background) => CharacterSheet.validate(
      sheetJson(level: 5, subclass: 'champion', background: background),
    );
    List<String> swing(String background) => roll(
      const [(attacker: 'Ari', target: 'Wolf', using: 'Shortsword')],
      foes: [wolf('Wolf', armorClass: 1)],
      sheets: {'player': built(background)},
    ).rolls;

    test('a soldier rolls a weapon\'s damage twice, once a turn', () {
      final lines = swing('soldier').where((l) => l.contains('a hit'));
      expect(lines.where((l) => l.contains('Savage Attacker')), hasLength(1));
      expect(swing('criminal').join(), isNot(contains('Savage Attacker')));
    });

    test('Grappler has advantage on the one they hold', () {
      final grappler = CharacterSheet.validate({
        ...built('criminal').json,
        'feats': [
          {'feat': 'grappler', 'ability': 'strength'},
        ],
      });
      List<String> at(String holder) => roll(
        const [(attacker: 'Ari', target: 'Wolf', using: 'Shortsword')],
        foes: [
          wolf('Wolf').copyWith(
            conditions: const ['grappled'],
            timers: [
              ConditionTimer.raw({'condition': 'grappled', 'from': holder}),
            ],
          ),
        ],
        sheets: {'player': grappler},
      ).rolls;
      expect(at('Ari').join(), contains('with advantage'));
      expect(at('Bo').join(), isNot(contains('with advantage')));
    });

    test('Grappler punches and grabs, once a turn', () {
      List<String> punch(List<Map<String, dynamic>> feats) => roll(
        const [(attacker: 'Ari', target: 'Wolf', using: 'punch')],
        foes: [wolf('Wolf', armorClass: 1)],
        sheets: {
          'player': CharacterSheet.validate({
            ...built('criminal').json,
            'feats': feats,
          }),
        },
      ).rolls;
      final grabs = punch([
        {'feat': 'grappler', 'ability': 'strength'},
      ]).where((line) => line.contains('tries to grapple'));
      expect(grabs, hasLength(1));
      expect(punch(const []).join(), isNot(contains('tries to grapple')));
    });
  });

  test('every listed attack and spell can be rolled', () {
    for (final monster in asset('monsters.json')['monsters'] as List) {
      final json = monster as Map<String, dynamic>;
      expect(json['saves'], hasLength(6), reason: json['name'] as String);
      final attack = json['attack'] as String?;
      expect(attack, isNotNull, reason: json['name'] as String);
      for (final one in attack!.split('; ')) {
        final found = RegExp(
          r'^(?:\dx )?.+? [+-]\d+, (\S+) \w+(?: plus (\S+) \w+)?$',
        ).firstMatch(one);
        expect(found, isNotNull, reason: attack);
        for (final dice in [found![1], ?found[2]]) {
          expect(Dice.parse(dice!), isNotNull, reason: attack);
        }
      }
    }
    expect(spells, hasLength(50));
    final listed = {for (final spell in rules.spells) spell.name: spell.level};
    for (final spell in spells) {
      expect(listed[spell.name], spell.level, reason: spell.name);
      expect(spell.save == null || checkAbilities.contains(spell.save), isTrue);
    }
  });

  test('to hit and damage follow the dice, over many turns', () {
    var hits = 0, crits = 0;
    for (var i = 0; i < 1000; i++) {
      final round = roll(
        [on('Ari', 'Wolf', 'Shortsword')],
        foes: [wolf('Wolf')],
        holding: {'wolf'},
        turnId: 't$i',
      );
      final line = round.rolls.single;
      final found = RegExp(
        r'with Shortsword: (\d+) \+ 6 = (\d+) against armor class 12',
      ).firstMatch(line);
      expect(found, isNotNull, reason: line);
      final die = int.parse(found![1]!);
      final lost = 200 - hp(round, 'Wolf');
      if (die == 20) {
        crits++;
        expect(lost, inInclusiveRange(5, 15));
      } else if (die != 1 && die + 6 >= 12) {
        expect(lost, inInclusiveRange(4, 9));
        expect(line, contains('for $lost piercing damage'));
      } else {
        expect(lost, 0);
        expect(line, endsWith('a miss.'));
      }
      if (lost > 0) hits++;
    }
    // +6 against 12 hits on a 6 or more: three times in four.
    expect(hits, inInclusiveRange(690, 810));
    expect(crits, inInclusiveRange(25, 80));
  });

  group('Martial Arts (#1132)', () {
    // The damage of each hit over many turns, and one roll line.
    (Set<int>, String) strikes(
      int level,
      String using, {
      List<String> items = const [],
      List<Map<String, dynamic>> equipment = const [],
    }) {
      final monk = CharacterSheet.validate({
        ...sheet([('monk', level)]).json,
        'equipment': equipment,
      });
      final dealt = <int>{};
      var line = '';
      for (var i = 0; i < 600; i++) {
        final round = roll(
          [on('Ari', 'Wolf', using)],
          foes: [wolf('Wolf')],
          heroes: {'player': hero('Ari', items: items)},
          sheets: {'player': monk},
          holding: {'wolf'},
          turnId: 't$i',
        );
        line = round.rolls.first;
        // One attack's worth, without the critical hits.
        if (level < 5 && !line.contains('critical')) {
          dealt.add(200 - hp(round, 'Wolf'));
        }
      }
      return (dealt..remove(0), line);
    }

    test('an unarmed strike rolls the die with Dexterity', () {
      final (dealt, line) = strikes(1, 'kick');
      expect(line, contains('with an unarmed strike'));
      expect(line, contains('+ 6 ='));
      expect(dealt, {4, 5, 6, 7, 8, 9});
    });

    test('a monk picks it over carrying nothing better', () {
      final (dealt, line) = strikes(1, '', items: const ['Longsword']);
      expect(line, contains('with an unarmed strike'));
      expect(dealt, {4, 5, 6, 7, 8, 9});
    });

    test('armor or another weapon in hand takes it away', () {
      for (final worn in [
        item('leather-armor', 'Leather Armor', equipped: true),
        item('shield', 'Shield', equipped: true),
        item('longsword', 'Longsword', equipped: true),
      ]) {
        final (dealt, _) = strikes(1, 'unarmed strike', equipment: [worn]);
        expect(dealt, {1}, reason: '${worn['name']}');
      }
    });
  });

  test('a foe makes every attack of its turn (#1115)', () {
    final listed = {
      for (final monster in asset('monsters.json')['monsters'] as List)
        (monster as Map)['name']: monster['attack'],
    };
    // SRD 5.2.1: a Brown Bear bites and claws, an Adult Black Dragon rends
    // three times with acid besides.
    expect(
      listed['Brown Bear'],
      'Bite +5, 1d8+3 piercing; Claw +5, 1d4+3 slashing',
    );
    expect(
      listed['Adult Black Dragon'],
      '3x Rend +11, 2d6+6 slashing plus 1d8 acid',
    );
    final bear = roll(
      [],
      foes: [wolf('Bear', attack: listed['Brown Bear'] as String)],
    );
    expect(bear.rolls, hasLength(2));
    expect(bear.rolls.first, contains('with Bite'));
    expect(bear.rolls.last, contains('with Claw'));
  });

  test('a hit adds its second damage, doubled when critical (#1115)', () {
    var hits = 0;
    for (var i = 0; i < 200; i++) {
      final round = roll(
        [],
        foes: [
          wolf('Drake', attack: '3x Rend +11, 2d6+6 slashing plus 1d8 acid'),
        ],
        heroes: {'player': hero('Ari', hitPoints: 40, armorClass: 10)},
        turnId: 't$i',
      );
      final found = RegExp(
        r'(a hit|a critical hit) for (\d+) slashing and (\d+) acid damage',
      ).firstMatch(round.rolls.first);
      if (found == null) continue;
      hits++;
      final critical = found[1] == 'a critical hit';
      expect(int.parse(found[2]!), inInclusiveRange(8, critical ? 30 : 18));
      expect(int.parse(found[3]!), inInclusiveRange(1, critical ? 16 : 8));
    }
    expect(hits, greaterThan(150));
  });

  test('the attacks left when a target falls go on to another (#1115)', () {
    final round = roll(
      [],
      foes: [wolf('Drake', attack: '5x Rend +30, 10 slashing')],
      heroes: {
        'player': hero('Ari', hitPoints: 5),
        'Brann': hero('Brann', hitPoints: 40),
      },
      allies: {'Brann'},
    );
    final after = round.rolls.skip(1);
    expect(round.rolls, hasLength(5));
    expect(round.rolls.first, contains('attacks Ari'));
    expect(after, everyElement(contains('attacks Brann')));
  });

  test(
    'resistance halves, immunity stops and vulnerability doubles (#1115)',
    () {
      const defenses = DamageDefenses(
        resist: ['slashing'],
        immune: ['fire'],
        vulnerable: ['bludgeoning'],
      );
      expect(defenses.meet(9, 'Slashing'), (
        amount: 4,
        why: 'resists slashing',
      ));
      expect(defenses.meet(9, 'fire'), (amount: 0, why: 'is immune to fire'));
      expect(defenses.meet(9, 'bludgeoning').amount, 18);
      expect(defenses.meet(9, 'cold'), (amount: 9, why: null));
      // Halved first, then doubled.
      const both = DamageDefenses(resist: ['cold'], vulnerable: ['cold']);
      expect(both.meet(9, 'cold').amount, 8);
    },
  );

  test(
    'a foe takes what its defenses leave, and the line says why (#1115)',
    () {
      // Magic Missile always hits, for force damage.
      FightRound cast(DamageDefenses defenses) => roll(
        [on('Ari', 'Wolf', 'Magic Missile')],
        foes: [wolf('Wolf', defenses: defenses)],
        heroes: {
          'player': hero('Ari', resources: {'spell_slots_1': 1}),
        },
        sheets: {
          'player': sheet([('wizard', 5)], ['Magic Missile']),
        },
        holding: {'wolf'},
      );
      final whole = 200 - hp(cast(DamageDefenses.none), 'Wolf');
      expect(whole, greaterThan(0));

      final immune = cast(const DamageDefenses(immune: ['force']));
      expect(hp(immune, 'Wolf'), 200);
      expect(
        immune.rolls,
        everyElement(endsWith('Wolf is immune to force: no damage.')),
      );

      final doubled = cast(const DamageDefenses(vulnerable: ['force']));
      expect(200 - hp(doubled, 'Wolf'), 2 * whole);
      expect(doubled.rolls.first, contains('Wolf is vulnerable to force: '));
    },
  );

  test('listed defenses come with a foe and are kept with it (#1115)', () {
    final monsters = [
      for (final monster in asset('monsters.json')['monsters'] as List)
        SrdMonster.fromJson(monster as Map<String, dynamic>),
    ];
    DamageDefenses of(String name) =>
        monsters.firstWhere((monster) => monster.name == name).defenses;
    expect(of('Skeleton').vulnerable, ['bludgeoning']);
    expect(of('Skeleton').immune, ['poison']);
    expect(of('Treant').resist, ['bludgeoning', 'piercing']);

    final foe = joinFight(
      null,
      [(name: 'Bone guard', like: 'Skeleton', count: 1)],
      monsters: monsters,
      taken: const [],
    )!.foes.single;
    expect(foe.defenses.vulnerable, ['bludgeoning']);
    expect(Foe.read(foe.json)!.defenses.immune, ['poison']);
    // A fight saved before has none.
    expect(Foe.read(wolf('Wolf').json)!.defenses.resist, isEmpty);
  });

  group('a recharging attack (#1115)', () {
    const breath = SaveAttack(
      name: 'Fire Breath',
      save: 'dexterity',
      dc: 30,
      damage: '2d6',
      type: 'fire',
      recharge: 5,
      half: true,
      area: true,
    );
    Map<String, MechanicalCharacter> party() => {
      'player': hero('Ari'),
      'Brann': hero('Brann'),
    };

    test('takes the place of the attacks and catches everyone', () {
      final round = roll(
        [],
        foes: [wolf('Drake', special: breath)],
        heroes: party(),
        allies: {'Brann'},
      );
      expect(round.rolls, hasLength(2));
      expect(round.rolls.first, contains('attacks Ari with Fire Breath'));
      expect(round.rolls.last, contains('attacks Brann with Fire Breath'));
      expect(round.spent, {'Drake': true});
      // Both take the one roll of the damage, having failed.
      expect(hp(round, 'player'), hp(round, 'Brann'));
      expect(hp(round, 'player'), lessThan(40));
    });

    test('comes back on its recharge roll, and until then it bites', () {
      var back = 0;
      for (var i = 0; i < 600; i++) {
        final round = roll(
          [],
          foes: [wolf('Drake', special: breath, spent: true)],
          turnId: 't$i',
        );
        if (round.rolls.single.contains('Fire Breath')) {
          back++;
          expect(round.spent, {'Drake': true});
        } else {
          expect(round.rolls.single, contains('with Bite'));
          expect(round.spent, isEmpty);
        }
      }
      // A 5 or 6 on a d6: one time in three.
      expect(back, inInclusiveRange(160, 240));
    });

    test('is kept for the listed creatures that have it', () {
      final monsters = [
        for (final monster in asset('monsters.json')['monsters'] as List)
          SrdMonster.fromJson(monster as Map<String, dynamic>),
      ];
      final foe = joinFight(
        null,
        [(name: 'Old Red', like: 'Adult Red Dragon', count: 1)],
        monsters: monsters,
        taken: const [],
      )!.foes.single;
      expect(foe.special!.json, {
        'name': 'Fire Breath',
        'save': 'dexterity',
        'dc': 21,
        'damage': '17d6',
        'type': 'fire',
        'recharge': 5,
        'half': true,
        'area': true,
      });
      final kept = Foe.read(foe.copyWith(spent: true).json)!;
      expect((kept.special!.name, kept.spent), ('Fire Breath', true));
      for (final monster in monsters) {
        if (monster.special case final special?) {
          expect(Dice.parse(special.damage), isNotNull, reason: monster.name);
          expect(checkAbilities, contains(special.save), reason: monster.name);
        }
      }
    });
  });

  group('initiative (#1116)', () {
    FightRound fought(int ari, int drake, {int hitPoints = 1}) => rollRound(
      FightPlan(attacks: [on('Ari', 'Drake')]),
      fight: Fight(
        [
          wolf(
            'Drake',
            attack: 'Rend +30, 10 slashing',
          ).copyWith(initiative: drake),
        ],
        initiative: {'Ari': ari},
      ),
      ready: {'Drake'},
      characters: {
        'player': hero('Ari', hitPoints: hitPoints),
        'Drake': wolf('Drake').character(env),
      },
      sheets: const {},
      turnId: 't',
      rules: rules,
    );

    test('a faster foe strikes first, and one it drops does not attack', () {
      final round = fought(5, 18);
      expect(round.rolls.single, contains('Drake attacks Ari'));
    });

    test('a faster character goes first, and wins a tie', () {
      for (final round in [fought(18, 5), fought(9, 9)]) {
        expect(round.rolls, hasLength(2));
        expect(round.rolls.first, contains('Ari attacks Drake'));
      }
    });

    test('each rolls once, and each kind of foe shares a roll', () {
      Fight rolled(String id) => rollInitiative(
        Fight([wolf('Wolf 1'), wolf('Wolf 2'), wolf('Bear')]),
        const {'Ari': 3},
        turnId: id,
      );
      final fight = rolled('a');
      expect(fight.foes[0].initiative, fight.foes[1].initiative);
      expect(fight.initiative['Ari'], inInclusiveRange(4, 23));
      // Rolled again, nobody moves.
      final again = rollInitiative(fight, const {'Ari': 3}, turnId: 'b');
      expect(initiativeLine(again), initiativeLine(fight));
      // A late arrival of a kind takes its place.
      final joined = rollInitiative(
        Fight([...fight.foes, wolf('Wolf 3')], initiative: fight.initiative),
        const {'Ari': 3},
        turnId: 'b',
      );
      expect(joined.foes.last.initiative, fight.foes.first.initiative);
      final kept = Foe.read(fight.foes.first.json)!;
      expect(kept.initiative, fight.foes.first.initiative);
    });

    test('a listed creature brings its bonus', () {
      final dragon = [
        for (final monster in asset('monsters.json')['monsters'] as List)
          SrdMonster.fromJson(monster as Map<String, dynamic>),
      ].firstWhere((monster) => monster.name == 'Adult Red Dragon');
      expect(dragon.initiative, 12);
    });
  });

  group('whom a foe fights (#1117)', () {
    Map<String, MechanicalCharacter> party() => {
      'player': hero('Ari', hitPoints: 40),
      'Brann': hero('Brann', hitPoints: 40),
      'Edda': hero('Edda', hitPoints: 40),
    };
    String struck(FightRound round) =>
        RegExp(r'attacks (\w+) ').firstMatch(round.rolls.single)![1]!;

    test('companions in the fight are attacked too, and nobody else', () {
      final seen = {
        for (var i = 0; i < 60; i++)
          struck(
            roll(
              [],
              foes: [wolf('Wolf')],
              heroes: party(),
              allies: {'Brann'},
              turnId: 't$i',
            ),
          ),
      };
      // Edda has taken no part, and may be nowhere near.
      expect(seen, {'Ari', 'Brann'});
    });

    test('a companion who attacks is in the fight from then on', () {
      final round = roll(
        [on('Brann', 'Wolf')],
        foes: [wolf('Wolf')],
        heroes: party(),
      );
      expect(round.allies, {'Brann'});
      // Attacked by the story's own word, too.
      final named = roll(
        [on('Wolf', 'Edda')],
        foes: [wolf('Wolf')],
        heroes: party(),
      );
      expect(named.allies, {'Edda'});
      expect(struck(named), 'Edda');
      expect(named.targets, {'Wolf': 'Edda'});
    });

    test('a foe keeps to its target until they drop', () {
      for (var i = 0; i < 20; i++) {
        final kept = roll(
          [],
          foes: [wolf('Wolf').copyWith(target: 'Brann')],
          heroes: party(),
          allies: {'Brann', 'Edda'},
          turnId: 't$i',
        );
        expect(struck(kept), 'Brann');
      }
      final fallen = roll(
        [],
        foes: [wolf('Wolf').copyWith(target: 'Brann')],
        heroes: party()..['Brann'] = hero('Brann', hitPoints: 0),
        allies: {'Brann'},
      );
      expect(struck(fallen), 'Ari');
      expect(fallen.targets, {'Wolf': 'Ari'});
      expect(
        Foe.read(wolf('Wolf').copyWith(target: 'Ari').json)!.target,
        'Ari',
      );
    });

    test('a game master story, with no player character, has all', () {
      final seen = {
        for (var i = 0; i < 60; i++)
          struck(
            roll(
              [],
              foes: [wolf('Wolf')],
              heroes: party()..remove('player'),
              turnId: 't$i',
            ),
          ),
      };
      expect(seen, {'Brann', 'Edda'});
    });
  });

  group('morale (#1118)', () {
    Foe goblin(String name, {int hitPoints = 20, int maximum = 20}) => Foe(
      name: name,
      armorClass: 12,
      hitPoints: hitPoints,
      maximum: maximum,
      saves: const [0, 2, 0, 0, 0, 0],
    );
    FightRound round(Fight fight, String turnId) => rollRound(
      FightPlan.none,
      fight: fight,
      ready: {for (final foe in fight.standing) foe.name},
      characters: {
        'player': hero('Ari'),
        for (final foe in fight.standing) foe.name: foe.character(env),
      },
      sheets: const {},
      turnId: turnId,
      rules: rules,
    );

    test('a side that loses half its number rolls once, for all left', () {
      final fight = Fight([
        goblin('Goblin 1', hitPoints: 0),
        goblin('Goblin 2', hitPoints: 0),
        goblin('Goblin 3'),
        goblin('Goblin 4'),
      ]);
      var fled = 0, surrendered = 0, stayed = 0;
      for (var i = 0; i < 200; i++) {
        final after = round(fight, 't$i');
        expect(after.tested, {Fight.halved});
        expect(after.morale, hasLength(2));
        // Alike, they do alike, and one that breaks does not attack.
        expect(after.broke.length, anyOf(0, 2));
        final attacks = after.rolls.where((line) => line.contains('attacks'));
        expect(attacks.length, after.broke.isEmpty ? 2 : 0);
        switch (after.broke['Goblin 3']) {
          case Foe.fled:
            fled++;
            expect(after.rolls, contains('Goblin 3 flees.'));
          case Foe.surrendered:
            surrendered++;
            expect(after.rolls, contains('Goblin 3 surrenders.'));
          default:
            stayed++;
        }
      }
      // A d20 against 10: 5 or less surrenders, 6 to 9 flees.
      expect(surrendered, inInclusiveRange(30, 70));
      expect(fled, inInclusiveRange(20, 60));
      expect(stayed, inInclusiveRange(80, 140));
      final again = round(
        Fight(fight.foes, tested: const {Fight.halved}),
        't1',
      );
      expect(again.morale, isEmpty);
    });

    test('losing the leader tests the rest', () {
      final after = round(
        Fight([
          goblin('Boss', hitPoints: 0, maximum: 60),
          goblin('Goblin 1'),
          goblin('Goblin 2'),
        ]),
        't',
      );
      expect(after.tested, {Fight.leaderless});
      expect(after.morale, hasLength(2));
    });

    test('a badly hurt foe tests once, and the mindless never', () {
      final hurt = round(Fight([goblin('Goblin', hitPoints: 9)]), 't');
      expect(hurt.tried, {'Goblin'});
      expect(hurt.morale.single, startsWith('Morale: Goblin '));
      expect(
        round(
          Fight([goblin('Goblin', hitPoints: 9).copyWith(tried: true)]),
          't',
        ).morale,
        isEmpty,
      );
      expect(
        round(Fight([goblin('Goblin', hitPoints: 10)]), 't').morale,
        isEmpty,
      );

      final monsters = [
        for (final monster in asset('monsters.json')['monsters'] as List)
          SrdMonster.fromJson(monster as Map<String, dynamic>),
      ];
      bool steady(String name) => joinFight(
        null,
        [(name: name, like: name, count: 1)],
        monsters: monsters,
        taken: const [],
      )!.foes.single.steady;
      for (final name in [
        'Skeleton',
        'Zombie',
        'Animated Armor',
        'Ochre Jelly',
      ]) {
        expect(steady(name), isTrue, reason: name);
      }
      for (final name in ['Bandit', 'Wolf', 'Vampire', 'Treant']) {
        expect(steady(name), isFalse, reason: name);
      }
    });

    test('one that broke is kept as fled or surrendered', () {
      final fled = goblin('Goblin').copyWith(left: true, broke: Foe.fled);
      expect(fled.status, 'fled');
      expect(Foe.read(fled.json)!.broke, Foe.fled);
      expect(fightText(Fight([fled])), contains('Goblin: fled, out of the'));
      expect(
        fightText(null, rolls: ['Goblin flees.'], broke: true),
        contains('fights no more'),
      );
    });
  });

  group('what a won fight gives (#1119)', () {
    Foe fallen(
      String name, {
      double? challenge = 0.25,
      bool coin = false,
      int hitPoints = 0,
      String? broke,
    }) => Foe(
      name: name,
      armorClass: 12,
      hitPoints: hitPoints,
      maximum: 20,
      challenge: challenge,
      carriesCoin: coin,
      left: broke != null,
      broke: broke,
    );

    test('XP by challenge rating, once for each foe overcome', () {
      final spoils = spoilsOf(
        Fight([
          fallen('Wolf 1'),
          fallen('Wolf 2'),
          fallen('Ogre', challenge: 2, hitPoints: 5, broke: Foe.fled),
          // Still up, sent away by the story, and not a listed creature.
          fallen('Wolf 3', hitPoints: 5),
          fallen('Stranger', challenge: null),
        ]),
        't',
      );
      expect(spoils, (experience: 550, gold: 0, silver: 0));
    });

    test('coin from the dead and surrendered who carry it', () {
      for (var i = 0; i < 100; i++) {
        final spoils = spoilsOf(
          Fight([
            fallen('Thug', challenge: 0.5, coin: true),
            fallen(
              'Giant',
              challenge: 7,
              coin: true,
              hitPoints: 9,
              broke: Foe.surrendered,
            ),
            fallen('Runner', coin: true, hitPoints: 9, broke: Foe.fled),
          ]),
          't$i',
        );
        expect(spoils.silver, inInclusiveRange(2, 12));
        expect(spoils.gold, inInclusiveRange(40, 240));
        expect(spoils.gold % 10, 0);
      }
      expect(
        coinFound((experience: 0, gold: 14, silver: 1)),
        '14 gold pieces and 1 silver piece',
      );
      expect(coinFound((experience: 50, gold: 0, silver: 0)), isNull);
    });

    test('a listed creature brings its rating, and whether it carries', () {
      final monsters = [
        for (final monster in asset('monsters.json')['monsters'] as List)
          SrdMonster.fromJson(monster as Map<String, dynamic>),
      ];
      Foe joined(String name) => joinFight(
        null,
        [(name: name, like: name, count: 1)],
        monsters: monsters,
        taken: const [],
      )!.foes.single;
      expect(joined('Wolf').carriesCoin, isFalse);
      expect(joined('Goblin Warrior').carriesCoin, isTrue);
      expect(Foe.read(joined('Wolf').json)!.challenge, 0.25);
    });
  });

  test('the same turn rolls the same, another does not', () {
    List<String> lines(String id) =>
        roll([on('Ari', 'Wolf')], foes: [wolf('Wolf')], turnId: id).rolls;
    expect(lines('a'), lines('a'));
    expect(
      {for (var i = 0; i < 9; i++) lines('$i').join()}.length,
      greaterThan(5),
    );
  });

  group("the player's attack given to a companion (#1209)", () {
    Map<String, MechanicalCharacter> party({
      List<String> player = const ['Mace', 'Shield'],
      List<String> companion = const ['Longsword'],
    }) => {
      'player': hero('Ari', items: player),
      'Brann': hero('Brann', items: companion),
    };

    String rolled(
      Map<String, MechanicalCharacter> heroes, {
      String? using = 'mace',
      List<PlannedAttack> more = const [],
      Map<String, CharacterSheet> sheets = const {},
    }) => roll(
      [on('Brann', 'Wolf', using), ...more],
      foes: [wolf('Wolf')],
      heroes: heroes,
      sheets: sheets,
      holding: {'wolf'},
    ).rolls.join(' / ');

    test('a weapon only the player carries makes it theirs', () {
      expect(rolled(party()), startsWith('Ari attacks Wolf with Mace: '));
    });

    test('so does a spell only the player has', () {
      expect(
        rolled(
          party(),
          using: 'Sacred Flame',
          sheets: {
            'player': sheet([('cleric', 5)], ['Sacred Flame']),
          },
        ),
        startsWith('Ari attacks Wolf with Sacred Flame: '),
      );
    });

    test(
      'the companion keeps an attack with their own, or with none named',
      () {
        for (final using in ['Longsword', null, 'a torch']) {
          expect(
            rolled(party(), using: using),
            startsWith('Brann attacks Wolf '),
          );
        }
        expect(
          rolled(party(companion: ['Mace'])),
          startsWith('Brann attacks Wolf with Mace: '),
        );
      },
    );

    test('nothing moves when the player attacks, or nothing is recorded', () {
      final both = rolled(party(), more: [on('Ari', 'Wolf', 'mace')]);
      expect(both, contains('Brann attacks Wolf '));
      expect('Ari attacks'.allMatches(both), hasLength(1));
      expect(rolled(party(companion: [])), startsWith('Brann attacks Wolf '));
    });
  });

  test('foes strike unless they hold, are new, or have fallen', () {
    final foes = [wolf('Wolf 1'), wolf('Wolf 2')];
    expect(roll([], foes: foes).rolls, hasLength(2));
    expect(roll([], foes: foes, ready: false).rolls, isEmpty);
    expect(roll([], foes: foes, holding: {'wolf 1'}).rolls, hasLength(1));
    expect(roll([], foes: foes, holding: {'wolf'}).rolls, isEmpty);
    final round = roll([], foes: foes);
    expect(round.rolls.first, contains('Wolf 1 attacks Ari with Bite: '));
    expect(round.rolls.first, contains('against armor class 14'));
    // One killed first does not strike back.
    for (var i = 0; i < 30; i++) {
      final fight = roll(
        [on('Ari', 'Wolf')],
        foes: [wolf('Wolf', hitPoints: 1)],
        turnId: '$i',
      );
      // One that flees, or dies as it does, attacks no more.
      expect(
        fight.rolls.any((line) => line.startsWith('Wolf attacks')),
        hp(fight, 'Wolf') != 0 && !fight.broke.containsKey('Wolf'),
      );
    }
  });

  test('a foe with no listed attack, and one that strikes a companion', () {
    final heroes = {'player': hero('Ari'), 'Bea': hero('Bea')};
    final round = roll(
      [on('Thing', 'Bea', 'claws')],
      heroes: heroes,
      foes: [wolf('Thing', attack: null)],
    );
    expect(round.rolls.single, contains('Thing attacks Bea with its attack'));
  });

  test('a trap rolls one attack, and is not kept (#1237)', () {
    final twice = [on('Dart Trap', 'Ari'), on('Dart Trap', 'Ari')];
    var hits = 0;
    for (var turn = 0; turn < 40; turn++) {
      final round = roll(twice, foes: const [], turnId: 'trap-$turn');
      expect(
        round.rolls.single,
        startsWith('Dart Trap attacks Ari with its attack'),
      );
      expect(round.characters.keys, ['player']);
      if (hp(round, 'player') < 40) hits++;
    }
    expect(hits, inExclusiveRange(0, 40));
    // Nobody to hit, and an attacker who is neither a trap nor there.
    expect(roll([on('Dart Trap', 'Bea')], foes: const []).rolls, isEmpty);
    expect(roll([on('Ghost', 'Ari')], foes: const []).rolls, isEmpty);
  });

  test('companions fight beside the player, who goes first', () {
    final round = roll(
      [on('Bea', 'Wolf', 'bow'), on('Ari', 'Wolf')],
      heroes: {'player': hero('Ari'), 'Bea': hero('Bea')},
      foes: [wolf('Wolf')],
      holding: {'wolf'},
    );
    expect(round.rolls.first, startsWith('Ari attacks Wolf with '));
    expect(round.rolls.last, startsWith('Bea attacks Wolf with Shortbow'));
  });

  test('those who are down, stunned or unknown do not attack', () {
    for (final ari in [
      hero('Ari', hitPoints: 0),
      hero('Ari', conditions: ['Stunned']),
    ]) {
      final round = roll(
        [on('Ari', 'Wolf')],
        heroes: {'player': ari},
        foes: [wolf('Wolf')],
        holding: {'wolf'},
      );
      expect(round.rolls, isEmpty);
    }
    expect(
      roll(
        [on('Nobody', 'Wolf'), on('Ari', 'Nobody'), on('Ari', 'Ari')],
        foes: [wolf('Wolf')],
        holding: {'wolf'},
      ).rolls,
      isEmpty,
    );
  });

  test('conditions give advantage and disadvantage', () {
    String line(List<String> own, List<String> theirs, String weapon) => roll(
      [on('Ari', 'Bea', weapon)],
      heroes: {
        'player': hero('Ari', conditions: own),
        'Bea': hero('Bea', conditions: theirs),
      },
      foes: const [],
    ).rolls.single;
    expect(line([], ['Prone'], 'Shortsword'), contains('with advantage'));
    expect(line([], ['Prone'], 'Shortbow'), contains('with disadvantage'));
    expect(line(['Poisoned'], [], 'Shortsword'), contains('with disadvantage'));
    expect(
      line(['Poisoned'], ['Prone'], 'Shortsword'),
      isNot(contains('advantage')),
    );
  });

  test('weapon masteries graze, sap, vex and topple (#1348)', () {
    CharacterSheet masters(List<String> weapons) => CharacterSheet.validate({
      ...sheet([('fighter', 5)]).toJson(),
      'weapon_masteries': weapons,
    });
    List<String> lines(String weapon, String key, int ac, int i) => roll(
      [on('Ari', 'Wolf', weapon)],
      heroes: {
        'player': hero('Ari', strength: 16, items: [weapon]),
      },
      sheets: {
        'player': masters([key]),
      },
      foes: [wolf('Wolf', armorClass: ac)],
      holding: {'wolf'},
      turnId: '$i',
    ).rolls;
    // Against armor nothing beats, only Graze does damage.
    expect(
      lines('Greatsword', 'greatsword', 40, 1).join(' '),
      contains('Graze: 3 slashing'),
    );
    expect(lines('Mace', 'mace', 1, 2).join(' '), contains('Sap:'));
    expect(lines('Rapier', 'rapier', 1, 3).join(' '), contains('Vex:'));
    expect(lines('Maul', 'maul', 1, 4).join(' '), contains('Topple:'));
    // The second attack of the turn has the advantage the first earned.
    expect(
      lines('Rapier', 'rapier', 1, 5).join(' '),
      contains('with advantage'),
    );
    // A weapon not chosen does nothing more.
    expect(lines('Mace', 'rapier', 1, 6).join(' '), isNot(contains('Sap:')));
  });

  test('Sneak Attack needs help or advantage, once a turn', () {
    FightRound rogue(List<PlannedAttack> attacks, int i) => roll(
      attacks,
      heroes: {'player': hero('Ari'), 'Bea': hero('Bea')},
      sheets: {
        'player': sheet([('rogue', 4), ('bard', 1)]),
      },
      foes: [wolf('Wolf', armorClass: 5)],
      holding: {'wolf'},
      turnId: '$i',
    );
    var sneaked = 0;
    for (var i = 0; i < 40; i++) {
      expect(
        rogue([on('Ari', 'Wolf')], i).rolls.single,
        isNot(contains('Sneak')),
      );
      final helped = rogue([on('Ari', 'Wolf'), on('Bea', 'Wolf')], i).rolls;
      if (helped.first.contains('Sneak Attack included')) sneaked++;
      expect(helped.last, isNot(contains('Sneak')));
    }
    expect(sneaked, greaterThan(30));
  });

  test('a martial class of level 5 attacks twice', () {
    final round = roll(
      [on('Ari', 'Wolf')],
      sheets: {
        'player': sheet([('fighter', 5)]),
      },
      foes: [wolf('Wolf')],
      holding: {'wolf'},
    );
    expect(round.rolls, hasLength(2));
  });

  test('a weapon they do not carry is not made up', () {
    String line(String using, List<String> items) => roll(
      [on('Ari', 'Wolf', using)],
      heroes: {'player': hero('Ari', items: items)},
      foes: [wolf('Wolf')],
      holding: {'wolf'},
    ).rolls.single;
    expect(line('Greatsword', ['Dagger']), contains('with Dagger'));
    expect(line('my trusty bow', ['Dagger', 'Longbow']), contains('Longbow'));
    expect(line('sword', ['+1 Longsword']), contains('+1 Longsword'));
    expect(line('Greatsword', ['Rope']), contains('an unarmed strike'));
  });

  test('a spell: slots, saves, and only those they know', () {
    final cleric = {
      'player': sheet([('cleric', 5)], ['Sacred Flame', 'Guiding Bolt']),
    };
    FightRound cast(
      String spell, {
      Map<String, int> slots = const {},
      int i = 0,
    }) => roll(
      [on('Ari', 'Wolf', spell)],
      heroes: {'player': hero('Ari', wisdom: 16, resources: slots)},
      sheets: cleric,
      foes: [wolf('Wolf')],
      holding: {'wolf'},
      turnId: '$i',
    );
    for (var i = 0; i < 40; i++) {
      final round = cast('sacred flame', i: i);
      // Wisdom 16 and proficiency 3: 14; two dice at level 5.
      final line = round.rolls.single;
      expect(line, contains('dexterity save'));
      expect(line, contains('against 14'));
      expect(
        200 - hp(round, 'Wolf'),
        line.contains('saved') ? 0 : inInclusiveRange(2, 16),
      );
    }
    final slots = {'spell_slots_1': 1};
    final bolt = cast('Guiding Bolt', slots: slots);
    expect(bolt.rolls.single, contains('with Guiding Bolt'));
    expect(
      bolt.characters['player']!.state.remainingResources['spell_slots_1'],
      0,
    );
    expect(bolt.casters, {'player'});
    // With no slot, or a spell that is not theirs, a weapon instead.
    expect(cast('Guiding Bolt').rolls.single, contains('Shortsword'));
    expect(cast('Fireball', slots: slots).rolls.single, contains('Shortsword'));
  });

  test('one casting can catch several, and Magic Missile always hits', () {
    final wizard = {
      'player': sheet([('wizard', 5)], ['Fireball', 'Magic Missile']),
    };
    FightRound cast(String spell, List<String> at) => roll(
      [for (final foe in at) on('Ari', foe, spell)],
      heroes: {
        'player': hero(
          'Ari',
          resources: {'spell_slots_1': 1, 'spell_slots_3': 1},
        ),
      },
      sheets: wizard,
      foes: [wolf('Wolf 1'), wolf('Wolf 2')],
      holding: {'wolf'},
    );
    final ball = cast('Fireball', ['Wolf 1', 'Wolf 2']);
    expect(ball.rolls, hasLength(2));
    expect(hp(ball, 'Wolf 1'), lessThan(200));
    expect(hp(ball, 'Wolf 2'), lessThan(200));
    expect(
      ball.characters['player']!.state.remainingResources,
      containsPair('spell_slots_3', 0),
    );
    final darts = cast('Magic Missile', ['Wolf 1']);
    expect(darts.rolls, hasLength(3));
    expect(200 - hp(darts, 'Wolf 1'), inInclusiveRange(6, 15));
  });

  test('a reply gives who attacks whom, and never a number', () {
    final plan = FightPlan.read(
      '```json\n${jsonEncode({
        'check': null,
        'attacks': [
          {'attacker': 'Ari', 'target': 'Wolf', 'with': 'Shortbow', 'damage': 99, 'hit': true},
          {'attacker': 'Ari'},
          'Bea',
        ],
        'foes': [
          {'name': 'Wolf', 'count': 2},
          {'name': 7},
        ],
        'holding': ['Wolf 2', 3],
      })}\n```',
    )!;
    expect(plan.attacks, [on('Ari', 'Wolf', 'Shortbow')]);
    expect(plan.foes.single.name, 'Wolf');
    expect(plan.holding, {'wolf 2'});
    expect(FightPlan.read('no'), isNull);
    expect(FightPlan.read('{}')!.attacks, isEmpty);
  });

  test('other harm grows with its severity and the level', () {
    List<int> many(String severity, int level) => [
      for (var i = 0; i < 200; i++) rollHarm(severity, seed: i, level: level),
    ];
    expect(many('minor', 1).every((n) => n >= 1 && n <= 4), isTrue);
    expect(many('serious', 1).every((n) => n >= 2 && n <= 12), isTrue);
    expect(many('deadly', 5).every((n) => n >= 8 && n <= 48), isTrue);
  });

  test('the story is asked for no amount of damage or healing', () {
    final player = hero('Ari');
    for (final text in [
      mechanicsInstructions(player: player, npc: null),
      mechanicsInstructions(player: null, npc: player),
    ]) {
      expect(text, contains(rolledHarmInstruction));
      final form = text
          .split('\n')
          .firstWhere(
            (line) => line.startsWith('{"type": "mechanical_change"'),
          );
      expect(form, isNot(contains('amount')));
      expect(form, contains('"severity": "<severity>"'));
      expect(form, contains('"with": "<source>"'));
    }
  });

  test('healing is rolled from what heals', () {
    final cleric = FighterSheet(
      sheet: sheet([('cleric', 5)], ['Cure Wounds']),
      stats: CheckStats.of(hero('Ari', wisdom: 16).state),
    );
    List<int> many(String using, [FighterSheet by = const FighterSheet()]) => [
      for (var i = 0; i < 300; i++)
        rollHealing(using, seed: i, by: by, rules: rules),
    ];
    void within(List<int> rolls, int low, int high) {
      expect(rolls, everyElement(inInclusiveRange(low, high)));
      expect(rolls.toSet().length, greaterThan(1));
    }

    within(many('Potion of Healing'), 4, 10);
    within(many('potion of greater healing'), 8, 20);
    // 2d8 and the caster's Wisdom, 16.
    within(many('Cure Wounds', cleric), 5, 19);
    within(
      many('Second Wind', FighterSheet(sheet: sheet([('fighter', 2)]))),
      3,
      12,
    );
    within(many('a warm spring'), 4, 10);
    within(many(''), 4, 10);
    expect(many('Heal').toSet(), {70});
  });
  group('proficiency, what is held, cover and range (#1121)', () {
    CharacterSheet sheetOf(
      List<(String, int)> classes, {
      List<String> others = const [],
      List<String> equipped = const [],
    }) => CharacterSheet.validate({
      ...sheetJson()
        ..remove('class')
        ..remove('level')
        ..remove('subclass'),
      'classes': [
        for (final (key, level) in classes) {'class': key, 'level': level},
      ],
      'other_proficiencies': others,
      'equipment': [
        for (final name in equipped) {'name': name, 'equipped': true},
      ],
    }, env);

    String swing(CharacterSheet? sheet, String weapon, {List<String>? items}) =>
        roll(
          [(attacker: 'Ari', target: 'Wolf', using: weapon)],
          heroes: {
            'player': hero('Ari', strength: 16, items: items ?? [weapon]),
          },
          sheets: {'player': ?sheet},
          foes: [wolf('Wolf')],
          ready: false,
        ).rolls.first;

    test('a weapon without proficiency adds no bonus, and says so', () {
      final wizard = swing(sheetOf([('wizard', 2)]), 'Longsword');
      final fighter = swing(sheetOf([('fighter', 2)]), 'Longsword');
      expect(wizard, contains(' + 3 = '));
      expect(wizard, contains('not proficient'));
      expect(fighter, contains(' + 6 = '));
      expect(fighter, isNot(contains('not proficient')));
      // No class on record: proficient, as before.
      expect(swing(null, 'Longsword'), isNot(contains('not proficient')));
    });

    test('other proficiencies, and a class that names a property', () {
      bool untrained(CharacterSheet sheet, String weapon) =>
          swing(sheet, weapon).contains('not proficient');
      for (final other in ['Longswords', 'Martial weapons', 'Longsword']) {
        expect(
          untrained(sheetOf([('wizard', 2)], others: [other]), 'Longsword'),
          isFalse,
          reason: other,
        );
      }
      expect(untrained(sheetOf([('rogue', 2)]), 'Rapier'), isFalse);
      expect(untrained(sheetOf([('rogue', 2)]), 'Longsword'), isTrue);
      expect(untrained(sheetOf([('monk', 2)]), 'Scimitar'), isFalse);
      expect(untrained(sheetOf([('monk', 2)]), 'Rapier'), isTrue);
      expect(
        untrained(sheetOf([('wizard', 1), ('fighter', 1)]), 'Longsword'),
        isFalse,
      );
    });

    test('the equipped weapon, unless the action names another', () {
      final sheet = sheetOf([('fighter', 2)], equipped: ['Dagger']);
      final items = ['Greataxe', 'Dagger'];
      expect(swing(sheet, 'it', items: items), contains('with Dagger'));
      expect(swing(sheet, 'Greataxe', items: items), contains('with Greataxe'));
      expect(
        swing(sheetOf([('fighter', 2)]), 'it', items: items),
        contains('with Greataxe'),
      );
    });

    FightRound planned(
      FightPlan plan, {
      List<String> items = const ['Longbow'],
    }) {
      final ari = hero('Ari', items: items);
      final foe = wolf('Wolf');
      return rollRound(
        plan,
        fight: Fight([foe]),
        ready: {'Wolf'},
        characters: {'player': ari, 'Wolf': foe.character(env)},
        sheets: {'player': FighterSheet(stats: CheckStats.of(ari.state))},
        turnId: 't',
        rules: rules,
        spells: spells,
      );
    }

    test('cover adds to armor class, from the plan', () {
      final plan = FightPlan.read(
        '{"check": null, "attacks": [{"attacker": "Ari", "target": "Wolf"}], '
        '"cover": {"Wolf": "half", "Ari": "Three-Quarters", "x": "total"}}',
      )!;
      expect(plan.cover, {'wolf': 2, 'ari': 5});
      final rolled = planned(plan).rolls;
      expect(
        rolled.first,
        contains('against armor class 14, behind half cover'),
      );
      expect(
        rolled.last,
        contains('against armor class 19, behind three-quarters cover'),
      );
    });

    test('a shot at long range has disadvantage, a sword does not', () {
      final plan = FightPlan.read(
        '{"attacks": [{"attacker": "Ari", "target": "Wolf"}], '
        '"long_range": ["Ari"]}',
      )!;
      final shot = planned(plan).rolls.first;
      expect(shot, contains('at long range'));
      expect(shot, contains('with disadvantage'));
      expect(
        planned(plan, items: ['Longsword']).rolls.first,
        isNot(contains('long range')),
      );
    });

    test('a foe that flees gives one opportunity attack in melee', () {
      var fled = 0, shot = 0;
      for (var i = 0; i < 60; i++) {
        for (final weapon in ['Longsword', 'Longbow']) {
          final round = roll(
            [on('Ari', 'Wolf', weapon)],
            heroes: {
              'player': hero('Ari', items: [weapon]),
            },
            foes: [wolf('Wolf', hitPoints: 60)],
            turnId: '$i',
          );
          if (!round.rolls.contains('Wolf flees.')) continue;
          final after = round.rolls.where((l) => l.contains('as it flees'));
          if (weapon == 'Longbow') {
            shot++;
            expect(after, isEmpty);
          } else {
            fled++;
            expect(after, hasLength(1));
          }
          expect(round.rolls.any((l) => l.startsWith('Wolf attacks')), isFalse);
        }
      }
      expect(fled, greaterThan(0));
      expect(shot, greaterThan(0));
    });
  });
  group('the effects of conditions (#1123)', () {
    String swing(List<String> conditions, {String weapon = 'Longsword'}) =>
        roll(
          [(attacker: 'Ari', target: 'Bea', using: weapon)],
          heroes: {
            'player': hero('Ari', strength: 30, items: [weapon]),
            'Bea': hero('Bea', conditions: conditions),
          },
          foes: [wolf('Wolf')],
          ready: false,
        ).rolls.join(' ');

    test('a melee hit on the paralyzed or unconscious is critical', () {
      for (final condition in ['paralyzed', 'unconscious']) {
        final lines = [
          for (var i = 0; i < 20; i++)
            roll(
              [on('Ari', 'Wolf', 'Longsword')],
              heroes: {
                'player': hero('Ari', strength: 30, items: ['Longsword']),
              },
              foes: [
                Foe(
                  name: 'Wolf',
                  armorClass: 5,
                  hitPoints: 200,
                  maximum: 200,
                  conditions: [condition],
                ),
              ],
              ready: false,
              turnId: '$i',
            ).rolls.first,
        ];
        for (final line in lines) {
          if (line.contains(', a miss')) continue;
          expect(line, contains('a critical hit'), reason: condition);
        }
      }
      expect(swing(const []), isNotEmpty);
    });

    test('restrained saves with disadvantage, and exhaustion lowers it', () {
      final breath = SaveAttack(
        name: 'Fire Breath',
        damage: '2d6',
        type: 'fire',
        save: 'dexterity',
        dc: 13,
        half: true,
        area: false,
        recharge: 5,
      );
      final round = roll(
        const [],
        heroes: {
          'player': hero('Ari', conditions: ['restrained', 'exhaustion 2']),
        },
        foes: [wolf('Drake', special: breath)],
      );
      expect(round.rolls.first, contains('with disadvantage'));
      // Dexterity +3, less 2 a level.
      expect(round.rolls.first, contains(' - 1 = '));
    });
  });
}
