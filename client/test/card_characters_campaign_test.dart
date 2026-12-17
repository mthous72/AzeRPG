// Characters pulled out of one card (#785) play like any other: as the
// player character or NPCs, in adventure, relationship and game master
// stories, and they count toward the NPC limit.
import 'package:azerpg_client/engine/engine.dart'
    show CampaignType, PlayStyle, maxCampaignNpcs;
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/card_character_service.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/family_card.dart';
import 'support/memory_database.dart';

void main() {
  late MemoryDatabase database;
  late LocalCampaignStore store;
  late CardCharacterService service;

  setUp(() {
    database = MemoryDatabase();
    store = LocalCampaignStore.fromDatabase(database);
    service = CardCharacterService(database);
  });

  /// Saves [names] from the family card with [role]; their IDs, in order.
  Future<List<String>> extract(
    List<String> names, {
    CharacterRole role = CharacterRole.npc,
  }) async {
    final saved = await service.saveAll(parseFamilyCard(), [
      for (final name in names) ExtractedCharacter(name: name, role: role),
    ]);
    expect(saved.added, hasLength(names.length));
    return [for (final character in saved.added) character.id];
  }

  Future<Map<String, dynamic>> campaign(String id) async =>
      (await database.get('campaigns', id))!;

  test('an adventure with an extracted player and primary NPC', () async {
    final [player] = await extract(['Tobin Ashford'], role: CharacterRole.user);
    final [npc] = await extract(['Mara Ashford']);

    final created = await store.createCampaign(
      title: 'The Forge',
      premise: 'A broken sword.',
      userCharacterId: player,
      primaryNpcId: npc,
      playStyle: PlayStyle.narrative,
    );

    final row = await campaign(created.id);
    expect(row['user_character_id'], player);
    expect(row['primary_npc_id'], npc);
    expect(row[campaignTypeKey], CampaignType.adventure);
  });

  test('a relationship with an extracted primary NPC', () async {
    final [player] = await extract(['Old Hester'], role: CharacterRole.user);
    final [npc] = await extract(['Mara Ashford']);

    final created = await store.createCampaign(
      title: 'Old Friends',
      premise: 'They meet again.',
      userCharacterId: player,
      primaryNpcId: npc,
      playStyle: PlayStyle.narrative,
      campaignType: CampaignType.relationship,
    );

    expect(
      (await campaign(created.id))[campaignTypeKey],
      CampaignType.relationship,
    );
  });

  test('a game master adventure of extracted NPCs', () async {
    final [mara, tobin] = await extract(['Mara Ashford', 'Tobin Ashford']);

    final created = await store.createGameMasterStory(
      title: 'The Ashfords',
      premise: 'A family in trouble.',
      primaryNpcId: mara,
      additionalNpcIds: [tobin],
    );

    final row = await campaign(created.id);
    expect(isGameMasterStory(row), isTrue);
    expect(row['primary_npc_id'], mara);
    expect(additionalNpcIds(row), [tobin]);
    expect(row[campaignTypeKey], CampaignType.adventure);
  });

  test('a game master relationship between two extracted NPCs', () async {
    final [mara, hester] = await extract(['Mara Ashford', 'Old Hester']);

    final created = await store.createGameMasterStory(
      title: 'Mother and Daughter',
      premise: 'Old grudges.',
      primaryNpcId: mara,
      additionalNpcIds: [hester],
      relationshipPartnerId: hester,
    );

    expect(
      (await campaign(created.id))[campaignTypeKey],
      CampaignType.relationship,
    );
  });

  test('extracted NPCs count toward the limit', () async {
    final [player] = await extract(['Old Hester'], role: CharacterRole.user);
    final npcs = await extract([
      for (var i = 0; i <= maxCampaignNpcs; i++) 'Ashford $i',
    ]);
    expect(npcs, hasLength(maxCampaignNpcs + 1));

    final created = await store.createCampaign(
      title: 'Full House',
      premise: 'Everyone.',
      userCharacterId: player,
      primaryNpcId: npcs.first,
      additionalNpcIds: npcs.sublist(1, maxCampaignNpcs),
      playStyle: PlayStyle.narrative,
    );
    expect(additionalNpcIds(await campaign(created.id)), hasLength(5));

    await expectLater(
      store.createCampaign(
        title: 'Too Many',
        premise: 'Everyone and one more.',
        userCharacterId: player,
        primaryNpcId: npcs.first,
        additionalNpcIds: npcs.sublist(1),
        playStyle: PlayStyle.narrative,
      ),
      throwsA(
        isA<CampaignApiException>().having(
          (e) => e.message,
          'message',
          'A new campaign can start with up to $maxCampaignNpcs NPCs.',
        ),
      ),
    );
  });

  test(
    "the card's copied greeting opens, {{char}} the extracted name",
    () async {
      final [player] = await extract([
        'Tobin Ashford',
      ], role: CharacterRole.user);
      final [npc] = await extract(['Mara Ashford']);

      final created = await store.createCampaign(
        title: 'The Forge',
        premise: 'A broken sword.',
        userCharacterId: player,
        primaryNpcId: npc,
        playStyle: PlayStyle.narrative,
        // The card's alternate greeting, copied to Mara.
        openingGreeting: 1,
      );

      final provider = OfflineTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
      );
      final narration = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: created.id,
        playerInput: '',
        opening: true,
      )) {
        if (event case TurnNarration(:final text)) narration.add(text);
      }

      expect(narration.join(), 'Mara Ashford waves you in from the rain.');
    },
  );
}
