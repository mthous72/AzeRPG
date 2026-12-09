import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'secure_key_store.dart';
import 'sse_parser.dart';

class OpenRouterException implements Exception {
  const OpenRouterException(this.message);

  final String message;

  @override
  String toString() => 'OpenRouterException: $message';
}

class OpenRouterClient {
  OpenRouterClient({
    required SecureKeyStore keyStore,
    http.Client? httpClient,
    this.baseUrl = 'https://openrouter.ai/api/v1',
    this.model = 'openai/gpt-4o-mini',
    this.temperature = 0.7,
    this.maxOutputTokens = 2048,
    this.timeout = const Duration(seconds: 30),
  })  : _keyStore = keyStore,
        _ownsHttpClient = httpClient == null,
        _httpClient = httpClient ?? http.Client();

  final SecureKeyStore _keyStore;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final String baseUrl;
  final String model;
  final double temperature;
  final int maxOutputTokens;
  final Duration timeout;

  /// Checks the stored key against OpenRouter's authenticated `/key` endpoint.
  ///
  /// Returns false when OpenRouter rejects the key (401/403). Throws
  /// [OpenRouterException] when OpenRouter cannot be reached or fails, so
  /// callers can tell a bad key apart from a temporary outage.
  Future<bool> testConnection() async {
    final key = await _readKey();
    final http.Response response;
    try {
      response = await _httpClient
          .get(Uri.parse('$baseUrl/key'), headers: _headers(key))
          .timeout(timeout);
    } catch (_) {
      throw const OpenRouterException('Unable to reach OpenRouter');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      return false;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const OpenRouterException(
        'OpenRouter is unavailable; try again later',
      );
    }
    return true;
  }

  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
  }) async {
    final key = await _readKey();
    final response = await _send(
      () => _httpClient.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: {..._headers(key), 'Content-Type': 'application/json'},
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
    );

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    final firstChoice = choices?.firstOrNull as Map<String, dynamic>?;
    final message = firstChoice?['message'] as Map<String, dynamic>?;
    final content = message?['content'] as String?;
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
  Stream<String> streamGenerate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    double? temperature,
    int? maxOutputTokens,
  }) async* {
    final key = await _readKey();
    late http.StreamedResponse response;
    try {
      response = await _httpClient
          .send(
            http.Request('POST', Uri.parse('$baseUrl/chat/completions'))
              ..headers.addAll({
                ..._headers(key),
                'Content-Type': 'application/json',
              })
              ..body = jsonEncode({
                'model': model ?? this.model,
                'messages': [
                  {'role': 'system', 'content': systemPrompt},
                  {'role': 'user', 'content': userMessage},
                ],
                'temperature': temperature ?? this.temperature,
                'max_tokens': maxOutputTokens ?? this.maxOutputTokens,
                'stream': true,
              }),
          )
          .timeout(timeout);
    } on OpenRouterException {
      rethrow;
    } on TimeoutException {
      throw const OpenRouterException('OpenRouter request timed out');
    } catch (_) {
      throw const OpenRouterException('Unable to reach OpenRouter');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.stream.drain();
      throw const OpenRouterException('OpenRouter request failed');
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
          );
        }
        if (decoded['error'] != null) {
          throw const OpenRouterException(
              'OpenRouter returned a provider error');
        }
        final choices = decoded['choices'];
        if (choices != null && choices is! List) {
          throw const OpenRouterException(
            'OpenRouter returned malformed streaming data',
          );
        }
        // The final chunk can carry only usage, with no choices.
        if (choices == null || (choices as List).isEmpty) continue;
        final firstChoice = choices.first;
        if (firstChoice is Map<String, dynamic> &&
            firstChoice['finish_reason'] == 'length') {
          throw const OpenRouterException(
              'The reply was cut off at the output token limit');
        }
        final delta =
            firstChoice is Map<String, dynamic> ? firstChoice['delta'] : null;
        final content = delta is Map<String, dynamic> ? delta['content'] : null;
        if (content != null && content is! String) {
          throw const OpenRouterException(
            'OpenRouter returned malformed streaming data',
          );
        }
        if (content is String && content.isNotEmpty) yield content;
      }
    } on OpenRouterException {
      rethrow;
    } on FormatException {
      throw const OpenRouterException(
        'OpenRouter returned malformed streaming data',
      );
    } on TimeoutException {
      throw const OpenRouterException('OpenRouter stopped responding');
    } catch (_) {
      throw const OpenRouterException('OpenRouter stream disconnected');
    }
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
      throw const OpenRouterException('OpenRouter key is not configured');
    }
    return key;
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw const OpenRouterException('OpenRouter request failed');
      }
      return response;
    } on OpenRouterException {
      rethrow;
    } catch (_) {
      throw const OpenRouterException('Unable to reach OpenRouter');
    }
  }
}
