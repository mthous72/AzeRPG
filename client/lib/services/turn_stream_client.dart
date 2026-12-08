import 'dart:convert';

import 'package:http/http.dart' as http;

import 'diagnostic_logger.dart';
import 'secure_key_store.dart';

class TurnStreamException implements Exception {
  const TurnStreamException(this.message, {this.requestId});
  final String message;
  final String? requestId;
  @override
  String toString() => 'TurnStreamException: $message';
}

class TurnStreamClient {
  TurnStreamClient({
    required this.baseUrl,
    http.Client? httpClient,
    DiagnosticLogger? logger,
    this.providerMode = 'direct',
    SecureKeyStore? keyStore,
  })  : _httpClient = httpClient ?? http.Client(),
        _logger = logger ?? const DiagnosticLogger(),
        _keyStore = keyStore;

  final String baseUrl;
  final http.Client _httpClient;
  final DiagnosticLogger _logger;
  final String providerMode;
  final SecureKeyStore? _keyStore;
  String? lastRequestId;

  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    late http.StreamedResponse response;
    try {
      final requestId = _requestId();
      lastRequestId = requestId;
      final request = http.Request(
        'POST',
        Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/turns/stream'),
      )
        ..headers['Content-Type'] = 'application/json'
        ..headers['X-Request-ID'] = requestId
        ..body = jsonEncode({
          'player_input': playerInput,
          if (turnId != null) 'turn_id': turnId
        });
      if (providerMode == 'backend') {
        final uri = Uri.parse(baseUrl);
        if (uri.scheme != 'https') {
          throw const TurnStreamException(
              'Backend provider mode requires HTTPS');
        }
        final key =
            await (_keyStore ?? FlutterSecureKeyStore()).readOpenRouterKey();
        if (key == null || key.trim().isEmpty) {
          throw const TurnStreamException('OpenRouter key is not configured');
        }
        request.headers['X-OpenRouter-Key'] = key.trim();
      }
      response = await _httpClient.send(request);
    } on TurnStreamException {
      rethrow;
    } catch (error) {
      _logger.error('campaign stream request failed: $error');
      throw TurnStreamException('Unable to reach the campaign server',
          requestId: lastRequestId);
    }
    if (response.statusCode != 200) {
      await response.stream.drain();
      final message = response.statusCode == 409
          ? 'This action conflicts with a saved turn. Reload the campaign.'
          : response.statusCode == 503
              ? 'The campaign provider is unavailable. Check its configuration and retry.'
              : 'The campaign server could not complete the turn (HTTP ${response.statusCode}).';
      throw TurnStreamException(message,
          requestId: response.headers['x-request-id'] ?? lastRequestId);
    }
    String? event;
    var completed = false;
    final requestId = response.headers['x-request-id'] ?? lastRequestId;
    lastRequestId = requestId;
    try {
      await for (final line in response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        if (line.startsWith('event: ')) {
          event = line.substring(7);
          continue;
        }
        if (!line.startsWith('data: ')) continue;
        final payload = jsonDecode(line.substring(6)) as Map<String, dynamic>;
        if (event == 'error' || payload.containsKey('error')) {
          throw TurnStreamException(
            payload['error'] as String? ?? 'Turn generation failed',
            requestId: requestId,
          );
        }
        if (event == 'complete') completed = true;
        final text = payload['text'] as String?;
        if (text != null && text.isNotEmpty) yield text;
        event = null;
      }
      if (!completed) {
        throw TurnStreamException('The turn stream disconnected',
            requestId: requestId);
      }
    } on TurnStreamException catch (error) {
      _logger.error('campaign stream failed: ${error.message}');
      rethrow;
    } catch (error) {
      _logger.error('campaign stream disconnected: $error');
      throw TurnStreamException('The turn stream disconnected',
          requestId: requestId);
    }
  }

  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async {
    final response = await _httpClient
        .get(Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/turns'))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw const TurnStreamException('Unable to reload the campaign');
    }
    return (jsonDecode(response.body) as List<dynamic>)
        .cast<Map<String, dynamic>>();
  }

  Future<String> loadRecap(String campaignId) async {
    final response = await _httpClient
        .post(Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/recap'),
            headers: {'Content-Type': 'application/json'}, body: '{}')
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw const TurnStreamException('Unable to load the recap');
    }
    return (jsonDecode(response.body) as Map<String, dynamic>)['summary']
        as String;
  }

  String _requestId() => DateTime.now().microsecondsSinceEpoch.toString();
}
