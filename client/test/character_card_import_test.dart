import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/screens/widgets/lorebook_review_dialog.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/character_card.dart'
    show SavedCharacter;
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/characters/lorebook_suggester.dart';

import 'support/app_storage.dart';
import 'support/memory_database.dart';

import 'support/png_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  Uint8List cardPng(String name) =>
      (PngBuilder()
            ..image()
            ..tEXt(
              'chara',
              charaPayload(charaCardV2(name: name, data: {'role': 'npc'})),
            ))
          .build();

  test('PNG card imports offline, saves, and reloads after restart', () async {
    final name = 'Mara ${DateTime.now().microsecondsSinceEpoch}';
    var database = await LocalDatabase.open();
    final api = LocalCampaignStore.fromDatabase(database);

    final preview = await api.previewCharacter(
      format: 'png',
      content: base64Encode(cardPng(name)),
      sourceName: 'mara.png',
    );
    final saved = await api.saveCharacter(
      character: preview.character,
      expectedRole: 'npc',
    );
    await database.close();

    database = await LocalDatabase.open();
    final reloaded = (await LocalCharacterRepository(
      database,
    ).list()).singleWhere((c) => c['id'] == saved.id);
    await database.close();

    expect(reloaded['name'], name);
    expect(reloaded['provenance']['source_format'], 'png');
    expect(reloaded['extensions']['first_mes'], 'Mara looks up from her maps.');
  });

  group('character setup screen', () {
    late LocalDatabase database;

    Future<void> pumpSetup(WidgetTester tester, PickedFile file) async {
      database = (await tester.runAsync(LocalDatabase.open))!;
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: LocalCampaignStore.fromDatabase(database),
            role: CharacterRole.npc,
            pickFile: () async => file,
          ),
        ),
      );
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
    }

    tearDown(() async => database.close());

    testWidgets('previews a PNG card without a backend', (tester) async {
      final png = cardPng('Mara');
      await pumpSetup(
        tester,
        PickedFile(name: 'mara.png', size: png.length, bytes: png),
      );

      expect(find.widgetWithText(TextField, 'Mara'), findsOneWidget);
      expect(find.text('Format: png'), findsOneWidget);
      expect(find.text('File: mara.png'), findsOneWidget);
      expect(find.text('Role: Main NPC'), findsOneWidget);
    });

    testWidgets('shows a safe error for a damaged PNG and blocks saving', (
      tester,
    ) async {
      // Save changes sits at the bottom of a long form (#427). A tall view
      // keeps it on screen, so the tap lands without scrolling.
      tester.view
        ..physicalSize = const Size(800, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final png = (PngBuilder()..tEXt('chara', 'not base64 !!!')).build();
      await pumpSetup(
        tester,
        PickedFile(name: 'bad.png', size: png.length, bytes: png),
      );

      expect(
        find.text('PNG has no embedded JSON character metadata'),
        findsOneWidget,
      );
      // Naming the character and saving the edit must not clear the
      // source-card error.
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Mara');
      await tester.pump();
      expect(find.text('Unsaved changes'), findsOneWidget);
      await tester.ensureVisible(find.text('Save changes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      // Only Save changes produces these; Attach would save too (#427).
      expect(find.text('Changes saved'), findsOneWidget);
      expect(find.text('Repair status: repaired'), findsOneWidget);
      expect(
        find.text('PNG has no embedded JSON character metadata'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Attach character'));
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      expect(
        find.text('Correct the errors in the source card and import it again.'),
        findsOneWidget,
      );
    });

    testWidgets('rejects oversized files before reading them', (tester) async {
      await pumpSetup(
        tester,
        PickedFile(
          name: 'huge.png',
          size: 21 * 1024 * 1024,
          bytes: Uint8List(1),
        ),
      );

      expect(
        find.text(
          'This file is too large to be a character card (limit 20 MB).',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Format:'), findsNothing);
    });
  });

  group('lorebook places (#356)', () {
    late MemoryDatabase memory;
    SavedCharacter? attached;

    PickedFile fixture(String name) {
      final bytes = File('../fixtures/character_cards/$name').readAsBytesSync();
      return PickedFile(name: name, size: bytes.length, bytes: bytes);
    }

    /// Opens the setup page (Advanced) for an NPC and imports [file].
    Future<void> importCard(
      WidgetTester tester,
      PickedFile file, {
      LorebookSuggester? suggester,
    }) async {
      tester.view
        ..physicalSize = const Size(1000, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      memory = MemoryDatabase();
      attached = null;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  attached = await Navigator.of(context).push<SavedCharacter>(
                    MaterialPageRoute(
                      builder: (_) => CharacterSetupPage(
                        campaignStore: LocalCampaignStore.fromDatabase(memory),
                        role: CharacterRole.npc,
                        narrative: true,
                        pickFile: () async => file,
                        lorebookSuggester: suggester,
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
    }

    bool ticked(WidgetTester tester, String key) =>
        tester.widget<CheckboxListTile>(find.byKey(Key(key))).value ?? false;

    /// The choice set for entry [index] in the lorebook review.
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
      final segment = find.byKey(Key('lorebook-entry-$index-${choice.wire}'));
      await tester.ensureVisible(segment);
      await tester.tap(segment);
      await tester.pump();
    }

    Future<void> attach(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Attach character'));
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
    }

    Future<Map<String, dynamic>> stored(WidgetTester tester) async =>
        (await tester.runAsync(() => memory.get('characters', attached!.id)))!;

    testWidgets(
      'a suggester pre-sets places, lore and skip; Keep and Attach save '
      'them',
      (tester) async {
        final suggester = _FakeSuggester(
          choices: {
            0: LorebookChoice.place,
            1: LorebookChoice.place,
            2: LorebookChoice.lore,
            3: LorebookChoice.skip,
            5: LorebookChoice.place,
          },
        );
        await importCard(
          tester,
          fixture('json_chara_v2_lorebook.json'),
          suggester: suggester,
        );

        expect(find.text("Wren Halloway's lorebook"), findsOneWidget);
        expect(suggester.asked, ['Wren Halloway']);
        expect(
          [
            for (final index in [0, 1, 2, 3, 5, 6]) choiceOf(tester, index),
          ],
          [
            LorebookChoice.place,
            LorebookChoice.place,
            LorebookChoice.lore,
            LorebookChoice.skip,
            LorebookChoice.place,
            // An entry the reply leaves out is lore.
            LorebookChoice.lore,
          ],
        );
        // The disabled entry is not listed; the note says so.
        expect(find.byKey(const Key('lorebook-entry-4')), findsNothing);
        expect(
          tester.widget<Text>(find.byKey(const Key('lorebook-note'))).data,
          '1 lorebook entry was skipped: 1 disabled.',
        );
        // The Great Flood is marked as always known.
        expect(
          find.byKey(const Key('lorebook-entry-6-constant')),
          findsOneWidget,
        );

        await choose(tester, 5, LorebookChoice.lore);
        await tester.tap(find.byKey(const Key('lorebook-keep')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('card-places')), findsOneWidget);
        expect(
          find.text(
            '2 places: Ashford Market, The Drowned Chapel '
            '(hidden until found)',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            '3 lore entries: Captain Ilsa Brand, Saltgate Road, '
            'The Great Flood',
          ),
          findsOneWidget,
        );
        await attach(tester);

        final saved = await stored(tester);
        final review = saved['extensions']['lorebook_review'] as Map;
        expect(review['show_all'], isFalse);
        expect(
          [for (final place in review['places'] as List) place['name']],
          ['Ashford Market', 'The Drowned Chapel'],
        );
        final lore = review['lore'] as List;
        expect(
          [for (final entry in lore) entry['name']],
          ['Captain Ilsa Brand', 'Saltgate Road', 'The Great Flood'],
        );
        expect(lore.first['keys'], ['Ilsa', 'captain']);
        expect(lore.last['constant'], isTrue);
        expect(saved['extensions']['character_book'], isNotNull);
      },
    );

    testWidgets('offline, every entry starts as lore', (tester) async {
      await importCard(tester, fixture('json_chara_v2_lorebook.json'));

      for (final index in [0, 1, 2, 3, 5, 6]) {
        expect(choiceOf(tester, index), LorebookChoice.lore);
      }
      expect(find.byKey(const Key('lorebook-keep')), findsOneWidget);
    });

    testWidgets('a Markdown card sets its locations as places offline', (
      tester,
    ) async {
      await importCard(tester, fixture('markdown_locations.md'));

      for (final index in [0, 1, 2]) {
        expect(choiceOf(tester, index), LorebookChoice.place);
      }
      await tester.tap(find.byKey(const Key('lorebook-show-all')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('lorebook-keep')));
      await tester.pumpAndSettle();
      await attach(tester);

      final review = (await stored(tester))['extensions']['lorebook_review'];
      expect(review['show_all'], isTrue);
      expect(review['places'], hasLength(3));
    });

    testWidgets('Skip saves no review', (tester) async {
      await importCard(tester, fixture('json_chara_v2_lorebook.json'));

      await tester.tap(find.byKey(const Key('lorebook-skip')));
      await tester.pumpAndSettle();
      expect(find.text('No places chosen yet.'), findsOneWidget);
      expect(find.text('No lore chosen yet.'), findsOneWidget);
      await attach(tester);

      final saved = await stored(tester);
      expect(
        (saved['extensions'] as Map).containsKey('lorebook_review'),
        isFalse,
      );
    });

    testWidgets('a card without a lorebook shows no review', (tester) async {
      final bytes = utf8.encode(jsonEncode(charaCardV2(data: {'role': 'npc'})));
      await importCard(
        tester,
        PickedFile(name: 'mara.json', size: bytes.length, bytes: bytes),
        suggester: _FakeSuggester(choices: const {}),
      );

      expect(find.byType(LorebookReviewDialog), findsNothing);
      expect(find.byKey(const Key('review-places')), findsNothing);
      await attach(tester);

      final saved = await stored(tester);
      expect(
        (saved['extensions'] as Map).containsKey('lorebook_review'),
        isFalse,
      );
    });

    testWidgets(
      'a suggester that fails says so and starts every entry as lore',
      (tester) async {
        await importCard(
          tester,
          fixture('json_chara_v2_lorebook.json'),
          suggester: _FakeSuggester(fails: true),
        );

        expect(
          find.textContaining('Could not sort the entries.'),
          findsOneWidget,
        );
        expect(choiceOf(tester, 0), LorebookChoice.lore);
      },
    );

    testWidgets('Review lorebook reopens the review with the stored choices', (
      tester,
    ) async {
      await importCard(
        tester,
        fixture('json_chara_v2_lorebook.json'),
        suggester: _FakeSuggester(choices: const {1: LorebookChoice.place}),
      );
      await tester.tap(find.byKey(const Key('lorebook-keep')));
      await tester.pumpAndSettle();
      expect(
        find.text('1 place: The Drowned Chapel (hidden until found)'),
        findsOneWidget,
      );
      expect(find.text('Review lorebook'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('review-places')));
      await tester.tap(find.byKey(const Key('review-places')));
      await tester.pumpAndSettle();

      expect(choiceOf(tester, 0), LorebookChoice.lore);
      expect(choiceOf(tester, 1), LorebookChoice.place);
      await choose(tester, 0, LorebookChoice.place);
      await tester.tap(find.byKey(const Key('lorebook-keep')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          '2 places: Ashford Market, The Drowned Chapel '
          '(hidden until found)',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a saved character shows its places and lore in the details', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1000, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final card = jsonDecode(
        File('../fixtures/character_cards/json_chara_v2_lorebook.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final book = (card['data'] as Map)['character_book'];
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: LocalCampaignStore.fromDatabase(MemoryDatabase()),
            role: CharacterRole.npc,
            narrative: true,
            initial: {
              'id': 'wren',
              'name': 'Wren Halloway',
              'role': 'npc',
              'description': 'A harbor pilot.',
              'extensions': {
                'character_book': book,
                'lorebook_review': const StoredLorebookReview(
                  reviewedAt: '2026-12-12T10:00:00Z',
                  showAll: true,
                  places: [CardPlace(name: 'Saltgate Road')],
                  lore: [CardLore(name: 'The Tidewardens')],
                ).toJson(),
              },
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lorebook'), findsOneWidget);
      expect(
        find.text('1 place: Saltgate Road (shown from the start)'),
        findsOneWidget,
      );
      expect(find.text('1 lore entry: The Tidewardens'), findsOneWidget);
      expect(find.textContaining('lorebook_review'), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('review-places')));
      await tester.tap(find.byKey(const Key('review-places')));
      await tester.pumpAndSettle();

      expect(choiceOf(tester, 5), LorebookChoice.place);
      expect(choiceOf(tester, 3), LorebookChoice.lore);
      expect(choiceOf(tester, 0), LorebookChoice.skip);
      expect(ticked(tester, 'lorebook-show-all'), isTrue);
    });
  });
}

/// A suggester that answers [choices], or fails; it asks no model.
class _FakeSuggester implements LorebookSuggester {
  _FakeSuggester({this.choices = const {}, this.fails = false});

  final Map<int, LorebookChoice> choices;
  final bool fails;
  final List<String> asked = [];

  @override
  Future<Map<int, LorebookChoice>> suggest(
    List<LorebookEntry> entries, {
    required String characterName,
    bool characters = false,
  }) async {
    asked.add(characterName);
    if (fails) throw StateError('no model');
    return choices;
  }
}
