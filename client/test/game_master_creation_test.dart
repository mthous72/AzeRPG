// New campaign › Direct a story (#781): the first choice, the NPC cards, the
// three openings, the limits, and the story that is saved.
import 'dart:convert';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/game_master_creation_page.dart';
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/campaigns/relationship_kind_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/same_name.dart';
import 'support/memory_database.dart';
import 'support/png_fixtures.dart';

LocalCampaignStore _storeOn(MemoryDatabase db) => LocalCampaignStore(
  campaigns: LocalCampaignRepository(db),
  characters: LocalCharacterRepository(db),
  snapshots: LocalSnapshotRepository(db),
  settings: LocalSettingsRepository(db),
  database: db,
);

PickedFile _card(String name, {List<String> alternates = const []}) {
  final bytes = utf8.encode(
    jsonEncode(
      charaCardV2(
        name: name,
        data: {
          'first_mes': '{{char}} greets {{user}}.',
          if (alternates.isNotEmpty) 'alternate_greetings': alternates,
        },
      ),
    ),
  );
  return PickedFile(
    name: '${name.toLowerCase().trim()}.json',
    size: bytes.length,
    bytes: bytes,
  );
}

void main() {
  late MemoryDatabase database;
  late LocalCampaignStore store;
  late List<PickedFile> files;
  CampaignSummary? created;

  setUp(() {
    database = MemoryDatabase();
    store = _storeOn(database);
    files = [];
    created = null;
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: GameMasterCreationPage(
          campaignStore: store,
          relationshipKind: RelationshipKindService(database),
          onCreated: (campaign) => created = campaign,
          pickFile: () async => files.isEmpty ? null : files.removeAt(0),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> addNpc(WidgetTester tester, PickedFile file) async {
    files.add(file);
    await tapKey(tester, const Key('gm-add-npc'));
    final use = find.text('Use this character');
    await tester.ensureVisible(use);
    await tester.pumpAndSettle();
    await tester.tap(use);
    await tester.pumpAndSettle();
    // A name already saved is asked about (#974): keep both, so the
    // campaign's own check on names is what is tested.
    await answerSameName(tester);
    expect(find.byType(CharacterSetupPage), findsNothing);
  }

  bool startEnabled(WidgetTester tester) =>
      tester
          .widget<ButtonStyleButton>(find.byKey(const Key('gm-start')))
          .onPressed !=
      null;

  Future<Map<String, dynamic>> start(WidgetTester tester) async {
    await tapKey(tester, const Key('gm-start'));
    expect(created, isNotNull);
    return (await database.get('campaigns', created!.id))!;
  }

  group('the first choice', () {
    Future<void> openChoice(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NewCampaignKindPage(
            play: (_) => const Scaffold(body: Text('play page')),
            direct: (_) => const Scaffold(body: Text('direct page')),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('offers both ways', (tester) async {
      await openChoice(tester);
      expect(find.text('Play a character'), findsOneWidget);
      expect(find.text('Direct a story'), findsOneWidget);
    });

    testWidgets('Play a character opens the page it was given', (tester) async {
      await openChoice(tester);
      await tester.tap(find.byKey(const Key('new-campaign-play')));
      await tester.pumpAndSettle();
      expect(find.text('play page'), findsOneWidget);
    });

    testWidgets('Direct a story opens the directing page', (tester) async {
      await openChoice(tester);
      await tester.tap(find.byKey(const Key('new-campaign-direct')));
      await tester.pumpAndSettle();
      expect(find.text('direct page'), findsOneWidget);
    });

    testWidgets('is readable by a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await openChoice(tester);
      expect(
        tester.getSemantics(find.byKey(const Key('new-campaign-direct'))),
        matchesSemantics(
          label:
              'Direct a story\nYou are the game master. Choose the '
              'characters and direct what happens. You do not play a '
              'character.',
          hasTapAction: true,
          hasFocusAction: true,
          isButton: true,
          isFocusable: true,
          hasEnabledState: true,
          hasSelectedState: true,
          isEnabled: true,
        ),
      );
      handle.dispose();
    });
  });

  group('Direct a story', () {
    testWidgets('has no character of your own, and a play style (#784)', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Your character'), findsNothing);
      expect(find.text('Add an NPC'), findsOneWidget);
      // Story (no dice) is the default; D&D 5e is the other choice.
      expect(find.byKey(const Key('play-style-choice')), findsOneWidget);
      expect(find.text('Story (no dice)'), findsOneWidget);
      expect(find.text('D&D 5e'), findsOneWidget);
      expect(find.textContaining('The story alone decides'), findsOneWidget);
      expect(find.text('Rules'), findsNothing);
      expect(find.textContaining('Relationship'), findsNothing);
    });

    testWidgets('plays D&D 5e when that is chosen (#784)', (tester) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      await tapKey(tester, const Key('play-style-choice'));
      await tester.tap(find.text('D&D 5e'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Dice checks'), findsOneWidget);
      final row = await start(tester);
      expect(row['play_style'], 'rules');
      expect(row['story_kind'], 'game_master');
    });

    testWidgets('a relationship story can play D&D 5e too (#784)', (
      tester,
    ) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      await tapKey(tester, const Key('gm-relationship'));
      await tester.tap(find.text('D&D 5e'));
      await tester.pumpAndSettle();
      final row = await start(tester);
      expect(row['campaign_type'], 'relationship');
      expect(row['play_style'], 'rules');
    });

    testWidgets('a relationship story has a kind (#1146)', (tester) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      await tapKey(tester, const Key('gm-relationship'));
      // Neither card has an age.
      expect(find.textContaining('need an adult age'), findsOneWidget);
      await tapKey(tester, const Key('relationship-kind-rivalry'));
      final row = await start(tester);
      expect(row['relationship_kind'], 'rivalry');
      final service = RelationshipKindService(database);
      await service.setStatus(created!.id, 'enemies');
      expect((await service.load(created!.id))!.status, 'enemies');
    });

    testWidgets('the play style choice is labelled for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(
        tester.getSemantics(find.byKey(const Key('play-style-choice'))).label,
        allOf(contains('Play style'), contains('The story alone decides')),
      );
      handle.dispose();
    });

    testWidgets('needs two NPCs, and says why', (tester) async {
      await open(tester);
      expect(startEnabled(tester), isFalse);
      expect(find.text('Choose at least 2 NPCs: add 2 more.'), findsOneWidget);

      await addNpc(tester, _card('Brann'));
      expect(startEnabled(tester), isFalse);
      expect(find.text('Choose at least 2 NPCs: add 1 more.'), findsOneWidget);

      await addNpc(tester, _card('Cora'));
      expect(startEnabled(tester), isTrue);
      expect(find.byKey(const Key('gm-problem')), findsNothing);
    });

    testWidgets('stops at the cap and says so', (tester) async {
      await open(tester);
      for (var i = 0; i < 6; i++) {
        await addNpc(tester, _card('Npc${String.fromCharCode(65 + i)}'));
      }
      expect(find.byKey(const Key('gm-npcs-full')), findsOneWidget);
      expect(
        tester
            .widget<ButtonStyleButton>(find.byKey(const Key('gm-add-npc')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('does not take two NPCs with one name', (tester) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('brann'));
      expect(find.byKey(const Key('gm-npc-1')), findsNothing);
      expect(find.textContaining('already called'), findsOneWidget);
    });

    testWidgets('removing an NPC takes the start away again', (tester) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      await tapKey(tester, const Key('gm-npc-remove-1'));
      expect(startEnabled(tester), isFalse);
    });

    group('Edit (#968)', () {
      Future<void> editName(WidgetTester tester, int index, String name) async {
        await tapKey(tester, Key('gm-npc-edit-$index'));
        final field = find.widgetWithText(TextFormField, 'Name');
        await tester.ensureVisible(field);
        await tester.enterText(field, name);
        await tester.pump();
        final save = find.text('Save NPC');
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.pumpAndSettle();
      }

      testWidgets('edits the second NPC for this story only', (tester) async {
        await open(tester);
        await addNpc(tester, _card('Brann'));
        await addNpc(tester, _card('Cora'));
        await tapKey(tester, const Key('gm-npc-edit-1'));
        expect(find.text('Edit Cora'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await editName(tester, 1, 'Cora the Wise');
        expect(find.byType(CharacterSetupPage), findsNothing);
        expect(find.text('Cora the Wise'), findsWidgets);

        final row = await start(tester);
        final others = row['additional_npc_ids'] as List;
        final copies = row['character_copies'] as Map;
        expect(copies.keys, [others.single]);
        expect((copies[others.single] as Map)['name'], 'Cora the Wise');
        expect(created!.title, 'Brann and Cora the Wise');
      });

      testWidgets('refuses a name another NPC has', (tester) async {
        await open(tester);
        await addNpc(tester, _card('Brann'));
        await addNpc(tester, _card('Cora'));
        await editName(tester, 1, 'brann');
        expect(find.byType(CharacterSetupPage), findsOneWidget);
        expect(find.textContaining('already'), findsOneWidget);
      });

      testWidgets('a removed NPC leaves no copy', (tester) async {
        await open(tester);
        await addNpc(tester, _card('Brann'));
        await addNpc(tester, _card('Cora'));
        await addNpc(tester, _card('Dax'));
        await editName(tester, 2, 'Dax the Bold');
        await tapKey(tester, const Key('gm-npc-remove-2'));
        final row = await start(tester);
        expect(row['character_copies'], isNull);
      });
    });

    testWidgets('saves a game master story with the cast and no player', (
      tester,
    ) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      final row = await start(tester);

      expect(row['story_kind'], 'game_master');
      expect(row.containsKey('user_character_id'), isFalse);
      expect(row['play_style'], 'narrative');
      expect(row['campaign_type'] ?? 'adventure', 'adventure');
      expect(created!.title, 'Brann and Cora');
      final primary = (await database.get(
        'characters',
        row['primary_npc_id'] as String,
      ))!;
      expect(primary['name'], 'Brann');
      final others = row['additional_npc_ids'] as List;
      expect(others, hasLength(1));
      expect(
        (await database.get('characters', others.single as String))!['name'],
        'Cora',
      );
    });

    testWidgets('follows a relationship between the first two by default', (
      tester,
    ) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      expect(find.byKey(const Key('gm-relationship')), findsNothing);
      await addNpc(tester, _card('Cora'));
      await addNpc(tester, _card('Dax'));
      await tapKey(tester, const Key('gm-relationship'));

      expect(find.byKey(const Key('gm-pair-first')), findsOneWidget);
      expect(find.byKey(const Key('gm-pair-second')), findsOneWidget);
      final row = await start(tester);

      expect(row['story_kind'], 'game_master');
      expect(row['campaign_type'], 'relationship');
      final names = <String, String>{
        for (final id in [
          row['primary_npc_id'],
          ...row['additional_npc_ids'] as List,
        ])
          id as String:
              (await database.get('characters', id))!['name'] as String,
      };
      expect(names[row['primary_npc_id']], 'Brann');
      expect(names[row['relationship_partner_id']], 'Cora');
      expect(row['additional_npc_ids'], hasLength(2));
    });

    testWidgets('follows the pair that was chosen, led by the first', (
      tester,
    ) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      await addNpc(tester, _card('Dax'));
      await tapKey(tester, const Key('gm-relationship'));

      await tapKey(tester, const Key('gm-pair-first'));
      await tester.tap(find.text('Dax').last);
      await tester.pumpAndSettle();
      await tapKey(tester, const Key('gm-pair-second'));
      await tester.tap(find.text('Cora').last);
      await tester.pumpAndSettle();
      expect(find.text('In the relationship'), findsNWidgets(2));
      final row = await start(tester);

      Future<String> nameOf(Object? id) async =>
          (await database.get('characters', id as String))!['name'] as String;
      expect(await nameOf(row['primary_npc_id']), 'Dax');
      expect(await nameOf(row['relationship_partner_id']), 'Cora');
      expect(
        row['additional_npc_ids'],
        contains(row['relationship_partner_id']),
      );
      expect(
        [for (final id in row['additional_npc_ids'] as List) await nameOf(id)]
          ..sort(),
        ['Brann', 'Cora'],
      );
    });

    testWidgets('removing an NPC puts the pair back to the first two', (
      tester,
    ) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      await tapKey(tester, const Key('gm-relationship'));
      await tapKey(tester, const Key('gm-npc-remove-1'));
      expect(find.byKey(const Key('gm-relationship')), findsNothing);
      expect(find.byKey(const Key('gm-pair-first')), findsNothing);
      await addNpc(tester, _card('Dax'));
      final row = await start(tester);
      expect(row['campaign_type'] ?? 'adventure', 'adventure');
      expect(row.containsKey('relationship_partner_id'), isFalse);
    });

    testWidgets('keeps a title that was typed', (tester) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      await tester.enterText(find.byKey(const Key('gm-title')), 'The Quay');
      await start(tester);
      expect(created!.title, 'The Quay');
    });
  });

  group('the openings', () {
    testWidgets('let the model open: no premise, no greeting', (tester) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      final row = await start(tester);
      expect(row['premise'], '');
      expect(row.containsKey('opening_greeting'), isFalse);
    });

    testWidgets('write the opening: needs text, saved as the premise', (
      tester,
    ) async {
      await open(tester);
      await addNpc(tester, _card('Brann'));
      await addNpc(tester, _card('Cora'));
      await tapKey(tester, const Key('gm-opening-premise'));
      expect(startEnabled(tester), isFalse);
      expect(find.textContaining('Write how the story opens'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('gm-premise')),
        'A storm closes the harbor.',
      );
      await tester.pumpAndSettle();
      expect(startEnabled(tester), isTrue);
      final row = await start(tester);
      expect(row['premise'], 'A storm closes the harbor.');
      expect(row.containsKey('opening_greeting'), isFalse);
    });

    testWidgets(
      'use a card greeting: the first NPC\'s, with another NPC in {{user}}',
      (tester) async {
        await open(tester);
        await addNpc(
          tester,
          _card('Brann', alternates: ['Brann waves at {{user}}.']),
        );
        await addNpc(tester, _card('Cora'));
        await tapKey(tester, const Key('gm-opening-greeting'));

        expect(find.text('Brann greets Cora.'), findsOneWidget);
        expect(find.text('Brann waves at Cora.'), findsOneWidget);
        await tapKey(tester, const Key('gm-greeting-1'));
        final row = await start(tester);
        expect(row['premise'], '');
        expect(row['opening_greeting'], 1);
      },
    );

    testWidgets('the card greeting is offered only when there is one', (
      tester,
    ) async {
      await open(tester);
      expect(find.byKey(const Key('gm-opening-greeting')), findsNothing);
      await addNpc(tester, _card('Brann'));
      expect(find.byKey(const Key('gm-opening-greeting')), findsOneWidget);
    });
  });

  group('on a narrow screen', () {
    testWidgets('fits a phone at large text, and Start is reachable', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        MaterialApp(
          home: GameMasterCreationPage(
            campaignStore: store,
            onCreated: (campaign) => created = campaign,
            pickFile: () async => files.isEmpty ? null : files.removeAt(0),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('gm-start')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gm-start')), findsOneWidget);
      expect(find.byKey(const Key('gm-problem')), findsOneWidget);
      // The play style choice fits too, as in the player flow (#784).
      expect(find.byKey(const Key('play-style-choice')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the list of campaigns', () {
    test('marks a directed story', () {
      const directed = CampaignSummary(
        id: 'a',
        title: 'A',
        storyKind: 'game_master',
        cast: ['Brann'],
      );
      const played = CampaignSummary(id: 'b', title: 'B', cast: ['Ari']);
      final now = DateTime.utc(2026, 12, 16);
      expect(campaignDetails(directed, now), 'Directed story · Brann');
      expect(campaignDetails(played, now), 'Ari');
    });

    test('a saved story reads back as directed', () async {
      final db = MemoryDatabase();
      await db.put('characters', 'a', {
        'id': 'a',
        'name': 'Brann',
        'role': 'npc',
        'description': 'x',
      });
      await db.put('characters', 'b', {
        'id': 'b',
        'name': 'Cora',
        'role': 'npc',
        'description': 'x',
      });
      final summary = await _storeOn(db).createGameMasterStory(
        title: 'T',
        premise: '',
        primaryNpcId: 'a',
        additionalNpcIds: ['b'],
      );
      final listed = (await _storeOn(
        db,
      ).listCampaigns()).singleWhere((c) => c.id == summary.id);
      expect(listed.isGameMaster, isTrue);
      expect(listed.cast, ['Brann', 'Cora']);
    });
  });
}
