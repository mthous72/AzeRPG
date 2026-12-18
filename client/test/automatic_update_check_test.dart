// The daily update check (#776): its schedule, the setting, skipped tags, and
// the home banner.
import 'package:azerpg_client/services/whats_new/whats_new.dart';
import 'package:flutter/services.dart';
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/widgets/update_banner.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/updates/automatic_update_check.dart';
import 'package:azerpg_client/services/updates/update_checker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settings_screen.dart';

const _releases = 'https://github.com/mthous72/AzeRPG/releases';

/// An [UpdateChecker] answering with [result], counting its requests.
class _FakeChecker extends UpdateChecker {
  _FakeChecker(this.result, {bool enabled = true})
    : super(
        client: MockClient((_) async => http.Response('', 500)),
        build: enabled ? 'aaaaaaa' : '',
        channel: 'main-pre',
        platform: UpdatePlatform.android,
      );

  UpdateResult result;
  int calls = 0;

  @override
  Future<UpdateResult> check() async {
    calls++;
    return result;
  }
}

UpdateAvailable _update([String tag = 'main-pre.3', String notes = '']) =>
    UpdateAvailable(
      tag: tag,
      name: 'Release $tag',
      publishedAt: DateTime.utc(2026, 12, 12),
      notes: notes,
      downloadUrl: '$_releases/download/$tag/azerpg-android-ccccccc.apk',
      releaseUrl: '$_releases/tag/$tag',
    );

class _Clock {
  DateTime now = DateTime.utc(2026, 12, 16, 12);

  DateTime call() => now;
}

/// One launch: a new [AutomaticUpdateCheck] on the same database.
AutomaticUpdateCheck _launch(
  MemoryDatabase database,
  _FakeChecker checker,
  _Clock clock,
) => AutomaticUpdateCheck(database, checker, now: clock.call);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The Settings screen reads the what's-new file; the bundle caches what it
  // reads, so read it once with real I/O, outside the fake clock.
  setUpAll(() => rootBundle.loadString(whatsNewAsset));
  group('the schedule', () {
    test('checks on the first launch and keeps the update', () async {
      final database = MemoryDatabase();
      final checker = _FakeChecker(_update());
      final check = _launch(database, checker, _Clock());

      await check.runIfDue();

      expect(checker.calls, 1);
      expect(check.offered?.tag, 'main-pre.3');
    });

    test('a launch within 24 hours makes no request', () async {
      final database = MemoryDatabase();
      final clock = _Clock();
      final checker = _FakeChecker(const UpToDate(tag: 'main-pre.3'));
      await _launch(database, checker, clock).runIfDue();
      expect(checker.calls, 1);

      clock.now = clock.now.add(const Duration(hours: 23, minutes: 59));
      final soon = _launch(database, checker, clock);
      await soon.runIfDue();

      expect(checker.calls, 1);
      expect(soon.offered, isNull);
    });

    test('a launch after 24 hours checks again', () async {
      final database = MemoryDatabase();
      final clock = _Clock();
      final checker = _FakeChecker(const UpToDate(tag: 'main-pre.3'));
      await _launch(database, checker, clock).runIfDue();

      clock.now = clock.now.add(const Duration(hours: 24, minutes: 1));
      await _launch(database, checker, clock).runIfDue();

      expect(checker.calls, 2);
    });

    test('checks once per launch, however often the home opens', () async {
      final checker = _FakeChecker(_update());
      final check = _launch(MemoryDatabase(), checker, _Clock());

      await check.runIfDue();
      await check.runIfDue();

      expect(checker.calls, 1);
    });

    test('a failure shows nothing and the next launch tries again', () async {
      final database = MemoryDatabase();
      final clock = _Clock();
      final checker = _FakeChecker(const UpdateCheckFailed('offline'));
      final first = _launch(database, checker, clock);

      await first.runIfDue();

      expect(first.offered, isNull);
      expect(checker.calls, 1);

      checker.result = _update();
      final second = _launch(database, checker, clock);
      await second.runIfDue();

      expect(checker.calls, 2);
      expect(second.offered, isNotNull);
    });

    test('a development build makes no request', () async {
      final checker = _FakeChecker(_update(), enabled: false);
      final check = _launch(MemoryDatabase(), checker, _Clock());

      await check.runIfDue();

      expect(checker.calls, 0);
      expect(check.offered, isNull);
      expect(check.available, isFalse);
    });
  });

  group('the setting', () {
    test('is on by default', () async {
      final check = _launch(
        MemoryDatabase(),
        _FakeChecker(_update()),
        _Clock(),
      );
      await check.load();
      expect(check.automatic, isTrue);
    });

    test(
      'off, no automatic request is ever made, also after a restart',
      () async {
        final database = MemoryDatabase();
        final clock = _Clock();
        final checker = _FakeChecker(_update());
        final check = _launch(database, checker, clock);
        await check.load();
        await check.setAutomatic(on: false);

        await check.runIfDue();
        clock.now = clock.now.add(const Duration(days: 30));
        final restarted = _launch(database, checker, clock);
        await restarted.runIfDue();

        expect(restarted.automatic, isFalse);
        expect(checker.calls, 0);
      },
    );

    test('turning it off takes the banner away', () async {
      final check = _launch(
        MemoryDatabase(),
        _FakeChecker(_update()),
        _Clock(),
      );
      await check.runIfDue();
      expect(check.offered, isNotNull);

      await check.setAutomatic(on: false);

      expect(check.offered, isNull);
    });
  });

  group('skipping and later', () {
    test('a skipped tag is not offered again, a newer one is', () async {
      final database = MemoryDatabase();
      final clock = _Clock();
      final checker = _FakeChecker(_update('main-pre.3'));
      final first = _launch(database, checker, clock);
      await first.runIfDue();
      await first.skip();
      expect(first.offered, isNull);

      clock.now = clock.now.add(const Duration(days: 2));
      final second = _launch(database, checker, clock);
      await second.runIfDue();
      expect(checker.calls, 2);
      expect(second.offered, isNull);

      checker.result = _update('main-pre.4');
      clock.now = clock.now.add(const Duration(days: 2));
      final third = _launch(database, checker, clock);
      await third.runIfDue();
      expect(third.offered?.tag, 'main-pre.4');
    });

    test('a manual check still sees a skipped tag', () async {
      final database = MemoryDatabase();
      final checker = _FakeChecker(_update('main-pre.3'));
      final check = _launch(database, checker, _Clock());
      await check.runIfDue();
      await check.skip();

      // The manual check asks the service itself: it does not read the
      // skipped tag.
      expect(await checker.check(), isA<UpdateAvailable>());
    });

    test('Later hides the banner until the next daily check', () async {
      final database = MemoryDatabase();
      final clock = _Clock();
      final checker = _FakeChecker(_update());
      final check = _launch(database, checker, clock);
      await check.runIfDue();

      check.later();
      expect(check.offered, isNull);

      clock.now = clock.now.add(const Duration(days: 1, minutes: 1));
      final next = _launch(database, checker, clock);
      await next.runIfDue();
      expect(next.offered, isNotNull);
    });
  });

  group('the banner', () {
    Future<(AutomaticUpdateCheck, List<String>)> pumpBanner(
      WidgetTester tester, {
      UpdateAvailable? update,
    }) async {
      final check = AutomaticUpdateCheck(
        MemoryDatabase(),
        _FakeChecker(update ?? _update()),
      );
      await tester.runAsync(check.runIfDue);
      final opened = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateBanner(
              check: check,
              platform: UpdatePlatform.android,
              openLink: (uri) async {
                opened.add('$uri');
                return true;
              },
            ),
          ),
        ),
      );
      return (check, opened);
    }

    testWidgets('shows the new version', (tester) async {
      await pumpBanner(tester);
      expect(find.text('A new version is available'), findsOneWidget);
      expect(find.text('Release main-pre.3'), findsOneWidget);
    });

    testWidgets('Download opens the platform file', (tester) async {
      final (_, opened) = await pumpBanner(tester);
      await tester.tap(find.byKey(const Key('banner-download')));
      await tester.pumpAndSettle();
      expect(opened, [_update().downloadUrl]);
    });

    testWidgets("See what's new opens the dialog with the releases link", (
      tester,
    ) async {
      await pumpBanner(tester);
      await tester.tap(find.byKey(const Key('banner-whats-new')));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byKey(const Key('releases-page-url')), findsOneWidget);
      expect(find.text('Release main-pre.3'), findsWidgets);
    });

    testWidgets('Skip this version removes it and saves the tag', (
      tester,
    ) async {
      final (check, _) = await pumpBanner(tester);
      await tester.tap(find.byKey(const Key('banner-skip')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('update-banner')), findsNothing);
      expect(check.offered, isNull);
    });

    testWidgets('Later removes it', (tester) async {
      final (check, _) = await pumpBanner(tester);
      await tester.tap(find.byKey(const Key('banner-later')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('update-banner')), findsNothing);
      expect(check.offered, isNull);
    });

    testWidgets('shows nothing when there is no update', (tester) async {
      final check = AutomaticUpdateCheck(
        MemoryDatabase(),
        _FakeChecker(_update()),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateBanner(check: check, platform: UpdatePlatform.android),
          ),
        ),
      );
      expect(find.byKey(const Key('update-banner')), findsNothing);
    });
  });

  group('on the home screen', () {
    Future<AppServices> pumpHome(
      WidgetTester tester,
      _FakeChecker checker,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final services = AppServices(
        mode: ProviderMode.direct,
        database: MemoryDatabase(),
        keyStore: InMemorySecureKeyStore(),
        httpClient: MockClient((_) async => http.Response('', 503)),
        updateChecker: checker,
      );
      addTearDown(services.close);
      await tester.pumpWidget(AzeRpgApp(services: services));
      await tester.pumpAndSettle();
      return services;
    }

    testWidgets('a launch checks once and shows the banner', (tester) async {
      final checker = _FakeChecker(_update());
      await pumpHome(tester, checker);

      expect(checker.calls, 1);
      expect(find.byKey(const Key('update-banner')), findsOneWidget);
    });

    testWidgets('Later on the home hides the banner', (tester) async {
      await pumpHome(tester, _FakeChecker(_update()));

      await tester.tap(find.byKey(const Key('banner-later')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('update-banner')), findsNothing);
    });

    testWidgets('a failed check shows nothing', (tester) async {
      final checker = _FakeChecker(const UpdateCheckFailed('offline'));
      await pumpHome(tester, checker);

      expect(checker.calls, 1);
      expect(find.byKey(const Key('update-banner')), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a development build makes no request and shows no banner', (
      tester,
    ) async {
      final checker = _FakeChecker(_update(), enabled: false);
      await pumpHome(tester, checker);

      expect(checker.calls, 0);
      expect(find.byKey(const Key('update-banner')), findsNothing);
      await openSettings(tester);
      expect(find.byKey(const Key('automatic-updates')), findsNothing);
    });

    testWidgets('Settings turns the daily check off', (tester) async {
      final checker = _FakeChecker(const UpToDate(tag: 'main-pre.3'));
      final services = await pumpHome(tester, checker);
      await openSettings(tester);

      expect(find.text('Check for updates automatically'), findsOneWidget);
      await tester.tap(find.byKey(const Key('automatic-updates')));
      await pumpSettings(tester);

      expect(services.automaticUpdateCheck.automatic, isFalse);
      expect(
        await services.database.getSetting<Object>(
          AutomaticUpdateCheck.automaticKey,
        ),
        false,
      );
    });
  });
}
