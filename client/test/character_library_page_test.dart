// The Characters page (#561): list, search, delete, export.
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/screens/character_library_page.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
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

  Future<void> open(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1200, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterLibraryPage(
          library: CharacterLibraryService(database),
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

  testWidgets('a character a campaign uses cannot be deleted', (tester) async {
    await tester.runAsync(() => saveCampaignRows(database, 'a'));
    await open(tester);

    expect(find.text('In use: Ash Coast'), findsNWidgets(2));
    final button = tester.widget<IconButton>(
      find.byKey(const Key('library-delete-npc-a')),
    );
    expect(button.onPressed, isNull);
    expect(button.tooltip, contains('In use by Ash Coast'));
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
}
