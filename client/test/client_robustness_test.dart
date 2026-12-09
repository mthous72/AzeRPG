import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaign_api_client.dart';
// The io library directly: these tests cover its recovery helpers.
import 'package:azerpg_client/services/local_database_io.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/sse_parser.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'conversation_page_test.dart' show MemoryStorage;

/// Parses [chunks] (sent as separate network reads) into events.
Future<List<SseEvent>> _parse(List<String> chunks) =>
    Stream<List<int>>.fromIterable(chunks.map(utf8.encode))
        .transform(const SseParser())
        .toList();

TurnStreamClient _backendClient(String body) => TurnStreamClient(
      baseUrl: 'http://test',
      httpClient: MockClient.streaming((request, bodyStream) async {
        await bodyStream.drain<void>();
        return http.StreamedResponse(Stream.value(utf8.encode(body)), 200);
      }),
    );

class _RecapFailingClient extends TurnStreamClient {
  _RecapFailingClient() : super(baseUrl: 'http://test');

  @override
  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async => [
        {'id': 't1', 'player_input': 'look', 'narration': 'A quiet road.'},
        // A turn saved without narration must not block the page.
        {'id': 't2', 'player_input': 'wait', 'narration': null},
      ];

  @override
  Future<String> loadRecap(String campaignId) async =>
      throw const TurnStreamException('Unable to load the recap');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );

  group('SseParser', () {
    test('accepts data with and without the space after the colon', () async {
      final events = await _parse(['data:{"a":1}\n\n', 'data: {"b":2}\n\n']);
      expect(events.map((e) => e.data), ['{"a":1}', '{"b":2}']);
      expect(events.map((e) => e.event), ['message', 'message']);
    });

    test('joins multi-line data and keeps the event type', () async {
      final events =
          await _parse(['event: complete\ndata: line one\ndata: line two\n\n']);
      expect(events.single.event, 'complete');
      expect(events.single.data, 'line one\nline two');
    });

    test('skips comments and events without data, and resets the type',
        () async {
      final events = await _parse([
        ': keep-alive\n\n',
        'event: ping\n\n',
        'data: after\n\n',
      ]);
      expect(events.single.event, 'message');
      expect(events.single.data, 'after');
    });

    test('handles CRLF and a line split across network reads', () async {
      final events =
          await _parse(['event: comp', 'lete\r\ndata: {"x"', ':1}\r\n\r\n']);
      expect(events.single.event, 'complete');
      expect(events.single.data, '{"x":1}');
    });

    test('delivers an event left pending when the stream ends', () async {
      final events = await _parse(['data: last']);
      expect(events.single.data, 'last');
    });
  });

  group('TurnStreamClient', () {
    test('reads data lines without a space and multi-line data', () async {
      final chunks = await _backendClient(
        'data:{"text":"The gate"}\n\n'
        'data: {"text":\ndata: " creaks."}\n\n'
        'event: complete\ndata: {}\n\n',
      ).streamTurn(campaignId: 'c', playerInput: 'open').toList();
      expect(chunks.join(), 'The gate creaks.');
    });

    test('shows the message of an error sent as an object', () async {
      final stream = _backendClient(
        'event: error\ndata: {"error":{"message":"The model is busy"}}\n\n',
      ).streamTurn(campaignId: 'c', playerInput: 'open');
      await expectLater(
          stream,
          emitsError(isA<TurnStreamException>()
              .having((e) => e.message, 'message', 'The model is busy')));
    });

    test('falls back to a generic message for an unreadable error', () async {
      final stream = _backendClient('event: error\ndata: {"error":42}\n\n')
          .streamTurn(campaignId: 'c', playerInput: 'open');
      await expectLater(
          stream,
          emitsError(isA<TurnStreamException>()
              .having((e) => e.message, 'message', 'Turn generation failed')));
    });

    test('times out a server that never starts the stream', () async {
      final client = TurnStreamClient(
        baseUrl: 'http://test',
        connectTimeout: const Duration(milliseconds: 20),
        httpClient: MockClient.streaming(
            (_, __) => Completer<http.StreamedResponse>().future),
      );
      await expectLater(
          client.streamTurn(campaignId: 'c', playerInput: 'open'),
          emitsError(isA<TurnStreamException>().having((e) => e.message,
              'message', 'Unable to reach the campaign server')));
    });
  });

  test('times out a turn stream that stops sending', () async {
    final stalled = StreamController<List<int>>();
    stalled.add(utf8.encode('data: {"text":"The gate"}\n\n'));
    final client = TurnStreamClient(
      baseUrl: 'http://test',
      idleTimeout: const Duration(milliseconds: 50),
      httpClient: MockClient.streaming(
          (_, __) async => http.StreamedResponse(stalled.stream, 200)),
    );
    await expectLater(client.streamTurn(campaignId: 'c', playerInput: 'open'),
        emitsInOrder(['The gate', emitsError(isA<TimeoutException>())]));
    await stalled.close();
  });

  group('OpenRouterClient', () {
    OpenRouterClient clientFor(Stream<List<int>> body,
            {Duration timeout = const Duration(seconds: 5)}) =>
        OpenRouterClient(
          keyStore: _KeyStore(),
          timeout: timeout,
          httpClient: MockClient.streaming(
              (_, __) async => http.StreamedResponse(body, 200)),
        );

    test('skips the usage-only final chunk', () async {
      final chunks = await clientFor(Stream.value(utf8.encode(
        ': OPENROUTER PROCESSING\n\n'
        'data:{"choices":[{"delta":{"content":"Hi"}}]}\n\n'
        'data: {"choices":[],"usage":{"total_tokens":3}}\n\n'
        'data: [DONE]\n\n',
      ))).streamGenerate(systemPrompt: 's', userMessage: 'u').toList();
      expect(chunks, ['Hi']);
    });

    test('ends a stream that stops sending', () async {
      final stalled = StreamController<List<int>>();
      stalled.add(
          utf8.encode('data: {"choices":[{"delta":{"content":"Hi"}}]}\n\n'));
      final stream =
          clientFor(stalled.stream, timeout: const Duration(milliseconds: 50))
              .streamGenerate(systemPrompt: 's', userMessage: 'u');
      await expectLater(
          stream,
          emitsInOrder([
            'Hi',
            emitsError(isA<OpenRouterException>().having(
                (e) => e.message, 'message', 'OpenRouter stopped responding')),
          ]));
      await stalled.close();
    });
  });

  test('campaign API calls time out with a readable error', () async {
    final client = CampaignApiClient(
      baseUrl: 'http://test',
      timeout: const Duration(milliseconds: 20),
      httpClient: MockClient((_) => Completer<http.Response>().future),
    );
    for (final call in <Future<Object?> Function()>[
      () => client.createCampaign(
          title: 't', premise: 'p', userCharacterId: 'u', primaryNpcId: 'n'),
      () => client.listSnapshots('c'),
      () => client.restoreSnapshot(campaignId: 'c', snapshotId: 's'),
    ]) {
      await expectLater(
          call(),
          throwsA(isA<CampaignApiException>().having((e) => e.message,
              'message', 'The campaign server did not respond in time')));
    }
  });

  group('LocalDatabase recovery', () {
    /// The error SQLite raises for [run] against a database at [file].
    Future<Object> sqliteError(
        String file, Future<void> Function(Database db) run) async {
      sqfliteFfiInit();
      try {
        final db = await databaseFactoryFfi.openDatabase(file);
        try {
          await run(db);
        } finally {
          await db.close();
        }
      } catch (error) {
        return error;
      }
      fail('SQLite raised no error');
    }

    test('treats only damage as corruption', () async {
      final dir = await Directory.systemTemp.createTemp('azerpg-corrupt');
      addTearDown(() => dir.delete(recursive: true));
      final garbage = '${dir.path}/garbage.sqlite3';
      await File(garbage).writeAsString('this is not a database file' * 200);

      final notADatabase = await sqliteError(
          garbage, (db) => db.rawQuery('SELECT * FROM sqlite_master'));
      final badQuery = await sqliteError(
          '${dir.path}/ok.sqlite3', (db) => db.rawQuery('SELECT FROM nothing'));

      expect(LocalDatabase.isCorruption(notADatabase), isTrue);
      expect(LocalDatabase.isCorruption(const LocalDatabaseCorruptException()),
          isTrue);
      expect(LocalDatabase.isCorruption(badQuery), isFalse);
      expect(LocalDatabase.isCorruption(const FileSystemException('denied')),
          isFalse);
    });

    test('moves the database and its side files together', () async {
      final dir = await Directory.systemTemp.createTemp('azerpg-aside');
      addTearDown(() => dir.delete(recursive: true));
      final file = '${dir.path}/azerpg.sqlite3';
      for (final suffix in ['', '-wal', '-journal']) {
        await File('$file$suffix').writeAsString('x$suffix');
      }

      await LocalDatabase.setAside(file, 7);

      for (final suffix in ['', '-wal', '-journal']) {
        expect(File('$file$suffix').existsSync(), isFalse);
        expect(File('$file.corrupt-7$suffix').readAsStringSync(), 'x$suffix');
      }
      expect(File('$file.corrupt-7-shm').existsSync(), isFalse);
    });

    test('lists turns in sequence order, not by last update', () async {
      final database = await LocalDatabase.open();
      final campaignId = 'order-${DateTime.now().microsecondsSinceEpoch}';
      Future<void> putTurn(int sequence) => database.put(
          'turns',
          '$campaignId-$sequence',
          {'campaign_id': campaignId, 'sequence': sequence});
      await putTurn(2);
      await putTurn(10);
      await putTurn(1);
      // Rewriting an early turn later must not move it.
      await putTurn(2);

      final turns = await database.listCampaignItems('turns', campaignId);
      expect(turns.map((t) => t['sequence']), [1, 2, 10]);
    });
  });

  testWidgets('a recap failure shows a notice and leaves play enabled',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ConversationPage(
        campaignId: 'c',
        streamClient: _RecapFailingClient(),
        storage: MemoryStorage(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('recap-notice')), findsOneWidget);
    expect(find.text('A quiet road.'), findsOneWidget);
    expect(find.text('Status: ready'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
  });

  testWidgets('the startup error screen offers a retry', (tester) async {
    var retried = false;
    await tester.pumpWidget(StartupErrorApp(onRetry: () async {
      retried = true;
    }));

    expect(find.byKey(const Key('startup-error')), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });
}

class _KeyStore implements SecureKeyStore {
  @override
  Future<String?> readOpenRouterKey() async => 'sk-test';

  @override
  Future<void> writeOpenRouterKey(String key) async {}

  @override
  Future<void> deleteOpenRouterKey() async {}
}
