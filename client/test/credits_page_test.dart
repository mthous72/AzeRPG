// Credits and licenses on the open book (#371, #340): every package in
// LicenseRegistry is listed, as Flutter's license page listed it, and each
// opens its licence text. No database is opened.
import 'dart:io';

import 'package:azerpg_client/screens/credits_page.dart';
import 'package:azerpg_client/services/bundled_licenses.dart';
import 'package:azerpg_client/services/updates/update_checker.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _page0 = Key('open-book-page-0');
const _page1 = Key('open-book-page-1');

const _legalese = 'Fonts and artwork: see their licenses below.';

String _bigParagraph(int i) => 'Big paragraph $i of the long licence.';

/// The fake licences: bundled ones, a shared entry and a long one.
void _addFakeLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks([
      'Spectral',
    ], 'SIL Open Font License, Version 1.1');
    yield const LicenseEntryWithLineBreaks([
      'AzeRPG artwork',
    ], 'The art is by the AzeRPG team.');
    yield const LicenseEntryWithLineBreaks(['alpha'], 'Alpha licence text.');
    yield const LicenseEntryWithLineBreaks([
      'beta',
      'alpha',
    ], 'Shared licence text.');
    yield const LicenseEntryWithLineBreaks(['Zeta'], 'Zeta licence text.');
    yield LicenseEntryWithLineBreaks([
      'big',
    ], [for (var i = 0; i < 400; i++) _bigParagraph(i)].join('\n\n'));
  });
}

/// Sizes the test view and pumps [home] in an app with the storybook theme.
Future<void> pumpBook(
  WidgetTester tester,
  Size size,
  Widget home, {
  double? textScale,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (textScale != null) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await tester.pumpWidget(MaterialApp(theme: storybookTheme(), home: home));
  await tester.pumpAndSettle();
}

const _credits = CreditsPage(
  name: 'AzeRPG',
  version: '1.2.3',
  legalese: _legalese,
);

Finder _onPage(Key page, Finder finder) =>
    find.descendant(of: find.byKey(page), matching: finder);

Finder _scrollableOf(Key page) => find
    .descendant(of: find.byKey(page), matching: find.byType(Scrollable))
    .first;

/// Opens the collapsed Packages section.
Future<void> _openPackages(WidgetTester tester) async {
  final header = find.byKey(const Key('credits-packages'));
  await tester.ensureVisible(header);
  await tester.tap(header);
  await tester.pumpAndSettle();
}

void main() {
  // Under flutter test the binding registers no licences, so the registry
  // holds only the fakes added here.
  setUp(() {
    LicenseRegistry.reset();
    _addFakeLicenses();
    addTearDown(LicenseRegistry.reset);
  });

  test('grouping: every package of every entry is listed once', () async {
    final entries = await LicenseRegistry.licenses.toList();
    final packages = licensesByPackage(entries);
    final names = [for (final (name, _) in packages) name];

    expect(names, [
      'alpha',
      'AzeRPG artwork',
      'beta',
      'big',
      'Spectral',
      'Zeta',
    ]);
    final byName = {for (final (name, list) in packages) name: list};
    expect(byName['alpha'], hasLength(2));
    expect(byName['beta'], hasLength(1));
    // No licence that the license page showed is lost.
    for (final entry in entries) {
      for (final package in entry.packages) {
        expect(byName[package], contains(same(entry)), reason: package);
      }
    }
  });

  group('book', () {
    testWidgets('spread: the app and bundled licences left, packages right', (
      tester,
    ) async {
      await pumpBook(tester, const Size(1280, 800), _credits);

      for (final finder in [
        find.text('AzeRPG'),
        find.text('1.2.3'),
        find.text(_legalese),
        find.byKey(const Key('credits-package-Spectral')),
        find.byKey(const Key('credits-package-AzeRPG artwork')),
      ]) {
        expect(_onPage(_page0, finder), findsOneWidget);
      }
      expect(_onPage(_page1, find.text('Packages')), findsOneWidget);
      // Collapsed by default: no package is listed until it is opened.
      expect(find.byKey(const Key('credits-package-alpha')), findsNothing);
      await _openPackages(tester);
      final alpha = _onPage(
        _page1,
        find.byKey(const Key('credits-package-alpha')),
      );
      expect(alpha, findsOneWidget);
      expect(
        find.descendant(of: alpha, matching: find.text('2 licenses')),
        findsOneWidget,
      );
      for (final name in ['beta', 'Zeta']) {
        expect(
          _onPage(_page1, find.byKey(Key('credits-package-$name'))),
          findsOneWidget,
        );
      }
      expect(find.byType(AppBar), findsNothing);
    });

    testWidgets('text: a package opens its licences and goes back', (
      tester,
    ) async {
      await pumpBook(tester, const Size(1280, 800), _credits);
      await _openPackages(tester);

      await tester.tap(find.byKey(const Key('credits-package-alpha')));
      await tester.pumpAndSettle();

      expect(find.byType(LicenseTextPage), findsOneWidget);
      expect(find.text('alpha'), findsOneWidget);
      expect(find.text('Alpha licence text.'), findsOneWidget);
      expect(find.text('Shared licence text.'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(LicenseTextPage), findsNothing);
      expect(find.byType(CreditsPage), findsOneWidget);
    });

    testWidgets('long: a long licence reaches its last paragraph', (
      tester,
    ) async {
      await pumpBook(tester, const Size(1280, 800), _credits);
      await _openPackages(tester);

      await tester.tap(find.byKey(const Key('credits-package-big')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text(_bigParagraph(399)),
        300,
        maxScrolls: 500,
        scrollable: _scrollableOf(_page1),
      );
      await tester.pumpAndSettle();
      expect(find.text(_bigParagraph(399)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('failure: a broken licence shows a message', (tester) async {
      // A collector that fails as registerBundledLicenses would if an asset
      // could not be read.
      LicenseRegistry.addLicense(() async* {
        throw StateError('broken licence');
      });
      await pumpBook(tester, const Size(1280, 800), _credits);

      expect(find.text('The licenses could not be loaded.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('phone: the credits fit one page at large text', (
      tester,
    ) async {
      await pumpBook(tester, const Size(412, 915), _credits, textScale: 2);

      expect(tester.takeException(), isNull);
      expect(find.byKey(_page1), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('credits-packages')),
        200,
        maxScrolls: 500,
        scrollable: _scrollableOf(_page0),
      );
      await _openPackages(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('credits-package-Zeta')),
        200,
        maxScrolls: 500,
        scrollable: _scrollableOf(_page0),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('the free provider catalog attribution shows (#443)', (
      tester,
    ) async {
      // The real entry, with its text read here: reading the asset bundle
      // does not finish under the widget test's fake clock.
      // bundled_licenses_test.dart checks the registration itself.
      final license = bundledLicenses.singleWhere(
        (license) => license.asset.startsWith('assets/providers/'),
      );
      expect(license.packages, [providerCatalogAttribution]);
      final text = File(license.asset).readAsStringSync();
      LicenseRegistry.addLicense(() async* {
        yield LicenseEntryWithLineBreaks(license.packages, text);
      });
      await pumpBook(tester, const Size(1280, 800), _credits);

      final entry = find.byKey(
        const Key('credits-package-$providerCatalogAttribution'),
      );
      await tester.scrollUntilVisible(
        entry,
        200,
        maxScrolls: 100,
        scrollable: _scrollableOf(_page0),
      );
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await tester.pumpAndSettle();

      expect(find.byType(LicenseTextPage), findsOneWidget);
      expect(
        find.textContaining(
          'https://github.com/RitOnchain/awesome-free-ai-apis',
        ),
        findsWidgets,
      );
      expect(find.textContaining('modified copy'), findsOneWidget);
    });

    testWidgets('the app\'s license notice and source link show (#662)', (
      tester,
    ) async {
      final opened = <Uri>[];
      await pumpBook(
        tester,
        const Size(1280, 800),
        CreditsPage(
          name: 'AzeRPG',
          version: '1.2.3',
          legalese: _legalese,
          openLink: (uri) async {
            opened.add(uri);
            return true;
          },
        ),
      );

      expect(_onPage(_page0, find.text(appLicenseNotice)), findsOneWidget);
      expect(appLicenseNotice, contains('GNU AGPL-3.0'));
      expect(
        appLicenseNotice,
        contains('Copyright (C) 2026 the AzeRPG authors'),
      );
      final link = _onPage(
        _page0,
        find.byKey(const Key('credits-source-link')),
      );
      expect(link, findsOneWidget);

      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse('https://github.com/mthous72/AzeRPG')]);
    });

    testWidgets('a build with no releases page has no link to it (#251)', (
      tester,
    ) async {
      for (final page in ['', 'https://example.com/releases']) {
        await pumpBook(
          tester,
          const Size(1280, 800),
          CreditsPage(
            key: ValueKey(page),
            name: 'AzeRPG',
            version: '1.2.3',
            legalese: _legalese,
            openLink: (_) async => true,
            updateChecker: UpdateChecker(releasesPage: page),
          ),
        );
        expect(
          find.byKey(const Key('releases-page-link')),
          page.isEmpty ? findsNothing : findsOneWidget,
        );
        // The AGPL's offer of the source stays.
        expect(find.byKey(const Key('credits-source-link')), findsOneWidget);
      }
    });

    testWidgets('a source link that cannot open is copied instead (#662)', (
      tester,
    ) async {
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
      await pumpBook(
        tester,
        const Size(1280, 800),
        CreditsPage(
          name: 'AzeRPG',
          version: '1.2.3',
          legalese: _legalese,
          openLink: (_) async => false,
        ),
      );

      await tester.tap(find.byKey(const Key('credits-source-link')));
      await tester.pumpAndSettle();

      expect(copied, appSourceUrl);
      expect(find.textContaining('It was copied'), findsOneWidget);
    });

    testWidgets('the support link opens the Ko-fi page', (tester) async {
      final opened = <Uri>[];
      await pumpBook(
        tester,
        const Size(1280, 800),
        CreditsPage(
          name: 'AzeRPG',
          version: '1.2.3',
          legalese: _legalese,
          openLink: (uri) async {
            opened.add(uri);
            return true;
          },
        ),
      );

      final link = _onPage(
        _page0,
        find.byKey(const Key('credits-support-link')),
      );
      expect(link, findsOneWidget);
      expect(find.textContaining('a gift unlocks nothing'), findsOneWidget);

      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse(supportUrl)]);
      expect(Uri.parse(supportUrl).host, 'ko-fi.com');
    });

    testWidgets('the app\'s own license is the first entry, in full (#662)', (
      tester,
    ) async {
      // The real entry, with its text read here, as the provider catalog
      // test above does.
      final license = bundledLicenses.first;
      final text = File(license.asset).readAsStringSync();
      LicenseRegistry.addLicense(() async* {
        yield LicenseEntryWithLineBreaks(license.packages, text);
      });
      await pumpBook(tester, const Size(1280, 800), _credits);

      final entry = _onPage(
        _page0,
        find.byKey(const Key('credits-package-AzeRPG')),
      );
      expect(entry, findsOneWidget);
      // Above the bundled fonts and art.
      for (final other in ['Spectral', 'AzeRPG artwork']) {
        expect(
          tester.getTopLeft(entry).dy,
          lessThan(
            tester.getTopLeft(find.byKey(Key('credits-package-$other'))).dy,
          ),
          reason: other,
        );
      }

      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(LicenseTextPage), findsOneWidget);
      expect(
        find.textContaining('GNU AFFERO GENERAL PUBLIC LICENSE'),
        findsWidgets,
      );
      final last = find.textContaining('<https://www.gnu.org/licenses/>.');
      await tester.scrollUntilVisible(
        last,
        300,
        maxScrolls: 500,
        scrollable: _scrollableOf(_page1),
      );
      await tester.pumpAndSettle();
      expect(last, findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('phone: a licence text fits one page at large text', (
      tester,
    ) async {
      final entries = licensesByPackage(
        await tester.runAsync(() => LicenseRegistry.licenses.toList()) ??
            const [],
      );
      final (name, alpha) = entries.firstWhere((p) => p.$1 == 'alpha');
      await pumpBook(
        tester,
        const Size(412, 915),
        LicenseTextPage(package: name, entries: alpha),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(_page1), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Shared licence text.'),
        200,
        maxScrolls: 500,
        scrollable: _scrollableOf(_page0),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
