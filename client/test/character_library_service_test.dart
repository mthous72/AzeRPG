// The character library service (#561): list, delete, and what blocks it.
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/characters/hidden_characters.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

Map<String, dynamic> _npc(String id, String name) => {
  'id': id,
  'name': name,
  'role': 'npc',
  'description': 'A fisher.',
};

void main() {
  late MemoryDatabase database;
  late CharacterLibraryService library;

  setUp(() {
    database = MemoryDatabase();
    library = CharacterLibraryService(database);
  });

  Future<void> save(String id, String name) =>
      database.put('characters', id, _npc(id, name));

  test(
    'lists every character by name then id, with the campaigns using it',
    () async {
      await saveCampaignRows(database, 'a');
      await save('z2', 'zed');
      await save('z1', 'Zed');
      await save('b', 'Bram');
      await database.put('characters', 'blank', {'id': 'blank', 'role': 'npc'});

      final listed = await library.list();

      expect(
        [for (final c in listed) c.id],
        ['user-a', 'b', 'npc-a', 'blank', 'z1', 'z2'],
      );
      expect(
        [for (final c in listed) c.name],
        ['Ari', 'Bram', 'Edrin', 'Unnamed character', 'Zed', 'zed'],
      );
      expect(listed.firstWhere((c) => c.id == 'user-a').usedBy, ['Ash Coast']);
      expect(listed.firstWhere((c) => c.id == 'b').usedBy, isEmpty);
    },
  );

  test('deletes an unused character', () async {
    await save('b', 'Bram');

    await library.delete('b');

    expect(await database.get('characters', 'b'), isNull);
  });

  Future<List<String>> listed() async => [
    for (final c in await library.list()) c.id,
  ];

  test('one a campaign uses leaves the library, and its row stays', () async {
    await saveCampaignRows(
      database,
      'a',
      campaign: {
        additionalNpcIdsKey: ['bram'],
      },
    );
    await save('bram', 'Bram');
    await save('cora', 'Cora');

    for (final id in ['user-a', 'npc-a', 'bram']) {
      expect(await library.delete(id), ['Ash Coast']);
      expect(await database.get('characters', id), isNotNull);
    }
    expect(await library.delete('cora'), isEmpty);

    expect(await listed(), isEmpty);
    final campaigns = LocalCampaignStore.fromDatabase(database);
    expect((await campaigns.listCampaigns()).single.cast, [
      'Ari',
      'Edrin',
      'Bram',
    ]);
    expect(await campaigns.charactersNamed('Bram', 'npc'), isEmpty);
  });

  test('it goes for good with the last campaign that uses it', () async {
    for (final id in ['a', 'b']) {
      await saveCampaignRows(
        database,
        id,
        campaign: {'user_character_id': 'ari'},
      );
    }
    await save('ari', 'Ari');
    await library.delete('ari');
    final deleter = CampaignDeleter(database);

    await deleter.delete('a');
    expect(await database.get('characters', 'ari'), isNotNull);

    await deleter.delete('b');
    expect(await database.get('characters', 'ari'), isNull);
    // Those the player did not delete stay.
    expect(await listed(), ['user-a', 'user-b', 'npc-a', 'npc-b']);
    expect(await HiddenCharacters(database).ids(), isEmpty);
  });

  test('an NPC deleted earlier goes when it leaves the campaign', () async {
    await saveCampaignRows(
      database,
      'a',
      campaign: {
        additionalNpcIdsKey: ['bram', 'cora'],
      },
    );
    await save('bram', 'Bram');
    await save('cora', 'Cora');
    await library.delete('bram');
    final cast = CampaignCastService(
      database,
      characters: LocalCampaignStore.fromDatabase(database),
    );
    expect(
      {for (final m in (await cast.load('a')).members) m.id: m.deleted},
      {'bram': true, 'cora': false},
    );

    await cast.remove('a', 'bram');
    await cast.remove('a', 'cora');

    expect(await database.get('characters', 'bram'), isNull);
    expect(
      [for (final c in (await cast.load('a')).candidates) c.json['id']],
      ['cora'],
    );
  });

  test('saving it again offers it again', () async {
    await saveCampaignRows(database, 'a');
    await library.delete('npc-a');

    await LocalCampaignStore.fromDatabase(database)
        .saveCharacter(character: _npc('npc-a', 'Edrin'), expectedRole: 'npc');

    expect(await listed(), contains('npc-a'));
  });

  test('a copy of one deleted is not removed as a duplicate', () async {
    await saveCampaignRows(database, 'a', campaign: {'primary_npc_id': 'b1'});
    await save('b1', 'Bram');
    await save('b2', 'Bram');
    await library.delete('b1');

    expect(await library.removeDuplicates(), 0);
    expect(await listed(), contains('b2'));
  });

  test('an NPC removed from the campaign does not block', () async {
    await saveCampaignRows(database, 'a', campaign: {additionalNpcIdsKey: []});
    await save('bram', 'Bram');

    await library.delete('bram');

    expect(await database.get('characters', 'bram'), isNull);
  });

  test('deleting a missing id does nothing', () async {
    await save('b', 'Bram');

    await library.delete('nobody');

    expect(await database.get('characters', 'b'), isNotNull);
  });

  test('a deleted character is no longer offered to a campaign', () async {
    await saveCampaignRows(database, 'a');
    await save('cora', 'Cora');
    final cast = CampaignCastService(
      database,
      characters: LocalCampaignStore(
        campaigns: LocalCampaignRepository(database),
        characters: LocalCharacterRepository(database),
      ),
    );
    expect(
      [for (final c in (await cast.load('a')).candidates) c.json['id']],
      ['cora'],
    );

    await library.delete('cora');

    expect((await cast.load('a')).candidates, isEmpty);
  });

  test('a character from a card names its card, or the link when it is gone '
      '(#785)', () async {
    await save('card', 'The Ashford Family');
    await database.put('characters', 'mara', {
      ..._npc('mara', 'Mara'),
      'extensions': {
        sourceCardKey: {
          'id': 'card',
          'name': 'Ashford Family (old name)',
          'fingerprint': 'sha256:1',
        },
      },
    });

    var listed = await library.list();
    final mara = listed.firstWhere((c) => c.id == 'mara');
    expect(mara.sourceCard!.id, 'card');
    expect(mara.sourceCard!.fingerprint, 'sha256:1');
    expect(mara.sourceName, 'The Ashford Family');
    final card = listed.firstWhere((c) => c.id == 'card');
    expect(card.sourceCard, isNull);
    expect(card.sourceName, isNull);

    // Deleting the card keeps the link and its stored name.
    await library.delete('card');
    listed = await library.list();
    expect(listed.single.sourceName, 'Ashford Family (old name)');
    expect(listed.single.sourceCard!.id, 'card');
  });
}
