// Moving between screens like handling a book (#338): opening from the main
// menu, turning pages between book screens, closing on the way back, back
// part way through, reduced motion, and one turn from creation to play.
import 'package:azerpg_client/theme/book_transitions.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _cover = Key('book-cover');

/// A book screen titled [title], with a counter that keeps its state.
class _Screen extends StatefulWidget {
  const _Screen(this.title);

  final String title;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => OpenBook.pages(
    title: widget.title,
    left: [
      TextButton(
        onPressed: () => setState(() => taps++),
        child: Text('${widget.title} taps $taps'),
      ),
    ],
  );
}

/// The app with a menu at the root. Returns its navigator.
Future<NavigatorState> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(412, 915),
  bool reducedMotion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      theme: storybookTheme(),
      navigatorKey: navigator,
      navigatorObservers: [BookRouteObserver()],
      builder: reducedMotion
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            )
          : null,
      home: const Scaffold(body: Text('Menu')),
    ),
  );
  return navigator.currentState!;
}

Route<void> _route(String title) =>
    MaterialPageRoute<void>(builder: (_) => _Screen(title));

/// Half way through a transition.
const _half = Duration(milliseconds: 210);

void main() {
  test('both themes use the book transitions on every platform', () {
    for (final theme in [storybookTheme(), candlelightTheme()]) {
      for (final platform in TargetPlatform.values) {
        expect(
          theme.pageTransitionsTheme.builders[platform],
          isA<BookPageTransitionsBuilder>(),
        );
      }
    }
    expect(
      BookPageTransitionsBuilder.duration.inMilliseconds,
      inInclusiveRange(300, 450),
    );
  });

  testWidgets('a screen opened from the menu opens the book', (tester) async {
    final navigator = await _pumpApp(tester);
    final route = _route('First');
    navigator.push(route);
    await tester.pump();
    await tester.pump(_half);
    expect(find.byKey(_cover), findsOneWidget);
    expect(
      BookPageTransitionsBuilder.transitionOf(
        route as PageRoute,
        tester.element(find.text('First').first),
      ),
      BookTransition.open,
    );

    await tester.pumpAndSettle();
    expect(find.byKey(_cover), findsNothing);
    expect(find.text('First'), findsWidgets);
  });

  testWidgets('a screen opened from a book screen turns the page', (
    tester,
  ) async {
    final navigator = await _pumpApp(tester);
    navigator.push(_route('First'));
    await tester.pumpAndSettle();
    final second = _route('Second');
    navigator.push(second);
    await tester.pump();
    await tester.pump(_half);
    // No cover: the old page lifts instead.
    expect(find.byKey(_cover), findsNothing);
    expect(
      BookPageTransitionsBuilder.transitionOf(
        second as PageRoute,
        tester.element(find.text('Second').first),
      ),
      BookTransition.turn,
    );
    // The lifting page takes no taps.
    expect(
      find.ancestor(
        of: find.text('First taps 0'),
        matching: find.byWidgetPredicate(
          (widget) => widget is IgnorePointer && widget.ignoring,
        ),
      ),
      findsWidgets,
    );
    await tester.pumpAndSettle();
    expect(find.text('Second taps 0'), findsOneWidget);
  });

  testWidgets('going back to the menu closes the book', (tester) async {
    final navigator = await _pumpApp(tester, size: const Size(1280, 720));
    navigator.push(_route('First'));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pump();
    await tester.pump(_half);
    expect(find.byKey(_cover), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Menu'), findsOneWidget);
    expect(find.byKey(_cover), findsNothing);
  });

  testWidgets('back part way through a turn turns the page back', (
    tester,
  ) async {
    final navigator = await _pumpApp(tester);
    navigator.push(_route('First'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('First taps 0'));
    await tester.pump();

    navigator.push(_route('Second'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    navigator.pop();
    await tester.pump();
    // Reversing from where it was: done well before a full transition.
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(find.text('Second taps 0'), findsNothing);
    // The first page kept its state and takes taps again.
    expect(find.text('First taps 1'), findsOneWidget);
    await tester.tap(find.text('First taps 1'));
    await tester.pump();
    expect(find.text('First taps 2'), findsOneWidget);
  });

  testWidgets('reduced motion cross-fades instead', (tester) async {
    final navigator = await _pumpApp(tester, reducedMotion: true);
    navigator.push(_route('First'));
    await tester.pump();
    await tester.pump(_half);
    expect(find.byKey(_cover), findsNothing);
    expect(
      find.ancestor(
        of: find.text('First taps 0'),
        matching: find.byType(FadeTransition),
      ),
      findsWidgets,
    );
    await tester.pumpAndSettle();

    navigator.push(_route('Second'));
    await tester.pump();
    await tester.pump(_half);
    // Nothing lifts.
    expect(
      find.ancestor(
        of: find.text('First taps 0'),
        matching: find.byWidgetPredicate(
          (widget) => widget is IgnorePointer && widget.ignoring,
        ),
      ),
      findsNothing,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('a screen that replaces the first book screen turns in, '
      'then closes the book on the way back', (tester) async {
    final navigator = await _pumpApp(tester);
    navigator.push(_route('Creation'));
    await tester.pumpAndSettle();

    final play = _route('Play');
    navigator.pushReplacement(play);
    await tester.pump();
    await tester.pump(_half);
    expect(find.byKey(_cover), findsNothing, reason: 'one page turn');
    await tester.pumpAndSettle();
    expect(find.text('Creation taps 0'), findsNothing);
    expect(
      BookPageTransitionsBuilder.transitionOf(
        play as PageRoute,
        tester.element(find.text('Play').first),
      ),
      BookTransition.open,
    );

    navigator.pop();
    await tester.pump();
    await tester.pump(_half);
    expect(find.byKey(_cover), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Menu'), findsOneWidget);
  });

  test('the observer keeps the route order through push, replace and pop', () {
    final observer = BookRouteObserver();
    final menu = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    final first = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    final second = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    final third = MaterialPageRoute<void>(builder: (_) => const SizedBox());
    observer
      ..didPush(menu, null)
      ..didPush(first, menu)
      ..didPush(second, first);
    expect(observer.below(second), first);
    expect(observer.above(first), second);
    expect(observer.below(menu), isNull);

    observer.didReplace(newRoute: third, oldRoute: second);
    expect(observer.below(third), first);
    observer.didRemove(first, menu);
    expect(observer.below(third), menu);
    observer.didPop(third, menu);
    expect(observer.above(menu), isNull);
  });
}
