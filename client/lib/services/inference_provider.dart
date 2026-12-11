/// The description of an OpenAI-compatible inference provider: where it is
/// and what it supports beyond the chat API (#442, ADR-014).
///
/// One `InferenceClient` (inference_client.dart) serves every provider from
/// its description. OpenRouter is the built-in [InferenceProvider.openRouter];
/// the bundled catalog (#443) and custom providers (#447) add more.
library;

/// How a provider is asked to report a streamed request's token usage.
enum StreamUsageRequest {
  /// OpenRouter's `usage: {include: true}` body field, which also reports
  /// the cost.
  openRouter,

  /// The OpenAI `stream_options: {include_usage: true}` body field.
  streamOptions,

  /// Nothing is asked, for a provider that rejects both fields.
  none,
}

/// How a provider's key is tested.
enum KeyCheck {
  /// An authenticated `GET /key`, which only OpenRouter has. It costs
  /// nothing and does not count against the free request limit.
  keyEndpoint,

  /// An authenticated `GET /models`. Some providers list models without a
  /// key, so a pass can mean only that the provider is reachable.
  modelList,

  /// A one-token chat request with the client's model. It counts against
  /// the provider's request limit.
  tinyRequest,

  /// An authenticated `GET /models`, and a one-token chat request when the
  /// server has no model list (any answer but success or 401/403). For a
  /// custom provider (#447), whose server may be anything.
  modelListOrTinyRequest,
}

class InferenceProvider {
  const InferenceProvider({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.keyCheck = KeyCheck.modelList,
    this.listsModels = true,
    this.reportsCost = false,
    this.streamUsage = StreamUsageRequest.streamOptions,
    this.extraHeaders = const {},
    this.needsKey = true,
  });

  /// A stable ID, such as `openrouter`, for saved settings and keys. It
  /// matches [idPattern].
  final String id;

  /// What a provider [id] may hold: lower-case letters, digits and `-`, as
  /// the bundled catalog's IDs do. The key store names its entries by ID.
  static final idPattern = RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$');

  /// The name shown to the player and used in error messages.
  final String name;

  /// The OpenAI-compatible API root, with no trailing slash, such as
  /// `https://openrouter.ai/api/v1`. Requests go to `$baseUrl/chat/completions`.
  final String baseUrl;

  final KeyCheck keyCheck;

  /// Whether `GET /models` lists the provider's models.
  final bool listsModels;

  /// Whether the provider reports a request's cost in `usage.cost`. Without
  /// it, a session shows tokens only.
  final bool reportsCost;

  final StreamUsageRequest streamUsage;

  /// Headers only this provider is sent, besides the key and content type.
  final Map<String, String> extraHeaders;

  /// Whether requests carry a key. False for a custom provider saved
  /// without one, such as a local Ollama server (#447): its client reads no
  /// key and sends no `Authorization` header.
  final bool needsKey;

  /// OpenRouter's API root.
  static const openRouterBaseUrl = 'https://openrouter.ai/api/v1';

  /// OpenRouter, the provider the app has always used (ADR-007).
  static const openRouter = InferenceProvider(
    id: 'openrouter',
    name: 'OpenRouter',
    baseUrl: openRouterBaseUrl,
    keyCheck: KeyCheck.keyEndpoint,
    reportsCost: true,
    streamUsage: StreamUsageRequest.openRouter,
    // Names the app on OpenRouter's activity page.
    extraHeaders: {'X-Title': 'AzeRPG'},
  );

  /// This provider at [baseUrl], for a smoke run or test against a fake.
  InferenceProvider withBaseUrl(String baseUrl) => InferenceProvider(
        id: id,
        name: name,
        baseUrl: baseUrl,
        keyCheck: keyCheck,
        listsModels: listsModels,
        reportsCost: reportsCost,
        streamUsage: streamUsage,
        extraHeaders: extraHeaders,
        needsKey: needsKey,
      );

  @override
  String toString() => 'InferenceProvider($id, $baseUrl)';
}
