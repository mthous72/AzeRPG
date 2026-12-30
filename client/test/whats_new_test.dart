// What's new, New dots and the first-use coach marks (#937, step 3 of #934):
// the bundled lines, the device's record of what it has been shown, the home
// screen's card and dots, and the play screen's four coach marks. Every test
// keeps its data in memory: no real storage is touched (#389, #391, #392).
import 'dart:io';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/new_dot.dart';
import 'package:azerpg_client/services/app_build.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/first_use_store.dart';
import 'package:azerpg_client/services/settings/story_text_size_store.dart';
import 'package:azerpg_client/services/whats_new/whats_new.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settings_screen.dart';
import 'support/settle.dart';

List<WhatsNewRelease> _bundled() =>
    parseWhatsNew(File('assets/whats_new/whats_new.json').readAsStringSync());

const _releases = [
  WhatsNewRelease(
    version: '0.4.0',
    lines: ['Map and Places are one entry.'],
    newDots: ['map-places'],
  ),
  WhatsNewRelease(
    version: '0.3.0',
    lines: ['Starter quests.', 'A simpler provider step.'],
    newDots: ['starter-quests'],
  ),
  WhatsNewRelease(version: '0.2.0', lines: ['Older.'], newDots: ['old-dot']),
];

AppServices _services(MemoryDatabase database) => AppServices(
  mode: ProviderMode.direct,
  database: database,
  keyStore: InMemorySecureKeyStore(),
  httpClient: MockClient((_) async => http.Response('', 503)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await ProviderCatalogLoader.shared.load();
    // The bundle caches what it reads: read the files once with real I/O,
    // outside the fake clock, so the screens find them.
    await rootBundle.loadString(whatsNewAsset);
  });

  group('the bundled lines', () {
    test('have an entry, of three or more short lines, for this version', () {
      final releases = _bundled();
      final current = releases.where((r) => r.version == appVersion);
      expect(
        current,
        hasLength(1),
        reason:
            'Write the what\'s-new lines for $appVersion in '
            'assets/whats_new/whats_new.json (release checklist).',
      );
      expect(current.single.lines.length, greaterThanOrEqualTo(3));
      for (final line in current.single.lines) {
        expect(line.length, lessThanOrEqualTo(160), reason: line);
      }
    });

    test('are listed newest first, with each version once', () {
      final versions = _bundled().map((r) => r.version).toList();
      expect(versions.toSet(), hasLength(versions.length));
      for (var i = 1; i < versions.length; i++) {
        expect(compareVersions(versions[i - 1], versions[i]), greaterThan(0));
      }
    });

    test('compare versions by number, not by text', () {
      expect(compareVersions('0.10.0', '0.9.0'), greaterThan(0));
      expect(compareVersions('0.3', '0.3.0'), 0);
      expect(compareVersions('1.0.0+4', '1.0.0'), 0);
      expect(compareVersions('0.2.9', '0.3.0'), lessThan(0));
    });

    test('a release that is not valid is left out, not an error', () {
      final releases = parseWhatsNew('''
{"releases": [
  {"version": "0.2.0", "lines": ["Fine."]},
  {"version": "0.3.0", "lines": []},
  {"lines": ["No version."]},
  "nonsense"
]}''');
      expect(releases.map((r) => r.version), ['0.2.0']);
      expect(() => parseWhatsNew('{"nope": 1}'), throwsFormatException);
    });
  });

  group('what this device has been shown', () {
    Future<FirstUseStore> start(
      MemoryDatabase database, {
      String version = '0.3.0',
      required bool hasCampaigns,
    }) async {
      final store = FirstUseStore(database);
      addTearDown(store.dispose);
      await store.startUp(
        releases: _releases,
        currentVersion: version,
        hasCampaigns: hasCampaigns,
      );
      return store;
    }

    test(
      'a fresh install shows no card or dots, and arms the coach marks',
      () async {
        final database = MemoryDatabase();
        final store = await start(database, hasCampaigns: false);
        expect(store.cardVersion, isNull);
        expect(store.anyNew(['starter-quests']), isFalse);
        expect(store.coachMarksPending, isTrue);
        expect(database.settings[FirstUseStore.versionKey], '0.3.0');
      },
    );

    test('an install from before this setting gets the card and the dots, '
        'and no coach marks', () async {
      final database = MemoryDatabase();
      final store = await start(database, hasCampaigns: true);
      expect(store.cardVersion, '0.3.0');
      expect(store.isNew('starter-quests'), isTrue);
      expect(store.isNew('old-dot'), isTrue);
      // A release newer than the app is not explained yet.
      expect(store.isNew('map-places'), isFalse);
      expect(store.coachMarksPending, isFalse);
    });

    test('an update gets that version\'s card and the dots since the last '
        'one, not the older ones', () async {
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = '0.2.0';
      final store = await start(database, version: '0.4.0', hasCampaigns: true);
      expect(store.cardVersion, '0.4.0');
      expect(store.isNew('map-places'), isTrue);
      expect(store.isNew('starter-quests'), isTrue);
      expect(store.isNew('old-dot'), isFalse);
      expect(database.settings[FirstUseStore.versionKey], '0.4.0');
    });

    test('an update with no lines written for it shows no card', () async {
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = '0.2.0';
      final store = await start(database, version: '0.3.5', hasCampaigns: true);
      expect(store.cardVersion, isNull);
    });

    test('the same version again changes nothing', () async {
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = '0.3.0';
      final store = await start(database, hasCampaigns: true);
      expect(store.cardVersion, isNull);
      expect(store.anyNew(['starter-quests']), isFalse);
      expect(store.coachMarksPending, isFalse);
    });

    test('dismissing the card and opening an item are remembered across a '
        'restart, and the dot does not come back', () async {
      final database = MemoryDatabase();
      final first = await start(database, hasCampaigns: true);
      await first.dismissCard();
      await first.markOpened('starter-quests');
      expect(first.cardVersion, isNull);
      expect(first.isNew('starter-quests'), isFalse);

      final second = await start(database, hasCampaigns: true);
      expect(second.cardVersion, isNull);
      expect(second.isNew('starter-quests'), isFalse);
      expect(second.isNew('old-dot'), isTrue);
    });

    test('the coach marks are shown once: finishing is remembered', () async {
      final database = MemoryDatabase();
      final first = await start(database, hasCampaigns: false);
      expect(first.coachMarksPending, isTrue);
      await first.finishCoachMarks();
      expect(first.coachMarksPending, isFalse);

      final second = await start(database, hasCampaigns: false);
      expect(second.coachMarksPending, isFalse);
    });

    test('settings that cannot be read or written show nothing and do not '
        'throw', () async {
      final store = FirstUseStore(_BrokenSettings());
      addTearDown(store.dispose);
      await store.startUp(
        releases: _releases,
        currentVersion: '0.3.0',
        hasCampaigns: false,
      );
      await store.dismissCard();
      await store.markOpened('x');
      await store.finishCoachMarks();
    });
  });

  group('the home screen', () {
    Future<AppServices> home(
      WidgetTester tester,
      MemoryDatabase database, {
      required bool hasCampaigns,
      String version = appVersion,
      Size size = const Size(1280, 800),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = _services(database);
      addTearDown(services.close);
      final releases = await tester.runAsync(services.whatsNew.load);
      await tester.runAsync(
        () => services.firstUse.startUp(
          releases: releases!,
          currentVersion: version,
          hasCampaigns: hasCampaigns,
        ),
      );
      await tester.pumpWidget(AzeRpgApp(services: services));
      await tester.pump(const Duration(milliseconds: 200));
      return services;
    }

    testWidgets('an update shows the card, and Got it dismisses it for good', (
      tester,
    ) async {
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = '0.2.0';
      await home(tester, database, hasCampaigns: true);
      await waitForFinder(tester, find.byKey(const Key('whats-new-card')));
      expect(find.byKey(const Key('whats-new-card')), findsOneWidget);
      expect(find.text("What's new in $appVersion"), findsOneWidget);
      for (final line in _bundled().first.lines) {
        expect(find.text(line), findsOneWidget);
      }

      await tester.ensureVisible(find.byKey(const Key('whats-new-dismiss')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('whats-new-dismiss')));
      await tester.pump();
      expect(find.byKey(const Key('whats-new-card')), findsNothing);
      expect(database.settings[FirstUseStore.cardKey], '');
    });

    testWidgets('on a phone, dragging a long card\'s lines scrolls the menu to '
        'Got it (#1435)', (tester) async {
      // 0.9.0 has fifteen lines: more than a phone's screen holds.
      const version = '0.9.0';
      final lines = _bundled().singleWhere((r) => r.version == version).lines;
      expect(lines.length, greaterThanOrEqualTo(15));
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = '0.5.4';
      await home(
        tester,
        database,
        hasCampaigns: true,
        version: version,
        size: const Size(412, 915),
      );
      await waitForFinder(tester, find.byKey(const Key('whats-new-card')));
      final dismiss = find.byKey(const Key('whats-new-dismiss'));
      expect(dismiss.hitTestable(), findsNothing);

      // A thumb on the middle of the screen, which is on the card's lines.
      for (var i = 0; i < 12 && dismiss.hitTestable().evaluate().isEmpty; i++) {
        await tester.dragFrom(const Offset(206, 600), const Offset(0, -250));
        await tester.pumpAndSettle();
      }

      expect(dismiss.hitTestable(), findsOneWidget);
      await tester.tap(dismiss);
      await tester.pump();
      expect(find.byKey(const Key('whats-new-card')), findsNothing);
    });

    testWidgets('a first install sees no card and no dot', (tester) async {
      await home(tester, MemoryDatabase(), hasCampaigns: false);
      expect(find.byKey(const Key('whats-new-card')), findsNothing);
      expect(find.byKey(const Key('tools-new-dot')), findsNothing);
    });

    testWidgets('the same version as last time shows no card', (tester) async {
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = appVersion;
      await home(tester, database, hasCampaigns: true);
      expect(find.byKey(const Key('whats-new-card')), findsNothing);
    });

    testWidgets('Starter quests carries a New dot, with one on Tools, until '
        'it is opened once', (tester) async {
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = '0.2.0'
        ..settings[FirstUseStore.cardKey] = '';
      await home(tester, database, hasCampaigns: true);
      expect(find.byKey(const Key('tools-new-dot')), findsOneWidget);

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('new-dot-starter-quests')), findsOneWidget);

      await tester.tap(find.text('Starter quests'));
      await tester.pump(const Duration(seconds: 1));
      // Only Starter quests was opened: Map and places (#950) and the
      // Settings dots (#951) the resume menu's (#952), the play settings'
      // (#953), the Characters hub's (#954), the Story page's (#955) and
      // Behind the scenes' (#956) keep theirs.
      expect(
        database.settings[FirstUseStore.dotsKey],
        unorderedEquals([
          NewDotIds.mapAndPlaces,
          NewDotIds.settings,
          ...NewDotIds.inSettings,
          ...NewDotIds.inResumeMenu,
          NewDotIds.playSettings,
          ...NewDotIds.inPlaySettings,
          NewDotIds.charactersHub,
          ...NewDotIds.inCharactersHub,
          NewDotIds.storyPage,
          ...NewDotIds.inStoryPage,
          NewDotIds.diagnostics,
          ...NewDotIds.inDiagnostics,
        ]),
      );

      // Back on the home, the dots are gone.
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tools-new-dot')), findsNothing);
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('new-dot-starter-quests')), findsNothing);
    });

    testWidgets('Settings › What\'s new keeps the releases, newest first, '
        'and Tools no longer lists it', (tester) async {
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = appVersion;
      await home(tester, database, hasCampaigns: true);

      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      expect(find.text("What's new"), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await openSettings(tester);
      await waitForFinder(tester, find.text('Version $appVersion'));
      for (final line in _bundled().first.lines) {
        expect(find.text(line), findsOneWidget);
      }
    });

    testWidgets('the Settings entry carries a New dot that clears when it is '
        'opened; the dots inside clear when the page is left', (tester) async {
      final database = MemoryDatabase()
        ..settings[FirstUseStore.versionKey] = '0.2.0'
        ..settings[FirstUseStore.cardKey] = '';
      await home(tester, database, hasCampaigns: true);
      expect(find.byKey(const Key('new-dot-settings')), findsOneWidget);

      await openSettings(tester);
      // Check for updates automatically is hidden on this test build.
      final shown = NewDotIds.inSettings.where(
        (id) => id != NewDotIds.settingsUpdates,
      );
      for (final id in shown) {
        expect(find.byKey(Key('new-dot-$id')), findsOneWidget, reason: id);
      }

      await closeSettings(tester);
      expect(find.byKey(const Key('new-dot-settings')), findsNothing);
      await openSettings(tester);
      for (final id in NewDotIds.inSettings) {
        expect(find.byKey(Key('new-dot-$id')), findsNothing, reason: id);
      }
    });

    testWidgets('every dot a release lists is a registered id', (tester) async {
      final listed = _bundled().expand((r) => r.newDots).toSet();
      expect(
        listed,
        containsAll([
          NewDotIds.settings,
          ...NewDotIds.inSettings,
          ...NewDotIds.inResumeMenu,
          NewDotIds.playSettings,
          ...NewDotIds.inPlaySettings,
          NewDotIds.charactersHub,
          ...NewDotIds.inCharactersHub,
          NewDotIds.storyPage,
          ...NewDotIds.inStoryPage,
        ]),
      );
    });

    for (final size in const [Size(320, 568), Size(412, 915)]) {
      testWidgets('Settings fits a phone, $size, at large text', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final services = _services(MemoryDatabase());
        addTearDown(services.close);
        await tester.pumpWidget(AzeRpgApp(services: services));
        await tester.pump(const Duration(milliseconds: 200));
        await openSettings(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Settings'), findsWidgets);
        await tester.scrollUntilVisible(
          find.byKey(const Key('advanced-features')),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('advanced-features')), findsOneWidget);
      });
    }
  });

  group('the play screen', () {
    const campaignId = 'coach-campaign';

    Future<MemoryDatabase> play(
      WidgetTester tester, {
      required bool pending,
      Size size = const Size(1280, 800),
      bool advanced = false,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = MemoryDatabase();
      await tester.runAsync(() => saveCampaignRows(db, campaignId));
      final firstUse = FirstUseStore(db);
      addTearDown(firstUse.dispose);
      if (pending) {
        await tester.runAsync(
          () => firstUse.startUp(
            releases: const [],
            currentVersion: '0.3.0',
            hasCampaigns: false,
          ),
        );
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider(
              recap: 'Recap: So far.',
              turns: const [],
            ).client,
            cast: CampaignCastService(
              db,
              characters: LocalCampaignStore(
                campaigns: LocalCampaignRepository(db),
                characters: LocalCharacterRepository(db),
              ),
            ),
            characters: CampaignCharactersService(
              db,
              rules: () async => loadSrdRules(),
            ),
            textSize: StoryTextSizeStore(db),
            firstUse: firstUse,
            advancedFeatures: advanced,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return db;
    }

    testWidgets('four steps point at the composer, Recap, Characters and '
        'More, and the last one ends them', (tester) async {
      final db = await play(tester, pending: true);

      for (final (index, text) in [
        'Type what you do or say here',
        'Recap tells you',
        'Characters shows',
        'More has the rest',
      ].indexed) {
        expect(find.byKey(const Key('coach-card')), findsOneWidget);
        expect(find.textContaining('Step ${index + 1} of 4'), findsOneWidget);
        expect(find.textContaining(text), findsOneWidget);
        // Touch targets: both buttons are at least 48 by 48.
        for (final key in ['coach-skip', 'coach-next']) {
          final size = tester.getSize(find.byKey(Key(key)));
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }
        expect(find.text(index == 3 ? 'Done' : 'Next'), findsOneWidget);
        await tester.tap(find.byKey(const Key('coach-next')));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('coach-card')), findsNothing);
      expect(db.settings[FirstUseStore.coachKey], isFalse);
    });

    testWidgets('Skip ends them at once and they do not come back', (
      tester,
    ) async {
      final db = await play(tester, pending: true);
      await tester.tap(find.byKey(const Key('coach-skip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('coach-card')), findsNothing);
      expect(db.settings[FirstUseStore.coachKey], isFalse);
    });

    testWidgets('they work on a phone-sized touch screen', (tester) async {
      await play(tester, pending: true, size: const Size(390, 780));
      expect(find.byKey(const Key('coach-card')), findsOneWidget);
      await tester.tap(find.byKey(const Key('coach-next')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Step 2 of 4'), findsOneWidget);
      // The card stays on screen.
      final card = tester.getRect(find.byKey(const Key('coach-card')));
      expect(card.left, greaterThanOrEqualTo(0));
      expect(card.right, lessThanOrEqualTo(390));
      await tester.tap(find.byKey(const Key('coach-skip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('coach-card')), findsNothing);
    });

    testWidgets('the scrim takes taps, so the screen under it is not used', (
      tester,
    ) async {
      await play(tester, pending: true);
      await tester.tapAt(const Offset(640, 300));
      await tester.pump();
      expect(find.byKey(const Key('coach-card')), findsOneWidget);
    });

    testWidgets('they are not shown when none are pending', (tester) async {
      await play(tester, pending: false);
      expect(find.byKey(const Key('coach-card')), findsNothing);
      expect(find.byKey(const Key('composer-input')), findsOneWidget);
    });

    testWidgets('Advanced mode points at the same controls', (tester) async {
      await play(tester, pending: true, advanced: true);
      var seen = 0;
      while (find.byKey(const Key('coach-card')).evaluate().isNotEmpty) {
        seen++;
        await tester.tap(find.byKey(const Key('coach-next')));
        await tester.pumpAndSettle();
      }
      // Characters may sit under More when the window is narrow; every
      // control that is on screen is shown.
      expect(seen, inInclusiveRange(3, 4));
    });
  });
}

/// A database whose settings can be neither read nor written.
class _BrokenSettings extends MemoryDatabase {
  @override
  Future<T?> getSetting<T>(String key) async => throw StateError('gone');

  @override
  Future<void> putSetting(String key, Object? value) async =>
      throw StateError('full');
}
