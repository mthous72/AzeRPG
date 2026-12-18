// The voices a player chose for a story's narrator and NPCs (#772): saved on
// the campaign, tolerant of bad data, pruned of removed characters.
import 'package:azerpg_client/services/campaigns/campaign_voices_service.dart';
import 'package:azerpg_client/services/speech/campaign_voices.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_database.dart';

void main() {
  late MemoryDatabase db;
  late CampaignVoicesService service;

  setUp(() async {
    db = MemoryDatabase();
    service = CampaignVoicesService(db);
    await db.put('campaigns', 'c1', {
      'id': 'c1',
      'title': 'Marsh Lights',
      'user_character_id': 'pc',
      'primary_npc_id': 'oren',
      'additional_npc_ids': ['mara'],
    });
  });

  test('a campaign with no voices has none, and no key', () async {
    expect((await service.load('c1')).isEmpty, isTrue);
    expect((await service.load('gone')).isEmpty, isTrue);
    expect(
      (await db.get('campaigns', 'c1'))!.containsKey(readAloudVoicesKey),
      isFalse,
    );
  });

  test('saves, reloads and clears, keeping the rest of the row', () async {
    await service.setVoice('c1', narratorVoiceKey, 'gemini', (
      name: 'Kore',
      locale: '',
    ));
    await service.setVoice('c1', 'oren', 'device', (
      name: 'en-us-x-iom',
      locale: 'en-US',
    ));
    final voices = await service.load('c1');
    expect(voices.voiceFor(narratorVoiceKey, 'gemini')?.name, 'Kore');
    expect(voices.voiceFor('oren', 'device')?.locale, 'en-US');
    expect(voices.voiceFor('oren', 'gemini'), isNull);
    expect((await db.get('campaigns', 'c1'))!['title'], 'Marsh Lights');

    await service.setVoice('c1', 'oren', 'device', null);
    expect((await service.load('c1')).chosen.keys, [narratorVoiceKey]);

    await service.clear('c1');
    expect((await service.load('c1')).isEmpty, isTrue);
    expect(
      (await db.get('campaigns', 'c1'))!.containsKey(readAloudVoicesKey),
      isFalse,
    );
  });

  test('a speaker no longer in the campaign is ignored and pruned', () async {
    final row = (await db.get('campaigns', 'c1'))!;
    await db.put('campaigns', 'c1', {
      ...row,
      readAloudVoicesKey: {
        'oren': {
          'kokoro': {'name': 'af_heart', 'locale': 'en-US'},
        },
        'removed': {
          'kokoro': {'name': 'am_adam', 'locale': 'en-US'},
        },
      },
    });
    expect((await service.load('c1')).chosen.keys, ['oren']);

    await service.setVoice('c1', 'mara', 'kokoro', (
      name: 'bf_emma',
      locale: 'en-GB',
    ));
    final stored =
        (await db.get('campaigns', 'c1'))![readAloudVoicesKey] as Map;
    expect(stored.keys.toSet(), {'oren', 'mara'});
  });

  test('unknown or malformed entries are dropped, never the campaign', () {
    final voices = CampaignVoices.fromJson({
      'oren': {
        'kokoro': {'name': 'af_heart', 'locale': 'en-US'},
        'betamax': {'name': 'x', 'locale': ''},
        'gemini': 'Kore',
        'device': {'name': 7},
      },
      'broken': 'nope',
      '': {
        'device': {'name': 'a', 'locale': ''},
      },
      'mara': {
        'gemini': {'name': 'Puck'},
      },
    });
    expect(voices.chosen.keys.toSet(), {'oren', 'mara'});
    expect(voices.chosen['oren']!.keys, ['kokoro']);
    expect(voices.voiceFor('mara', 'gemini'), (name: 'Puck', locale: ''));
    expect(CampaignVoices.fromJson('nonsense').isEmpty, isTrue);
    expect(CampaignVoices.fromJson(null).isEmpty, isTrue);
  });

  test('round trips through its stored form', () {
    final voices = const CampaignVoices()
        .withVoice('oren', 'device', (name: 'a', locale: 'en-US'))
        .withVoice(narratorVoiceKey, 'kokoro', (name: 'af_heart', locale: ''));
    final again = CampaignVoices.fromJson(voices.toJson());
    expect(again.toJson(), voices.toJson());
    expect(again.overridesFor('device').keys, ['oren']);
  });
}
