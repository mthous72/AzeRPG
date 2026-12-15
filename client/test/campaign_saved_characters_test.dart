// The new campaign page offers the characters saved on this device (#736):
// each character button lists the saved characters of its role not already
// in the campaign, with a first row for a new one.
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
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
  late LocalCampaignStore store;
  CampaignSummary? created;
  var picks = 0;

  setUp(() {
    database = MemoryDatabase();
    store = LocalCampaignStore(
      campaigns: LocalCampaignRepository(database),
      characters: LocalCharacterRepository(database),
      snapshots: LocalSnapshotRepository(database),
      settings: LocalSettingsRepository(database),
    );
    created = null;
    picks = 0;
  });

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
        await database.put(
            'characters', 'aria', _character('aria', 'Aria', 'user'));
        await database.put(
            'characters', 'brann', _character('brann', 'Brann', 'npc'));
        await database.put(
            'characters', 'cora', _character('cora', 'Cora', 'npc'));
      });

  Future<void> open(WidgetTester tester, {bool advanced = false}) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: CampaignCreationPage(
        campaignStore: store,
        onCreated: (campaign) => created = campaign,
        advancedFeatures: advanced,
        library: CharacterLibraryService(database),
        // Counts the file picks; cancelling pops the import step.
        pickFile: () async {
          picks++;
          return null;
        },
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) =>
      tap(tester, find.byKey(Key(key)));

  Future<int> characterRows(WidgetTester tester) async =>
      (await tester.runAsync(() => database.list('characters')))!.length;

  testWidgets('plays with a saved character and saved NPCs, saving no copy',
      (tester) async {
    await seed(tester);
    await open(tester);

    await tapKey(tester, 'simple-character');
    expect(find.text('Choose your character'), findsOneWidget);
    expect(find.text('Import a new card'), findsOneWidget);
    // Only player characters are offered for the player.
    expect(find.byKey(const Key('saved-character-aria')), findsOneWidget);
    expect(find.byKey(const Key('saved-character-brann')), findsNothing);
    await tapKey(tester, 'saved-character-aria');
    expect(find.byType(CharacterSetupPage), findsNothing);
    expect(find.text('Aria'), findsOneWidget);

    await tapKey(tester, 'simple-add-npc');
    expect(find.text('Choose an NPC'), findsOneWidget);
    expect(find.byKey(const Key('saved-character-aria')), findsNothing);
    await tapKey(tester, 'saved-character-brann');

    // An NPC already in the campaign is not offered again.
    await tapKey(tester, 'simple-add-npc');
    expect(find.byKey(const Key('saved-character-brann')), findsNothing);
    await tapKey(tester, 'saved-character-cora');
    expect(find.byKey(const Key('simple-npc-1')), findsOneWidget);

    await tapKey(tester, 'simple-play');
    expect(created, isNotNull);
    expect(picks, 0);
    final campaign =
        (await tester.runAsync(() => database.get('campaigns', created!.id)))!;
    expect(campaign['user_character_id'], 'aria');
    expect(campaign['primary_npc_id'], 'brann');
    expect(campaign['additional_npc_ids'], ['cora']);
    expect(await characterRows(tester), 3);
  });

  testWidgets('the first row imports a new card', (tester) async {
    await seed(tester);
    await open(tester);

    await tapKey(tester, 'simple-character');
    await tapKey(tester, 'saved-character-new');
    expect(picks, 1);
  });

  testWidgets('cancelling the list chooses nothing', (tester) async {
    await seed(tester);
    await open(tester);

    await tapKey(tester, 'simple-character');
    await tap(tester, find.text('Cancel'));
    expect(picks, 0);
    expect(find.text('Import a character card'), findsOneWidget);
  });

  testWidgets('the search narrows the saved NPCs', (tester) async {
    await seed(tester);
    await open(tester);

    await tapKey(tester, 'simple-add-npc');
    await tester.enterText(
        find.byKey(const Key('saved-character-search')), 'cor');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('saved-character-brann')), findsNothing);
    expect(find.byKey(const Key('saved-character-cora')), findsOneWidget);
    // The first row stays whatever the search.
    expect(find.byKey(const Key('saved-character-new')), findsOneWidget);
  });

  testWidgets('with none saved, the button imports at once', (tester) async {
    await open(tester);

    await tapKey(tester, 'simple-character');
    expect(find.text('Choose your character'), findsNothing);
    expect(picks, 1);
  });

  testWidgets('with every saved NPC chosen, Add another imports at once',
      (tester) async {
    await tester.runAsync(() => database.put(
        'characters', 'brann', _character('brann', 'Brann', 'npc')));
    await open(tester);

    await tapKey(tester, 'simple-add-npc');
    await tapKey(tester, 'saved-character-brann');
    await tapKey(tester, 'simple-add-npc');
    expect(find.text('Choose an NPC'), findsNothing);
    expect(picks, 1);
  });

  testWidgets('with Advanced features on, Set up offers saved characters',
      (tester) async {
    await seed(tester);
    await open(tester, advanced: true);

    await tap(tester, find.text('Set up').first);
    expect(find.text('Choose your character'), findsOneWidget);
    expect(find.text('Create or import a new one'), findsOneWidget);
    await tapKey(tester, 'saved-character-aria');
    expect(find.byType(CharacterSetupPage), findsNothing);
    expect(find.text('Aria'), findsOneWidget);

    await tap(tester, find.text('Set up'));
    expect(find.text('Choose an NPC'), findsOneWidget);
    await tapKey(tester, 'saved-character-new');
    expect(find.byType(CharacterSetupPage), findsOneWidget);
  });
}
