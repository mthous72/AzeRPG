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

  test('a move, or leaving safety for danger, takes the score further', () {
    const road = SceneDanger(danger: 0.3, terrain: 'urban');
    expect(dangerAfterShift(road, -0.5, moved: false), -0.5);
    expect(dangerAfterShift(road, -0.5, moved: true), -0.9);
    expect(dangerAfterShift(road, 0.9, moved: true), 1);
    const safe = SceneDanger(danger: -0.9);
    expect(dangerAfterShift(safe, 0.4, moved: false), 1);
    expect(dangerAfterShift(safe, -0.2, moved: false), -0.2);
    expect(dangerAfterShift(null, 0.4, moved: true), 0.4);
  });

  test('a score said again keeps the one that went further', () {
    const kept = SceneDanger(danger: -0.9, said: -0.5);
    expect(dangerAfterShift(kept, -0.5, moved: false), -0.9);
    expect(dangerAfterShift(kept, -0.5, moved: true), -0.9);
    final read = savedSceneDanger([
      {
        'outcomes': [
          {
            'kind': sceneDangerOutcomeKind,
            'payload': {'danger': -0.9, 'said': -0.5},
          },
        ],
      },
    ])!;
    expect(read.danger, -0.9);
    expect(read.said, -0.5);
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

  test('only a good score is used, and the terrain is kept', () {
    Turn played(List<Map<String, dynamic>> proposals) => Turn.validate({
      'id': 't',
      'campaign_id': 'c',
      'player_input': 'x',
      'narration': 'y',
      'proposed_updates': proposals,
    });
    const roll = EncounterRoll(
      scene: SceneDanger(danger: 0.2, terrain: 'forest'),
    );
    Map<String, dynamic> proposal(Object? danger, [Object? terrain]) => {
      'type': 'scene_danger',
      'updates': {'danger': danger, 'terrain': ?terrain},
    };
    expect(readSceneScore('</think> {"danger": -0.9}'), (
      danger: -0.9,
      terrain: null,
    ));
    expect(readSceneScore('{"danger": 4}'), isNull);
    expect(readSceneScore('calm'), isNull);
    final long = sceneScoreMessages(
      playerInput: 'Wait.',
      narration: 'a' * 5000,
    );
    expect(long.last.content.length, lessThan(sceneScorePassageLimit + 40));

    const before = EncounterRoll(
      scene: SceneDanger(danger: 0.5, terrain: 'forest'),
    );
    expect(sceneScoreDue(played([]), before), isTrue);
    expect(sceneScoreDue(played([proposal(0.5)]), before), isFalse);
    expect(sceneScoreDue(played([proposal(0.5)]), before, moved: true), isTrue);
    expect(sceneScoreDue(played([proposal(-1)]), before, moved: true), isFalse);

    final bad = sceneDangerAfter(played([proposal(4), proposal('high')]), roll);
    expect(bad.payload!['danger'], 0.2);
    expect(bad.appliedIds, isEmpty);
    final good = sceneDangerAfter(played([proposal(-1, 'moonbase')]), roll);
    expect(good.payload!['danger'], -1.0);
    expect(good.payload!['terrain'], 'forest');
    expect(good.appliedIds, hasLength(1));
    expect(sceneDangerAfter(played([]), const EncounterRoll()).payload, isNull);
  });
}
