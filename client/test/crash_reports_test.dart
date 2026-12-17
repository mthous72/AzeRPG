// Crash reporting (#247): uncaught errors are kept on the device with only
// their type, where they were caught and a cleaned stack, and the player
// reads, copies or clears them. Nothing is sent anywhere.
import 'dart:convert';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/crash_reports_page.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/crash/crash_reports.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/advanced_features.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const secretKey = 'sk-or-v1-abcdefghijklmnopqrstuvwxyz0123456789';
const narration = 'Edrin whispers the name of the drowned king.';

final time = DateTime.utc(2026, 12, 9, 10, 30);

StackTrace stackOf(List<String> frames) =>
    StackTrace.fromString(frames.join('\n'));

void main() {
  group('a report', () {
    test('keeps the type, where it was caught and a cleaned stack', () {
      final report = CrashReport.of(
        StateError('$narration $secretKey'),
        stackOf([
          '#0      ConversationController._play '
              '(package:azerpg_client/services/conversation/conversation_controller.dart:12:5)',
          '#1      main (file:///C:/Users/Ana%20Lima/repos/AzeRPG/client/lib/main.dart:20:3)',
          '#2      _run (/home/ana/src/azerpg/lib/run.dart:3:1)',
          '#3      leak (package:azerpg_client/x.dart) api_key=$secretKey',
          '',
        ]),
        kind: CrashKind.flutter,
        time: time,
        library: 'widgets library',
      );

      expect(report.errorType, 'StateError');
      expect(report.kind, 'flutter');
      expect(report.library, 'widgets library');
      expect(report.time, '2026-12-09T10:30:00.000Z');
      expect(report.frames, [
        '#0      ConversationController._play '
            '(package:azerpg_client/services/conversation/conversation_controller.dart:12:5)',
        '#1      main (main.dart:20:3)',
        '#2      _run (run.dart:3:1)',
        '#3      leak (package:azerpg_client/x.dart) api_key=[REDACTED]',
      ]);
      final stored = jsonEncode(report.toJson()) + report.text;
      expect(stored, isNot(contains(narration)));
      expect(stored, isNot(contains(secretKey)));
      expect(stored, isNot(contains('Ana')));
      expect(stored, isNot(contains('ana')));
    });

    test('keeps a few short frames', () {
      final report = CrashReport.of(
        Exception('x'),
        stackOf([
          for (var i = 0; i < maxCrashFrames + 5; i++) '#$i ${'f. ' * 150}',
        ]),
        kind: CrashKind.platform,
        time: time,
      );

      expect(report.frames, hasLength(maxCrashFrames));
      expect(report.frames.first.length, maxFrameLength + 3);
      expect(
        CrashReport.of('x', null, kind: 'platform', time: time).frames,
        isEmpty,
      );
    });

    test('is read back, and one that cannot be read is skipped', () {
      final report = CrashReport.of(
        StateError('x'),
        stackOf(['#0 a']),
        kind: CrashKind.platform,
        time: time,
      );

      final read = CrashReport.fromJson(report.toJson())!;

      expect(read.toJson(), report.toJson());
      expect(read.text, contains('Error: StateError'));
      expect(CrashReport.fromJson({'time': 1}), isNull);
      expect(CrashReport.fromJson('damaged'), isNull);
    });
  });

  group('the store', () {
    late CrashReportStore store;
    late MemoryStorage storage;

    CrashReport report(int i) => CrashReport(
      time: '2026-12-09T10:00:${'$i'.padLeft(2, '0')}.000Z',
      kind: CrashKind.platform,
      errorType: 'Error$i',
    );

    setUp(() {
      storage = MemoryStorage();
      store = CrashReportStore(SecureStorageCacheStore(storage));
    });

    test('keeps the newest first, and only so many', () async {
      await Future.wait([
        for (var i = 0; i < maxCrashReports + 3; i++) store.record(report(i)),
      ]);

      final reports = await store.load();
      expect(reports, hasLength(maxCrashReports));
      expect(reports.first.errorType, 'Error${maxCrashReports + 2}');
    });

    test('clears every report', () async {
      await store.record(report(1));

      await store.clear();

      expect(await store.load(), isEmpty);
    });

    test('reads damaged storage as no reports', () async {
      await storage.write(key: CrashReportStore.key, value: '{not json');
      expect(await store.load(), isEmpty);

      await storage.write(
        key: CrashReportStore.key,
        value: jsonEncode([report(1).toJson(), 'damaged']),
      );
      expect([for (final r in await store.load()) r.errorType], ['Error1']);
    });

    test('is kept in the app cache', () {
      final services = AppServices(
        mode: ProviderMode.offline,
        database: MemoryDatabase(),
        keyStore: InMemorySecureKeyStore(),
      );
      expect(services.crashReports, same(services.crashReports));
    });
  });

  group('the reporter', () {
    late CrashReportStore store;
    late List<DiagnosticRecord> logged;
    late CrashReporter reporter;

    setUp(() {
      store = CrashReportStore(SecureStorageCacheStore(MemoryStorage()));
      logged = [];
      reporter = CrashReporter(
        store,
        logger: DiagnosticLogger(sink: logged.add),
        clock: () => time,
      );
    });

    test('records a platform error and keeps the app running', () async {
      final handled = reporter.handlePlatformError(
        StateError(narration),
        stackOf(['#0']),
      );

      expect(handled, isTrue);
      await pumpEventQueue();
      final reports = await store.load();
      expect(reports.single.kind, CrashKind.platform);
      expect(logged.single.level, 'error');
      expect(logged.single.fields, containsPair('event', 'crash'));
      expect(logged.single.fields, containsPair('error_type', 'StateError'));
      expect(logged.single.toJson(), isNot(contains(narration)));
    });

    test('records a Flutter error with its library', () async {
      final presented = <FlutterErrorDetails>[];
      final previous = FlutterError.presentError;
      FlutterError.presentError = presented.add;
      addTearDown(() => FlutterError.presentError = previous);

      reporter.handleFlutterError(
        FlutterErrorDetails(
          exception: FlutterError(narration),
          stack: stackOf(['#0']),
          library: 'rendering library',
        ),
      );

      expect(presented, hasLength(1));
      await pumpEventQueue();
      final report = (await store.load()).single;
      expect(report.kind, CrashKind.flutter);
      expect(report.library, 'rendering library');
      expect(report.errorType, 'FlutterError');
    });

    test('installs itself as the handler of uncaught errors', () {
      final flutter = FlutterError.onError;
      final platform = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = flutter;
        PlatformDispatcher.instance.onError = platform;
      });

      reporter.install();

      expect(FlutterError.onError, isNotNull);
      expect(FlutterError.onError, isNot(same(flutter)));
      expect(PlatformDispatcher.instance.onError, isNotNull);
    });
  });

  group('the crash reports screen', () {
    late CrashReportStore store;
    late MemoryStorage storage;
    late List<String> copied;

    setUp(() {
      storage = MemoryStorage();
      copied = [];
    });

    Future<void> open(WidgetTester tester) async {
      // Made in the test's zone, so its queued writes run as the test pumps.
      store = CrashReportStore(SecureStorageCacheStore(storage));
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
      await tester.pumpWidget(
        MaterialApp(home: CrashReportsPage(store: store)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('says when there are none', (tester) async {
      await open(tester);

      expect(find.byKey(const Key('crash-reports-none')), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(const Key('crash-reports-clear')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('shows, copies and clears the reports', (tester) async {
      storage.values[CrashReportStore.key] = jsonEncode([
        CrashReport.of(
          StateError('x'),
          stackOf(['#0 main (main.dart:1:1)']),
          kind: CrashKind.flutter,
          time: time,
        ).toJson(),
      ]);
      await open(tester);

      expect(find.text('StateError'), findsOneWidget);
      await tester.tap(find.byKey(const Key('crash-report-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('crash-report-copy-0')));
      await tester.pumpAndSettle();
      expect(copied.single, startsWith('AzeRPG crash report'));
      expect(copied.single, contains('#0 main (main.dart:1:1)'));
      expect(find.text('Crash report copied.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('crash-reports-clear')));
      await tester.pumpAndSettle();
      expect(find.text('Clear crash reports?'), findsOneWidget);
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('Clear crash reports?'), findsNothing);
      expect(storage.values[CrashReportStore.key], '[]');
      expect(find.byKey(const Key('crash-reports-none')), findsOneWidget);
    });

    testWidgets('sets the report text in the monospace face (#340)', (
      tester,
    ) async {
      storage.values[CrashReportStore.key] = jsonEncode([
        CrashReport.of(
          StateError('x'),
          stackOf(['#0 main (main.dart:1:1)']),
          kind: CrashKind.flutter,
          time: time,
        ).toJson(),
      ]);
      await open(tester);

      await tester.tap(find.byKey(const Key('crash-report-0')));
      await tester.pumpAndSettle();
      final text = tester.widget<SelectableText>(
        find.descendant(
          of: find.byKey(const Key('crash-report-0')),
          matching: find.byType(SelectableText),
        ),
      );
      expect(text.style!.fontFamily, StorybookFonts.mono);
    });

    testWidgets('opens from the home screen', (tester) async {
      final services = AppServices(
        mode: ProviderMode.offline,
        database: withAdvancedFeatures(),
        keyStore: InMemorySecureKeyStore(),
      );
      await tester.pumpWidget(
        MaterialApp(home: CampaignsPage(services: services)),
      );

      // The support screens are under Tools (#337).
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crash reports'));
      // The menu closes, then the screen opens.
      await tester.pump();
      // The offline services read secure storage, which has no platform
      // here, so the page stays on its loading indicator.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(CrashReportsPage), findsOneWidget);
    });
  });
}
