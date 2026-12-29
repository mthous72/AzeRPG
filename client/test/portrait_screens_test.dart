// Character portraits on the screens (#1365): the editor, the library, the
// campaign's NPCs and the story, with a portrait, without one and with its
// file missing.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:azerpg_client/screens/campaign_cast_page.dart';
import 'package:azerpg_client/screens/character_library_page.dart';
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/character_portrait.dart';
import 'package:azerpg_client/screens/widgets/characters_view.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/settings/favorite_characters_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:azerpg_client/services/portraits/portrait_check.dart';
import 'package:azerpg_client/services/portraits/portrait_image.dart';
import 'package:azerpg_client/services/portraits/portrait_ref.dart';
import 'package:azerpg_client/services/portraits/portrait_store.dart';
import 'package:azerpg_client/services/turns/turn_record.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/portraits.dart';
import 'support/settle.dart';

const _phone = Size(360, 740);
const _refused = PortraitVerdict.refused;

void main() {
  late MemoryDatabase db;
  late PortraitStore store;
  late String id;

  LocalCampaignStore campaignStore() => LocalCampaignStore(
    campaigns: LocalCampaignRepository(db),
    characters: LocalCharacterRepository(db),
  );

  /// Three characters: with a portrait, with none, and with a missing file.
  Future<void> seed(WidgetTester tester) async {
    db = MemoryDatabase();
    (store, _) = tempPortraits();
    await tester.runAsync(() async {
      id = await store.save(await portraitJpeg());
      await saveCampaignRows(
        db,
        'c',
        campaign: {
          'additional_npc_ids': ['bram'],
        },
      );
      await db.put('characters', 'bram', {
        'id': 'bram',
        'name': 'Bram Oakhand',
        'role': 'npc',
        'description': 'A fisher.',
        'extensions': {portraitKey: 'a' * 64},
      });
      await db.put(
        'characters',
        'npc-c',
        withPortrait((await db.get('characters', 'npc-c'))!, id),
      );
    });
  }

  Future<void> pump(
    WidgetTester tester,
    Widget page, {
    Size size = _phone,
    bool settle = true,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PortraitScope(
        store: store,
        child: RepaintBoundary(
          key: const Key('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: storybookTheme(),
            home: page,
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  /// Writes the screen to the folder in PORTRAIT_SHOTS, to look at.
  Future<void> shot(WidgetTester tester, String name) async {
    final folder = Platform.environment['PORTRAIT_SHOTS'];
    if (folder == null) return;
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('shot')),
      );
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$folder/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  setUpAll(() async {
    if (Platform.environment['PORTRAIT_SHOTS'] == null) return;
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in manifest) {
      final loader = FontLoader((family as Map)['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load((font as Map)['asset'] as String));
      }
      await loader.load();
    }
  });

  Finder label(String name) => find.bySemanticsLabel('Portrait of $name');

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  group('the library', () {
    testWidgets('shows a portrait, or initials without one or its file', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await seed(tester);
      await pump(
        tester,
        CharacterLibraryPage(
          library: CharacterLibraryService(
            db,
            favorites: FavoriteCharactersStore(db),
          ),
          campaignStore: campaignStore(),
        ),
        size: const Size(360, 1100),
      );
      await waitForFinder(tester, label('Edrin'));

      expect(find.text('BO'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('E'), findsNothing);
      expect(label('Bram Oakhand'), findsNothing);
      expect(tester.takeException(), isNull);
      await shot(tester, 'library');
      semantics.dispose();
    });

    testWidgets('exports the PNG card with its portrait', (tester) async {
      await seed(tester);
      final saved = <Uint8List>[];
      await pump(
        tester,
        CharacterLibraryPage(
          library: CharacterLibraryService(db),
          saveFile: (_, bytes) async {
            saved.add(bytes);
            return true;
          },
        ),
        size: const Size(1200, 1600),
      );
      await tester.tap(find.byKey(const Key('library-export-npc-c')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('library-export-png-npc-c')));
      await waitFor(tester, () => saved.isNotEmpty);

      final picture = await tester.runAsync(
        () => preparePortrait(saved.single),
      );
      expect(picture, isNotNull);
    });
  });

  testWidgets('Campaign NPCs shows portraits and initials', (tester) async {
    final semantics = tester.ensureSemantics();
    await seed(tester);
    await tester.runAsync(
      () async => db.put('characters', 'cora', {
        'id': 'cora',
        'name': 'Cora',
        'role': 'npc',
        'description': 'A diver.',
        'extensions': {portraitKey: id},
      }),
    );
    await CampaignCastService(db, characters: campaignStore()).add('c', 'cora');
    await pump(
      tester,
      CampaignCastPage(
        campaignId: 'c',
        cast: CampaignCastService(db, characters: campaignStore()),
      ),
    );
    await waitForFinder(tester, label('Cora'));
    expect(find.text('BO'), findsOneWidget);
    await shot(tester, 'cast');
    semantics.dispose();
  });

  group('the play screen', () {
    Future<void> play(WidgetTester tester) => pump(
      tester,
      ConversationPage(
        campaignId: 'c',
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: HangingProvider.gated(
          turns: [
            const TurnRecord(
              id: 't1',
              playerInput: 'I look out to sea.',
              narration: 'The water is black and still.',
            ),
          ],
        ).client,
        characters: CampaignCharactersService(
          db,
          rules: () async => loadSrdRules(),
        ),
      ),
    );

    testWidgets('shows the cast above the start of the story', (tester) async {
      final semantics = tester.ensureSemantics();
      await seed(tester);
      await play(tester);
      await waitForFinder(tester, label('Edrin'));

      for (final one in ['user-c', 'npc-c', 'bram']) {
        expect(find.byKey(Key('story-portrait-$one')), findsOneWidget);
      }
      expect(find.text('BO'), findsOneWidget);
      await shot(tester, 'story');
      semantics.dispose();
    });

    testWidgets('shows no row when no one has a portrait', (tester) async {
      await seed(tester);
      await tester.runAsync(() async {
        for (final one in ['npc-c', 'bram']) {
          await db.put(
            'characters',
            one,
            withPortrait((await db.get('characters', one))!, null),
          );
        }
      });
      await play(tester);
      await waitForFinder(tester, find.textContaining('black and still'));
      expect(find.byKey(const Key('cast-portraits')), findsNothing);
    });

    testWidgets('Characters shows each portrait', (tester) async {
      final semantics = tester.ensureSemantics();
      await seed(tester);
      final controller = CharactersController(
        campaignId: 'c',
        service: CampaignCharactersService(
          db,
          rules: () async => loadSrdRules(),
        ),
      );
      addTearDown(controller.dispose);
      await tester.runAsync(controller.refresh);
      await pump(
        tester,
        Scaffold(
          body: CharactersView(controller: controller, onClose: () {}),
        ),
      );
      await waitForFinder(tester, label('Edrin'));
      expect(find.byKey(const Key('sheet-portrait-npc-c')), findsOneWidget);
      await shot(tester, 'characters');
      semantics.dispose();
    });
  });

  group('the editor', () {
    Future<PickedFile> picked(
      WidgetTester tester,
      Future<Uint8List> Function() make, {
      String name = 'face.png',
    }) async {
      final bytes = (await tester.runAsync(make))!;
      return PickedFile(name: name, size: bytes.length, bytes: bytes);
    }

    Future<void> tapButton(WidgetTester tester, String key) async {
      await scrollTo(tester, find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pump();
    }

    Map<String, dynamic> character([String? portrait]) => withPortrait({
      'id': 'mara',
      'name': 'Mara',
      'role': 'npc',
      'description': 'A cartographer.',
      'aliases': <String>[],
      'goals': <String>[],
      'personality': <String>[],
      'extensions': <String, dynamic>{},
      'provenance': {
        'source_format': 'manual',
        'source_name': 'mara',
        'imported_at': '2026-12-29T00:00:00Z',
        'repair_status': 'original',
      },
    }, portrait);

    Future<FakeCharacterStore> edit(
      WidgetTester tester, {
      String? portrait,
      PickedFile? picture,
    }) async {
      final saves = FakeCharacterStore();
      await pump(
        tester,
        CharacterSetupPage(
          campaignStore: saves,
          role: CharacterRole.npc,
          narrative: true,
          initial: character(portrait),
          attachLabel: 'Save character',
          pickPicture: () async => picture,
        ),
      );
      return saves;
    }

    Future<Map<String, dynamic>> save(
      WidgetTester tester,
      FakeCharacterStore saves,
    ) async {
      await tester.scrollUntilVisible(
        find.text('Save character'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save character'));
      await waitFor(tester, () => saves.saved.isNotEmpty);
      return saves.saved.single;
    }

    testWidgets('chooses a portrait and saves it', (tester) async {
      await seed(tester);
      final saves = await edit(
        tester,
        picture: await picked(
          tester,
          () => picturePng(color: const ui.Color(0xFF884422)),
        ),
      );
      expect(find.byKey(const Key('remove-portrait')), findsNothing);

      await tapButton(tester, 'choose-portrait');
      await waitForFinder(tester, find.byKey(const Key('remove-portrait')));
      await waitForFinder(tester, find.bySemanticsLabel('Portrait of Mara'));
      await tester.scrollUntilVisible(
        find.byKey(const Key('setup-portrait')),
        -100,
        scrollable: find.byType(Scrollable).first,
      );
      await shot(tester, 'editor');

      final kept = portraitIdOf(await save(tester, saves));
      expect(kept, isNotNull);
      expect(await tester.runAsync(() => store.read(kept!)), isNotNull);
    });

    testWidgets('replaces a portrait', (tester) async {
      await seed(tester);
      final saves = await edit(
        tester,
        portrait: id,
        picture: await picked(
          tester,
          () => picturePng(color: const ui.Color(0xFF884422)),
        ),
      );
      expect(find.text('Change portrait'), findsOneWidget);
      await tapButton(tester, 'choose-portrait');
      await waitFor(
        tester,
        () =>
            tester
                .widget<CharacterPortrait>(
                  find.byKey(const Key('setup-portrait')),
                )
                .picture !=
            null,
      );
      final kept = portraitIdOf(await save(tester, saves));
      expect(kept, isNotNull);
      expect(kept, isNot(id));
    });

    testWidgets('removes a portrait', (tester) async {
      await seed(tester);
      final saves = await edit(tester, portrait: id);
      await tapButton(tester, 'remove-portrait');
      expect(find.text('Choose portrait'), findsOneWidget);
      expect(portraitIdOf(await save(tester, saves)), isNull);
    });

    testWidgets('keeps the portrait when only the text changes', (
      tester,
    ) async {
      await seed(tester);
      final saves = await edit(tester, portrait: id);
      expect(portraitIdOf(await save(tester, saves)), id);
    });

    testWidgets('says why a file is no picture, and keeps the old one', (
      tester,
    ) async {
      await seed(tester);
      final saves = await edit(
        tester,
        portrait: id,
        picture: await picked(tester, () async => utf8.encode('hello')),
      );
      await tapButton(tester, 'choose-portrait');
      await waitForFinder(
        tester,
        find.text('Choose a PNG, JPEG, WebP or GIF picture.'),
      );
      expect(portraitIdOf(await save(tester, saves)), id);
    });

    testWidgets('inside a campaign only its copy changes', (tester) async {
      await seed(tester);
      final before = jsonEncode(await db.get('characters', 'npc-c'));
      final cards = CampaignCards(db);
      Object? saved;
      await pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              saved = await Navigator.of(context).push<SavedCharacter>(
                MaterialPageRoute(
                  builder: (_) => CharacterSetupPage(
                    campaignStore: CampaignCopyStore(
                      campaignStore(),
                      cards,
                      'c',
                      'npc-c',
                    ),
                    role: CharacterRole.npc,
                    narrative: true,
                    initial: jsonDecode(before) as Map<String, dynamic>,
                    attachLabel: 'Save character',
                  ),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tapButton(tester, 'remove-portrait');
      await tester.scrollUntilVisible(
        find.text('Save character'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save character'));
      await waitFor(tester, () => saved != null);

      expect(jsonEncode(await db.get('characters', 'npc-c')), before);
      expect(portraitIdOf(await cards.card('c', 'npc-c')), isNull);
    });

    testWidgets('an imported PNG card keeps its picture', (tester) async {
      await seed(tester);
      final saves = FakeCharacterStore(
        card: CharacterCard(character: character()).toJson(),
      );
      final file = await picked(tester, picturePng, name: 'mara.png');
      await pump(
        tester,
        CharacterSetupPage(
          campaignStore: saves,
          role: CharacterRole.npc,
          narrative: true,
          advancedFeatures: false,
          attachLabel: 'Save character',
          pickFile: () async => file,
        ),
        // It asks for the file at once, and shows progress until it is read.
        settle: false,
      );
      await waitForFinder(tester, find.text('Use this character'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use this character'));
      await waitFor(tester, () => saves.saved.isNotEmpty);
      final kept = portraitIdOf(saves.saved.single);
      expect(await tester.runAsync(() => store.read(kept!)), isNotNull);
    });

    testWidgets('a picture the check refuses is not used (#1372)', (
      tester,
    ) async {
      await seed(tester);
      (store, _) = tempPortraits(check: FakePortraitCheck(_refused));
      final saves = await edit(
        tester,
        picture: await picked(tester, picturePng),
      );
      await tapButton(tester, 'choose-portrait');
      await waitForFinder(tester, find.textContaining('looks sexual'));
      expect(find.byKey(const Key('remove-portrait')), findsNothing);
      await shot(tester, 'refused');
      expect(portraitIdOf(await save(tester, saves)), isNull);
    });

    testWidgets('Fill in from card works after a card whose picture is '
        'refused (#1372)', (tester) async {
      await seed(tester);
      (store, _) = tempPortraits(check: FakePortraitCheck(_refused));
      final file = await picked(tester, picturePng, name: 'charles.png');
      await pump(
        tester,
        CharacterSetupPage(
          campaignStore: FakeCharacterStore(
            card: CharacterCard(
              character: {
                ...character(),
                'name': 'Charles Penske',
                'description': 'Charles Penske is a 21-year-old senior.',
              },
            ).toJson(),
          ),
          role: CharacterRole.npc,
          narrative: true,
          attachLabel: 'Attach character',
          pickFile: () async => file,
        ),
        size: const Size(400, 3000),
      );
      await tester.tap(find.text('Import character card'));
      await waitForFinder(tester, find.textContaining('looks sexual'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '21'), findsNothing);
      await tester.tap(find.byKey(const Key('fill-from-card')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '21'), findsOneWidget);
    });

    testWidgets('a card whose picture is refused is imported without it '
        '(#1372)', (tester) async {
      await seed(tester);
      (store, _) = tempPortraits(check: FakePortraitCheck(_refused));
      final saves = FakeCharacterStore(
        card: CharacterCard(character: character()).toJson(),
      );
      final file = await picked(tester, picturePng, name: 'mara.png');
      await pump(
        tester,
        CharacterSetupPage(
          campaignStore: saves,
          role: CharacterRole.npc,
          narrative: true,
          advancedFeatures: false,
          attachLabel: 'Save character',
          pickFile: () async => file,
        ),
        settle: false,
      );
      await waitForFinder(tester, find.text('Use this character'));
      expect(find.textContaining('looks sexual'), findsOneWidget);
      expect(find.byKey(const Key('import-review-portrait')), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await shot(tester, 'refused-card');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Use this character'));
      await waitFor(tester, () => saves.saved.isNotEmpty);
      expect(portraitIdOf(saves.saved.single), isNull);
    });
  });
}
