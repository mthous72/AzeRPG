// The character library service (#561): list, delete, and what blocks it.
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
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

  test('refuses a character used as the player or the primary NPC', () async {
    await saveCampaignRows(database, 'a');

    for (final id in ['user-a', 'npc-a']) {
      await expectLater(
        library.delete(id),
        throwsA(
          isA<CharacterInUse>().having(
            (e) => e.message,
            'message',
            contains('Ash Coast'),
          ),
        ),
      );
      expect(await database.get('characters', id), isNotNull);
    }
  });

  test('refuses another NPC of a campaign, even with its own copy', () async {
    await saveCampaignRows(
      database,
      'a',
      campaign: {
        additionalNpcIdsKey: ['bram'],
        'character_copies': {'bram': _npc('bram', 'Bram the Copy')},
      },
    );
    await save('bram', 'Bram');

    await expectLater(library.delete('bram'), throwsA(isA<CharacterInUse>()));
    expect(await database.get('characters', 'bram'), isNotNull);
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
