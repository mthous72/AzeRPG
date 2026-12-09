// Client turn diagnostics: correlated, categorised and free of content (#94).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _key = 'sk-or-v1-0123456789abcdef0123456789abcdef';
const _input = 'INPUT-MARKER-oar';
const _narration = 'REPLY-MARKER-harbour';
const _campaignId = 'campaign-marker-7';

class _Records {
  final records = <DiagnosticRecord>[];

  DiagnosticLogger get logger => DiagnosticLogger(sink: records.add);

  List<Map<String, Object?>> events(String name) => [
        for (final record in records)
          if (record.fields['event'] == name) record.fields,
      ];

  Map<String, Object?> get turn => events('turn_stream').single;

  String get output => records.map((record) => record.toJson()).join('\n');

  void expectNoContent() {
    for (final secret in [_key, '0123456789abcdef', _input, _narration]) {
      expect(output, isNot(contains(secret)));
    }
    expect(output, isNot(contains(_campaignId)));
  }
}

http.StreamedResponse _response(String body,
        {int status = 200, String? requestId = 'server-req-1'}) =>
    http.StreamedResponse(Stream.value(utf8.encode(body)), status,
        headers: {if (requestId != null) 'x-request-id': requestId});

String _text(String text) => 'data: ${jsonEncode({'text': text})}\n\n';
const _complete = 'event: complete\ndata: {"turn_id": "t-1"}\n\n';

TurnStreamClient _backend(_Records logs, http.Client httpClient,
        {Duration idleTimeout = const Duration(seconds: 40)}) =>
    TurnStreamClient(
      baseUrl: 'http://localhost:8000',
      httpClient: httpClient,
      logger: logs.logger,
      keyStore: InMemorySecureKeyStore()..writeOpenRouterKey(_key),
      idleTimeout: idleTimeout,
    );

Stream<String> _turn(TurnStreamClient client, {String? turnId}) => client
    .streamTurn(campaignId: _campaignId, playerInput: _input, turnId: turnId);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );

  group('backend mode', () {
    test('a completed turn logs its request ID, status and chunks', () async {
      final logs = _Records();
      String? sentId;
      final client = _backend(logs, MockClient.streaming((request, _) async {
        sentId = request.headers['X-Request-ID'];
        return _response(
            _text('The $_narration ') + _text('is calm.') + _complete,
            requestId: sentId);
      }));

      final narration = await _turn(client).join();

      expect(narration, 'The $_narration is calm.');
      final event = logs.turn;
      expect(event['level'], 'info');
      expect(event['logger'], 'azerpg.client');
      expect(event['request_id'], sentId);
      expect(sentId, matches(RegExp(r'^[a-z0-9]+-[a-z0-9]+$')));
      expect(event['provider_mode'], 'backend');
      expect(event['operation'], 'turn');
      expect(event['outcome'], 'ok');
      expect(event['category'], isNull);
      expect(event['http_status'], 200);
      expect(event['attempt'], 1);
      expect(event['retry'], isFalse);
      expect(event['chunks'], 2);
      expect(event['duration_ms'], isA<int>());
      logs.expectNoContent();
    });

    test('a backend error keeps its code for operators and its safe message',
        () async {
      final logs = _Records();
      final client = _backend(
          logs,
          MockClient.streaming(
              (_, __) async => _response('event: error\ndata: ${jsonEncode({
                        'error': 'OpenRouter returned HTTP 429',
                        'code': 'provider_rate_limited',
                      })}\n\n')));

      await expectLater(
        _turn(client).drain<void>(),
        throwsA(isA<TurnStreamException>()
            .having((e) => e.message, 'message', 'OpenRouter returned HTTP 429')
            .having((e) => e.code, 'code', 'provider_rate_limited')
            .having((e) => e.requestId, 'requestId', 'server-req-1')),
      );
      final event = logs.turn;
      expect(event['level'], 'warning');
      expect(event['outcome'], 'error');
      expect(event['category'], 'provider_rate_limited');
      expect(event['request_id'], 'server-req-1');
    });

    test('an untrusted error code is replaced', () async {
      final logs = _Records();
      final client = _backend(
          logs,
          MockClient.streaming(
              (_, __) async => _response('event: error\ndata: ${jsonEncode({
                        'error': 'Failed',
                        'code': 'Bad Code $_key',
                      })}\n\n')));

      await expectLater(
          _turn(client).drain<void>(), throwsA(isA<TurnStreamException>()));
      expect(logs.turn['category'], 'server_reported_error');
      logs.expectNoContent();
    });

    test('HTTP failures are categorised with their status', () async {
      for (final (status, category) in [
        (401, 'server_key_required'),
        (404, 'campaign_not_found'),
        (409, 'turn_conflict'),
        (503, 'server_unavailable'),
        (500, 'server_error'),
      ]) {
        final logs = _Records();
        final client = _backend(
            logs,
            MockClient.streaming((_, __) async =>
                _response('{"detail": "$_narration"}', status: status)));

        await expectLater(
          _turn(client).drain<void>(),
          throwsA(isA<TurnStreamException>()
              .having((e) => e.httpStatus, 'httpStatus', status)
              .having(
                  (e) => e.message, 'message', isNot(contains(_narration)))),
        );
        expect(logs.turn['category'], category);
        expect(logs.turn['http_status'], status);
      }
    });

    test('an unreachable server is categorised', () async {
      final logs = _Records();
      final client = _backend(
          logs,
          MockClient.streaming(
              (_, __) async => throw const SocketException('refused')));

      await expectLater(
          _turn(client).drain<void>(), throwsA(isA<TurnStreamException>()));
      expect(logs.turn['category'], 'server_unreachable');
      expect(logs.turn['http_status'], isNull);
    });

    test('a malformed stream is categorised without quoting it', () async {
      final logs = _Records();
      final client = _backend(
          logs,
          MockClient.streaming((_, __) async =>
              _response('data: {"text": "$_narration" broken\n\n')));

      await expectLater(
        _turn(client).drain<void>(),
        throwsA(isA<TurnStreamException>()
            .having((e) => e.code, 'code', 'stream_malformed')
            .having((e) => e.message, 'message', isNot(contains(_narration)))),
      );
      expect(logs.turn['category'], 'stream_malformed');
      logs.expectNoContent();
    });

    test('a stream that ends early is a disconnection', () async {
      final logs = _Records();
      final client = _backend(logs,
          MockClient.streaming((_, __) async => _response(_text('Half'))));

      await expectLater(
          _turn(client).drain<void>(), throwsA(isA<TurnStreamException>()));
      expect(logs.turn['category'], 'stream_disconnected');
      expect(logs.turn['chunks'], 1);
    });

    test('a stalled stream is logged as a timeout', () async {
      final logs = _Records();
      final body = StreamController<List<int>>();
      final client = _backend(
          logs,
          MockClient.streaming(
              (_, __) async => http.StreamedResponse(body.stream, 200)),
          idleTimeout: const Duration(milliseconds: 20));

      await expectLater(
          _turn(client).drain<void>(), throwsA(isA<TimeoutException>()));
      expect(logs.turn['outcome'], 'timeout');
      expect(logs.turn['category'], 'stream_idle_timeout');
      await body.close();
    });

    test('a retry of the same turn is counted', () async {
      final logs = _Records();
      var calls = 0;
      final client = _backend(logs, MockClient.streaming((_, __) async {
        calls++;
        return calls == 1
            ? _response('', status: 503)
            : _response(_text('Done.') + _complete);
      }));

      await expectLater(_turn(client, turnId: 't-1').drain<void>(),
          throwsA(isA<TurnStreamException>()));
      await _turn(client, turnId: 't-1').drain<void>();

      final events = logs.events('turn_stream');
      expect([for (final e in events) e['attempt']], [1, 2]);
      expect([for (final e in events) e['retry']], [false, true]);
      expect([for (final e in events) e['outcome']], ['error', 'ok']);
    });

    test('cancelling a turn is logged as cancelled', () async {
      final logs = _Records();
      final body = StreamController<List<int>>();
      final client = _backend(
          logs,
          MockClient.streaming(
              (_, __) async => http.StreamedResponse(body.stream, 200)));
      final firstChunk = Completer<void>();
      final subscription = _turn(client).listen((_) {
        if (!firstChunk.isCompleted) firstChunk.complete();
      });
      body.add(utf8.encode(_text('Partial')));
      await firstChunk.future;

      await subscription.cancel();

      expect(logs.turn['outcome'], 'cancelled');
      expect(logs.turn['category'], isNull);
      expect(logs.turn['chunks'], 1);
      await body.close();
    });
  });

  group('direct mode', () {
    late LocalDatabase database;

    setUp(() async => database = await LocalDatabase.open());
    tearDown(() => database.close());

    Future<String> campaign() async {
      final api = CampaignApiClient(baseUrl: '', localDatabase: database);
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final user = await api.saveCharacter(
          character: {'id': 'u-$stamp', 'name': 'Ari', 'role': 'user'},
          expectedRole: 'user');
      final npc = await api.saveCharacter(
          character: {'id': 'n-$stamp', 'name': 'Edrin', 'role': 'npc'},
          expectedRole: 'npc');
      return (await api.createCampaign(
        title: 'Ash Coast',
        premise: 'A storm.',
        userCharacterId: user['id'] as String,
        primaryNpcId: npc['id'] as String,
      ))
          .id;
    }

    TurnStreamClient direct(_Records logs, int status) => TurnStreamClient(
          baseUrl: '',
          providerMode: 'direct',
          localDatabase: database,
          logger: logs.logger,
          openRouterClient: OpenRouterClient(
            keyStore: InMemorySecureKeyStore()..writeOpenRouterKey(_key),
            httpClient: MockClient.streaming((_, __) async =>
                http.StreamedResponse(
                    Stream.value(utf8.encode('{"error": "$_key"}')), status)),
          ),
        );

    test('OpenRouter failures keep their category and status', () async {
      for (final (status, category, message) in [
        (401, 'provider_auth', 'rejected the key'),
        (402, 'provider_payment_required', 'out of credit'),
        (429, 'provider_rate_limited', 'limiting requests'),
        (502, 'provider_unavailable', 'unavailable'),
        (400, 'provider_rejected', 'request failed'),
      ]) {
        final logs = _Records();
        final client = direct(logs, status);
        final id = await campaign();

        final error = await client
            .streamTurn(
                campaignId: id, playerInput: _input, turnId: 't-$status')
            .drain<void>()
            .then<Object?>((_) => null, onError: (Object e) => e);

        expect(error, isA<TurnStreamException>());
        final failure = error! as TurnStreamException;
        expect(failure.message, contains(message));
        expect(failure.message, isNot(contains(_key)));
        expect(failure.requestId, logs.turn['request_id']);
        expect(logs.turn['provider_mode'], 'direct');
        expect(logs.turn['category'], category);
        expect(logs.turn['http_status'], status);
        logs.expectNoContent();
      }
    });
  });

  group('redaction', () {
    test('removes credentials and key-like values', () {
      for (final (text, secret) in [
        ('Authorization: Bearer abc.def-123', 'abc.def-123'),
        ('authorization=Basic dXNlcjpwYXNz', 'dXNlcjpwYXNz'),
        ('{"X-OpenRouter-Key": "player-key-value"}', 'player-key-value'),
        ('{"api_key": "abc123"}', 'abc123'),
        ('password=hunter2 next', 'hunter2'),
        ('the key $_key leaked', '0123456789abcdef'),
        ('token ${'Ab9' * 12} here', 'Ab9' * 12),
      ]) {
        final safe = DiagnosticLogger.redact(text);
        expect(safe, isNot(contains(secret)), reason: text);
        expect(safe, contains('[REDACTED]'), reason: text);
      }
    });

    test('keeps identifiers readable', () {
      const text =
          'turn 3f2b8c1e-9d4a-4f6b-8a2e-7c1d5e9f0a3b stream_idle_timeout';
      expect(DiagnosticLogger.redact(text), text);
    });

    test('messages and string fields are redacted and bounded', () {
      final logs = _Records();
      logs.logger.error('failed with Bearer $_key', requestId: 'r-1');
      logs.logger.event('sample', {'note': 'x' * 1000, 'count': 3});

      expect(logs.output, isNot(contains(_key)));
      expect(logs.records.first.fields['request_id'], 'r-1');
      final note = logs.records.last.fields['note']! as String;
      expect(note.length, lessThan(400));
      expect(logs.records.last.fields['count'], 3);
    });
  });
}
