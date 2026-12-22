// A slow local model is not cut off (#1017).
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/screens/widgets/play/message_list.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

InferenceProvider _provider(String url) => InferenceProvider(
  id: 'custom',
  name: 'Local',
  baseUrl: url,
  needsKey: false,
);

String _event(Map<String, Object?> delta, [String? finish]) =>
    'data: ${jsonEncode({
      'choices': [
        {'delta': delta, 'finish_reason': finish},
      ],
    })}\n\n';

/// A server that answers after [wait] with [events]. The times are real but
/// short: [timeout] stands for a hosted provider's limit, [replyTimeout] for
/// a local one's.
InferenceClient _client(
  List<String> events, {
  Duration wait = Duration.zero,
  Duration? replyTimeout = const Duration(seconds: 5),
  List<Map<String, dynamic>>? sent,
}) => InferenceClient(
  provider: _provider('http://localhost:8080/v1'),
  readKey: () async => null,
  timeout: const Duration(milliseconds: 50),
  replyTimeout: replyTimeout,
  heartbeatEvery: const Duration(milliseconds: 40),
  httpClient: MockClient.streaming((request, body) async {
    sent?.add(
      jsonDecode((request as http.Request).body) as Map<String, dynamic>,
    );
    await Future<void>.delayed(wait);
    return http.StreamedResponse(
      Stream.fromIterable(events.map(utf8.encode)),
      200,
    );
  }),
);

Future<String> _generate(InferenceClient client) =>
    client.generate(systemPrompt: 's', userMessage: 'u');

void main() {
  test('local hosts are told apart from hosted ones', () {
    for (final host in [
      'localhost',
      '127.0.0.1',
      '10.0.0.5',
      '172.20.1.1',
      '192.168.1.20',
      '100.100.1.1',
      '[::1]',
      '[fd00::1]',
      'mybox',
      'mybox.local',
      'mybox.tail1234.ts.net',
    ]) {
      expect(_provider('http://$host:8080/v1').isLocal, isTrue, reason: host);
    }
    for (final host in [
      'openrouter.ai',
      '8.8.8.8',
      '172.32.0.1',
      'fd.example.com',
    ]) {
      expect(_provider('https://$host/v1').isLocal, isFalse, reason: host);
    }
  });

  test('a reply slower than the hosted limit arrives, streamed', () async {
    final sent = <Map<String, dynamic>>[];
    final client = _client(
      [
        _event({'content': 'Hello '}),
        _event({'content': 'there'}, 'stop'),
      ],
      wait: const Duration(milliseconds: 200),
      sent: sent,
    );
    expect(await _generate(client), 'Hello there');
    expect(sent.single['stream'], isTrue);
  });

  test('a waiting local turn reports that it is working', () async {
    var activity = 0;
    final client = _client([
      _event({'content': 'x'}, 'stop'),
    ], wait: const Duration(milliseconds: 300));
    final reply = await client
        .streamChat(
          messages: [
            {'role': 'user', 'content': 'u'},
          ],
          onActivity: () => activity++,
        )
        .join();
    expect(reply, 'x');
    expect(activity, greaterThanOrEqualTo(3));
    final after = activity;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(activity, after);
  });

  test('a server that never answers still times out', () async {
    final client = _client(
      const [],
      wait: const Duration(seconds: 2),
      replyTimeout: const Duration(milliseconds: 100),
    );
    await expectLater(
      _generate(client),
      throwsA(
        isA<InferenceException>().having(
          (e) => e.code,
          'code',
          'provider_timeout',
        ),
      ),
    );
  });

  test('a cut-off reply keeps its text, and an empty one throws', () async {
    expect(
      await _generate(
        _client([
          _event({'content': 'part'}, 'length'),
        ]),
      ),
      'part',
    );
    await expectLater(
      _generate(_client([_event({}, 'length')])),
      throwsA(
        isA<InferenceException>().having(
          (e) => e.code,
          'code',
          'provider_truncated',
        ),
      ),
    );
  });

  testWidgets('Thinking says it is still waiting after a while', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ThinkingLine())),
    );
    expect(find.text(ThinkingLine.text), findsOneWidget);
    await tester.pump(ThinkingLine.patience);
    expect(find.text('${ThinkingLine.waitingText} 30 s'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
