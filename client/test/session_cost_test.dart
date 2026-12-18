import 'package:azerpg_client/services/conversation/session_cost.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('starts at nothing spent', () {
    expect(const SessionCost().summary, 'Session cost: \$0.00 so far');
  });

  test('adds up requests, tokens and cost, keeping the latest model', () {
    final cost = const SessionCost()
        .add(
          const TurnUsage(
            model: 'a/one',
            promptTokens: 900,
            completionTokens: 30,
            cost: 0.0011,
          ),
        )
        .add(
          const TurnUsage(
            model: 'b/two',
            promptTokens: 10000,
            completionTokens: 400,
            cost: 0.0204,
          ),
        );

    expect(cost.requests, 2);
    expect(cost.totalTokens, 11330);
    expect(cost.cost, closeTo(0.0215, 1e-9));
    expect(cost.model, 'b/two');
    expect(
      cost.summary,
      'Session cost ≈ \$0.022 · 2 requests · 11.3k pieces of text',
    );
  });

  test('says how many requests were not priced', () {
    final cost = const SessionCost()
        .add(
          const TurnUsage(
            model: 'm',
            promptTokens: 5,
            completionTokens: 5,
            cost: 0.0001,
          ),
        )
        .add(const TurnUsage(model: 'm', promptTokens: 5, completionTokens: 5));

    expect(cost.cost, closeTo(0.0001, 1e-9));
    expect(cost.hasCost, isTrue);
    expect(
      cost.summary,
      'Session cost ≈ \$0.0001 · 2 requests · 20 pieces of text · 1 not priced',
    );
  });

  test('shows tokens only when the provider reports no cost (#442)', () {
    final cost = const SessionCost()
        .add(const TurnUsage(model: 'm', promptTokens: 5, completionTokens: 5))
        .add(
          const TurnUsage(model: 'm', promptTokens: 900, completionTokens: 90),
        );

    expect(cost.cost, 0);
    expect(cost.hasCost, isFalse);
    expect(cost.summary, 'Session usage · 2 requests · 1.0k pieces of text');
  });

  test('formats small and large amounts', () {
    expect(SessionCost.formatDollars(0.00042), '\$0.0004');
    expect(SessionCost.formatDollars(0.25), '\$0.250');
    expect(SessionCost.formatDollars(3.456), '\$3.46');
    expect(SessionCost.formatTokens(950), '950');
    expect(SessionCost.formatTokens(1250000), '1.3M');
  });
}
