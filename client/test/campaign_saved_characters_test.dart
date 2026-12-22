// The new campaign page offers the characters saved on this device (#736):
// each character button lists the saved characters of its role not already
// in the campaign, with a first row for a new one.
import 'dart:convert';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart'
    show characterCopiesKey;
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_database.dart';
import 'support/png_fixtures.dart';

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
  late List<PickedFile> files;

  setUp(() {
    files = [];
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
      'characters',
      'aria',
      _character('aria', 'Aria', 'user'),
    );
    await database.put(
      'characters',
      'brann',
      _character('brann', 'Brann', 'npc'),
    );
    await database.put('characters', 'cora', _character('cora', 'Cora', 'npc'));
  });

  Future<void> open(WidgetTester tester, {bool advanced = false}) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(
          campaignStore: store,
          onCreated: (campaign) => created = campaign,
          advancedFeatures: advanced,
          library: CharacterLibraryService(database),
          // Counts the file picks; with no file the pick is cancelled.
          pickFile: () async {
            picks++;
            return files.isEmpty ? null : files.removeAt(0);
          },
        ),
      ),
    );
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

  Future<Map<String, dynamic>> row(
    WidgetTester tester,
    String table,
    String id,
  ) async => (await tester.runAsync(() => database.get(table, id)))!;

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  /// Sets the editor's [label] field to [value] and saves.
  Future<void> editField(
    WidgetTester tester,
    String label,
    String value,
  ) async {
    await tester.ensureVisible(field(label));
    await tester.enterText(field(label), value);
    await tester.pump();
    await tap(tester, find.text('Save character'));
  }

  Future<void> chooseAriaAndBrann(WidgetTester tester) async {
    await tapKey(tester, 'simple-character');
    await tapKey(tester, 'saved-character-aria');
    await tapKey(tester, 'simple-add-npc');
    await tapKey(tester, 'saved-character-brann');
  }

  testWidgets(
    'createCampaign keeps only members\' copies, and a lone edited NPC '
    'plays as the player',
    (tester) async {
      await seed(tester);
      final campaign = (await tester.runAsync(() async {
        final created = await store.createCampaign(
          title: 'Solo',
          premise: '',
          userCharacterId: 'brann',
          characterCopies: {
            'brann': _character('other-id', 'Brann Edited', 'npc'),
            'cora': _character('cora', 'Cora Edited', 'npc'),
          },
        );
        return database.get('campaigns', created.id);
      }))!;
      final copies = campaign[characterCopiesKey] as Map;
      expect(copies.keys, ['brann']);
      expect((copies['brann'] as Map)['name'], 'Brann Edited');
      expect((copies['brann'] as Map)['id'], 'brann');
      expect((copies['brann'] as Map)['role'], 'user');
      expect((await row(tester, 'characters', 'brann'))['name'], 'Brann');
    },
  );

  group('Edit (#736)', () {
    testWidgets(
      'edits a reused character for this campaign only, saving no new one',
      (tester) async {
        await seed(tester);
        await open(tester);
        await chooseAriaAndBrann(tester);

        await tapKey(tester, 'simple-npc-edit-0');
        expect(find.text('Edit Brann'), findsOneWidget);
        await editField(tester, 'Name', 'Brann the Bold');
        expect(find.byType(CharacterSetupPage), findsNothing);
        expect(find.text('Brann the Bold'), findsOneWidget);

        await tapKey(tester, 'simple-play');
        final campaign = await row(tester, 'campaigns', created!.id);
        expect(campaign['primary_npc_id'], 'brann');
        final copies = campaign[characterCopiesKey] as Map;
        expect(copies.keys, ['brann']);
        expect((copies['brann'] as Map)['name'], 'Brann the Bold');
        expect((copies['brann'] as Map)['id'], 'brann');
        // The saved character is unchanged and no character was added.
        expect((await row(tester, 'characters', 'brann'))['name'], 'Brann');
        expect(await characterRows(tester), 3);
      },
    );

    testWidgets('edits an imported card', (tester) async {
      await open(tester);
      final bytes = utf8.encode(jsonEncode(charaCardV2(name: 'Mara')));
      files.add(
        PickedFile(name: 'mara.json', size: bytes.length, bytes: bytes),
      );
      await tapKey(tester, 'simple-character');
      await tap(tester, find.text('Use this character'));
      expect(await characterRows(tester), 1);

      await tapKey(tester, 'simple-character-edit');
      await editField(tester, 'Name', 'Mara Vell');
      await tapKey(tester, 'simple-play');

      final campaign = await row(tester, 'campaigns', created!.id);
      final id = campaign['user_character_id'] as String;
      expect(
        ((campaign[characterCopiesKey] as Map)[id] as Map)['name'],
        'Mara Vell',
      );
      expect((await row(tester, 'characters', id))['name'], 'Mara');
      expect(await characterRows(tester), 1);
    });

    testWidgets('a name another chosen character has keeps the editor open', (
      tester,
    ) async {
      await seed(tester);
      await open(tester);
      await chooseAriaAndBrann(tester);

      await tapKey(tester, 'simple-npc-edit-0');
      await editField(tester, 'Name', 'aria');
      expect(find.byType(CharacterSetupPage), findsOneWidget);
      expect(find.textContaining('already'), findsOneWidget);
    });

    testWidgets('a removed NPC leaves no copy', (tester) async {
      await seed(tester);
      await open(tester);
      await chooseAriaAndBrann(tester);
      await tapKey(tester, 'simple-npc-edit-0');
      await editField(tester, 'Name', 'Brann the Bold');
      await tapKey(tester, 'simple-npc-remove-0');

      await tapKey(tester, 'simple-play');
      final campaign = await row(tester, 'campaigns', created!.id);
      expect(campaign[characterCopiesKey], isNull);
    });

    testWidgets('with Advanced features on, Edit then Create keeps the edit', (
      tester,
    ) async {
      await seed(tester);
      await open(tester, advanced: true);
      await tap(tester, find.text('Set up').first);
      await tapKey(tester, 'saved-character-aria');

      await tapKey(tester, 'setup-edit-user');
      await editField(tester, 'Name', 'Aria Swift');
      expect(find.text('Aria Swift'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Campaign title'),
        'Bells',
      );
      await tap(tester, find.text('Create and play'));
      final campaign = await row(tester, 'campaigns', created!.id);
      expect(
        ((campaign[characterCopiesKey] as Map)['aria'] as Map)['name'],
        'Aria Swift',
      );
      expect((await row(tester, 'characters', 'aria'))['name'], 'Aria');
      expect(await characterRows(tester), 3);
    });
  });

  testWidgets('plays with a saved character and saved NPCs, saving no copy', (
    tester,
  ) async {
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
    final campaign = (await tester.runAsync(
      () => database.get('campaigns', created!.id),
    ))!;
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
      find.byKey(const Key('saved-character-search')),
      'cor',
    );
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

  testWidgets('with every saved NPC chosen, Add another imports at once', (
    tester,
  ) async {
    await tester.runAsync(
      () => database.put(
        'characters',
        'brann',
        _character('brann', 'Brann', 'npc'),
      ),
    );
    await open(tester);

    await tapKey(tester, 'simple-add-npc');
    await tapKey(tester, 'saved-character-brann');
    await tapKey(tester, 'simple-add-npc');
    expect(find.text('Choose an NPC'), findsNothing);
    expect(picks, 1);
  });

  testWidgets('with Advanced features on, Set up offers saved characters', (
    tester,
  ) async {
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

  testWidgets('with Advanced features on, several NPCs join the cast', (
    tester,
  ) async {
    await seed(tester);
    await tester.runAsync(
      () => database.put('characters', 'dex', _character('dex', 'Dex', 'npc')),
    );
    await open(tester, advanced: true);
    // Nothing to join until there is a player character and a main NPC.
    expect(find.byKey(const Key('setup-add-npc')), findsNothing);
    await tap(tester, find.text('Set up').first);
    await tapKey(tester, 'saved-character-aria');
    await tap(tester, find.text('Set up'));
    await tapKey(tester, 'saved-character-brann');
    await tapKey(tester, 'setup-add-npc');
    // The main NPC is not offered again.
    expect(find.byKey(const Key('saved-character-brann')), findsNothing);
    await tapKey(tester, 'saved-character-cora');
    await tapKey(tester, 'setup-add-npc');
    await tapKey(tester, 'saved-character-dex');
    expect(find.byKey(const Key('setup-other-npc-1')), findsOneWidget);
    await tapKey(tester, 'setup-other-npc-remove-0');
    await tapKey(tester, 'setup-add-npc');
    await tapKey(tester, 'saved-character-cora');
    await tester.enterText(
      find.widgetWithText(TextField, 'Campaign title'),
      'A crowd',
    );
    await tap(tester, find.text('Create and play'));

    final campaign = await row(tester, 'campaigns', created!.id);
    expect(campaign['primary_npc_id'], 'brann');
    expect(campaign['additional_npc_ids'], ['dex', 'cora']);
  });
}
