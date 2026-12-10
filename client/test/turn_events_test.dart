// Turn events on the device (#310): the latest `turn_stream` events are kept
// so a release build can share them with a problem report. They hold no
// content, and nothing is sent anywhere.
import 'dart:convert';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/turn_events_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/crash/turn_events.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage(perTest: true);

  group('the store', () {
    late TurnEventStore store;
    late MemoryStorage storage;

    setUp(() {
      storage = MemoryStorage();
      store =
          TurnEventStore(SecureStorageCacheStore(storage), clock: () => time);
    });

    test('keeps turn events newest first with their time, and only so many',
        () async {
      await Future.wait([
        for (var i = 0; i < maxTurnEvents + 3; i++) store.record(turnRecord(i)),
      ]);

      final events = await store.load();
      expect(events, hasLength(maxTurnEvents));
      expect(events.first['request_id'], 'req-${maxTurnEvents + 2}');
      expect(events.last['request_id'], 'req-3');
      expect(events.first['time'], '2026-12-10T09:30:00.000Z');
      expect(events.first['outcome'], 'ok');
    });

    test('keeps no other events', () async {
      await store.record(const DiagnosticRecord('error', {
        'level': 'error',
        'logger': 'azerpg.client',
        'event': 'crash',
      }));
      await store.record(const DiagnosticRecord('error', {
        'level': 'error',
        'logger': 'azerpg.client',
        'message': 'recap failed',
      }));

      expect(await store.load(), isEmpty);
    });

    test('keeps model changes with the turns (#334)', () async {
      await store.record(turnRecord(1));
      await store.record(const DiagnosticRecord('info', {
        'level': 'info',
        'logger': 'azerpg.client',
        'event': campaignModelChangedEvent,
        'model': 'anthropic/claude-3.5-sonnet',
        'previous_model': 'openai/gpt-4o-mini',
      }));

      final events = await store.load();
      expect([for (final e in events) e['event']],
          [campaignModelChangedEvent, keptTurnEvent]);
      expect(events.first['model'], 'anthropic/claude-3.5-sonnet');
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
          ]));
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

  test('a played turn is kept, without the player input or narration',
      () async {
    final database = await LocalDatabase.open();
    addTearDown(database.close);
    const campaignId = 'turn-events-campaign';
    await saveCampaignRows(database, campaignId);
    final services = AppServices(
        mode: ProviderMode.offline,
        database: database,
        keyStore: InMemorySecureKeyStore());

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
  });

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
        keyStore: InMemorySecureKeyStore());

    final narration = await services.turnStream
        .streamTurnEvents(
            campaignId: campaignId, playerInput: '', opening: true)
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
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.pumpWidget(MaterialApp(home: TurnEventsPage(store: store)));
      await tester.pumpAndSettle();
    }

    testWidgets('says when there are none', (tester) async {
      await open(tester);

      expect(find.byKey(const Key('turn-events-none')), findsOneWidget);
      for (final key in ['turn-events-copy', 'turn-events-clear']) {
        expect(
            tester.widget<IconButton>(find.byKey(Key(key))).onPressed, isNull);
      }
    });

    testWidgets('shows, copies and clears the events', (tester) async {
      storage.values[TurnEventStore.key] = jsonEncode([
        {
          'time': '2026-12-10T09:31:00.000Z',
          ...turnRecord(2, outcome: 'timeout').fields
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

    testWidgets('shows a model change without a request ID (#334)',
        (tester) async {
      storage.values[TurnEventStore.key] = jsonEncode([
        {
          'time': '2026-12-10T09:31:00.000Z',
          'event': campaignModelChangedEvent,
          'model': 'anthropic/claude-3.5-sonnet',
          'previous_model': 'openai/gpt-4o-mini',
        },
      ]);
      await open(tester);

      expect(find.text('Model changed · anthropic/claude-3.5-sonnet'),
          findsOneWidget);
      expect(find.text('2026-12-10T09:31:00.000Z'), findsOneWidget);
      expect(find.textContaining('null'), findsNothing);
    });

    testWidgets('opens from the home screen', (tester) async {
      final services = AppServices(
          mode: ProviderMode.offline,
          database: MemoryDatabase(),
          keyStore: InMemorySecureKeyStore());
      await tester
          .pumpWidget(MaterialApp(home: CampaignsPage(services: services)));

      // The support screens are under Tools (#337).
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Turn events'));
      // The menu closes, then the screen opens.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(TurnEventsPage), findsOneWidget);
    });
  });
}
