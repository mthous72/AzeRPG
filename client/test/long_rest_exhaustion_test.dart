// A long rest lowers Exhaustion by one level (#878), per the SRD 5.2.1; a
// short rest changes no condition, and an engine rule can turn it off.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

MechanicalState hero({
  List<String> conditions = const [],
  int current = 20,
  Map<String, int>? spent,
}) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': 20,
  'hit_dice': '2d8',
  'resources': {'arcane_ward': 3},
  'conditions': conditions,
  'resources_spent': ?spent,
});

Turn turnWith(String change) => Turn.validate({
  'id': 'turn-1',
  'campaign_id': 'c',
  'player_input': 'sleep',
  'narration': 'Night falls.',
  'proposed_updates': [
    {
      'type': 'mechanical_change',
      'updates': {'character': 'player', 'change': change},
      'reason': 'The story says so.',
    },
  ],
});

MechanicalResult rest(
  MechanicalState state, {
  String change = longRestChange,
  EngineRules rules = EngineRules.standard,
}) => applyMechanicalProposals(turnWith(change), {
  MechanicalTarget.player: MechanicalCharacter(
    characterId: 'user-c',
    name: 'Ari',
    state: state,
  ),
}, rules: rules);

MechanicalState ari(MechanicalResult result) =>
    result.characters[MechanicalTarget.player]!.state;

void main() {
  group('a long rest lowers exhaustion', () {
    for (var level = 2; level <= 6; level++) {
      test('level $level becomes ${level - 1} and says so', () {
        final result = rest(hero(conditions: ['exhaustion $level']));

        expect(ari(result).conditions, ['exhaustion ${level - 1}']);
        expect(
          result.outcomes.single.summary,
          'Ari takes a long rest. Exhaustion $level down to ${level - 1}.',
        );
        expect(ari(result).auditHistory.map((entry) => entry.changeType), [
          'condition_removed',
          'condition_added',
        ]);
      });
    }

    test('level 1 is removed, and a bare name counts as level 1', () {
      for (final text in ['exhaustion 1', 'exhaustion', 'Exhausted']) {
        final result = rest(hero(conditions: ['poisoned', text]));

        expect(ari(result).conditions, ['poisoned'], reason: text);
        expect(
          result.outcomes.single.summary,
          'Ari takes a long rest. Exhaustion 1 removed.',
        );
      }
    });

    test('the note after the level stays', () {
      final result = rest(hero(conditions: ['exhaustion 3 from the curse']));

      expect(ari(result).conditions, ['exhaustion 2 from the curse']);
    });

    test('with several entries the highest one is lowered', () {
      final result = rest(
        hero(conditions: ['exhaustion 2', 'poisoned', 'exhaustion 4']),
      );

      expect(
        ari(result).conditions,
        unorderedEquals(['exhaustion 2', 'poisoned', 'exhaustion 3']),
      );
      expect(exhaustionLevelOf(ari(result)), 3);
      expect(
        result.outcomes.single.summary,
        'Ari takes a long rest. Exhaustion 4 down to 3.',
      );
    });

    test('a level above 6 counts as 6', () {
      final result = rest(hero(conditions: ['exhaustion 9']));

      expect(ari(result).conditions, ['exhaustion 5']);
    });

    test('is said after what else the rest restored', () {
      final result = rest(
        hero(
          conditions: ['exhaustion 2'],
          current: 5,
          spent: {'arcane_ward': 2},
        ),
      );

      expect(ari(result).conditions, ['exhaustion 1']);
      expect(
        result.outcomes.single.summary,
        'Ari takes a long rest: hit points, hit dice, spell slots and '
        'resources restored. Exhaustion 2 down to 1.',
      );
    });
  });

  group('nothing else changes', () {
    test('a short rest changes no condition', () {
      final result = rest(
        hero(conditions: ['exhaustion 3'], current: 5),
        change: shortRestChange,
      );

      expect(ari(result).conditions, ['exhaustion 3']);
    });

    test('a character with no exhaustion keeps its conditions', () {
      final result = rest(hero(conditions: ['poisoned'], current: 5));

      expect(ari(result).conditions, ['poisoned']);
      expect(result.outcomes.single.summary, isNot(contains('Exhaustion')));
      expect(rest(hero(conditions: ['poisoned'])).outcomes, isEmpty);
    });

    test('the dead and a character at 0 hit points are refused', () {
      expect(
        rest(hero(conditions: ['exhaustion 3', 'unconscious'], current: 0))
            .rejected
            .single
            .problem,
        'the character is at 0 hit points',
      );
      final dead = rest(
        hero(conditions: ['exhaustion 3', 'unconscious', 'dead'], current: 0),
      );
      expect(dead.rejected.single.problem, 'the character is dead');
      expect(ari(dead).conditions, contains('exhaustion 3'));
    });
  });

  group('the engine rule', () {
    const off = EngineRules(exhaustionRecovery: false);

    test('off, a long rest leaves exhaustion alone', () {
      final result = rest(
        hero(conditions: ['exhaustion 3'], current: 5),
        rules: off,
      );

      expect(ari(result).conditions, ['exhaustion 3']);
      expect(ari(result).hitPointsCurrent, 20);
      expect(result.outcomes.single.summary, isNot(contains('Exhaustion')));
    });

    test('off, a rest with only exhaustion to lower changes nothing', () {
      expect(
        rest(hero(conditions: ['exhaustion 3']), rules: off).outcomes,
        isEmpty,
      );
    });

    test('it is on by default and stored only when off', () {
      expect(EngineRules.standard.exhaustionRecovery, isTrue);
      expect(EngineRules.standard.toJson(), isEmpty);
      expect(off.toJson(), {'exhaustion_recovery': false});
      expect(EngineRules.fromJson(off.toJson()), off);
      expect(
        EngineRules.fromJson({'exhaustion_recovery': 'no'}).exhaustionRecovery,
        isTrue,
      );
      expect(off == EngineRules.standard, isFalse);
      expect(off.copyWith(exhaustionRecovery: true), EngineRules.standard);
    });
  });
}
