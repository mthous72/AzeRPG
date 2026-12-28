// Temporary hit points are lost first, never add up and end on a long rest
// (#1133), and False Life gives them.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

const _env = EngineEnv();

void main() {
  final rules = srd.loadSrdRules();

  MechanicalState state({int current = 10, int temporary = 0}) =>
      MechanicalState.validate({
        'hit_points_current': current,
        'hit_points_maximum': 20,
        if (temporary > 0) 'temporary_hit_points': temporary,
        'resources': {'spell_slots_1': 2, 'spell_slots_2': 1},
      }, _env);

  MechanicalResult apply(
    MechanicalState before,
    Map<String, dynamic> payload, {
    int dose = 9,
  }) {
    final wizard = FighterSheet(
      sheet: srd.sheet(cls: 'wizard', spells: [srd.spell('false-life')]),
    );
    return applyMechanicalProposals(
      Turn.validate({
        'campaign_id': 'c',
        'player_input': 'x',
        'narration': 'y',
        'proposed_updates': [
          {
            'type': mechanicalChangeProposal,
            'payload': {'character': 'player', ...payload},
            'reason': 'r',
            'source': 'model',
          },
        ],
      }, _env),
      {
        MechanicalTarget.player: MechanicalCharacter(
          characterId: 'ari',
          name: 'Ari',
          sheet: 'a sheet',
          state: before,
        ),
      },
      env: _env,
      harm: RolledHarm(
        roll: (severity, index) => dose,
        heal: (using, from, caster, index, {paidLevel, size, missing = 0}) => (
          amount: dose,
          cost: caster == null
              ? HealingCost.none
              : healingCost(using, caster, wizard),
        ),
      ),
    );
  }

  MechanicalState after(MechanicalResult result) =>
      result.characters[MechanicalTarget.player]!.state;

  Map<String, dynamic> damage(int amount) => {
    'change': 'damage',
    'severity': 'minor',
  };

  const falseLife = {'change': 'healing', 'with': 'False Life', 'by': 'player'};

  group('damage', () {
    test('takes temporary hit points first', () {
      final result = apply(state(temporary: 5), damage(7), dose: 7);
      expect(after(result).temporaryHitPoints, 0);
      expect(after(result).hitPointsCurrent, 8);
      expect(
        result.outcomes.single.summary,
        'Ari takes 7 damage, 5 of it on temporary hit points '
        '(8/20 hit points).',
      );
    });

    test('that they cover leaves the hit points alone', () {
      final result = apply(state(temporary: 5), damage(3), dose: 3);
      expect(after(result).temporaryHitPoints, 2);
      expect(after(result).hitPointsCurrent, 10);
      expect(
        result.outcomes.single.summary,
        'Ari takes 3 damage, all on temporary hit points (2 left).',
      );
    });
  });

  group('False Life', () {
    test('gives them and spends a slot, healing nothing', () {
      final result = apply(state(), falseLife);
      expect(after(result).temporaryHitPoints, 9);
      expect(after(result).hitPointsCurrent, 10);
      expect(after(result).remainingResources['spell_slots_1'], 1);
      expect(
        result.outcomes.map((o) => o.summary),
        contains('Ari has 9 temporary hit points.'),
      );
    });

    test('does not add to those held', () {
      final result = apply(state(temporary: 12), falseLife);
      expect(after(result).temporaryHitPoints, 12);
    });

    test('rolls 2d4 + 4, and 5 more a slot level higher', () {
      for (var seed = 0; seed < 30; seed++) {
        final first = rollHealing('False Life', seed: seed, rules: rules);
        final second = rollHealing(
          'False Life',
          seed: seed,
          rules: rules,
          slotLevel: 2,
        );
        expect(first, inInclusiveRange(6, 12));
        expect(second, first + 5);
      }
    });
  });

  test('a long rest ends them, and a short one does not', () {
    final held = state(temporary: 5);
    expect(
      shortRest(held, hitDice: 0, seed: 1, env: _env).state.temporaryHitPoints,
      5,
    );
    expect(longRest(held, env: _env).temporaryHitPoints, 0);
  });

  test('a state without them is stored as before', () {
    expect(state().json.containsKey('temporary_hit_points'), isFalse);
    final spent = apply(state(temporary: 3), damage(3), dose: 3);
    expect(after(spent).json.containsKey('temporary_hit_points'), isFalse);
  });
}
