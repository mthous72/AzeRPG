// Selection mode (#786, #809): the shared controller and bar, and the
// character library's multi-delete.
import 'package:azerpg_client/screens/character_library_page.dart';
import 'package:azerpg_client/screens/widgets/selection_mode.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/settings/favorite_characters_store.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_database.dart';

Map<String, dynamic> _npc(String id, String name) => {
  'id': id,
  'name': name,
  'role': 'npc',
  'description': 'A fisher called $name.',
  'aliases': <String>[],
  'goals': ['Mend nets'],
  'personality': ['Gruff'],
  'extensions': <String, dynamic>{},
};

void main() {
  group('SelectionController', () {
    test('enter, toggle and leave on the last unselect', () {
      final selection = SelectionController();
      expect(selection.active, isFalse);
      selection.enter('a');
      expect(selection.active, isTrue);
      selection.toggle('b');
      expect(selection.selected, {'a', 'b'});
      selection.toggle('a');
      selection.toggle('b');
      expect(selection.active, isFalse);
    });

    test('select all replaces the selection; exit clears it', () {
      final selection = SelectionController()..enter('a');
      selection.selectAll(['b', 'c']);
      expect(selection.selected, {'b', 'c'});
      selection.exit();
      expect(selection.active, isFalse);
      expect(selection.count, 0);
    });

    test('select all of nothing leaves selection mode', () {
      final selection = SelectionController()..enter('a');
      selection.selectAll(const []);
      expect(selection.active, isFalse);
    });
  });

  test('wording', () {
    expect(countOf(1, 'character'), '1 character');
    expect(countOf(4, 'character'), '4 characters');
    expect(deleteSelectionTitle(4, 'character'), 'Delete 4 characters?');
    expect(namesSummary(['Ana']), 'Ana');
    expect(namesSummary(['Ana', 'Bram']), 'Ana and Bram');
    expect(namesSummary(['Ana', 'Bram', 'Cole']), 'Ana, Bram and Cole');
    expect(
      namesSummary(['Ana', 'Bram', 'Cole', 'Dee', 'Eve']),
      'Ana, Bram, Cole and 2 more',
    );
  });

  group('service', () {
    late MemoryDatabase database;
    late FavoriteCharactersStore favorites;
    late CharacterLibraryService library;

    setUp(() {
      database = MemoryDatabase();
      favorites = FavoriteCharactersStore(database);
      library = CharacterLibraryService(database, favorites: favorites);
    });

    Future<void> seed() async {
      for (final (id, name) in [('a', 'Ana'), ('b', 'Bram'), ('c', 'Cole')]) {
        await database.put('characters', id, _npc(id, name));
      }
    }

    test('deleteAll removes them and their favorites', () async {
      await seed();
      await favorites.toggle('a');
      await favorites.toggle('c');

      await library.deleteAll(['a', 'b']);

      expect((await database.list('characters')).map((r) => r['id']), ['c']);
      expect(favorites.ids, {'c'});
    });

    test('deleteAll keeps the row of one in use, off the list', () async {
      await seed();
      await database.put('campaigns', 'x', {
        'id': 'x',
        'title': 'The Lamp',
        'primary_npc_id': 'b',
      });

      expect(await library.deleteAll(['a', 'b']), ['The Lamp']);

      expect((await database.list('characters')).map((r) => r['id']), [
        'b',
        'c',
      ]);
      expect([for (final c in await library.list()) c.id], ['c']);
    });

    test('deleteAll of nothing, or of missing rows, is fine', () async {
      await seed();
      await library.deleteAll(const []);
      await library.deleteAll(['gone']);
      expect(await database.list('characters'), hasLength(3));
    });
  });

  group('library page', () {
    late MemoryDatabase database;
    late FavoriteCharactersStore favorites;

    setUp(() {
      database = MemoryDatabase();
      favorites = FavoriteCharactersStore(database);
    });

    Future<void> open(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(1200, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        for (final (id, name) in [
          ('a', 'Ana'),
          ('b', 'Bram'),
          ('c', 'Cole'),
          ('d', 'Dee'),
        ]) {
          await database.put('characters', id, _npc(id, name));
        }
        await database.put('campaigns', 'x', {
          'id': 'x',
          'title': 'The Lamp',
          'primary_npc_id': 'd',
        });
      });
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterLibraryPage(
            library: CharacterLibraryService(database, favorites: favorites),
            saveFile: (name, bytes) async => true,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    Future<List<String>> ids(WidgetTester tester) async => [
      for (final r in (await tester.runAsync(
        () => database.list('characters'),
      ))!)
        r['id'] as String,
    ]..sort();

    testWidgets('Select shows checkboxes, for one in use too', (tester) async {
      await open(tester);
      expect(find.byKey(const Key('selection-count')), findsNothing);

      await tapKey(tester, 'library-select');
      expect(find.text('0 selected'), findsOneWidget);
      expect(
        tester
            .widget<Checkbox>(find.byKey(const Key('library-select-d')))
            .onChanged,
        isNotNull,
      );
      expect(find.byKey(const Key('library-in-use-d')), findsOneWidget);
      expect(find.bySemanticsLabel('Select Ana'), findsOneWidget);
    });

    testWidgets('select all takes one in use, and says what happens', (
      tester,
    ) async {
      await open(tester);
      await tapKey(tester, 'library-select');
      await tapKey(tester, 'selection-all');
      expect(find.text('4 selected'), findsOneWidget);

      await tapKey(tester, 'selection-delete');
      expect(find.textContaining('In use: Dee.'), findsOneWidget);
      expect(
        find.textContaining('The Lamp keeps playing as before.'),
        findsOneWidget,
      );
      expect(find.textContaining('The others are removed'), findsOneWidget);
      await tapKey(tester, 'selection-confirm');

      expect(await ids(tester), ['d']);
      expect(find.text('No saved characters yet.'), findsOneWidget);
    });

    testWidgets('deletes the selected with one confirmation', (tester) async {
      await open(tester);
      await tapKey(tester, 'library-select');
      await tapKey(tester, 'library-select-a');
      await tapKey(tester, 'library-select-b');
      expect(find.text('2 selected'), findsOneWidget);

      await tapKey(tester, 'selection-delete');
      expect(find.text('Delete 2 characters?'), findsOneWidget);
      expect(find.textContaining('Ana and Bram.'), findsOneWidget);
      await tapKey(tester, 'selection-confirm');
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      expect(await ids(tester), ['c', 'd']);
      expect(find.text('2 characters deleted.'), findsOneWidget);
      expect(find.byKey(const Key('selection-count')), findsNothing);
      expect(find.byKey(const Key('library-a')), findsNothing);
    });

    testWidgets('keeping at the confirmation deletes nothing', (tester) async {
      await open(tester);
      await tapKey(tester, 'library-select');
      await tapKey(tester, 'library-select-a');
      await tapKey(tester, 'selection-delete');
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();

      expect(await ids(tester), ['a', 'b', 'c', 'd']);
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('Cancel, the last unselect and Esc leave selection mode', (
      tester,
    ) async {
      await open(tester);
      await tapKey(tester, 'library-select');
      await tapKey(tester, 'selection-cancel');
      expect(find.byKey(const Key('selection-count')), findsNothing);

      await tapKey(tester, 'library-select');
      await tapKey(tester, 'library-select-a');
      await tapKey(tester, 'library-select-a');
      expect(find.byKey(const Key('selection-count')), findsNothing);

      await tapKey(tester, 'library-select');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('selection-count')), findsNothing);
      expect(find.byType(CharacterLibraryPage), findsOneWidget);
    });

    testWidgets('a long press starts selecting with that character', (
      tester,
    ) async {
      await open(tester);
      await tester.longPress(find.byKey(const Key('library-a')));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('a right click starts selecting', (tester) async {
      await open(tester);
      await tester.tap(
        find.byKey(const Key('library-b')),
        buttons: kSecondaryButton,
      );
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
    });

    testWidgets('a single delete works as before', (tester) async {
      await open(tester);
      await tapKey(tester, 'library-delete-a');
      expect(find.text('Delete Ana?'), findsOneWidget);
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(await ids(tester), ['b', 'c', 'd']);
    });
  });
}
