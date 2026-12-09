import 'dart:convert';

import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'support/turn_stream.dart';

TurnStreamClient clientFor(String body) => TurnStreamClient(
      baseUrl: 'http://test',
      httpClient: MockClient.streaming((request, bodyStream) async {
        final data = jsonDecode(await utf8.decoder.bind(bodyStream).join())
            as Map<String, dynamic>;
        expect(data['turn_id'], 'turn-123');
        return http.StreamedResponse(Stream.value(utf8.encode(body)), 200,
            headers: {'x-request-id': 'request-123'});
      }),
    );

void main() {
  test('requires a completion event after streamed narration', () async {
    final stream = clientFor('data: {"text":"partial"}\n\n')
        .streamTurn(campaignId: 'c', playerInput: 'look', turnId: 'turn-123');
    await expectLater(
        stream,
        emitsInOrder([
          'partial',
          emitsError(isA<TurnStreamException>()
              .having((e) => e.requestId, 'request ID', 'request-123')),
          emitsDone,
        ]));
  });

  test('accepts completed streams', () async {
    final stream =
        clientFor('data: {"text":"done"}\n\nevent: complete\ndata: {}\n\n')
            .streamTurn(
                campaignId: 'c', playerInput: 'look', turnId: 'turn-123');
    await expectLater(stream, emitsInOrder(['done', emitsDone]));
  });
}
