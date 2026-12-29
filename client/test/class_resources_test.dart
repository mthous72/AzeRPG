// Limited-use class features are counted from the sheet and come back on
// the right rest (#1133); Second Wind spends one (#1124).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

const _env = EngineEnv();

void main() {
  final rules = srd.loadSrdRules();

  Map<String, int> counts(String cls, int level) => classResourcesOf(
    srd.sheet(
      cls: cls,
      level: level,
      subclass: level < 3 ? null : rules.classNamed(cls)!.subclass.key,
    ),
  );

  MechanicalState stateOf(
    CharacterSheet sheet, [
    Map<String, dynamic> existing = const {},
  ]) => MechanicalState.validate(
    sheetMechanical(deriveSheet(sheet, rules), existing),
    _env,
  );

  MechanicalState spent(CharacterSheet sheet, Map<String, int> used) {
    var state = stateOf(sheet);
    for (final MapEntry(:key, :value) in used.entries) {
      state = spendResource(state, key, value);
    }
    return state;
  }

  MechanicalState rested(MechanicalState state) =>
      shortRest(state, hitDice: 0, seed: 1, env: _env).state;

  group('counts, per the SRD 5.2.1 class tables', () {
    test('each feature at its levels', () {
      List<int?> at(String cls, String key, List<int> levels) => [
        for (final level in levels) counts(cls, level)[key],
      ];
      expect(at('barbarian', rageResource, [1, 2, 3, 6, 12, 17, 20]), [
        2,
        2,
        3,
        4,
        5,
        6,
        6,
      ]);
      expect(at('cleric', channelDivinityResource, [1, 2, 5, 6, 18]), [
        null,
        2,
        2,
        3,
        4,
      ]);
      expect(at('druid', wildShapeResource, [1, 2, 6, 17]), [null, 2, 3, 4]);
      expect(at('fighter', secondWindResource, [1, 3, 4, 10]), [2, 2, 3, 4]);
      expect(at('fighter', actionSurgeResource, [1, 2, 17]), [null, 1, 2]);
      expect(at('monk', focusPointsResource, [1, 2, 11]), [null, 2, 11]);
      expect(at('paladin', layOnHandsResource, [1, 4]), [5, 20]);
      expect(at('paladin', channelDivinityResource, [2, 3, 11]), [null, 2, 3]);
      expect(at('sorcerer', sorceryPointsResource, [1, 2, 9]), [null, 2, 9]);
      expect(counts('wizard', 20), {arcaneRecoveryResource: 1});
    });

    test('Channel Divinity from two classes is the larger count', () {
      final both = srd.sheet(cls: 'cleric').withClasses([
        (
          classKey: 'cleric',
          subclass: rules.classNamed('cleric')!.subclass.key,
          level: 6,
        ),
        (
          classKey: 'paladin',
          subclass: rules.classNamed('paladin')!.subclass.key,
          level: 3,
        ),
      ]);
      expect(classResourcesOf(both)[channelDivinityResource], 3);
    });

    test('a sheet writes them, over one typed by hand', () {
      final state = stateOf(srd.sheet(level: 2), {
        'resources': {'Second Wind': 1, 'luck': 1},
      });
      expect(state.resources, {
        'luck': 1,
        secondWindResource: 2,
        actionSurgeResource: 1,
      });
    });
  });

  group('rests', () {
    test('a short rest restores Action Surge', () {
      final state = spent(srd.sheet(level: 2), {actionSurgeResource: 1});
      expect(rested(state).remainingResources[actionSurgeResource], 1);
    });

    test('a short rest gives back one use of Second Wind', () {
      final state = spent(srd.sheet(level: 2), {secondWindResource: 2});
      expect(rested(state).remainingResources[secondWindResource], 1);
    });

    test('Lay on Hands waits for a long rest', () {
      final state = spent(srd.sheet(cls: 'paladin', level: 2), {
        layOnHandsResource: 5,
      });
      expect(rested(state).remainingResources[layOnHandsResource], 5);
      expect(longRest(state, env: _env).resourcesSpent, isEmpty);
    });
  });

  group('Second Wind in play', () {
    const heal = {
      'character': 'player',
      'change': 'healing',
      'with': 'Second Wind',
      'by': 'player',
    };

    MechanicalResult apply(
      MechanicalState state,
      List<Map<String, dynamic>> updates,
    ) {
      final fighter = FighterSheet(sheet: srd.sheet(level: 2));
      return applyMechanicalProposals(
        Turn.validate({
          'campaign_id': 'c',
          'player_input': 'x',
          'narration': 'y',
          'proposed_updates': [
            for (final payload in updates)
              {
                'type': mechanicalChangeProposal,
                'payload': payload,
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
            state: state,
          ),
        },
        env: _env,
        harm: RolledHarm(
          roll: (severity, index) => 1,
          heal: (using, from, caster, index, {paidLevel, size, missing = 0}) {
            final cost = caster == null
                ? HealingCost.none
                : healingCost(using, caster, fighter);
            return (amount: 3, cost: cost);
          },
        ),
      );
    }

    MechanicalState hurt(MechanicalState state) =>
        state.copyWith({'hit_points_current': 1});

    MechanicalState after(MechanicalResult result) =>
        result.characters[MechanicalTarget.player]!.state;

    test('spends a use, once though the model also spends it', () {
      final result = apply(hurt(stateOf(srd.sheet(level: 2))), [
        {
          'character': 'player',
          'change': resourceSpentChange,
          'resource': 'Second Wind',
          'amount': 1,
        },
        heal,
      ]);
      expect(after(result).remainingResources[secondWindResource], 1);
      expect(
        result.outcomes.map((o) => o.summary),
        contains('Ari uses second wind (1 of 2 left).'),
      );
    });

    test('is refused with no use left', () {
      final empty = spent(srd.sheet(level: 2), {secondWindResource: 2});
      final result = apply(hurt(empty), [heal]);
      expect(result.rejected.single.problem, 'no use of Second Wind is left');
      expect(after(result).hitPointsCurrent, 1);
    });

    test('a card with no count saved heals as before', () {
      final old = MechanicalState.validate({
        'hit_points_current': 1,
        'hit_points_maximum': 20,
      }, _env);
      final result = apply(old, [heal]);
      expect(result.rejected, isEmpty);
      expect(after(result).hitPointsCurrent, 4);
    });
  });
}
