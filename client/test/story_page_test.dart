// The Story page (#955, merge 6 of 7 under #938): one page with a tab for the
// recap, the journal and the campaign outline, in place of three toolbar
// entries; Recap stays one tap in Simple mode; New dots on the moved entries.
// Every test keeps its data in memory: no real storage is touched (#389,
// #391, #392).
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/journal_page.dart';
import 'package:azerpg_client/screens/outline_review_page.dart';
import 'package:azerpg_client/screens/story_page.dart';
import 'package:azerpg_client/screens/widgets/new_dot.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/first_use_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/recap.dart';

const _id = 'c';

/// The toolbar entries the Story page replaced (#955).
const _oldEntries = ['Campaign outline', 'Journal'];

void main() {
  late MemoryDatabase database;
  late FirstUseStore firstUse;

  setUp(() async {
    database = MemoryDatabase();
    await saveCampaignRows(database, _id);
    database.settings[FirstUseStore.versionKey] = '0.3.0';
    database.settings[FirstUseStore.dotsKey] = [
      NewDotIds.storyPage,
      ...NewDotIds.inStoryPage,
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
    String recap = 'Recap: So far.',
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
          streamClient: FakeTurnProvider(recap: recap).client,
          outlines: OutlineService(
            database: database,
            mode: ProviderMode.offline,
          ),
          journal: JournalService(database),
          advancedFeatures: advanced,
          firstUse: firstUse,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final recapTab = find.byKey(const Key('story-tab-recap'));
  final journalTab = find.byKey(const Key('story-tab-journal'));
  final outlineTab = find.byKey(const Key('story-tab-outline'));

  testWidgets('Advanced: the two toolbar entries are gone', (tester) async {
    await openPlay(tester);

    expect(find.byKey(const Key('open-recap')), findsOneWidget);
    for (final label in _oldEntries) {
      expect(find.byTooltip(label), findsNothing, reason: label);
    }
  });

  testWidgets('Advanced on a phone: they are not under More either', (
    tester,
  ) async {
    await openPlay(tester, size: const Size(412, 915));

    for (final label in _oldEntries) {
      expect(find.byTooltip(label), findsNothing, reason: label);
    }
    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();
    for (final label in _oldEntries) {
      expect(find.widgetWithText(MenuItemButton, label), findsNothing);
    }
  });

  testWidgets('Recap opens the page with a tab for each view, all working', (
    tester,
  ) async {
    await openPlay(tester);
    await openRecap(tester);

    expect(recapTab, findsOneWidget);
    expect(journalTab, findsOneWidget);
    expect(outlineTab, findsOneWidget);
    expect(find.byKey(const Key('recap')), findsOneWidget);

    await tester.tap(journalTab);
    await tester.pumpAndSettle();
    expect(find.byType(JournalPage), findsOneWidget);
    expect(find.byKey(const Key('journal-empty')), findsOneWidget);

    await tester.tap(outlineTab);
    await tester.pumpAndSettle();
    expect(find.byType(OutlineReviewPage), findsOneWidget);
    expect(find.byKey(const Key('outline-form-intro')), findsOneWidget);

    await tester.tap(recapTab);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recap')), findsOneWidget);
  });

  testWidgets('Recap is enabled with no recap, because Journal is behind it', (
    tester,
  ) async {
    await openPlay(tester, recap: '');
    final button = tester.widget<IconButton>(
      find.byKey(const Key('open-recap')),
    );
    expect(button.onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('open-recap')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recap-empty')), findsOneWidget);
  });

  testWidgets('Simple mode: Recap is one tap and shows the recap only', (
    tester,
  ) async {
    await openPlay(tester, size: const Size(320, 568), advanced: false);
    await openRecap(tester);

    expect(find.byKey(const Key('recap')), findsOneWidget);
    expect(journalTab, findsNothing);
    expect(outlineTab, findsNothing);
    expect(find.byKey(const Key('new-dot-story-page')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('New dots', () {
    testWidgets('the Recap entry carries one until it is opened once', (
      tester,
    ) async {
      await openPlay(tester);
      final dot = find.byKey(const Key('new-dot-story-page'));
      expect(dot, findsOneWidget);

      await openRecap(tester);
      await tester.tap(find.byKey(const Key('close-recap')));
      await tester.pumpAndSettle();

      expect(dot, findsNothing);
      expect(firstUse.isNew(NewDotIds.storyPage), isFalse);
    });

    testWidgets('each moved tab carries one until it is opened', (
      tester,
    ) async {
      await openPlay(tester);
      await openRecap(tester);
      for (final id in NewDotIds.inStoryPage) {
        expect(find.byKey(Key('new-dot-$id')), findsOneWidget, reason: id);
      }

      await tester.tap(journalTab);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('new-dot-story-journal')), findsNothing);
      expect(firstUse.isNew(NewDotIds.storyJournal), isFalse);
      // The other keeps its dot.
      expect(find.byKey(const Key('new-dot-story-outline')), findsOneWidget);
    });
  });

  testWidgets('the Recap coach mark still has its anchor', (tester) async {
    await openPlay(tester);

    expect(find.byKey(const Key('open-recap')), findsOneWidget);
    expect(find.byTooltip('Recap'), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(412, 915)]) {
    testWidgets('the page fits a phone, $size, at large text', (tester) async {
      await openPlay(tester, size: size, textScale: 2);
      await tester.tap(find.byKey(const Key('open-recap')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // The tab bar scrolls when the labels do not fit; each tab is reached.
      for (final tab in [journalTab, outlineTab, recapTab]) {
        await tester.ensureVisible(tab);
        await tester.pumpAndSettle();
        await tester.tap(tab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(find.byType(StoryPage), findsOneWidget);
    });
  }
}
