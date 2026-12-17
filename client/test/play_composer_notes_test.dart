// The quill-line composer and parchment notes on the play screen (#749).
import 'dart:io';

import 'package:azerpg_client/screens/widgets/play/composer.dart';
import 'package:azerpg_client/screens/widgets/play/play_banners.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: storybookTheme(),
      home: Scaffold(body: Column(children: [child])),
    ),
  );
  await tester.pumpAndSettle();
}

bool _isLiveRegion(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).getSemanticsData().flagsCollection.isLiveRegion;

void main() {
  group('the composer (#749)', () {
    testWidgets('is an underlined line with a quill to send, not a box', (
      tester,
    ) async {
      final input = TextEditingController();
      addTearDown(input.dispose);
      var sent = 0;
      await _pump(
        tester,
        Composer(
          input: input,
          enabled: true,
          onSend: () => sent++,
          textPercent: 100,
        ),
      );

      final decoration = tester
          .widget<InputDecorator>(
            find.descendant(
              of: find.byType(Composer),
              matching: find.byType(InputDecorator),
            ),
          )
          .decoration;
      for (final border in [
        decoration.border,
        decoration.enabledBorder,
        decoration.focusedBorder,
        decoration.disabledBorder,
      ]) {
        expect(border, isA<UnderlineInputBorder>());
      }
      // The app's other fields keep their boxes.
      expect(
        storybookTheme().inputDecorationTheme.border,
        isA<OutlineInputBorder>(),
      );

      await tester.enterText(find.byType(TextField), 'look');
      await tester.tap(find.byTooltip('Send'));
      expect(sent, 1);
    });
  });

  group('the notes (#749)', () {
    testWidgets('a missing key is a note, announced, with its action', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var opened = 0;
      await _pump(tester, ConnectBanner(onOpenProviders: () => opened++));

      final note = find.byKey(const Key('connect-openrouter'));
      expect(find.byType(MaterialBanner), findsNothing);
      expect(
        find.descendant(of: note, matching: find.byType(PlayNote)),
        findsNothing,
      );
      expect(tester.widget(note), isA<PlayNote>());
      expect(_isLiveRegion(tester, note), isTrue);
      await tester.tap(find.byKey(const Key('connect-openrouter-providers')));
      expect(opened, 1);
      semantics.dispose();
    });

    testWidgets('a missing provider key is announced', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        ProviderKeyBanner(
          provider: 'Agnes',
          onOpenProviders: () {},
          onChooseModel: () {},
        ),
      );

      final note = find.byKey(const Key('connect-provider'));
      expect(_isLiveRegion(tester, note), isTrue);
      expect(find.byKey(const Key('connect-provider-page')), findsOneWidget);
      expect(find.byKey(const Key('connect-provider-choose')), findsOneWidget);
      semantics.dispose();
    });
  });

  test('the play screen shows messages through context.showMessage', () {
    final files = [
      File('lib/screens/conversation_page.dart'),
      ...Directory('lib/screens/widgets/play')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')),
    ];
    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(contains('showSnackBar')),
        reason: file.path,
      );
    }
  });
}
