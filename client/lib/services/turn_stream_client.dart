import 'dart:convert';

import 'package:http/http.dart' as http;

class TurnStreamException implements Exception {
  const TurnStreamException(this.message);
  final String message;
  @override
  String toString() => 'TurnStreamException: $message';
}

class TurnStreamClient {
  TurnStreamClient({required this.baseUrl, http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _httpClient;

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
        ..body = jsonEncode({'player_input': playerInput});
      response = await _httpClient.send(request);
    } catch (_) {
      throw const TurnStreamException('Unable to reach the campaign server');
    }
    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      throw TurnStreamException(
        body.isEmpty
            ? 'Campaign server returned HTTP ${response.statusCode}'
            : body,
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
    } on TurnStreamException {
      rethrow;
    } catch (_) {
      throw const TurnStreamException('The turn stream disconnected');
    }
  }
}
