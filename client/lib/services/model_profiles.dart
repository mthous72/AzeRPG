/// The settings a model plays best with, by model ID (#1162).
///
/// Most models have none and are sent what they always were. A profile adds
/// what the player should not have to set: the reply's JSON schema, the
/// sampler settings its makers advise, and larger limits where the model is
/// cheap enough. What the player set always wins.
///
/// Checked 2026-12-24 against:
/// - https://huggingface.co/Qwen/Qwen4-35B-A3B (sampling, reasoning effort)
/// - https://openrouter.ai/docs (session IDs, provider routing)
library;

import 'inference_provider.dart';

/// Sampler settings for one request, in the chat API's own field names.
class SamplerSettings {
  const SamplerSettings({
    this.temperature,
    this.topP,
    this.topK,
    this.presencePenalty,
  });

  /// Used only where the player set no temperature.
  final double? temperature;
  final double? topP;
  final int? topK;
  final double? presencePenalty;

  /// The body fields, without the temperature, which the request carries
  /// itself.
  Map<String, Object> get fields => {
    'top_p': ?topP,
    'top_k': ?topK,
    'presence_penalty': ?presencePenalty,
  };
}

/// What one model's story requests are sent beyond the usual.
class ModelProfile {
  const ModelProfile({
    this.replySchema = false,
    this.pinHost = false,
    this.light = const SamplerSettings(),
    this.reasoning = const SamplerSettings(),
    this.reasoningEffort,
    this.maxOutputTokens,
    this.historyTokenBudget,
    this.historyTurnLimit,
  });

  /// A model with no profile: nothing is added.
  static const none = ModelProfile();

  /// Whether story turns ask for a reply in the turn reply's JSON schema.
  final bool replySchema;

  /// Whether a campaign's requests carry a session ID, so OpenRouter keeps
  /// them on one host. It finds a conversation by its first messages
  /// otherwise, and the app's change every turn.
  final bool pinHost;

  /// The samplers of a story turn with reasoning kept light.
  final SamplerSettings light;

  /// The samplers of a story turn when the campaign lets the model reason.
  final SamplerSettings reasoning;

  /// The effort asked for when the campaign lets the model reason; null
  /// leaves it to the model.
  final String? reasoningEffort;

  /// The output limit where the player set none.
  final int? maxOutputTokens;

  /// The most tokens of earlier turns in a prompt, and the most turns
  /// quoted; null for the app's own.
  final int? historyTokenBudget;
  final int? historyTurnLimit;

  SamplerSettings samplers({required bool lightReasoning}) =>
      lightReasoning ? light : reasoning;
}

/// Qwen4 35B A3B, with the samplers its model card advises.
const qwen4Profile = ModelProfile(
  replySchema: true,
  pinHost: true,
  light: SamplerSettings(temperature: 0.7, topP: 0.8, topK: 20),
  reasoning: SamplerSettings(temperature: 1, topP: 0.95, topK: 20),
  reasoningEffort: 'low',
  maxOutputTokens: 4096,
);

/// The profile of [model] on [provider]. Only OpenRouter's models have one:
/// its hosts take the fields, and other servers may refuse them.
ModelProfile modelProfileFor(InferenceProvider provider, String model) {
  if (provider.reasoning != ReasoningControl.openRouter) {
    return ModelProfile.none;
  }
  // `qwen/qwen4-35b-a3b`, and its variants such as `:nitro`.
  final id = model.trim().toLowerCase().split(':').first;
  return id == 'qwen/qwen4-35b-a3b' ? qwen4Profile : ModelProfile.none;
}
