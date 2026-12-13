import '../turns/turn_provider.dart';

/// What the model requests made since the play screen opened have cost, as
/// the provider reported it for the model each one used. A provider that
/// reports no cost (#442) shows tokens only.
class SessionCost {
  const SessionCost({
    this.cost = 0,
    this.requests = 0,
    this.unpriced = 0,
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.cachedTokens = 0,
    this.model,
  });

  /// The total in US dollars of the requests that reported a cost.
  final double cost;

  /// How many requests reported what they used.
  final int requests;

  /// How many of [requests] reported tokens but no cost, so [cost] leaves
  /// them out.
  final int unpriced;

  /// Every prompt token, including [cachedTokens].
  final int promptTokens;
  final int completionTokens;

  /// How many of [promptTokens] were read from the provider's cache, at a
  /// lower price (#532).
  final int cachedTokens;

  /// The model the latest request asked for, or null before any.
  final String? model;

  int get totalTokens => promptTokens + completionTokens;

  /// Whether any request reported a cost, or none has been made yet. When
  /// every request came back unpriced, [summary] shows tokens only.
  bool get hasCost => requests == 0 || unpriced < requests;

  SessionCost add(TurnUsage usage) => SessionCost(
        cost: cost + (usage.cost ?? 0),
        requests: requests + 1,
        unpriced: unpriced + (usage.cost == null ? 1 : 0),
        promptTokens: promptTokens + usage.promptTokens,
        completionTokens: completionTokens + usage.completionTokens,
        cachedTokens: cachedTokens + usage.cachedTokens,
        model: usage.model,
      );

  /// [dollars] to the precision a small amount needs: four decimals under a
  /// cent, three under a dollar, then cents.
  static String formatDollars(double dollars) {
    final digits = dollars < 0.01
        ? 4
        : dollars < 1
            ? 3
            : 2;
    return '\$${dollars.toStringAsFixed(digits)}';
  }

  /// [tokens] shortened: 950, 12.3k, 1.2M.
  static String formatTokens(int tokens) {
    if (tokens < 1000) return '$tokens';
    if (tokens < 1000000) return '${(tokens / 1000).toStringAsFixed(1)}k';
    return '${(tokens / 1000000).toStringAsFixed(1)}M';
  }

  /// The tokens part of [summary]: the total, and when any were read from
  /// the cache, the prompt tokens and how many of them were (#532).
  String get _tokens => [
        '${formatTokens(totalTokens)} tokens',
        if (cachedTokens > 0)
          '${formatTokens(promptTokens)} in '
              '(${formatTokens(cachedTokens)} cached)',
      ].join(', ');

  /// The line the play screen shows.
  String get summary {
    if (requests == 0) return 'Session cost: \$0.00 so far';
    final requestCount = '$requests ${requests == 1 ? 'request' : 'requests'}';
    if (!hasCost) return 'Session usage · $requestCount · $_tokens';
    final parts = [
      'Session cost ≈ ${formatDollars(cost)}',
      requestCount,
      _tokens,
      if (unpriced > 0) '$unpriced not priced',
    ];
    return parts.join(' · ');
  }
}
