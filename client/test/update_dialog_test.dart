// Check for updates (#775): the dialog for each result, Retry, Download and
// the releases page link, the database upgrade warning, and where the check
// is offered.
import 'dart:async';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/credits_page.dart';
import 'package:azerpg_client/screens/widgets/update_dialog.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/updates/update_checker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

const _releases = 'https://github.com/mthous72/AzeRPG/releases';
const _file = '$_releases/download/main-pre.3/azerpg-android-ccccccc.apk';

/// An [UpdateChecker] that answers with [results] in turn, or waits on
/// [gate] first. It never reaches the network.
class _FakeChecker extends UpdateChecker {
  _FakeChecker(this.results, {bool enabled = true, this.gate})
    : super(
        client: MockClient((_) async => http.Response('', 500)),
        build: enabled ? 'aaaaaaa' : '',
        channel: 'main-pre',
        platform: UpdatePlatform.android,
      );

  final List<UpdateResult> results;
  final Completer<void>? gate;
  int calls = 0;

  @override
  Future<UpdateResult> check() async {
    await gate?.future;
    return results[calls++ < results.length ? calls - 1 : results.length - 1];
  }
}

UpdateAvailable _available({String notes = 'Fixes the map.'}) =>
    UpdateAvailable(
      tag: 'main-pre.3',
      name: 'Main pre-release 3',
      publishedAt: DateTime.utc(2026, 12, 12, 10),
      notes: notes,
      downloadUrl: _file,
      releaseUrl: '$_releases/tag/main-pre.3',
    );

const _upToDate = UpToDate(tag: 'main-pre.3');
const _failed = UpdateCheckFailed('Could not reach GitHub.');

/// Records the links it is asked to open; [succeeds] false makes each fail.
class _Opener {
  _Opener({this.succeeds = true});

  final bool succeeds;
  final opened = <String>[];

  Future<bool> call(Uri uri) async {
    opened.add('$uri');
    return succeeds;
  }
}

/// A page with one button that runs the check.
Future<void> _pumpCheck(
  WidgetTester tester,
  UpdateChecker checker,
  _Opener opener, {
  VoidCallback? onBackUp,
  double textScale = 1,
  Size size = const Size(800, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => unawaited(
              checkForUpdates(
                context,
                checker: checker,
                openLink: opener.call,
                onBackUp: onBackUp,
              ),
            ),
            child: const Text('Check'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Check'));
  await tester.pumpAndSettle();
}

void main() {
  group('up to date', () {
    testWidgets('says so, with the tag and the releases link', (tester) async {
      final opener = _Opener();
      await _pumpCheck(tester, _FakeChecker([_upToDate]), opener);

      expect(
        find.text('You have the latest version (main-pre.3).'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('releases-page-url')), findsOneWidget);
      expect(
        tester
            .widget<SelectableText>(find.byKey(const Key('releases-page-url')))
            .data,
        _releases,
      );

      await tester.tap(find.byKey(const Key('releases-page-link')));
      await tester.pumpAndSettle();
      expect(opener.opened, [_releases]);
    });

    testWidgets('Close ends the check', (tester) async {
      await _pumpCheck(tester, _FakeChecker([_upToDate]), _Opener());
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('update available', () {
    testWidgets('shows the release, its notes and the download link', (
      tester,
    ) async {
      await _pumpCheck(tester, _FakeChecker([_available()]), _Opener());

      expect(find.text('A new version is available'), findsOneWidget);
      expect(find.text('Main pre-release 3'), findsOneWidget);
      expect(
        find.textContaining('main-pre.3, published 2026-12-1'),
        findsOneWidget,
      );
      expect(find.text('Fixes the map.'), findsOneWidget);
      expect(find.textContaining('keeps your campaigns'), findsOneWidget);
      expect(
        tester
            .widget<SelectableText>(
              find.byKey(const Key('update-download-url')),
            )
            .data,
        _file,
      );
      expect(find.byKey(const Key('releases-page-link')), findsOneWidget);
      expect(find.byKey(const Key('update-database-warning')), findsNothing);
    });

    testWidgets('names the CPU type the APK is for', (tester) async {
      final update = UpdateAvailable(
        tag: 'main-pre.3',
        name: 'Main pre-release 3',
        publishedAt: null,
        notes: '',
        downloadUrl: _file,
        releaseUrl: '$_releases/tag/main-pre.3',
        abi: 'arm64-v8a',
      );
      await _pumpCheck(tester, _FakeChecker([update]), _Opener());
      expect(
        find.text('This download is for arm64 (64-bit ARM).'),
        findsOneWidget,
      );
    });

    testWidgets('says when no APK matches the device', (tester) async {
      await _pumpCheck(tester, _FakeChecker([_available()]), _Opener());
      expect(find.textContaining('could not match an APK'), findsOneWidget);
    });

    testWidgets('Download opens the platform file', (tester) async {
      final opener = _Opener();
      await _pumpCheck(tester, _FakeChecker([_available()]), opener);

      await tester.tap(find.byKey(const Key('update-download')));
      await tester.pumpAndSettle();

      expect(opener.opened, [_file]);
    });

    testWidgets('All releases on GitHub opens the releases page', (
      tester,
    ) async {
      final opener = _Opener();
      await _pumpCheck(tester, _FakeChecker([_available()]), opener);

      await tester.tap(find.byKey(const Key('releases-page-link')));
      await tester.pumpAndSettle();

      expect(opener.opened, [_releases]);
    });

    testWidgets('a link that cannot open is copied and said so', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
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
      await _pumpCheck(
        tester,
        _FakeChecker([_available()]),
        _Opener(succeeds: false),
      );

      await tester.tap(find.byKey(const Key('update-download')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.textContaining('The link could not be opened'),
        findsOneWidget,
      );
      expect(copied, _file);
    });

    testWidgets('a test build from another branch says so', (tester) async {
      final update = UpdateAvailable(
        tag: 'main-pre.3',
        name: 'Main pre-release 3',
        publishedAt: null,
        notes: '',
        downloadUrl: _file,
        releaseUrl: '$_releases/tag/main-pre.3',
        diverged: true,
      );
      await _pumpCheck(tester, _FakeChecker([update]), _Opener());

      expect(find.textContaining('newest version from main'), findsOneWidget);
      expect(find.byKey(const Key('update-notes')), findsNothing);
    });

    testWidgets('trims long release notes', (tester) async {
      final notes = List.generate(100, (i) => 'Change number $i.').join('\n');
      await _pumpCheck(
        tester,
        _FakeChecker([_available(notes: notes)]),
        _Opener(),
      );

      final shown = tester
          .widget<Text>(find.byKey(const Key('update-notes')))
          .data!;
      expect(shown.length, lessThan(notes.length));
      expect(shown, endsWith('…'));
    });
  });

  group('database upgrade', () {
    testWidgets('warns, links to the backup and hides the marker', (
      tester,
    ) async {
      var backedUp = 0;
      await _pumpCheck(
        tester,
        _FakeChecker([
          _available(
            notes: 'New places.\nDatabase upgrade: back up before installing.',
          ),
        ]),
        _Opener(),
        onBackUp: () => backedUp++,
      );

      expect(find.byKey(const Key('update-database-warning')), findsOneWidget);
      expect(find.text('New places.'), findsOneWidget);
      expect(find.textContaining('Database upgrade:'), findsNothing);

      await tester.tap(find.byKey(const Key('update-back-up')));
      expect(backedUp, 1);
    });

    test('only a line that starts with it counts', () {
      expect(
        notesMarkDatabaseUpgrade('Fixes.\n\nDATABASE UPGRADE: back up.'),
        isTrue,
      );
      expect(notesMarkDatabaseUpgrade('- Database upgrade: yes'), isTrue);
      expect(
        notesMarkDatabaseUpgrade('We say Database upgrade: in notes.'),
        isFalse,
      );
      expect(notesMarkDatabaseUpgrade('The database was tidied.'), isFalse);
    });
  });

  group('failed', () {
    testWidgets('shows the message, the releases link and Retry', (
      tester,
    ) async {
      final opener = _Opener();
      final checker = _FakeChecker([_failed, _upToDate]);
      await _pumpCheck(tester, checker, opener);

      expect(find.text('Could not reach GitHub.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('releases-page-link')));
      await tester.pumpAndSettle();
      expect(opener.opened, [_releases]);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(checker.calls, 2);
      expect(
        find.text('You have the latest version (main-pre.3).'),
        findsOneWidget,
      );
    });
  });

  group('while checking', () {
    testWidgets('shows progress, and Cancel drops the answer', (tester) async {
      final gate = Completer<void>();
      final checker = _FakeChecker([_available()], gate: gate);
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(
                checkForUpdates(
                  context,
                  checker: checker,
                  openLink: _Opener().call,
                ),
              ),
              child: const Text('Check'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Check'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Checking for updates'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      gate.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('large text and small screens', () {
    testWidgets('the update dialog scrolls instead of overflowing', (
      tester,
    ) async {
      await _pumpCheck(
        tester,
        _FakeChecker([
          _available(notes: List.generate(40, (i) => 'Line $i.').join('\n')),
        ]),
        _Opener(),
        textScale: 2,
        size: const Size(320, 568),
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('update-download')), findsOneWidget);
    });
  });

  group('where it is offered', () {
    Future<AppServices> pumpHome(
      WidgetTester tester,
      UpdateChecker checker,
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
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      return services;
    }

    testWidgets('Tools has Check for updates on a build that checks', (
      tester,
    ) async {
      await pumpHome(tester, _FakeChecker([_upToDate]));

      await tester.tap(
        find.widgetWithText(MenuItemButton, 'Check for updates'),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('You have the latest version (main-pre.3).'),
        findsOneWidget,
      );
    });

    testWidgets('Tools has no Check for updates on a development build', (
      tester,
    ) async {
      await pumpHome(tester, _FakeChecker([_upToDate], enabled: false));

      expect(
        find.widgetWithText(MenuItemButton, 'Check for updates'),
        findsNothing,
      );
    });

    testWidgets('the Credits page checks too', (tester) async {
      final opener = _Opener();
      await tester.pumpWidget(
        MaterialApp(
          home: CreditsPage(
            name: 'AzeRPG',
            version: 'Version 0.3.0, build aaaaaaa',
            legalese: '',
            openLink: opener.call,
            updateChecker: _FakeChecker([_upToDate]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('credits-check-for-updates')));
      await tester.pumpAndSettle();

      expect(
        find.text('You have the latest version (main-pre.3).'),
        findsOneWidget,
      );
    });

    testWidgets(
      'the Credits page of a development build has the releases link only',
      (tester) async {
        final opener = _Opener();
        await tester.pumpWidget(
          MaterialApp(
            home: CreditsPage(
              name: 'AzeRPG',
              version: 'Version 0.3.0 (development build)',
              legalese: '',
              openLink: opener.call,
              updateChecker: _FakeChecker([_upToDate], enabled: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('credits-check-for-updates')),
          findsNothing,
        );
        await tester.tap(find.byKey(const Key('releases-page-link')));
        await tester.pumpAndSettle();
        expect(opener.opened, [_releases]);
      },
    );
  });

  group('trimmedNotes', () {
    test('keeps short notes as they are', () {
      expect(trimmedNotes('  A fix.\r\n'), 'A fix.');
    });
  });
}
