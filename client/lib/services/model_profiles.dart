/// The settings a model plays best with, by model ID (#1162).
///
/// Most models have none and are sent what they always were. A profile adds
/// what the player should not have to set: the reply's JSON schema, how much
/// to reason, and larger limits where the model is cheap enough. What the
/// player set always wins.
///
/// Each setting is here because playtests showed it helps; the comparison,
/// with the sampler settings that did not, is in
/// `docs/research/issue-1162-qwen4-profile.md`.
library;

import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel;
import 'inference_provider.dart';

/// What one model's story requests are sent beyond the usual.
class ModelProfile {
  const ModelProfile({
    this.replySchema = false,
    this.pinHost = false,
    this.presencePenalty,
    this.reasoningEffort,
    this.maxOutputTokens,
    this.reasoningMaxOutputTokens,
    this.lightSummaries = false,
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

  /// The presence penalty of a story turn; null sends none.
  final double? presencePenalty;

  /// The effort asked for when the campaign lets the model reason; null
  /// leaves it to the model.
  final String? reasoningEffort;

  /// The output limit where the player set none, and the one when the
  /// campaign lets the model reason, which uses the same limit.
  final int? maxOutputTokens;
  final int? reasoningMaxOutputTokens;

  /// Whether a story summary is written without reasoning, and within
  /// [maxOutputTokens], when the campaign lets the model reason.
  final bool lightSummaries;

  /// The most tokens of earlier turns in a prompt, and the most turns
  /// quoted; null for the app's own.
  final int? historyTokenBudget;
  final int? historyTurnLimit;

  /// The output limit where the player set none, or null for the app's.
  int? outputTokens({required bool lightReasoning}) => lightReasoning
      ? maxOutputTokens
      : reasoningMaxOutputTokens ?? maxOutputTokens;
}

/// Qwen4 35B A3B.
const qwen4Profile = ModelProfile(
  replySchema: true,
  pinHost: true,
  reasoningEffort: 'low',
  maxOutputTokens: 4096,
  reasoningMaxOutputTokens: 12288,
  // Reasoning first, 6 of 19 summaries in played games ran on to the limit
  // and were lost; without it, none of 134 did (#1187).
  lightSummaries: true,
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

/// The output limit [model] plays with where the player set none; a null
/// or blank [model] is the provider's own default.
int defaultOutputTokensFor(
  String? providerId,
  String? model, {
  bool reasoning = false,
}) => providerId != InferenceProvider.openRouter.id
    ? defaultMaxOutputTokens
    : modelProfileFor(
            InferenceProvider.openRouter,
            model == null || model.trim().isEmpty ? defaultModel : model,
          ).outputTokens(lightReasoning: !reasoning) ??
          defaultMaxOutputTokens;
