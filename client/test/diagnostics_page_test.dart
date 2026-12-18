// The Behind the scenes page (#956, merge 7 of 7 under #938): one Advanced
// page for the status line, the session cost bar, Last prompt and Turn
// events, and a play toolbar of about five buttons. Every test keeps its data
// in memory: no real storage is touched (#389, #391, #392).
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/diagnostics_page.dart';
import 'package:azerpg_client/screens/turn_events_page.dart';
import 'package:azerpg_client/screens/widgets/new_dot.dart';
import 'package:azerpg_client/services/crash/turn_events.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/services/settings/first_use_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/diagnostics.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _id = 'c';

void main() {
  late MemoryDatabase database;
  late FirstUseStore firstUse;

  setUp(() async {
    database = MemoryDatabase();
    await saveCampaignRows(database, _id);
    database.settings[FirstUseStore.versionKey] = '0.3.0';
    database.settings[FirstUseStore.dotsKey] = [
      NewDotIds.diagnostics,
      ...NewDotIds.inDiagnostics,
    ];
    firstUse = FirstUseStore(database);
    addTearDown(firstUse.dispose);
    await firstUse.startUp(
      releases: const [],
      currentVersion: '0.3.0',
      hasCampaigns: true,
    );
  });

  Future<void> openPlay(
    WidgetTester tester, {
    Size size = const Size(1200, 2400),
    double textScale = 1,
    bool advanced = true,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: FakeTurnProvider().client,
          directorMode: DirectorModeStore(database),
          turnEvents: TurnEventStore(SecureStorageCacheStore(MemoryStorage())),
          advancedFeatures: advanced,
          firstUse: firstUse,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Advanced: the status line and cost bar leave the play screen', (
    tester,
  ) async {
    await openPlay(tester);

    expect(find.textContaining('Status:'), findsNothing);
    expect(find.byKey(const Key('session-cost')), findsNothing);
    expect(find.byKey(const Key('last-prompt')), findsNothing);
  });

  testWidgets('Behind the scenes holds the status, cost, Last prompt and '
      'Turn events', (tester) async {
    await openPlay(tester);
    await openDiagnostics(tester);

    expect(find.byType(DiagnosticsPage), findsOneWidget);
    expect(find.text('Behind the scenes'), findsWidgets);
    expect(find.byKey(const Key('turn-status')), findsOneWidget);
    expect(find.textContaining('Status:'), findsOneWidget);
    expect(find.byKey(const Key('session-cost')), findsOneWidget);
    expect(find.text('Session cost: \$0.00 so far'), findsOneWidget);
    expect(find.byKey(const Key('last-prompt')), findsOneWidget);
    expect(find.byKey(const Key('turn-events')), findsOneWidget);

    await tester.tap(find.byKey(const Key('turn-events')));
    await tester.pumpAndSettle();
    expect(find.byType(TurnEventsPage), findsOneWidget);
  });

  testWidgets('Simple mode is unchanged, with no Behind the scenes', (
    tester,
  ) async {
    await openPlay(tester, advanced: false);

    expect(find.byKey(const Key('open-diagnostics')), findsNothing);
    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(MenuItemButton, 'Behind the scenes'),
      findsNothing,
    );
    expect(
      find.widgetWithText(MenuItemButton, 'Reload campaign'),
      findsOneWidget,
    );
  });

  testWidgets('Reload campaign does not use the refresh icon', (tester) async {
    await openPlay(tester);
    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();

    final item = find.widgetWithText(MenuItemButton, 'Reload campaign');
    final reload = tester.widget<MenuItemButton>(item).leadingIcon! as Icon;
    expect(reload.icon, Icons.sync);
    // Regenerate, under each turn, keeps Icons.refresh.
    expect(reload.icon, isNot(Icons.refresh));
  });

  testWidgets('New dots: the entry, and each tile until it is opened', (
    tester,
  ) async {
    await openPlay(tester);
    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-dot-diagnostics')), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-diagnostics')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-dot-diagnostics')), findsNothing);
    expect(
      find.byKey(const Key('new-dot-diagnostics-last-prompt')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('new-dot-diagnostics-turn-events')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('turn-events')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('new-dot-diagnostics-turn-events')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('new-dot-diagnostics-last-prompt')),
      findsOneWidget,
    );
  });

  for (final size in const [Size(320, 568), Size(412, 915)]) {
    testWidgets(
      'a phone ${size.width.toInt()} wide has no overflow, at large text',
      (tester) async {
        await openPlay(tester, size: size, textScale: 2);
        expect(tester.takeException(), isNull);
        await openDiagnostics(tester);

        expect(find.byType(DiagnosticsPage), findsOneWidget);
        expect(tester.takeException(), isNull);
        await closeDiagnostics(tester);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('the toolbar icons keep their tooltips', (tester) async {
    await openPlay(tester);

    for (final tip in ['Recap', 'More actions']) {
      expect(find.byTooltip(tip), findsWidgets, reason: tip);
    }
  });
}
