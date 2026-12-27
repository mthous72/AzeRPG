import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'inference_client.dart';
import 'secure_key_store.dart';

export 'inference_client.dart';

/// The older name of [InferenceException], from when OpenRouter was the only
/// provider. Kept so the rename can land in steps (#442).
typedef OpenRouterException = InferenceException;

/// The older name of [InferenceUsage] (#442).
typedef OpenRouterUsage = InferenceUsage;

/// The OpenRouter API the app talks to. Set at build time with
/// `--dart-define=AZERPG_OPENROUTER_BASE_URL=<url>` only for a smoke run
/// against a fake (see docs/operations/release-recovery-smoke.md): the
/// player's key goes there.
const configuredOpenRouterBaseUrl = String.fromEnvironment(
  'AZERPG_OPENROUTER_BASE_URL',
  defaultValue: InferenceProvider.openRouterBaseUrl,
);

/// The [InferenceClient] for [InferenceProvider.openRouter], with the
/// OpenRouter key from the [SecureKeyStore]. [baseUrl] moves it to a fake
/// for tests and smoke runs; it keeps OpenRouter's key check, usage request,
/// cost and headers.
class OpenRouterClient extends InferenceClient {
  OpenRouterClient({
    required SecureKeyStore keyStore,
    super.httpClient,
    String baseUrl = InferenceProvider.openRouterBaseUrl,
    super.model = defaultModel,
    super.temperature = defaultTemperature,
    super.maxOutputTokens = defaultMaxOutputTokens,
    super.timeout,
    super.refusesSexualContent,
  }) : super(
         provider: baseUrl == InferenceProvider.openRouterBaseUrl
             ? InferenceProvider.openRouter
             : InferenceProvider.openRouter.withBaseUrl(baseUrl),
         readKey: keyStore.readOpenRouterKey,
       );

  /// The error for an HTTP error status from OpenRouter.
  static OpenRouterException statusError(int status) =>
      InferenceException.forStatus(status, InferenceProvider.openRouter.name);
}
