import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../api_routes.dart';
import '../json_http.dart';
import '../network_timeouts.dart';
import '../secure_key_store.dart';
import '../sse_parser.dart';
import 'turn_provider.dart';

/// Turns played and kept by the AzeRPG backend.
class BackendTurnProvider implements TurnProvider {
  BackendTurnProvider({
    required this.baseUrl,
    required http.Client httpClient,
    SecureKeyStore? keyStore,
    required this.timeouts,
  })  : _httpClient = httpClient,
        _keyStore = keyStore;

  final String baseUrl;
  late final ApiRoutes _routes = ApiRoutes(baseUrl);
  final http.Client _httpClient;

  /// The player's OpenRouter key, sent with each turn when one is stored.
  final SecureKeyStore? _keyStore;

  /// How long to wait for the turn stream, the turn list and the recap.
  final NetworkTimeouts timeouts;

  /// The backend sends a turn's state changes as a message with this prefix.
  static const stateMarker = '__AZERPG_STATE__:';

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    final request = http.Request(
      'POST',
      _routes.turnStream(campaignId),
    )
      ..headers['Content-Type'] = 'application/json'
      ..headers['X-Request-ID'] = trace.requestId
      ..body = jsonEncode(
          {'player_input': playerInput, if (turnId != null) 'turn_id': turnId});
    final key = await _keyStore?.readOpenRouterKey();
    if (key != null && key.trim().isNotEmpty) {
      // The key is sent only over HTTPS, or to a server on this machine.
      if (!_isSecureOrLoopback(Uri.parse(baseUrl))) {
        throw TurnStreamException('Backend provider mode requires HTTPS',
            requestId: trace.requestId, code: 'insecure_transport');
      }
      request.headers['X-OpenRouter-Key'] = key.trim();
    }
    final response = await sendWithTimeout(
      () => _httpClient.send(request),
      timeout: timeouts.turnStart,
      anyError: true,
      onFailure: (failure) =>
          TurnStreamException('Unable to reach the campaign server',
              requestId: trace.requestId,
              code: switch (failure) {
                HttpFailure.timeout => 'server_timeout',
                HttpFailure.unreachable => 'server_unreachable',
              }),
    );
    // The server echoes the ID it used; it replaces one it would not accept.
    final requestId = response.headers['x-request-id'] ?? trace.requestId;
    trace.requestId = requestId;
    trace.httpStatus = response.statusCode;
    if (response.statusCode != 200) {
      await response.stream.drain();
      final (message, code) = switch (response.statusCode) {
        401 => (
            'The campaign server needs your OpenRouter key. '
                'Add it in OpenRouter settings.',
            'server_key_required'
          ),
        404 => (
            'The campaign server does not know this campaign.',
            'campaign_not_found'
          ),
        409 => (
            'This action conflicts with a saved turn. Reload the campaign.',
            'turn_conflict'
          ),
        503 => (
            'The campaign provider is unavailable. Check its configuration and retry.',
            'server_unavailable'
          ),
        _ => (
            'The campaign server could not complete the turn (HTTP ${response.statusCode}).',
            'server_error'
          ),
      };
      throw TurnStreamException(message,
          requestId: requestId, code: code, httpStatus: response.statusCode);
    }
    var completed = false;
    try {
      await for (final event in response.stream
          .timeout(timeouts.turnIdle)
          .transform(const SseParser())) {
        final decoded = jsonDecode(event.data);
        final payload = decoded is Map<String, dynamic>
            ? decoded
            : const <String, dynamic>{};
        if (event.event == 'error' || payload.containsKey('error')) {
          throw TurnStreamException(
              errorDetail(payload['error']) ?? 'Turn generation failed',
              requestId: requestId,
              code: _errorCode(payload['code']));
        }
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Turn stream event is not an object');
        }
        if (event.event == 'complete') completed = true;
        final text = payload['text'];
        if (text is String && text.isNotEmpty) {
          yield text.startsWith(stateMarker)
              ? TurnEvent.stateOutcome(text.substring(stateMarker.length))
              : TurnEvent.narration(text);
        }
      }
      if (!completed) {
        throw TurnStreamException('The turn stream disconnected',
            requestId: requestId, code: 'stream_disconnected');
      }
    } on TurnStreamException {
      rethrow;
    } on TimeoutException {
      // Passed on as a timeout, so the page can report it as one.
      rethrow;
    } on FormatException {
      // The exception's message can quote the event, which may hold narration.
      throw TurnStreamException('The campaign server sent an unreadable reply',
          requestId: requestId, code: 'stream_malformed');
    } catch (_) {
      throw TurnStreamException('The turn stream disconnected',
          requestId: requestId, code: 'stream_disconnected');
    }
  }

  /// The backend's engine is frozen (ADR-009) and tracks no position.
  @override
  Future<CurrentScene?> loadScene(String campaignId) async => null;

  /// The backend keeps no hit points or conditions for a campaign.
  @override
  Future<List<String>> loadStatus(String campaignId) async => const [];

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) => requestJson(
        () => _httpClient.get(_routes.turns(campaignId)),
        timeout: timeouts.request,
        accept: (status) => status == 200,
        anyError: true,
        read: (json) => jsonObjectList(json).map(TurnRecord.fromJson).toList(),
        onFailure: (failure) =>
            _loadFailure('Unable to reload the campaign', failure),
      );

  @override
  Future<String> loadRecap(String campaignId) => requestJson(
        () => _httpClient.post(_routes.recap(campaignId),
            headers: {'Content-Type': 'application/json'}, body: '{}'),
        timeout: timeouts.recap,
        accept: (status) => status == 200,
        anyError: true,
        read: (json) => switch (jsonObject(json)['summary']) {
          final String summary => summary,
          _ => throw const FormatException('The recap has no summary'),
        },
        onFailure: (failure) =>
            _loadFailure('Unable to load the recap', failure),
      );

  /// The error for a failed load: [message] when the server answered, and
  /// the reason when it did not.
  static TurnStreamException _loadFailure(
          String message, FailedRequest failure) =>
      switch (failure.reason) {
        RequestFailure.timeout => const TurnStreamException(
            'The campaign server did not respond in time',
            code: 'server_timeout'),
        RequestFailure.unreachable => const TurnStreamException(
            'Unable to reach the campaign server',
            code: 'server_unreachable'),
        RequestFailure.status => TurnStreamException(message,
            code: 'server_error', httpStatus: failure.statusCode),
        RequestFailure.malformed =>
          TurnStreamException(message, code: 'response_malformed'),
      };

  static final _codePattern = RegExp(r'^[a-z][a-z0-9_]{0,63}$');

  /// The backend's error code, or a generic one if it sent none we trust.
  static String _errorCode(Object? code) =>
      code is String && _codePattern.hasMatch(code)
          ? code
          : 'server_reported_error';

  static bool _isSecureOrLoopback(Uri uri) =>
      uri.scheme == 'https' ||
      const {'localhost', '127.0.0.1', '::1'}.contains(uri.host);
}
