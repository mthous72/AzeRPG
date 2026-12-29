// Favorite characters (#787): the star and the Favorites group in the
// pickers, and the library's star and filter.
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/character_library_page.dart';
import 'package:azerpg_client/screens/game_master_creation_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/settings/favorite_characters_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_database.dart';

Map<String, dynamic> _character(String id, String name, String role) => {
  'id': id,
  'name': name,
  'role': role,
  'description': 'Someone called $name.',
  'aliases': <String>[],
  'goals': ['Find the lost bell'],
  'personality': ['Curious'],
  'extensions': <String, dynamic>{},
};

void main() {
  late MemoryDatabase database;
  late FavoriteCharactersStore favorites;
  late CharacterLibraryService library;

  setUp(() {
    database = MemoryDatabase();
    favorites = FavoriteCharactersStore(database);
    library = CharacterLibraryService(database, favorites: favorites);
  });

  Future<void> seed(
    WidgetTester tester, {
    List<String> starred = const [],
  }) => tester.runAsync(() async {
    await database.put(
      'characters',
      'aria',
      _character('aria', 'Aria', 'user'),
    );
    await database.put('characters', 'bea', _character('bea', 'Bea', 'user'));
    await database.put(
      'characters',
      'brann',
      _character('brann', 'Brann', 'npc'),
    );
    await database.put('characters', 'cora', _character('cora', 'Cora', 'npc'));
    // Saved earlier, as after a restart: the store reads them on demand.
    if (starred.isNotEmpty) {
      await database.putSetting(FavoriteCharactersStore.key, starred);
    }
  });

  Future<void> openCreation(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(
          campaignStore: LocalCampaignStore(
            campaigns: LocalCampaignRepository(database),
            characters: LocalCharacterRepository(database),
            snapshots: LocalSnapshotRepository(database),
            settings: LocalSettingsRepository(database),
          ),
          onCreated: (_) {},
          advancedFeatures: false,
          library: library,
          pickFile: () async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openPicker(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String key) =>
      tester.getTopLeft(find.byKey(Key(key))).dy;

  group('character picker', () {
    testWidgets('lists favorites first under a Favorites heading', (
      tester,
    ) async {
      await seed(tester, starred: ['bea']);
      await openCreation(tester);
      await openPicker(tester, 'simple-character');

      expect(find.byKey(const Key('picker-heading-Favorites')), findsOneWidget);
      expect(
        find.byKey(const Key('picker-heading-All characters')),
        findsOneWidget,
      );
      expect(
        top(tester, 'saved-character-bea'),
        lessThan(top(tester, 'saved-character-aria')),
      );
    });

    testWidgets('has no heading when nothing is starred', (tester) async {
      await seed(tester);
      await openCreation(tester);
      await openPicker(tester, 'simple-character');

      expect(find.byKey(const Key('saved-character-aria')), findsOneWidget);
      expect(find.byKey(const Key('picker-heading-Favorites')), findsNothing);
      expect(
        find.byKey(const Key('picker-heading-All characters')),
        findsNothing,
      );
    });

    testWidgets('the star adds a favorite without choosing the character', (
      tester,
    ) async {
      await seed(tester);
      await openCreation(tester);
      await openPicker(tester, 'simple-character');

      await tester.tap(find.byKey(const Key('favorite-bea')));
      await tester.pumpAndSettle();

      expect(favorites.isFavorite('bea'), isTrue);
      expect(find.byKey(const Key('saved-character-aria')), findsOneWidget);
      expect(find.byKey(const Key('picker-heading-Favorites')), findsOneWidget);
      expect(
        top(tester, 'saved-character-bea'),
        lessThan(top(tester, 'saved-character-aria')),
      );

      await tester.tap(find.byKey(const Key('favorite-bea')));
      await tester.pumpAndSettle();
      expect(favorites.isFavorite('bea'), isFalse);
      expect(find.byKey(const Key('picker-heading-Favorites')), findsNothing);
    });

    testWidgets('search covers both groups', (tester) async {
      await seed(tester, starred: ['bea']);
      await openCreation(tester);
      await openPicker(tester, 'simple-character');

      await tester.enterText(find.byType(TextField).last, 'a');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('saved-character-aria')), findsOneWidget);
      expect(find.byKey(const Key('saved-character-bea')), findsOneWidget);
    });

    testWidgets('the NPC picker has stars and its own headings', (
      tester,
    ) async {
      await seed(tester, starred: ['cora']);
      await openCreation(tester);
      await openPicker(tester, 'simple-add-npc');

      expect(find.byKey(const Key('picker-heading-All NPCs')), findsOneWidget);
      expect(
        top(tester, 'saved-character-cora'),
        lessThan(top(tester, 'saved-character-brann')),
      );
      expect(find.byKey(const Key('favorite-brann')), findsOneWidget);
    });
  });

  group('starter characters in a picker', () {
    const starter = 'starter-character-npc-amara-okafor';
    const heading = Key('picker-heading-Starter characters');

    Future<void> addStarter(WidgetTester tester) => tester.runAsync(
      () => database.put(
        'characters',
        starter,
        _character(starter, 'Amara', 'npc'),
      ),
    );

    void expectLast(WidgetTester tester, String prefix) {
      final headingTop = tester.getTopLeft(find.byKey(heading)).dy;
      expect(top(tester, '$prefix-brann'), lessThan(headingTop));
      expect(top(tester, '$prefix-cora'), lessThan(headingTop));
      expect(top(tester, '$prefix-$starter'), greaterThan(headingTop));
    }

    testWidgets('come last on the new campaign page', (tester) async {
      await seed(tester);
      await addStarter(tester);
      await openCreation(tester);
      await openPicker(tester, 'simple-add-npc');
      expectLast(tester, 'saved-character');

      // A starred one is a favorite like any other.
      await tester.tap(find.byKey(const Key('favorite-$starter')));
      await tester.pumpAndSettle();
      expect(find.byKey(heading), findsNothing);
      expect(
        top(tester, 'saved-character-$starter'),
        lessThan(top(tester, 'saved-character-brann')),
      );
    });

    testWidgets('come last when directing a story', (tester) async {
      await seed(tester);
      await addStarter(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: GameMasterCreationPage(
            campaignStore: LocalCampaignStore(
              campaigns: LocalCampaignRepository(database),
              characters: LocalCharacterRepository(database),
            ),
            onCreated: (_) {},
            library: library,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openPicker(tester, 'gm-add-npc');
      expectLast(tester, 'saved-character');
    });
  });

  group('library page', () {
    Future<void> openLibrary(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(1200, 1600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterLibraryPage(
            library: library,
            saveFile: (name, bytes) async => true,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('the star toggles a favorite', (tester) async {
      await seed(tester);
      await openLibrary(tester);

      await tester.tap(find.byKey(const Key('favorite-brann')));
      await tester.pumpAndSettle();
      expect(favorites.isFavorite('brann'), isTrue);
      expect(find.byTooltip('Remove Brann from favorites'), findsOneWidget);
    });

    testWidgets('Favorites only filters the list', (tester) async {
      await seed(tester, starred: ['cora']);
      await openLibrary(tester);
      expect(find.byKey(const Key('library-brann')), findsOneWidget);

      await tester.tap(find.byKey(const Key('library-favorites-only')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('library-brann')), findsNothing);
      expect(find.byKey(const Key('library-cora')), findsOneWidget);
    });

    testWidgets('Favorites only says so when none are starred', (tester) async {
      await seed(tester);
      await openLibrary(tester);

      await tester.tap(find.byKey(const Key('library-favorites-only')));
      await tester.pumpAndSettle();
      expect(find.textContaining('No favorite characters yet'), findsOneWidget);
    });
  });
}
