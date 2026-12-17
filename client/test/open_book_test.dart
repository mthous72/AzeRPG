// The open-book page frame (#335): both layouts, large text, the chrome
// (heading, ribbon, actions), Esc and back, focus order and dialogs.
import 'dart:convert';

import 'package:azerpg_client/screens/crash_reports_page.dart';
import 'package:azerpg_client/services/crash/crash_reports.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

const _page0 = Key('open-book-page-0');
const _page1 = Key('open-book-page-1');

/// Sizes the test view and pumps [home] in an app.
Future<void> pumpBook(
  WidgetTester tester,
  Size size,
  Widget home, {
  ThemeData? theme,
  double? textScale,
  bool bare = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (textScale != null) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await tester.pumpWidget(
    bare
        ? MaterialApp(home: home)
        : MaterialApp(theme: theme ?? storybookTheme(), home: home),
  );
  await tester.pumpAndSettle();
}

/// The geometry the book uses at [size] (no safe-area padding in tests).
BookGeometry geometryAt(Size size, {bool hasChrome = false}) =>
    BookGeometry.of(Offset.zero & size, hasChrome: hasChrome);

/// Whether [inner] lies wholly inside [outer] (to a hundredth of a pixel).
bool _within(Rect inner, Rect outer) =>
    inner.left >= outer.left - 0.01 &&
    inner.top >= outer.top - 0.01 &&
    inner.right <= outer.right + 0.01 &&
    inner.bottom <= outer.bottom + 0.01;

List<Widget> _paragraphs(int count) => [
  for (var index = 0; index < count; index++)
    Text(
      'Paragraph $index. The road bends north past the old mill, '
      'where the river runs fast and cold under a sky of slate.',
    ),
];

void main() {
  group('layout', () {
    testWidgets('a wide window shows a two-page spread', (tester) async {
      const size = Size(1280, 720);
      late BuildContext pageContext;
      await pumpBook(
        tester,
        size,
        OpenBook.pages(
          title: 'Spread',
          left: [
            Builder(
              builder: (context) {
                pageContext = context;
                return const Text('Left');
              },
            ),
          ],
          right: const [Text('Right')],
        ),
      );

      expect(find.byKey(_page0), findsOneWidget);
      expect(find.byKey(_page1), findsOneWidget);
      expect(OpenBook.layoutOf(pageContext), BookLayout.spread);
      final geometry = geometryAt(size);
      final left = tester.getRect(find.text('Left'));
      final right = tester.getRect(find.text('Right'));
      expect(_within(left, geometry.text[0]), isTrue, reason: '$left');
      expect(_within(right, geometry.text[1]), isTrue, reason: '$right');
      expect(left.overlaps(geometry.spine), isFalse);
      expect(right.overlaps(geometry.spine), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a phone shows one page', (tester) async {
      const size = Size(412, 915);
      late BuildContext pageContext;
      await pumpBook(
        tester,
        size,
        OpenBook.pages(
          title: 'Single',
          left: [
            Builder(
              builder: (context) {
                pageContext = context;
                return const Text('Left');
              },
            ),
          ],
          right: const [Text('Right')],
        ),
      );

      expect(find.byKey(_page0), findsOneWidget);
      expect(find.byKey(_page1), findsNothing);
      expect(OpenBook.layoutOf(pageContext), BookLayout.single);
      final left = tester.getRect(find.text('Left'));
      final right = tester.getRect(find.text('Right'));
      expect(right.top, greaterThanOrEqualTo(left.bottom));
      final text = geometryAt(size).text.single;
      expect(_within(left, text), isTrue, reason: '$left');
      expect(_within(right, text), isTrue, reason: '$right');
    });

    testWidgets('a flow splits its children across the spread', (tester) async {
      await pumpBook(
        tester,
        const Size(1280, 720),
        OpenBook.flow(
          title: 'Flow',
          children: [
            for (var index = 0; index < 6; index++) Text('Item $index'),
          ],
        ),
      );

      for (var index = 0; index < 6; index++) {
        expect(
          find.descendant(
            of: find.byKey(index < 3 ? _page0 : _page1),
            matching: find.text('Item $index'),
          ),
          findsOneWidget,
          reason: 'Item $index',
        );
      }
    });

    group('a canvas page', () {
      const canvasKey = Key('canvas');
      Widget canvasBook({List<Widget>? left}) => OpenBook.canvas(
        title: 'Canvas',
        left: left ?? const [Text('Notes')],
        canvas: const ColoredBox(key: canvasKey, color: Color(0xFF00FF00)),
      );

      testWidgets('fills the right page of a spread, outside any scroll view', (
        tester,
      ) async {
        const size = Size(1280, 720);
        await pumpBook(tester, size, canvasBook());

        expect(
          find.descendant(
            of: find.byKey(_page1),
            matching: find.byKey(canvasKey),
          ),
          findsOneWidget,
        );
        expect(
          find.ancestor(
            of: find.byKey(canvasKey),
            matching: find.byType(Scrollable),
          ),
          findsNothing,
        );
        expect(
          find.descendant(of: find.byKey(_page0), matching: find.text('Notes')),
          findsOneWidget,
        );
        expect(
          tester.getRect(find.text('Notes')).top,
          greaterThan(tester.getRect(find.text('Canvas')).bottom),
        );
        final canvas = tester.getRect(find.byKey(canvasKey));
        expect(
          _within(canvas, geometryAt(size).text[1]),
          isTrue,
          reason: '$canvas',
        );
      });

      testWidgets('sits under the heading and notes on a phone', (
        tester,
      ) async {
        const size = Size(412, 915);
        await pumpBook(tester, size, canvasBook());

        expect(find.byKey(_page1), findsNothing);
        final heading = tester.getRect(find.text('Canvas'));
        final notes = tester.getRect(find.text('Notes'));
        final canvas = tester.getRect(find.byKey(canvasKey));
        expect(notes.top, greaterThanOrEqualTo(heading.bottom));
        expect(canvas.top, greaterThanOrEqualTo(notes.bottom));
        expect(
          find.ancestor(
            of: find.byKey(canvasKey),
            matching: find.byType(Scrollable),
          ),
          findsNothing,
        );
        final page = tester.getRect(find.byKey(_page0));
        expect(canvas.height, greaterThanOrEqualTo(page.height * 0.55));
      });

      testWidgets('tall notes scroll and the canvas keeps its share', (
        tester,
      ) async {
        const size = Size(412, 915);
        await pumpBook(tester, size, canvasBook(left: _paragraphs(30)));

        final page = tester.getRect(find.byKey(_page0));
        final canvas = tester.getRect(find.byKey(canvasKey));
        expect(canvas.height, greaterThanOrEqualTo(page.height * 0.55));
        expect(find.textContaining('Paragraph 29.'), findsNothing);
        await tester.scrollUntilVisible(
          find.textContaining('Paragraph 29.'),
          200,
          scrollable: find
              .descendant(
                of: find.byKey(_page0),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.textContaining('Paragraph 29.'), findsOneWidget);
        expect(tester.getRect(find.byKey(canvasKey)), canvas);
      });

      testWidgets('the title is still a header that names the route', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpBook(tester, const Size(412, 915), canvasBook());
        expect(
          tester.getSemantics(find.text('Canvas')),
          isSemantics(label: 'Canvas', isHeader: true, namesRoute: true),
        );
        semantics.dispose();
      });

      testWidgets('a tiny window does not throw', (tester) async {
        await pumpBook(
          tester,
          const Size(320, 200),
          canvasBook(left: _paragraphs(5)),
        );
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('a flow splits where it is told', (tester) async {
      await pumpBook(
        tester,
        const Size(1280, 720),
        OpenBook.flow(
          title: 'Flow',
          splitAt: 1,
          children: const [Text('First'), Text('Second'), Text('Third')],
        ),
      );

      expect(
        find.descendant(of: find.byKey(_page0), matching: find.text('First')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byKey(_page1), matching: find.text('Second')),
        findsOneWidget,
      );
    });

    for (final size in const [Size(360, 640), Size(640, 360), Size(800, 400)]) {
      testWidgets('large text scrolls inside a fixed frame at '
          '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await pumpBook(
          tester,
          size,
          OpenBook.flow(title: 'Large text', children: _paragraphs(30)),
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        final book = tester.getRect(find.byType(OpenBook));
        final spine = tester.getRect(find.byKey(const Key('open-book-spine')));

        final last = size.width >= BookGeometry.spreadWidth ? _page1 : _page0;
        await tester.scrollUntilVisible(
          find.text(_lastParagraph),
          200,
          maxScrolls: 500,
          scrollable: find
              .descendant(
                of: find.byKey(last),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text(_lastParagraph), findsOneWidget);
        expect(tester.getRect(find.byType(OpenBook)), book);
        expect(tester.getRect(find.byKey(const Key('open-book-spine'))), spine);
      });
    }

    testWidgets('a tiny window does not throw', (tester) async {
      await pumpBook(
        tester,
        const Size(320, 200),
        OpenBook.flow(title: 'Tiny', children: _paragraphs(5)),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('candlelight tints the frame; daylight does not', (
      tester,
    ) async {
      Widget book() => OpenBook.flow(title: 'Tint', children: _paragraphs(2));

      await pumpBook(
        tester,
        const Size(1280, 720),
        book(),
        theme: candlelightTheme(),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(ColorFiltered), findsOneWidget);

      await pumpBook(tester, const Size(1280, 720), book());
      expect(tester.takeException(), isNull);
      expect(find.byType(ColorFiltered), findsNothing);
    });

    testWidgets('a bare app without the storybook theme works', (tester) async {
      await pumpBook(
        tester,
        const Size(800, 600),
        OpenBook.flow(title: 'Bare', children: _paragraphs(3)),
        bare: true,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(ColorFiltered), findsNothing);
    });

    testWidgets('page content can show a snack bar', (tester) async {
      await pumpBook(
        tester,
        const Size(412, 915),
        OpenBook.pages(
          title: 'Snack',
          left: [
            Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('Saved.'))),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      );

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Saved.'), findsOneWidget);
    });
  });

  group('chrome', () {
    /// Pumps a home route with an Open button that pushes [book].
    Future<void> pushBook(
      WidgetTester tester,
      Widget book, {
      Size size = const Size(1280, 720),
      bool fullscreenDialog = false,
    }) async {
      await pumpBook(
        tester,
        size,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  fullscreenDialog: fullscreenDialog,
                  builder: (_) => book,
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(OpenBook), findsOneWidget);
    }

    Widget book({List<Widget> left = const [Text('Body')]}) =>
        OpenBook.pages(title: 'Title', left: left);

    Future<void> escape(WidgetTester tester) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }

    testWidgets('the title is the page heading', (tester) async {
      final semantics = tester.ensureSemantics();
      await pushBook(tester, book());

      expect(find.text('Title'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Title')),
        isSemantics(label: 'Title', isHeader: true, namesRoute: true),
      );
      semantics.dispose();
    });

    testWidgets('the home route has no ribbon', (tester) async {
      await pumpBook(tester, const Size(1280, 720), book());
      expect(find.byTooltip('Back'), findsNothing);

      await escape(tester);
      expect(find.byType(OpenBook), findsOneWidget);
    });

    testWidgets('the ribbon goes back', (tester) async {
      await pushBook(tester, book());
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(OpenBook), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('a full-screen dialog route closes', (tester) async {
      await pushBook(tester, book(), fullscreenDialog: true);
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
    });

    testWidgets('Esc goes back', (tester) async {
      await pushBook(tester, book());

      await escape(tester);
      expect(find.byType(OpenBook), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('Esc closes only a dialog over the book', (tester) async {
      await pushBook(
        tester,
        book(
          left: [
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const AlertDialog(title: Text('A dialog')),
                ),
                child: const Text('Ask'),
              ),
            ),
          ],
        ),
      );
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();
      expect(find.text('A dialog'), findsOneWidget);

      await escape(tester);
      expect(find.text('A dialog'), findsNothing);
      expect(find.byType(OpenBook), findsOneWidget);
    });

    testWidgets('PopScope guards the ribbon and Esc', (tester) async {
      var blocked = 0;
      await pushBook(
        tester,
        PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) blocked++;
          },
          child: book(),
        ),
      );

      await escape(tester);
      expect(blocked, 1);
      expect(find.byType(OpenBook), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(blocked, 2);
      expect(find.byType(OpenBook), findsOneWidget);
    });

    testWidgets('the first Esc leaves a text field, the second the page', (
      tester,
    ) async {
      const field = Key('field');
      await pushBook(tester, book(left: const [TextField(key: field)]));
      FocusNode focusOf() => tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(field),
              matching: find.byType(EditableText),
            ),
          )
          .focusNode;

      await tester.tap(find.byKey(field));
      await tester.pumpAndSettle();
      expect(focusOf().hasFocus, isTrue);

      await escape(tester);
      expect(focusOf().hasFocus, isFalse);
      expect(find.byType(OpenBook), findsOneWidget);

      await escape(tester);
      expect(find.byType(OpenBook), findsNothing);
    });

    testWidgets('Android back goes back', (tester) async {
      await pushBook(tester, book());

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(OpenBook), findsNothing);
    });

    for (final size in const [Size(1280, 720), Size(412, 915)]) {
      testWidgets('actions sit in the last page strip at '
          '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await pumpBook(
          tester,
          size,
          OpenBook.pages(
            title: 'Title',
            left: const [Text('Left')],
            right: const [Text('Right')],
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: () {},
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        );

        final geometry = geometryAt(size, hasChrome: true);
        final page = geometry.pages.last;
        final strip = Rect.fromLTWH(
          page.left,
          page.top,
          page.width,
          BookGeometry.chromeHeight,
        );
        final refresh = tester.getRect(find.byTooltip('Refresh'));
        expect(_within(refresh, strip), isTrue, reason: '$refresh in $strip');
        expect(refresh.center.dx, greaterThan(page.center.dx));
        expect(geometry.pages, hasLength(size.width >= 720 ? 2 : 1));
      });
    }

    testWidgets('Tab finishes the left page before the right', (tester) async {
      const keys = [Key('a'), Key('b'), Key('c'), Key('d')];
      await pumpBook(
        tester,
        const Size(1280, 720),
        OpenBook.pages(
          title: 'Title',
          left: [
            TextField(key: keys[0]),
            const SizedBox(height: 200),
            TextField(key: keys[1]),
          ],
          right: [
            TextField(key: keys[2]),
            TextField(key: keys[3]),
          ],
        ),
      );
      bool focused(Key key) => tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(key),
              matching: find.byType(EditableText),
            ),
          )
          .focusNode
          .hasFocus;

      await tester.tap(find.byKey(keys[0]));
      await tester.pumpAndSettle();
      final visited = [
        for (final key in keys)
          if (focused(key)) key,
      ];
      for (var step = 0; step < 3; step++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        visited.addAll([
          for (final key in keys)
            if (focused(key)) key,
        ]);
      }
      expect(visited, keys);
    });

    testWidgets('a dialog over the book is a parchment slip', (tester) async {
      final theme = storybookTheme();
      await pumpBook(
        tester,
        const Size(1280, 720),
        OpenBook.pages(
          title: 'Title',
          left: [
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const AlertDialog(title: Text('A dialog')),
                ),
                child: const Text('Ask'),
              ),
            ),
          ],
        ),
        theme: theme,
      );
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();

      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.shape, theme.dialogTheme.shape);
      expect(material.color, theme.colorScheme.surfaceContainerLow);
    });
  });

  group('footer', () {
    const footer = Key('open-book-footer');

    Finder scrollableOf(Key page) => find
        .descendant(of: find.byKey(page), matching: find.byType(Scrollable))
        .first;

    testWidgets('sits under the last page of a spread', (tester) async {
      const size = Size(1280, 720);
      await pumpBook(
        tester,
        size,
        OpenBook.pages(
          title: 'Footer',
          left: const [Text('Left')],
          right: const [Text('Right')],
          footer: const Text('Status'),
        ),
      );

      final page = geometryAt(size).pages[1];
      final strip = tester.getRect(find.byKey(footer));
      expect(strip.left, greaterThanOrEqualTo(page.left - 0.01));
      expect(strip.right, lessThanOrEqualTo(page.right + 0.01));
      expect(
        strip.top,
        greaterThanOrEqualTo(tester.getRect(find.byKey(_page1)).bottom - 0.01),
      );
      for (final key in const [_page0, _page1]) {
        expect(
          find.descendant(of: find.byKey(key), matching: find.text('Status')),
          findsNothing,
        );
      }
      expect(
        find.descendant(of: find.byKey(footer), matching: find.text('Status')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sits under the only page of a phone', (tester) async {
      await pumpBook(
        tester,
        const Size(412, 915),
        OpenBook.pages(
          title: 'Footer',
          left: const [Text('Left')],
          right: const [Text('Right')],
          footer: const Text('Status'),
        ),
      );

      expect(find.byKey(_page1), findsNothing);
      expect(
        tester.getRect(find.byKey(footer)).top,
        greaterThanOrEqualTo(tester.getRect(find.byKey(_page0)).bottom - 0.01),
      );
    });

    testWidgets('stays put while the page scrolls', (tester) async {
      await pumpBook(
        tester,
        const Size(1280, 720),
        OpenBook.pages(
          title: 'Footer',
          left: const [Text('Left')],
          right: _paragraphs(60),
          footer: const Text('Status'),
        ),
      );

      final before = tester.getRect(find.text('Status'));
      await tester.drag(find.byKey(_page1), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(scrollableOf(_page1)).position.pixels,
        greaterThan(0),
      );
      expect(tester.getRect(find.text('Status')), before);
    });

    testWidgets('appearing keeps the page scroll position', (tester) async {
      late StateSetter setHost;
      var showFooter = false;
      await pumpBook(
        tester,
        const Size(1280, 720),
        StatefulBuilder(
          builder: (context, setState) {
            setHost = setState;
            return OpenBook.pages(
              title: 'Footer',
              left: const [Text('Left')],
              right: _paragraphs(60),
              footer: showFooter ? const Text('Status') : null,
            );
          },
        ),
      );

      await tester.drag(find.byKey(_page1), const Offset(0, -400));
      await tester.pumpAndSettle();
      final pixels = tester
          .state<ScrollableState>(scrollableOf(_page1))
          .position
          .pixels;
      expect(pixels, greaterThan(0));

      setHost(() => showFooter = true);
      await tester.pumpAndSettle();
      expect(find.byKey(footer), findsOneWidget);
      expect(
        tester.state<ScrollableState>(scrollableOf(_page1)).position.pixels,
        pixels,
      );
    });

    testWidgets('is absent by default and the pages are unchanged', (
      tester,
    ) async {
      const size = Size(1280, 720);
      await pumpBook(
        tester,
        size,
        OpenBook.pages(
          title: 'Footer',
          left: const [Text('Left')],
          right: const [Text('Right')],
        ),
      );

      expect(find.byKey(footer), findsNothing);
      final geometry = geometryAt(size);
      expect(
        tester.getRect(find.byKey(_page1)).bottom,
        moreOrLessEquals(geometry.pages[1].bottom),
      );
      expect(
        tester.getRect(find.byKey(_page0)).bottom,
        moreOrLessEquals(geometry.pages[0].bottom),
      );
    });

    testWidgets('a flow shows it', (tester) async {
      await pumpBook(
        tester,
        const Size(1280, 720),
        OpenBook.flow(
          title: 'Flow',
          footer: const Text('Status'),
          children: _paragraphs(4),
        ),
      );

      expect(
        find.descendant(of: find.byKey(footer), matching: find.text('Status')),
        findsOneWidget,
      );
    });

    testWidgets('is capped and scrolls at large text', (tester) async {
      const size = Size(360, 640);
      await pumpBook(
        tester,
        size,
        OpenBook.pages(
          title: 'Footer',
          left: _paragraphs(3),
          footer: Column(children: _paragraphs(10)),
        ),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      final page = geometryAt(size).pages.single;
      final scroller = find
          .descendant(of: find.byKey(footer), matching: find.byType(Scrollable))
          .first;
      expect(
        tester.getRect(scroller).height,
        lessThanOrEqualTo(page.height / 3 + 0.01),
      );
      final position = tester.state<ScrollableState>(scroller).position;
      expect(position.maxScrollExtent, greaterThan(0));
      await tester.drag(scroller, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
    });
  });

  group('pilot', () {
    testWidgets('crash reports fit a phone at large text', (tester) async {
      final storage = MemoryStorage();
      storage.values[CrashReportStore.key] = jsonEncode([
        for (var index = 0; index < 20; index++)
          CrashReport.of(
            StateError('error $index'),
            StackTrace.fromString(
              '#0 main (main.dart:$index:1)\n#1 run (run.dart:2:1)',
            ),
            kind: CrashKind.flutter,
            time: DateTime.utc(2026, 12, 9, 10, index),
          ).toJson(),
      ]);
      final store = CrashReportStore(SecureStorageCacheStore(storage));

      await pumpBook(
        tester,
        const Size(412, 915),
        CrashReportsPage(store: store),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Crash reports'), findsOneWidget);
      expect(find.byKey(const Key('crash-reports-clear')), findsOneWidget);
      expect(find.byKey(_page1), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('crash-report-19')),
        200,
        maxScrolls: 500,
        scrollable: find
            .descendant(
              of: find.byKey(_page0),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
  group('a canvas list with a footer (#746)', () {
    const listKey = Key('self-scrolling-list');
    const footer = Key('open-book-footer');
    const margin = StorybookSpacing.page;

    Widget listBook(
      ScrollController controller, {
      List<Widget> left = const [],
    }) => OpenBook.canvas(
      title: 'Play',
      left: left,
      canvas: _SelfScrollingList(key: listKey, controller: controller),
      footer: const Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(hintText: 'What do you do?'),
            ),
          ),
          IconButton(tooltip: 'Send', onPressed: null, icon: Icon(Icons.send)),
        ],
      ),
    );

    for (final size in const [Size(1280, 720), Size(412, 915)]) {
      for (final textScale in const [1.0, 2.0]) {
        final spread = size.width >= BookGeometry.spreadWidth;
        final name =
            '${spread ? 'a spread' : 'one page'} at text scale $textScale';

        testWidgets('the list fills the last page above the footer, $name', (
          tester,
        ) async {
          final controller = ScrollController();
          addTearDown(controller.dispose);
          await pumpBook(
            tester,
            size,
            listBook(
              controller,
              left: spread ? const [Text('Notes')] : const [],
            ),
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          final page = geometryAt(size).pages.last;
          final list = tester.getRect(find.byKey(listKey));
          final strip = tester.getRect(find.byKey(footer));
          // The list takes the page less its margins and the footer.
          expect(list.left, moreOrLessEquals(page.left + margin));
          expect(list.right, moreOrLessEquals(page.right - margin));
          // In a spread the heading is on the first page; on one page it
          // sits above the list.
          if (spread) {
            expect(list.top, moreOrLessEquals(page.top + margin));
          } else {
            expect(
              list.top,
              greaterThanOrEqualTo(tester.getRect(find.text('Play')).bottom),
            );
          }
          expect(list.bottom, moreOrLessEquals(strip.top - margin));
          // The footer is pinned to the bottom of the last page.
          expect(strip.bottom, moreOrLessEquals(page.bottom));
          expect(_within(strip, page), isTrue, reason: '$strip');
          expect(
            find.descendant(
              of: find.byKey(footer),
              matching: find.byType(TextField),
            ),
            findsOneWidget,
          );
          // The frame adds no scroll around the list: its own is the only one.
          expect(
            find.ancestor(
              of: find.byKey(listKey),
              matching: find.byType(Scrollable),
            ),
            findsNothing,
          );
          expect(controller.hasClients, isTrue);
        });
      }
    }

    testWidgets('on one page, notes sit above the list and the footer below', (
      tester,
    ) async {
      const size = Size(412, 915);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await pumpBook(
        tester,
        size,
        listBook(controller, left: const [Text('Notes')]),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      final notes = tester.getRect(find.text('Notes'));
      final list = tester.getRect(find.byKey(listKey));
      final strip = tester.getRect(find.byKey(footer));
      expect(list.top, greaterThanOrEqualTo(notes.bottom));
      expect(list.bottom, moreOrLessEquals(strip.top - margin));
      expect(
        strip.bottom,
        moreOrLessEquals(geometryAt(size).pages.last.bottom),
      );
    });

    testWidgets('the list scrolls with its own controller; the footer stays', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await pumpBook(tester, const Size(1280, 720), listBook(controller));

      final before = tester.getRect(find.byKey(footer));
      // Follows the newest item, as the play screen does (#533).
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(0));
      expect(find.text('Line 199'), findsOneWidget);
      expect(tester.getRect(find.byKey(footer)), before);

      await tester.drag(find.byKey(listKey), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(controller.offset, lessThan(controller.position.maxScrollExtent));
      expect(tester.getRect(find.byKey(footer)), before);
    });

    testWidgets('a canvas without a footer still fills its page', (
      tester,
    ) async {
      const size = Size(1280, 720);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await pumpBook(
        tester,
        size,
        OpenBook.canvas(
          title: 'Play',
          canvas: _SelfScrollingList(key: listKey, controller: controller),
        ),
      );

      expect(find.byKey(footer), findsNothing);
      final page = geometryAt(size).pages.last;
      expect(
        tester.getRect(find.byKey(listKey)).bottom,
        moreOrLessEquals(page.bottom - margin),
      );
    });
  });
  group('canvas options for the play screen (#747)', () {
    const canvasKey = Key('canvas');
    const leftKey = Key('left-canvas');
    const canvas = ColoredBox(key: canvasKey, color: Color(0xFF00FF00));

    testWidgets('actionsBuilder gets the strip width; in a spread it spans '
        'both pages', (tester) async {
      const size = Size(1280, 720);
      double? given;
      await pumpBook(
        tester,
        size,
        OpenBook.canvas(
          title: 'Play',
          canvas: canvas,
          actionsBuilder: (context, width) {
            given = width;
            return [
              IconButton(
                tooltip: 'Recap',
                onPressed: () {},
                icon: const Icon(Icons.history),
              ),
            ];
          },
        ),
      );

      final geometry = geometryAt(size, hasChrome: true);
      // From the first page's left edge to the last page's right edge,
      // less the strip's padding.
      expect(
        given,
        moreOrLessEquals(
          geometry.pages.last.right -
              geometry.pages.first.left -
              2 * StorybookSpacing.small,
        ),
      );
      final recap = tester.getRect(find.byTooltip('Recap'));
      expect(recap.right, lessThanOrEqualTo(geometry.pages.last.right));
      expect(recap.left, greaterThanOrEqualTo(geometry.pages.last.left));
    });

    testWidgets(
      'leftCanvas fills the first page of a spread under the heading',
      (tester) async {
        await pumpBook(
          tester,
          const Size(1280, 720),
          const OpenBook.canvas(
            title: 'Play',
            left: [Text('Notes')],
            canvas: canvas,
            leftCanvas: ColoredBox(key: leftKey, color: Color(0xFF0000FF)),
          ),
        );

        final left = tester.getRect(find.byKey(leftKey));
        expect(
          find.descendant(
            of: find.byKey(_page0),
            matching: find.byKey(leftKey),
          ),
          findsOneWidget,
        );
        expect(
          left.top,
          greaterThanOrEqualTo(tester.getRect(find.text('Notes')).bottom),
        );
        expect(left.height, greaterThan(300));
        expect(
          find.ancestor(
            of: find.byKey(leftKey),
            matching: find.byType(Scrollable),
          ),
          findsNothing,
        );
      },
    );

    testWidgets('leftCanvas is not shown on one page', (tester) async {
      await pumpBook(
        tester,
        const Size(412, 915),
        const OpenBook.canvas(
          title: 'Play',
          canvas: canvas,
          leftCanvas: ColoredBox(key: leftKey, color: Color(0xFF0000FF)),
        ),
      );

      expect(find.byKey(leftKey), findsNothing);
      expect(find.byKey(canvasKey), findsOneWidget);
    });
  });
}

const _lastParagraph =
    'Paragraph 29. The road bends north past the old mill, '
    'where the river runs fast and cold under a sky of slate.';

/// A list that scrolls itself with [controller], lazily built, as the play
/// transcript does (#746).
class _SelfScrollingList extends StatelessWidget {
  const _SelfScrollingList({required this.controller, super.key});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) => ListView.builder(
    controller: controller,
    primary: false,
    itemCount: 200,
    itemBuilder: (context, index) => Text('Line $index'),
  );
}
