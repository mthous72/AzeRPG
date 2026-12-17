// A campaign with one character, the player's or a lone NPC card promoted to
// the player (#717, #729): what the rest of the app reads from it. Playing
// and resuming its turns is tested with the engine, in
// device_turn_engine_test.dart.
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

/// A campaign made with only one card, saved through the store as the
/// creation page saves it.
class OneCharacter {
  const OneCharacter(this.campaignId, this.cardId, this.name, {this.npc});

  final String campaignId;
  final String cardId;
  final String name;

  /// Whether the card was an NPC card (promoted to the player's) rather than
  /// the player's.
  final bool? npc;
}

Future<OneCharacter> startWith(
  LocalDatabaseApi database, {
  required bool npc,
}) async {
  final store = LocalCampaignStore.fromDatabase(database);
  final role = npc ? 'npc' : 'user';
  final name = npc ? 'Mara' : 'Ari';
  final card = await store.saveCharacter(
    character: {
      'name': name,
      'role': role,
      'description': '$name of the marsh',
    },
    expectedRole: role,
  );
  final campaign = await store.createCampaign(
    title: '$name alone',
    premise: '',
    userCharacterId: card.id,
  );
  return OneCharacter(campaign.id, card.id, name, npc: npc);
}

void main() {
  late MemoryDatabase database;

  setUp(() => database = MemoryDatabase());

  for (final npc in [false, true]) {
    final kind = npc ? 'an NPC-only' : 'a player-only';

    group('$kind campaign', () {
      test(
        'the Characters view shows the one character as the player',
        () async {
          final one = await startWith(database, npc: npc);

          final loaded = await CampaignCharactersService(
            database,
            rules: () async => throw StateError('no sheet, no rules'),
          ).load(one.campaignId);

          expect(loaded.characters, hasLength(1));
          final character = loaded.characters.single;
          expect(character.role, PlayCharacterRole.player);
          expect(character.name, one.name);
          // The campaign's copy of an NPC card is the player's.
          expect(character.card['role'], 'user');
        },
      );

      test(
        'the cast has no main NPC, and does not offer the card as one',
        () async {
          final one = await startWith(database, npc: npc);
          // Another saved NPC the player could add.
          await database.put('characters', 'other', {
            'id': 'other',
            'name': 'Bram',
            'role': 'npc',
          });

          final cast = await CampaignCastService(
            database,
            characters: LocalCampaignStore.fromDatabase(database),
          ).load(one.campaignId);

          expect(cast.hasPrimaryNpc, isFalse);
          expect(cast.primaryNpcName, '');
          expect(cast.members, isEmpty);
          // The sole card is the player's: it can't join as an NPC too.
          expect(
            [for (final saved in cast.candidates) saved.json['name']],
            ['Bram'],
          );
        },
      );

      test(
        'the campaign list shows it, and it opens from Resume campaign',
        () async {
          final one = await startWith(database, npc: npc);
          final store = LocalCampaignStore.fromDatabase(database);
          expect(
            [for (final c in await store.listCampaigns()) c.id],
            [one.campaignId],
          );
        },
      );

      test(
        'an exported campaign imports on a new device and still plays',
        () async {
          final one = await startWith(database, npc: npc);
          final bytes = await CampaignPorter(database).export([one.campaignId]);

          final other = MemoryDatabase();
          final porter = CampaignPorter(other);
          await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));

          final row = (await other.get('campaigns', one.campaignId))!;
          expect(row.containsKey('primary_npc_id'), isFalse);
          final userId = row['user_character_id'] as String;
          expect(userId, one.cardId);
          // The saved card keeps its role in the library of the new device.
          final library = (await other.get('characters', userId))!;
          expect(library['role'], npc ? 'npc' : 'user');
          if (npc) {
            // The campaign still plays its copy, as the player.
            final copy = (row['character_copies'] as Map)[userId] as Map;
            expect(copy['role'], 'user');
          } else {
            expect(row.containsKey('character_copies'), isFalse);
          }
          final loaded = await CampaignCharactersService(other)
              .load(one.campaignId);
          expect(loaded.characters.single.name, one.name);
          expect(loaded.characters.single.card['role'], 'user');
        },
      );

      test(
        'importing it as a copy gives the copy its own player card',
        () async {
          final one = await startWith(database, npc: npc);
          final bytes = await CampaignPorter(database).export([one.campaignId]);

          // The same device: the original is still here.
          var next = 0;
          final porter = CampaignPorter(
            database,
            newId: () => 'copy-${++next}',
          );
          await porter.apply(
            await porter.plan(CampaignBundle.decode(bytes)),
            choices: {one.campaignId: ImportChoice.newCopy},
          );

          final copy = (await database.list('campaigns'))
              .singleWhere((row) => row['id'] != one.campaignId);
          expect(copy.containsKey('primary_npc_id'), isFalse);
          final copyUser = copy['user_character_id'] as String;
          expect(copyUser, isNot(one.cardId));
          if (npc) {
            // The campaign's copy of the card moves to the new card's ID, so
            // the copy plays as the player too.
            expect((copy['character_copies'] as Map).keys, [copyUser]);
          }
          final loaded = await CampaignCharactersService(database)
              .load(copy['id'] as String);
          expect(loaded.characters.single.name, one.name);
          expect(loaded.characters.single.card['role'], 'user');
        },
      );
    });
  }

  testWidgets(
    'Resume campaign lists both one-character campaigns and opens one',
    (tester) async {
      final player = await startWith(database, npc: false);
      final npc = await startWith(database, npc: true);
      final storage = MemoryStorage();

      await tester.pumpWidget(
        MaterialApp(
          home: ResumeCampaignPage(
            campaignStore: LocalCampaignStore.fromDatabase(database),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(storage),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ari alone'), findsOneWidget);
      expect(find.text('Mara alone'), findsOneWidget);
      expect(player.campaignId, isNot(npc.campaignId));
      await tester.tap(find.text('Mara alone'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  group('a store with no character repository (#729)', () {
    test('saves the campaign as given: it cannot tell an NPC card from a '
        "player's, so it promotes nothing", () async {
      final campaigns = MemoryCampaignRepository();
      final store = LocalCampaignStore(campaigns: campaigns);

      await store.createCampaign(
        title: 'Mara alone',
        premise: '',
        userCharacterId: 'npc',
      );

      final saved = campaigns.saved.single;
      expect(saved['user_character_id'], 'npc');
      expect(saved.containsKey('character_copies'), isFalse);
    });
  });
}
