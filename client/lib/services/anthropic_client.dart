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
import 'dart:math';

import 'package:http/http.dart' as http;

import 'inference_client.dart';
import 'json_http.dart';
import 'model_profiles.dart';
import 'openrouter_models.dart';
import 'sse_parser.dart';

/// The `anthropic-version` header every request carries: the long-stable
/// version. The app never sends a temperature, so the newer version's
/// stricter rules do not matter here.
const anthropicApiVersion = '2023-06-01';

/// Speaks Anthropic's Messages API for [provider] ([InferenceProvider.anthropic]).
///
/// The key goes only in `x-api-key`, never in an `Authorization` header, and
/// only to [provider]'s base URL.
class AnthropicClient extends ChatClient {
  AnthropicClient({
    required super.provider,
    required super.readKey,
    super.httpClient,
    super.model,
    super.temperature,
    super.maxOutputTokens,
    super.timeout,
    super.replyTimeout,
    super.lightReasoningRejections,
    super.refusesSexualContent,
  });

  /// The most `/models` pages [listModels] reads.
  static const maxModelPages = 5;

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
    List<Map<String, String>> messages,
  ) {
    // The system text, in pieces, and where its cached text ends.
    final system = StringBuffer();
    int? cachedEnd;
    final turns = <Map<String, String>>[];
    for (final message in messages) {
      final role = message['role'] ?? 'user';
      final content = message['content'] ?? '';
      if (role == 'system') {
        if (system.isNotEmpty) system.write('\n\n');
        if (ChatClient.cachedSplit(message) case (final cached, _)) {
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
    final key = await readKey();
    final response = await sendChecked(
      () => httpClient.get(
        Uri.parse('$baseUrl/models?limit=1'),
        headers: _headers(key),
      ),
      timeout: timeout,
      onFailure: errorForFailure,
      accept: (status) =>
          isSuccessStatus(status) || status == 401 || status == 403,
      anyError: true,
    );
    return response.statusCode != 401 && response.statusCode != 403;
  }

  @override
  Future<List<OpenRouterModel>> listModels() async {
    final key = await readKey();
    final models = <OpenRouterModel>[];
    String? after;
    for (var page = 0; page < maxModelPages; page++) {
      final uri = Uri.parse('$baseUrl/models')
          .replace(queryParameters: {'limit': '1000', 'after_id': ?after});
      final (items, more) = await requestJson(
        () => httpClient.get(uri, headers: _headers(key)),
        timeout: timeout,
        onFailure: errorForFailure,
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
        models.add(
          OpenRouterModel(
            id: id,
            name: name is String && name.trim().isNotEmpty ? name : id,
            contextLength: context is int ? context : null,
          ),
        );
      }
      if (more == null) break;
      after = more;
    }
    return allowedModels(models)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    int? maxOutputTokens,
  }) async {
    final chosen = model ?? this.model;
    // A model with a profile thinks lightly, within the profile's limit, and
    // is streamed: the wait then limits silence, not the whole reply.
    final profile = modelProfileFor(provider, chosen);
    if (!identical(profile, ModelProfile.none)) {
      return _generateStreamed(
        systemPrompt: systemPrompt,
        userMessage: userMessage,
        model: chosen,
        maxOutputTokens:
            maxOutputTokens ??
            max(this.maxOutputTokens, profile.maxOutputTokens ?? 0),
      );
    }
    final key = await readKey();
    final (text, stop) = await requestJson(
      () => httpClient.post(
        Uri.parse('$baseUrl/messages'),
        headers: _headers(key),
        body: jsonEncode(
          _body(
            model: chosen,
            messages: [
              {'role': 'system', 'content': systemPrompt},
              {'role': 'user', 'content': userMessage},
            ],
            maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
          ),
        ),
      ),
      timeout: timeout,
      onFailure: errorForFailure,
      anyError: true,
      read: (json) {
        final object = jsonObject(json);
        if (object['stop_reason'] == 'refusal') {
          throw providerRequests.refused();
        }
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
      if (stop == 'max_tokens') throw ChatClient.truncated;
      throw InferenceException('$name returned no generated content');
    }
    return allowedReply(text);
  }

  /// [generate] over [streamChat], with the same result: a reply cut off
  /// after some text is returned, and one with no text throws.
  Future<String> _generateStreamed({
    required String systemPrompt,
    required String userMessage,
    required String model,
    required int maxOutputTokens,
  }) async {
    final reply = StringBuffer();
    try {
      await for (final chunk in streamChat(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userMessage},
        ],
        model: model,
        maxOutputTokens: maxOutputTokens,
        lightReasoning: true,
      )) {
        reply.write(chunk);
      }
    } on InferenceException catch (error) {
      if (error.code != ChatClient.truncatedCode || reply.isEmpty) rethrow;
    }
    if (reply.isEmpty) {
      throw InferenceException('$name returned no generated content');
    }
    return reply.toString();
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
  }) => allowedStream(
    _replyChunks(
      messages: messages,
      model: model,
      maxOutputTokens: maxOutputTokens,
      onUsage: onUsage,
      lightReasoning: lightReasoning,
      onActivity: onActivity,
      abortTrigger: abortTrigger,
    ),
  );

  Stream<String> _replyChunks({
    required List<Map<String, String>> messages,
    String? model,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
    bool lightReasoning = false,
    void Function()? onActivity,
    Future<void>? abortTrigger,
  }) async* {
    final key = await readKey();
    final chosen = model ?? this.model;
    final body = _body(
      model: chosen,
      messages: messages,
      maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
    );
    final response = await providerRequests.sendWithLightReasoning(
      model: chosen,
      lightReasoning: lightReasoning,
      send: (reasoning) => httpClient.send(
        http.AbortableRequest(
            'POST',
            Uri.parse('$baseUrl/messages'),
            abortTrigger: abortTrigger,
          )
          ..headers.addAll(_headers(key))
          ..body = jsonEncode({...body, 'stream': true, ...reasoning}),
      ),
    );

    if (!isSuccessStatus(response.statusCode)) {
      final text = await providerRequests.errorBody(response);
      throw errorForStatus(response.statusCode, text, response.headers);
    }

    final malformed = malformedStream;
    var inputTokens = 0;
    var cachedTokens = 0;
    var cacheWriteTokens = 0;
    var outputTokens = 0;
    var sawUsage = false;
    String? stopReason;
    try {
      await for (final event
          in response.stream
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
              onUsage?.call(
                InferenceUsage(
                  promptTokens: inputTokens,
                  completionTokens: outputTokens,
                  cachedTokens: cachedTokens,
                  cacheWriteTokens: cacheWriteTokens,
                ),
              );
            }
            switch (stopReason) {
              case 'max_tokens' || 'model_context_window_exceeded':
                throw ChatClient.truncated;
              case 'refusal':
                throw providerRequests.refused();
            }
            return;
          case 'error':
            final error = decoded['error'];
            throw streamEventError(
              error,
              response.headers,
              overloaded: error is Map && error['type'] == 'overloaded_error',
            );
          default:
          // content_block_start, content_block_stop and newer events.
        }
      }
      // A reply is complete only with message_stop.
      throw disconnectedStream;
    } catch (error, trace) {
      failStream(error, trace);
    }
  }

  /// The error for an HTTP error [status]. A 400 whose [body] says the
  /// credit balance is too low is the out-of-credit error; the body is
  /// never shown or logged.
  @override
  InferenceException errorForStatus(
    int status,
    String body,
    Map<String, String> headers,
  ) {
    if (status == 400 && body.toLowerCase().contains('credit balance')) {
      return InferenceException.outOfCredit(name, httpStatus: status);
    }
    return super.errorForStatus(status, body, headers);
  }
}
