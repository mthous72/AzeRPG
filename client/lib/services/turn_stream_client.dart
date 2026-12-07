import 'dart:convert';

import 'package:http/http.dart' as http;

class TurnStreamException implements Exception {
  const TurnStreamException(this.message);
  final String message;
  @override
  String toString() => 'TurnStreamException: $message';
}

class TurnStreamUpdate {
  const TurnStreamUpdate({
    this.text,
    this.appliedUpdateIds = const [],
    this.ruleResults = const [],
  });

  final String? text;
  final List<String> appliedUpdateIds;
  final List<Map<String, dynamic>> ruleResults;
}

class TurnStreamClient {
  TurnStreamClient({required this.baseUrl, http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _httpClient;

  Stream<TurnStreamUpdate> streamTurn({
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
        if (event == 'state') {
          final appliedIds =
              (payload['applied_update_ids'] as List<dynamic>? ?? [])
                  .map((item) => item.toString())
                  .toList();
          final rules =
              (payload['rules_results'] as List<dynamic>? ?? [])
                  .whereType<Map<String, dynamic>>()
                  .toList();
          yield TurnStreamUpdate(
            appliedUpdateIds: appliedIds,
            ruleResults: rules,
          );
        } else {
          final text = payload['text'] as String?;
          if (text != null && text.isNotEmpty) {
            yield TurnStreamUpdate(text: text);
          }
        }
        event = null;
      }
    } on TurnStreamException {
      rethrow;
    } catch (_) {
      throw const TurnStreamException('The turn stream disconnected');
    }
  }
}
