import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show protected;
import 'package:http/http.dart' as http;

import '../engine/engine.dart'
    show
        ChatMessage,
        hasExplicitContent,
        hasSexualizedContent,
        sexualContentCode,
        sexualFillMessage,
        sexualReplyMessage;
import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'inference_client.dart'
    show InferenceException, InferenceUsage, ProviderKeyReader;
import 'inference_provider.dart';
import 'json_http.dart';
import 'model_names.dart';
import 'model_profiles.dart';
import 'network_timeouts.dart';
import 'openrouter_models.dart';
import 'rate_limits.dart';
import 'reasoning_forms.dart';
import 'settings/explicit_mode_store.dart' show explicitModeBuild;

/// A chat client for one [provider], whatever API it speaks (#576).
///
/// What every client shares lives here: the key reader, the HTTP client,
/// the settings a request starts from, the errors a failed request or a
/// broken stream throws, and the app-wide memory of models that rejected
/// light reasoning. A subclass supplies the API itself: the request, how a
/// reply is read, and how a key is checked. `InferenceClient` speaks the
/// OpenAI-compatible chat API; `AnthropicClient` speaks Anthropic's Messages
/// API.
///
/// The key is read with the [ProviderKeyReader] at request time and sent
/// only to [provider]'s base URL (ADR-014). A client keeps nothing that
/// changes between providerRequests, so one client serves every turn (see
/// `ModelRouter`).
abstract class ChatClient {
  ChatClient({
    required this.provider,
    required ProviderKeyReader readKey,
    http.Client? httpClient,
    this.model = defaultModel,
    this.temperature = defaultTemperature,
    this.maxOutputTokens = defaultMaxOutputTokens,
    Duration? timeout,
    this.replyTimeout,
    LightReasoningRejections? lightReasoningRejections,
    this.refusesSexualContent = !explicitModeBuild,
  }) : timeout = timeout ?? NetworkTimeouts.standard.openRouter,
       lightReasoningRejections =
           lightReasoningRejections ?? LightReasoningRejections(),
       _readStoredKey = readKey,
       _ownsHttpClient = httpClient == null,
       httpClient = httpClient ?? http.Client();

  final InferenceProvider provider;

  /// Whether a reply that is explicit about sex fails, and models named as
  /// unfiltered are left out of [listModels]: in a build without Explicit
  /// mode (Google Play, #251). Here, so no feature that asks a model for text
  /// can miss it.
  final bool refusesSexualContent;

  final ProviderKeyReader _readStoredKey;

  /// The HTTP client every request goes through.
  @protected
  final http.Client httpClient;
  final bool _ownsHttpClient;
  final String model;
  final double temperature;
  final int maxOutputTokens;

  /// How long to wait for a response, and between two parts of a stream.
  final Duration timeout;

  /// The longer wait for a reply from a slow, local model server (#1017).
  /// Null for every other provider.
  final Duration? replyTimeout;

  /// How long to wait for a reply: [replyTimeout] when given.
  @protected
  Duration get streamTimeout => replyTimeout ?? timeout;

  /// The models that rejected the light-reasoning fields, shared with every
  /// client `AppServices` builds (#525); this client's own when none is
  /// given.
  final LightReasoningRejections lightReasoningRejections;

  /// Where providerRequests go: [provider]'s API root.
  String get baseUrl => provider.baseUrl;

  /// [provider]'s name, for messages.
  @protected
  String get name => provider.name;

  /// What this client shares with every other API's client: errors,
  /// error bodies and the light-reasoning retry (#508).
  @protected
  late final ProviderRequests providerRequests = ProviderRequests(
    provider,
    timeout: streamTimeout,
    rejections: lightReasoningRejections,
  );

  /// [reply], or an [InferenceException] when it may not be used (see
  /// [refusesSexualContent]).
  @protected
  String allowedReply(String reply) =>
      refusesSexualContent && hasExplicitContent(reply)
      ? throw sexualContent
      : reply;

  /// Throws when [text], what a tool that fills in a card or a campaign would
  /// send, is sexual in content or tone and this build allows none.
  void checkFillText(String text) {
    if (refusesSexualContent && hasSexualizedContent(text)) {
      throw const InferenceException(
        sexualFillMessage,
        code: sexualContentCode,
      );
    }
  }

  /// [reply] to such a tool, or [sexualContent] when it is sexual in content
  /// or tone: it would be saved, and set the tone of the story.
  String allowedFill(String reply) =>
      refusesSexualContent && hasSexualizedContent(reply)
      ? throw sexualContent
      : reply;

  /// [chunks], ending with [sexualContent] when the whole reply may not be
  /// used, even one cut off at the output limit. The chunks are passed on as
  /// they come: a caller that shows them before the end checks them itself,
  /// as a turn does.
  @protected
  Stream<String> allowedStream(Stream<String> chunks) {
    if (!refusesSexualContent) return chunks;
    final reply = StringBuffer();
    return chunks.transform(
      StreamTransformer.fromHandlers(
        handleData: (chunk, sink) {
          reply.write(chunk);
          sink.add(chunk);
        },
        handleError: (error, stack, sink) => sink.addError(
          error is InferenceException &&
                  error.code == truncatedCode &&
                  hasExplicitContent('$reply')
              ? sexualContent
              : error,
          stack,
        ),
        handleDone: (sink) {
          if (hasExplicitContent('$reply')) sink.addError(sexualContent);
          sink.close();
        },
      ),
    );
  }

  /// [models] without those this build does not list.
  @protected
  List<OpenRouterModel> allowedModels(List<OpenRouterModel> models) =>
      !refusesSexualContent
      ? models
      : [
          for (final model in models)
            if (!namedAsUnfiltered('${model.id} ${model.name}')) model,
        ];

  /// The error for a reply [refusesSexualContent] stops.
  static const sexualContent = InferenceException(
    sexualReplyMessage,
    code: sexualContentCode,
  );

  /// Checks the stored key: false when the provider rejects it (401/403).
  /// Throws [InferenceException] when the provider cannot be reached or
  /// fails, so a bad key can be told apart from an outage.
  Future<bool> testConnection();

  /// The models [provider] offers, sorted by name.
  Future<List<OpenRouterModel>> listModels();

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
  });

  /// As [generate], for a reply that is one JSON object of the shape
  /// [schema]. Only a model whose profile wants a schema is asked for it
  /// (#1192), so the reply must still be checked.
  Future<String> generateStructured({
    required String systemPrompt,
    required String userMessage,
    required Map<String, Object?> schema,
    String? model,
    int? maxOutputTokens,
  }) => generate(
    systemPrompt: systemPrompt,
    userMessage: userMessage,
    model: model,
    maxOutputTokens: maxOutputTokens,
  );

  /// Streams a reply to [messages], each a `role` and its `content`, sent
  /// in order.
  ///
  /// [model], [temperature] and [maxOutputTokens] override this client's
  /// defaults for one request. [onUsage] is called with what the provider
  /// reports the request used, when it reports it, before the stream ends.
  ///
  /// With [lightReasoning], a model that reasons before it answers is asked
  /// to reason as little as it can (#481): its reasoning counts toward the
  /// output limit, and the player never sees it. It is asked in the
  /// provider's own form ([InferenceProvider.reasoning], #508).
  ///
  /// [onActivity] is called whenever the provider shows it is still working
  /// without sending reply text (#520). The reasoning itself is never given
  /// out.
  ///
  /// A reply that stops at the output limit ends with [truncated], one the
  /// provider declined with the refused error; a stream that ends before the
  /// reply is complete, with `provider_disconnected` (#523). After a cut-off
  /// or a refusal the stream may be read for up to [usageAfterCutOffWait]
  /// more, for its usage only (#524).
  ///
  /// When [abortTrigger] completes, the HTTP request is closed at once and
  /// the stream ends with [aborted] (#526).
  Stream<String> streamChat({
    required List<Map<String, String>> messages,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
    bool lightReasoning = false,
    void Function()? onActivity,
    Future<void>? abortTrigger,
  });

  /// As [streamChat], asking for a reply in the shape of the JSON schema
  /// [schema] where the provider can be asked for one. A client that cannot
  /// ask streams as [streamChat] does, so the reply must still be checked.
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
  }) => streamChat(
    messages: messages,
    model: model,
    temperature: temperature,
    maxOutputTokens: maxOutputTokens,
    onUsage: onUsage,
    lightReasoning: lightReasoning,
    onActivity: onActivity,
    abortTrigger: abortTrigger,
  );

  /// As [streamChat], for a story request to a model with a [profile]
  /// (#1162): [schema] is asked for where the profile wants one, and
  /// [sessionId] keeps the campaign on one host. [narrates] is whether the
  /// reply is story text, which the profile's presence penalty is for. A
  /// client that has no use for them streams as [streamChat] does.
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
  }) => streamChat(
    messages: messages,
    model: model,
    temperature: temperature,
    maxOutputTokens: maxOutputTokens,
    onUsage: onUsage,
    lightReasoning: lightReasoning,
    onActivity: onActivity,
    abortTrigger: abortTrigger,
  );

  /// As [streamChat], for a system prompt and one user message.
  Stream<String> streamGenerate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
  }) => streamChat(
    messages: [
      {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': userMessage},
    ],
    model: model,
    temperature: temperature,
    maxOutputTokens: maxOutputTokens,
    onUsage: onUsage,
  );

  /// Releases the HTTP client this object created. A client passed in by
  /// the caller is left open for the caller to close.
  void close() {
    if (_ownsHttpClient) httpClient.close();
  }

  /// The stored key: null, with nothing read, for a provider that needs
  /// none (#447); throws [InferenceException.keyMissing], with nothing sent,
  /// when none is saved.
  @protected
  Future<String?> readKey() async {
    if (!provider.needsKey) return null;
    final key = await _readStoredKey();
    if (key == null || key.isEmpty) {
      throw InferenceException(
        '$name key is not configured',
        code: InferenceException.keyMissing,
      );
    }
    return key;
  }

  /// The error for an HTTP error [status]. A client whose API words some
  /// errors its own way overrides this.
  @protected
  InferenceException errorForStatus(
    int status,
    String body,
    Map<String, String> headers,
  ) => providerRequests.statusError(status, body: body, headers: headers);

  /// The error for a request that failed, as [ProviderRequests.failure].
  @protected
  InferenceException errorForFailure(FailedRequest failed) =>
      switch ((failed.reason, failed.response)) {
        (RequestFailure.status, final response?) => errorForStatus(
          response.statusCode,
          response.body,
          response.headers,
        ),
        _ => providerRequests.failure(failed),
      };

  /// The error for a stream whose data cannot be read.
  @protected
  InferenceException get malformedStream => InferenceException(
    '$name returned malformed streaming data',
    code: 'provider_malformed_stream',
  );

  /// The error for a stream that ended before the reply was complete.
  @protected
  InferenceException get disconnectedStream => InferenceException(
    '$name stream disconnected',
    code: 'provider_disconnected',
  );

  /// The error for an error event inside a stream that began with 200: a
  /// limit reached (#448), a provider that is [overloaded] (Anthropic's
  /// `overloaded_error`), or a provider error. Nothing the provider sent is
  /// shown or logged.
  @protected
  InferenceException streamEventError(
    Object? error,
    Map<String, String> headers, {
    bool overloaded = false,
  }) {
    if (streamErrorLimitKind(error) case final kind?) {
      return InferenceException.limitReached(
        name,
        kind,
        retryAfter: parseRetryAfter(headers['retry-after']),
        paid: provider.paidAccount,
      );
    }
    if (overloaded) {
      return InferenceException(
        '$name is unavailable. Try again shortly.',
        code: 'provider_unavailable',
      );
    }
    return InferenceException(
      '$name returned a provider error',
      code: 'provider_stream_error',
    );
  }

  /// The one stream guard: throws what a stream that failed with [error]
  /// ends with, for the `catch` around the code that reads a reply. An
  /// [InferenceException] passes through; every other failure gets a fixed
  /// message, so nothing the provider sent is shown.
  @protected
  Never failStream(Object error, StackTrace trace) {
    switch (error) {
      case InferenceException():
        Error.throwWithStackTrace(error, trace);
      case http.RequestAbortedException():
        // Stopped by the caller (#526).
        throw aborted;
      case FormatException():
        throw malformedStream;
      case TimeoutException():
        throw InferenceException(
          '$name stopped responding',
          code: 'provider_timeout',
        );
      default:
        throw disconnectedStream;
    }
  }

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
  static const aborted = InferenceException(
    'The request was stopped',
    code: abortedCode,
  );

  /// The error for a reply cut off at the output token limit.
  static const truncated = InferenceException(
    'The reply was cut off at the output token limit',
    code: truncatedCode,
  );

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
}

/// The models each provider rejected the light-reasoning fields for, by
/// provider ID and model (#525). `AppServices` keeps one for the app and
/// gives it to every client it builds, so it outlives a client that is
/// rebuilt when its provider's setup changes (#576). It is not saved:
/// after a restart a model is tried once more.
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
  ProviderRequests(
    this.provider, {
    required this.timeout,
    LightReasoningRejections? rejections,
  }) : _rejections = rejections ?? LightReasoningRejections();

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
    code: ChatClient.refusedCode,
  );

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
      Map<String, Object> reasoning,
    )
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
  /// [ChatClient.aborted], never a network error (#526).
  Future<http.StreamedResponse> open(
    Future<http.StreamedResponse> Function() send,
  ) async {
    try {
      return await sendWithTimeout(
        send,
        timeout: timeout,
        anyError: true,
        onFailure: (failure) => this.failure(
          FailedRequest(switch (failure) {
            HttpFailure.timeout => RequestFailure.timeout,
            HttpFailure.unreachable => RequestFailure.unreachable,
          }),
        ),
      );
    } on http.RequestAbortedException {
      throw ChatClient.aborted;
    }
  }

  /// The error for an HTTP error [status]: [InferenceException.forStatus],
  /// worded for a paid account when [provider] is one.
  InferenceException statusError(
    int status, {
    String body = '',
    Map<String, String> headers = const {},
  }) => InferenceException.forStatus(
    status,
    _name,
    body: body,
    retryAfter: parseRetryAfter(headers['retry-after']),
    paid: provider.paidAccount,
  );

  /// The start of an error reply's body, read only to tell a limit apart
  /// (#448), or a prompt too long for the model's context (#531): for
  /// [statuses], by default 400, 402, 403, 413 and 429. Any other body is
  /// drained unread. Never shown or logged.
  Future<String> errorBody(
    http.StreamedResponse response, {
    Set<int> statuses = const {400, 402, 403, 413, 429},
  }) async {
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
      return utf8.decode(
        bytes.take(_errorBodyLimit).toList(),
        allowMalformed: true,
      );
    } catch (_) {
      return '';
    }
  }

  static const _errorBodyLimit = 16 * 1024;

  /// The error for a request that failed: [statusError] for an HTTP error
  /// status, and a fixed message otherwise.
  InferenceException failure(FailedRequest failure) => switch (failure.reason) {
    RequestFailure.timeout => InferenceException(
      '$_name request timed out',
      code: 'provider_timeout',
    ),
    RequestFailure.unreachable => InferenceException(
      'Unable to reach $_name',
      code: 'provider_network',
    ),
    RequestFailure.status => statusError(
      failure.statusCode!,
      body: failure.response?.body ?? '',
      headers: failure.response?.headers ?? const {},
    ),
    RequestFailure.malformed => InferenceException(
      '$_name returned an unreadable reply',
      code: 'provider_malformed_response',
    ),
  };
}
