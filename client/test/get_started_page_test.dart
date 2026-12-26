import 'package:azerpg_client/screens/get_started_page.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required Future<GetStartedState> Function() load,
    Future<void> Function()? onConnect,
    VoidCallback? onExplore,
    VoidCallback? onOwnCard,
    Future<bool> Function()? onRestore,
    Size size = const Size(1280, 800),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: GetStartedPage(
          load: load,
          onConnect: onConnect ?? () async {},
          onStarterQuests: () {},
          onOwnCard: onOwnCard ?? () {},
          onOwnCampaign: () {},
          onExplore: onExplore ?? () {},
          onRestore: onRestore,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('returning from the provider step reads the setup again', (
    tester,
  ) async {
    var connected = false;
    var cards = 0;
    await pump(
      tester,
      load: () async => (storyteller: connected, story: false),
      onConnect: () async => connected = true,
      onOwnCard: () => cards++,
    );
    expect(find.text('Not connected yet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('get-started-connect')));
    await tester.pumpAndSettle();

    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('Ready when you are'), findsOneWidget);
    await tester.tap(find.byKey(const Key('get-started-card')));
    expect(cards, 1);
  });

  testWidgets('a removed key shows as not connected, and an existing story as '
      'done', (tester) async {
    await pump(tester, load: () async => (storyteller: false, story: true));

    expect(find.text('Not connected yet'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('a build that asks no model has nothing to connect', (
    tester,
  ) async {
    await pump(tester, load: () async => (storyteller: null, story: false));

    expect(find.byKey(const Key('get-started-storyteller')), findsNothing);
    expect(find.text('Ready when you are'), findsOneWidget);
  });

  testWidgets('after a restore the stories are back and only the storyteller '
      'is asked for', (tester) async {
    var story = false;
    await pump(
      tester,
      load: () async => (storyteller: false, story: story),
      onRestore: () async => story = true,
    );
    expect(find.text('Provider keys are not in a backup.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('get-started-restore')));
    await tester.pumpAndSettle();

    expect(find.text('Done'), findsOneWidget);
    expect(find.byKey(const Key('get-started-restored')), findsOneWidget);
  });

  testWidgets('a cancelled or failed restore changes nothing', (tester) async {
    await pump(
      tester,
      load: () async => (storyteller: false, story: false),
      onRestore: () async => false,
    );

    await tester.tap(find.byKey(const Key('get-started-restore')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('get-started-restored')), findsNothing);
    expect(find.text('Not connected yet'), findsOneWidget);
  });

  testWidgets('works by keyboard, at large text on a narrow screen, with '
      'headings for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    var left = 0;
    await pump(
      tester,
      load: () async => (storyteller: false, story: false),
      onExplore: () => left++,
      size: const Size(320, 568),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(
      find.bySemanticsLabel(RegExp('Connect your storyteller')),
      findsWidgets,
    );

    await tester.ensureVisible(find.byKey(const Key('get-started-explore')));
    Focus.of(tester.element(find.text('Explore first'))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(left, 1);
    semantics.dispose();
  });
}
