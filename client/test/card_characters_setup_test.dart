// Finding the characters of an imported card on the character step (#785):
// with a model, by hand without one, and from lorebook entries marked
// Character. No real model is asked.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/card_character_service.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/characters/lorebook_suggester.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/family_card.dart';
import 'support/memory_database.dart';

/// Marks Captain Ilsa Brand (entry 2 of the lorebook fixture) Character and
/// records whether the Character choice was offered; asks no model.
class _LorebookSuggester implements LorebookSuggester {
  final List<bool> asked = [];

  @override
  Future<Map<int, LorebookChoice>> suggest(
    List<LorebookEntry> entries, {
    required String characterName,
    bool characters = false,
  }) async {
    asked.add(characters);
    return {
      for (final entry in entries)
        entry.index: entry.name == 'Captain Ilsa Brand'
            ? LorebookChoice.character
            : LorebookChoice.skip,
    };
  }
}

void main() {
  late MemoryDatabase memory;

  PickedFile familyFile() {
    final bytes = utf8.encode(familyCardJson);
    return PickedFile(name: 'ashford.json', size: bytes.length, bytes: bytes);
  }

  PickedFile fixture(String name) {
    final bytes = File('../fixtures/character_cards/$name').readAsBytesSync();
    return PickedFile(name: name, size: bytes.length, bytes: bytes);
  }

  Future<void> openSetup(
    WidgetTester tester, {
    required PickedFile file,
    CardCharacterService? Function(MemoryDatabase)? service,
    LorebookSuggester? lorebookSuggester,
    Map<String, dynamic>? initial,
    bool advanced = true,
    bool import = true,
  }) async {
    tester.view
      ..physicalSize = const Size(1000, 2600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    memory = MemoryDatabase();
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterSetupPage(
          // A new page each time, not the last one's state.
          key: UniqueKey(),
          campaignStore: LocalCampaignStore.fromDatabase(memory),
          role: CharacterRole.npc,
          narrative: true,
          pickFile: () async => file,
          lorebookSuggester: lorebookSuggester,
          cardCharacters: service == null
              ? CardCharacterService(memory)
              : service(memory),
          initial: initial,
          advancedFeatures: advanced,
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (import && advanced) {
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  List<Map<String, dynamic>> extracted() => [
    for (final row
        in (memory.tables['characters'] ?? const <String, dynamic>{}).values)
      if (SourceCardLink.of(row) != null) row,
  ];

  testWidgets('finds three characters with a model and saves them', (
    tester,
  ) async {
    final suggester = FakeCardCharacterSuggester();
    await openSetup(
      tester,
      file: familyFile(),
      service: (db) => CardCharacterService(db, suggester: suggester),
    );
    expect(find.byKey(const Key('find-card-characters')), findsOneWidget);

    await tap(tester, 'find-card-characters');
    expect(suggester.calls, 1);
    expect(find.text('Characters in The Ashford Family'), findsOneWidget);
    expect(find.text('Mara Ashford'), findsOneWidget);
    expect(find.text('Tobin Ashford'), findsOneWidget);
    expect(find.text('Old Hester'), findsOneWidget);
    expect(find.byKey(const Key('card-characters-note')), findsNothing);

    await tap(tester, 'card-character-save');
    expect(find.text('Saved 3 characters to your library.'), findsOneWidget);
    final rows = extracted();
    expect(
      {for (final row in rows) row['name']},
      {'Mara Ashford', 'Tobin Ashford', 'Old Hester'},
    );
    final cardId = SourceCardLink.of(rows.first)!.id;
    expect(memory.tables['characters']![cardId]!['name'], 'The Ashford Family');

    // A second split of the same card offers them as already saved.
    await tap(tester, 'find-card-characters');
    expect(find.text('Already in your library'), findsNWidgets(3));
    final save = tester.widget<FilledButton>(
      find.byKey(const Key('card-character-save')),
    );
    expect(save.onPressed, isNull);
  });

  testWidgets('without a key the review opens empty; one is added by hand', (
    tester,
  ) async {
    await openSetup(tester, file: familyFile());

    await tap(tester, 'find-card-characters');
    expect(
      find.text('Add the characters this card describes.'),
      findsOneWidget,
    );
    expect(find.text('No characters yet. Add one by hand.'), findsOneWidget);

    await tap(tester, 'card-character-add');
    await tester.enterText(
      find.byKey(const Key('card-character-name')),
      'Mara Ashford',
    );
    await tap(tester, 'card-character-form-save');
    await tap(tester, 'card-character-save');

    expect(find.text('Saved 1 character to your library.'), findsOneWidget);
    expect(extracted().single['name'], 'Mara Ashford');
    expect(
      (extracted().single['provenance'] as Map)['source_format'],
      'card_split',
    );
  });

  testWidgets('a model that fails leaves the player to add them', (
    tester,
  ) async {
    await openSetup(
      tester,
      file: familyFile(),
      service: (db) => CardCharacterService(
        db,
        suggester: FakeCardCharacterSuggester(error: StateError('no key')),
      ),
    );

    await tap(tester, 'find-card-characters');
    expect(
      find.text('Could not find the characters. Add them yourself.'),
      findsOneWidget,
    );
    expect(find.text('No characters yet. Add one by hand.'), findsOneWidget);
    await tap(tester, 'card-character-add');
    await tester.enterText(
      find.byKey(const Key('card-character-name')),
      'Tobin Ashford',
    );
    await tap(tester, 'card-character-form-save');
    await tap(tester, 'card-character-save');
    expect(extracted().single['name'], 'Tobin Ashford');
  });

  testWidgets('a model that finds no one says so', (tester) async {
    await openSetup(
      tester,
      file: familyFile(),
      service: (db) => CardCharacterService(
        db,
        suggester: FakeCardCharacterSuggester(
          reply: '{"characters": [{"name": "Invented"}]}',
        ),
      ),
    );

    await tap(tester, 'find-card-characters');
    expect(
      find.text(
        'Some suggestions could not be read and were left out. '
        'No other characters were found in this card.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a lorebook entry marked Character is saved as a character', (
    tester,
  ) async {
    final lorebook = _LorebookSuggester();
    final model = FakeCardCharacterSuggester();
    await openSetup(
      tester,
      file: fixture('json_chara_v2_lorebook.json'),
      lorebookSuggester: lorebook,
      service: (db) => CardCharacterService(db, suggester: model),
    );

    // The lorebook review offers Character, pre-set by the suggester.
    expect(lorebook.asked, [true]);
    expect(find.byKey(const Key('lorebook-entry-2-character')), findsOneWidget);
    await tap(tester, 'lorebook-keep');

    // The characters' review opens at once, seeded, without the model.
    expect(model.calls, 0);
    expect(find.text('Characters in Wren Halloway'), findsOneWidget);
    expect(find.text('Captain Ilsa Brand'), findsOneWidget);
    await tap(tester, 'card-character-save');

    final ilsa = extracted().single;
    expect(ilsa['name'], 'Captain Ilsa Brand');
    expect(ilsa['aliases'], ['Ilsa', 'captain']);
    expect((ilsa['provenance'] as Map)['source_format'], 'card_lorebook');
    expect(SourceCardLink.of(ilsa)!.name, 'Wren Halloway');
  });

  testWidgets('the button needs a service and a card imported here', (
    tester,
  ) async {
    await openSetup(tester, file: familyFile(), import: false);
    // Nothing imported yet.
    expect(find.byKey(const Key('find-card-characters')), findsNothing);

    await openSetup(tester, file: familyFile(), service: (_) => null);
    expect(find.byKey(const Key('find-card-characters')), findsNothing);

    // Editing a saved character never shows it.
    await openSetup(
      tester,
      file: familyFile(),
      import: false,
      initial: parseFamilyCard(),
    );
    expect(find.byKey(const Key('find-card-characters')), findsNothing);
  });

  testWidgets('the import-only review offers it too', (tester) async {
    await openSetup(tester, file: familyFile(), advanced: false);
    expect(find.byKey(const Key('find-card-characters')), findsOneWidget);
    await tap(tester, 'find-card-characters');
    expect(find.text('Characters in The Ashford Family'), findsOneWidget);
  });
}
