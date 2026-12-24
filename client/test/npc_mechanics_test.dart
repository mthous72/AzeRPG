// NPC actors in the mechanics engine (#846, phase 1 of #784): a game master
// story has no player character, so the character map has no "player" key and
// every NPC follows the dying rules (`npcsDie`). Player stories are unchanged.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

MechanicalState state({
  int current = 10,
  int maximum = 10,
  List<String> conditions = const [],
  Map<String, int>? resources,
  int? successes,
  int? failures,
}) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': maximum,
  'conditions': conditions,
  'resources': ?resources,
  'death_save_successes': ?successes,
  'death_save_failures': ?failures,
});

Map<String, dynamic> change(
  String character,
  String type, {
  int? amount,
  String? condition,
  String? resource,
}) => {
  'type': 'mechanical_change',
  'updates': {
    'character': character,
    'change': type,
    'amount': ?amount,
    'condition': ?condition,
    'resource': ?resource,
  },
  'reason': 'The story says so.',
};

Turn turnWith(List<Map<String, dynamic>> proposals) => Turn.validate({
  'campaign_id': 'c',
  'player_input': 'wait',
  'narration': 'Time passes.',
  'proposed_updates': proposals,
});

MechanicalCharacter npc(String name, MechanicalState state) =>
    MechanicalCharacter(characterId: 'id-$name', name: name, state: state);

/// A game master story's characters: no "player" key.
Map<String, MechanicalCharacter> cast({
  MechanicalState? teo,
  MechanicalState? mara,
}) => {'Teo': npc('Teo', teo ?? state()), 'Mara': npc('Mara', mara ?? state())};

MechanicalResult apply(
  List<Map<String, dynamic>> proposals,
  Map<String, MechanicalCharacter> characters, {
  bool npcsDie = true,
  bool experience = false,
}) => applyMechanicalProposals(
  turnWith(proposals),
  characters,
  npcsDie: npcsDie,
  experience: experience,
);

MechanicalState teo(MechanicalResult result) => result.characters['Teo']!.state;
MechanicalState mara(MechanicalResult result) =>
    result.characters['Mara']!.state;

void main() {
  group('with no player in the map', () {
    test('damage, healing and a condition apply by name', () {
      final result = apply([
        change('Mara', 'damage', amount: 4),
        change('teo', 'condition_added', condition: 'poisoned'),
      ], cast());
      expect(result.rejected, isEmpty);
      expect(mara(result).hitPointsCurrent, 6);
      expect(teo(result).conditions, ['poisoned']);
      expect(result.changed, {'Mara', 'Teo'});
      final healed = apply([
        change(' MARA ', 'healing', amount: 3),
      ], cast(mara: state(current: 5)));
      expect(mara(healed).hitPointsCurrent, 8);
    });

    test('the "player" target names no character', () {
      final result = apply([change('player', 'damage', amount: 2)], cast());
      expect(result.rejected.single.problem, contains('no character'));
      expect(result.changed, isEmpty);
    });

    test('xp_gained is rejected, with and without experience', () {
      for (final experience in [false, true]) {
        final result = apply(
          [
            {
              'type': 'mechanical_change',
              'updates': {'change': 'xp_gained', 'amount': 50},
              'reason': 'A win.',
            },
          ],
          cast(),
          experience: experience,
        );
        expect(result.rejected, hasLength(1), reason: '$experience');
        expect(result.changed, isEmpty);
      }
    });

    test('a fall to 0 starts death saves', () {
      final result = apply([change('Mara', 'damage', amount: 10)], cast());
      expect(mara(result).hitPointsCurrent, 0);
      expect(mara(result).conditions, contains('unconscious'));
      expect(
        (mara(result).deathSaveSuccesses, mara(result).deathSaveFailures),
        (0, 0),
      );
      expect(isDying(mara(result)), isTrue);
      expect(result.outcomes.single.summary, contains('dying'));
    });

    test('damage at 0 adds a death save failure', () {
      final down = state(
        current: 0,
        conditions: ['unconscious'],
        successes: 0,
        failures: 1,
      );
      final result = apply([
        change('Mara', 'damage', amount: 3),
      ], cast(mara: down));
      expect(mara(result).deathSaveFailures, 2);
      expect(result.outcomes.single.summary, contains('failed death save'));
    });

    test('massive damage at 0 kills, and so does a fall by it', () {
      final down = state(
        current: 0,
        conditions: ['unconscious'],
        successes: 0,
        failures: 0,
      );
      final atZero = apply([
        change('Mara', 'damage', amount: 10),
      ], cast(mara: down));
      expect(isDead(mara(atZero)), isTrue);
      final fall = apply([change('Teo', 'damage', amount: 25)], cast());
      expect(isDead(teo(fall)), isTrue);
      expect(fall.outcomes.single.summary, contains('dies'));
    });

    test('stable stops the saves; only a dying NPC can be stabilized', () {
      final down = state(
        current: 0,
        conditions: ['unconscious'],
        successes: 1,
        failures: 1,
      );
      final result = apply([
        change('Mara', 'condition_added', condition: 'stable'),
        change('Teo', 'condition_added', condition: 'stable'),
      ], cast(mara: down));
      expect(mara(result).conditions, contains('stable'));
      expect(isDying(mara(result)), isFalse);
      expect(mara(result).deathSaveFailures, isNull);
      expect(teo(result).conditions, isNot(contains('stable')));
    });

    test('healing a dying NPC wakes them and clears the saves', () {
      final down = state(
        current: 0,
        conditions: ['unconscious'],
        successes: 0,
        failures: 2,
      );
      final result = apply([
        change('Mara', 'healing', amount: 4),
      ], cast(mara: down));
      expect(mara(result).hitPointsCurrent, 4);
      expect(mara(result).conditions, isEmpty);
      expect(mara(result).deathSaveFailures, isNull);
    });

    test('the dead stay dead', () {
      final dead = state(current: 0, conditions: ['unconscious', 'dead']);
      final result = apply([
        change('Mara', 'healing', amount: 5),
        change('Mara', 'condition_removed', condition: 'dead'),
      ], cast(mara: dead));
      expect(result.rejected, hasLength(2));
      expect(mara(result).hitPointsCurrent, 0);
    });

    test('no condition is removed from the dead (#857)', () {
      final dead = state(current: 0, conditions: ['unconscious', 'dead']);
      final result = apply([
        change('Mara', 'condition_removed', condition: 'unconscious'),
      ], cast(mara: dead));
      expect(result.rejected, hasLength(1));
      expect(result.changed, isEmpty);
      expect(mara(result).conditions, ['unconscious', 'dead']);
    });

    test('a living unconscious NPC can still be woken (#857)', () {
      final down = state(current: 0, conditions: ['unconscious']);
      final result = apply([
        change('Mara', 'condition_removed', condition: 'unconscious'),
      ], cast(mara: down));
      expect(result.rejected, isEmpty);
      expect(mara(result).conditions, isNot(contains('unconscious')));
    });

    test('rests and resources go by NPC name', () {
      final caster = state(
        current: 4,
        maximum: 10,
        resources: {'arcane_ward': 3},
      );
      final spent = apply([
        change('Mara', 'resource_spent', amount: 2, resource: 'arcane_ward'),
      ], cast(mara: caster));
      expect(spent.rejected, isEmpty);
      expect(mara(spent).resourcesSpent, {'arcane_ward': 2});
      final rested = apply(
        [
          {
            'type': 'mechanical_change',
            'updates': {'character': 'Mara', 'change': 'long_rest'},
            'reason': 'The party camps.',
          },
        ],
        {
          ...cast(),
          'Mara': spent.characters['Mara']!.withState(
            spent.characters['Mara']!.state,
          ),
        },
      );
      expect(mara(rested).hitPointsCurrent, 10);
      expect(mara(rested).resourcesSpent, isEmpty);
    });

    test('a long rest at 0 hit points stays rejected', () {
      final down = state(
        current: 0,
        conditions: ['unconscious'],
        successes: 0,
        failures: 0,
      );
      final result = apply([
        {
          'type': 'mechanical_change',
          'updates': {'character': 'Mara', 'change': 'long_rest'},
          'reason': 'Camp.',
        },
      ], cast(mara: down));
      expect(result.rejected.single.problem, contains('0 hit points'));
    });
  });

  group('a player story is unchanged', () {
    Map<String, MechanicalCharacter> withPlayer(MechanicalState primary) => {
      MechanicalTarget.player: npc('Ari', state()),
      MechanicalTarget.npc: npc('Edrin', primary),
    };

    test('a primary NPC at 0 is unconscious until healed', () {
      final result = apply(
        [change('npc', 'damage', amount: 10)],
        withPlayer(state()),
        npcsDie: false,
      );
      final edrin = result.characters[MechanicalTarget.npc]!.state;
      expect(edrin.hitPointsCurrent, 0);
      expect(edrin.conditions, ['unconscious']);
      expect(edrin.deathSaveFailures, isNull);
      expect(isDead(edrin), isFalse);
    });

    test('the player still falls dying', () {
      final result = apply(
        [change('player', 'damage', amount: 10)],
        withPlayer(state()),
        npcsDie: false,
      );
      expect(
        result.characters[MechanicalTarget.player]!.state.deathSaveFailures,
        0,
      );
    });

    test('dyingTargets', () {
      final map = withPlayer(state());
      expect(dyingTargets(map, npcsDie: false), {MechanicalTarget.player});
      expect(dyingTargets(map, npcsDie: true), {
        MechanicalTarget.player,
        MechanicalTarget.npc,
      });
      expect(dyingTargets(cast(), npcsDie: false), isEmpty);
    });
  });

  group('the mechanics text', () {
    test('the text of a player story, byte for byte', () {
      final text = mechanicsInstructions(
        player: npc('Ari', state()),
        npc: npc('Edrin', state(current: 8, maximum: 8)),
      );
      expect(
        text,
        'Current state, kept by the engine:\n'
        '- Ari (the player character): 10 of 10 hit points; no conditions\n'
        '- Edrin (the NPC): 8 of 8 hit points; no conditions\n'
        'When this turn\'s narration hurts, heals or changes the condition of either of them, add one proposal for each change:\n'
        '{"type": "mechanical_change", "updates": {"character": "player" or "npc", "change": "<change>", "severity": "<severity>", "with": "<source>", "by": "<name>", "condition": "<condition>"}, "reason": "<what happened>"}\n'
        '"change" is "damage" with "severity", "healing" with "with" and "by", or "condition_added" or "condition_removed" with "condition".\n'
        '$conditionInstruction\n'
        '$rolledHarmInstruction\n'
        'Only propose damage or healing for a character whose hit points are recorded. A character at 0 hit points is unconscious until healed.\n'
        'Never state a number of hit points in the narration that the engine has not given; propose the change and let the engine apply it.',
      );
    });

    test('the instruction lists the conditions table, and keeps free text '
        'legal (#918)', () {
      for (final text in [
        conditionInstruction,
        mechanicsInstructions(
          player: npc('Ari', state()),
          npc: npc('Edrin', state(current: 8, maximum: 8)),
        ),
        // A game master story has its own text, with the same list.
        mechanicsInstructions(
          player: null,
          npc: npc('Edrin', state(current: 8, maximum: 8)),
        ),
      ]) {
        for (final rule in srdConditions) {
          expect(text, contains(rule.key), reason: rule.key);
        }
        expect(text, contains('"stable", "dead"'));
        expect(text, contains('changes no checks'));
      }
      // Generated from the table: nothing else is listed as a condition.
      final listed = RegExp(r'lower case: ([a-z, ]+) \(')
          .firstMatch(conditionInstruction)!
          .group(1)!
          .split(', ');
      expect(listed, [for (final rule in srdConditions) rule.key]);
    });

    test('the player death save text is untouched', () {
      expect(
        deathSaveInstruction,
        startsWith(
          'The player character at 0 hit points is dying: the engine rolls '
          'their death saves each turn',
        ),
      );
      final text = mechanicsInstructions(
        player: npc('Ari', state(current: 0, conditions: ['unconscious'])),
        npc: null,
      );
      expect(text, endsWith('\n$deathSaveInstruction'));
    });

    test('with no player it lists the cast by name', () {
      final text = mechanicsInstructions(
        player: null,
        npc: npc('Teo', state()),
        others: [npc('Mara', state(current: 6))],
      );
      expect(text, contains('- Teo (an NPC): 10 of 10 hit points'));
      expect(text, contains('- Mara (an NPC): 6 of 10 hit points'));
      expect(text.indexOf('Teo'), lessThan(text.indexOf('Mara')));
      expect(text, contains('"<the name of a character above>"'));
      expect(text, contains('either of them'));
      expect(text, isNot(contains('player')));
      expect(text, isNot(contains('"npc"')));
      expect(text, isNot(contains('xp_gained')));
      expect(text, isNot(contains(deathSaveInstruction)));
    });

    test('with no player a dying character gets the game master text', () {
      final text = mechanicsInstructions(
        player: null,
        npc: npc('Teo', state(current: 0, conditions: ['unconscious'])),
        others: [npc('Mara', state()), npc('Joss', state())],
        experience: true,
      );
      expect(text, contains('any of them'));
      expect(text, endsWith('\n$gameMasterDeathSaveInstruction'));
      expect(
        gameMasterDeathSaveInstruction,
        startsWith('A character at 0 hit points is dying:'),
      );
      expect(text, isNot(contains('player')));
      expect(text, isNot(contains('XP')));
    });
  });

  group('continuity warnings for watched NPCs', () {
    ContinuityResult warn(
      Map<String, MechanicalCharacter> before,
      List<Map<String, dynamic>> proposals,
    ) {
      final turn = turnWith(proposals);
      final result = applyMechanicalProposals(turn, before, npcsDie: true);
      return continuityWarnings(
        turn,
        mechanics: result,
        watched: before.values.toList(),
      );
    }

    test('a fall to 0 warns once, naming the NPC', () {
      final result = warn(cast(), [change('Mara', 'damage', amount: 10)]);
      expect(result.warnings.map((w) => w.message), [
        'Mara is at 0 hit points and dying.',
      ]);
    });

    test('a death warns of the death alone', () {
      final result = warn(cast(), [change('Teo', 'damage', amount: 30)]);
      expect(result.warnings.map((w) => w.message), ['Teo has died.']);
    });

    test('an NPC who stays well, or is already down, warns of nothing', () {
      expect(
        warn(cast(), [change('Mara', 'damage', amount: 2)]).warnings,
        isEmpty,
      );
      final down = state(
        current: 0,
        conditions: ['unconscious'],
        successes: 0,
        failures: 0,
      );
      expect(
        warn(cast(mara: down), [change('Mara', 'damage', amount: 2)]).warnings,
        isEmpty,
      );
    });

    test('with nobody watched there is no warning, as today', () {
      final turn = turnWith([change('Mara', 'damage', amount: 10)]);
      final result = applyMechanicalProposals(turn, cast(), npcsDie: true);
      expect(continuityWarnings(turn, mechanics: result).warnings, isEmpty);
    });
  });
}
