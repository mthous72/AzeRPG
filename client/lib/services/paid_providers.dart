/// The built-in paid providers (#508, ADR-015): Anthropic, OpenAI and xAI.
///
/// The player brings their own paid key. Unlike the bundled free catalog
/// (#443), these are written here by hand: the catalog is generated from a
/// list of free providers and never holds them (the refresh script drops
/// their IDs). Model IDs here were checked against each provider's docs on
/// 2026-12-12; a change is a one-line edit.
library;

import 'inference_provider.dart';

/// A model AzeRPG suggests for a paid provider, listed before its live
/// model list.
class SuggestedModel {
  const SuggestedModel(this.id, this.name, {this.contextLength});

  final String id;
  final String name;

  /// The context length in tokens, when known.
  final int? contextLength;
}

/// A built-in paid provider: its description and what the Providers page
/// and the model picker show for it.
class PaidProvider {
  const PaidProvider({
    required this.provider,
    required this.keysUrl,
    required this.website,
    required this.suggested,
    required this.notes,
    this.livePrefixes = const [],
    this.excludedWords = const [],
  });

  final InferenceProvider provider;

  String get id => provider.id;
  String get name => provider.name;

  /// Where the player creates a key (Get a key).
  final String keysUrl;

  final String website;

  /// The models AzeRPG suggests, the default first.
  final List<SuggestedModel> suggested;

  /// One short line for the provider's card.
  final String notes;

  /// A live model ID is offered when it starts with one of these...
  final List<String> livePrefixes;

  /// ...and contains none of these: image, speech and other models that do
  /// not chat.
  final List<String> excludedWords;

  /// The model story turns use when the player picks none.
  String get defaultModel => suggested.first.id;

  /// Whether a live `/models` [modelId] is a chat model worth offering.
  bool offers(String modelId) {
    final id = modelId.toLowerCase();
    return livePrefixes.any(id.startsWith) && !excludedWords.any(id.contains);
  }
}

const anthropicPaid = PaidProvider(
  provider: InferenceProvider.anthropic,
  keysUrl: 'https://platform.claude.com/settings/keys',
  website: 'https://www.anthropic.com',
  suggested: [
    SuggestedModel('claude-haiku-5-5', 'Claude Haiku 5.5'),
    SuggestedModel('claude-sonnet-5-6', 'Claude Sonnet 5.6'),
    SuggestedModel('claude-opus-5-6', 'Claude Opus 5.6'),
    SuggestedModel('claude-sonnet-5-5', 'Claude Sonnet 5.5'),
    SuggestedModel('claude-opus-5-5', 'Claude Opus 5.5'),
  ],
  notes: "Claude models, through Anthropic's own API.",
  livePrefixes: ['claude-'],
);

const openAiPaid = PaidProvider(
  provider: InferenceProvider.openAi,
  keysUrl: 'https://platform.openai.com/api-keys',
  website: 'https://openai.com',
  suggested: [
    SuggestedModel('gpt-5.4-mini', 'GPT-5.4 mini'),
    SuggestedModel('gpt-5.6-luna', 'GPT-5.6 Luna'),
    SuggestedModel('gpt-5.6-terra', 'GPT-5.6 Terra'),
    SuggestedModel('gpt-4.1-mini', 'GPT-4.1 mini'),
  ],
  notes: 'GPT models. A new account may need to add credit first.',
  livePrefixes: ['gpt-', 'o1', 'o3', 'o4', 'chatgpt-'],
  excludedWords: [
    'audio',
    'realtime',
    'transcribe',
    'tts',
    'image',
    'embedding',
    'search',
    'moderation',
    'codex',
  ],
);

const xaiPaid = PaidProvider(
  provider: InferenceProvider.xai,
  keysUrl: 'https://console.x.ai',
  website: 'https://x.ai',
  suggested: [
    SuggestedModel('grok-4.3', 'Grok 4.3'),
    SuggestedModel('grok-4.7', 'Grok 4.7'),
    SuggestedModel('grok-4.20-0309-non-reasoning', 'Grok 4.20 (no reasoning)'),
  ],
  notes: 'Grok models.',
  livePrefixes: ['grok-'],
  excludedWords: ['image', 'imagine', 'video'],
);

/// The built-in paid providers, in the order the Providers page shows them.
const paidProviders = [anthropicPaid, openAiPaid, xaiPaid];

/// Their IDs, reserved: the bundled catalog and custom providers never use
/// them.
const paidProviderIds = {'anthropic', 'openai', 'xai'};

/// The built-in paid provider with [id], or null.
PaidProvider? paidProvider(String id) {
  for (final provider in paidProviders) {
    if (provider.id == id) return provider;
  }
  return null;
}
