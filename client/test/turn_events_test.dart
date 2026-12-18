// Turn events on the device (#310): the latest `turn_stream` events are kept
// so a release build can share them with a problem report. They hold no
// content, and nothing is sent anywhere.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/turn_events_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/crash/turn_events.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/advanced_features.dart';
import 'support/diagnostics.dart';
import 'support/turn_stream.dart';

final time = DateTime.utc(2026, 12, 10, 9, 30);

DiagnosticRecord turnRecord(int i, {String outcome = 'ok'}) =>
    DiagnosticRecord('info', {
      'level': 'info',
      'logger': 'azerpg.client',
      'event': keptTurnEvent,
      'request_id': 'req-$i',
      'outcome': outcome,
      'category': outcome == 'ok' ? null : 'stream_idle_timeout',
    });

/// A store whose events arrive only when [events] completes.
class _WaitingStore extends TurnEventStore {
  _WaitingStore(this.events) : super(SecureStorageCacheStore(MemoryStorage()));

  final Completer<List<Map<String, Object?>>> events;

  @override
  Future<List<Map<String, Object?>>> load() => events.future;
}

const _page0 = Key('open-book-page-0');
const _page1 = Key('open-book-page-1');

/// Sizes the test view and pumps [home] in an app with the storybook theme.
Future<void> pumpBook(
  WidgetTester tester,
  Size size,
  Widget home, {
  double? textScale,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (textScale != null) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await tester.pumpWidget(MaterialApp(theme: storybookTheme(), home: home));
  if (settle) await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage(perTest: true);

  group('the store', () {
    late TurnEventStore store;
    late MemoryStorage storage;

    setUp(() {
      storage = MemoryStorage();
      store = TurnEventStore(
        SecureStorageCacheStore(storage),
        clock: () => time,
      );
    });

    test(
      'keeps turn events newest first with their time, and only so many',
      () async {
        await Future.wait([
          for (var i = 0; i < maxTurnEvents + 3; i++)
            store.record(turnRecord(i)),
        ]);

        final events = await store.load();
        expect(events, hasLength(maxTurnEvents));
        expect(events.first['request_id'], 'req-${maxTurnEvents + 2}');
        expect(events.last['request_id'], 'req-3');
        expect(events.first['time'], '2026-12-10T09:30:00.000Z');
        expect(events.first['outcome'], 'ok');
      },
    );

    test('keeps no other events', () async {
      await store.record(
        const DiagnosticRecord('error', {
          'level': 'error',
          'logger': 'azerpg.client',
          'event': 'crash',
        }),
      );
      await store.record(
        const DiagnosticRecord('error', {
          'level': 'error',
          'logger': 'azerpg.client',
          'message': 'recap failed',
        }),
      );

      expect(await store.load(), isEmpty);
    });

    test('keeps model changes with the turns (#334)', () async {
      await store.record(turnRecord(1));
      await store.record(
        const DiagnosticRecord('info', {
          'level': 'info',
          'logger': 'azerpg.client',
          'event': campaignModelChangedEvent,
          'model': 'anthropic/claude-3.5-sonnet',
          'previous_model': 'openai/gpt-4o-mini',
        }),
      );

      final events = await store.load();
      expect(
        [for (final e in events) e['event']],
        [campaignModelChangedEvent, keptTurnEvent],
      );
      expect(events.first['model'], 'anthropic/claude-3.5-sonnet');
    });

    test('keeps outline generations with the turns (#408)', () async {
      await store.record(turnRecord(1));
      await store.record(
        const DiagnosticRecord('warning', {
          'level': 'warning',
          'logger': 'azerpg.client',
          'event': outlineGeneratedEvent,
          'outcome': 'error',
          'category': 'outline_invalid_reply',
          'problem': 'a scene has 1 beats, not the 3 asked for',
        }),
      );

      final events = await store.load();
      expect(
        [for (final e in events) e['event']],
        [outlineGeneratedEvent, keptTurnEvent],
      );
      expect(
        events.first['problem'],
        'a scene has 1 beats, not the 3 asked for',
      );
    });

    test('clears every event', () async {
      await store.record(turnRecord(1));

      await store.clear();

      expect(await store.load(), isEmpty);
    });

    test('reads damaged storage as no events', () async {
      await storage.write(key: TurnEventStore.key, value: '{not json');
      expect(await store.load(), isEmpty);

      await storage.write(
        key: TurnEventStore.key,
        value: jsonEncode([
          {'event': keptTurnEvent, 'request_id': 'req-1'},
          'damaged',
          {'event': 'other'},
        ]),
      );
      expect([for (final e in await store.load()) e['request_id']], ['req-1']);
    });

    test('copies as a heading and one JSON line per event', () async {
      await store.record(turnRecord(1));
      await store.record(turnRecord(2, outcome: 'timeout'));

      final lines = turnEventsText(await store.load()).split('\n');

      expect(lines.first, 'AzeRPG turn events');
      expect(lines, hasLength(3));
      expect(jsonDecode(lines[1]), containsPair('request_id', 'req-2'));
      expect(jsonDecode(lines[2]), containsPair('request_id', 'req-1'));
    });
  });

  test(
    'a played turn is kept, without the player input or narration',
    () async {
      final database = await LocalDatabase.open();
      addTearDown(database.close);
      const campaignId = 'turn-events-campaign';
      await saveCampaignRows(database, campaignId);
      final services = AppServices(
        mode: ProviderMode.offline,
        database: database,
        keyStore: InMemorySecureKeyStore(),
      );

      const input = 'I whisper the password to the drowned king';
      final narration = await services.turnStream
          .streamTurn(campaignId: campaignId, playerInput: input)
          .join();
      await services.turnEvents.flush();

      final events = await services.turnEvents.load();
      expect(events, hasLength(1));
      expect(events.single['request_id'], isNotNull);
      expect(events.single['outcome'], 'ok');
      expect(events.single['provider_mode'], 'offline');
      final stored = jsonEncode(events);
      expect(narration, isNotEmpty);
      expect(stored, isNot(contains('drowned king')));
      expect(stored, isNot(contains(narration.substring(0, 20))));
      expect(events.single.containsKey('opening'), isFalse);
    },
  );

  test('an opening turn records where it came from', () async {
    final database = await LocalDatabase.open();
    addTearDown(database.close);
    const campaignId = 'turn-events-opening';
    await saveCampaignRows(database, campaignId);
    await database.put('characters', 'npc-$campaignId', {
      'id': 'npc-$campaignId',
      'name': 'Edrin',
      'role': 'npc',
      'extensions': {'first_mes': 'Edrin waves at {{user}}.'},
    });
    final services = AppServices(
      mode: ProviderMode.offline,
      database: database,
      keyStore: InMemorySecureKeyStore(),
    );

    final narration = await services.turnStream
        .streamTurnEvents(
          campaignId: campaignId,
          playerInput: '',
          opening: true,
        )
        .map((event) => event is TurnNarration ? event.text : '')
        .join();
    await services.turnEvents.flush();

    expect(narration, 'Edrin waves at Ari.');
    final events = await services.turnEvents.load();
    expect(events.single['opening'], 'card');
    expect(events.single['outcome'], 'ok');
    expect(jsonEncode(events), isNot(contains('Edrin waves')));
  });

  group('the turn events screen', () {
    late TurnEventStore store;
    late MemoryStorage storage;
    late List<String> copied;

    setUp(() {
      storage = MemoryStorage();
      copied = [];
    });

    Future<void> open(WidgetTester tester) async {
      // Made in the test's zone, so its queued writes run as the test pumps.
      store = TurnEventStore(SecureStorageCacheStore(storage));
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(MaterialApp(home: TurnEventsPage(store: store)));
      await tester.pumpAndSettle();
    }

    testWidgets('says when there are none', (tester) async {
      await open(tester);

      expect(find.byKey(const Key('turn-events-none')), findsOneWidget);
      for (final key in ['turn-events-copy', 'turn-events-clear']) {
        expect(
          tester.widget<IconButton>(find.byKey(Key(key))).onPressed,
          isNull,
        );
      }
    });

    testWidgets('shows, copies and clears the events', (tester) async {
      storage.values[TurnEventStore.key] = jsonEncode([
        {
          'time': '2026-12-10T09:31:00.000Z',
          ...turnRecord(2, outcome: 'timeout').fields,
        },
        {'time': '2026-12-10T09:30:00.000Z', ...turnRecord(1).fields},
      ]);
      await open(tester);

      expect(find.text('timeout · stream_idle_timeout'), findsOneWidget);
      expect(find.text('ok'), findsOneWidget);
      await tester.tap(find.byKey(const Key('turn-event-0')));
      await tester.pumpAndSettle();
      expect(find.textContaining('"request_id": "req-2"'), findsOneWidget);

      await tester.tap(find.byKey(const Key('turn-events-copy')));
      await tester.pumpAndSettle();
      final lines = copied.single.split('\n');
      expect(lines.first, 'AzeRPG turn events');
      expect(lines, hasLength(3));
      expect(find.text('Turn events copied.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('turn-events-clear')));
      await tester.pumpAndSettle();
      expect(find.text('Clear turn events?'), findsOneWidget);
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(storage.values[TurnEventStore.key], '[]');
      expect(find.byKey(const Key('turn-events-none')), findsOneWidget);
    });

    testWidgets('labels an opening turn with its source', (tester) async {
      storage.values[TurnEventStore.key] = jsonEncode([
        {
          'time': '2026-12-10T09:30:00.000Z',
          ...turnRecord(1).fields,
          'opening': 'card',
        },
      ]);
      await open(tester);

      expect(find.text('ok · opening (card)'), findsOneWidget);
    });

    testWidgets('shows a model change without a request ID (#334)', (
      tester,
    ) async {
      storage.values[TurnEventStore.key] = jsonEncode([
        {
          'time': '2026-12-10T09:31:00.000Z',
          'event': campaignModelChangedEvent,
          'model': 'anthropic/claude-3.5-sonnet',
          'previous_model': 'openai/gpt-4o-mini',
        },
      ]);
      await open(tester);

      expect(
        find.text('Model changed · anthropic/claude-3.5-sonnet'),
        findsOneWidget,
      );
      expect(find.text('2026-12-10T09:31:00.000Z'), findsOneWidget);
      expect(find.textContaining('null'), findsNothing);
    });

    testWidgets('titles an outline generation by outcome and category (#408)', (
      tester,
    ) async {
      storage.values[TurnEventStore.key] = jsonEncode([
        {
          'time': '2026-12-10T09:32:00.000Z',
          'event': outlineGeneratedEvent,
          'outcome': 'error',
          'category': 'outline_invalid_reply',
        },
        {
          'time': '2026-12-10T09:31:00.000Z',
          'event': outlineGeneratedEvent,
          'outcome': 'ok',
          'category': null,
        },
      ]);
      await open(tester);

      expect(
        find.text('Outline · error · outline_invalid_reply'),
        findsOneWidget,
      );
      expect(find.text('Outline · ok'), findsOneWidget);
    });

    testWidgets('opens from Behind the scenes on the play screen (#956)', (
      tester,
    ) async {
      final store = TurnEventStore(SecureStorageCacheStore(MemoryStorage()));
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: 'c',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider().client,
            turnEvents: store,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openDiagnostics(tester);
      await tester.tap(find.byKey(const Key('turn-events')));
      await tester.pumpAndSettle();

      expect(find.byType(TurnEventsPage), findsOneWidget);
    });

    testWidgets('is no longer under Tools on the home screen', (tester) async {
      final services = AppServices(
        mode: ProviderMode.offline,
        database: withAdvancedFeatures(),
        keyStore: InMemorySecureKeyStore(),
      );
      await tester.pumpWidget(
        MaterialApp(home: CampaignsPage(services: services)),
      );
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();

      expect(find.text('Crash reports'), findsOneWidget);
      expect(find.text('Turn events'), findsNothing);
    });
  });

  // Turn events on the open book (#340): intro left, events right.
  group('book', () {
    late MemoryStorage storage;

    setUp(() => storage = MemoryStorage());

    void keep(int count) {
      storage.values[TurnEventStore.key] = jsonEncode([
        for (var i = count - 1; i >= 0; i--)
          {
            'time': '2026-12-10T09:${30 + i}:00.000Z',
            ...turnRecord(i, outcome: i.isEven ? 'ok' : 'timeout').fields,
          },
      ]);
    }

    TurnEventStore makeStore() =>
        TurnEventStore(SecureStorageCacheStore(storage));

    testWidgets('spread: intro on the left, events on the right', (
      tester,
    ) async {
      keep(2);
      await pumpBook(
        tester,
        const Size(1280, 800),
        TurnEventsPage(store: makeStore()),
      );

      expect(
        find.descendant(
          of: find.byKey(_page0),
          matching: find.textContaining('AzeRPG keeps a short record'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(_page1),
          matching: find.byKey(const Key('turn-event-0')),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('turn-events-copy')), findsOneWidget);
      expect(find.byKey(const Key('turn-events-clear')), findsOneWidget);
      expect(find.byTooltip('Copy turn events'), findsOneWidget);
      expect(find.byTooltip('Clear turn events'), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Turn events'), findsOneWidget);
    });

    testWidgets('code: event JSON is in the monospace face', (tester) async {
      keep(2);
      await pumpBook(
        tester,
        const Size(1280, 800),
        TurnEventsPage(store: makeStore()),
      );

      await tester.tap(find.byKey(const Key('turn-event-0')));
      await tester.pumpAndSettle();
      final text = tester.widget<SelectableText>(
        find.descendant(
          of: find.byKey(const Key('turn-event-0')),
          matching: find.byType(SelectableText),
        ),
      );
      expect(text.style!.fontFamily, StorybookFonts.mono);
    });

    testWidgets('loading: spinner and heading in the book, actions off', (
      tester,
    ) async {
      final events = Completer<List<Map<String, Object?>>>();
      await pumpBook(
        tester,
        const Size(1280, 800),
        TurnEventsPage(store: _WaitingStore(events)),
        settle: false,
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(OpenBook),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(OpenBook),
          matching: find.text('Turn events'),
        ),
        findsOneWidget,
      );
      for (final key in ['turn-events-copy', 'turn-events-clear']) {
        expect(
          tester.widget<IconButton>(find.byKey(Key(key))).onPressed,
          isNull,
        );
      }
      events.complete(const []);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('turn-events-none')), findsOneWidget);
    });

    testWidgets('phone: fits one page at large text', (tester) async {
      keep(20);
      await pumpBook(
        tester,
        const Size(412, 915),
        TurnEventsPage(store: makeStore()),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(_page1), findsNothing);

      final scrollable = find
          .descendant(of: find.byKey(_page0), matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('turn-event-0')),
        200,
        maxScrolls: 500,
        scrollable: scrollable,
      );
      await tester.ensureVisible(find.byKey(const Key('turn-event-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('turn-event-0')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byKey(const Key('turn-event-0')),
          matching: find.byType(SelectableText),
        ),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('turn-event-19')),
        200,
        maxScrolls: 500,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('back: returns to the screen that opened it', (tester) async {
      keep(1);
      final store = makeStore();
      await pumpBook(
        tester,
        const Size(1280, 800),
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TurnEventsPage(store: store),
              ),
            ),
            child: const Text('Home'),
          ),
        ),
      );
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(TurnEventsPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(TurnEventsPage), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
