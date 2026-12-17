// The review of a card's lorebook: each entry is a place (#356), lore (#474)
// or skipped.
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
    {'name': 'The Great Flood', 'content': 'Long ago.', 'constant': true},
  ],
}).reviewable;

void main() {
  late LorebookReview? result;
  late bool closed;

  Future<void> open(
    WidgetTester tester, {
    Map<int, LorebookChoice> initial = const {},
    bool showAll = false,
    bool compact = false,
    String? note,
    bool allowCharacters = false,
    double width = 1000,
  }) async {
    closed = false;
    result = null;
    tester.view
      ..physicalSize = Size(width, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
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
                    allowCharacters: allowCharacters,
                  ),
                );
                closed = true;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  bool ticked(WidgetTester tester, String key) =>
      tester.widget<CheckboxListTile>(find.byKey(Key(key))).value ?? false;

  LorebookChoice choiceOf(WidgetTester tester, int index) => tester
      .widget<SegmentedButton<LorebookChoice>>(
        find.descendant(
          of: find.byKey(Key('lorebook-entry-$index')),
          matching: find.byType(SegmentedButton<LorebookChoice>),
        ),
      )
      .selected
      .single;

  Future<void> choose(
    WidgetTester tester,
    int index,
    LorebookChoice choice,
  ) async {
    await tester.tap(find.byKey(Key('lorebook-entry-$index-${choice.wire}')));
    await tester.pump();
  }

  testWidgets('offers Place, Lore and Skip for each entry', (tester) async {
    await open(tester);

    expect(find.text("Wren's lorebook"), findsOneWidget);
    expect(
      find.textContaining('Lore is what the character knows'),
      findsOneWidget,
    );
    for (final entry in _entries) {
      for (final choice in LorebookChoice.values) {
        expect(
          find.byKey(Key('lorebook-entry-${entry.index}-${choice.wire}')),
          choice == LorebookChoice.character ? findsNothing : findsOneWidget,
        );
      }
    }
    expect(find.text('Place'), findsNWidgets(_entries.length));
    expect(find.text('Lore'), findsNWidgets(_entries.length));
    expect(find.text('Skip'), findsNWidgets(_entries.length + 1));
    expect(find.text('Character'), findsNothing);
    expect(find.textContaining('characters of their own'), findsNothing);
  });

  group('characters (#785)', () {
    testWidgets('Character shows only when allowed; choosing it pops it', (
      tester,
    ) async {
      await open(tester, allowCharacters: true);

      expect(find.text('Character'), findsNWidgets(_entries.length));
      expect(
        find.textContaining(
          'Characters are saved to your library as characters of their own.',
        ),
        findsOneWidget,
      );
      await choose(tester, 1, LorebookChoice.character);
      expect(choiceOf(tester, 1), LorebookChoice.character);
      await tester.tap(find.byKey(const Key('lorebook-keep')));
      await tester.pumpAndSettle();

      expect(result!.choices[1], LorebookChoice.character);
    });

    testWidgets('without it, an initial character choice shows as lore', (
      tester,
    ) async {
      await open(tester, initial: {1: LorebookChoice.character});

      expect(choiceOf(tester, 1), LorebookChoice.lore);
      await tester.tap(find.byKey(const Key('lorebook-keep')));
      await tester.pumpAndSettle();
      expect(result!.choices[1], LorebookChoice.lore);
    });

    testWidgets('compact rows fit four choices at 360 dp', (tester) async {
      await open(
        tester,
        compact: true,
        allowCharacters: true,
        width: 360,
        initial: {1: LorebookChoice.character},
      );

      expect(tester.takeException(), isNull);
      expect(choiceOf(tester, 1), LorebookChoice.character);
      expect(find.text('Character'), findsNWidgets(_entries.length));
    });
  });

  testWidgets('starts from the initial choices, missing ones as lore', (
    tester,
  ) async {
    await open(
      tester,
      initial: {2: LorebookChoice.place, 1: LorebookChoice.skip},
    );

    expect(choiceOf(tester, 0), LorebookChoice.lore);
    expect(choiceOf(tester, 1), LorebookChoice.skip);
    expect(choiceOf(tester, 2), LorebookChoice.place);
    expect(choiceOf(tester, 3), LorebookChoice.lore);
    expect(ticked(tester, 'lorebook-show-all'), isFalse);
    expect(find.text('Keywords: market, Ashford Square'), findsOneWidget);
    expect(find.text('Stalls under striped awnings.'), findsOneWidget);
    expect(find.byKey(const Key('lorebook-note')), findsNothing);
  });

  testWidgets('marks an entry the card always keeps known', (tester) async {
    await open(tester);

    expect(find.byKey(const Key('lorebook-entry-3-constant')), findsOneWidget);
    expect(find.text('Always known'), findsOneWidget);
  });

  testWidgets('Keep pops every choice and Show places', (tester) async {
    await open(tester, initial: {2: LorebookChoice.place});

    await choose(tester, 0, LorebookChoice.place);
    await choose(tester, 1, LorebookChoice.skip);
    await choose(tester, 2, LorebookChoice.lore);
    expect(choiceOf(tester, 2), LorebookChoice.lore);
    expect(find.text('Show places from the start'), findsOneWidget);
    expect(find.textContaining('Lore stays hidden either way'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lorebook-show-all')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lorebook-keep')));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result!.choices, {
      0: LorebookChoice.place,
      1: LorebookChoice.skip,
      2: LorebookChoice.lore,
      3: LorebookChoice.lore,
    });
    expect(result!.showAll, isTrue);
  });

  testWidgets('Skip pops null', (tester) async {
    await open(tester, initial: {0: LorebookChoice.place});

    await tester.tap(find.byKey(const Key('lorebook-skip')));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('compact lists names only: places, then lore, then skipped', (
    tester,
  ) async {
    await open(
      tester,
      compact: true,
      initial: {
        0: LorebookChoice.skip,
        1: LorebookChoice.lore,
        2: LorebookChoice.place,
        3: LorebookChoice.lore,
      },
      note: 'Could not sort the entries. Choose them yourself.',
    );

    final rows = [
      for (final entry in _entries)
        (
          tester
              .getTopLeft(find.byKey(Key('lorebook-entry-${entry.index}')))
              .dy,
          entry.name,
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    expect(
      [for (final (_, name) in rows) name],
      [
        'The Drowned Chapel',
        'Captain Ilsa Brand',
        'The Great Flood',
        'Ashford Market',
      ],
    );
    expect(find.text('Keywords: market, Ashford Square'), findsNothing);
    expect(find.text('Stalls under striped awnings.'), findsNothing);
    expect(
      find.text('Could not sort the entries. Choose them yourself.'),
      findsOneWidget,
    );

    // A change does not move a row.
    await choose(tester, 0, LorebookChoice.place);
    expect(
      tester.getTopLeft(find.byKey(const Key('lorebook-entry-0'))).dy,
      rows.last.$1,
    );
  });
}
