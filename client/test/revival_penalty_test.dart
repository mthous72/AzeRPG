// Raise Dead's penalty to d20 rolls, which long rests wear off (#1331).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const env = EngineEnv();

MechanicalState state(Map<String, dynamic> more) => MechanicalState.validate({
  'hit_points_current': 5,
  'hit_points_maximum': 10,
  ...more,
}, env);

void main() {
  test('it comes off checks and saves', () {
    final advantage = checkAdvantage(
      kind: CheckKind.savingThrow,
      ability: 'wisdom',
      stats: CheckStats.of(state({'revival_penalty': 4})),
    );
    expect(advantage.penaltyTotal, -4);
  });

  test('each long rest lessens it by 1, to nothing', () {
    var now = state({'revival_penalty': 2});
    now = longRest(now, env: env);
    expect(now.revivalPenalty, 1);
    now = longRest(now, env: env);
    expect(now.json['revival_penalty'], isNull);
  });
}
