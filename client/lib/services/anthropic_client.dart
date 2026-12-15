/// The chat client for Anthropic's own Messages API (#508, ADR-015).
///
/// Anthropic's OpenAI-compatible endpoint cannot turn thinking down, so the
/// app speaks the native API. [AnthropicClient] is an [InferenceClient], so
/// the model router and every caller keep using one type.
///
/// Docs checked 2026-12-12:
/// - https://platform.claude.com/docs/en/api/messages
/// - https://platform.claude.com/docs/en/build-with-claude/streaming
/// - https://platform.claude.com/docs/en/build-with-claude/handling-stop-reasons
/// - https://platform.claude.com/docs/en/api/errors
/// - https://platform.claude.com/docs/en/api/models/list
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'inference_client.dart';
import 'json_http.dart';
import 'openrouter_models.dart';
import 'rate_limits.dart';
import 'sse_parser.dart';

/// The `anthropic-version` header every request carries: the long-stable
/// version. The app never sends a temperature, so the newer version's
/// stricter rules do not matter here.
const anthropicApiVersion = '2023-06-01';

/// Speaks Anthropic's Messages API for [provider] ([InferenceProvider.anthropic]).
///
/// The key goes only in `x-api-key`, never in an `Authorization` header, and
/// only to [provider]'s base URL.
class AnthropicClient extends InferenceClient {
  factory AnthropicClient({
    required InferenceProvider provider,
    required ProviderKeyReader readKey,
    http.Client? httpClient,
    String model = defaultModel,
    double temperature = defaultTemperature,
    int maxOutputTokens = defaultMaxOutputTokens,
    Duration? timeout,
    LightReasoningRejections? lightReasoningRejections,
  }) =>
      AnthropicClient._(
        provider: provider,
        readKey: readKey,
        httpClient: httpClient ?? http.Client(),
        ownsHttpClient: httpClient == null,
        model: model,
        temperature: temperature,
        maxOutputTokens: maxOutputTokens,
        timeout: timeout,
        lightReasoningRejections: lightReasoningRejections,
      );

  AnthropicClient._({
    required super.provider,
    required super.readKey,
    required http.Client super.httpClient,
    required bool ownsHttpClient,
    required super.model,
    required super.temperature,
    required super.maxOutputTokens,
    super.timeout,
    super.lightReasoningRejections,
  })  : _readStoredKey = readKey,
        _http = httpClient,
        _ownsHttp = ownsHttpClient;

  final ProviderKeyReader _readStoredKey;
  final http.Client _http;
  final bool _ownsHttp;

  late final ProviderRequests _requests = ProviderRequests(provider,
      timeout: timeout, rejections: lightReasoningRejections);

  @override
  void close() {
    if (_ownsHttp) _http.close();
  }

  /// The stored key: throws [InferenceException.keyMissing], with nothing
  /// sent, when none is saved.
  Future<String> _readKey() async {
    final key = await _readStoredKey();
    if (key == null || key.isEmpty) {
      throw InferenceException('$_name key is not configured',
          code: InferenceException.keyMissing);
    }
    return key;
  }

  /// The most `/models` pages [listModels] reads.
  static const maxModelPages = 5;

  String get _name => provider.name;

  Map<String, String> _headers(String? key) => {
        if (key != null && key.isNotEmpty) 'x-api-key': key,
        'anthropic-version': anthropicApiVersion,
        'content-type': 'application/json',
        ...provider.extraHeaders,
      };

  /// [messages], each a `role` and its `content`, in the Messages API's
  /// form: every `system` message joined (with a blank line) into the
  /// top-level system prompt, and the rest in order, with messages of the
  /// same role in a row joined into one. Nothing is added: a prompt whose
  /// first message is not the player's is sent as it is.
  ///
  /// The system prompt is text, or, when a system message has a cached
  /// prefix (see `ChatMessage.cachedPrefix`, #532), a list of text blocks
  /// whose texts joined are that same text: the last cached prefix ends
  /// the one block marked `cache_control: {type: ephemeral}`, and what
  /// follows it is sent unmarked, so the per-turn text is never cached.
  static (Object, List<Map<String, String>>) toMessages(
      List<Map<String, String>> messages) {
    // The system text, in pieces, and where its cached text ends.
    final system = StringBuffer();
    int? cachedEnd;
    final turns = <Map<String, String>>[];
    for (final message in messages) {
      final role = message['role'] ?? 'user';
      final content = message['content'] ?? '';
      if (role == 'system') {
        if (system.isNotEmpty) system.write('\n\n');
        if (InferenceClient.cachedSplit(message) case (final cached, _)) {
          cachedEnd = system.length + cached.length;
        }
        system.write(content);
      } else if (turns.isNotEmpty && turns.last['role'] == role) {
        turns.last = {
          'role': role,
          'content': '${turns.last['content']}\n\n$content',
        };
      } else {
        turns.add({'role': role, 'content': content});
      }
    }
    final text = system.toString();
    if (cachedEnd == null) return (text, turns);
    final rest = text.substring(cachedEnd);
    return (
      [
        {
          'type': 'text',
          'text': text.substring(0, cachedEnd),
          'cache_control': {'type': 'ephemeral'},
        },
        if (rest.isNotEmpty) {'type': 'text', 'text': rest},
      ],
      turns,
    );
  }

  /// A Messages API body. No temperature, top_p or top_k: Claude models
  /// with thinking reject them.
  Map<String, Object> _body({
    required String model,
    required List<Map<String, String>> messages,
    required int maxOutputTokens,
  }) {
    final (system, turns) = toMessages(messages);
    return {
      'model': model,
      if (system is! String || system.isNotEmpty) 'system': system,
      'messages': turns,
      'max_tokens': maxOutputTokens,
    };
  }

  @override
  Future<bool> testConnection() async {
    final key = await _readKey();
    final response = await sendChecked(
      () => _http.get(Uri.parse('$baseUrl/models?limit=1'),
          headers: _headers(key)),
      timeout: timeout,
      onFailure: _failure,
      accept: (status) =>
          isSuccessStatus(status) || status == 401 || status == 403,
      anyError: true,
    );
    return response.statusCode != 401 && response.statusCode != 403;
  }

  @override
  Future<List<OpenRouterModel>> listModels() async {
    final key = await _readKey();
    final models = <OpenRouterModel>[];
    String? after;
    for (var page = 0; page < maxModelPages; page++) {
      final uri = Uri.parse('$baseUrl/models').replace(queryParameters: {
        'limit': '1000',
        if (after != null) 'after_id': after,
      });
      final (items, more) = await requestJson(
        () => _http.get(uri, headers: _headers(key)),
        timeout: timeout,
        onFailure: _failure,
        anyError: true,
        read: (json) {
          final object = jsonObject(json);
          final last = object['last_id'];
          return (
            jsonObjectList(object['data']),
            object['has_more'] == true && last is String && last.isNotEmpty
                ? last
                : null,
          );
        },
      );
      for (final item in items) {
        final id = item['id'];
        if (id is! String || id.trim().isEmpty) continue;
        final name = item['display_name'];
        final context = item['max_input_tokens'];
        models.add(OpenRouterModel(
          id: id,
          name: name is String && name.trim().isNotEmpty ? name : id,
          contextLength: context is int ? context : null,
        ));
      }
      if (more == null) break;
      after = more;
    }
    return models
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    int? maxOutputTokens,
  }) async {
    final key = await _readKey();
    final (text, stop) = await requestJson(
      () => _http.post(
        Uri.parse('$baseUrl/messages'),
        headers: _headers(key),
        body: jsonEncode(_body(
          model: model ?? this.model,
          messages: [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userMessage},
          ],
          maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
        )),
      ),
      timeout: timeout,
      onFailure: _failure,
      anyError: true,
      read: (json) {
        final object = jsonObject(json);
        if (object['stop_reason'] == 'refusal') throw _requests.refused();
        return (
          [
            for (final block in jsonObjectList(object['content']))
              if (block['type'] == 'text' && block['text'] is String)
                block['text'] as String,
          ].join(),
          object['stop_reason'],
        );
      },
    );
    if (text.isEmpty) {
      // Thinking can use the whole output limit before any text (#735).
      if (stop == 'max_tokens') throw InferenceClient.truncated;
      throw InferenceException('$_name returned no generated content');
    }
    return text;
  }

  @override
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
    final body = _body(
      model: chosen,
      messages: messages,
      maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
    );
    final response = await _requests.sendWithLightReasoning(
      model: chosen,
      lightReasoning: lightReasoning,
      send: (reasoning) => _http.send(
        http.AbortableRequest('POST', Uri.parse('$baseUrl/messages'),
            abortTrigger: abortTrigger)
          ..headers.addAll(_headers(key))
          ..body = jsonEncode({...body, 'stream': true, ...reasoning}),
      ),
    );

    if (!isSuccessStatus(response.statusCode)) {
      final text = await _requests.errorBody(response);
      throw _statusError(response.statusCode, text, response.headers);
    }

    final malformed = InferenceException(
      '$_name returned malformed streaming data',
      code: 'provider_malformed_stream',
    );
    var inputTokens = 0;
    var cachedTokens = 0;
    var cacheWriteTokens = 0;
    var outputTokens = 0;
    var sawUsage = false;
    String? stopReason;
    try {
      await for (final event in response.stream
          .timeout(timeout)
          .transform(SseParser(onComment: (_) => onActivity?.call()))) {
        // Still working (#520): a ping, or thinking below.
        if (event.event == 'ping') {
          onActivity?.call();
          continue;
        }
        final decoded = jsonDecode(event.data.trim());
        if (decoded is! Map<String, dynamic>) throw malformed;
        // Each event's data names its type too.
        final type = event.event == 'message' ? decoded['type'] : event.event;
        switch (type) {
          case 'message_start':
            final message = decoded['message'];
            final usage = message is Map ? message['usage'] : null;
            if (usage is Map) {
              // input_tokens leaves out the cached tokens: the prompt is
              // all three (#532).
              int read(String key) => switch (usage[key]) {
                    final int tokens when tokens > 0 => tokens,
                    _ => 0,
                  };
              cachedTokens = read('cache_read_input_tokens');
              cacheWriteTokens = read('cache_creation_input_tokens');
              inputTokens =
                  read('input_tokens') + cachedTokens + cacheWriteTokens;
              if (usage['output_tokens'] case final int tokens) {
                outputTokens = tokens;
              }
              sawUsage = true;
            }
          case 'content_block_delta':
            final delta = decoded['delta'];
            if (delta is! Map) throw malformed;
            // Thinking and signature deltas are never shown, but they
            // show the model is still working (#520).
            if (delta['type'] == 'text_delta') {
              final text = delta['text'];
              if (text is! String) throw malformed;
              if (text.isNotEmpty) yield text;
            } else {
              onActivity?.call();
            }
          case 'message_delta':
            final delta = decoded['delta'];
            if (delta is Map && delta['stop_reason'] is String) {
              stopReason = delta['stop_reason'] as String;
            }
            final usage = decoded['usage'];
            if (usage is Map && usage['output_tokens'] is int) {
              // The running total so far.
              outputTokens = usage['output_tokens'] as int;
              sawUsage = true;
            }
          case 'message_stop':
            if (sawUsage) {
              onUsage?.call(InferenceUsage(
                  promptTokens: inputTokens,
                  completionTokens: outputTokens,
                  cachedTokens: cachedTokens,
                  cacheWriteTokens: cacheWriteTokens));
            }
            switch (stopReason) {
              case 'max_tokens' || 'model_context_window_exceeded':
                throw InferenceClient.truncated;
              case 'refusal':
                throw _requests.refused();
            }
            return;
          case 'error':
            final error = decoded['error'];
            if (streamErrorLimitKind(error) case final kind?) {
              throw InferenceException.limitReached(_name, kind,
                  retryAfter: parseRetryAfter(response.headers['retry-after']),
                  paid: provider.paidAccount);
            }
            if (error is Map && error['type'] == 'overloaded_error') {
              throw InferenceException(
                  '$_name is unavailable. Try again shortly.',
                  code: 'provider_unavailable');
            }
            throw InferenceException('$_name returned a provider error',
                code: 'provider_stream_error');
          default:
          // content_block_start, content_block_stop and newer events.
        }
      }
      // A reply is complete only with message_stop.
      throw InferenceException('$_name stream disconnected',
          code: 'provider_disconnected');
    } on InferenceException {
      rethrow;
    } on http.RequestAbortedException {
      // Stopped by the caller (#526).
      throw InferenceClient.aborted;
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

  /// The error for an HTTP error [status]. A 400 whose [body] says the
  /// credit balance is too low is the out-of-credit error; the body is
  /// never shown or logged.
  InferenceException _statusError(
      int status, String body, Map<String, String> headers) {
    if (status == 400 && body.toLowerCase().contains('credit balance')) {
      return InferenceException.outOfCredit(_name, httpStatus: status);
    }
    return _requests.statusError(status, body: body, headers: headers);
  }

  InferenceException _failure(FailedRequest failed) =>
      switch ((failed.reason, failed.response)) {
        (RequestFailure.status, final response?) =>
          _statusError(response.statusCode, response.body, response.headers),
        _ => _requests.failure(failed),
      };
}
