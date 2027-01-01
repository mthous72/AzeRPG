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
    show defaultMaxOutputTokens, defaultModel, openRouterProviderId;
import 'inference_provider.dart';
import 'reasoning_forms.dart';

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

/// DeepSeek V4.1 Flash: Qwen4's reply schema and effort (#1478), and its room
/// to reason (#1239). Without the schema 17 of 107 story replies had no
/// updates, and with it 1 of 215. Left to itself the model reasons at `high`,
/// and reasoning counts toward the output limit: at the app's own, 16 of 100
/// story turns were cut off.
const deepSeekFlashProfile = ModelProfile(
  replySchema: true,
  reasoningEffort: 'low',
  reasoningMaxOutputTokens: 12288,
);

/// `deepseek/deepseek-v4.1-flash`, a dated release of it, or OpenRouter's
/// name for the newest DeepSeek Flash.
final _deepSeekFlash = RegExp(
  r'^(deepseek/deepseek-v4\.1-flash(-\d+)?|~deepseek/deepseek-flash-latest)$',
);

/// Google AI Studio's Gemini models, with Qwen4's limits on reasoning (the
/// owner, 2026-12-25). They think before they answer: at the app's own limit
/// 2 of 5 story replies were cut off (#1164).
const geminiProfile = ModelProfile(
  reasoningEffort: 'low',
  maxOutputTokens: 4096,
  reasoningMaxOutputTokens: 12288,
  lightSummaries: true,
);

/// Google AI Studio's Gemma models: [geminiProfile], but they refuse `low`.
const gemmaProfile = ModelProfile(
  maxOutputTokens: 4096,
  reasoningMaxOutputTokens: 12288,
  lightSummaries: true,
);

/// Claude models that always think: only Qwen4's output limits. Thinking
/// counts toward the limit, and at the app's own 12 of 30 story replies of
/// Opus 5.6 were cut off and lost their updates.
const thinkingClaudeProfile = ModelProfile(
  maxOutputTokens: 4096,
  reasoningMaxOutputTokens: 12288,
);

/// Claude models that also think on every OpenRouter reply: Sonnet 5.5, and
/// OpenRouter's names for the newest Opus and Sonnet.
final _thinkingClaude = RegExp(
  r'claude-(sonnet-5[.-]5|opus-latest|sonnet-latest)',
  caseSensitive: false,
);

/// The profile of [model] on [provider]. Only models on OpenRouter, Google
/// AI Studio and Anthropic have one: other servers may refuse the fields.
ModelProfile modelProfileFor(InferenceProvider provider, String model) {
  if (provider.reasoning == ReasoningControl.googleEffort) {
    return model.toLowerCase().contains('gemma') ? gemmaProfile : geminiProfile;
  }
  if (provider.reasoning != ReasoningControl.openRouter &&
      provider.reasoning != ReasoningControl.anthropicThinking) {
    return ModelProfile.none;
  }
  if (claudeAlwaysThinks(model) || _thinkingClaude.hasMatch(model.trim())) {
    return thinkingClaudeProfile;
  }
  if (provider.reasoning != ReasoningControl.openRouter) {
    return ModelProfile.none;
  }
  // `qwen/qwen4-35b-a3b`, and its variants such as `:nitro`.
  final id = model.trim().toLowerCase().split(':').first;
  if (id == 'qwen/qwen4-35b-a3b') return qwen4Profile;
  return _deepSeekFlash.hasMatch(id) ? deepSeekFlashProfile : ModelProfile.none;
}

/// The output limit [model] plays with where the player set none; a null
/// or blank [model] is the provider's own default. Every Google AI Studio
/// model has the same limits.
int defaultOutputTokensFor(
  String? providerId,
  String? model, {
  bool reasoning = false,
}) {
  final profile = switch (providerId) {
    InferenceProvider.googleAiStudioId => geminiProfile,
    openRouterProviderId => modelProfileFor(
      InferenceProvider.openRouter,
      model == null || model.trim().isEmpty ? defaultModel : model,
    ),
    'anthropic' => modelProfileFor(InferenceProvider.anthropic, model ?? ''),
    _ => ModelProfile.none,
  };
  return profile.outputTokens(lightReasoning: !reasoning) ??
      defaultMaxOutputTokens;
}
