import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../secure_key_store.dart';
import '../sse_parser.dart';
import 'turn_provider.dart';

/// Turns played and kept by the AzeRPG backend.
class BackendTurnProvider implements TurnProvider {
  BackendTurnProvider({
    required this.baseUrl,
    required http.Client httpClient,
    SecureKeyStore? keyStore,
    required this.connectTimeout,
    required this.requestTimeout,
    required this.recapTimeout,
    required this.idleTimeout,
  })  : _httpClient = httpClient,
        _keyStore = keyStore;

  final String baseUrl;
  final http.Client _httpClient;

  /// The player's OpenRouter key, sent with each turn when one is stored.
  final SecureKeyStore? _keyStore;

  /// How long to wait for the campaign server to start a turn stream.
  final Duration connectTimeout;

  /// How long to wait for the turn list.
  final Duration requestTimeout;

  /// How long to wait for a recap; the backend writes it with the model.
  final Duration recapTimeout;

  /// How long a started turn stream may go without sending anything. It ends
  /// the HTTP stream itself, so a stalled connection is closed, not leaked.
  final Duration idleTimeout;

  /// The backend sends a turn's state changes as a message with this prefix.
  static const stateMarker = '__AZERPG_STATE__:';

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    late http.StreamedResponse response;
    try {
      final request = http.Request(
        'POST',
        Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/turns/stream'),
      )
        ..headers['Content-Type'] = 'application/json'
        ..headers['X-Request-ID'] = trace.requestId
        ..body = jsonEncode({
          'player_input': playerInput,
          if (turnId != null) 'turn_id': turnId
        });
      final key = await _keyStore?.readOpenRouterKey();
      if (key != null && key.trim().isNotEmpty) {
        // The key is sent only over HTTPS, or to a server on this machine.
        if (!_isSecureOrLoopback(Uri.parse(baseUrl))) {
          throw TurnStreamException('Backend provider mode requires HTTPS',
              requestId: trace.requestId, code: 'insecure_transport');
        }
        request.headers['X-OpenRouter-Key'] = key.trim();
      }
      response = await _httpClient.send(request).timeout(connectTimeout);
    } on TurnStreamException {
      rethrow;
    } catch (error) {
      throw TurnStreamException('Unable to reach the campaign server',
          requestId: trace.requestId,
          code: error is TimeoutException
              ? 'server_timeout'
              : 'server_unreachable');
    }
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
          .timeout(idleTimeout)
          .transform(const SseParser())) {
        final decoded = jsonDecode(event.data);
        final payload = decoded is Map<String, dynamic>
            ? decoded
            : const <String, dynamic>{};
        if (event.event == 'error' || payload.containsKey('error')) {
          throw TurnStreamException(_errorMessage(payload['error']),
              requestId: requestId, code: _errorCode(payload['code']));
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

  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async {
    final response = await _httpClient
        .get(Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/turns'))
        .timeout(requestTimeout);
    if (response.statusCode != 200) {
      throw const TurnStreamException('Unable to reload the campaign');
    }
    return (jsonDecode(response.body) as List<dynamic>)
        .cast<Map<String, dynamic>>();
  }

  @override
  Future<String> loadRecap(String campaignId) async {
    final response = await _httpClient
        .post(Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/recap'),
            headers: {'Content-Type': 'application/json'}, body: '{}')
        .timeout(recapTimeout);
    if (response.statusCode != 200) {
      throw const TurnStreamException('Unable to load the recap');
    }
    final decoded = jsonDecode(response.body);
    final summary = decoded is Map<String, dynamic> ? decoded['summary'] : null;
    if (summary is! String) {
      throw const TurnStreamException('Unable to load the recap');
    }
    return summary;
  }

  /// The text of a stream `error` value: a string, or an object's `message`
  /// or `detail`.
  static String _errorMessage(Object? error) {
    if (error is String && error.trim().isNotEmpty) return error;
    if (error is Map) {
      for (final key in const ['message', 'detail']) {
        final value = error[key];
        if (value is String && value.trim().isNotEmpty) return value;
      }
    }
    return 'Turn generation failed';
  }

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
