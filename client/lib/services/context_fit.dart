/// Keeps a request within its model's context window (#531).
///
/// Most APIs refuse a request whose prompt plus output limit is more than
/// the model's context. When the context is known, a turn estimates its
/// prompt with [estimatePromptTokens] and, when the two do not fit, first
/// lowers the output limit for that request ([fitOutputTokens]), then
/// shrinks the history, and when even that is not enough fails before
/// sending, so nothing is paid for. With an unknown context nothing
/// changes.
library;

import 'dart:math';

import '../engine/engine.dart' show ChatMessage, charsPerToken;
import 'openrouter_models.dart' show formatTokens;

/// The share added to a prompt's estimate for its roughness (#531).
const contextEstimateMargin = 0.15;

/// The lowest output limit a request is lowered to, to fit its model's
/// context (#531). A limit the player set below it is kept as it is.
const minFittedOutputTokens = 1024;

/// The tokens a chat message adds for its role and delimiters, roughly.
const _messageOverhead = 4;

/// A cautious token count for [text], sent in a request (#531): about
/// [charsPerToken] ASCII characters a token, and a token for every other
/// character, as text that is not English, and emoji, take more tokens
/// than English does. At least 1.
int estimateRequestTokens(String text) {
  var ascii = 0;
  var other = 0;
  for (final rune in text.runes) {
    if (rune < 0x80) {
      ascii++;
    } else {
      other++;
    }
  }
  return max(1, (ascii / charsPerToken).ceil() + other);
}

/// The tokens [messages] are estimated to take, with
/// [contextEstimateMargin] added for the estimate's roughness (#531).
int estimatePromptTokens(List<ChatMessage> messages) {
  var tokens = 0;
  for (final message in messages) {
    tokens += estimateRequestTokens(message.content) + _messageOverhead;
  }
  return (tokens * (1 + contextEstimateMargin)).ceil();
}

/// The output limit for a prompt of [promptTokens] (see
/// [estimatePromptTokens]) in a context of [contextLength] tokens (#531):
/// [requested] when both fit; otherwise the most that fits, but not below
/// [minFittedOutputTokens] (or [requested], when that is lower); null when
/// not even that fits.
int? fitOutputTokens(
    {required int promptTokens,
    required int requested,
    required int contextLength}) {
  final room = contextLength - promptTokens;
  if (requested <= room) return requested;
  final floor = min(requested, minFittedOutputTokens);
  return room >= floor ? room : null;
}

/// The history budget to try when a prompt of [promptTokens] does not fit
/// a context of [contextLength] even with an output limit of
/// [outputTokens] (#531): the [historyTokens] the history took, less what
/// is over, and never below 0.
int shrunkHistoryBudget(
        {required int historyTokens,
        required int promptTokens,
        required int outputTokens,
        required int contextLength}) =>
    max(0, historyTokens - (promptTokens + outputTokens - contextLength));

/// The note when the character cards, of about [cardTokens] tokens, take
/// more than half of [modelName]'s context of [contextLength] tokens (#531),
/// or null when they do not, or the context is unknown.
String? cardsContextNote(
    {required int cardTokens,
    required String modelName,
    required int? contextLength}) {
  if (contextLength == null || cardTokens * 2 <= contextLength) return null;
  return 'The character cards take about ${formatTokens(cardTokens)} tokens, '
      "more than half of $modelName's ${formatTokens(contextLength)}-token "
      'context. Turns may lose their history, or fail. Choose a model with '
      'a larger context, or shorten the cards.';
}

/// The tokens the descriptions of [cards] (saved character JSON; a null
/// card is left out) take in a turn's prompt, estimated as
/// [estimateRequestTokens] does (#531). The prompt carries the player
/// character's and the primary NPC's in full.
int cardTokensOf(Iterable<Map<String, dynamic>?> cards) {
  var tokens = 0;
  for (final card in cards) {
    final description = card?['description'];
    if (description is String && description.isNotEmpty) {
      tokens += estimateRequestTokens(description);
    }
  }
  return tokens;
}
