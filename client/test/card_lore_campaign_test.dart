// The done-when of #474: a card's lorebook entries that are not places are
// kept as lore, copied into a campaign started with the character as world
// facts, and sent to the engine only when a turn names them.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart'
    show LoreSource, WorldFact, hiddenFactsHeading;
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

void main() {
  late MemoryDatabase database;
  late LocalCampaignStore store;

  setUp(() {
    database = MemoryDatabase();
    store = LocalCampaignStore.fromDatabase(database);
  });

  /// Imports the fixture card as the primary NPC, keeps Ashford Market and
  /// The Drowned Chapel as places and the rest as lore, saves it and starts
  /// a campaign with it and Ari.
  Future<String> startCampaign() async {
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
            : LorebookChoice.lore,
    };
    editor.applyLorebookReview(
      StoredLorebookReview.from(
        read,
        LorebookReview(choices: chosen, showAll: false),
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

  test('the lore entries are world facts of the new campaign', () async {
    final id = await startCampaign();
    final npcId = (await database.get('campaigns', id))!['primary_npc_id'];

    final facts = {
      for (final fact in await EngineStateStore(database).campaignFacts(id))
        fact.lore!.entry: fact,
    };
    expect(facts.keys.toSet(), {
      'Captain Ilsa Brand',
      'The Tidewardens',
      'Saltgate Road',
      'The Great Flood',
    });
    for (final fact in facts.values) {
      expect(fact.lore!.source, LoreSource.card);
      expect(fact.lore!.characterId, npcId);
    }
    final ilsa = facts['Captain Ilsa Brand']!;
    expect(
      (ilsa.record as WorldFact).statement,
      "Captain Ilsa Brand: Wren Halloway's old captain, now harbor master. "
      'She owes Ari a favor.',
    );
    expect(ilsa.lore!.keys, ['Ilsa', 'captain']);
    expect(ilsa.playerVisible, isFalse);
    final wardens = facts['The Tidewardens']!;
    expect(wardens.playerVisible, isFalse);
    // The reader drops a keyword that is the entry's own name.
    expect(wardens.lore!.keys, ['wardens']);
    expect(facts['Saltgate Road']!.lore!.keys, ['the road']);
    expect(facts['Saltgate Road']!.playerVisible, isFalse);
    final flood = facts['The Great Flood']!;
    expect(flood.playerVisible, isTrue);
    expect(flood.pinned, isTrue);
  });

  test(
    'a turn naming the wardens sends their lore to the engine only',
    () async {
      final id = await startCampaign();
      final requests = <Map<String, dynamic>>[];
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(
                jsonEncode({
                  'narration': 'The fog lifts a little.',
                  'proposals': [],
                }),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      Future<List<String>> play(String input) async {
        await provider
            .stream(TurnTrace('r'), campaignId: id, playerInput: input)
            .drain<void>();
        return [
          for (final item in requests.last['messages'] as List)
            messageText(item),
        ];
      }

      const line =
          '- The Tidewardens: A guild of pilots and lamp keepers '
          'sworn to keep the channel open.';

      final quiet = await play('I wait on the quay.');
      expect(quiet.join('\n'), isNot(contains('lamp keepers')));

      final named = await play('I ask the wardens about the channel.');
      expect(named.first, contains('$hiddenFactsHeading\n'));
      expect(named.first, contains(line));
      for (final message in named.skip(1)) {
        expect(message, isNot(contains('lamp keepers')));
      }
      // The Great Flood is always known: pinned in the scene context.
      expect(named.skip(1).join('\n'), contains('Pinned facts:'));
      expect(named.skip(1).join('\n'), contains('The Great Flood'));
    },
  );

  test('a card without a lorebook starts a campaign with no facts', () async {
    final npc = await store.saveCharacter(
      character: {'name': 'Edrin', 'role': 'npc', 'description': 'A pilot.'},
      expectedRole: 'npc',
    );
    final user = await store.saveCharacter(
      character: {'name': 'Ari', 'role': 'user', 'description': 'A courier.'},
      expectedRole: 'user',
    );

    final campaign = await store.createCampaign(
      title: 'Plain',
      premise: 'Nothing.',
      userCharacterId: user.json['id'] as String,
      primaryNpcId: npc.json['id'] as String,
    );

    expect(
      await EngineStateStore(database).campaignFacts(campaign.id),
      isEmpty,
    );
    expect(database.tables['campaign_facts'], isNull);
  });
}
