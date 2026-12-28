// A rest follows the SRD's limits (#1125): none during a fight, a long rest
// once a day, and none at 0 hit points.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const _env = EngineEnv();

void main() {
  MechanicalCharacter ari({int hitPoints = 5, int? rested}) =>
      MechanicalCharacter(
        characterId: 'ari',
        name: 'Ari',
        state: MechanicalState.validate({
          'hit_points_current': hitPoints,
          'hit_points_maximum': 20,
          'resources': {'second_wind': 2},
          'resources_spent': {'second_wind': 2},
          'long_rest_ended': ?rested,
        }, _env),
      );

  MechanicalResult rest(
    MechanicalCharacter who, {
    List<String> changes = const [longRestChange],
    bool inFight = false,
    int? clock = 10000,
  }) => applyMechanicalProposals(
    Turn.validate({
      'campaign_id': 'c',
      'player_input': 'x',
      'narration': 'y',
      'proposed_updates': [
        for (final change in changes)
          {
            'type': mechanicalChangeProposal,
            'payload': {
              'character': 'player',
              'change': change,
              if (change == shortRestChange) 'amount': 0,
            },
            'reason': 'r',
            'source': 'model',
          },
      ],
    }, _env),
    {MechanicalTarget.player: who},
    env: _env,
    inFight: inFight,
    clock: clock,
  );

  MechanicalState after(MechanicalResult result) =>
      result.characters[MechanicalTarget.player]!.state;

  test('nobody rests during a fight', () {
    for (final change in [shortRestChange, longRestChange]) {
      final result = rest(ari(), changes: [change], inFight: true);
      expect(result.rejected.single.problem, 'nobody can rest during a fight');
      expect(after(result).hitPointsCurrent, 5);
      expect(after(result).resourcesSpent['second_wind'], 2);
    }
  });

  test('a long rest is remembered, and the next waits 16 hours', () {
    final first = rest(ari());
    expect(after(first).hitPointsCurrent, 20);
    expect(after(first).longRestEnded, 10000 + 8 * 60);
    final ended = after(first).longRestEnded!;
    final soon = rest(ari(rested: ended), clock: ended + 16 * 60 - 1);
    expect(
      soon.rejected.single.problem,
      'a long rest was finished less than 16 hours ago',
    );
    expect(after(soon).hitPointsCurrent, 5);
    final later = rest(ari(rested: ended), clock: ended + 16 * 60);
    expect(later.rejected, isEmpty);
    expect(after(later).hitPointsCurrent, 20);
  });

  test('a long rest said twice in one turn is one rest', () {
    final result = rest(ari(), changes: [longRestChange, longRestChange]);
    expect(result.rejected, isEmpty);
    expect(result.appliedIds, hasLength(1));
  });

  test('a short rest is not held to once a day, and restores', () {
    final result = rest(ari(rested: 10000), changes: [shortRestChange]);
    expect(result.rejected, isEmpty);
    expect(after(result).resourcesSpent['second_wind'], 1);
  });

  test('a short rest needs a hit point to start', () {
    final result = rest(ari(hitPoints: 0), changes: [shortRestChange]);
    expect(result.rejected.single.problem, 'the character is at 0 hit points');
    expect(after(result).resourcesSpent['second_wind'], 2);
  });
}
