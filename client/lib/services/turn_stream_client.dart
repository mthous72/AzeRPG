import 'dart:convert';

import 'package:http/http.dart' as http;

import 'diagnostic_logger.dart';

class TurnStreamException implements Exception {
  const TurnStreamException(this.message);
  final String message;
  @override
  String toString() => 'TurnStreamException: $message';
}

class TurnStreamClient {
  TurnStreamClient({
    required this.baseUrl,
    http.Client? httpClient,
    DiagnosticLogger? logger,
  })  : _httpClient = httpClient ?? http.Client(),
        _logger = logger ?? const DiagnosticLogger();

  final String baseUrl;
  final http.Client _httpClient;
  final DiagnosticLogger _logger;

  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
  }) async* {
    late http.StreamedResponse response;
    try {
      final request = http.Request(
        'POST',
        Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/turns/stream'),
      )
        ..headers['Content-Type'] = 'application/json'
        ..headers['X-Request-ID'] = _requestId()
        ..body = jsonEncode({'player_input': playerInput});
      response = await _httpClient.send(request);
    } catch (error) {
      _logger.error('campaign stream request failed: $error');
      throw const TurnStreamException('Unable to reach the campaign server');
    }
    if (response.statusCode != 200) {
      await response.stream.drain();
      throw TurnStreamException(
        'Campaign server returned HTTP ${response.statusCode}',
      );
    }
    String? event;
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
          );
        }
        final text = payload['text'] as String?;
        if (text != null && text.isNotEmpty) yield text;
        event = null;
      }
    } on TurnStreamException catch (error) {
      _logger.error('campaign stream failed: ${error.message}');
      rethrow;
    } catch (error) {
      _logger.error('campaign stream disconnected: $error');
      throw const TurnStreamException('The turn stream disconnected');
    }
  }

  String _requestId() => DateTime.now().microsecondsSinceEpoch.toString();
}
