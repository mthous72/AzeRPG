/// The description of an OpenAI-compatible inference provider: where it is
/// and what it supports beyond the chat API (#442, ADR-014).
///
/// One chat client (`InferenceClient`, inference_client.dart) serves every provider from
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

/// Which wire API a provider speaks (#508).
enum InferenceApi {
  /// OpenAI Chat Completions: `POST /chat/completions` with a Bearer key.
  chatCompletions,

  /// Anthropic's native Messages API: `POST /messages` with `x-api-key`.
  anthropicMessages,
}

/// Which body field carries the output token limit (#508).
enum OutputTokenField {
  /// `max_tokens`, which most providers read.
  maxTokens,

  /// `max_completion_tokens`, OpenAI's current field: its reasoning models
  /// reject `max_tokens`.
  maxCompletionTokens,
}

/// How light reasoning (#481) is asked for, in the provider's own form
/// (`reasoning_forms.dart`, #508).
enum ReasoningControl {
  /// Never asked: the request is sent as it always was.
  none,

  /// OpenRouter's `reasoning: {effort: minimal}`, or `{enabled: false}`
  /// for a Claude model whose thinking can be turned off (#694).
  openRouter,

  /// OpenAI's `reasoning_effort`, at the lowest value the model accepts.
  openAiEffort,

  /// xAI's `reasoning_effort`, at the lowest value the model accepts.
  xaiEffort,

  /// Anthropic's `thinking` / `output_config.effort`.
  anthropicThinking,

  /// Google AI Studio's `reasoning_effort`, at the lowest value the model
  /// accepts (#1164).
  googleEffort,
}

/// How a chat request marks the fixed start of its system message for
/// caching (#532). A provider that caches a matching prefix on its own,
/// such as OpenAI, xAI, DeepSeek or Gemini, needs no marker: the fixed text
/// coming first is enough.
enum PromptCaching {
  /// No marker: the system message is sent as plain text.
  none,

  /// OpenRouter: for an `anthropic/` model only, the system message is
  /// sent as text parts, the fixed one with
  /// `cache_control: {type: ephemeral}`. Every other model is sent plain
  /// text.
  anthropicModelParts,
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
    this.api = InferenceApi.chatCompletions,
    this.outputTokenField = OutputTokenField.maxTokens,
    this.sendsTemperature = true,
    this.reasoning = ReasoningControl.none,
    this.reportsRefusals = false,
    this.cumulativeUsage = false,
    this.paidAccount = false,
    this.promptCaching = PromptCaching.none,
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

  /// The wire API the provider speaks (#508).
  final InferenceApi api;

  /// The body field that carries the output token limit (#508).
  final OutputTokenField outputTokenField;

  /// Whether the campaign's temperature is sent (#508). False for a
  /// provider whose models reject a temperature other than their own.
  final bool sendsTemperature;

  /// How light reasoning is asked for (#481, #508).
  final ReasoningControl reasoning;

  /// Whether a refusal (`finish_reason: content_filter`, a `refusal` delta,
  /// or Anthropic's `stop_reason: refusal`) ends the stream with
  /// `provider_refused` (#508). False keeps the stream as it always ended.
  final bool reportsRefusals;

  /// Whether each stream chunk's usage is the running total so far (#508):
  /// the last one is kept and reported once, so tokens are not counted
  /// twice.
  final bool cumulativeUsage;

  /// Whether the key is the player's own paid account (#508): a limit is
  /// worded as the account's, not a free limit.
  final bool paidAccount;

  /// How the fixed start of a system message is marked for caching
  /// (#532). Anthropic's own API always marks it (`AnthropicClient`).
  final PromptCaching promptCaching;

  /// Google AI Studio's ID in the bundled catalog.
  static const googleAiStudioId = 'google-ai-studio';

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
    reasoning: ReasoningControl.openRouter,
    promptCaching: PromptCaching.anthropicModelParts,
  );

  /// Anthropic's own Messages API, with the player's paid key (#508,
  /// ADR-015). Its models reject a temperature with thinking, and Claude 5.x
  /// rejects a non-default one, so none is sent.
  static const anthropic = InferenceProvider(
    id: 'anthropic',
    name: 'Anthropic',
    baseUrl: 'https://api.anthropic.com/v1',
    api: InferenceApi.anthropicMessages,
    keyCheck: KeyCheck.modelList,
    streamUsage: StreamUsageRequest.none,
    sendsTemperature: false,
    reasoning: ReasoningControl.anthropicThinking,
    reportsRefusals: true,
    paidAccount: true,
  );

  /// OpenAI's Chat Completions API, with the player's paid key (#508).
  static const openAi = InferenceProvider(
    id: 'openai',
    name: 'OpenAI',
    baseUrl: 'https://api.openai.com/v1',
    outputTokenField: OutputTokenField.maxCompletionTokens,
    sendsTemperature: false,
    reasoning: ReasoningControl.openAiEffort,
    reportsRefusals: true,
    paidAccount: true,
  );

  /// xAI's Chat Completions API, with the player's paid key (#508). It
  /// reports usage on stream chunks unasked, as a running total.
  static const xai = InferenceProvider(
    id: 'xai',
    name: 'xAI (Grok)',
    baseUrl: 'https://api.x.ai/v1',
    streamUsage: StreamUsageRequest.none,
    cumulativeUsage: true,
    reasoning: ReasoningControl.xaiEffort,
    reportsRefusals: true,
    paidAccount: true,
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
    api: api,
    outputTokenField: outputTokenField,
    sendsTemperature: sendsTemperature,
    reasoning: reasoning,
    reportsRefusals: reportsRefusals,
    cumulativeUsage: cumulativeUsage,
    paidAccount: paidAccount,
    promptCaching: promptCaching,
  );

  /// Every setting a client built for this provider depends on, as one
  /// string: two providers with the same key build interchangeable clients
  /// (#576). Add a field here when the class gets one.
  String get clientKey => [
    id,
    name,
    baseUrl,
    keyCheck.name,
    listsModels,
    reportsCost,
    streamUsage.name,
    for (final MapEntry(:key, :value) in extraHeaders.entries) '$key=$value',
    needsKey,
    api.name,
    outputTokenField.name,
    sendsTemperature,
    reasoning.name,
    reportsRefusals,
    cumulativeUsage,
    paidAccount,
    promptCaching.name,
  ].join('|');

  /// Whether [baseUrl] is on this device or a private network, such as a
  /// model server on the player's own computer (#1017).
  bool get isLocal {
    final host = (Uri.tryParse(baseUrl)?.host ?? '').toLowerCase();
    if (host.isEmpty) return false;
    if (host.contains(':')) {
      // IPv6: loopback, unique local and link local.
      return host == '::1' || RegExp(r'^(f[cd]|fe[89ab])').hasMatch(host);
    }
    final ip = RegExp(r'^(\d{1,3})\.(\d{1,3})\.\d{1,3}\.\d{1,3}$')
        .firstMatch(host);
    if (ip != null) {
      final a = int.parse(ip.group(1)!);
      final b = int.parse(ip.group(2)!);
      return a == 10 ||
          a == 127 ||
          (a == 172 && b >= 16 && b <= 31) ||
          (a == 192 && b == 168) ||
          (a == 169 && b == 254) ||
          // Carrier-grade NAT, which Tailscale uses.
          (a == 100 && b >= 64 && b <= 127);
    }
    // A machine's bare name, or a name only a local network resolves.
    return !host.contains('.') ||
        const [
          '.local',
          '.lan',
          '.localhost',
          '.home.arpa',
          '.ts.net',
        ].any(host.endsWith);
  }

  @override
  String toString() => 'InferenceProvider($id, $baseUrl)';
}
