import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'json_http.dart';
import 'network_timeouts.dart';
import 'openrouter_models.dart';
import 'secure_key_store.dart';
import 'sse_parser.dart';

class OpenRouterException implements Exception {
  const OpenRouterException(this.message,
      {this.code = 'provider_error', this.httpStatus});

  /// Safe to show the player: fixed text, never an upstream body.
  final String message;

  /// A stable category for diagnostics. The names match the backend's error
  /// codes (docs/operations/observability.md).
  final String code;

  /// OpenRouter's HTTP status, when it answered with an error.
  final int? httpStatus;

  /// The [code] when no key is saved, so nothing was sent.
  static const keyMissing = 'provider_key_missing';

  @override
  String toString() => 'OpenRouterException: $message';
}

/// What OpenRouter reported one request used: its tokens, and what it cost
/// in US dollars at the price of the model that answered.
class OpenRouterUsage {
  const OpenRouterUsage({
    required this.promptTokens,
    required this.completionTokens,
    this.cost,
  });

  final int promptTokens;
  final int completionTokens;

  /// Null when OpenRouter did not report a cost.
  final double? cost;

  /// The usage in a stream chunk's `usage` object, or null when it holds
  /// none that can be read.
  static OpenRouterUsage? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final prompt = json['prompt_tokens'];
    final completion = json['completion_tokens'];
    final cost = json['cost'];
    if (prompt is! int && completion is! int && cost is! num) return null;
    return OpenRouterUsage(
      promptTokens: prompt is int ? prompt : 0,
      completionTokens: completion is int ? completion : 0,
      cost: cost is num ? cost.toDouble() : null,
    );
  }
}

/// The OpenRouter API the app talks to. Set at build time with
/// `--dart-define=AZERPG_OPENROUTER_BASE_URL=<url>` only for a smoke run
/// against a fake (see docs/operations/release-recovery-smoke.md): the
/// player's key goes there.
const configuredOpenRouterBaseUrl = String.fromEnvironment(
  'AZERPG_OPENROUTER_BASE_URL',
  defaultValue: 'https://openrouter.ai/api/v1',
);

class OpenRouterClient {
  OpenRouterClient({
    required SecureKeyStore keyStore,
    http.Client? httpClient,
    this.baseUrl = 'https://openrouter.ai/api/v1',
    this.model = defaultModel,
    this.temperature = defaultTemperature,
    this.maxOutputTokens = defaultMaxOutputTokens,
    Duration? timeout,
  })  : timeout = timeout ?? NetworkTimeouts.standard.openRouter,
        _keyStore = keyStore,
        _ownsHttpClient = httpClient == null,
        _httpClient = httpClient ?? http.Client();

  final SecureKeyStore _keyStore;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final String baseUrl;
  final String model;
  final double temperature;
  final int maxOutputTokens;

  /// How long to wait for a response, and between two parts of a stream.
  final Duration timeout;

  /// Checks the stored key against OpenRouter's authenticated `/key` endpoint.
  ///
  /// Returns false when OpenRouter rejects the key (401/403). Throws
  /// [OpenRouterException] when OpenRouter cannot be reached or fails, so
  /// callers can tell a bad key apart from a temporary outage.
  Future<bool> testConnection() async {
    final key = await _readKey();
    final response = await sendChecked(
      () => _httpClient.get(Uri.parse('$baseUrl/key'), headers: _headers(key)),
      timeout: timeout,
      onFailure: _failure,
      accept: (status) => isSuccessStatus(status) || _rejectsKey(status),
      anyError: true,
    );
    return !_rejectsKey(response.statusCode);
  }

  static bool _rejectsKey(int status) => status == 401 || status == 403;

  /// The models OpenRouter offers, from its `/models` list, sorted by name.
  ///
  /// Asked with the stored key, so a player with no key saved gets
  /// [OpenRouterException.keyMissing] and nothing is sent. Items with no ID
  /// are skipped.
  Future<List<OpenRouterModel>> listModels() async {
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
  }) async {
    final key = await _readKey();
    final content = await requestJson(
      () => _httpClient.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: _headers(key),
        body: jsonEncode({
          'model': model,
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
      throw const OpenRouterException(
          'OpenRouter returned no generated content');
    }
    return content;
  }

  /// Streams assistant delta content directly from OpenRouter.
  ///
  /// The key is loaded when the stream is created and is never included in
  /// the returned events. Cancelling the subscription cancels consumption of
  /// the underlying HTTP stream.
  ///
  /// [model], [temperature] and [maxOutputTokens] override this client's
  /// defaults for one request, for example with a campaign's model settings.
  ///
  /// [onUsage] is called with what OpenRouter reports the request used,
  /// when it reports it, before the stream ends.
  Stream<String> streamGenerate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(OpenRouterUsage usage)? onUsage,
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

  /// As [streamGenerate], for a prompt of several [messages], each a
  /// `role` (`system` or `user`) and its `content`, sent in order.
  Stream<String> streamChat({
    required List<Map<String, String>> messages,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(OpenRouterUsage usage)? onUsage,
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
            // Asks for the request's tokens and cost in the last chunk.
            'usage': {'include': true},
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
      await response.stream.drain();
      throw statusError(response.statusCode);
    }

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
        if (decoded is! Map<String, dynamic>) {
          throw const OpenRouterException(
            'OpenRouter returned malformed streaming data',
            code: 'provider_malformed_stream',
          );
        }
        if (decoded['error'] != null) {
          throw const OpenRouterException(
              'OpenRouter returned a provider error',
              code: 'provider_stream_error');
        }
        final choices = decoded['choices'];
        if (choices != null && choices is! List) {
          throw const OpenRouterException(
            'OpenRouter returned malformed streaming data',
            code: 'provider_malformed_stream',
          );
        }
        if (onUsage != null) {
          if (OpenRouterUsage.fromJson(decoded['usage']) case final usage?) {
            onUsage(usage);
          }
        }
        // The final chunk can carry only usage, with no choices.
        if (choices == null || (choices as List).isEmpty) continue;
        final firstChoice = choices.first;
        if (firstChoice is Map<String, dynamic> &&
            firstChoice['finish_reason'] == 'length') {
          throw const OpenRouterException(
              'The reply was cut off at the output token limit',
              code: 'provider_truncated');
        }
        final delta =
            firstChoice is Map<String, dynamic> ? firstChoice['delta'] : null;
        final content = delta is Map<String, dynamic> ? delta['content'] : null;
        if (content != null && content is! String) {
          throw const OpenRouterException(
            'OpenRouter returned malformed streaming data',
            code: 'provider_malformed_stream',
          );
        }
        if (content is String && content.isNotEmpty) yield content;
      }
    } on OpenRouterException {
      rethrow;
    } on FormatException {
      throw const OpenRouterException(
        'OpenRouter returned malformed streaming data',
        code: 'provider_malformed_stream',
      );
    } on TimeoutException {
      throw const OpenRouterException('OpenRouter stopped responding',
          code: 'provider_timeout');
    } catch (_) {
      throw const OpenRouterException('OpenRouter stream disconnected',
          code: 'provider_disconnected');
    }
  }

  /// The error for an HTTP error status: a message the player can act on and
  /// the matching category.
  static OpenRouterException statusError(int status) {
    final (message, code) = switch (status) {
      401 || 403 => (
          'OpenRouter rejected the key. Check it in OpenRouter settings.',
          'provider_auth'
        ),
      402 => (
          'Your OpenRouter account is out of credit.',
          'provider_payment_required'
        ),
      408 => ('OpenRouter request timed out', 'provider_timeout'),
      429 => (
          'OpenRouter is limiting requests. Wait a moment and retry.',
          'provider_rate_limited'
        ),
      >= 500 => (
          'OpenRouter is unavailable. Try again shortly.',
          'provider_unavailable'
        ),
      _ => ('OpenRouter request failed', 'provider_rejected'),
    };
    return OpenRouterException(message, code: code, httpStatus: status);
  }

  /// Releases the HTTP client this object created. A client passed in by
  /// the caller is left open for the caller to close.
  void close() {
    if (_ownsHttpClient) _httpClient.close();
  }

  Map<String, String> _headers(String key) {
    return {
      'Authorization': 'Bearer $key',
      'Content-Type': 'application/json',
      'X-Title': 'AzeRPG',
    };
  }

  Future<String> _readKey() async {
    final key = await _keyStore.readOpenRouterKey();
    if (key == null || key.isEmpty) {
      throw const OpenRouterException('OpenRouter key is not configured',
          code: OpenRouterException.keyMissing);
    }
    return key;
  }

  /// The error for a request that failed: [statusError] for an HTTP error
  /// status, and a fixed message otherwise.
  static OpenRouterException _failure(FailedRequest failure) =>
      switch (failure.reason) {
        RequestFailure.timeout => const OpenRouterException(
            'OpenRouter request timed out',
            code: 'provider_timeout'),
        RequestFailure.unreachable => const OpenRouterException(
            'Unable to reach OpenRouter',
            code: 'provider_network'),
        RequestFailure.status => statusError(failure.statusCode!),
        RequestFailure.malformed => const OpenRouterException(
            'OpenRouter returned an unreadable reply',
            code: 'provider_malformed_response'),
      };
}
