// The usage log on screen (#967): the notice at launch with Turn off right
// there, the Settings section, the paths page and Delete.
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/usage/usage_log.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/memory_usage_log_file.dart';
import 'support/settings_screen.dart';

void main() {
  late MemoryDatabase database;
  late MemoryUsageLogFile file;
  late AppServices services;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    services = AppServices(
      mode: ProviderMode.direct,
      database: database,
      keyStore: InMemorySecureKeyStore(),
      usageLogFile: file,
    );
    addTearDown(services.close);
    await tester.pumpWidget(AzeRpgApp(services: services));
    await tester.pumpAndSettle();
  }

  setUp(() {
    database = MemoryDatabase();
    file = MemoryUsageLogFile();
  });

  group('the notice', () {
    testWidgets('shows at launch with the log on, and says what it records', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(find.byKey(const Key('usage-log-notice')), findsOneWidget);
      expect(find.textContaining('Usage tracking is on'), findsOneWidget);
      expect(
        find.textContaining('never what you type or read'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('usage-log-off')), findsOneWidget);
    });

    testWidgets('Turn off stops the log at once and saves it', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('usage-log-off')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('usage-log-notice')), findsNothing);
      expect(services.usageLog.enabled, isFalse);
      expect(database.settings[UsageLogStore.enabledKey], false);
      final before = (await tester.runAsync(services.usageLog.events))!.length;
      await tester.tap(find.byKey(const Key('home-continue')));
      await tester.pumpAndSettle();
      expect((await tester.runAsync(services.usageLog.events))!.length, before);
    });

    testWidgets('Keep on hides it for this launch; the log stays on', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('usage-log-keep')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('usage-log-notice')), findsNothing);
      expect(services.usageLog.enabled, isTrue);
    });

    testWidgets('does not show when it was turned off earlier', (tester) async {
      database.settings[UsageLogStore.enabledKey] = false;
      await pumpApp(tester);
      expect(find.byKey(const Key('usage-log-notice')), findsNothing);
      expect(services.usageLog.enabled, isFalse);
    });
  });

  group('recording in the app', () {
    testWidgets('records the screens and buttons used, no names or text', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('home-continue')));
      await tester.pumpAndSettle();
      final events = (await tester.runAsync(services.usageLog.events))!;
      final taps = events.where((e) => e.kind == UsageEvent.tap).toList();
      expect(taps.map((e) => e.key), contains('home-continue'));
      expect(
        events.where((e) => e.kind == UsageEvent.open).map((e) => e.screen),
        containsAll(['CampaignsPage', 'ResumeCampaignPage']),
      );
    });
  });

  group('Settings', () {
    // The section is below the first screen, and the list builds lazily.
    Future<void> reveal(WidgetTester tester, Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        200,
        // The left page, which holds the section above it.
        scrollable: find
            .ancestor(
              of: find.byKey(const Key('memory-model')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(finder);
    }

    testWidgets('the switch turns recording off and on', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      final tile = find.byKey(const Key('usage-log-switch'));
      await reveal(tester, tile);
      await tester.pump();
      expect(tester.widget<SwitchListTile>(tile).value, isTrue);
      await tester.tap(tile);
      await pumpSettings(tester);
      expect(services.usageLog.enabled, isFalse);
      expect(tester.widget<SwitchListTile>(tile).value, isFalse);
      await tester.tap(tile);
      await pumpSettings(tester);
      expect(services.usageLog.enabled, isTrue);
    });

    testWidgets('Delete the log asks, then removes it', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      await tester.runAsync(services.usageLog.flush);
      expect(file.lines, isNotEmpty);
      final button = find.byKey(const Key('usage-log-delete'));
      await reveal(tester, button);
      await tester.pump();
      await tester.tap(button);
      await pumpSettings(tester);
      expect(find.text('Delete the usage log?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('usage-log-delete-confirm')));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(seconds: 1));
      expect(file.deletes, 1);
    });

    testWidgets('Cancel keeps the log', (tester) async {
      await pumpApp(tester);
      await openSettings(tester);
      await tester.runAsync(services.usageLog.flush);
      final button = find.byKey(const Key('usage-log-delete'));
      await reveal(tester, button);
      await tester.pump();
      await tester.tap(button);
      await pumpSettings(tester);
      await tester.tap(find.text('Cancel'));
      await pumpSettings(tester);
      expect(file.deletes, 0);
      expect(file.lines, isNotEmpty);
    });

    testWidgets('Show most common paths lists screens, controls and copies', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('home-continue')));
      await pumpSettings(tester);
      await tester.pageBack();
      await pumpSettings(tester);
      await openSettings(tester);
      final button = find.byKey(const Key('usage-log-paths'));
      await reveal(tester, button);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await pumpSettings(tester);
      expect(find.text('Screens opened most'), findsOneWidget);
      expect(find.text('Controls used most'), findsOneWidget);
      expect(find.textContaining('home-continue'), findsWidgets);

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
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
      await tester.tap(find.byKey(const Key('usage-copy-csv')));
      await tester.pump();
      expect(copied, startsWith('time,session,kind,screen'));
      expect(copied, contains('home-continue'));
    });
  });
}
