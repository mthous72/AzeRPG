import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../engine/engine.dart' show ChatMessage;
import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'inference_provider.dart';
import 'json_http.dart';
import 'network_timeouts.dart';
import 'openrouter_models.dart';
import 'rate_limits.dart';
import 'reasoning_forms.dart';
import 'sse_parser.dart';
import 'user_messages.dart' show rateLimitMessage;

export 'inference_provider.dart';
export 'rate_limits.dart' show LimitKind, ProviderLimits;

/// A failed request to an inference provider.
class InferenceException implements Exception {
  const InferenceException(this.message,
      {this.code = 'provider_error',
      this.httpStatus,
      this.limit,
      this.retryAfter,
      this.providerName});

  /// The error for a free limit of [kind] reached at [provider] (a name),
  /// worded by `rateLimitMessage` (#448).
  factory InferenceException.limitReached(
    String provider,
    LimitKind kind, {
    int? httpStatus,
    Duration? retryAfter,
    ProviderLimits limits = ProviderLimits.none,
    bool paid = false,
  }) =>
      InferenceException(
        rateLimitMessage(
            provider: provider,
            kind: kind,
            retryAfter: retryAfter,
            limits: limits,
            paid: paid),
        code: kind.code,
        httpStatus: httpStatus,
        limit: kind,
        retryAfter: retryAfter,
        providerName: provider,
      );

  /// Safe to show the player: fixed text, never an upstream body.
  final String message;

  /// A stable category for diagnostics. The names match the backend's error
  /// codes (docs/operations/observability.md).
  final String code;

  /// The provider's HTTP status, when it answered with an error.
  final int? httpStatus;

  /// The free limit the provider reported (#448), or null when the failure
  /// is not one.
  final LimitKind? limit;

  /// How long the provider asked to wait (`Retry-After`), when it said.
  final Duration? retryAfter;

  /// The provider's name, set with [limit] so [withLimits] can reword it.
  final String? providerName;

  /// Whether the provider said a free limit was reached: too many requests,
  /// or a quota used up (#448).
  bool get isLimit => limit != null;

  /// Whether sending the request again may well succeed (#530): a 5xx
  /// (Anthropic's overload included), a 408 or a timeout, a network
  /// failure, or a stream that dropped before it ended. Never a limit, a
  /// rejected key, missing credit, another 4xx, a refusal or a cut-off.
  bool get isTransient => transientCodes.contains(code);

  /// The [code]s of the failures [isTransient] names (#530).
  static const transientCodes = {
    'provider_unavailable',
    'provider_timeout',
    'provider_network',
    'provider_disconnected',
  };

  /// This error with the catalog's free [limits] in its message, when it
  /// is a free limit; otherwise this error unchanged.
  InferenceException withLimits(ProviderLimits limits) =>
      switch ((limit, providerName)) {
        (final kind?, final provider?) when !limits.isEmpty =>
          InferenceException.limitReached(provider, kind,
              httpStatus: httpStatus, retryAfter: retryAfter, limits: limits),
        _ => this,
      };

  /// The [code] when no key is saved, so nothing was sent.
  static const keyMissing = 'provider_key_missing';

  /// The [code] when the provider does not offer what was asked, such as a
  /// model list.
  static const unsupported = 'provider_unsupported';

  /// The [code] when a saved choice names a provider this app does not
  /// know, so nothing was sent (#446).
  static const unknownProvider = 'provider_unknown';

  /// The [code] when a provider needs a setup value, such as Cloudflare's
  /// account ID, that is not saved, so nothing was sent (#446).
  static const setupMissing = 'provider_setup_missing';

  /// The [code] when the prompt and the output limit do not fit the
  /// model's context (#531): the provider said so, or the turn saw it
  /// before sending, so nothing was sent.
  static const contextExceeded = 'provider_context_exceeded';

  /// The error for a prompt too long for [model] (#531), naming the
  /// model's [contextLength] in tokens when it is known. Without [model],
  /// as when only the provider's reply is known, it says "the model".
  factory InferenceException.contextTooLong(
      {String? model, int? contextLength, int? httpStatus}) {
    final size = contextLength == null
        ? ''
        : ' (${formatTokens(contextLength)} tokens '
            'of context)';
    return InferenceException(
        "This campaign's prompt is too long for ${model ?? 'the model'}"
        '$size. Choose a model with a larger context, or shorten the '
        'character cards.',
        code: contextExceeded,
        httpStatus: httpStatus);
  }

  /// Whether this error says the prompt did not fit the model's context
  /// (#531).
  bool get isContextExceeded => code == contextExceeded;

  /// The error for an HTTP error [status] from [provider] (a name): a
  /// message the player can act on and the matching category. [body] is
  /// only read to tell a free limit (#448) or a prompt too long for the
  /// model's context (a 400 or 413, #531) apart, never shown; [retryAfter]
  /// is the wait the provider asked for. With [paid], the key is the
  /// player's own paid account (#508), and a limit or missing credit is
  /// worded as that account's.
  static InferenceException forStatus(int status, String provider,
      {String body = '', Duration? retryAfter, bool paid = false}) {
    if (limitKindOf(status, body) case final kind?) {
      return InferenceException.limitReached(provider, kind,
          httpStatus: status, retryAfter: retryAfter, paid: paid);
    }
    if (status == 402 && paid) return outOfCredit(provider);
    if ((status == 400 || status == 413) && isContextOverflowBody(body)) {
      return InferenceException.contextTooLong(httpStatus: status);
    }
    final (message, code) = switch (status) {
      401 || 403 => (
          '$provider rejected the key. Check it on the Providers page.',
          'provider_auth'
        ),
      402 => (
          'Your $provider account is out of credit.',
          'provider_payment_required'
        ),
      408 => ('$provider request timed out', 'provider_timeout'),
      >= 500 => (
          '$provider is unavailable. Try again shortly.',
          'provider_unavailable'
        ),
      _ => ('$provider request failed', 'provider_rejected'),
    };
    // The wait is kept for a resend after a 5xx or 408 (#530).
    return InferenceException(message,
        code: code, httpStatus: status, retryAfter: retryAfter);
  }

  /// The error when [provider] (a name) says the player's paid account has
  /// no credit left (#508).
  static InferenceException outOfCredit(String provider, {int? httpStatus}) =>
      InferenceException(
          'Your $provider account is out of credit. Add credit on '
          "$provider's site, or choose another provider.",
          code: 'provider_payment_required',
          httpStatus: httpStatus ?? 402);

  @override
  String toString() => 'InferenceException: $message';
}

/// Whether an error reply's [body] says the prompt does not fit the
/// model's context (#531), in the words OpenAI-compatible providers and
/// Anthropic use, such as `context_length_exceeded`, "maximum context
/// length" or "prompt is too long". The body is only classified, never
/// shown or logged.
bool isContextOverflowBody(String body) {
  if (body.isEmpty) return false;
  final text = body.toLowerCase();
  return _contextOverflowWords.any(text.contains);
}

const _contextOverflowWords = [
  'context_length_exceeded',
  'context length',
  'context_length',
  'context window',
  'maximum context',
  'prompt is too long',
  'input is too long',
  'too many tokens',
  'exceeds the context',
];

/// What a provider reported one request used: its tokens, and, where the
/// provider reports it, what it cost in US dollars.
class InferenceUsage {
  const InferenceUsage({
    required this.promptTokens,
    required this.completionTokens,
    this.cost,
    this.cachedTokens = 0,
    this.cacheWriteTokens = 0,
  });

  /// Every prompt token, including those read from or written to the cache.
  final int promptTokens;
  final int completionTokens;

  /// Null when the provider did not report a cost.
  final double? cost;

  /// How many of [promptTokens] were read from the provider's cache, at a
  /// lower price (#532).
  final int cachedTokens;

  /// How many of [promptTokens] were written to the provider's cache (#532).
  final int cacheWriteTokens;

  /// The usage in a stream chunk's `usage` object, or null when it holds
  /// none that can be read. [readCost] false ignores any `cost`, for a
  /// provider that does not report one in US dollars.
  ///
  /// Cached tokens are read from `prompt_tokens_details`: `cached_tokens`
  /// and, from OpenRouter, `cache_write_tokens` (#532).
  static InferenceUsage? fromJson(Object? json, {bool readCost = true}) {
    if (json is! Map<String, dynamic>) return null;
    final prompt = json['prompt_tokens'];
    final completion = json['completion_tokens'];
    final cost = readCost ? json['cost'] : null;
    if (prompt is! int && completion is! int && cost is! num) return null;
    final details = json['prompt_tokens_details'];
    int detail(String key) => switch (details is Map ? details[key] : null) {
          final int tokens when tokens > 0 => tokens,
          _ => 0,
        };
    return InferenceUsage(
      promptTokens: prompt is int ? prompt : 0,
      completionTokens: completion is int ? completion : 0,
      cost: cost is num ? cost.toDouble() : null,
      cachedTokens: detail('cached_tokens'),
      cacheWriteTokens: detail('cache_write_tokens'),
    );
  }

  @override
  String toString() => 'InferenceUsage($promptTokens in, $cachedTokens cached, '
      '$cacheWriteTokens written, $completionTokens out, \$$cost)';
}

/// Reads the key for one provider at request time; null or empty when none
/// is saved. It must return only that provider's key (ADR-014).
typedef ProviderKeyReader = Future<String?> Function();

/// The chat client for any OpenAI-compatible [provider] (#442, ADR-014).
///
/// It sends [provider]'s own key, read with the [ProviderKeyReader], only to
/// [provider]'s base URL. Body fields and headers that only one provider
/// understands, such as OpenRouter's `usage` and `X-Title`, are sent only to
/// that provider.
class InferenceClient {
  InferenceClient({
    required this.provider,
    required ProviderKeyReader readKey,
    http.Client? httpClient,
    this.model = defaultModel,
    this.temperature = defaultTemperature,
    this.maxOutputTokens = defaultMaxOutputTokens,
    Duration? timeout,
    LightReasoningRejections? lightReasoningRejections,
  })  : timeout = timeout ?? NetworkTimeouts.standard.openRouter,
        lightReasoningRejections =
            lightReasoningRejections ?? LightReasoningRejections(),
        _readStoredKey = readKey,
        _ownsHttpClient = httpClient == null,
        _httpClient = httpClient ?? http.Client();

  final InferenceProvider provider;
  final ProviderKeyReader _readStoredKey;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final String model;
  final double temperature;
  final int maxOutputTokens;

  /// How long to wait for a response, and between two parts of a stream.
  final Duration timeout;

  /// The models that rejected the light-reasoning fields, shared with every
  /// client `AppServices` builds (#525); this client's own when none is
  /// given.
  final LightReasoningRejections lightReasoningRejections;

  /// Where requests go: [provider]'s API root.
  String get baseUrl => provider.baseUrl;

  String get _name => provider.name;

  /// Checks the stored key with [provider]'s [KeyCheck]: OpenRouter's `/key`,
  /// otherwise an authenticated model list or a one-token request.
  ///
  /// Returns false when the provider rejects the key (401/403). Throws
  /// [InferenceException] when the provider cannot be reached or fails, so
  /// callers can tell a bad key apart from a temporary outage.
  Future<bool> testConnection() async {
    final key = await _readKey();
    if (provider.keyCheck == KeyCheck.modelListOrTinyRequest) {
      final listed = await sendChecked(
        () => _httpClient.get(Uri.parse('$baseUrl/models'),
            headers: _headers(key)),
        timeout: timeout,
        onFailure: _failure,
        accept: (_) => true,
        anyError: true,
      );
      if (isSuccessStatus(listed.statusCode)) return true;
      if (_rejectsKey(listed.statusCode)) return false;
      // No model list here: a one-token request tells instead.
      return _testWithTinyRequest(key);
    }
    final response = await sendChecked(
      () => switch (provider.keyCheck) {
        KeyCheck.keyEndpoint =>
          _httpClient.get(Uri.parse('$baseUrl/key'), headers: _headers(key)),
        KeyCheck.modelList =>
          _httpClient.get(Uri.parse('$baseUrl/models'), headers: _headers(key)),
        KeyCheck.tinyRequest ||
        KeyCheck.modelListOrTinyRequest =>
          _tinyRequest(key),
      },
      timeout: timeout,
      onFailure: _failure,
      accept: (status) => isSuccessStatus(status) || _rejectsKey(status),
      anyError: true,
    );
    return !_rejectsKey(response.statusCode);
  }

  Future<bool> _testWithTinyRequest(String? key) async {
    final response = await sendChecked(
      () => _tinyRequest(key),
      timeout: timeout,
      onFailure: _failure,
      accept: (status) => isSuccessStatus(status) || _rejectsKey(status),
      anyError: true,
    );
    return !_rejectsKey(response.statusCode);
  }

  /// A one-token chat request with this client's [model].
  Future<http.Response> _tinyRequest(String? key) => _httpClient.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: _headers(key),
        body: jsonEncode({
          'model': model,
          'messages': [
            {'role': 'user', 'content': 'Hi'},
          ],
          'max_tokens': 1,
        }),
      );

  static bool _rejectsKey(int status) => status == 401 || status == 403;

  /// The models [provider] offers, from its `/models` list, sorted by name.
  ///
  /// Asked with the stored key, so a player with no key saved gets
  /// [InferenceException.keyMissing] and nothing is sent. Items with no ID
  /// are skipped. A provider with no model list throws
  /// [InferenceException.unsupported].
  Future<List<OpenRouterModel>> listModels() async {
    if (!provider.listsModels) {
      throw InferenceException('$_name does not list its models',
          code: InferenceException.unsupported);
    }
    final key = await _readKey();
    final models = await requestJson(
      () =>
          _httpClient.get(Uri.parse('$baseUrl/models'), headers: _headers(key)),
      timeout: timeout,
      onFailure: _failure,
      anyError: true,
      read: (json) => [
        for (final item in jsonObjectList(jsonObject(json)['data']))
          if (OpenRouterModel.tryParse(item) case final model?) model,
      ],
    );
    return models
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// One reply to [systemPrompt] and [userMessage]. [model] and
  /// [maxOutputTokens] override this client's defaults for this request.
  ///
  /// A reply with no text throws: [truncated] when the provider stopped it
  /// at the output limit, as a reasoning model can by reasoning until the
  /// limit (#735), otherwise "returned no generated content".
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    int? maxOutputTokens,
  }) async {
    final key = await _readKey();
    final (content, finish) = await requestJson(
      () => _httpClient.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: _headers(key),
        body: jsonEncode(_chatBody(
          model: model ?? this.model,
          messages: [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userMessage},
          ],
          temperature: temperature,
          maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
        )),
      ),
      timeout: timeout,
      onFailure: _failure,
      anyError: true,
      read: (json) => switch (json) {
        {'choices': [{'message': {'content': final String content}}, ...]} => (
            content,
            _finishOf(json)
          ),
        {'choices': [{'message': {'refusal': final String refusal}}, ...]}
            when provider.reportsRefusals && refusal.isNotEmpty =>
          throw _requests.refused(),
        _ => (null, _finishOf(json)),
      },
    );
    if (content == null || content.isEmpty) {
      if (finish == 'length') throw truncated;
      throw InferenceException('$_name returned no generated content');
    }
    return content;
  }

  /// The first choice's `finish_reason` in [json], or null.
  static Object? _finishOf(Object? json) => switch (json) {
        {'choices': [{'finish_reason': final Object? finish}, ...]} => finish,
        _ => null,
      };

  /// Streams assistant delta content directly from [provider].
  ///
  /// The key is loaded when the stream is created and is never included in
  /// the returned events. Cancelling the subscription cancels consumption of
  /// the underlying HTTP stream.
  ///
  /// [model], [temperature] and [maxOutputTokens] override this client's
  /// defaults for one request, for example with a campaign's model settings.
  ///
  /// [onUsage] is called with what the provider reports the request used,
  /// when it reports it, before the stream ends.
  Stream<String> streamGenerate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
  }) =>
      streamChat(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userMessage},
        ],
        model: model,
        temperature: temperature,
        maxOutputTokens: maxOutputTokens,
        onUsage: onUsage,
      );

  /// The code of the [InferenceException] a stream ends with when the
  /// provider stopped the reply at the output token limit.
  static const truncatedCode = 'provider_truncated';

  /// The code of the [InferenceException] a reply ends with when a paid
  /// provider's model declined to write it (#508).
  static const refusedCode = 'provider_refused';

  /// How long a stream is still read after a reply is cut off or refused,
  /// for the usage a provider sends in a later chunk (#524). The turn
  /// waits no longer than this for it.
  static const usageAfterCutOffWait = Duration(seconds: 5);

  /// The code of the [InferenceException] a request ends with when its
  /// abort trigger completed: the player pressed Stop or left (#526).
  static const abortedCode = 'provider_aborted';

  /// The error for a request its caller stopped (#526).
  static const aborted =
      InferenceException('The request was stopped', code: abortedCode);

  /// The error for a reply cut off at the output token limit.
  static const truncated = InferenceException(
      'The reply was cut off at the output token limit',
      code: truncatedCode);

  /// As [streamGenerate], for a prompt of several [messages], each a
  /// `role` (`system` or `user`) and its `content`, sent in order.
  ///
  /// With [lightReasoning], a model that reasons before it answers is asked
  /// to reason as little as it can (#481): its reasoning counts toward the
  /// output limit, and the player never sees it. It is asked in the
  /// provider's own form ([InferenceProvider.reasoning], #508); a provider
  /// with none gets the request as before.
  ///
  /// [onActivity] is called whenever the provider shows it is still working
  /// without sending reply text (#520): a reasoning chunk, or a keep-alive
  /// comment such as OpenRouter's `: OPENROUTER PROCESSING`. The reasoning
  /// itself is never given out.
  ///
  /// A reply is complete with `[DONE]` or a `finish_reason`; a stream that
  /// ends with neither throws `provider_disconnected` (#523). After a cut-off
  /// or a refusal the stream is read for up to [usageAfterCutOffWait] more,
  /// for its usage only, before the error is thrown (#524).
  ///
  /// When [abortTrigger] completes, the HTTP request is closed at once,
  /// whether it is waiting for headers or reading the reply, and the stream
  /// ends with [aborted] (#526). Cancelling the subscription alone takes
  /// effect only at the next reply text.
  Stream<String> streamChat({
    required List<Map<String, String>> messages,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
    bool lightReasoning = false,
    void Function()? onActivity,
    Future<void>? abortTrigger,
  }) async* {
    final key = await _readKey();
    final chosen = model ?? this.model;
    Future<http.StreamedResponse> request() => _requests.sendWithLightReasoning(
          model: chosen,
          lightReasoning: lightReasoning,
          send: (reasoning) => _httpClient.send(
            http.AbortableRequest(
                'POST', Uri.parse('$baseUrl/chat/completions'),
                abortTrigger: abortTrigger)
              ..headers.addAll(_headers(key))
              ..body = jsonEncode({
                ..._chatBody(
                  model: chosen,
                  messages: messages,
                  temperature: temperature ?? this.temperature,
                  maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
                ),
                'stream': true,
                ...reasoning,
                // Asks for the request's tokens (and OpenRouter's cost) in the
                // last chunk, in the form this provider understands.
                ..._usageRequest,
              }),
          ),
        );

    var response = await request();
    bool failed() => response.statusCode < 200 || response.statusCode >= 300;
    if (failed()) {
      final body = await _requests.errorBody(response);
      if (lightReasoning &&
          _requests.offRefused(chosen, response.statusCode, body)) {
        // A model that must reason: asked again for the lowest effort (#705).
        response = await request();
      } else {
        throw _requests.statusError(response.statusCode,
            body: body, headers: response.headers);
      }
    }
    if (failed()) {
      throw _requests.statusError(response.statusCode,
          body: await _requests.errorBody(response), headers: response.headers);
    }

    final malformed = InferenceException(
      '$_name returned malformed streaming data',
      code: 'provider_malformed_stream',
    );
    final disconnected = InferenceException('$_name stream disconnected',
        code: 'provider_disconnected');
    // A provider whose every chunk carries the usage so far (#508): only
    // the last is reported, once, so tokens are not counted twice.
    InferenceUsage? runningUsage;
    void reportRunningUsage() {
      final usage = runningUsage;
      runningUsage = null;
      if (usage != null) onUsage?.call(usage);
    }

    void readUsage(Map<String, dynamic> chunk) {
      if (onUsage == null) return;
      final usage = InferenceUsage.fromJson(chunk['usage'],
          readCost: provider.reportsCost);
      if (usage == null) return;
      if (provider.cumulativeUsage) {
        runningUsage = usage;
      } else {
        onUsage(usage);
      }
    }

    // A gap longer than [timeout] with no bytes ends the stream, so a
    // stalled reply cannot leave the caller waiting forever. The timeout
    // sits before the parser, so the parser stops with the error instead
    // of waiting on the stalled connection.
    //
    // The bytes pass through [bytes], so the connection can be stopped at
    // once (#524): the parser, cancelled alone, would hold it until its
    // next bytes arrive.
    StreamSubscription<List<int>>? reading;
    final bytes = StreamController<List<int>>();
    bytes
      ..onListen = () {
        reading = response.stream
            .timeout(timeout)
            .listen(bytes.add, onError: bytes.addError, onDone: bytes.close);
      }
      ..onPause = (() => reading?.pause())
      ..onResume = (() => reading?.resume())
      ..onCancel = (() => reading?.cancel());
    void stopReading() {
      reading?.cancel().ignore();
      if (!bytes.isClosed) bytes.close().ignore();
    }

    final events = StreamIterator(bytes.stream
        .transform(SseParser(onComment: (_) => onActivity?.call())));
    // How the reply ended, decided once the loop stops (#523, #524).
    var sawDone = false;
    var sawFinish = false;
    InferenceException? cutOff;
    Timer? usageWait;
    // Whether the stream has nothing left to cancel: it ended or failed.
    var closed = false;
    try {
      while (true) {
        final bool more;
        try {
          more = await events.moveNext();
        } catch (_) {
          closed = true;
          // After a cut-off, a failed stream only ends the wait for usage.
          if (cutOff == null) rethrow;
          break;
        }
        if (!more) {
          closed = true;
          break;
        }
        final payload = events.current.data.trim();
        if (payload == '[DONE]') {
          sawDone = true;
          break;
        }
        if (cutOff != null) {
          // After a cut-off only usage is read: text that follows is never
          // given out, and anything unreadable ends the wait (#524).
          try {
            final decoded = jsonDecode(payload);
            if (decoded is Map<String, dynamic>) readUsage(decoded);
          } on FormatException {
            break;
          }
          continue;
        }
        final decoded = jsonDecode(payload);
        if (decoded is! Map<String, dynamic>) throw malformed;
        if (decoded['error'] != null) {
          // Some providers report a limit inside a stream that began with
          // 200 (#448).
          if (streamErrorLimitKind(decoded['error']) case final kind?) {
            throw InferenceException.limitReached(_name, kind,
                retryAfter: parseRetryAfter(response.headers['retry-after']),
                paid: provider.paidAccount);
          }
          throw InferenceException('$_name returned a provider error',
              code: 'provider_stream_error');
        }
        final choices = decoded['choices'];
        if (choices != null && choices is! List) throw malformed;
        readUsage(decoded);
        // The final chunk can carry only usage, with no choices.
        if (choices == null || (choices as List).isEmpty) continue;
        final firstChoice = choices.first;
        final delta =
            firstChoice is Map<String, dynamic> ? firstChoice['delta'] : null;
        final content = delta is Map<String, dynamic> ? delta['content'] : null;
        if (content != null && content is! String) throw malformed;
        // The last text can come in the chunk that says the reply was cut
        // off: given out first, so a caller that keeps a cut-off reply has
        // all of it (#481).
        if (content is String && content.isNotEmpty) {
          yield content;
        } else if (_reasons(delta)) {
          onActivity?.call();
        }
        final finish = firstChoice is Map<String, dynamic>
            ? firstChoice['finish_reason']
            : null;
        if (finish != null) sawFinish = true;
        if (finish == 'length') {
          cutOff = truncated;
        } else if (provider.reportsRefusals &&
            (finish == 'content_filter' || _refuses(delta))) {
          cutOff = _requests.refused();
        }
        if (cutOff != null) {
          // Stopping the connection ends the pending read, so a stream that
          // stays open holds the reply no longer than the wait (#524).
          usageWait = Timer(usageAfterCutOffWait, stopReading);
        }
      }
    } on InferenceException {
      rethrow;
    } on http.RequestAbortedException {
      throw aborted;
    } on FormatException {
      throw malformed;
    } on TimeoutException {
      throw InferenceException('$_name stopped responding',
          code: 'provider_timeout');
    } catch (_) {
      throw disconnected;
    } finally {
      usageWait?.cancel();
      // As `await for` does, a stream left early is cancelled; the
      // connection is stopped first, so the cancel need not wait on it.
      stopReading();
      if (!closed) await events.cancel();
    }
    // Every way a reply ends is decided here (#523, #524).
    reportRunningUsage();
    if (cutOff case final error?) throw error;
    // A reply is complete only with [DONE] or a finish_reason: some
    // providers send no [DONE], but every one sends a finish_reason.
    if (!sawDone && !sawFinish) throw disconnected;
  }

  /// Whether a stream chunk's [delta] carries reasoning (#520): OpenRouter's
  /// `reasoning` and `reasoning_details`, or the `reasoning_content` other
  /// OpenAI-compatible providers send.
  static bool _reasons(Object? delta) =>
      delta is Map<String, dynamic> &&
      switch ((
        delta['reasoning'],
        delta['reasoning_content'],
        delta['reasoning_details'],
      )) {
        (final String text, _, _) when text.isNotEmpty => true,
        (_, final String text, _) when text.isNotEmpty => true,
        (_, _, final List details) when details.isNotEmpty => true,
        _ => false,
      };

  /// Whether a stream chunk's [delta] carries a refusal (#508).
  static bool _refuses(Object? delta) =>
      delta is Map<String, dynamic> &&
      delta['refusal'] is String &&
      (delta['refusal'] as String).isNotEmpty;

  /// What this client shares with every other API's client: errors,
  /// error bodies and the light-reasoning retry (#508).
  late final ProviderRequests _requests = ProviderRequests(provider,
      timeout: timeout, rejections: lightReasoningRejections);

  /// The chat body's model, messages, temperature (when [provider] is sent
  /// one) and output limit (in [provider]'s field), as [generate] and
  /// [streamChat] send them. [messages] are sent as [wireMessages] gives
  /// them for [model].
  Map<String, Object?> _chatBody({
    required String model,
    required List<Map<String, String>> messages,
    required double temperature,
    required int maxOutputTokens,
  }) =>
      {
        'model': model,
        'messages': wireMessages(provider, model, messages),
        if (provider.sendsTemperature) 'temperature': temperature,
        switch (provider.outputTokenField) {
          OutputTokenField.maxTokens => 'max_tokens',
          OutputTokenField.maxCompletionTokens => 'max_completion_tokens',
        }: maxOutputTokens,
      };

  /// [messages] as [provider] is sent them for [model] (#532): each its
  /// `role` and `content`, with the app's own cache key
  /// ([ChatMessage.cachedPrefixKey]) never sent.
  ///
  /// With [PromptCaching.anthropicModelParts] and an `anthropic/` model, a
  /// system message with a cached prefix is sent as text parts: the prefix
  /// with `cache_control: {type: ephemeral}`, then the rest, if any, with
  /// no marker. Every other message, model and provider gets plain text.
  static List<Map<String, Object>> wireMessages(InferenceProvider provider,
      String model, List<Map<String, String>> messages) {
    final marks = provider.promptCaching == PromptCaching.anthropicModelParts &&
        model.startsWith('anthropic/');
    return [
      for (final message in messages)
        {
          'role': message['role'] ?? 'user',
          'content': switch (cachedSplit(message)) {
            (final cached, final rest)
                when marks && message['role'] == 'system' =>
              [
                {
                  'type': 'text',
                  'text': cached,
                  'cache_control': {'type': 'ephemeral'},
                },
                if (rest.isNotEmpty) {'type': 'text', 'text': rest},
              ],
            _ => message['content'] ?? '',
          },
        },
    ];
  }

  /// [message]'s content split after its cached prefix (see
  /// [ChatMessage.cachedPrefixKey]): the prefix, then the rest, which keeps
  /// the blank line that joins them, so the two together are the content
  /// as it is. Null when the message has no usable prefix.
  static (String, String)? cachedSplit(Map<String, String> message) {
    final content = message['content'] ?? '';
    final length = int.tryParse(message[ChatMessage.cachedPrefixKey] ?? '');
    if (length == null || length <= 0 || length > content.length) return null;
    return (content.substring(0, length), content.substring(length));
  }

  /// Releases the HTTP client this object created. A client passed in by
  /// the caller is left open for the caller to close.
  void close() {
    if (_ownsHttpClient) _httpClient.close();
  }

  /// The body field that asks [provider] for a streamed request's usage.
  /// Only OpenRouter is sent its own `usage` field: some providers reject
  /// fields they do not know.
  Map<String, Object> get _usageRequest => switch (provider.streamUsage) {
        StreamUsageRequest.openRouter => {
            'usage': {'include': true},
          },
        StreamUsageRequest.streamOptions => {
            'stream_options': {'include_usage': true},
          },
        StreamUsageRequest.none => const {},
      };

  /// No `Authorization` header without a key: a provider saved without
  /// one (#447) is sent none, never an empty one.
  Map<String, String> _headers(String? key) => {
        if (key != null && key.isNotEmpty) 'Authorization': 'Bearer $key',
        'Content-Type': 'application/json',
        ...provider.extraHeaders,
      };

  /// The key to send: null, with nothing read, for a provider that needs
  /// none (#447).
  Future<String?> _readKey() async {
    if (!provider.needsKey) return null;
    final key = await _readStoredKey();
    if (key == null || key.isEmpty) {
      throw InferenceException('$_name key is not configured',
          code: InferenceException.keyMissing);
    }
    return key;
  }

  /// The error for a request that failed, as [ProviderRequests.failure].
  InferenceException _failure(FailedRequest failure) =>
      _requests.failure(failure);
}

/// The models each provider rejected the light-reasoning fields for, by
/// provider ID and model (#525). `AppServices` keeps one for the app and
/// gives it to every client it builds: the model router builds a new
/// client each turn, so a memory kept by one client was lost the next
/// turn. It is not saved: after a restart a model is tried once more.
class LightReasoningRejections {
  final _rejected = <(String, String)>{};

  /// Whether [model] on [providerId] rejected the fields.
  bool contains(String providerId, String model) =>
      _rejected.contains((providerId, model));

  /// Remembers that [model] on [providerId] rejected the fields.
  void add(String providerId, String model) =>
      _rejected.add((providerId, model));
}

/// What every chat client for [provider] shares, whatever API it speaks
/// (#508): the errors it throws, how it reads an error body, and the
/// one-time retry without light-reasoning fields. `AnthropicClient` uses it
/// as [InferenceClient] does.
class ProviderRequests {
  ProviderRequests(this.provider,
      {required this.timeout, LightReasoningRejections? rejections})
      : _rejections = rejections ?? LightReasoningRejections();

  final InferenceProvider provider;

  /// How long to wait for a response.
  final Duration timeout;

  String get _name => provider.name;

  /// The models that rejected the light-reasoning fields: they are sent the
  /// request without them from then on (#508), by every client that shares
  /// this memory (#525).
  final LightReasoningRejections _rejections;

  /// The error for a reply [provider] declined to write (#508).
  InferenceException refused() => InferenceException(
      '$_name declined to write this reply. Try rewording your action, or '
      'choose another model.',
      code: InferenceClient.refusedCode);

  /// Sends a streamed request with [send], given the light-reasoning body
  /// fields for [model] when [lightReasoning] (empty otherwise).
  ///
  /// A provider other than OpenRouter that answers 400 to a request that
  /// carried those fields is asked once more without them, and [model] is
  /// remembered so later requests skip them (#508, #525): a model the bundled
  /// table does not know, or a newer one, still plays. OpenRouter answers
  /// 400 to a model that must reason when reasoning is turned off: it is
  /// asked once more for the lowest effort, and [model] is remembered so
  /// later requests ask for that (#705). Nothing else is retried.
  Future<http.StreamedResponse> sendWithLightReasoning({
    required String model,
    required bool lightReasoning,
    required Future<http.StreamedResponse> Function(
            Map<String, Object> reasoning)
        send,
  }) async {
    final rejected = _rejections.contains(provider.id, model);
    final routed = provider.reasoning == ReasoningControl.openRouter;
    // OpenRouter is asked to turn reasoning off; a model that refuses is
    // asked for the lowest effort from then on (#705). Any other provider
    // that rejects the fields is sent none.
    final fields = lightReasoning && (routed || !rejected)
        ? lightReasoningFields(provider.reasoning, model, offRefused: rejected)
        : const <String, Object>{};
    final response = await open(() => send(fields));
    // OpenRouter's 400 is read by the caller, which asks again if it is
    // about reasoning (see [offRefused]).
    if (response.statusCode != 400 || fields.isEmpty || routed) {
      return response;
    }
    try {
      await response.stream.drain<void>();
    } catch (_) {
      // The status is what matters.
    }
    _rejections.add(provider.id, model);
    return open(() => send(const {}));
  }

  /// Whether [body], the answer to a request that turned reasoning off, says
  /// [model] must reason (#705). OpenRouter only. It is then remembered, so
  /// the request is sent again, and later ones, with the lowest effort
  /// (`lightReasoningFields`' `offRefused`). Any other 400, such as a prompt
  /// too long for the model, is not.
  bool offRefused(String model, int status, String body) {
    if (provider.reasoning != ReasoningControl.openRouter ||
        status != 400 ||
        _rejections.contains(provider.id, model) ||
        !body.toLowerCase().contains('reasoning')) {
      return false;
    }
    _rejections.add(provider.id, model);
    return true;
  }

  /// Sends a streamed request with [timeout], as an [InferenceException]
  /// when it gets no response. A request its abort trigger stopped throws
  /// [InferenceClient.aborted], never a network error (#526).
  Future<http.StreamedResponse> open(
      Future<http.StreamedResponse> Function() send) async {
    try {
      return await sendWithTimeout(
        send,
        timeout: timeout,
        anyError: true,
        onFailure: (failure) => this.failure(FailedRequest(switch (failure) {
          HttpFailure.timeout => RequestFailure.timeout,
          HttpFailure.unreachable => RequestFailure.unreachable,
        })),
      );
    } on http.RequestAbortedException {
      throw InferenceClient.aborted;
    }
  }

  /// The error for an HTTP error [status]: [InferenceException.forStatus],
  /// worded for a paid account when [provider] is one.
  InferenceException statusError(int status,
          {String body = '', Map<String, String> headers = const {}}) =>
      InferenceException.forStatus(status, _name,
          body: body,
          retryAfter: parseRetryAfter(headers['retry-after']),
          paid: provider.paidAccount);

  /// The start of an error reply's body, read only to tell a limit apart
  /// (#448), or a prompt too long for the model's context (#531): for
  /// [statuses], by default 400, 402, 403, 413 and 429. Any other body is
  /// drained unread. Never shown or logged.
  Future<String> errorBody(http.StreamedResponse response,
      {Set<int> statuses = const {400, 402, 403, 413, 429}}) async {
    if (!statuses.contains(response.statusCode)) {
      try {
        await response.stream.drain<void>();
      } catch (_) {
        // The status is what matters.
      }
      return '';
    }
    try {
      final bytes = <int>[];
      await for (final chunk in response.stream.timeout(timeout)) {
        bytes.addAll(chunk);
        if (bytes.length >= _errorBodyLimit) break;
      }
      return utf8.decode(bytes.take(_errorBodyLimit).toList(),
          allowMalformed: true);
    } catch (_) {
      return '';
    }
  }

  static const _errorBodyLimit = 16 * 1024;

  /// The error for a request that failed: [statusError] for an HTTP error
  /// status, and a fixed message otherwise.
  InferenceException failure(FailedRequest failure) => switch (failure.reason) {
        RequestFailure.timeout => InferenceException('$_name request timed out',
            code: 'provider_timeout'),
        RequestFailure.unreachable => InferenceException(
            'Unable to reach $_name',
            code: 'provider_network'),
        RequestFailure.status => statusError(failure.statusCode!,
            body: failure.response?.body ?? '',
            headers: failure.response?.headers ?? const {}),
        RequestFailure.malformed => InferenceException(
            '$_name returned an unreadable reply',
            code: 'provider_malformed_response'),
      };
}
