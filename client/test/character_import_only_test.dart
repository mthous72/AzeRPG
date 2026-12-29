import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_import_service.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/screens/widgets/lorebook_review_dialog.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/characters/lorebook_suggester.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_storage.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/png_fixtures.dart';
import 'support/settle.dart';

/// The import-only character step, with Advanced features off (#433).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  Uint8List cardPng(String name) =>
      (PngBuilder()
            ..image()
            ..tEXt('chara', charaPayload(charaCardV2(name: name))))
          .build();

  PickedFile pngFile(String name) {
    final png = cardPng(name);
    return PickedFile(
      name: '${name.toLowerCase()}.png',
      size: png.length,
      bytes: png,
    );
  }

  PickedFile jsonFile(String name) {
    final bytes = utf8.encode(jsonEncode(charaCardV2(name: name)));
    return PickedFile(
      name: '${name.toLowerCase()}.json',
      size: bytes.length,
      bytes: bytes,
    );
  }

  PickedFile fixture(String name) {
    final bytes = File('../fixtures/character_cards/$name').readAsBytesSync();
    return PickedFile(name: name, size: bytes.length, bytes: bytes);
  }

  group('problemWith', () {
    CharacterCard card({
      String name = 'Mara',
      List<Map<String, dynamic>> diagnostics = const [],
    }) => CharacterCard.fromJson({
      'character': {'name': name, 'role': 'npc', 'description': 'Hi.'},
      'diagnostics': diagnostics,
    });

    ImportProblem? problem(
      CharacterCard card, {
      bool narrative = false,
      bool valid = true,
    }) => CharacterImportService.problemWith(
      card: card,
      role: CharacterRole.npc,
      narrative: narrative,
      valid: valid,
    );

    const unreadable = {
      'code': 'invalid_json',
      'severity': 'error',
      'message': 'Invalid JSON character card',
    };
    const mechanical = {
      'code': 'invalid_numeric_value',
      'severity': 'error',
      'message': 'Invalid numeric stat: level',
      'field_path': 'character.mechanical.level',
    };

    test('a clean card can be used', () {
      expect(problem(card()), isNull);
    });

    test('an error with no field means the file could not be read', () {
      expect(
        problem(card(name: unnamedCharacter, diagnostics: [unreadable])),
        ImportProblem.unreadable,
      );
    });

    test('a warning with no field does not count', () {
      expect(
        problem(
          card(
            diagnostics: [
              {
                'code': 'unsupported_field',
                'severity': 'warning',
                'message': 'Unsupported section: Secrets',
              },
            ],
          ),
        ),
        isNull,
      );
    });

    test('a card with no name cannot be used', () {
      expect(problem(card(name: unnamedCharacter)), ImportProblem.noName);
      expect(problem(card(name: '  ')), ImportProblem.noName);
    });

    test('a card the editor finds invalid is blocked', () {
      expect(problem(card(), valid: false), ImportProblem.blocked);
    });

    test('a blocking diagnostic blocks', () {
      expect(problem(card(diagnostics: [mechanical])), ImportProblem.blocked);
    });

    test('a mechanical error does not block a narrative campaign', () {
      expect(problem(card(diagnostics: [mechanical]), narrative: true), isNull);
    });

    test('too large has its own sentence', () {
      expect(
        ImportProblem.tooLarge.message,
        'This file is too large to be a character card (limit 20 MB).',
      );
    });
  });

  group('import-only setup page', () {
    LocalDatabase? database;
    late int picks;
    late bool popped;
    SavedCharacter? result;

    setUp(() {
      picks = 0;
      popped = false;
      result = null;
    });

    tearDown(() async {
      await database?.close();
      database = null;
    });

    /// Pushes the setup page with Advanced features off, answering its
    /// picks with [files] in turn (null, or none left, is a cancelled pick).
    Future<void> pumpImportOnly(
      WidgetTester tester, {
      required List<PickedFile?> files,
      bool narrative = false,
      CampaignStore? store,
      Map<String, dynamic>? initial,
    }) async {
      if (store == null) {
        database = (await tester.runAsync(LocalDatabase.open))!;
        store = LocalCampaignStore.fromDatabase(database!);
      }
      final queue = [...files];
      final campaignStore = store;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<SavedCharacter>(
                    MaterialPageRoute(
                      builder: (_) => CharacterSetupPage(
                        campaignStore: campaignStore,
                        role: CharacterRole.npc,
                        narrative: narrative,
                        advancedFeatures: false,
                        initial: initial,
                        pickFile: () async {
                          picks++;
                          return queue.isEmpty ? null : queue.removeAt(0);
                        },
                      ),
                    ),
                  );
                  popped = true;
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

    Future<void> tapAndSettle(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    /// Taps Use this character and lets the save reach the database: the
    /// real database answers in real time, which the test clock does not
    /// advance, so it waits in real time until the page has closed.
    Future<void> useCharacter(WidgetTester tester) async {
      await tester.tap(find.text('Use this character'));
      await tester.pump();
      await waitFor(tester, () => popped, reason: 'the page to close');
      await tester.pumpAndSettle();
    }

    Future<Map<String, dynamic>> reload(String id) async =>
        (await LocalCharacterRepository(
          database!,
        ).list()).singleWhere((c) => c['id'] == id);

    void expectOnlyReviewButtons() {
      // The book's ribbon (an icon button) is the way back; the text
      // buttons are the three in the footer.
      final page = find.byType(CharacterSetupPage);
      expect(
        find.descendant(
          of: page,
          matching: find.byWidgetPredicate(
            (w) =>
                w is FilledButton ||
                w is OutlinedButton ||
                w is TextButton ||
                w is ElevatedButton,
          ),
        ),
        findsNWidgets(3),
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Import from link'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Use this character'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Choose another'),
        findsOneWidget,
      );
      for (final hidden in [
        'Randomize',
        'Import character card',
        'Generate with LLM',
        'Suggest fixes',
        'Attach character',
        'Cancel',
      ]) {
        expect(find.text(hidden), findsNothing, reason: hidden);
      }
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('Format:'), findsNothing);
      expect(find.textContaining('Preserved data'), findsNothing);
    }

    /// Checks that [sentence], and only Choose another, is shown.
    void expectProblem(String sentence, {String? raw}) {
      expect(find.byKey(const Key('import-problem')), findsOneWidget);
      expect(find.text(sentence), findsOneWidget);
      expect(find.text('Choose another'), findsOneWidget);
      expect(find.text('Use this character'), findsNothing);
      expect(find.byKey(const Key('import-review-name')), findsNothing);
      expect(find.byType(TextField), findsNothing);
      if (raw != null) expect(find.textContaining(raw), findsNothing);
    }

    testWidgets('a card refused for its content says so', (tester) async {
      final bytes = utf8.encode(
        jsonEncode({'name': 'Mia', 'description': 'Age: 15. Tags: nsfw.'}),
      );
      await pumpImportOnly(
        tester,
        files: [PickedFile(name: 'a.json', size: bytes.length, bytes: bytes)],
      );
      expect(find.textContaining('This file was not imported'), findsOneWidget);
      expect(find.text(ImportProblem.unreadable.message), findsNothing);
      expect(find.text('Use this character'), findsNothing);
    });

    testWidgets('the picker opens without a tap', (tester) async {
      await pumpImportOnly(tester, files: [jsonFile('Mara')]);
      expect(picks, 1);
      expect(find.byType(CharacterSetupPage), findsOneWidget);
    });

    testWidgets('a PNG card shows its portrait and is saved as imported', (
      tester,
    ) async {
      await pumpImportOnly(tester, files: [pngFile('Mara')]);

      expect(find.byKey(const Key('import-review-portrait')), findsOneWidget);
      expect(find.text('Mara'), findsOneWidget);
      expect(find.text('A wandering cartographer.'), findsOneWidget);
      expectOnlyReviewButtons();

      await useCharacter(tester);
      expect(find.byType(CharacterSetupPage), findsNothing);
      expect(popped, isTrue);
      expect(result?.name, 'Mara');
      final saved = (await tester.runAsync(() => reload(result!.id)))!;
      expect(saved['provenance']['source_format'], 'png');
      expect(saved['extensions']['first_mes'], 'Mara looks up from her maps.');
    });

    testWidgets('a JSON card shows no portrait and is saved as imported', (
      tester,
    ) async {
      await pumpImportOnly(tester, files: [jsonFile('Iris')]);

      expect(find.byKey(const Key('import-review-portrait')), findsNothing);
      expect(find.text('Iris'), findsOneWidget);
      expect(find.text('A wandering cartographer.'), findsOneWidget);
      expectOnlyReviewButtons();

      await useCharacter(tester);
      expect(result?.name, 'Iris');
      final saved = (await tester.runAsync(() => reload(result!.id)))!;
      expect(saved['provenance']['source_format'], 'json');
      expect(saved['extensions']['first_mes'], 'Mara looks up from her maps.');
    });

    group('a name already saved (#974)', () {
      late MemoryDatabase memory;

      /// Saves an NPC Mara as 'old', read by the campaign Ash Coast, and
      /// opens the import of another Mara card up to the question.
      Future<void> askAboutMara(WidgetTester tester) async {
        memory = MemoryDatabase();
        await memory.put('characters', 'old', {
          'id': 'old',
          'name': 'mara',
          'role': 'npc',
          'description': 'The old Mara.',
        });
        await memory.put('campaigns', 'c', {
          'id': 'c',
          'title': 'Ash Coast',
          'user_character_id': 'u',
          'primary_npc_id': 'old',
        });
        await pumpImportOnly(
          tester,
          files: [jsonFile('Mara')],
          store: LocalCampaignStore.fromDatabase(memory),
        );
        await tapAndSettle(tester, 'Use this character');
        expect(find.text('Character already saved'), findsOneWidget);
        expect(
          find.textContaining('Overwriting also changes Ash Coast'),
          findsOneWidget,
        );
      }

      testWidgets('Overwrite saves over the saved character', (tester) async {
        await askAboutMara(tester);

        await tester.tap(find.byKey(const Key('same-name-overwrite')));
        await tester.pumpAndSettle();

        expect(popped, isTrue);
        expect(result?.id, 'old');
        final rows = await memory.list('characters');
        expect(rows, hasLength(1));
        expect(rows.single['name'], 'Mara');
        expect(rows.single['description'], 'A wandering cartographer.');
      });

      testWidgets('Save a duplicate keeps both', (tester) async {
        await askAboutMara(tester);

        await tester.tap(find.byKey(const Key('same-name-duplicate')));
        await tester.pumpAndSettle();

        expect(popped, isTrue);
        expect(result?.id, isNot('old'));
        expect(await memory.list('characters'), hasLength(2));
      });

      testWidgets('Cancel saves nothing and stays on the card', (tester) async {
        await askAboutMara(tester);

        await tester.tap(find.byKey(const Key('same-name-cancel')));
        await tester.pumpAndSettle();

        expect(popped, isFalse);
        expect(find.text('Use this character'), findsOneWidget);
        final rows = await memory.list('characters');
        expect(rows.single['description'], 'The old Mara.');
      });
    });

    testWidgets('a Markdown card shows no portrait and is saved as imported', (
      tester,
    ) async {
      await pumpImportOnly(tester, files: [fixture('markdown_full.md')]);

      expect(find.byKey(const Key('import-review-portrait')), findsNothing);
      expect(find.text('Mara Vell'), findsOneWidget);
      expect(find.textContaining('A wandering cartographer.'), findsOneWidget);
      expectOnlyReviewButtons();
      // Its warning is not shown.
      expect(find.textContaining('Unsupported section'), findsNothing);

      await useCharacter(tester);
      expect(result?.name, 'Mara Vell');
      final saved = (await tester.runAsync(() => reload(result!.id)))!;
      expect(saved['role'], 'npc');
      expect(saved['provenance']['source_format'], 'markdown');
      expect(saved['extensions']['markdown_sections'], {
        'Secrets': 'Owes the harbor master money.',
      });
    });

    testWidgets('Choose another shows the next card; a cancel keeps it', (
      tester,
    ) async {
      await pumpImportOnly(
        tester,
        files: [jsonFile('Ada'), pngFile('Bryn'), null],
      );
      expect(find.text('Ada'), findsOneWidget);

      await tapAndSettle(tester, 'Choose another');
      expect(picks, 2);
      expect(find.text('Ada'), findsNothing);
      expect(find.text('Bryn'), findsOneWidget);
      expect(find.byKey(const Key('import-review-portrait')), findsOneWidget);

      await tapAndSettle(tester, 'Choose another');
      expect(picks, 3);
      expect(find.text('Bryn'), findsOneWidget);
      expect(find.byKey(const Key('import-review-portrait')), findsOneWidget);
      expectOnlyReviewButtons();

      await useCharacter(tester);
      expect(result?.name, 'Bryn');
      // The test file's database keeps the other tests' characters.
      final names = [
        for (final c in (await tester.runAsync(
          LocalCharacterRepository(database!).list,
        ))!)
          c['name'],
      ];
      expect(names, contains('Bryn'));
      expect(names, isNot(contains('Ada')));
    });

    testWidgets('cancelling the first pick offers a file or a link, and '
        'leaving then saves nothing', (tester) async {
      database = (await tester.runAsync(LocalDatabase.open))!;
      final before = (await tester.runAsync(
        LocalCharacterRepository(database!).list,
      ))!;
      await pumpImportOnly(
        tester,
        files: [],
        store: LocalCampaignStore.fromDatabase(database!),
      );

      expect(picks, 1);
      // The step stays, so a player can import from a link (#973).
      expect(find.byType(CharacterSetupPage), findsOneWidget);
      expect(find.text('Choose a file'), findsOneWidget);
      expect(find.text('Import from link'), findsOneWidget);
      expect(find.text('Use this character'), findsNothing);

      Navigator.of(tester.element(find.byType(CharacterSetupPage))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(CharacterSetupPage), findsNothing);
      expect(popped, isTrue);
      expect(result, isNull);
      final after = (await tester.runAsync(
        LocalCharacterRepository(database!).list,
      ))!;
      expect(after, hasLength(before.length));
    });

    group('a card that cannot be used', () {
      testWidgets('too large', (tester) async {
        await pumpImportOnly(
          tester,
          files: [
            PickedFile(
              name: 'huge.png',
              size: 21 * 1024 * 1024,
              bytes: Uint8List(1),
            ),
          ],
        );
        expectProblem(
          'This file is too large to be a character card (limit 20 MB).',
        );
      });

      testWidgets('a PNG without a card', (tester) async {
        await pumpImportOnly(tester, files: [fixture('png_no_metadata.png')]);
        expectProblem(
          'This file cannot be read as a character card.',
          raw: 'PNG has no embedded',
        );
        expect(find.byKey(const Key('import-review-portrait')), findsNothing);
      });

      testWidgets('a damaged PNG card', (tester) async {
        final png = (PngBuilder()..tEXt('chara', 'not base64 !!!')).build();
        await pumpImportOnly(
          tester,
          files: [PickedFile(name: 'bad.png', size: png.length, bytes: png)],
        );
        expectProblem(
          'This file cannot be read as a character card.',
          raw: 'PNG has no embedded',
        );
      });

      testWidgets('invalid JSON', (tester) async {
        await pumpImportOnly(tester, files: [fixture('json_invalid.json')]);
        expectProblem(
          'This file cannot be read as a character card.',
          raw: 'Invalid JSON',
        );
      });

      testWidgets('bytes that are not UTF-8', (tester) async {
        final bytes = Uint8List.fromList([0xff, 0xfe, 0xfd]);
        await pumpImportOnly(
          tester,
          files: [
            PickedFile(name: 'binary.json', size: bytes.length, bytes: bytes),
          ],
        );
        expectProblem('This file cannot be read as a character card.');
      });

      testWidgets('a file with no bytes', (tester) async {
        await pumpImportOnly(
          tester,
          files: [PickedFile(name: 'empty.json', size: 10)],
        );
        expectProblem('This file cannot be read as a character card.');
      });

      testWidgets('a preview that fails', (tester) async {
        await pumpImportOnly(
          tester,
          files: [jsonFile('Mara')],
          store: FakeCharacterStore(
            preview: () async => throw const FormatException('boom'),
          ),
        );
        expectProblem(
          'This file cannot be read as a character card.',
          raw: 'boom',
        );
      });

      testWidgets('a picker that fails', (tester) async {
        final store = FakeCharacterStore();
        await tester.pumpWidget(
          MaterialApp(
            home: CharacterSetupPage(
              campaignStore: store,
              role: CharacterRole.npc,
              advancedFeatures: false,
              pickFile: () async => throw StateError('no picker'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expectProblem(
          'This file cannot be read as a character card.',
          raw: 'no picker',
        );
      });

      testWidgets('no name', (tester) async {
        await pumpImportOnly(
          tester,
          files: [fixture('json_missing_name.json')],
        );
        expectProblem(
          'This card has no name, so it cannot be used.',
          raw: 'Missing character name',
        );
      });

      for (final narrative in [false, true]) {
        testWidgets('conflicting names (narrative: $narrative)', (
          tester,
        ) async {
          await pumpImportOnly(
            tester,
            files: [fixture('json_conflicts.json')],
            narrative: narrative,
          );
          expectProblem(
            'This card has errors that stop it from being used.',
            raw: 'Conflicting values',
          );
        });
      }

      testWidgets('bad mechanics in a rules campaign', (tester) async {
        await pumpImportOnly(
          tester,
          files: [fixture('json_bad_mechanics.json')],
        );
        expectProblem(
          'This card has errors that stop it from being used.',
          raw: 'Invalid numeric stat',
        );
      });

      testWidgets('Choose another reaches a good card', (tester) async {
        await pumpImportOnly(
          tester,
          // A name no earlier test saved: a saved one is asked about (#974).
          files: [fixture('json_missing_name.json'), jsonFile('Juniper')],
        );
        expectProblem('This card has no name, so it cannot be used.');

        await tapAndSettle(tester, 'Choose another');
        expect(find.byKey(const Key('import-problem')), findsNothing);
        expect(find.text('Juniper'), findsOneWidget);
        expectOnlyReviewButtons();

        await useCharacter(tester);
        expect(result?.name, 'Juniper');
      });
    });

    testWidgets('bad mechanics do not block a narrative campaign', (
      tester,
    ) async {
      await pumpImportOnly(
        tester,
        files: [fixture('json_bad_mechanics.json')],
        narrative: true,
      );

      expect(find.byKey(const Key('import-problem')), findsNothing);
      expect(find.text('Ilse'), findsOneWidget);
      expectOnlyReviewButtons();

      await useCharacter(tester);
      expect(result?.name, 'Ilse');
      final saved = (await tester.runAsync(() => reload(result!.id)))!;
      expect(saved['role'], 'npc');
    });

    testWidgets('editing a saved character keeps the full editor', (
      tester,
    ) async {
      await pumpImportOnly(
        tester,
        files: [jsonFile('Mara')],
        narrative: true,
        initial: {
          'id': 'c1',
          'name': 'Mara',
          'role': 'npc',
          'description': 'A wandering cartographer.',
        },
      );

      expect(picks, 0);
      expect(find.text('Randomize'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Mara'), findsOneWidget);
      expect(find.text('Use this character'), findsNothing);
    });
  });

  group('lorebook places (#356) and lore (#474)', () {
    testWidgets(
      'the short review follows the pick and Use this character saves it',
      (tester) async {
        final memory = MemoryDatabase();
        final bytes = File(
          '../fixtures/character_cards/json_chara_v2_lorebook.json',
        ).readAsBytesSync();
        final file = PickedFile(
          name: 'json_chara_v2_lorebook.json',
          size: bytes.length,
          bytes: bytes,
        );
        SavedCharacter? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await Navigator.of(context).push<SavedCharacter>(
                      MaterialPageRoute(
                        builder: (_) => CharacterSetupPage(
                          campaignStore: LocalCampaignStore.fromDatabase(
                            memory,
                          ),
                          role: CharacterRole.npc,
                          narrative: true,
                          advancedFeatures: false,
                          lorebookSuggester: _PlacesSuggester(),
                          pickFile: () async => file,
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

        final dialog = find.byType(LorebookReviewDialog);
        expect(dialog, findsOneWidget);
        expect(tester.widget<LorebookReviewDialog>(dialog).compact, isTrue);
        // Names only, the places first, then lore, then skipped entries.
        final names = [
          for (final row in tester.widgetList<Padding>(
            find.descendant(
              of: dialog,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Padding &&
                    RegExp(r"lorebook-entry-\d+'").hasMatch('${widget.key}'),
              ),
            ),
          ))
            (row.child as Wrap).children.first,
        ].map((text) => (text as Text).data).toList();
        expect(names, [
          'Ashford Market',
          'Saltgate Road',
          'The Drowned Chapel',
          'Captain Ilsa Brand',
          'The Great Flood',
          'The Tidewardens',
        ]);
        expect(find.text('Keywords: market, Ashford Square'), findsNothing);

        await tester.tap(find.byKey(const Key('lorebook-keep')));
        await tester.pumpAndSettle();
        expect(
          find.text(
            '2 places and 3 lore entries from the lorebook. Places '
            'are hidden until the story reveals them.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Use this character'));
        await tester.pumpAndSettle();
        final saved = (await tester.runAsync(
          () => memory.get('characters', result!.id),
        ))!;
        expect(
          [
            for (final place
                in saved['extensions']['lorebook_review']['places'] as List)
              place['name'],
          ],
          ['Ashford Market', 'Saltgate Road'],
        );
        expect(
          [
            for (final entry
                in saved['extensions']['lorebook_review']['lore'] as List)
              entry['name'],
          ],
          ['The Drowned Chapel', 'Captain Ilsa Brand', 'The Great Flood'],
        );
      },
    );
  });
}

/// Suggests Ashford Market and Saltgate Road as places, The Tidewardens as
/// an entry to skip, and leaves the rest out (lore); asks no model.
class _PlacesSuggester implements LorebookSuggester {
  @override
  Future<Map<int, LorebookChoice>> suggest(
    List<LorebookEntry> entries, {
    required String characterName,
    bool characters = false,
  }) async => {
    0: LorebookChoice.place,
    5: LorebookChoice.place,
    3: LorebookChoice.skip,
  };
}
