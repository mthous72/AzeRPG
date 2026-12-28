// Random encounters: the story scores the scene's danger from -1 to 1, and
// the engine rolls against it and draws what happens.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> turn(double? danger, {String? encounter}) => {
  'outcomes': [
    {
      'kind': sceneDangerOutcomeKind,
      'payload': {
        'danger': ?danger,
        'terrain': 'forest',
        if (encounter != null) 'encounter': {'kind': encounter},
      },
    },
  ],
};

void main() {
  final monsters = [
    for (final m
        in (jsonDecode(File('assets/srd/monsters.json').readAsStringSync())
                as Map<String, dynamic>)['monsters']
            as List)
      SrdMonster.fromJson(m as Map<String, dynamic>),
  ];

  double chance(double danger, {int quiet = 0, bool had = false}) =>
      encounterChance(
        SceneDanger(danger: danger, quietTurns: quiet, hadEncounter: had),
      );

  test('safe scenes never roll, and danger raises the chance', () {
    expect(chance(-1, quiet: 50), 0);
    expect(chance(-0.9, quiet: 50), 0);
    expect(chance(0), closeTo(0.1, 1e-9));
    expect(chance(1), closeTo(0.4, 1e-9));
    for (var d = -0.7; d < 1; d += 0.1) {
      expect(chance(d + 0.1), greaterThan(chance(d)));
    }
  });

  test('quiet turns raise the chance, up to the cap; a cooldown follows', () {
    expect(chance(0, quiet: 10), closeTo(0.2, 1e-9));
    expect(chance(0, quiet: 99), closeTo(0.2, 1e-9));
    expect(chance(1, quiet: 99), maxEncounterChance);
    expect(chance(1, quiet: 2, had: true), 0);
    expect(chance(1, quiet: 3, had: true), greaterThan(0));
  });

  test('the score comes from the saved turns, latest first', () {
    expect(savedSceneDanger([]), isNull);
    expect(
      savedSceneDanger([
        {'narration': 'x'},
      ]),
      isNull,
    );
    final scene = savedSceneDanger([
      turn(0.9, encounter: 'foes'),
      turn(0.5),
      turn(-0.2),
    ])!;
    expect(scene.danger, -0.2);
    expect(scene.terrain, 'forest');
    expect(scene.quietTurns, 2);
    expect(scene.hadEncounter, isTrue);
    expect(savedSceneDanger([turn(0.4, encounter: 'sign')])!.quietTurns, 0);
    // A score out of range is passed over.
    expect(savedSceneDanger([turn(0.3), turn(7)])!.danger, 0.3);
  });

  test('the roll follows the chance and repeats for the same turn', () {
    const scene = SceneDanger(danger: 1, terrain: 'forest');
    var hits = 0;
    for (var i = 0; i < 4000; i++) {
      final roll = rollEncounter(scene, 'turn-$i', monsters: monsters);
      if (roll.encounter != null) hits++;
    }
    expect(hits / 4000, closeTo(0.4, 0.03));
    final a = rollEncounter(scene, 'turn-7', monsters: monsters);
    final b = rollEncounter(scene, 'turn-7', monsters: monsters);
    expect(sceneDangerText(a), sceneDangerText(b));
  });

  test('a calm scene meets no creature or foe', () {
    final kinds = <EncounterKind>{};
    for (var i = 0; i < 8000; i++) {
      final e = rollEncounter(
        const SceneDanger(danger: -0.4, terrain: 'forest', quietTurns: 10),
        't$i',
        monsters: monsters,
      ).encounter;
      if (e != null) kinds.add(e.kind);
    }
    expect(kinds, contains(EncounterKind.traveller));
    expect(kinds, isNot(contains(EncounterKind.creature)));
    expect(kinds, isNot(contains(EncounterKind.foes)));
  });

  test('creatures fit the terrain and the level, at every level', () {
    for (final terrain in sceneTerrains) {
      for (var level = 1; level <= 20; level++) {
        for (final danger in [0.0, 0.5, 1.0]) {
          final fit = fittingMonsters(
            monsters,
            terrain: terrain,
            danger: danger,
            level: level,
          );
          expect(fit, isNotEmpty, reason: '$terrain $level $danger');
          for (final m in fit) {
            expect(m.terrains, contains(terrain));
            expect(m.challenge, lessThanOrEqualTo(maxChallenge(danger, level)));
          }
        }
      }
    }
    expect(
      fittingMonsters(monsters, terrain: null, danger: 1, level: 5),
      isEmpty,
    );
  });

  test('a group is drawn, and is no harder than one creature may be', () {
    const scene = SceneDanger(danger: 0.5, terrain: 'forest');
    final most = maxChallenge(0.5, 3);
    final counts = <int>{};
    for (var i = 0; i < 8000; i++) {
      final roll = rollEncounter(scene, 't$i', monsters: monsters, level: 3);
      final e = roll.encounter;
      final monster = e?.monster;
      if (e == null || monster == null) continue;
      counts.add(e.count);
      expect(e.count * monster.challenge, lessThanOrEqualTo(most));
      expect(
        sceneDangerText(roll),
        contains(e.count == 1 ? 'is exactly 1 ' : 'are exactly ${e.count} '),
      );
    }
    expect(counts, containsAll([1, 2, 3, 4]));
    expect(counts.every((n) => n <= maxGroupSize), isTrue);
  });

  test('a party\'s budget adds each companion\'s share (#1130)', () {
    // Alone, the XP of the hardest creature today's limit allows.
    expect(encounterBudget(0, 1, const []), 50);
    expect(encounterBudget(1, 3, const []), 200);
    expect(encounterBudget(1, 5, const []), 450);
    // Low below 0.5, moderate from there, high at 1.
    expect(companionBudget(0.4, 5), 500);
    expect(companionBudget(0.5, 5), 750);
    expect(companionBudget(0.8, 5), 750);
    expect(companionBudget(1, 5), 1100);
    expect(companionBudget(1, 30), 22000);
    expect(encounterBudget(0, 1, const [1, 1, 1]), 200);
    expect(encounterBudget(1, 3, const [3, 3, 3]), 1400);
    expect(encounterBudget(1, 5, const [5, 5, 5]), 3750);
  });

  test('a party meets more than a lone character, within its budget', () {
    for (final terrain in sceneTerrains) {
      for (final level in [1, 3, 5, 11, 20]) {
        for (final danger in [0.0, 0.6, 1.0]) {
          final scene = SceneDanger(danger: danger, terrain: terrain);
          final party = [level, level, level];
          final budget = encounterBudget(danger, level, party);
          var alone = 0, together = 0;
          for (var i = 0; i < 150; i++) {
            int worth(List<int> companions) {
              final e = rollEncounter(
                scene,
                't$i',
                monsters: monsters,
                level: level,
                companions: companions,
                requested: true,
              ).encounter!;
              final monster = e.monster!;
              if (companions.isNotEmpty) {
                expect(monster.challenge, lessThanOrEqualTo(level));
              }
              expect(e.count + e.followers, lessThanOrEqualTo(maxGroupSize));
              return e.count * experienceForChallenge(monster.challenge) +
                  e.followers * experienceForChallenge(e.follower?.challenge);
            }

            alone += worth(const []);
            final drawn = worth(party);
            expect(drawn, lessThanOrEqualTo(budget));
            together += drawn;
          }
          expect(
            together,
            greaterThan(alone),
            reason: '$terrain $level $danger',
          );
        }
      }
    }
  });

  test('a requested encounter is a creature, whatever the scene', () {
    for (final scene in [
      null,
      const SceneDanger(danger: -1, terrain: 'forest'),
      const SceneDanger(danger: 0.8, terrain: 'forest', hadEncounter: true),
    ]) {
      final roll = rollEncounter(
        scene,
        't',
        monsters: monsters,
        level: 5,
        requested: true,
      );
      expect(roll.encounter!.kind, EncounterKind.creature);
      expect(roll.encounter!.monster != null, scene != null);
      expect(sceneDangerText(roll), contains('asked for by the player'));
      expect(sceneDangerText(roll), isNot(contains('keep it to a distant')));
    }
  });

  test('a leader brings followers, within the limit for one creature', () {
    final names = {for (final monster in monsters) monster.name};
    expect(names, containsAll(encounterFollowers.keys));
    expect(names, containsAll(encounterFollowers.values));
    SrdMonster named(String name) =>
        monsters.singleWhere((m) => m.name == name);
    final boss = named('Goblin Boss');
    final warrior = named('Goblin Warrior');
    const scene = SceneDanger(danger: 1, terrain: 'forest');
    final seen = <int>{};
    for (var i = 0; i < 200; i++) {
      final encounter = rollEncounter(
        scene,
        'turn-$i',
        monsters: [boss, warrior],
        level: 4,
        requested: true,
      ).encounter!;
      if (encounter.monster!.name != boss.name) continue;
      expect(encounter.count, 1);
      expect(encounter.follower!.name, warrior.name);
      expect(
        boss.challenge + encounter.followers * warrior.challenge,
        lessThanOrEqualTo(maxChallenge(1, 4)),
      );
      seen.add(encounter.followers);
    }
    expect(seen, {1, 2, 3, 4});
  });

  test('the narration and the fight get the leader and the followers', () {
    SrdMonster named(String name) =>
        monsters.singleWhere((m) => m.name == name);
    final encounter = Encounter(
      EncounterKind.creature,
      monster: named('Goblin Boss'),
      follower: named('Goblin Warrior'),
      followers: 2,
    );
    final text = sceneDangerText(EncounterRoll(encounter: encounter));
    expect(text, contains('exactly 1 Goblin Boss'));
    expect(text, contains('leading exactly 2'));
    final fight = fightJoinedBy(null, encounter)!;
    expect(fight.foes, hasLength(3));
    expect(
      fight.foes.where((f) => f.name.startsWith('Goblin Warrior')),
      hasLength(2),
    );
  });

  test('huge creatures and swarms come alone', () {
    for (final m in monsters) {
      if (m.size == 'huge' || m.name.startsWith('Swarm of ')) {
        expect(groupLimit(m, 100), 1, reason: m.name);
      }
    }
  });

  test('the bundled list names known terrains and no harmless creature', () {
    expect(monsters.length, greaterThan(200));
    for (final m in monsters) {
      expect(m.challenge, greaterThan(0), reason: m.name);
      expect(sceneTerrains, containsAll(m.terrains), reason: m.name);
    }
  });

  test('the grid gives the danger, and a bad answer keeps the old one', () {
    final answer = readSceneScore(
      '</think> {"place": "Enemy", "threat": "close", "terrain": "moonbase"}',
    )!;
    expect((answer.danger, answer.terrain), (1.0, null));
    expect(readSceneScore('{"place": "enemy"}'), isNull);
    expect(readSceneScore('{"place": "moon", "threat": "none"}'), isNull);
    expect(readSceneScore('calm'), isNull);
    final long = sceneScoreMessages(
      playerInput: 'Wait.',
      narration: 'a' * 5000,
    );
    expect(long.last.content.length, lessThan(sceneScorePassageLimit + 40));
    // Only a refuge, or a guarded place nobody is after, is safe.
    expect(
      [
        for (final MapEntry(key: place, value: row) in sceneDangerGrid.entries)
          for (final MapEntry(key: threat, value: danger) in row.entries)
            if (danger <= safeDanger) '$place $threat',
      ],
      ['refuge none', 'refuge sought', 'guarded none'],
    );

    final stored = sceneDangerAfter(
      const EncounterRoll(scene: SceneDanger(danger: 1, terrain: 'forest'))
          .scored(answer),
    )!;
    expect((stored['danger'], stored['place']), (1.0, 'enemy'));
    expect(sceneDangerAfter(const EncounterRoll()), isNull);
  });
}
