import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'inference_provider.dart';
import 'json_http.dart';
import 'network_timeouts.dart';
import 'openrouter_models.dart';
import 'rate_limits.dart';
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
  }) =>
      InferenceException(
        rateLimitMessage(
            provider: provider,
            kind: kind,
            retryAfter: retryAfter,
            limits: limits),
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

  /// The error for an HTTP error [status] from [provider] (a name): a
  /// message the player can act on and the matching category. [body] is
  /// only read to tell a free limit apart (#448), never shown; [retryAfter]
  /// is the wait the provider asked for.
  static InferenceException forStatus(int status, String provider,
      {String body = '', Duration? retryAfter}) {
    if (limitKindOf(status, body) case final kind?) {
      return InferenceException.limitReached(provider, kind,
          httpStatus: status, retryAfter: retryAfter);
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
    return InferenceException(message, code: code, httpStatus: status);
  }

  @override
  String toString() => 'InferenceException: $message';
}

/// What a provider reported one request used: its tokens, and, where the
/// provider reports it, what it cost in US dollars.
class InferenceUsage {
  const InferenceUsage({
    required this.promptTokens,
    required this.completionTokens,
    this.cost,
  });

  final int promptTokens;
  final int completionTokens;

  /// Null when the provider did not report a cost.
  final double? cost;

  /// The usage in a stream chunk's `usage` object, or null when it holds
  /// none that can be read. [readCost] false ignores any `cost`, for a
  /// provider that does not report one in US dollars.
  static InferenceUsage? fromJson(Object? json, {bool readCost = true}) {
    if (json is! Map<String, dynamic>) return null;
    final prompt = json['prompt_tokens'];
    final completion = json['completion_tokens'];
    final cost = readCost ? json['cost'] : null;
    if (prompt is! int && completion is! int && cost is! num) return null;
    return InferenceUsage(
      promptTokens: prompt is int ? prompt : 0,
      completionTokens: completion is int ? completion : 0,
      cost: cost is num ? cost.toDouble() : null,
    );
  }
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
  })  : timeout = timeout ?? NetworkTimeouts.standard.openRouter,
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

  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
  }) async {
    final key = await _readKey();
    final content = await requestJson(
      () => _httpClient.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: _headers(key),
        body: jsonEncode({
          'model': model ?? this.model,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userMessage},
          ],
          'temperature': temperature,
          'max_tokens': maxOutputTokens,
        }),
      ),
      timeout: timeout,
      onFailure: _failure,
      anyError: true,
      read: (json) => switch (json) {
        {'choices': [{'message': {'content': final String content}}, ...]} =>
          content,
        _ => null,
      },
    );
    if (content == null || content.isEmpty) {
      throw InferenceException('$_name returned no generated content');
    }
    return content;
  }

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

  /// As [streamGenerate], for a prompt of several [messages], each a
  /// `role` (`system` or `user`) and its `content`, sent in order.
  ///
  /// With [lightReasoning], a model that reasons before it answers is asked
  /// to reason as little as it can (#481): its reasoning counts toward the
  /// output limit, and the player never sees it. Only OpenRouter is asked;
  /// other providers get the request as before.
  Stream<String> streamChat({
    required List<Map<String, String>> messages,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
    bool lightReasoning = false,
  }) async* {
    final key = await _readKey();
    final response = await sendWithTimeout(
      () => _httpClient.send(
        http.Request('POST', Uri.parse('$baseUrl/chat/completions'))
          ..headers.addAll(_headers(key))
          ..body = jsonEncode({
            'model': model ?? this.model,
            'messages': messages,
            'temperature': temperature ?? this.temperature,
            'max_tokens': maxOutputTokens ?? this.maxOutputTokens,
            'stream': true,
            // "minimal", not "none": a model that must reason refuses
            // "none" (OpenRouter's reasoning tokens guide).
            if (lightReasoning &&
                provider.id == InferenceProvider.openRouter.id)
              'reasoning': {'effort': 'minimal'},
            // Asks for the request's tokens (and OpenRouter's cost) in the
            // last chunk, in the form this provider understands.
            ..._usageRequest,
          }),
      ),
      timeout: timeout,
      anyError: true,
      onFailure: (failure) => _failure(FailedRequest(switch (failure) {
        HttpFailure.timeout => RequestFailure.timeout,
        HttpFailure.unreachable => RequestFailure.unreachable,
      })),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _statusError(response.statusCode,
          body: await _errorBody(response), headers: response.headers);
    }

    final malformed = InferenceException(
      '$_name returned malformed streaming data',
      code: 'provider_malformed_stream',
    );
    try {
      // A gap longer than [timeout] with no bytes ends the stream, so a
      // stalled reply cannot leave the caller waiting forever. The timeout
      // sits before the parser, so the parser stops with the error instead
      // of waiting on the stalled connection.
      await for (final event
          in response.stream.timeout(timeout).transform(const SseParser())) {
        final payload = event.data.trim();
        if (payload == '[DONE]') return;
        final decoded = jsonDecode(payload);
        if (decoded is! Map<String, dynamic>) throw malformed;
        if (decoded['error'] != null) {
          // Some providers report a limit inside a stream that began with
          // 200 (#448).
          if (streamErrorLimitKind(decoded['error']) case final kind?) {
            throw InferenceException.limitReached(_name, kind,
                retryAfter: parseRetryAfter(response.headers['retry-after']));
          }
          throw InferenceException('$_name returned a provider error',
              code: 'provider_stream_error');
        }
        final choices = decoded['choices'];
        if (choices != null && choices is! List) throw malformed;
        if (onUsage != null) {
          final usage = InferenceUsage.fromJson(decoded['usage'],
              readCost: provider.reportsCost);
          if (usage != null) onUsage(usage);
        }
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
        if (content is String && content.isNotEmpty) yield content;
        if (firstChoice is Map<String, dynamic> &&
            firstChoice['finish_reason'] == 'length') {
          throw const InferenceException(
              'The reply was cut off at the output token limit',
              code: truncatedCode);
        }
      }
    } on InferenceException {
      rethrow;
    } on FormatException {
      throw malformed;
    } on TimeoutException {
      throw InferenceException('$_name stopped responding',
          code: 'provider_timeout');
    } catch (_) {
      throw InferenceException('$_name stream disconnected',
          code: 'provider_disconnected');
    }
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

  InferenceException _statusError(int status,
          {String body = '', Map<String, String> headers = const {}}) =>
      InferenceException.forStatus(status, _name,
          body: body, retryAfter: parseRetryAfter(headers['retry-after']));

  /// The start of an error reply's body, read only to tell a free limit
  /// apart (#448): for 402, 403 and 429. Any other body is drained unread.
  /// Never shown or logged.
  Future<String> _errorBody(http.StreamedResponse response) async {
    if (!const {402, 403, 429}.contains(response.statusCode)) {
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

  /// The error for a request that failed: [InferenceException.forStatus]
  /// for an HTTP error status, and a fixed message otherwise.
  InferenceException _failure(FailedRequest failure) =>
      switch (failure.reason) {
        RequestFailure.timeout => InferenceException('$_name request timed out',
            code: 'provider_timeout'),
        RequestFailure.unreachable => InferenceException(
            'Unable to reach $_name',
            code: 'provider_network'),
        RequestFailure.status => _statusError(failure.statusCode!,
            body: failure.response?.body ?? '',
            headers: failure.response?.headers ?? const {}),
        RequestFailure.malformed => InferenceException(
            '$_name returned an unreadable reply',
            code: 'provider_malformed_response'),
      };
}
