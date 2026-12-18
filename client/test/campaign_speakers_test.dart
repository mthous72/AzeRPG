// A story's speakers for read-aloud (#772): the same order and filters as a
// turn's cast, so the handles a reply was tagged with read back to the right
// characters.
import 'package:azerpg_client/services/speech/campaign_speakers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_database.dart';

Map<String, dynamic> _card(String id, String name, String role) => {
  'id': id,
  'name': name,
  'role': role,
};

void main() {
  late MemoryDatabase db;

  setUp(() async {
    db = MemoryDatabase();
    await db.put('characters', 'pc', _card('pc', 'Ari', 'user'));
    await db.put('characters', 'oren', _card('oren', 'Oren', 'npc'));
    await db.put('characters', 'mara', _card('mara', 'Mara', 'npc'));
    await db.put('characters', 'dupe', _card('dupe', 'oren', 'npc'));
    await db.put('characters', 'hero', _card('hero', 'Hero', 'user'));
  });

  test(
    'primary NPC first, then the others in order, with the player',
    () async {
      await db.put('campaigns', 'c1', {
        'id': 'c1',
        'user_character_id': 'pc',
        'primary_npc_id': 'oren',
        'additional_npc_ids': ['mara'],
      });
      final speakers = await CampaignSpeakersLoader(db).load('c1');
      expect(speakers.npcIds, ['oren', 'mara']);
      expect([for (final s in speakers.cast.speakers) s.handle], ['c1', 'c2']);
      expect(speakers.cast.lookup('c2')?.characterId, 'mara');
      expect(speakers.cast.player?.characterId, 'pc');
    },
  );

  test('skips a stored non-NPC, a repeated name, a missing card', () async {
    await db.put('campaigns', 'c1', {
      'id': 'c1',
      'user_character_id': 'pc',
      'primary_npc_id': 'oren',
      'additional_npc_ids': ['hero', 'dupe', 'gone', 'mara'],
    });
    final speakers = await CampaignSpeakersLoader(db).load('c1');
    expect(speakers.npcIds, ['oren', 'mara']);
  });

  test('uses the campaign\'s own copy of a character\'s name', () async {
    await db.put('campaigns', 'c1', {
      'id': 'c1',
      'user_character_id': 'pc',
      'primary_npc_id': 'oren',
      'character_copies': {'oren': _card('oren', 'Orin', 'npc')},
    });
    final speakers = await CampaignSpeakersLoader(db).load('c1');
    expect(speakers.npcs.single.name, 'Orin');
  });

  test('a story with no NPC, or not stored, has no speakers', () async {
    await db.put('campaigns', 'c1', {'id': 'c1', 'user_character_id': 'pc'});
    expect((await CampaignSpeakersLoader(db).load('c1')).cast.isEmpty, isTrue);
    expect((await CampaignSpeakersLoader(db).load('gone')).npcs, isEmpty);
  });

  test('buildSpeakerCast names the player last and not in the prompt', () {
    final cast = buildSpeakerCast(
      npc: (id: 'a', name: 'A'),
      others: [(id: 'b', name: 'B')],
      player: (id: 'p', name: 'P'),
    );
    expect(cast.speakers.map((s) => s.characterId), ['a', 'b']);
    expect(cast.player?.handle, 'p');
  });
}
