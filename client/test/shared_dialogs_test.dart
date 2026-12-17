// The shared dialogs (#581): the confirm helper, the searchable picker, and
// the one-off confirms that now wrap them.
import 'package:azerpg_client/screens/widgets/confirm_dialog.dart';
import 'package:azerpg_client/screens/widgets/discard_changes_dialog.dart';
import 'package:azerpg_client/screens/widgets/picker_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens [ask] from a button and returns its result once the dialog closes.
Future<void> _open(
  WidgetTester tester,
  Future<Object?> Function(BuildContext context) ask,
  List<Object?> results,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              key: const Key('open'),
              onPressed: () async => results.add(await ask(context)),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await _tap(tester, find.byKey(const Key('open')));
}

void main() {
  group('confirm', () {
    Future<bool> ask(
      BuildContext context, {
      bool filledConfirm = false,
      bool filledCancel = false,
    }) => confirm(
      context,
      title: 'Remove it?',
      message: 'It is gone for good.',
      confirmLabel: 'Remove',
      cancelLabel: 'Keep',
      confirmKey: const Key('yes'),
      cancelKey: const Key('no'),
      filledConfirm: filledConfirm,
      filledCancel: filledCancel,
    );

    testWidgets('returns true for the confirm button', (tester) async {
      final results = <Object?>[];
      await _open(tester, ask, results);
      expect(find.text('Remove it?'), findsOneWidget);
      expect(find.text('It is gone for good.'), findsOneWidget);
      await _tap(tester, find.byKey(const Key('yes')));
      expect(results, [true]);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('returns false for the cancel button', (tester) async {
      final results = <Object?>[];
      await _open(tester, ask, results);
      await _tap(tester, find.byKey(const Key('no')));
      expect(results, [false]);
    });

    testWidgets('returns false for Esc', (tester) async {
      final results = <Object?>[];
      await _open(tester, ask, results);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(results, [false]);
    });

    testWidgets('returns false for a tap outside the dialog', (tester) async {
      final results = <Object?>[];
      await _open(tester, ask, results);
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(results, [false]);
    });

    testWidgets('uses text buttons unless a button is filled', (tester) async {
      final results = <Object?>[];
      await _open(tester, ask, results);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextButton),
        ),
        findsNWidgets(2),
      );
      expect(find.byType(FilledButton), findsNothing);
      await _tap(tester, find.byKey(const Key('no')));

      await _open(tester, (c) => ask(c, filledConfirm: true), results);
      expect(find.byKey(const Key('yes')), findsOneWidget);
      expect(tester.widget(find.byKey(const Key('yes'))), isA<FilledButton>());
      expect(tester.widget(find.byKey(const Key('no'))), isA<TextButton>());
    });

    testWidgets('the cancel label defaults to Cancel', (tester) async {
      final results = <Object?>[];
      await _open(
        tester,
        (c) => confirm(c, title: 'T', message: 'M', confirmLabel: 'Go'),
        results,
      );
      expect(find.text('Cancel'), findsOneWidget);
    });
  });

  testWidgets('confirmDiscardChanges names what was edited', (tester) async {
    final results = <Object?>[];
    await _open(tester, (c) => confirmDiscardChanges(c, 'the card'), results);
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    expect(
      find.text('Your edits to the card have not been saved.'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Keep editing'));
    expect(results, [false]);

    await _open(tester, (c) => confirmDiscardChanges(c, 'the card'), results);
    await _tap(tester, find.text('Discard'));
    expect(results, [false, true]);
  });

  group('SearchablePickerDialog', () {
    const names = ['alpha', 'beta', 'gamma'];

    Future<void> open(
      WidgetTester tester,
      List<Object?> results, {
      bool withDefault = false,
    }) {
      return _open(
        tester,
        (context) => showDialog<String>(
          context: context,
          builder: (_) => SearchablePickerDialog<String>(
            title: 'Choose one',
            searchKey: const Key('search'),
            search: (query) => [
              for (final name in names)
                if (name.contains(query.trim().toLowerCase())) name,
            ],
            note: const Text('3 things'),
            leadingRow: withDefault
                ? (context) => ListTile(
                    key: const Key('default'),
                    title: const Text('Use the default'),
                    onTap: () => Navigator.of(context).pop(''),
                  )
                : null,
            tileBuilder: (context, name) => ListTile(
              key: Key('tile-$name'),
              title: Text(name),
              onTap: () => Navigator.of(context).pop(name),
            ),
          ),
        ),
        results,
      );
    }

    testWidgets('lists every item, with the heading and note', (tester) async {
      await open(tester, []);
      expect(find.text('Choose one'), findsOneWidget);
      expect(find.text('3 things'), findsOneWidget);
      for (final name in names) {
        expect(find.byKey(Key('tile-$name')), findsOneWidget);
      }
    });

    testWidgets('search narrows the list, and says when nothing matches', (
      tester,
    ) async {
      await open(tester, []);
      await tester.enterText(find.byKey(const Key('search')), 'ta');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tile-beta')), findsOneWidget);
      expect(find.byKey(const Key('tile-alpha')), findsNothing);

      await tester.enterText(find.byKey(const Key('search')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No models match the search.'), findsOneWidget);
    });

    testWidgets('a tapped tile pops its result', (tester) async {
      final results = <Object?>[];
      await open(tester, results);
      await _tap(tester, find.byKey(const Key('tile-gamma')));
      expect(results, ['gamma']);
    });

    testWidgets('the leading row stays whatever is searched', (tester) async {
      final results = <Object?>[];
      await open(tester, results, withDefault: true);
      await tester.enterText(find.byKey(const Key('search')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('default')), findsOneWidget);
      await _tap(tester, find.byKey(const Key('default')));
      expect(results, ['']);
    });

    testWidgets('Cancel pops null', (tester) async {
      final results = <Object?>[];
      await open(tester, results);
      await _tap(tester, find.text('Cancel'));
      expect(results, [null]);
    });
  });
}
