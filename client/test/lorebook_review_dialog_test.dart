// The review of a card's lorebook places (#356).
import 'package:azerpg_client/screens/widgets/lorebook_review_dialog.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _entries = readLorebook({
  'entries': [
    {
      'name': 'Ashford Market',
      'keys': ['market', 'Ashford Square'],
      'content': 'Stalls under striped awnings.',
    },
    {'name': 'Captain Ilsa Brand', 'content': 'Harbor master.'},
    {'name': 'The Drowned Chapel', 'content': 'Half sunk.'},
  ],
}).reviewable;

void main() {
  late LorebookReview? result;
  late bool closed;

  Future<void> open(WidgetTester tester,
      {Map<int, LorebookChoice> initial = const {},
      bool showAll = false,
      bool compact = false,
      String? note}) async {
    closed = false;
    result = null;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              result = await showDialog<LorebookReview>(
                context: context,
                builder: (_) => LorebookReviewDialog(
                  characterName: 'Wren',
                  entries: _entries,
                  initial: initial,
                  showAll: showAll,
                  compact: compact,
                  note: note,
                ),
              );
              closed = true;
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  bool ticked(WidgetTester tester, String key) =>
      tester.widget<CheckboxListTile>(find.byKey(Key(key))).value ?? false;

  testWidgets('starts from the initial choices and lists each entry',
      (tester) async {
    await open(tester, initial: {2: LorebookChoice.place});

    expect(find.text("Places in Wren's lorebook"), findsOneWidget);
    expect(ticked(tester, 'lorebook-entry-0'), isFalse);
    expect(ticked(tester, 'lorebook-entry-1'), isFalse);
    expect(ticked(tester, 'lorebook-entry-2'), isTrue);
    expect(ticked(tester, 'lorebook-show-all'), isFalse);
    expect(find.text('Also called market, Ashford Square'), findsOneWidget);
    expect(find.text('Stalls under striped awnings.'), findsOneWidget);
    expect(find.byKey(const Key('lorebook-note')), findsNothing);
  });

  testWidgets('Keep pops the choices and Show all', (tester) async {
    await open(tester, initial: {2: LorebookChoice.place});

    await tester.tap(find.byKey(const Key('lorebook-entry-0')));
    await tester.tap(find.byKey(const Key('lorebook-entry-2')));
    await tester.tap(find.byKey(const Key('lorebook-show-all')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lorebook-keep')));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result!.choices, {
      0: LorebookChoice.place,
      1: LorebookChoice.skip,
      2: LorebookChoice.skip,
    });
    expect(result!.showAll, isTrue);
  });

  testWidgets('Keep with nothing ticked keeps an empty review', (tester) async {
    await open(tester, showAll: true);

    expect(ticked(tester, 'lorebook-show-all'), isTrue);
    await tester.tap(find.byKey(const Key('lorebook-keep')));
    await tester.pumpAndSettle();

    expect(result!.choices.values.toSet(), {LorebookChoice.skip});
  });

  testWidgets('Skip pops null', (tester) async {
    await open(tester, initial: {0: LorebookChoice.place});

    await tester.tap(find.byKey(const Key('lorebook-skip')));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('compact lists names only, the ticked ones first',
      (tester) async {
    await open(tester,
        compact: true,
        initial: {2: LorebookChoice.place},
        note: 'Could not suggest places. Tick them yourself.');

    final tiles = tester
        .widgetList<CheckboxListTile>(find.byWidgetPredicate((widget) =>
            widget is CheckboxListTile &&
            '${widget.key}'.contains('lorebook-entry')))
        .toList();
    expect([for (final tile in tiles) (tile.title as Text).data],
        ['The Drowned Chapel', 'Ashford Market', 'Captain Ilsa Brand']);
    expect(tiles.every((tile) => tile.subtitle == null), isTrue);
    expect(find.text('Also called market, Ashford Square'), findsNothing);
    expect(find.text('Could not suggest places. Tick them yourself.'),
        findsOneWidget);
  });
}
