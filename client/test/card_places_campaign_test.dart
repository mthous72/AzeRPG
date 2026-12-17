// The done-when of #356: a card with a lorebook is imported, its places are
// chosen and the character saved, and a campaign started with it lists those
// places on its Places page.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart'
    show LocationDiscovery, LocationSource;
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

void main() {
  late MemoryDatabase database;
  late LocalCampaignStore store;

  setUp(() {
    database = MemoryDatabase();
    store = LocalCampaignStore.fromDatabase(database);
  });

  /// Imports the fixture card as the primary NPC, keeps Ashford Market and
  /// The Drowned Chapel, saves it and starts a campaign with it.
  Future<String> startCampaign({required bool showAll}) async {
    final card = await store.previewCharacter(
      format: 'json',
      content: File('../fixtures/character_cards/json_chara_v2_lorebook.json')
          .readAsStringSync(),
      sourceName: 'json_chara_v2_lorebook.json',
    );
    final editor = CharacterCardEditor(card: card, slot: CharacterRole.npc);
    final read = lorebookOf(editor.card.character)!;
    final chosen = {
      for (final entry in read.reviewable)
        entry.index:
            const {'Ashford Market', 'The Drowned Chapel'}.contains(entry.name)
            ? LorebookChoice.place
            : LorebookChoice.skip,
    };
    editor.applyLorebookReview(
      StoredLorebookReview.from(
        read,
        LorebookReview(choices: chosen, showAll: showAll),
        now: '2026-12-12T10:00:00Z',
      ),
    );
    expect(editor.save(), isTrue);
    final npc = await store.saveCharacter(
      character: editor.card.character,
      expectedRole: 'npc',
    );
    final user = await store.saveCharacter(
      character: {'name': 'Ari', 'role': 'user', 'description': 'A courier.'},
      expectedRole: 'user',
    );

    final campaign = await store.createCampaign(
      title: 'Saltgate',
      premise: 'Fog over the harbor.',
      userCharacterId: user.json['id'] as String,
      primaryNpcId: npc.json['id'] as String,
    );
    return campaign.id;
  }

  Future<List<String>> listed(
    String campaignId, {
    required bool director,
  }) async => [
    for (final item in (await PlacesService(
      database,
    ).load(campaignId, director: director)).places)
      item.place.name,
  ];

  test(
    'the chosen places are hidden card places of the new campaign',
    () async {
      final id = await startCampaign(showAll: false);

      // Places copied in one write share a creation time, so their order
      // follows their random IDs: compare as a set.
      expect(
        await listed(id, director: true),
        unorderedEquals(['Ashford Market', 'The Drowned Chapel']),
      );
      expect(await listed(id, director: false), isEmpty);
      final view = await PlacesService(database).load(id, director: true);
      for (final item in view.places) {
        expect(item.place.source, LocationSource.card);
        expect(item.place.playerVisible, isFalse);
        expect(item.place.discovery, LocationDiscovery.heardOf);
      }
      expect(
        view.places
            .singleWhere((item) => item.place.name == 'Ashford Market')
            .place
            .aliases,
        ['market', 'Ashford Square'],
      );
    },
  );

  test('with Show all from the start, the player sees them', () async {
    final id = await startCampaign(showAll: true);

    expect(
      await listed(id, director: false),
      unorderedEquals(['Ashford Market', 'The Drowned Chapel']),
    );
  });

  test('a store without a database creates campaigns as before', () async {
    final campaigns = MemoryCampaignRepository();
    final plain = LocalCampaignStore(campaigns: campaigns);

    final campaign = await plain.createCampaign(
      title: 'Plain',
      premise: 'Nothing.',
      userCharacterId: 'u',
    );

    expect(campaign.title, 'Plain');
    expect(await campaigns.list(), hasLength(1));
  });
}
