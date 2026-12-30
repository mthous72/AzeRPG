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
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/engine_campaign.dart' show playStyleKey;
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/settings/favorite_characters_store.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/same_name.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/png_fixtures.dart';
import 'support/sse.dart';
import 'support/engine_rolls.dart';
import 'support/message_text.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

Map<String, dynamic> npc(
  String id,
  String name, {
  String description = 'A fisher.',
  String role = 'npc',
  Map<String, dynamic>? mechanical,
}) => {
  'id': id,
  'name': name,
  'role': role,
  'description': description,
  'aliases': ['Old $name'],
  'personality': ['Gruff'],
  'goals': ['Mend the nets'],
  'mechanical': ?mechanical,
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

MechanicalState hp(
  int current,
  int maximum, {
  List<String> conditions = const [],
}) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': maximum,
  'conditions': conditions,
});

Scene scene(String title, {String objective = 'Cross the bay.'}) =>
    Scene.validate({'title': title, 'objective': objective});

/// The campaign [campaignId] with [others] as its other NPCs; [narrative]
/// plays it with no game mechanics, as simple-mode campaigns are.
Future<MemoryDatabase> seeded({
  List<Map<String, dynamic>> others = const [],
  bool narrative = false,
}) async {
  final database = MemoryDatabase();
  await saveCampaignRows(
    database,
    campaignId,
    campaign: {
      additionalNpcIdsKey: [for (final other in others) other['id']],
      if (narrative) playStyleKey: PlayStyle.narrative,
    },
  );
  for (final other in others) {
    await database.put('characters', other['id'] as String, other);
  }
  return database;
}

/// [seeded], with no primary NPC (#432): the row has no `primary_npc_id`.
Future<MemoryDatabase> seededAlone({
  List<Map<String, dynamic>> others = const [],
  bool narrative = false,
}) async {
  final database = await seeded(others: others, narrative: narrative);
  final row = (await database.get('campaigns', campaignId))!;
  await database.put(
    'campaigns',
    campaignId,
    {...row}..remove('primary_npc_id'),
  );
  return database;
}

CampaignCastService service(MemoryDatabase database) => CampaignCastService(
  database,
  characters: LocalCampaignStore(
    campaigns: LocalCampaignRepository(database),
    characters: LocalCharacterRepository(database),
  ),
);

/// A JSON character card named [name], as the file picker returns it.
PickedFile cardFile(String name) {
  final bytes = utf8.encode(jsonEncode(charaCardV2(name: name)));
  return PickedFile(
    name: '${name.toLowerCase().trim()}.json',
    size: bytes.length,
    bytes: bytes,
  );
}

/// Plays turns of the campaign in [database] with the model's [replies],
/// adding each request the model is sent to [requests].
DirectTurnProvider directTurns(
  MemoryDatabase database,
  List<Map<String, dynamic>> requests,
  List<String> replies,
) {
  var next = 0;
  return DirectTurnProvider(
    store: LocalTurnStore(database, recapLabel: 'Recap'),
    sx5: Sx5Loader(sourceUrl: ''),
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        requests.add(
          jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>,
        );
        return sseResponse([openRouterDelta(replies[next++]), openRouterDone]);
      }),
    ),
  );
}

/// Plays one turn of [input]; returns the summaries of its state changes.
Future<List<String>> playTurn(TurnProvider provider, String input) async {
  final outcomes = <String>[];
  await for (final event in provider.stream(
    TurnTrace('r'),
    campaignId: campaignId,
    playerInput: input,
    turnId: 't1',
  )) {
    if (event case TurnStateOutcome(:final summary)) outcomes.add(summary);
  }
  return outcomes;
}

/// The messages of the one request in [requests], joined.
String promptOf(List<Map<String, dynamic>> requests) => [
  for (final message in requests.single['messages'] as List)
    messageText(message),
].join('\n');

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
      final text = castText([
        cora,
        bram,
      ], scene: scene('The FERRYMAN waits', objective: 'Pay the toll.'));

      expect(
        text,
        'Other NPCs in this campaign, besides the primary NPC:\n'
        '- Bram (in this scene): A fisher who knows the tides. '
        'Also called: the Ferryman. Personality: Gruff; Loyal. '
        'Goals: Mend the nets.\n'
        '- Cora:\n'
        'Bring them in when the story calls for them, and voice each in '
        'character. Proposals of type "npc_state" change only the primary '
        'NPC.\n'
        '$castActivityContract',
      );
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
      final long = CastMember(
        characterId: 'd',
        name: 'Dov',
        description: 'word ' * 100,
      );

      final line = castText([long]).split('\n')[1];

      expect(line.length, lessThan(castDescriptionLength + 20));
      expect(line, endsWith('...'));
    });

    test('a trait of a named NPC is cut only past 240 characters', () {
      String traitOf(int length) {
        final text = castText([
          CastMember(
            characterId: 'd',
            name: 'Dov',
            personality: ['x' * length],
          ),
        ], scene: scene('Dov waits'));
        return RegExp(r'Personality: (.*)\.\n').firstMatch(text)!.group(1)!;
      }

      expect(traitOf(240), 'x' * 240);
      expect(traitOf(241), allOf(hasLength(240), endsWith('...')));
    });

    test('the prompt lists at most a few', () {
      final text = castText([
        for (var i = 0; i < maxCampaignNpcs + 2; i++)
          CastMember(characterId: 'n$i', name: 'Npc $i'),
      ]);

      expect('- Npc'.allMatches(text), hasLength(maxCampaignNpcs));
    });

    test('a dead NPC is marked, and given nothing to do (#1412)', () {
      final text = castText([
        bram.withLines(
          currentActivity: 'Mending a net',
          pursuit: 'A new boat',
          dead: true,
        ),
        cora,
      ], scene: scene('The ferryman waits'));

      expect(text, contains('- Bram (dead): A fisher who knows the tides.\n'));
      for (final left in ['in this scene', 'Gruff', 'nets', 'net', 'boat']) {
        expect(text, isNot(contains(left)));
      }
      expect(text, contains(deadCastInstruction));
      expect(castText([cora]), isNot(contains(deadCastInstruction)));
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
      expect(
        text,
        contains('"character": "player", "npc" or the name of another NPC'),
      );
    });

    test('with no primary NPC, the section names none (#432)', () {
      final text = castText([cora], primaryNpc: false);

      expect(
        text,
        'Other NPCs in this campaign:\n'
        '- Cora:\n'
        'Bring them in when the story calls for them, and voice each in '
        'character.\n'
        '$castActivityContract',
      );
      expect(castText([cora]), startsWith('Other NPCs in this campaign, '));
    });

    test('with no primary NPC, the mechanics name no NPC target (#432)', () {
      MechanicalCharacter character(String id, String name) =>
          MechanicalCharacter(characterId: id, name: name, state: hp(5, 8));

      final alone = mechanicsInstructions(
        player: character(userId, 'Ari'),
        npc: null,
      );
      expect(alone, isNot(contains('(the NPC)')));
      expect(alone, contains('the condition of any of them'));
      expect(alone, contains('"character": "player", "change"'));

      final withBram = mechanicsInstructions(
        player: character(userId, 'Ari'),
        npc: null,
        others: [character('bram', 'Bram')],
      );
      expect(withBram, contains('the condition of either of them'));
      expect(
        withBram,
        contains('"character": "player" or the name of another NPC'),
      );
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
          characterId: userId,
          name: 'Ari',
          state: hp(10, 10),
        ),
        MechanicalTarget.npc: MechanicalCharacter(
          characterId: npcId,
          name: 'Edrin',
          state: hp(10, 10),
        ),
        'Bram': MechanicalCharacter(
          characterId: 'bram',
          name: 'Bram',
          state: hp(8, 8),
        ),
      });

      expect(result.characters['Bram']!.state.hitPointsCurrent, 6);
      expect(result.characters['player']!.state.hitPointsCurrent, 8);
      expect(result.rejected, hasLength(1));
      expect(result.changed, {'Bram', 'player'});
    });
  });

  group('the cast service', () {
    test('lists the other NPCs and those that could join', () async {
      final database = await seeded(
        others: [
          npc(
            'bram',
            'Bram',
            mechanical: {'hit_points_current': 3, 'hit_points_maximum': 8},
          ),
        ],
      );
      await database.put('characters', 'cora', npc('cora', 'Cora'));
      await database.put('characters', 'anna', npc('anna', 'anna'));
      await database.put('characters', 'blank', npc('blank', ' '));
      await database.put(
        'characters',
        'hero',
        npc('hero', 'Hero', role: 'user'),
      );

      final cast = await service(database).load(campaignId);

      expect(cast.primaryNpcName, 'Edrin');
      expect([for (final member in cast.members) member.name], ['Bram']);
      expect(cast.members.single.status, 'Bram: 3/8 hit points');
      expect(
        [for (final c in cast.candidates) c.json['name']],
        ['anna', 'Cora'],
      );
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

    test('an NPC with places brings them in the same write (#356)', () async {
      final database = _CountingDatabase(await seeded());
      await database.put('characters', 'bram', {
        ...npc('bram', 'Bram'),
        'extensions': {
          lorebookReviewKey: const StoredLorebookReview(
            reviewedAt: '2026-12-12T10:00:00Z',
            showAll: false,
            places: [CardPlace(name: "{{char}}'s Net Shed")],
          ).toJson(),
        },
      });
      database.writes = 0;
      final cast = service(database);

      await cast.add(campaignId, 'bram');

      expect(database.writes, 1);
      final places = await EngineStateStore(database).locations(campaignId);
      expect([for (final place in places) place.name], ["Bram's Net Shed"]);
      expect(places.single.playerVisible, isFalse);
      expect(places.single.source, LocationSource.card);
      expect(
        (await database.get('campaigns', campaignId))![additionalNpcIdsKey],
        ['bram'],
      );

      // One already in the cast copies nothing again.
      database.writes = 0;
      await cast.add(campaignId, 'bram');
      expect(database.writes, 0);
      expect(
        await EngineStateStore(database).locations(campaignId),
        hasLength(1),
      );
    });

    test('an NPC with lore brings it in the same write (#474)', () async {
      final database = _CountingDatabase(await seeded());
      Map<String, dynamic> reviewed(List<CardLore> lore) => {
        ...npc('bram', 'Bram'),
        'extensions': {
          lorebookReviewKey: StoredLorebookReview(
            reviewedAt: '2026-12-12T10:00:00Z',
            showAll: false,
            places: const [CardPlace(name: 'Net Shed')],
            lore: lore,
          ).toJson(),
        },
      };
      await database.put(
        'characters',
        'bram',
        reviewed(const [
          CardLore(name: 'The Tidewardens', keys: ['wardens']),
        ]),
      );
      database.writes = 0;
      final cast = service(database);

      await cast.add(campaignId, 'bram');

      expect(database.writes, 1);
      final facts = await EngineStateStore(database).campaignFacts(campaignId);
      expect([for (final fact in facts) fact.lore?.entry], ['The Tidewardens']);
      expect(facts.single.lore!.characterId, 'bram');
      expect(facts.single.playerVisible, isFalse);

      // A new review copies again: the same entry is updated, a new one
      // added, and nothing is duplicated.
      await database.put(
        'characters',
        'bram',
        reviewed(const [
          CardLore(name: 'The Tidewardens', keys: ['wardens', 'guild']),
          CardLore(name: 'Captain Ilsa Brand'),
        ]),
      );
      database.writes = 0;
      await cast.copyCardLorebook(campaignId, 'bram');
      await cast.copyCardLorebook(campaignId, 'bram');

      expect(database.writes, 1, reason: 'the second copy changes nothing');
      final after = await EngineStateStore(database).campaignFacts(campaignId);
      expect([for (final fact in after) fact.lore!.entry]..sort(), [
        'Captain Ilsa Brand',
        'The Tidewardens',
      ]);
      final wardens = after.singleWhere(
        (fact) => fact.lore!.entry == 'The Tidewardens',
      );
      expect(wardens.id, facts.single.id);
      expect(wardens.lore!.keys, ['wardens', 'guild']);
      expect(
        await EngineStateStore(database).locations(campaignId),
        hasLength(1),
      );
    });

    test('a failed write adds neither the NPC nor its places (#356)', () async {
      final database = await seeded();
      await database.put('characters', 'bram', {
        ...npc('bram', 'Bram'),
        'extensions': {
          lorebookReviewKey: const StoredLorebookReview(
            reviewedAt: '',
            showAll: false,
            places: [CardPlace(name: 'Net Shed')],
          ).toJson(),
        },
      });
      database.failNextChanges = true;

      await expectLater(
        service(database).add(campaignId, 'bram'),
        throwsA(anything),
      );

      expect(
        (await database.get('campaigns', campaignId))![additionalNpcIdsKey],
        isEmpty,
      );
      expect(await EngineStateStore(database).locations(campaignId), isEmpty);
    });

    test('refuses an NPC that cannot join', () async {
      final database = await seeded();
      await database.put(
        'characters',
        'hero',
        npc('hero', 'Hero', role: 'user'),
      );
      await database.put('characters', 'twin', npc('twin', 'EDRIN'));
      final cast = service(database);

      for (final id in ['missing', 'hero', npcId, 'twin']) {
        await expectLater(
          cast.add(campaignId, id),
          throwsA(isA<CastException>()),
          reason: id,
        );
      }
      await expectLater(
        cast.add('no-such-campaign', 'twin'),
        throwsA(isA<CastException>()),
      );
    });

    test('a campaign has at most a few other NPCs', () async {
      final database = await seeded(
        others: [
          for (var i = 0; i < maxCampaignNpcs; i++) npc('n$i', 'Npc $i'),
        ],
      );
      await database.put('characters', 'late', npc('late', 'Late'));
      final cast = service(database);

      expect((await cast.load(campaignId)).isFull, isTrue);
      await expectLater(
        cast.add(campaignId, 'late'),
        throwsA(isA<CastException>()),
      );
    });

    test('adds an NPC to a campaign with no primary NPC (#432)', () async {
      final database = await seededAlone();
      await database.put('characters', 'bram', npc('bram', 'Bram'));
      await database.put('characters', 'twin', npc('twin', 'ARI'));
      final cast = service(database);

      await cast.add(campaignId, 'bram');
      await expectLater(
        cast.add(campaignId, 'twin'),
        throwsA(isA<CastException>()),
      );

      final view = await cast.load(campaignId);
      expect(view.hasPrimaryNpc, isFalse);
      expect(view.primaryNpcName, '');
      expect([for (final member in view.members) member.name], ['Bram']);
      expect(
        (await service(await seeded()).load(campaignId)).hasPrimaryNpc,
        isTrue,
      );
    });

    test(
      'counting the main NPC, a campaign is full at 6 NPCs (#436)',
      () async {
        final fewer = [
          for (var i = 0; i < maxCampaignNpcs - 1; i++) npc('n$i', 'Npc $i'),
        ];
        final withMain = await seeded(others: fewer);
        await withMain.put('characters', 'late', npc('late', 'Late'));
        await expectLater(
          service(withMain).add(campaignId, 'late', countMainNpc: true),
          throwsA(
            isA<CastException>().having(
              (e) => e.message,
              'message',
              'A campaign can have at most $maxCampaignNpcs NPCs.',
            ),
          ),
        );
        final full = await service(withMain).load(campaignId);
        expect(full.npcCount, maxCampaignNpcs);
        expect(full.isFullCountingMainNpc, isTrue);
        expect(full.isFull, isFalse);

        // With the default, the main NPC is not counted.
        await service(withMain).add(campaignId, 'late');
        expect(
          (await withMain.get('campaigns', campaignId))![additionalNpcIdsKey],
          hasLength(maxCampaignNpcs),
        );

        final alone = await seededAlone(others: fewer);
        await alone.put('characters', 'late', npc('late', 'Late'));
        await service(alone).add(campaignId, 'late', countMainNpc: true);
        final row = (await alone.get('campaigns', campaignId))!;
        expect(row[additionalNpcIdsKey], hasLength(maxCampaignNpcs));
        expect(row.containsKey('primary_npc_id'), isFalse);
      },
    );

    test('a name clash says which name (#436)', () async {
      final database = await seeded();
      await database.put('characters', 'twin', npc('twin', ' edrin '));

      await expectLater(
        service(database).add(campaignId, 'twin'),
        throwsA(
          isA<CastNameClash>()
              .having((e) => e.name, 'name', 'edrin')
              .having(
                (e) => e.message,
                'message',
                'Another character in this campaign is already called '
                    'edrin. Rename one so the story can tell them apart.',
              ),
        ),
      );
    });

    test('an ID that is not a stored NPC is not listed', () {
      expect(
        additionalNpcIds({
          additionalNpcIdsKey: ['a', 'a', '', 7, 'b'],
        }),
        ['a', 'b'],
      );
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

    DirectTurnProvider direct(List<String> replies) =>
        directTurns(database, requests, replies);

    Future<List<String>> play(TurnProvider provider, String input) =>
        playTurn(provider, input);

    String prompt() => promptOf(requests);

    test('describes the other NPCs to the model', () async {
      await seed([
        npc(
          'bram',
          'Bram',
          mechanical: {'hit_points_current': 8, 'hit_points_maximum': 8},
        ),
      ]);

      await play(direct([reply('You wait.')]), 'wait');

      expect(prompt(), contains('Other NPCs in this campaign'));
      expect(prompt(), contains('- Bram: A fisher.'));
      expect(prompt(), contains('- Bram (another NPC): 8 of 8 hit points'));
    });

    test('marks a dead NPC until they are revived (#1412)', () async {
      await seed([
        npc(
          'bram',
          'Bram',
          mechanical: {
            'hit_points_current': 0,
            'hit_points_maximum': 8,
            'conditions': ['unconscious', 'dead'],
          },
        ),
      ]);

      await play(direct([reply('You wait.')]), 'wait');

      expect(prompt(), contains('- Bram (dead): A fisher.'));

      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        'bram',
        MechanicalState.validate({
          'hit_points_current': 1,
          'hit_points_maximum': 8,
        }),
      );
      requests.clear();
      await direct([reply('Bram stirs.')])
          .stream(
            TurnTrace('r2'),
            campaignId: campaignId,
            playerInput: 'wait',
            turnId: 't2',
          )
          .drain<void>();

      expect(prompt(), contains('- Bram: A fisher.'));
      expect(prompt(), isNot(contains(deadCastInstruction)));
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

    test(
      'the lore of an NPC added mid-play survives a restore (#554)',
      () async {
        await seed(const []);
        await database.put('characters', 'bram', {
          ...npc('bram', 'Bram'),
          'extensions': {
            lorebookReviewKey: const StoredLorebookReview(
              reviewedAt: '2026-12-12T10:00:00Z',
              showAll: false,
              places: [],
              lore: [
                CardLore(name: 'The Tidewardens', keys: ['wardens']),
              ],
            ).toJson(),
          },
        });
        final provider = direct([
          reply('You wait.'),
          reply('Bram nods.', [
            {
              'type': 'world_fact',
              'updates': {
                'statement': 'The harbour closes at dusk.',
                'visibility': 'player',
              },
            },
          ]),
        ]);
        Future<void> turn(String id, String input) async {
          await for (final _ in provider.stream(
            TurnTrace('r'),
            campaignId: campaignId,
            playerInput: input,
            turnId: id,
          )) {}
        }

        await turn('t1', 'wait');
        await service(database).add(campaignId, 'bram');
        await turn('t2', 'greet Bram');
        final state = EngineStateStore(database);
        expect(await state.campaignFacts(campaignId), hasLength(2));

        await database.restoreCampaignTo(campaignId, 1);

        final facts = await state.campaignFacts(campaignId);
        expect(
          [for (final fact in facts) fact.lore?.entry],
          ['The Tidewardens'],
          reason: 'the lore stays; the fact from turn 2 is gone',
        );
        expect(facts.single.lore!.characterId, 'bram');
      },
    );

    test('Undo after a removal leaves the NPC removed (#551)', () async {
      await seed([npc('bram', 'Bram')]);
      final provider = direct([reply('You wait.'), reply('Bram nods.')]);
      Future<void> turn(String id, String input) async {
        await for (final _ in provider.stream(
          TurnTrace('r'),
          campaignId: campaignId,
          playerInput: input,
          turnId: id,
        )) {}
      }

      await turn('t1', 'wait');
      await turn('t2', 'greet Bram');
      await service(database).remove(campaignId, 'bram');

      // A removal is not a turn: Undo restores the turn's state only.
      final store = LocalTurnStore(database, recapLabel: 'R');
      expect((await store.undoLastTurn(campaignId))!['id'], 't2');

      expect(
        (await database.get('campaigns', campaignId))![additionalNpcIdsKey],
        isEmpty,
      );
      expect(await database.get('characters', 'bram'), isNotNull);
    });

    test('changes their hit points and records their memories', () async {
      await seed([
        npc(
          'bram',
          'Bram',
          mechanical: {'hit_points_current': 8, 'hit_points_maximum': 8},
        ),
      ]);
      final provider = direct([
        reply('A wave knocks Bram down.', [
          {
            'type': 'mechanical_change',
            'updates': {
              'character': 'Bram',
              'change': 'damage',
              'severity': 'minor',
            },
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
      final hurt = harmOf('t1');

      expect(
        outcomes,
        contains('Bram takes $hurt damage (${8 - hurt}/8 hit points).'),
      );
      expect(
        outcomes,
        contains('Bram remembers: Ari pulled him from the water.'),
      );
      final state = EngineStateStore(database);
      expect(
        (await state.mechanicalState(campaignId, 'bram'))!.hitPointsCurrent,
        8 - hurt,
      );
      final facts = await state.campaignFacts(campaignId);
      expect(facts.single.ownerId, 'bram');
      expect(
        await DeviceTurnEngine(LocalTurnStore(database, recapLabel: 'R'))
            .status(campaignId),
        ['Bram: ${8 - hurt}/8 hit points'],
      );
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
      final porter = CampaignPorter(
        database,
        newId: () {
          ids.moveNext();
          return ids.current;
        },
      );

      final bundle = CampaignBundle.decode(await porter.export([campaignId]));
      final campaign = bundle.campaigns.single;
      expect(campaign.campaign[additionalNpcIdsKey], ['bram']);
      expect([for (final c in campaign.characters) c['id']], contains('bram'));

      await porter.apply(
        await porter.plan(bundle),
        choices: {campaignId: ImportChoice.newCopy},
      );

      final copy = (await database.list('campaigns'))
          .singleWhere((row) => row['id'] != campaignId);
      final copied = (copy[additionalNpcIdsKey] as List).single as String;
      expect(copied, isNot('bram'));
      expect((await database.get('characters', copied))!['name'], 'Bram');
    });

    test(
      'an NPC added on the other device joins the next prompt after a merge',
      () async {
        // Device A plays turn 1, which device B copies; A then adds Bram and
        // plays turn 2, and B merges A's file (#553).
        final a = await seeded();
        final b = MemoryDatabase();
        final aRequests = <Map<String, dynamic>>[];
        final aTurns = directTurns(a, aRequests, [
          reply('You wait.'),
          reply('Bram nods.'),
        ]);
        Future<void> turn(
          TurnProvider provider,
          String id,
          String input,
        ) async {
          await for (final _ in provider.stream(
            TurnTrace('r'),
            campaignId: campaignId,
            playerInput: input,
            turnId: id,
          )) {}
        }

        Future<void> copyAToB() async {
          final porter = CampaignPorter(b);
          await porter.apply(
            await porter.plan(
              CampaignBundle.decode(
                await CampaignPorter(a).export([campaignId]),
              ),
            ),
          );
        }

        await turn(aTurns, 't1', 'wait');
        await copyAToB();
        expect(await b.listCampaignItems('turns', campaignId), hasLength(1));
        await a.put('characters', 'bram', npc('bram', 'Bram'));
        await service(a).add(campaignId, 'bram');
        await turn(aTurns, 't2', 'greet Bram');

        final porter = CampaignPorter(b);
        final plan = await porter.plan(
          CampaignBundle.decode(await CampaignPorter(a).export([campaignId])),
        );
        expect(plan.conflicts.single.suggested, ImportChoice.merge);
        await porter.apply(plan);

        expect(additionalNpcIds(await b.get('campaigns', campaignId)), [
          'bram',
        ]);
        final bRequests = <Map<String, dynamic>>[];
        await turn(
          directTurns(b, bRequests, [reply('Bram waves.')]),
          't3',
          'wave',
        );
        expect(
          promptOf(bRequests),
          contains('- Bram (named lately): A fisher.'),
        );
      },
    );

    test('a bundle that lists an NPC it does not include is refused', () async {
      final database = await seeded(others: [npc('bram', 'Bram')]);
      final bundle = await CampaignPorter(database).bundle([campaignId]);
      final content = bundle.content;
      final campaign = (content['campaigns'] as List).single as Map;
      (campaign['campaign'] as Map)[additionalNpcIdsKey] = ['bram', npcId];
      (campaign['characters'] as List).removeWhere(
        (c) => (c as Map)['id'] == 'bram',
      );
      final file = utf8.encode(
        canonicalJson({
          'format': CampaignBundle.format,
          'format_version': CampaignBundle.formatVersion,
          'checksum': CampaignBundle.checksumOf(content),
          'content': content,
        }),
      );

      expect(
        () => CampaignBundle.decode(file),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            contains('missing one of its other NPCs'),
          ),
        ),
      );
    });

    test('a campaign with no primary NPC round-trips (#432)', () async {
      final database = await seededAlone(others: [npc('bram', 'Bram')]);
      final ids = Iterable<int>.generate(1000).map((i) => 'new-$i').iterator;
      final porter = CampaignPorter(
        database,
        newId: () {
          ids.moveNext();
          return ids.current;
        },
      );

      final bundle = CampaignBundle.decode(await porter.export([campaignId]));
      final exported = bundle.campaigns.single;
      expect(exported.campaign.containsKey('primary_npc_id'), isFalse);
      expect([
        for (final c in exported.characters) c['id'],
      ], unorderedEquals([userId, 'bram']));

      await porter.apply(
        await porter.plan(bundle),
        choices: {campaignId: ImportChoice.newCopy},
      );

      final copy = (await database.list('campaigns'))
          .singleWhere((row) => row['id'] != campaignId);
      expect(copy.containsKey('primary_npc_id'), isFalse);
      expect(copy['user_character_id'], isNot(userId));
      expect(copy[additionalNpcIdsKey], hasLength(1));
    });

    test(
      'a bundle naming a primary NPC it does not include is refused',
      () async {
        final database = await seeded();
        final bundle = await CampaignPorter(database).bundle([campaignId]);
        final content = bundle.content;
        final campaign = (content['campaigns'] as List).single as Map;
        (campaign['characters'] as List).removeWhere(
          (c) => (c as Map)['id'] == npcId,
        );
        final file = utf8.encode(
          canonicalJson({
            'format': CampaignBundle.format,
            'format_version': CampaignBundle.formatVersion,
            'checksum': CampaignBundle.checksumOf(content),
            'content': content,
          }),
        );

        expect(
          () => CampaignBundle.decode(file),
          throwsA(
            isA<BundleException>().having(
              (e) => e.message,
              'message',
              contains('missing its main NPC'),
            ),
          ),
        );
      },
    );

    test('a format 3 bundle has no other NPCs and still imports', () async {
      final database = await seeded();
      final bundle = await CampaignPorter(database).bundle([campaignId]);
      final content = bundle.content;
      final file = utf8.encode(
        canonicalJson({
          'format': CampaignBundle.format,
          'format_version': 3,
          'checksum': CampaignBundle.checksumOf(content),
          'content': content,
        }),
      );

      final read = CampaignBundle.decode(file);

      expect(CampaignBundle.formatVersion, greaterThan(3));
      expect(additionalNpcIds(read.campaigns.single.campaign), isEmpty);
    });
  });

  group('screens', () {
    Future<void> open(WidgetTester tester, MemoryDatabase database) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCastPage(
            campaignId: campaignId,
            cast: service(database),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lists the other NPCs with their state', (tester) async {
      final database = await tester.runAsync(
        () => seeded(
          others: [
            npc(
              'bram',
              'Bram',
              mechanical: {
                'hit_points_current': 3,
                'hit_points_maximum': 8,
                'conditions': ['prone'],
              },
            ),
          ],
        ),
      );

      await open(tester, database!);

      expect(find.text('Bram'), findsOneWidget);
      expect(find.text('Bram: 3/8 hit points · prone'), findsOneWidget);
      expect(find.textContaining('The main NPC, Edrin,'), findsOneWidget);
    });

    testWidgets('shows what an NPC is doing and pursuing (#923)', (
      tester,
    ) async {
      final database = await tester.runAsync(
        () => seeded(others: [npc('bram', 'Bram')]),
      );
      await tester.runAsync(
        () => EngineStateStore(database!).saveMechanicalState(
          campaignId,
          'bram',
          MechanicalState.validate({
            'current_activity': 'Mending the torn net',
            'pursuit': 'Find out who cut it',
          }),
        ),
      );

      await open(tester, database!);

      expect(
        find.textContaining('Doing now: Mending the torn net'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Pursuing: Find out who cut it'),
        findsOneWidget,
      );
    });

    testWidgets('Add NPC lists the starter characters last', (tester) async {
      final database = (await tester.runAsync(seeded))!;
      const starter = 'starter-character-npc-amara-okafor';
      await database.put('characters', starter, npc(starter, 'Amara'));
      await database.put('characters', 'zed', npc('zed', 'Zed'));
      await open(tester, database);

      await tester.tap(find.byKey(const Key('cast-add')));
      await tester.pumpAndSettle();
      double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
      final heading = top('picker-heading-Starter characters');
      expect(top('cast-candidate-zed'), lessThan(heading));
      expect(top('cast-candidate-$starter'), greaterThan(heading));
    });

    testWidgets('Add NPC searches the saved NPCs (#561)', (tester) async {
      final database = (await tester.runAsync(seeded))!;
      await database.put('characters', 'cora', npc('cora', 'Cora'));
      await database.put('characters', 'bram', npc('bram', 'Bram'));
      await open(tester, database);

      await tester.tap(find.byKey(const Key('cast-add')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cast-candidate-cora')), findsOneWidget);
      expect(find.byKey(const Key('cast-candidate-bram')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('cast-search')), 'COR');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cast-candidate-bram')), findsNothing);
      expect(find.byKey(const Key('cast-new')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('cast-search')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No saved NPCs match the search.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('cast-search')), 'cora');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cast-candidate-cora')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cast-member-cora')), findsOneWidget);
    });

    testWidgets(
      'Add NPC lists favorites first and stars from the picker (#787)',
      (tester) async {
        final database = (await tester.runAsync(seeded))!;
        await database.put('characters', 'bram', npc('bram', 'Bram'));
        await database.put('characters', 'cora', npc('cora', 'Cora'));
        await database.putSetting(FavoriteCharactersStore.key, <String>[
          'cora',
        ]);
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignCastPage(
              campaignId: campaignId,
              cast: CampaignCastService(
                database,
                favorites: FavoriteCharactersStore(database),
                characters: LocalCampaignStore(
                  campaigns: LocalCampaignRepository(database),
                  characters: LocalCharacterRepository(database),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('cast-add')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('picker-heading-Favorites')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('picker-heading-All NPCs')),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.byKey(const Key('cast-candidate-cora'))).dy,
          lessThan(
            tester.getTopLeft(find.byKey(const Key('cast-candidate-bram'))).dy,
          ),
        );

        await tester.tap(find.byKey(const Key('favorite-bram')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('cast-candidate-bram')), findsOneWidget);
        expect(find.byTooltip('Remove Bram from favorites'), findsOneWidget);
      },
    );

    testWidgets('Add NPC still offers a new NPC (#561)', (tester) async {
      final database = (await tester.runAsync(seeded))!;
      await open(tester, database);

      await tester.tap(find.byKey(const Key('cast-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cast-new')));
      await tester.pumpAndSettle();

      expect(find.byType(CharacterSetupPage), findsOneWidget);
    });

    testWidgets('a campaign with no main NPC says so (#432)', (tester) async {
      final database = (await tester.runAsync(seededAlone))!;

      await open(tester, database);

      final intro = tester
          .widget<Text>(find.byKey(const Key('cast-intro')))
          .data!;
      expect(intro, startsWith('This campaign has no main NPC. Other NPCs '));
      expect(find.textContaining('The main NPC'), findsNothing);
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
        ['cora'],
      );

      await tester.tap(find.byTooltip('Remove Cora'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cast-empty')), findsOneWidget);
      expect(
        (await database.get('campaigns', campaignId))![additionalNpcIdsKey],
        isEmpty,
      );
    });

    Map<String, dynamic> bramWithBook() => {
      ...npc('bram', 'Bram'),
      'extensions': {
        'character_book': {
          'entries': [
            {
              'name': 'Net Shed',
              'keys': ['shed'],
              'content': 'Where {{char}} mends nets.',
            },
            {'name': 'Old Tom', 'content': 'A fisher.'},
          ],
        },
      },
    };

    Future<void> editBram(
      WidgetTester tester,
      MemoryDatabase database, {
      required bool review,
    }) async {
      tester.view
        ..physicalSize = const Size(1000, 2600)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, database);
      await tester.tap(find.byTooltip('Edit Bram'));
      await tester.pumpAndSettle();
      if (review) {
        await tester.ensureVisible(find.byKey(const Key('review-places')));
        await tester.tap(find.byKey(const Key('review-places')));
        await tester.pumpAndSettle();
        // Offline, every entry starts as lore; Net Shed is a place.
        await tester.tap(find.byKey(const Key('lorebook-entry-0-place')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lorebook-keep')));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Save character'));
      await tester.tap(find.text('Save character'));
      await tester.pumpAndSettle();
    }

    testWidgets('editing an NPC and keeping its places copies them (#356)', (
      tester,
    ) async {
      final database = (await tester.runAsync(
        () => seeded(others: [bramWithBook()], narrative: true),
      ))!;

      final library = (await tester.runAsync(
        () => database.get('characters', 'bram'),
      ))!;

      await editBram(tester, database, review: true);

      // Only this campaign's copy changed (#515), with the new review.
      expect(
        (await tester.runAsync(() => database.get('characters', 'bram')))!,
        library,
      );
      final row = (await tester.runAsync(
        () => database.get('campaigns', campaignId),
      ))!;
      final copy = (row['character_copies'] as Map)['bram'] as Map;
      expect(copy['id'], 'bram');
      expect(
        StoredLorebookReview.of(copy.cast<String, dynamic>())?.places,
        isNotEmpty,
      );
      final places = (await tester.runAsync(
        () => EngineStateStore(database).locations(campaignId),
      ))!;
      expect([for (final place in places) place.name], ['Net Shed']);
      expect(places.single.aliases, ['shed']);
      expect(places.single.description, 'Where Bram mends nets.');
      expect(places.single.playerVisible, isFalse);
      expect(find.byKey(const Key('cast-member-bram')), findsOneWidget);
      // Old Tom, left as lore, is a hidden lore fact (#474).
      final facts = (await tester.runAsync(
        () => EngineStateStore(database).campaignFacts(campaignId),
      ))!;
      expect([for (final fact in facts) fact.lore?.entry], ['Old Tom']);
      expect(facts.single.playerVisible, isFalse);
    });

    testWidgets('an edit that leaves the places alone copies nothing (#356)', (
      tester,
    ) async {
      final database = (await tester.runAsync(
        () => seeded(others: [bramWithBook()], narrative: true),
      ))!;

      final library = (await tester.runAsync(
        () => database.get('characters', 'bram'),
      ))!;

      await editBram(tester, database, review: false);

      expect(
        (await tester.runAsync(
          () => EngineStateStore(database).locations(campaignId),
        ))!,
        isEmpty,
      );
      // The save wrote this campaign's copy, not the saved character (#515).
      expect(
        (await tester.runAsync(() => database.get('characters', 'bram')))!,
        library,
      );
      final row = (await tester.runAsync(
        () => database.get('campaigns', campaignId),
      ))!;
      expect((row['character_copies'] as Map).keys, ['bram']);
    });

    testWidgets('a full campaign cannot add another', (tester) async {
      final database = (await tester.runAsync(
        () => seeded(
          others: [
            for (var i = 0; i < maxCampaignNpcs; i++) npc('n$i', 'Npc $i'),
          ],
        ),
      ))!;

      await open(tester, database);

      final add = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('cast-add')),
      );
      expect(add.onPressed, isNull);
      expect(find.textContaining('at most $maxCampaignNpcs'), findsOneWidget);
    });

    testWidgets('the play screen opens the NPCs when they are kept here', (
      tester,
    ) async {
      final database = (await tester.runAsync(seeded))!;
      final provider = FakeTurnProvider();
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
            cast: service(database),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The hub's roster tab (#954).
      await tester.tap(find.byTooltip('Characters'));
      await tester.pumpAndSettle();

      expect(find.byType(CampaignCastPage), findsOneWidget);
    });

    testWidgets('the play screen passes Advanced features on (#430)', (
      tester,
    ) async {
      final database = (await tester.runAsync(seeded))!;
      final provider = FakeTurnProvider();
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
            cast: service(database),
            advancedFeatures: false,
          ),
        ),
      );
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
        isFalse,
      );
    });

    testWidgets(
      'with Advanced features off, Add opens the import step (#436)',
      (tester) async {
        final database = (await tester.runAsync(seeded))!;
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignCastPage(
              campaignId: campaignId,
              cast: service(database),
              advancedFeatures: false,
              // The picker stays open, so the step stays on screen.
              pickFile: () => Completer<PickedFile?>().future,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('cast-add')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('cast-new')), findsNothing);
        expect(find.byType(SimpleDialog), findsNothing);
        expect(
          tester
              .widget<CharacterSetupPage>(find.byType(CharacterSetupPage))
              .advancedFeatures,
          isFalse,
        );
      },
    );
  });

  group('simple mode (#436)', () {
    late List<PickedFile> files;

    setUp(() => files = []);

    Future<void> open(WidgetTester tester, MemoryDatabase database) async {
      // A fresh page for each database, so none keeps the last one's state.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCastPage(
            campaignId: campaignId,
            cast: service(database),
            advancedFeatures: false,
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

    /// Imports the card named [name] with **Add NPC card** and uses it.
    Future<void> addCard(WidgetTester tester, String name) async {
      files.add(cardFile(name));
      await tapKey(tester, const Key('cast-add'));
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

    Future<List<String>> ids(MemoryDatabase database) async => [
      for (final id
          in (await database.get('campaigns', campaignId))![additionalNpcIdsKey]
              as List)
        id as String,
    ];

    Future<List<String>> names(MemoryDatabase database) async => [
      for (final id in await ids(database))
        (await database.get('characters', id))!['name'] as String,
    ];

    /// The prompt of one direct turn of the campaign in [database].
    Future<String> nextPrompt(
      WidgetTester tester,
      MemoryDatabase database,
    ) async {
      final requests = <Map<String, dynamic>>[];
      await tester.runAsync(
        () => playTurn(
          directTurns(database, requests, [reply('You wait.')]),
          'wait',
        ),
      );
      return promptOf(requests);
    }

    ButtonStyleButton add(WidgetTester tester) =>
        tester.widget<ButtonStyleButton>(find.byKey(const Key('cast-add')));

    testWidgets('adds an NPC card', (tester) async {
      final database = (await tester.runAsync(() => seeded(narrative: true)))!;
      await open(tester, database);

      expect(find.text('Add NPC card'), findsOneWidget);
      expect(find.text('Add an NPC'), findsNothing);
      await addCard(tester, 'Cora');

      expect(find.byType(SimpleDialog), findsNothing);
      expect(find.text('Cora'), findsOneWidget);
      expect(await names(database), ['Cora']);
      expect(
        find.byKey(Key('cast-member-${(await ids(database)).single}')),
        findsOneWidget,
      );
      // Edit (#515) and Remove (#551) show in simple mode too.
      expect(find.byTooltip('Edit Cora'), findsOneWidget);
      expect(find.byTooltip('Remove Cora'), findsOneWidget);
    });

    /// Taps Remove on [name] and answers the confirm with [answer].
    Future<void> remove(WidgetTester tester, String name, String answer) async {
      final button = find.byTooltip('Remove $name');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Remove $name?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, answer));
      await tester.pumpAndSettle();
    }

    testWidgets('removes an NPC after the confirm (#551)', (tester) async {
      final database = (await tester.runAsync(
        () => seeded(others: [npc('bram', 'Bram')], narrative: true),
      ))!;
      await open(tester, database);
      await addCard(tester, 'Cora');
      final cora = (await ids(database)).last;

      // Keep leaves the NPC.
      await remove(tester, 'Cora', 'Keep');
      expect(find.text('Remove Cora?'), findsNothing);
      expect(find.byKey(Key('cast-member-$cora')), findsOneWidget);
      expect(await names(database), ['Bram', 'Cora']);

      // Remove takes them off the list; the character stays on the device.
      await remove(tester, 'Cora', 'Remove');
      expect(find.byKey(Key('cast-member-$cora')), findsNothing);
      expect(find.text('Cora'), findsNothing);
      expect(find.byKey(const Key('cast-member-bram')), findsOneWidget);
      expect(await names(database), ['Bram']);
      expect((await database.get('characters', cora))!['name'], 'Cora');
      expect(await nextPrompt(tester, database), isNot(contains('- Cora:')));
    });

    testWidgets('the main NPC is not listed, so it cannot be removed (#551)', (
      tester,
    ) async {
      final database = (await tester.runAsync(
        () => seeded(others: [npc('bram', 'Bram')], narrative: true),
      ))!;
      await open(tester, database);

      expect(find.byTooltip('Remove Bram'), findsOneWidget);
      expect(find.byTooltip('Remove Edrin'), findsNothing);
      expect(find.byTooltip(RegExp('^Remove ')), findsOneWidget);
    });

    testWidgets('at the limit, removing one enables Add NPC card (#551)', (
      tester,
    ) async {
      const note = 'A campaign can have at most $maxCampaignNpcs NPCs.';
      final database = (await tester.runAsync(
        () => seeded(
          others: [
            for (var i = 0; i < maxCampaignNpcs - 1; i++) npc('n$i', 'Npc $i'),
          ],
          narrative: true,
        ),
      ))!;
      await open(tester, database);
      expect(add(tester).onPressed, isNull);
      expect(find.text(note), findsOneWidget);

      await remove(tester, 'Npc 0', 'Remove');

      expect(add(tester).onPressed, isNotNull);
      expect(find.text(note), findsNothing);
      expect(await ids(database), hasLength(maxCampaignNpcs - 2));
      await addCard(tester, 'Cora');
      expect(await names(database), contains('Cora'));
      expect(add(tester).onPressed, isNull);
    });

    testWidgets('the next turn\'s prompt includes it', (tester) async {
      final database = (await tester.runAsync(() => seeded(narrative: true)))!;
      await open(tester, database);
      await addCard(tester, 'Cora');

      final prompt = await nextPrompt(tester, database);

      expect(prompt, contains('Other NPCs in this campaign'));
      expect(prompt, contains('- Cora:'));
    });

    testWidgets('with no main NPC, it joins and is not made the main NPC', (
      tester,
    ) async {
      final database = (await tester.runAsync(
        () => seededAlone(narrative: true),
      ))!;
      await open(tester, database);
      await addCard(tester, 'Cora');

      final row = (await database.get('campaigns', campaignId))!;
      expect(row.containsKey('primary_npc_id'), isFalse);
      expect(await names(database), ['Cora']);
      final intro = tester
          .widget<Text>(find.byKey(const Key('cast-intro')))
          .data!;
      expect(intro, startsWith('This campaign has no main NPC.'));
      expect(await nextPrompt(tester, database), contains('- Cora:'));
    });

    testWidgets('the limit of 6 counts the main NPC', (tester) async {
      List<Map<String, dynamic>> others(int count) => [
        for (var i = 0; i < count; i++) npc('n$i', 'Npc $i'),
      ];
      const note = 'A campaign can have at most $maxCampaignNpcs NPCs.';

      var database = (await tester.runAsync(
        () => seeded(others: others(maxCampaignNpcs - 1), narrative: true),
      ))!;
      await open(tester, database);
      expect(add(tester).onPressed, isNull);
      expect(find.text(note), findsOneWidget);

      database = (await tester.runAsync(
        () => seededAlone(others: others(maxCampaignNpcs - 1), narrative: true),
      ))!;
      await open(tester, database);
      expect(add(tester).onPressed, isNotNull);
      expect(find.text(note), findsNothing);

      database = (await tester.runAsync(
        () => seededAlone(others: others(maxCampaignNpcs), narrative: true),
      ))!;
      await open(tester, database);
      expect(add(tester).onPressed, isNull);
      expect(find.text(note), findsOneWidget);
    });

    testWidgets('refuses a card named as the main NPC or the player', (
      tester,
    ) async {
      final database = (await tester.runAsync(() => seeded(narrative: true)))!;
      await open(tester, database);

      for (final name in ['edrin', 'ARI']) {
        await addCard(tester, name);
        expect(
          find.text(
            'Another character is already called $name. '
            'Choose a different card.',
          ),
          findsOneWidget,
          reason: name,
        );
        expect(await ids(database), isEmpty, reason: name);
      }
    });

    testWidgets('refuses the same card twice', (tester) async {
      final database = (await tester.runAsync(() => seeded(narrative: true)))!;
      await open(tester, database);

      await addCard(tester, 'Cora');
      await addCard(tester, 'Cora');

      expect(
        find.text(
          'Another character is already called Cora. '
          'Choose a different card.',
        ),
        findsOneWidget,
      );
      expect(await names(database), ['Cora']);
    });

    testWidgets('cancelling the picker changes nothing', (tester) async {
      final database = (await tester.runAsync(() => seeded(narrative: true)))!;
      await open(tester, database);

      await tapKey(tester, const Key('cast-add'));

      // The step stays to offer a link instead (#973); leaving it adds
      // nothing.
      expect(find.byType(CharacterSetupPage), findsOneWidget);
      expect(find.text('Import from link'), findsOneWidget);
      Navigator.of(tester.element(find.byType(CharacterSetupPage))).pop();
      await tester.pumpAndSettle();

      expect(find.byType(CharacterSetupPage), findsNothing);
      expect(find.byType(CampaignCastPage), findsOneWidget);
      expect(await ids(database), isEmpty);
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

    testWidgets('a wide window shows the intro left, the NPCs right', (
      tester,
    ) async {
      useSize(tester, const Size(1280, 800));
      final database = (await tester.runAsync(
        () => seeded(others: [npc('cora', 'Cora')]),
      ))!;
      final cast = _CountingCast(database);
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCastPage(campaignId: campaignId, cast: cast),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        on(page0, find.textContaining('The main NPC, Edrin,')),
        findsOneWidget,
      );
      expect(
        on(page1, find.byKey(const Key('cast-member-cora'))),
        findsOneWidget,
      );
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
      final database = (await tester.runAsync(
        () => seeded(
          others: [
            for (var i = 0; i < maxCampaignNpcs; i++)
              npc(
                'n$i',
                'Npc $i with a long name',
                mechanical: {
                  'hit_points_current': 3,
                  'hit_points_maximum': 8,
                  'conditions': ['prone', 'frightened'],
                },
              ),
          ],
        ),
      ))!;
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: CampaignCastPage(
            campaignId: campaignId,
            cast: service(database),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final note = find.textContaining('at most $maxCampaignNpcs');
      await tester.scrollUntilVisible(
        note,
        200,
        maxScrolls: 200,
        scrollable: on(page0, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(note, findsOneWidget);
      expect(tester.takeException(), isNull);

      final last = 'Npc ${maxCampaignNpcs - 1} with a long name';
      await tester.scrollUntilVisible(
        find.byTooltip('Remove $last'),
        -100,
        maxScrolls: 200,
        scrollable: on(page0, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove $last'));
      await tester.pumpAndSettle();
      expect(find.text('Remove $last?'), findsOneWidget);
    });

    testWidgets('shows a spinner in the book while loading', (tester) async {
      final database = (await tester.runAsync(seeded))!;
      final cast = _CountingCast(database)..gate = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCastPage(campaignId: campaignId, cast: cast),
        ),
      );
      await tester.pump();

      final book = find.byType(OpenBook);
      expect(
        find.descendant(of: book, matching: find.text('Campaign NPCs')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: book,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      cast.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(const Key('cast-empty')), findsOneWidget);
    });

    testWidgets('the ribbon goes back', (tester) async {
      final database = (await tester.runAsync(seeded))!;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CampaignCastPage(
                    campaignId: campaignId,
                    cast: service(database),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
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
        ),
      );

  int loads = 0;
  Completer<void>? gate;

  @override
  Future<CampaignCast> load(String campaignId) async {
    loads++;
    await gate?.future;
    return super.load(campaignId);
  }
}

/// [MemoryDatabase], counting its writes.
class _CountingDatabase extends MemoryDatabase {
  _CountingDatabase(MemoryDatabase from) {
    tables.addAll(from.tables);
    settings.addAll(from.settings);
  }

  /// Calls of [put] and [applyChanges]; the puts [applyChanges] makes are
  /// not counted.
  int writes = 0;
  bool _applying = false;

  @override
  Future<void> put(String table, String id, Map<String, dynamic> payload) {
    if (!_applying) writes++;
    return super.put(table, id, payload);
  }

  @override
  Future<void> applyChanges(LocalChanges changes) async {
    writes++;
    _applying = true;
    try {
      await super.applyChanges(changes);
    } finally {
      _applying = false;
    }
  }
}
