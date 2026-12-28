import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fields of the instructions' template that a change may not use (#1253).
const empty = <String, Object?>{
  'severity': null,
  'with': null,
  'by': null,
  'condition': null,
};

MechanicalResult apply(Map<String, Object?> change) => applyMechanicalProposals(
  Turn.validate({
    'campaign_id': 'c',
    'player_input': '-',
    'narration': '-',
    'proposed_updates': [
      {
        'type': 'mechanical_change',
        'payload': {'character': 'player', ...change},
        'reason': 'The seal broke.',
      },
    ],
  }, const EngineEnv()),
  {
    'player': MechanicalCharacter(
      characterId: 'ari',
      name: 'Ari',
      state: MechanicalState.validate({
        'hit_points_current': 5,
        'hit_points_maximum': 9,
        'conditions': ['prone'],
        'resources': {'luck': 2},
      }),
    ),
  },
  harm: RolledHarm(
    roll: (_, _) => 2,
    heal: (_, _, _, _, {paidLevel, size, missing = 0}) =>
        (amount: 1, cost: const HealingCost()),
  ),
);

/// What the player is left with, without the times and IDs a change is given.
Object? kept(MechanicalResult result) {
  Object? strip(Object? value) => switch (value) {
    final Map<Object?, Object?> map => {
      for (final MapEntry(:key, :value) in map.entries)
        if (key != 'id' && !'$key'.endsWith('_id') && !'$key'.endsWith('_at'))
          key: strip(value),
    },
    final List<Object?> list => [for (final item in list) strip(item)],
    _ => value,
  };
  return strip(result.characters['player']!.state.toJson());
}

void main() {
  final changes = <String, Map<String, Object?>>{
    'damage': {'change': 'damage', 'severity': 'minor'},
    'healing': {'change': 'healing', 'with': 'a salve', 'by': 'player'},
    'a condition added': {'change': 'condition_added', 'condition': 'poisoned'},
    'a condition removed': {
      'change': 'condition_removed',
      'condition': 'prone',
    },
    'a short rest': {'change': 'short_rest'},
    'an item': {'change': 'item_gained', 'item': 'rope'},
    'a resource': {'change': 'resource_spent', 'resource': 'luck'},
  };
  for (final MapEntry(key: name, value: change) in changes.entries) {
    test('$name does the same with the rest of the template empty', () {
      final alone = apply(change);
      expect(alone.rejected, isEmpty);
      for (final blank in [null, '', ' ']) {
        final whole = apply({
          for (final key in empty.keys) key: blank,
          ...change,
        });
        expect(whole.rejected.map((one) => one.problem), isEmpty);
        expect(
          whole.outcomes.map((one) => one.summary),
          alone.outcomes.map((one) => one.summary),
        );
        expect(kept(whole), kept(alone));
      }
    });
  }

  test('a condition keeps, whatever caused it', () {
    for (final change in ['a condition added', 'a condition removed']) {
      final result = apply({
        ...changes[change]!,
        'severity': 'serious',
        'with': 'the wax seal',
        'by': 'Poisoned Seal',
      });
      expect(result.rejected, isEmpty);
      expect(result.appliedIds, hasLength(1));
    }
  });

  test('healing needs no severity', () {
    final result = apply({...changes['healing']!, 'severity': 'minor'});
    expect(result.characters['player']!.state.hitPointsCurrent, 6);
  });

  test('a field no change has, or a condition with damage, is refused', () {
    for (final change in [
      {...changes['a condition added']!, 'duration': 'an hour'},
      {...changes['damage']!, 'condition': 'poisoned'},
    ]) {
      final result = apply(change);
      expect(result.appliedIds, isEmpty);
      expect(result.rejected, hasLength(1));
    }
  });
}
