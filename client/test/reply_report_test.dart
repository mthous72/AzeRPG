import 'dart:convert';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/reports_page.dart';
import 'package:azerpg_client/services/crash/turn_events.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/reports/reply_report.dart';
import 'package:azerpg_client/services/reports/reply_report_service.dart';
import 'package:azerpg_client/services/turns/turn_record.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/settle.dart';

const _address = 'https://reports.example/';
const _key = 'sk-or-v1-0123456789abcdef0123456789abcdef';

void main() {
  late MemoryStorage storage;
  late List<Map<String, dynamic>> sent;
  late int status;

  setUp(() {
    storage = MemoryStorage();
    sent = [];
    status = 204;
  });

  ReplyReportService service({String address = _address}) => ReplyReportService(
    SecureStorageCacheStore(storage),
    address: address,
    client: MockClient((request) async {
      if (status == 0) throw http.ClientException('offline');
      sent.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response('', status);
    }),
  );

  ReplyReport report(int n, {String note = '', String? reply}) =>
      ReplyReport.of(
        id: 'id-$n',
        time: DateTime.utc(2026, 12, 26),
        reason: ReportReason.broken,
        note: note,
        reply: reply,
        model: 'a/b',
        provider: 'openrouter',
        campaignId: 'c',
        turnId: 't$n',
      );

  group('a report', () {
    test('sends no key, campaign or turn', () async {
      await service().submit(
        report(1, note: 'my key is $_key', reply: 'It said $_key.'),
      );
      final body = jsonEncode(sent.single);
      expect(body, isNot(contains(_key)));
      expect(sent.single.keys, isNot(contains('campaign_id')));
      expect(sent.single.keys, isNot(contains('turn_id')));
      expect(sent.single['reply'], startsWith('It said'));
      expect(storage.values[ReplyReportService.key], isNot(contains(_key)));
    });

    test('has the reply only when it was included', () async {
      await service().submit(report(1));
      expect(sent.single.containsKey('reply'), isFalse);
    });

    test('is cut to what the Worker takes', () {
      final long = report(1, note: 'a ' * 2000, reply: 'a ' * 9000);
      expect(long.note.length, lessThanOrEqualTo(maxReportNote));
      expect(long.reply!.length, lessThanOrEqualTo(maxReportReply));
    });
  });

  group('the service', () {
    test('sends a report and remembers it after a restart', () async {
      expect(await service().submit(report(1)), ReportOutcome.sent);

      final later = service();
      await later.load();
      expect(later.reports.single.sent, isTrue);
      expect(later.isReported('c', 't1'), isTrue);
      expect(later.isReported('other', 't1'), isFalse);
      await later.sendWaiting();
      expect(sent, hasLength(1));
    });

    test('keeps a report made offline and sends it later, once', () async {
      status = 0;
      expect(await service().submit(report(1)), ReportOutcome.waiting);
      expect(await service().submit(report(2)), ReportOutcome.waiting);

      status = 204;
      final later = service();
      await later.sendWaiting();
      await later.sendWaiting();
      expect([for (final each in sent) each['id']], ['id-1', 'id-2']);
      expect(later.reports.every((each) => each.sent), isTrue);
    });

    test('waits when the address is over its limit', () async {
      status = 429;
      expect(await service().submit(report(1)), ReportOutcome.waiting);
    });

    test('does not send a refused report again by itself', () async {
      status = 400;
      final reports = service();
      expect(await reports.submit(report(1)), ReportOutcome.kept);
      await reports.sendWaiting();
      expect(sent, hasLength(1));

      status = 204;
      expect(await reports.resend('id-1'), isTrue);
    });

    test('without an https address only keeps reports', () async {
      for (final address in ['', 'http://reports.example/', 'nonsense']) {
        final reports = service(address: address);
        expect(reports.canSend, isFalse, reason: address);
        expect(await reports.submit(report(1)), ReportOutcome.kept);
      }
      expect(sent, isEmpty);
    });

    test('drops the oldest sent reports first', () async {
      final reports = service();
      status = 0;
      await reports.submit(report(0));
      status = 204;
      for (var n = 1; n <= maxReports; n++) {
        await reports.submit(report(n));
      }
      expect(reports.reports, hasLength(maxReports));
      expect(reports.isReported('c', 't0'), isTrue);
      expect(reports.isReported('c', 't1'), isFalse);
    });

    test('starts empty when storage cannot be read', () async {
      storage.values[ReplyReportService.key] = '{not json';
      final reports = service();
      await reports.load();
      expect(reports.reports, isEmpty);
    });
  });

  group('the play screen', () {
    const turns = [
      TurnRecord(id: 't1', playerInput: 'Look', narration: 'A hall.'),
      TurnRecord(id: 't2', playerInput: 'Open it', narration: 'It creaks.'),
    ];

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await waitFor(tester, pageIdle, reason: 'the page to be idle');
      }
      await tester.pumpAndSettle();
    }

    Future<void> open(
      WidgetTester tester,
      ReplyReportService reports, {
      bool advanced = false,
    }) async {
      final events = TurnEventStore(SecureStorageCacheStore(storage));
      await events.record(
        const DiagnosticRecord('info', {
          'event': keptTurnEvent,
          'turn_id': 't2',
          'provider': 'groq',
          'model': 'x/y',
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ConversationPage(
            key: UniqueKey(),
            campaignId: 'c',
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: (FakeTurnProvider(
              turns: [...turns],
            )..undoable = true).client,
            replyReports: reports,
            turnEvents: events,
            advancedFeatures: advanced,
          ),
        ),
      );
      await settle(tester);
    }

    Future<void> tapVisible(WidgetTester tester, String key) async {
      final finder = find.byKey(Key(key));
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    for (final advanced in [false, true]) {
      testWidgets('reports the latest reply (advanced: $advanced)', (
        tester,
      ) async {
        await open(tester, service(), advanced: advanced);

        await tapVisible(tester, 'report-turn-t2');
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('report-send')))
              .onPressed,
          isNull,
        );
        await tapVisible(tester, 'report-reason-offensive');
        await tester.enterText(find.byKey(const Key('report-note')), 'Rude');
        await tapVisible(tester, 'report-send');
        await settle(tester);

        expect(sent.single, containsPair('reason', 'offensive'));
        expect(sent.single, containsPair('note', 'Rude'));
        expect(sent.single, containsPair('provider', 'groq'));
        expect(sent.single, containsPair('model', 'x/y'));
        expect(sent.single.containsKey('reply'), isFalse);
        expect(find.text('Report sent. Thank you.'), findsOneWidget);
        // Both ways out of the reply are offered.
        expect(find.byKey(const Key('after-report-undo')), findsOneWidget);
        expect(
          find.byKey(const Key('after-report-regenerate')),
          findsOneWidget,
        );
        await tester.tap(find.text('Keep it'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('reported-t2')), findsOneWidget);
        expect(find.byKey(const Key('report-turn-t1')), findsOneWidget);

        // Still marked when the app is opened again.
        await open(tester, service(), advanced: advanced);
        expect(find.byKey(const Key('reported-t2')), findsOneWidget);
      });
    }

    testWidgets('an earlier reply is reported with its text, no undo', (
      tester,
    ) async {
      await open(tester, service());
      await tapVisible(tester, 'report-turn-t1');
      await tapVisible(tester, 'report-reason-sexual');
      await tapVisible(tester, 'report-include-reply');
      await tapVisible(tester, 'report-send');
      await settle(tester);

      expect(sent.single['reply'], 'A hall.');
      expect(sent.single['model'], '');
      expect(find.byKey(const Key('after-report-undo')), findsNothing);
      expect(find.byKey(const Key('reported-t1')), findsOneWidget);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, service());
      await tapVisible(tester, 'report-turn-t2');
      await tapVisible(tester, 'report-reason-other');
      await tapVisible(tester, 'report-send');
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(sent, hasLength(1));
    });
  });

  testWidgets('the Reports page sends, retries and deletes', (tester) async {
    status = 0;
    final reports = service();
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ReportsPage(reports: reports),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reports-none')), findsOneWidget);

    await tester.tap(find.byKey(const Key('report-something')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-include-reply')), findsNothing);
    await tester.tap(find.byKey(const Key('report-reason-other')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('report-send')));
    await tester.tap(find.byKey(const Key('report-send')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Waiting to be sent'), findsOneWidget);

    status = 204;
    await tester.tap(find.byKey(const Key('report-0')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('report-resend-0')));
    await tester.tap(find.byKey(const Key('report-resend-0')));
    await tester.pumpAndSettle();
    expect(find.textContaining('· Sent'), findsOneWidget);
    expect(sent, hasLength(1));

    await tester.ensureVisible(find.byKey(const Key('report-delete-0')));
    await tester.tap(find.byKey(const Key('report-delete-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-report')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reports-none')), findsOneWidget);
    expect(storage.values[ReplyReportService.key], '[]');
  });
}
