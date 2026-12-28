// The Characters page (#561): list, search, delete, export.
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/screens/character_library_page.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/characters/card_character_service.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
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
  late MemoryDatabase database;
  late List<(String, Uint8List)> saved;
  var accept = true;

  setUp(() {
    database = MemoryDatabase();
    saved = [];
    accept = true;
  });

  Future<void> open(
    WidgetTester tester, {
    CardCharacterService? cardCharacters,
    Size size = const Size(1200, 1600),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterLibraryPage(
          library: CharacterLibraryService(database),
          cardCharacters: cardCharacters,
          saveFile: (name, bytes) async {
            if (!accept) return false;
            saved.add((name, bytes));
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> seed(WidgetTester tester) async {
    await tester.runAsync(() async {
      await database.put('characters', 'bram', _npc('bram', 'Bram'));
      await database.put('characters', 'cora', _npc('cora', 'Cora'));
    });
  }

  testWidgets('says so when there are no saved characters', (tester) async {
    await open(tester);

    expect(find.text('No saved characters yet.'), findsOneWidget);
  });

  testWidgets('lists the characters and searches them', (tester) async {
    await seed(tester);
    await open(tester);

    expect(find.byKey(const Key('library-bram')), findsOneWidget);
    expect(find.byKey(const Key('library-cora')), findsOneWidget);
    expect(find.textContaining('A fisher called Bram.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('library-search')), 'COR');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-bram')), findsNothing);
    expect(find.byKey(const Key('library-cora')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('library-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('library-no-match')), findsOneWidget);
  });

  testWidgets('Delete asks first; Keep leaves the character', (tester) async {
    await seed(tester);
    await open(tester);

    await tester.tap(find.byKey(const Key('library-delete-bram')));
    await tester.pumpAndSettle();
    expect(find.text('Delete Bram?'), findsOneWidget);
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('library-bram')), findsOneWidget);
    expect(await database.get('characters', 'bram'), isNotNull);
  });

  testWidgets('Delete removes the character and its tile', (tester) async {
    await seed(tester);
    await open(tester);

    await tester.tap(find.byKey(const Key('library-delete-bram')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('library-bram')), findsNothing);
    expect(find.byKey(const Key('library-cora')), findsOneWidget);
    expect(await database.get('characters', 'bram'), isNull);
  });

  testWidgets('one a campaign uses is deleted from the library', (
    tester,
  ) async {
    await tester.runAsync(() => saveCampaignRows(database, 'a'));
    await open(tester);

    expect(find.text('In use: Ash Coast'), findsNWidgets(2));
    await tester.tap(find.byKey(const Key('library-delete-npc-a')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Ash Coast keeps playing as before.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('library-npc-a')), findsNothing);
    expect(find.byKey(const Key('library-user-a')), findsOneWidget);
    expect(await database.get('characters', 'npc-a'), isNotNull);
  });

  testWidgets('Export as JSON saves a card that imports back', (tester) async {
    await seed(tester);
    await open(tester);

    await tester.tap(find.byKey(const Key('library-export-bram')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-export-json-bram')));
    await tester.pumpAndSettle();

    expect(saved.single.$1, 'bram.json');
    final card = LocalCardParser().parseJson(
      utf8.decode(saved.single.$2),
      sourceName: 'bram.json',
    );
    expect((card['character'] as Map)['name'], 'Bram');
    expect(find.text('Exported Bram.'), findsOneWidget);
  });

  testWidgets('Export as PNG saves a card that imports back', (tester) async {
    await seed(tester);
    await open(tester);

    await tester.tap(find.byKey(const Key('library-export-cora')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-export-png-cora')));
    await tester.pumpAndSettle();

    expect(saved.single.$1, 'cora.png');
    final card = LocalCardParser().parsePng(
      saved.single.$2,
      sourceName: 'cora.png',
    );
    expect((card['character'] as Map)['name'], 'Cora');
  });

  testWidgets('a cancelled save shows no message', (tester) async {
    await seed(tester);
    accept = false;
    await open(tester);

    await tester.tap(find.byKey(const Key('library-export-bram')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-export-json-bram')));
    await tester.pumpAndSettle();

    expect(saved, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  group('characters from a card (#785)', () {
    testWidgets('find by hand, save, and the new row says where it is from', (
      tester,
    ) async {
      await seed(tester);
      await open(tester, cardCharacters: CardCharacterService(database));

      expect(find.byKey(const Key('library-find-bram')), findsOneWidget);
      await tester.tap(find.byKey(const Key('library-find-bram')));
      await tester.pumpAndSettle();
      expect(find.text('Characters in Bram'), findsOneWidget);
      expect(
        find.text('Add the characters this card describes.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('card-character-add')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('card-character-name')),
        'Young Bram',
      );
      await tester.tap(find.byKey(const Key('card-character-form-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('card-character-save')));
      await tester.pumpAndSettle();

      expect(find.text('Saved 1 character to your library.'), findsOneWidget);
      final added = database.tables['characters']!.values.singleWhere(
        (row) => row['name'] == 'Young Bram',
      );
      final id = added['id'] as String;
      expect(find.byKey(Key('library-$id')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(Key('library-source-$id'))).data,
        'From Bram',
      );
      // A character from a card offers no find of its own.
      expect(find.byKey(Key('library-find-$id')), findsNothing);
      expect(find.byKey(const Key('library-source-bram')), findsNothing);
    });

    testWidgets('without the service there is no find button', (tester) async {
      await seed(tester);
      await open(tester);
      expect(find.byKey(const Key('library-find-bram')), findsNothing);
    });

    testWidgets('a row with every button fits 360 dp', (tester) async {
      await seed(tester);
      await open(
        tester,
        cardCharacters: CardCharacterService(database),
        size: const Size(360, 800),
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('library-find-bram')), findsOneWidget);
    });
  });
}
