import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
// The io library directly: these tests cover its recovery helpers.
import 'package:azerpg_client/services/local_database_io.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sse_parser.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:azerpg_client/services/local_cache.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';
import 'support/recap.dart';
import 'support/diagnostics.dart';

/// Parses [chunks] (sent as separate network reads) into events.
Future<List<SseEvent>> _parse(List<String> chunks) =>
    Stream<List<int>>.fromIterable(chunks.map(utf8.encode))
        .transform(const SseParser())
        .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  group('SseParser', () {
    test('accepts data with and without the space after the colon', () async {
      final events = await _parse(['data:{"a":1}\n\n', 'data: {"b":2}\n\n']);
      expect(events.map((e) => e.data), ['{"a":1}', '{"b":2}']);
      expect(events.map((e) => e.event), ['message', 'message']);
    });

    test('joins multi-line data and keeps the event type', () async {
      final events = await _parse([
        'event: complete\ndata: line one\ndata: line two\n\n',
      ]);
      expect(events.single.event, 'complete');
      expect(events.single.data, 'line one\nline two');
    });

    test(
      'skips comments and events without data, and resets the type',
      () async {
        final events = await _parse([
          ': keep-alive\n\n',
          'event: ping\n\n',
          'data: after\n\n',
        ]);
        expect(events.single.event, 'message');
        expect(events.single.data, 'after');
      },
    );

    test('handles CRLF and a line split across network reads', () async {
      final events = await _parse([
        'event: comp',
        'lete\r\ndata: {"x"',
        ':1}\r\n\r\n',
      ]);
      expect(events.single.event, 'complete');
      expect(events.single.data, '{"x":1}');
    });

    test('delivers an event left pending when the stream ends', () async {
      final events = await _parse(['data: last']);
      expect(events.single.data, 'last');
    });
  });

  group('OpenRouterClient', () {
    OpenRouterClient clientFor(
      Stream<List<int>> body, {
      Duration timeout = const Duration(seconds: 5),
    }) => OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      timeout: timeout,
      httpClient: MockClient.streaming(
        (_, _) async => http.StreamedResponse(body, 200),
      ),
    );

    test('skips the usage-only final chunk', () async {
      final chunks = await clientFor(
        Stream.value(
          utf8.encode(
            ': OPENROUTER PROCESSING\n\n'
            'data:{"choices":[{"delta":{"content":"Hi"}}]}\n\n'
            'data: {"choices":[],"usage":{"total_tokens":3}}\n\n'
            'data: [DONE]\n\n',
          ),
        ),
      ).streamGenerate(systemPrompt: 's', userMessage: 'u').toList();
      expect(chunks, ['Hi']);
    });

    test('ends a stream that stops sending', () async {
      final stalled = StreamController<List<int>>();
      stalled.add(
        utf8.encode('data: {"choices":[{"delta":{"content":"Hi"}}]}\n\n'),
      );
      final stream = clientFor(
        stalled.stream,
        timeout: const Duration(milliseconds: 50),
      ).streamGenerate(systemPrompt: 's', userMessage: 'u');
      await expectLater(
        stream,
        emitsInOrder([
          'Hi',
          emitsError(
            isA<OpenRouterException>().having(
              (e) => e.message,
              'message',
              'OpenRouter stopped responding',
            ),
          ),
        ]),
      );
      await stalled.close();
    });
  });

  group('LocalDatabase recovery', () {
    /// The error SQLite raises for [run] against a database at [file].
    Future<Object> sqliteError(
      String file,
      Future<void> Function(Database db) run,
    ) async {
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
        garbage,
        (db) => db.rawQuery('SELECT * FROM sqlite_master'),
      );
      final badQuery = await sqliteError(
        '${dir.path}/ok.sqlite3',
        (db) => db.rawQuery('SELECT FROM nothing'),
      );

      expect(LocalDatabase.isCorruption(notADatabase), isTrue);
      expect(
        LocalDatabase.isCorruption(const LocalDatabaseCorruptException()),
        isTrue,
      );
      expect(LocalDatabase.isCorruption(badQuery), isFalse);
      expect(
        LocalDatabase.isCorruption(const FileSystemException('denied')),
        isFalse,
      );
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
        {'campaign_id': campaignId, 'sequence': sequence},
      );
      await putTurn(2);
      await putTurn(10);
      await putTurn(1);
      // Rewriting an early turn later must not move it.
      await putTurn(2);

      final turns = await database.listCampaignItems('turns', campaignId);
      expect(turns.map((t) => t['sequence']), [1, 2, 10]);
    });
  });

  testWidgets('a recap failure shows a notice and leaves play enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ConversationPage(
          campaignId: 'c',
          streamClient: RecapFailingProvider(
            turns: [
              const TurnRecord(
                id: 't1',
                playerInput: 'look',
                narration: 'A quiet road.',
              ),
              // A turn saved without narration must not block the page.
              TurnRecord.fromJson({
                'id': 't2',
                'player_input': 'wait',
                'narration': null,
              }),
            ],
          ).client,
          cache: SecureStorageCacheStore(MemoryStorage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The notice is in the recap fly-out (#419); a dot on its button says
    // there is one to read.
    expect(find.byKey(const Key('recap-notice')), findsNothing);
    expect(
      tester
          .widget<Badge>(find.byKey(const Key('recap-notice-dot')))
          .isLabelVisible,
      isTrue,
    );
    expect(
      tester.widget<IconButton>(find.byKey(const Key('open-recap'))).onPressed,
      isNotNull,
    );
    expect(find.text('A quiet road.'), findsOneWidget);
    await openDiagnostics(tester);
    expect(find.text('Status: ready'), findsOneWidget);
    await closeDiagnostics(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);

    await openRecap(tester);
    expect(find.byKey(const Key('recap-notice')), findsOneWidget);
  });

  testWidgets('the startup error screen offers a retry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      StartupErrorApp(
        onRetry: () async {
          retried = true;
        },
      ),
    );

    expect(find.byKey(const Key('startup-error')), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });

  // The startup error screen on the open book (#340). No database is opened.
  group('book', () {
    const page0 = Key('open-book-page-0');

    void sizeView(WidgetTester tester, Size size, {double? textScale}) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      if (textScale != null) {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
    }

    testWidgets('spread: the message on the left page, no ribbon', (
      tester,
    ) async {
      sizeView(tester, const Size(1280, 800));
      var retried = false;
      await tester.pumpWidget(
        StartupErrorApp(
          onRetry: () async {
            retried = true;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(page0),
          matching: find.byKey(const Key('startup-error')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(page0),
          matching: find.text('Try again'),
        ),
        findsOneWidget,
      );
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('AzeRPG'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('startup-error')), findsOneWidget);
      expect(retried, isFalse);
    });

    testWidgets('phone: the longer message fits at large text', (tester) async {
      sizeView(tester, const Size(412, 915), textScale: 2);
      var retried = false;
      await tester.pumpWidget(
        StartupErrorApp(
          newerData: true,
          onRetry: () async {
            retried = true;
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Try again'),
        200,
        maxScrolls: 100,
        scrollable: find
            .descendant(
              of: find.byKey(page0),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
