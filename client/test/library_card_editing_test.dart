// Editing a saved character from the Characters page (#1311): greetings, card
// text and lorebook entries, without losing anything or changing a campaign.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show characterAge, isMinor;
import 'package:azerpg_client/screens/character_library_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/characters/card_greetings.dart';
import 'package:azerpg_client/services/characters/card_text.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/character_card_png.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/characters/library_edit_store.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

/// A made-up card as its V2 or V3 file has it.
Map<String, dynamic> _file(String version) => {
  'spec': 'chara_card_v$version',
  'spec_version': '$version.0',
  'data': {
    'name': 'Mara',
    'description': 'A cartographer.\n\nShe keeps odd hours.  ',
    'personality': 'Curious.\n\nPatient.',
    'scenario': 'A map room at night.',
    'first_mes': 'Mara looks up.',
    'alternate_greetings': ['Mara is asleep.', 'Mara is out.'],
    'mes_example': '<START>\n{{char}}: North is a habit.',
    'system_prompt': 'Stay in character.',
    'post_history_instructions': 'Keep it short.',
    'creator_notes': 'Made for a test.',
    'tags': ['maps'],
    'extensions': {
      'talkativeness': 0.5,
      'depth': {'prompt': 'x'},
    },
    'character_book': {
      'name': 'Coast',
      'scan_depth': 4,
      'entries': [
        {
          'name': 'Saltgate',
          'keys': ['gate', '/sal+t/i'],
          'content': '@@depth 1\nA town gate.',
          'insertion_order': 7,
          'priority': 3,
        },
        {
          'comment': 'Tidewardens',
          'keys': ['wardens'],
          'content': 'They watch the sea.',
        },
      ],
    },
  },
};

Map<String, dynamic> _parse(Map<String, dynamic> file) {
  final card = LocalCardParser().parseJson(
    jsonEncode(file),
    sourceName: 'mara.json',
  );
  return {
    ...Map<String, dynamic>.from(card['character'] as Map),
    'id': 'mara',
    'role': 'npc',
    'provenance': card['provenance'],
  };
}

CharacterCardEditor _editor(Map<String, dynamic> character) =>
    CharacterCardEditor(
      card: CharacterCard(character: character),
      slot: CharacterRole.npc,
    );

Map<String, dynamic> _extensions(CharacterCardEditor editor) {
  expect(editor.save(), isTrue);
  return Map<String, dynamic>.from(editor.card.character['extensions'] as Map);
}

void main() {
  group('the draft', () {
    for (final version in ['2', '3']) {
      test('an unchanged V$version card loses nothing', () {
        final character = _parse(_file(version));
        final before = jsonEncode(character);
        final editor = _editor(character);

        expect(editor.isDirty, isFalse);
        expect(editor.save(), isTrue);
        expect(jsonEncode(editor.card.character), before);
      });
    }

    test('one edit leaves every other field as the card has it', () {
      final character = _parse(_file('2'));
      final editor = _editor(character)
        ..setCardText(CardText.scenario, 'A dock at dawn.');

      expect(editor.isDirty, isTrue);
      final extensions = _extensions(editor);
      final saved = editor.card.character;
      expect(extensions['scenario'], 'A dock at dawn.');
      expect(
        {...extensions, 'scenario': null},
        {...character['extensions'] as Map, 'scenario': null},
      );
      expect(saved['description'], character['description']);
      expect(saved['personality'], character['personality']);
    });

    test('a PNG card keeps an edit through export and import', () {
      final editor = _editor(_parse(_file('3')))
        ..setGreeting(2, 'Mara waves.')
        ..setCardText(CardText.creatorNotes, 'Edited.');
      expect(editor.save(), isTrue);

      final read = LocalCardParser().parsePng(
        cardPng(CharacterLibraryService.cardJson(editor.card.character)),
        sourceName: 'mara.png',
      );
      final character = Map<String, dynamic>.from(read['character'] as Map);
      expect(cardGreetings(character), [
        'Mara looks up.',
        'Mara is asleep.',
        'Mara waves.',
      ]);
      expect((character['extensions'] as Map)['creator_notes'], 'Edited.');
    });

    for (final version in ['2', '3']) {
      test('an unchanged V$version PNG card loses nothing', () {
        final png = cardPng(_file(version));
        final character = Map<String, dynamic>.from(
          LocalCardParser().parsePng(png, sourceName: 'mara.png')['character']
              as Map,
        )..['role'] = 'npc';
        final before = jsonEncode(character);
        final editor = _editor(character);

        expect(editor.save(), isTrue);
        expect(jsonEncode(editor.card.character), before);
      });
    }

    test('an edited lorebook entry is in the exported card', () {
      final editor = _editor(_parse(_file('2')));
      final gate = editor.lorebookEntries.first;
      editor.updateLorebookEntry(gate, (
        title: 'Salt Gate',
        keys: ['salt'],
        content: 'A sea gate.',
        enabled: true,
      ));
      expect(editor.save(), isTrue);

      final exported = CharacterLibraryService.cardJson(editor.card.character);
      final entry =
          ((exported['character_book'] as Map)['entries'] as List).first as Map;
      expect(entry['name'], 'Salt Gate');
      expect(entry['keys'], ['salt']);
      expect(entry['content'], 'A sea gate.');
    });

    test('an edited age is read by the age checks', () {
      final editor = _editor(_parse(_file('2')))..setText(CardField.age, '16');
      expect(editor.save(), isTrue);

      expect(characterAge(editor.card.character), 16);
      expect(isMinor(editor.card.character), isTrue);
    });

    test('greetings move, and say where each went', () {
      final editor = _editor(_parse(_file('2')))
        ..swapGreetings(0, 1)
        ..removeGreeting(2)
        ..addGreeting('New.');

      expect(editor.greetings, ['Mara is asleep.', 'Mara looks up.', 'New.']);
      expect(editor.greetingMoves, {0: 1, 1: 0, 2: null});
      expect(editor.save(), isTrue);
      expect(editor.greetingMoves, {0: 1, 1: 0, 2: null});
      editor.reload();
      expect(editor.greetingMoves, {0: 0, 1: 1, 2: 2});
    });

    test('a legacy card is edited where it keeps its text', () {
      final editor =
          _editor({
              'name': 'Old',
              'role': 'npc',
              'description': '',
              'extensions': {
                'unmapped_fields': {
                  'first_mes': 'Hello.',
                  'scenario': 'A pier.',
                },
              },
            })
            ..setGreeting(0, 'Hi.')
            ..setCardText(CardText.scenario, '');

      final extensions = _extensions(editor);
      expect(extensions.containsKey('first_mes'), isFalse);
      expect(extensions.containsKey('scenario'), isFalse);
      expect(extensions['unmapped_fields'], {'first_mes': 'Hi.'});
    });

    test('a lorebook edit keeps unedited entry fields and the review', () {
      final character = _parse(_file('2'));
      (character['extensions']
          as Map)[lorebookReviewKey] = const StoredLorebookReview(
        reviewedAt: '2026-01-01T00:00:00Z',
        showAll: true,
        places: [CardPlace(name: 'Saltgate')],
      ).toJson();
      final editor = _editor(character);
      final gate = editor.lorebookEntries.first;
      editor.updateLorebookEntry(gate, (
        title: 'Salt Gate',
        keys: CardTextDraft.textOf(gate).keys,
        content: 'A sea gate.',
        enabled: true,
      ));

      final review = editor.lorebookReview!;
      expect(review.places.single.name, 'Salt Gate');
      expect(review.places.single.description, 'A sea gate.');
      expect(review.lore, isEmpty, reason: 'the skipped entry stays skipped');
      expect(review.showAll, isTrue);
      final book = _extensions(editor)['character_book'] as Map;
      expect(book['scan_depth'], 4);
      expect((book['entries'] as List).first, {
        'name': 'Salt Gate',
        'keys': ['gate', '/sal+t/i'],
        'content': 'A sea gate.',
        'insertion_order': 7,
        'priority': 3,
      });
    });

    test('a World Info book takes a new and a changed entry', () {
      final editor = _editor({
        'name': 'W',
        'role': 'npc',
        'description': '',
        'extensions': {
          'character_book': {
            'entries': {
              '0': {
                'uid': 0,
                'key': ['a'],
                'comment': 'A',
                'content': 'a',
                'disable': false,
              },
            },
          },
        },
      });
      editor.updateLorebookEntry(editor.lorebookEntries.single, (
        title: 'B',
        keys: ['b'],
        content: 'a',
        enabled: false,
      ));
      editor.addLorebookEntry((
        title: 'C',
        keys: ['c'],
        content: 'c',
        enabled: true,
      ));

      final entries =
          (_extensions(editor)['character_book'] as Map)['entries'] as Map;
      expect(entries['0'], {
        'uid': 0,
        'key': ['b'],
        'comment': 'B',
        'content': 'a',
        'disable': true,
      });
      expect((entries['1'] as Map)['comment'], 'C');
    });

    test('clearing a list of places leaves none in the review', () {
      final editor = _editor({
        'name': 'M',
        'role': 'npc',
        'description': '',
        'extensions': {
          'markdown_locations': '- Reef: sharp',
          lorebookReviewKey: const StoredLorebookReview(
            reviewedAt: '2026-01-01T00:00:00Z',
            showAll: false,
            places: [CardPlace(name: 'Reef')],
          ).toJson(),
        },
      })..setCardText(CardText.locations, '');

      expect(editor.lorebookReview!.isEmpty, isTrue);
    });

    test('the first entries of a new lorebook are kept as lore', () {
      final editor = _editor({'name': 'N', 'role': 'npc', 'description': ''});
      editor.addLorebookEntry((
        title: 'Reef',
        keys: ['reef'],
        content: 'Sharp.',
        enabled: true,
      ));

      expect(editor.lorebookReview!.lore!.single.name, 'Reef');
    });
  });

  group('campaigns', () {
    late MemoryDatabase db;

    setUp(() => db = MemoryDatabase());

    Future<Map<String, dynamic>> seed(Map<String, dynamic> campaign) async {
      await saveCampaignRows(db, 'c', campaign: campaign);
      final card = {..._parse(_file('2')), 'id': 'npc-c', 'name': 'Edrin'};
      await db.put('characters', 'npc-c', card);
      return card;
    }

    test('a library save changes no campaign', () async {
      final card = await seed({'opening_greeting': 1});
      final cards = CampaignCards(db);

      await CharacterLibraryService(db)
          .update('npc-c', {...card, 'description': 'Changed.'});

      expect((await db.get('characters', 'npc-c'))!['description'], 'Changed.');
      expect(await cards.card('c', 'npc-c'), card);
      expect((await db.get('campaigns', 'c'))!['opening_greeting'], 1);
    });

    test('a save with no changes writes no campaign copy', () async {
      final card = await seed({});

      await CharacterLibraryService(db).update('npc-c', {...card});

      expect(
        (await db.get('campaigns', 'c'))!.containsKey(characterCopiesKey),
        isFalse,
      );
    });

    test('a rename to a taken name changes only the edited card', () async {
      final card = await seed({});
      await db.put('characters', 'other', {
        ...card,
        'id': 'other',
        'name': 'Bo',
      });
      final store = LibraryEditStore(
        LocalCampaignStore.fromDatabase(db),
        CharacterLibraryService(db),
        'npc-c',
      );

      expect(await store.charactersNamed('Bo', 'npc'), isEmpty);
      await store.saveCharacter(
        character: {...card, 'name': 'Bo'},
        expectedRole: 'npc',
      );

      expect((await db.get('characters', 'npc-c'))!['name'], 'Bo');
      expect((await db.get('characters', 'other'))!['name'], 'Bo');
      expect(await db.list('characters'), hasLength(3));
    });

    test(
      'a new card saved over a same-named one changes no campaign',
      () async {
        final card = await seed({});
        final store = LibraryEditStore(
          LocalCampaignStore.fromDatabase(db),
          CharacterLibraryService(db),
        );

        expect(await store.charactersNamed('Edrin', 'npc'), hasLength(1));
        await store.saveCharacter(
          character: {...card, 'description': 'New.'},
          expectedRole: 'npc',
        );

        expect((await db.get('characters', 'npc-c'))!['description'], 'New.');
        expect(await CampaignCards(db).card('c', 'npc-c'), card);
      },
    );

    Future<int?> openingAfter(
      Map<String, dynamic> campaign,
      void Function(CharacterCardEditor editor) change,
    ) async {
      final card = await seed(campaign);
      final editor = _editor(card);
      change(editor);
      expect(editor.save(), isTrue);
      await CampaignCards(db).save(
        'c',
        'npc-c',
        editor.card.character,
        expectedRole: 'npc',
        greetingMoves: editor.greetingMoves,
      );
      return (await db.get('campaigns', 'c'))!['opening_greeting'] as int?;
    }

    test('the chosen greeting is followed when reordered', () async {
      expect(
        await openingAfter({'opening_greeting': 2}, (e) {
          e
            ..swapGreetings(1, 2)
            ..swapGreetings(0, 1);
        }),
        0,
      );
    });

    test('a deleted chosen greeting is forgotten', () async {
      expect(
        await openingAfter({'opening_greeting': 1}, (e) => e.removeGreeting(1)),
        isNull,
      );
    });

    test('with none chosen, the first stays the opening', () async {
      expect(await openingAfter({}, (e) => e.swapGreetings(0, 1)), 1);
    });
  });

  group('the Characters page', () {
    for (final advanced in [true, false]) {
      testWidgets('adds a card from a file, advanced $advanced', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(380, 800)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final db = MemoryDatabase();
        final bytes = utf8.encode(jsonEncode(_file('2')));
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterLibraryPage(
              library: CharacterLibraryService(db),
              campaignStore: LocalCampaignStore.fromDatabase(db),
              advancedFeatures: advanced,
              pickFile: () async => PickedFile(
                name: 'mara.json',
                size: bytes.length,
                bytes: bytes,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await tap(find.byKey(const Key('library-add-npc')));
        if (advanced) await tap(find.text('Import character card'));
        // The card's lorebook review.
        final skip = find.text('Skip');
        if (skip.evaluate().isNotEmpty) await tap(skip.last);
        await tap(
          find.text(advanced ? 'Save character' : 'Use this character'),
        );

        final rows = await tester.runAsync(() => db.list('characters'));
        expect(rows!.single['name'], 'Mara');
        expect(rows.single['role'], 'npc');
        expect(cardGreetings(rows.single), hasLength(3));
        expect(find.byKey(const Key('library-add-npc')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('edits greetings and entries on a phone', (tester) async {
      tester.view
        ..physicalSize = const Size(380, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = MemoryDatabase();
      await tester.runAsync(
        () => db.put('characters', 'mara', _parse(_file('2'))),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterLibraryPage(
            library: CharacterLibraryService(db),
            campaignStore: LocalCampaignStore.fromDatabase(db),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mara'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Mara'), findsOneWidget);

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Greetings (3)'));
      await tap(find.byKey(const Key('greeting-0')));
      await tester.enterText(
        find.byKey(const Key('card-text-field')),
        'Mara waves.',
      );
      await tap(find.byKey(const Key('card-text-done')));
      await tap(find.text('Scenario and instructions'));
      await tap(find.byKey(const Key('card-text-scenario')));
      await tester.enterText(
        find.byKey(const Key('card-text-field')),
        'A dock.',
      );
      await tap(find.byKey(const Key('card-text-done')));
      await tap(find.text('Lorebook entries (2)'));
      await tap(find.byKey(const Key('add-lorebook-entry')));
      await tester.enterText(find.byKey(const Key('entry-title')), 'Reef');
      await tap(find.byKey(const Key('entry-done')));
      expect(find.text('Lorebook entries (3)'), findsOneWidget);
      await tap(find.text('Save character'));

      final saved = await tester.runAsync(() => db.get('characters', 'mara'));
      expect(cardGreetings(saved).first, 'Mara waves.');
      expect(CardTextDraft(saved!).entries, hasLength(3));
      expect(CardTextDraft(saved).text(CardText.scenario), 'A dock.');
      expect(tester.takeException(), isNull);
    });
  });
}
