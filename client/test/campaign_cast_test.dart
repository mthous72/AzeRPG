// A campaign's other NPCs (#246): the player adds saved NPCs to a campaign
// beside its primary NPC, the prompt describes them, turns may change
// their hit points, conditions, memories and relationships, and bundles
// carry them.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_cast_page.dart';
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

Map<String, dynamic> npc(String id, String name,
        {String description = 'A fisher.',
        String role = 'npc',
        Map<String, dynamic>? mechanical}) =>
    {
      'id': id,
      'name': name,
      'role': role,
      'description': description,
      'aliases': ['Old $name'],
      'personality': ['Gruff'],
      'goals': ['Mend the nets'],
      if (mechanical != null) 'mechanical': mechanical,
    };

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

MechanicalState hp(int current, int maximum,
        {List<String> conditions = const []}) =>
    MechanicalState.validate({
      'hit_points_current': current,
      'hit_points_maximum': maximum,
      'conditions': conditions,
    });

Scene scene(String title, {String objective = 'Cross the bay.'}) =>
    Scene.validate({'title': title, 'objective': objective});

Future<MemoryDatabase> seeded(
    {List<Map<String, dynamic>> others = const []}) async {
  final database = MemoryDatabase();
  await saveCampaignRows(database, campaignId, campaign: {
    additionalNpcIdsKey: [for (final other in others) other['id']],
  });
  for (final other in others) {
    await database.put('characters', other['id'] as String, other);
  }
  return database;
}

/// [seeded], with no primary NPC (#432): the row has no `primary_npc_id`.
Future<MemoryDatabase> seededAlone(
    {List<Map<String, dynamic>> others = const []}) async {
  final database = await seeded(others: others);
  final row = (await database.get('campaigns', campaignId))!;
  await database.put(
      'campaigns', campaignId, {...row}..remove('primary_npc_id'));
  return database;
}

CampaignCastService service(MemoryDatabase database) =>
    CampaignCastService(database,
        characters: LocalCampaignStore(
          campaigns: LocalCampaignRepository(database),
          characters: LocalCharacterRepository(database),
        ));

void main() {
  group('engine', () {
    const bram = CastMember(
      characterId: 'bram',
      name: 'Bram',
      description: 'A fisher who knows the tides.',
      aliases: ['the Ferryman'],
      personality: ['Gruff', 'Loyal'],
      goals: ['Mend the nets'],
    );
    const cora = CastMember(characterId: 'cora', name: 'Cora');

    test('a campaign with no other NPCs has no section', () {
      expect(castText(const []), '');
    });

    test('the NPCs the scene names come first, described more fully', () {
      final text = castText([cora, bram],
          scene: scene('The FERRYMAN waits', objective: 'Pay the toll.'));

      expect(
          text,
          'Other NPCs in this campaign, besides the primary NPC:\n'
          '- Bram (in this scene): A fisher who knows the tides. '
          'Also called: the Ferryman. Personality: Gruff; Loyal. '
          'Goals: Mend the nets.\n'
          '- Cora:\n'
          'Bring them in when the story calls for them, and voice each in '
          'character. Proposals of type "npc_state" change only the primary '
          'NPC.');
    });

    test('a name inside another word does not count', () {
      expect(castMemberInScene(bram, scene: scene('Brampton docks')), isFalse);
      expect(castMemberInScene(bram, scene: scene('Find bram.')), isTrue);
      expect(castMemberInScene(bram), isFalse);
      final beat = Beat.validate({
        'title': 'The toll',
        'objective': 'Pay.',
        'director_notes': 'Bram is hiding the key.',
      });
      expect(castMemberInScene(bram, beat: beat), isTrue);
    });

    test('an NPC the scene does not name gets a short description', () {
      final long =
          CastMember(characterId: 'd', name: 'Dov', description: 'word ' * 100);

      final line = castText([long]).split('\n')[1];

      expect(line.length, lessThan(castDescriptionLength + 20));
      expect(line, endsWith('…'));
    });

    test('the prompt lists at most a few', () {
      final text = castText([
        for (var i = 0; i < maxCampaignNpcs + 2; i++)
          CastMember(characterId: 'n$i', name: 'Npc $i'),
      ]);

      expect('- Npc'.allMatches(text), hasLength(maxCampaignNpcs));
    });

    test('the mechanics instructions name the other NPCs', () {
      MechanicalCharacter character(String id, String name) =>
          MechanicalCharacter(characterId: id, name: name, state: hp(5, 8));

      final text = mechanicsInstructions(
        player: character(userId, 'Ari'),
        npc: character(npcId, 'Edrin'),
        others: [character('bram', 'Bram')],
      );

      expect(text, contains('- Bram (another NPC): 5 of 8 hit points'));
      expect(text, contains('the condition of any of them'));
      expect(text,
          contains('"character": "player", "npc" or the name of another NPC'));
    });

    test('with no primary NPC, the section names none (#432)', () {
      final text = castText([cora], primaryNpc: false);

      expect(
          text,
          'Other NPCs in this campaign:\n'
          '- Cora:\n'
          'Bring them in when the story calls for them, and voice each in '
          'character.');
      expect(castText([cora]), startsWith('Other NPCs in this campaign, '));
    });

    test('with no primary NPC, the mechanics name no NPC target (#432)', () {
      MechanicalCharacter character(String id, String name) =>
          MechanicalCharacter(characterId: id, name: name, state: hp(5, 8));

      final alone =
          mechanicsInstructions(player: character(userId, 'Ari'), npc: null);
      expect(alone, isNot(contains('(the NPC)')));
      expect(alone, contains('the condition of any of them'));
      expect(alone, contains('"character": "player", "change"'));

      final withBram = mechanicsInstructions(
          player: character(userId, 'Ari'),
          npc: null,
          others: [character('bram', 'Bram')]);
      expect(withBram, contains('the condition of either of them'));
      expect(withBram,
          contains('"character": "player" or the name of another NPC'));
    });

    test('a proposal names another NPC by name, without regard to case', () {
      final turn = Turn.validate({
        'campaign_id': campaignId,
        'player_input': 'fight',
        'narration': 'Steel rings.',
        'proposed_updates': [
          for (final name in [' bram ', 'Bramble', 'player'])
            {
              'type': 'mechanical_change',
              'updates': {'character': name, 'change': 'damage', 'amount': 2},
            },
        ],
      });

      final result = applyMechanicalProposals(turn, {
        MechanicalTarget.player: MechanicalCharacter(
            characterId: userId, name: 'Ari', state: hp(10, 10)),
        MechanicalTarget.npc: MechanicalCharacter(
            characterId: npcId, name: 'Edrin', state: hp(10, 10)),
        'Bram': MechanicalCharacter(
            characterId: 'bram', name: 'Bram', state: hp(8, 8)),
      });

      expect(result.characters['Bram']!.state.hitPointsCurrent, 6);
      expect(result.characters['player']!.state.hitPointsCurrent, 8);
      expect(result.rejected, hasLength(1));
      expect(result.changed, {'Bram', 'player'});
    });
  });

  group('the cast service', () {
    test('lists the other NPCs and those that could join', () async {
      final database = await seeded(others: [
        npc('bram', 'Bram',
            mechanical: {'hit_points_current': 3, 'hit_points_maximum': 8}),
      ]);
      await database.put('characters', 'cora', npc('cora', 'Cora'));
      await database.put('characters', 'anna', npc('anna', 'anna'));
      await database.put('characters', 'blank', npc('blank', ' '));
      await database.put(
          'characters', 'hero', npc('hero', 'Hero', role: 'user'));

      final cast = await service(database).load(campaignId);

      expect(cast.primaryNpcName, 'Edrin');
      expect([for (final member in cast.members) member.name], ['Bram']);
      expect(cast.members.single.status, 'Bram: 3/8 hit points');
      expect(
          [for (final c in cast.candidates) c.json['name']], ['anna', 'Cora']);
      expect(cast.isFull, isFalse);
    });

    test('adds and removes an NPC, keeping the rest of the campaign', () async {
      final database = await seeded();
      await database.put('characters', 'bram', npc('bram', 'Bram'));
      final cast = service(database);

      await cast.add(campaignId, 'bram');
      await cast.add(campaignId, 'bram');

      var row = (await database.get('campaigns', campaignId))!;
      expect(row[additionalNpcIdsKey], ['bram']);
      expect(row['title'], 'Ash Coast');

      await cast.remove(campaignId, 'bram');
      row = (await database.get('campaigns', campaignId))!;
      expect(row[additionalNpcIdsKey], isEmpty);
      expect(await database.get('characters', 'bram'), isNotNull);
    });

    test('refuses an NPC that cannot join', () async {
      final database = await seeded();
      await database.put(
          'characters', 'hero', npc('hero', 'Hero', role: 'user'));
      await database.put('characters', 'twin', npc('twin', 'EDRIN'));
      final cast = service(database);

      for (final id in ['missing', 'hero', npcId, 'twin']) {
        await expectLater(
            cast.add(campaignId, id), throwsA(isA<CastException>()),
            reason: id);
      }
      await expectLater(
          cast.add('no-such-campaign', 'twin'), throwsA(isA<CastException>()));
    });

    test('a campaign has at most a few other NPCs', () async {
      final database = await seeded(others: [
        for (var i = 0; i < maxCampaignNpcs; i++) npc('n$i', 'Npc $i'),
      ]);
      await database.put('characters', 'late', npc('late', 'Late'));
      final cast = service(database);

      expect((await cast.load(campaignId)).isFull, isTrue);
      await expectLater(
          cast.add(campaignId, 'late'), throwsA(isA<CastException>()));
    });

    test('adds an NPC to a campaign with no primary NPC (#432)', () async {
      final database = await seededAlone();
      await database.put('characters', 'bram', npc('bram', 'Bram'));
      await database.put('characters', 'twin', npc('twin', 'ARI'));
      final cast = service(database);

      await cast.add(campaignId, 'bram');
      await expectLater(
          cast.add(campaignId, 'twin'), throwsA(isA<CastException>()));

      final view = await cast.load(campaignId);
      expect(view.hasPrimaryNpc, isFalse);
      expect(view.primaryNpcName, '');
      expect([for (final member in view.members) member.name], ['Bram']);
      expect((await service(await seeded()).load(campaignId)).hasPrimaryNpc,
          isTrue);
    });

    test('an ID that is not a stored NPC is not listed', () {
      expect(
          additionalNpcIds({
            additionalNpcIdsKey: ['a', 'a', '', 7, 'b'],
          }),
          ['a', 'b']);
      expect(additionalNpcIds({additionalNpcIdsKey: 'a'}), isEmpty);
      expect(additionalNpcIds(null), isEmpty);
    });
  });

  group('a direct turn', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;

    Future<void> seed(List<Map<String, dynamic>> others) async {
      database = await seeded(others: others);
      requests = [];
    }

    DirectTurnProvider direct(List<String> replies) {
      var next = 0;
      return DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>);
            return sseResponse(
                [openRouterDelta(replies[next++]), openRouterDone]);
          }),
        ),
      );
    }

    Future<List<String>> play(TurnProvider provider, String input) async {
      final outcomes = <String>[];
      await for (final event in provider.stream(TurnTrace('r'),
          campaignId: campaignId, playerInput: input, turnId: 't1')) {
        if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
      }
      return outcomes;
    }

    String prompt() => [
          for (final message in requests.single['messages'] as List)
            (message as Map)['content'] as String,
        ].join('\n');

    test('describes the other NPCs to the model', () async {
      await seed([
        npc('bram', 'Bram',
            mechanical: {'hit_points_current': 8, 'hit_points_maximum': 8}),
      ]);

      await play(direct([reply('You wait.')]), 'wait');

      expect(prompt(), contains('Other NPCs in this campaign'));
      expect(prompt(), contains('- Bram: A fisher.'));
      expect(prompt(), contains('- Bram (another NPC): 8 of 8 hit points'));
    });

    test('a campaign with none is prompted as before', () async {
      await seed(const []);

      await play(direct([reply('You wait.')]), 'wait');

      expect(prompt(), isNot(contains('Other NPCs')));
      expect(prompt(), isNot(contains('another NPC')));
    });

    test('leaves out an NPC that cannot be told apart or is gone', () async {
      await seed([
        npc('twin', 'edrin'),
        npc('hero', 'Hero', role: 'user'),
        npc('bram', 'Bram'),
        npc('bram2', 'BRAM'),
      ]);
      final row = (await database.get('campaigns', campaignId))!;
      await database.put('campaigns', campaignId, {
        ...row,
        additionalNpcIdsKey: [...row[additionalNpcIdsKey] as List, 'gone'],
      });

      await play(direct([reply('You wait.')]), 'wait');

      expect(prompt(), contains('- Bram:'));
      expect(prompt(), isNot(contains('- edrin')));
      expect(prompt(), isNot(contains('- Hero')));
      expect(prompt(), isNot(contains('- BRAM')));
    });

    test('changes their hit points and records their memories', () async {
      await seed([
        npc('bram', 'Bram',
            mechanical: {'hit_points_current': 8, 'hit_points_maximum': 8}),
      ]);
      final provider = direct([
        reply('A wave knocks Bram down.', [
          {
            'type': 'mechanical_change',
            'updates': {'character': 'Bram', 'change': 'damage', 'amount': 3},
            'reason': 'The wave.',
          },
          {
            'type': 'memory',
            'updates': {
              'character': 'Bram',
              'content': 'Ari pulled him from the water.',
              'visibility': 'player',
              'importance': 0.8,
            },
            'reason': 'It happened.',
          },
        ]),
      ]);

      final outcomes = await play(provider, 'pull Bram out');

      expect(outcomes, contains('Bram takes 3 damage (5/8 hit points).'));
      expect(
          outcomes, contains('Bram remembers: Ari pulled him from the water.'));
      final state = EngineStateStore(database);
      expect(
          (await state.mechanicalState(campaignId, 'bram'))!.hitPointsCurrent,
          5);
      final facts = await state.campaignFacts(campaignId);
      expect(facts.single.ownerId, 'bram');
      expect(
          await DeviceTurnEngine(LocalTurnStore(database, recapLabel: 'R'))
              .status(campaignId),
          ['Bram: 5/8 hit points']);
    });
  });

  group('bundles', () {
    test('carry the other NPCs, and a copy names its own', () async {
      final database = await seeded(others: [npc('bram', 'Bram')]);
      final row = (await database.get('campaigns', campaignId))!;
      // A character that is gone is not exported.
      await database.put('campaigns', campaignId, {
        ...row,
        additionalNpcIdsKey: ['bram', 'gone'],
      });
      final ids = Iterable<int>.generate(1000).map((i) => 'new-$i').iterator;
      final porter = CampaignPorter(database, newId: () {
        ids.moveNext();
        return ids.current;
      });

      final bundle = CampaignBundle.decode(await porter.export([campaignId]));
      final campaign = bundle.campaigns.single;
      expect(campaign.campaign[additionalNpcIdsKey], ['bram']);
      expect([for (final c in campaign.characters) c['id']], contains('bram'));

      await porter.apply(await porter.plan(bundle),
          choices: {campaignId: ImportChoice.newCopy});

      final copy = (await database.list('campaigns'))
          .singleWhere((row) => row['id'] != campaignId);
      final copied = (copy[additionalNpcIdsKey] as List).single as String;
      expect(copied, isNot('bram'));
      expect((await database.get('characters', copied))!['name'], 'Bram');
    });

    test('a bundle that lists an NPC it does not include is refused', () async {
      final database = await seeded(others: [npc('bram', 'Bram')]);
      final bundle = await CampaignPorter(database).bundle([campaignId]);
      final content = bundle.content;
      final campaign = (content['campaigns'] as List).single as Map;
      (campaign['campaign'] as Map)[additionalNpcIdsKey] = ['bram', npcId];
      (campaign['characters'] as List)
          .removeWhere((c) => (c as Map)['id'] == 'bram');
      final file = utf8.encode(canonicalJson({
        'format': CampaignBundle.format,
        'format_version': CampaignBundle.formatVersion,
        'checksum': CampaignBundle.checksumOf(content),
        'content': content,
      }));

      expect(
          () => CampaignBundle.decode(file),
          throwsA(isA<BundleException>().having((e) => e.message, 'message',
              contains('missing one of its other NPCs'))));
    });

    test('a campaign with no primary NPC round-trips (#432)', () async {
      final database = await seededAlone(others: [npc('bram', 'Bram')]);
      final ids = Iterable<int>.generate(1000).map((i) => 'new-$i').iterator;
      final porter = CampaignPorter(database, newId: () {
        ids.moveNext();
        return ids.current;
      });

      final bundle = CampaignBundle.decode(await porter.export([campaignId]));
      final exported = bundle.campaigns.single;
      expect(exported.campaign.containsKey('primary_npc_id'), isFalse);
      expect([for (final c in exported.characters) c['id']],
          unorderedEquals([userId, 'bram']));

      await porter.apply(await porter.plan(bundle),
          choices: {campaignId: ImportChoice.newCopy});

      final copy = (await database.list('campaigns'))
          .singleWhere((row) => row['id'] != campaignId);
      expect(copy.containsKey('primary_npc_id'), isFalse);
      expect(copy['user_character_id'], isNot(userId));
      expect(copy[additionalNpcIdsKey], hasLength(1));
    });

    test('a bundle naming a primary NPC it does not include is refused',
        () async {
      final database = await seeded();
      final bundle = await CampaignPorter(database).bundle([campaignId]);
      final content = bundle.content;
      final campaign = (content['campaigns'] as List).single as Map;
      (campaign['characters'] as List)
          .removeWhere((c) => (c as Map)['id'] == npcId);
      final file = utf8.encode(canonicalJson({
        'format': CampaignBundle.format,
        'format_version': CampaignBundle.formatVersion,
        'checksum': CampaignBundle.checksumOf(content),
        'content': content,
      }));

      expect(
          () => CampaignBundle.decode(file),
          throwsA(isA<BundleException>().having((e) => e.message, 'message',
              contains('missing its primary NPC'))));
    });

    test('a format 3 bundle has no other NPCs and still imports', () async {
      final database = await seeded();
      final bundle = await CampaignPorter(database).bundle([campaignId]);
      final content = bundle.content;
      final file = utf8.encode(canonicalJson({
        'format': CampaignBundle.format,
        'format_version': 3,
        'checksum': CampaignBundle.checksumOf(content),
        'content': content,
      }));

      final read = CampaignBundle.decode(file);

      expect(CampaignBundle.formatVersion, greaterThan(3));
      expect(additionalNpcIds(read.campaigns.single.campaign), isEmpty);
    });
  });

  group('screens', () {
    Future<void> open(WidgetTester tester, MemoryDatabase database) async {
      await tester.pumpWidget(MaterialApp(
          home: CampaignCastPage(
              campaignId: campaignId, cast: service(database))));
      await tester.pumpAndSettle();
    }

    testWidgets('lists the other NPCs with their state', (tester) async {
      final database = await tester.runAsync(() => seeded(others: [
            npc('bram', 'Bram', mechanical: {
              'hit_points_current': 3,
              'hit_points_maximum': 8,
              'conditions': ['prone'],
            }),
          ]));

      await open(tester, database!);

      expect(find.text('Bram'), findsOneWidget);
      expect(find.text('Bram: 3/8 hit points · prone'), findsOneWidget);
      expect(find.textContaining('The primary NPC, Edrin,'), findsOneWidget);
    });

    testWidgets('a campaign with no main NPC says so (#432)', (tester) async {
      final database = (await tester.runAsync(seededAlone))!;

      await open(tester, database);

      final intro =
          tester.widget<Text>(find.byKey(const Key('cast-intro'))).data!;
      expect(intro, startsWith('This campaign has no main NPC. Other NPCs '));
      expect(find.textContaining('The primary NPC'), findsNothing);
    });

    testWidgets('adds a saved NPC and removes one', (tester) async {
      final database = (await tester.runAsync(seeded))!;
      await database.put('characters', 'cora', npc('cora', 'Cora'));
      await open(tester, database);
      expect(find.byKey(const Key('cast-empty')), findsOneWidget);

      await tester.tap(find.byKey(const Key('cast-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cast-candidate-cora')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cast-member-cora')), findsOneWidget);
      expect(
          (await database.get('campaigns', campaignId))![additionalNpcIdsKey],
          ['cora']);

      await tester.tap(find.byTooltip('Remove Cora'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cast-empty')), findsOneWidget);
      expect(
          (await database.get('campaigns', campaignId))![additionalNpcIdsKey],
          isEmpty);
    });

    testWidgets('a full campaign cannot add another', (tester) async {
      final database = (await tester.runAsync(() => seeded(others: [
            for (var i = 0; i < maxCampaignNpcs; i++) npc('n$i', 'Npc $i'),
          ])))!;

      await open(tester, database);

      final add =
          tester.widget<ButtonStyleButton>(find.byKey(const Key('cast-add')));
      expect(add.onPressed, isNull);
      expect(find.textContaining('at most $maxCampaignNpcs'), findsOneWidget);
    });

    testWidgets('the play screen opens the NPCs when they are kept here',
        (tester) async {
      final database = (await tester.runAsync(seeded))!;
      final provider = FakeTurnProvider();
      await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
          campaignId: campaignId,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
          cast: service(database),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Campaign NPCs'));
      await tester.pumpAndSettle();

      expect(find.byType(CampaignCastPage), findsOneWidget);
    });

    testWidgets('the play screen passes Advanced features on (#430)',
        (tester) async {
      final database = (await tester.runAsync(seeded))!;
      final provider = FakeTurnProvider();
      await tester.pumpWidget(MaterialApp(
        home: ConversationPage(
          campaignId: campaignId,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: provider.client,
          cast: service(database),
          advancedFeatures: false,
        ),
      ));
      await tester.pumpAndSettle();

      // Under More in simple mode (#431).
      await tester.tap(find.byKey(const Key('play-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, 'Campaign NPCs'));
      await tester.pumpAndSettle();

      expect(
          tester
              .widget<CampaignCastPage>(find.byType(CampaignCastPage))
              .advancedFeatures,
          isFalse);
    });

    testWidgets('a new NPC is set up with Advanced features as given (#430)',
        (tester) async {
      final database = (await tester.runAsync(seeded))!;
      await tester.pumpWidget(MaterialApp(
          home: CampaignCastPage(
              campaignId: campaignId,
              cast: service(database),
              advancedFeatures: false)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('cast-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cast-new')));
      await tester.pumpAndSettle();

      expect(
          tester
              .widget<CharacterSetupPage>(find.byType(CharacterSetupPage))
              .advancedFeatures,
          isFalse);
    });
  });

  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Finder on(Key page, Finder finder) =>
        find.descendant(of: find.byKey(page), matching: finder);

    testWidgets('a wide window shows the intro left, the NPCs right',
        (tester) async {
      useSize(tester, const Size(1280, 800));
      final database =
          (await tester.runAsync(() => seeded(others: [npc('cora', 'Cora')])))!;
      final cast = _CountingCast(database);
      await tester.pumpWidget(MaterialApp(
          home: CampaignCastPage(campaignId: campaignId, cast: cast)));
      await tester.pumpAndSettle();

      expect(on(page0, find.textContaining('The primary NPC, Edrin,')),
          findsOneWidget);
      expect(
          on(page1, find.byKey(const Key('cast-member-cora'))), findsOneWidget);
      expect(on(page1, find.byKey(const Key('cast-add'))), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Campaign NPCs'), findsOneWidget);

      final loads = cast.loads;
      await tester.tap(find.byTooltip('Reload NPCs'));
      await tester.pumpAndSettle();
      expect(cast.loads, loads + 1);
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final database = (await tester.runAsync(() => seeded(others: [
            for (var i = 0; i < maxCampaignNpcs; i++)
              npc('n$i', 'Npc $i with a long name', mechanical: {
                'hit_points_current': 3,
                'hit_points_maximum': 8,
                'conditions': ['prone', 'frightened'],
              }),
          ])))!;
      await tester.pumpWidget(MaterialApp(
        theme: storybookTheme(),
        home: CampaignCastPage(campaignId: campaignId, cast: service(database)),
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final note = find.textContaining('at most $maxCampaignNpcs');
      await tester.scrollUntilVisible(note, 200,
          maxScrolls: 200,
          scrollable: on(page0, find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      expect(note, findsOneWidget);
      expect(tester.takeException(), isNull);

      final last = 'Npc ${maxCampaignNpcs - 1} with a long name';
      await tester.scrollUntilVisible(find.byTooltip('Remove $last'), -100,
          maxScrolls: 200,
          scrollable: on(page0, find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove $last'));
      await tester.pumpAndSettle();
      expect(find.text('Remove $last?'), findsOneWidget);
    });

    testWidgets('shows a spinner in the book while loading', (tester) async {
      final database = (await tester.runAsync(seeded))!;
      final cast = _CountingCast(database)..gate = Completer<void>();
      await tester.pumpWidget(MaterialApp(
          home: CampaignCastPage(campaignId: campaignId, cast: cast)));
      await tester.pump();

      final book = find.byType(OpenBook);
      expect(find.descendant(of: book, matching: find.text('Campaign NPCs')),
          findsOneWidget);
      expect(
          find.descendant(
              of: book, matching: find.byType(CircularProgressIndicator)),
          findsOneWidget);

      cast.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(const Key('cast-empty')), findsOneWidget);
    });

    testWidgets('the ribbon goes back', (tester) async {
      final database = (await tester.runAsync(seeded))!;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => CampaignCastPage(
                    campaignId: campaignId, cast: service(database)))),
            child: const Text('Open'),
          ),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(CampaignCastPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CampaignCastPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });
}

/// A cast service that counts its loads and can hold one back.
class _CountingCast extends CampaignCastService {
  _CountingCast(super.database)
      : super(
            characters: LocalCampaignStore(
          campaigns: LocalCampaignRepository(database),
          characters: LocalCharacterRepository(database),
        ));

  int loads = 0;
  Completer<void>? gate;

  @override
  Future<CampaignCast> load(String campaignId) async {
    loads++;
    await gate?.future;
    return super.load(campaignId);
  }
}
