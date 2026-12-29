import 'dart:async';
import 'dart:convert';
import 'dart:math' show max;

import 'package:flutter/foundation.dart' show protected;
import 'package:http/http.dart' as http;

import '../engine/engine.dart' show ChatMessage;
import 'chat_client.dart';
import 'inference_provider.dart';
import 'json_http.dart';
import 'model_profiles.dart';
import 'openrouter_models.dart';
import 'rate_limits.dart';
import 'sse_parser.dart';
import 'user_messages.dart' show rateLimitMessage;

export 'chat_client.dart';
export 'inference_provider.dart';
export 'rate_limits.dart' show LimitKind, ProviderLimits;

/// A failed request to an inference provider.
class InferenceException implements Exception {
  const InferenceException(
    this.message, {
    this.code = 'provider_error',
    this.httpStatus,
    this.limit,
    this.retryAfter,
    this.providerName,
  });

  /// The error for a free limit of [kind] reached at [provider] (a name),
  /// worded by `rateLimitMessage` (#448).
  factory InferenceException.limitReached(
    String provider,
    LimitKind kind, {
    int? httpStatus,
    Duration? retryAfter,
    ProviderLimits limits = ProviderLimits.none,
    bool paid = false,
  }) => InferenceException(
    rateLimitMessage(
      provider: provider,
      kind: kind,
      retryAfter: retryAfter,
      limits: limits,
      paid: paid,
    ),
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

  /// Whether the provider said a free limit was reached: too many providerRequests,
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
          InferenceException.limitReached(
            provider,
            kind,
            httpStatus: httpStatus,
            retryAfter: retryAfter,
            limits: limits,
          ),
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
  factory InferenceException.contextTooLong({
    String? model,
    int? contextLength,
    int? httpStatus,
  }) {
    final size = contextLength == null
        ? ''
        : ' (${formatTokens(contextLength)} tokens '
              'of context)';
    return InferenceException(
      "This campaign's prompt is too long for ${model ?? 'the model'}"
      '$size. Choose a model with a larger context, or shorten the '
      'character cards.',
      code: contextExceeded,
      httpStatus: httpStatus,
    );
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
  static InferenceException forStatus(
    int status,
    String provider, {
    String body = '',
    Duration? retryAfter,
    bool paid = false,
  }) {
    if (limitKindOf(status, body) case final kind?) {
      return InferenceException.limitReached(
        provider,
        kind,
        httpStatus: status,
        retryAfter: retryAfter,
        paid: paid,
      );
    }
    if (status == 402 && paid) return outOfCredit(provider);
    if ((status == 400 || status == 413) && isContextOverflowBody(body)) {
      return InferenceException.contextTooLong(httpStatus: status);
    }
    final (message, code) = switch (status) {
      401 || 403 => (
        '$provider rejected the key. Check it on the Providers page.',
        'provider_auth',
      ),
      402 => (
        'Your $provider account is out of credit.',
        'provider_payment_required',
      ),
      408 => ('$provider request timed out', 'provider_timeout'),
      >= 500 => (
        '$provider is unavailable. Try again shortly.',
        'provider_unavailable',
      ),
      _ => ('$provider request failed', 'provider_rejected'),
    };
    // The wait is kept for a resend after a 5xx or 408 (#530).
    return InferenceException(
      message,
      code: code,
      httpStatus: status,
      retryAfter: retryAfter,
    );
  }

  /// The error when [provider] (a name) says the player's paid account has
  /// no credit left (#508).
  static InferenceException outOfCredit(String provider, {int? httpStatus}) =>
      InferenceException(
        'Your $provider account is out of credit. Add credit on '
        "$provider's site, or choose another provider.",
        code: 'provider_payment_required',
        httpStatus: httpStatus ?? 402,
      );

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
    this.host,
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

  /// The host that served the request, as OpenRouter names it (#1162), or
  /// null when the provider does not say.
  final String? host;

  /// The usage in a stream chunk's `usage` object, or null when it holds
  /// none that can be read. [readCost] false ignores any `cost`, for a
  /// provider that does not report one in US dollars.
  ///
  /// Cached tokens are read from `prompt_tokens_details`: `cached_tokens`
  /// and, from OpenRouter, `cache_write_tokens` (#532).
  static InferenceUsage? fromJson(
    Object? json, {
    bool readCost = true,
    Object? host,
  }) {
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
      host: host is String && host.trim().isNotEmpty ? host.trim() : null,
    );
  }

  @override
  String toString() =>
      'InferenceUsage($promptTokens in, $cachedTokens cached, '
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
class InferenceClient extends ChatClient {
  InferenceClient({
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
    this.heartbeatEvery = const Duration(seconds: 10),
  });

  /// How often a waiting local reply is reported as still working (#1017).
  final Duration heartbeatEvery;

  /// Checks the stored key with [provider]'s [KeyCheck]: OpenRouter's `/key`,
  /// otherwise an authenticated model list or a one-token request.
  ///
  /// Returns false when the provider rejects the key (401/403). Throws
  /// [InferenceException] when the provider cannot be reached or fails, so
  /// callers can tell a bad key apart from a temporary outage.
  @override
  Future<bool> testConnection() async {
    final key = await readKey();
    if (provider.keyCheck == KeyCheck.modelListOrTinyRequest) {
      final listed = await sendChecked(
        () => httpClient.get(
          Uri.parse('$baseUrl/models'),
          headers: _headers(key),
        ),
        timeout: timeout,
        onFailure: errorForFailure,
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
        KeyCheck.keyEndpoint => httpClient.get(
          Uri.parse('$baseUrl/key'),
          headers: _headers(key),
        ),
        KeyCheck.modelList => httpClient.get(
          Uri.parse('$baseUrl/models'),
          headers: _headers(key),
        ),
        KeyCheck.tinyRequest ||
        KeyCheck.modelListOrTinyRequest => _tinyRequest(key),
      },
      timeout: timeout,
      onFailure: errorForFailure,
      accept: (status) =>
          isSuccessStatus(status) || _rejectsKey(status) || status == 400,
      anyError: true,
    );
    if (response.statusCode == 400) {
      if (_saysBadKey.hasMatch(response.body)) return false;
      throw errorForStatus(400, response.body, response.headers);
    }
    return !_rejectsKey(response.statusCode);
  }

  Future<bool> _testWithTinyRequest(String? key) async {
    final response = await sendChecked(
      () => _tinyRequest(key),
      timeout: timeout,
      onFailure: errorForFailure,
      accept: (status) => isSuccessStatus(status) || _rejectsKey(status),
      anyError: true,
    );
    return !_rejectsKey(response.statusCode);
  }

  /// A one-token chat request with this client's [model].
  Future<http.Response> _tinyRequest(String? key) => httpClient.post(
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

  /// How a 400 says the key is wrong. Google AI Studio answers a mistyped key
  /// with "Please pass a valid API key", not with a 401 (#1164).
  static final _saysBadKey = RegExp(
    'valid api key|incorrect api key|api key (?:is )?(?:not valid|invalid)|'
    'api_key_invalid',
    caseSensitive: false,
  );

  /// The models [provider] offers, from its `/models` list, sorted by name.
  ///
  /// Asked with the stored key, so a player with no key saved gets
  /// [InferenceException.keyMissing] and nothing is sent. Items with no ID
  /// are skipped. A provider with no model list throws
  /// [InferenceException.unsupported].
  @override
  Future<List<OpenRouterModel>> listModels() async {
    if (!provider.listsModels) {
      throw InferenceException(
        '$name does not list its models',
        code: InferenceException.unsupported,
      );
    }
    final key = await readKey();
    final models = await requestJson(
      () =>
          httpClient.get(Uri.parse('$baseUrl/models'), headers: _headers(key)),
      timeout: timeout,
      onFailure: errorForFailure,
      anyError: true,
      read: (json) => [
        for (final item in jsonObjectList(jsonObject(json)['data']))
          ?OpenRouterModel.tryParse(item),
      ],
    );
    return allowedModels(models)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// One reply to [systemPrompt] and [userMessage]. [model] and
  /// [maxOutputTokens] override this client's defaults for this request.
  ///
  /// A reply with no text throws: [truncated] when the provider stopped it
  /// at the output limit, as a reasoning model can by reasoning until the
  /// limit (#735), otherwise "returned no generated content".
  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    int? maxOutputTokens,
  }) => _generate(
    systemPrompt: systemPrompt,
    userMessage: userMessage,
    model: model,
    maxOutputTokens: maxOutputTokens,
  );

  @override
  Future<String> generateStructured({
    required String systemPrompt,
    required String userMessage,
    required Map<String, Object?> schema,
    String? model,
    int? maxOutputTokens,
  }) => _generate(
    systemPrompt: systemPrompt,
    userMessage: userMessage,
    schema: schema,
    model: model,
    maxOutputTokens: maxOutputTokens,
  );

  Future<String> _generate({
    required String systemPrompt,
    required String userMessage,
    Map<String, Object?>? schema,
    String? model,
    int? maxOutputTokens,
  }) async {
    // A model with a profile answers without reasoning first, within the
    // profile's limit, and in [schema] where the profile wants one (#1192).
    final profile = modelProfileFor(provider, model ?? this.model);
    if (!identical(profile, ModelProfile.none)) {
      return _generateStreamed(
        systemPrompt: systemPrompt,
        userMessage: userMessage,
        schema: profile.replySchema ? schema : null,
        model: model,
        maxOutputTokens:
            maxOutputTokens ??
            max(this.maxOutputTokens, profile.maxOutputTokens ?? 0),
        lightReasoning: true,
      );
    }
    // A local model can take minutes to write a long reply, so it is
    // streamed: the wait then limits silence, not the whole reply (#1017).
    if (replyTimeout != null) {
      return _generateStreamed(
        systemPrompt: systemPrompt,
        userMessage: userMessage,
        model: model,
        maxOutputTokens: maxOutputTokens,
      );
    }
    final key = await readKey();
    final (content, finish) = await requestJson(
      () => httpClient.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: _headers(key),
        body: jsonEncode(
          _chatBody(
            model: model ?? this.model,
            messages: [
              {'role': 'system', 'content': systemPrompt},
              {'role': 'user', 'content': userMessage},
            ],
            temperature: temperature,
            maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
          ),
        ),
      ),
      timeout: timeout,
      onFailure: errorForFailure,
      anyError: true,
      read: (json) => switch (json) {
        {'choices': [{'message': {'content': final String content}}, ...]} => (
          content,
          _finishOf(json),
        ),
        {'choices': [{'message': {'refusal': final String refusal}}, ...]}
            when provider.reportsRefusals && refusal.isNotEmpty =>
          throw providerRequests.refused(),
        _ => (null, _finishOf(json)),
      },
    );
    if (content == null || content.isEmpty) {
      if (finish == 'length') throw ChatClient.truncated;
      throw InferenceException('$name returned no generated content');
    }
    return allowedReply(content);
  }

  /// [generate] over [streamChat], with the same result: a reply cut off
  /// after some text is returned, and one with no text throws.
  Future<String> _generateStreamed({
    required String systemPrompt,
    required String userMessage,
    Map<String, Object?>? schema,
    String? model,
    int? maxOutputTokens,
    bool lightReasoning = false,
  }) async {
    final reply = StringBuffer();
    try {
      await for (final chunk in _stream(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userMessage},
        ],
        schema: schema,
        model: model,
        maxOutputTokens: maxOutputTokens,
        lightReasoning: lightReasoning,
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

  /// The first choice's `finish_reason` in [json], or null.
  static Object? _finishOf(Object? json) => switch (json) {
    {'choices': [{'finish_reason': final Object? finish}, ...]} => finish,
    _ => null,
  };

  /// Streams the reply to [messages], as [ChatClient.streamChat].
  ///
  /// The key is loaded when the stream is created and is never included in
  /// the returned events. Cancelling the subscription cancels consumption of
  /// the underlying HTTP stream. A reply is complete with `[DONE]` or a
  /// `finish_reason`; some providers send no `[DONE]`, but every one sends a
  /// finish_reason (#523).
  /// The response [request] gets, asked again once when light reasoning was
  /// refused; throws on any other error status.
  Future<http.StreamedResponse> _accepted(
    Future<http.StreamedResponse> Function() request,
    String chosen,
    bool lightReasoning,
  ) async {
    var response = await request();
    bool failed() => response.statusCode < 200 || response.statusCode >= 300;
    if (failed()) {
      final body = await providerRequests.errorBody(response);
      if (lightReasoning &&
          providerRequests.offRefused(chosen, response.statusCode, body)) {
        // A model that must reason: asked again for the lowest effort (#705).
        response = await request();
      } else {
        throw providerRequests.statusError(
          response.statusCode,
          body: body,
          headers: response.headers,
        );
      }
    }
    if (failed()) {
      throw providerRequests.statusError(
        response.statusCode,
        body: await providerRequests.errorBody(response),
        headers: response.headers,
      );
    }
    return response;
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
  }) => _stream(
    messages: messages,
    model: model,
    temperature: temperature,
    maxOutputTokens: maxOutputTokens,
    onUsage: onUsage,
    lightReasoning: lightReasoning,
    onActivity: onActivity,
    abortTrigger: abortTrigger,
  );

  @override
  Stream<String> streamStructured({
    required List<Map<String, String>> messages,
    required Map<String, Object?> schema,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
    bool lightReasoning = false,
    void Function()? onActivity,
    Future<void>? abortTrigger,
  }) => _stream(
    messages: messages,
    // OpenAI and xAI are sent none: it has not been tried with them.
    schema: switch (provider.reasoning) {
      ReasoningControl.openRouter ||
      ReasoningControl.googleEffort ||
      ReasoningControl.none => schema,
      _ => null,
    },
    model: model,
    temperature: temperature,
    maxOutputTokens: maxOutputTokens,
    onUsage: onUsage,
    lightReasoning: lightReasoning,
    onActivity: onActivity,
    abortTrigger: abortTrigger,
  );

  @override
  Stream<String> streamStory({
    required List<Map<String, String>> messages,
    required ModelProfile profile,
    required String sessionId,
    Map<String, Object?>? schema,
    bool narrates = false,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
    bool lightReasoning = false,
    void Function()? onActivity,
    Future<void>? abortTrigger,
  }) => identical(profile, ModelProfile.none)
      // Exactly the request it always was.
      ? streamChat(
          messages: messages,
          model: model,
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
          onUsage: onUsage,
          lightReasoning: lightReasoning,
          onActivity: onActivity,
          abortTrigger: abortTrigger,
        )
      : _stream(
          messages: messages,
          schema: profile.replySchema ? schema : null,
          extra: {
            if (narrates) 'presence_penalty': ?profile.presencePenalty,
            if (profile.pinHost) 'session_id': sessionId,
            if (!lightReasoning && profile.reasoningEffort != null)
              if (provider.reasoning == ReasoningControl.openRouter)
                'reasoning': {'effort': profile.reasoningEffort}
              else
                'reasoning_effort': profile.reasoningEffort,
          },
          model: model,
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
          onUsage: onUsage,
          lightReasoning: lightReasoning,
          onActivity: onActivity,
          abortTrigger: abortTrigger,
        );

  /// The models that refused a reply schema.
  final _schemaRefused = <String>{};

  Stream<String> _stream({
    required List<Map<String, String>> messages,
    Map<String, Object?>? schema,
    // Body fields only this request carries (#1162).
    Map<String, Object?> extra = const {},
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
      schema: schema,
      extra: extra,
      model: model,
      temperature: temperature,
      maxOutputTokens: maxOutputTokens,
      onUsage: onUsage,
      lightReasoning: lightReasoning,
      onActivity: onActivity,
      abortTrigger: abortTrigger,
    ),
  );

  Stream<String> _replyChunks({
    required List<Map<String, String>> messages,
    Map<String, Object?>? schema,
    // Body fields only this request carries (#1162).
    Map<String, Object?> extra = const {},
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
    bool lightReasoning = false,
    void Function()? onActivity,
    Future<void>? abortTrigger,
  }) async* {
    final key = await readKey();
    final chosen = model ?? this.model;
    var shaped = schema != null && !_schemaRefused.contains(chosen);
    Future<http.StreamedResponse> request() =>
        providerRequests.sendWithLightReasoning(
          model: chosen,
          lightReasoning: lightReasoning,
          send: (reasoning) => httpClient.send(
            http.AbortableRequest(
                'POST',
                Uri.parse('$baseUrl/chat/completions'),
                abortTrigger: abortTrigger,
              )
              ..headers.addAll(_headers(key))
              ..body = jsonEncode({
                ..._chatBody(
                  model: chosen,
                  messages: messages,
                  temperature: temperature ?? this.temperature,
                  maxOutputTokens: maxOutputTokens ?? this.maxOutputTokens,
                ),
                'stream': true,
                ...extra,
                ...reasoning,
                if (shaped) ..._schemaFields(schema!),
                // Asks for the request's tokens (and OpenRouter's cost) in the
                // last chunk, in the form this provider understands.
                ..._usageRequest,
              }),
          ),
        );

    // A local server sends nothing while it loads or reads the prompt. It is
    // reported as working until its first output, so no shorter silence limit
    // ends the turn; [streamTimeout] still ends a server that never answers.
    final heartbeat = replyTimeout == null || onActivity == null
        ? null
        : Timer.periodic(heartbeatEvery, (_) => onActivity());
    http.StreamedResponse response;
    try {
      try {
        response = await _accepted(request, chosen, lightReasoning);
      } on InferenceException catch (error) {
        // A model or provider that cannot be held to a schema: asked again
        // without one, and not offered one after that.
        if (!shaped || !const {400, 404, 422}.contains(error.httpStatus)) {
          rethrow;
        }
        shaped = false;
        response = await _accepted(request, chosen, lightReasoning);
        _schemaRefused.add(chosen);
      }
    } catch (_) {
      heartbeat?.cancel();
      rethrow;
    }

    final malformed = malformedStream;
    final disconnected = disconnectedStream;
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
      final usage = InferenceUsage.fromJson(
        chunk['usage'],
        readCost: provider.reportsCost,
        // OpenRouter names the host that served the request (#1162).
        host: chunk['provider'],
      );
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
            .timeout(streamTimeout)
            .listen(bytes.add, onError: bytes.addError, onDone: bytes.close);
      }
      ..onPause = (() => reading?.pause())
      ..onResume = (() => reading?.resume())
      ..onCancel = (() => reading?.cancel());
    void stopReading() {
      reading?.cancel().ignore();
      if (!bytes.isClosed) bytes.close().ignore();
    }

    final events = StreamIterator(
      bytes.stream.transform(SseParser(onComment: (_) => onActivity?.call())),
    );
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
          throw streamEventError(decoded['error'], response.headers);
        }
        final choices = decoded['choices'];
        if (choices != null && choices is! List) throw malformed;
        readUsage(decoded);
        // The final chunk can carry only usage, with no choices.
        if (choices == null || (choices as List).isEmpty) continue;
        final firstChoice = choices.first;
        final delta = firstChoice is Map<String, dynamic>
            ? firstChoice['delta']
            : null;
        final content = delta is Map<String, dynamic> ? delta['content'] : null;
        if (content != null && content is! String) throw malformed;
        // The last text can come in the chunk that says the reply was cut
        // off: given out first, so a caller that keeps a cut-off reply has
        // all of it (#481).
        if (content is String && content.isNotEmpty) {
          heartbeat?.cancel();
          yield content;
        } else if (_reasons(delta)) {
          heartbeat?.cancel();
          onActivity?.call();
        }
        final finish = firstChoice is Map<String, dynamic>
            ? firstChoice['finish_reason']
            : null;
        if (finish != null) sawFinish = true;
        if (finish == 'length') {
          cutOff = ChatClient.truncated;
        } else if (provider.reportsRefusals &&
            (finish == 'content_filter' || _refuses(delta))) {
          cutOff = providerRequests.refused();
        }
        if (cutOff != null) {
          // Stopping the connection ends the pending read, so a stream that
          // stays open holds the reply no longer than the wait (#524).
          usageWait = Timer(ChatClient.usageAfterCutOffWait, stopReading);
        }
      }
    } catch (error, trace) {
      failStream(error, trace);
    } finally {
      usageWait?.cancel();
      heartbeat?.cancel();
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

  /// The chat body's model, messages, temperature (when [provider] is sent
  /// one) and output limit (in [provider]'s field), as [generate] and
  /// [streamChat] send them. [messages] are sent as [wireMessages] gives
  /// them for [model].
  /// The request fields that ask for a reply in the shape of [schema].
  /// OpenRouter is not asked to require them of a host: that also requires
  /// every other parameter, and no host of a Claude model takes the
  /// temperature the app sends.
  Map<String, Object?> _schemaFields(Map<String, Object?> schema) => {
    'response_format': {
      'type': 'json_schema',
      'json_schema': {'name': 'reply', 'strict': true, 'schema': schema},
    },
  };

  Map<String, Object?> _chatBody({
    required String model,
    required List<Map<String, String>> messages,
    required double temperature,
    required int maxOutputTokens,
  }) => {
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
  static List<Map<String, Object>> wireMessages(
    InferenceProvider provider,
    String model,
    List<Map<String, String>> messages,
  ) {
    final marks =
        provider.promptCaching == PromptCaching.anthropicModelParts &&
        model.startsWith('anthropic/');
    return [
      for (final message in messages)
        {
          'role': message['role'] ?? 'user',
          'content': switch (ChatClient.cachedSplit(message)) {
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
  /// The headers of a request with [key], for a subclass's own requests.
  @protected
  Map<String, String> requestHeaders(String? key) => _headers(key);

  Map<String, String> _headers(String? key) => {
    if (key != null && key.isNotEmpty) 'Authorization': 'Bearer $key',
    'Content-Type': 'application/json',
    ...provider.extraHeaders,
  };
}
