// What conditions do beyond their names (#1123).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const env = EngineEnv();

MechanicalResult apply(List<String> conditions, Map<String, dynamic> change) =>
    applyMechanicalProposals(
      Turn.validate({
        'campaign_id': 'c',
        'player_input': '-',
        'narration': '-',
        'proposed_updates': [
          {
            'type': mechanicalChangeProposal,
            'payload': {'character': 'player', ...change},
            'source': 'model',
            'reason': 'the story',
          },
        ],
      }, env),
      {
        'player': MechanicalCharacter(
          characterId: 'ari',
          name: 'Ari',
          state: MechanicalState.validate({
            'hit_points_current': 20,
            'hit_points_maximum': 20,
            'conditions': conditions,
          }, env),
        ),
      },
      env: env,
    );

MechanicalState after(MechanicalResult result) =>
    result.characters['player']!.state;

void main() {
  test('the petrified take half damage and are not poisoned', () {
    final hit = apply(['petrified'], {'change': 'damage', 'amount': 9});
    expect(after(hit).hitPointsCurrent, 16);
    final poison = apply(
      ['petrified'],
      {'change': 'condition_added', 'condition': 'poisoned'},
    );
    expect(after(poison).conditions, ['petrified']);
    expect(poison.rejected.single.problem, contains('immune'));
  });

  test('the sixth level of exhaustion kills', () {
    final fifth = apply(const [], {
      'change': 'condition_added',
      'condition': 'exhaustion 5',
    });
    expect(isDead(after(fifth)), isFalse);
    final sixth = apply(const [], {
      'change': 'condition_added',
      'condition': 'exhaustion 6',
    });
    expect(isDead(after(sixth)), isTrue);
  });

  test('restrained has disadvantage on Dexterity saves only', () {
    CheckAdvantage save(String ability) => checkAdvantage(
      kind: CheckKind.savingThrow,
      ability: ability,
      stats: CheckStats.of(
        MechanicalState.validate({
          'conditions': ['restrained'],
        }, env),
      ),
    );
    expect(save('dexterity').sources, hasLength(1));
    expect(save('strength').sources, isEmpty);
  });
}
