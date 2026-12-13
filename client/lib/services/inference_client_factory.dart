import 'package:http/http.dart' as http;

import 'anthropic_client.dart';
import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'inference_client.dart';
import 'paid_providers.dart';

/// The chat client for [provider] in the API it speaks (#508): an
/// [AnthropicClient] for Anthropic's Messages API, otherwise an
/// [InferenceClient]. [readKey] must return only [provider]'s key.
///
/// [model] is the client's default model: when null, a built-in paid
/// provider's default, otherwise the app's. `AppServices.clientFor` and the
/// recall playtest build clients here. [lightReasoningRejections] is the
/// app's shared memory (#525); a fresh one when null.
InferenceClient buildInferenceClient(
  InferenceProvider provider, {
  required ProviderKeyReader readKey,
  http.Client? httpClient,
  String? model,
  double? temperature,
  int? maxOutputTokens,
  Duration? timeout,
  LightReasoningRejections? lightReasoningRejections,
}) {
  final chosen = model ?? paidProvider(provider.id)?.defaultModel;
  return switch (provider.api) {
    InferenceApi.anthropicMessages => AnthropicClient(
        provider: provider,
        readKey: readKey,
        httpClient: httpClient,
        model: chosen ?? defaultModel,
        temperature: temperature ?? defaultTemperature,
        maxOutputTokens: maxOutputTokens ?? defaultMaxOutputTokens,
        timeout: timeout,
        lightReasoningRejections: lightReasoningRejections,
      ),
    InferenceApi.chatCompletions => InferenceClient(
        provider: provider,
        readKey: readKey,
        httpClient: httpClient,
        model: chosen ?? defaultModel,
        temperature: temperature ?? defaultTemperature,
        maxOutputTokens: maxOutputTokens ?? defaultMaxOutputTokens,
        timeout: timeout,
        lightReasoningRejections: lightReasoningRejections,
      ),
  };
}
