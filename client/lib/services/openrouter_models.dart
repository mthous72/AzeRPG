/// The models OpenRouter offers, with their prices, for the model picker
/// (#324).
library;

/// The prompt size the per-turn cost estimate assumes, in tokens: the turn
/// history budget (`appHistoryTokenBudget`, 1,500) plus the engine, campaign,
/// character and scene layers of the prompt.
const typicalPromptTokens = 4000;

/// An estimated cost per turn, in US dollars, from which a model is flagged
/// as expensive: five cents a turn is five dollars every hundred turns.
const expensiveTurnCost = 0.05;

/// The OpenRouter model the app recommends for stories (#1187): it costs
/// little and has played long games reliably (#1162). It is also the default
/// (`defaultModel`) since #1192.
const recommendedOpenRouterModel = 'qwen/qwen4-35b-a3b';

/// One model in OpenRouter's list.
class OpenRouterModel {
  const OpenRouterModel({
    required this.id,
    required this.name,
    this.promptPrice,
    this.completionPrice,
    this.priceVariesByTime = false,
    this.contextLength,
  });

  /// The model ID sent with each request, such as `openai/gpt-4o-mini`.
  final String id;

  /// The display name, such as `OpenAI: GPT-4o-mini`.
  final String name;

  /// US dollars per input token; null when OpenRouter gives no fixed price,
  /// as for a router that picks a model per request.
  final double? promptPrice;

  /// US dollars per output token; null when OpenRouter gives no fixed price.
  final double? completionPrice;

  /// Whether OpenRouter charges another price at some hours (#1478). The
  /// prices above are the ones it lists first.
  final bool priceVariesByTime;

  /// The most tokens the model reads and writes in one request, when known.
  final int? contextLength;

  /// Whether both prices are known.
  bool get hasPrice => promptPrice != null && completionPrice != null;

  /// Whether the app recommends it; a variant such as `:free` is another
  /// model.
  bool get isRecommended => id == recommendedOpenRouterModel;

  /// Whether OpenRouter charges nothing for this model.
  bool get isFree => promptPrice == 0 && completionPrice == 0;

  /// The rough cost of one turn in US dollars: [promptTokens] in and up to
  /// [outputTokens] out. Null when the prices are not known.
  double? estimatedTurnCost({
    required int outputTokens,
    int promptTokens = typicalPromptTokens,
  }) {
    final input = promptPrice;
    final output = completionPrice;
    if (input == null || output == null) return null;
    return input * promptTokens + output * outputTokens;
  }

  /// Whether a turn with up to [outputTokens] out costs [expensiveTurnCost]
  /// or more.
  bool isExpensive({required int outputTokens}) =>
      (estimatedTurnCost(outputTokens: outputTokens) ?? 0) >= expensiveTurnCost;

  /// The model in one item of OpenRouter's `/models` list, or null when the
  /// item has no ID. Prices are strings of US dollars per token; a missing,
  /// unreadable or negative price is unknown.
  static OpenRouterModel? tryParse(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) return null;
    final name = json['name'];
    final pricing = json['pricing'];
    final context = json['context_length'];
    return OpenRouterModel(
      id: id.trim(),
      name: name is String && name.trim().isNotEmpty ? name.trim() : id.trim(),
      promptPrice: pricing is Map ? _price(pricing['prompt']) : null,
      completionPrice: pricing is Map ? _price(pricing['completion']) : null,
      priceVariesByTime: pricing is Map && _variesByTime(pricing),
      contextLength: context is num && context > 0 ? context.toInt() : null,
    );
  }

  /// This model in the shape [tryParse] reads, for the device cache.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (contextLength != null) 'context_length': contextLength,
    'pricing': {
      if (promptPrice != null) 'prompt': promptPrice.toString(),
      if (completionPrice != null) 'completion': completionPrice.toString(),
      if (priceVariesByTime) 'varies_by_time': true,
    },
  };

  /// Whether [pricing] lists other prices for some hours: `overrides` with
  /// `utc_` fields, or the mark [toJson] left. Overrides for anything else,
  /// such as long prompts, and ones that cannot be read are passed over.
  static bool _variesByTime(Map<Object?, Object?> pricing) {
    if (pricing['varies_by_time'] == true) return true;
    final overrides = pricing['overrides'];
    if (overrides is! List) return false;
    for (final item in overrides) {
      if (item is! Map) continue;
      if (!item.keys.any((key) => key is String && key.startsWith('utc_'))) {
        continue;
      }
      for (final field in const ['prompt', 'completion']) {
        final price = _price(item[field]);
        if (price != null && price != _price(pricing[field])) return true;
      }
    }
    return false;
  }

  static double? _price(Object? value) {
    final price = switch (value) {
      final String text => double.tryParse(text.trim()),
      final num number => number.toDouble(),
      _ => null,
    };
    return price == null || price < 0 || price.isNaN ? null : price;
  }
}

/// OpenRouter's model list as last fetched.
class OpenRouterModelList {
  OpenRouterModelList({
    required List<OpenRouterModel> models,
    required this.fetchedAt,
  }) : models = List.unmodifiable(models);

  /// The models, sorted by name.
  final List<OpenRouterModel> models;

  /// When the list was fetched from OpenRouter.
  final DateTime fetchedAt;

  /// The model with [id], or null when it is not in the list.
  OpenRouterModel? find(String id) {
    for (final model in models) {
      if (model.id == id) return model;
    }
    return null;
  }

  /// The models whose name or ID holds every word of [query], ignoring case:
  /// the recommended one first (#1187), then the rest in the list's order.
  List<OpenRouterModel> search(String query) {
    final words = query.toLowerCase().split(RegExp(r'\s+'))
      ..removeWhere((word) => word.isEmpty);
    final found = [
      for (final model in models)
        if (_matches('${model.name} ${model.id}'.toLowerCase(), words)) model,
    ];
    return [
      ...found.where((model) => model.isRecommended),
      ...found.where((model) => !model.isRecommended),
    ];
  }

  static bool _matches(String text, List<String> words) =>
      words.every(text.contains);

  /// The list in the device cache's shape.
  Map<String, dynamic> toJson() => {
    'fetched_at': fetchedAt.toUtc().toIso8601String(),
    'models': [for (final model in models) model.toJson()],
  };

  /// The list stored by [toJson]. Throws a [FormatException] or a
  /// [TypeError] when it is not in that shape.
  factory OpenRouterModelList.fromJson(Map<String, dynamic> json) =>
      OpenRouterModelList(
        fetchedAt: DateTime.parse(json['fetched_at'] as String),
        models: [
          for (final item in json['models'] as List<dynamic>)
            ?OpenRouterModel.tryParse(item as Map<String, dynamic>),
        ],
      );
}

/// [usd] for a player: cents from one cent up, and up to four decimals
/// below that so a fraction of a cent still shows.
String formatUsd(double usd) {
  if (usd == 0) return r'$0';
  if (usd >= 0.01) return '\$${usd.toStringAsFixed(2)}';
  if (usd < 0.0001) return r'under $0.0001';
  return '\$${_trimZeros(usd.toStringAsFixed(4))}';
}

/// [perToken] US dollars per token as a price per million tokens.
String formatPerMillion(double perToken) => formatUsd(perToken * 1000000);

/// A context length such as `128K` or `1M`.
String formatContextLength(int tokens) {
  if (tokens >= 1000000) {
    return '${_trimZeros((tokens / 1000000).toStringAsFixed(1))}M';
  }
  if (tokens >= 1000) return '${(tokens / 1000).round()}K';
  return '$tokens';
}

/// [value] with thousands separators, such as `4,000`.
String formatTokens(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// [number] without trailing zeros after its decimal point: `0.0010`
/// becomes `0.001` and `1.0` becomes `1`.
String _trimZeros(String number) {
  if (!number.contains('.')) return number;
  final trimmed = number.replaceFirst(RegExp(r'0+$'), '');
  return trimmed.endsWith('.')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
}
