// Read-aloud voices travel with the campaign (#772): export at format 13,
// import equal, copies keep them, older files and bad data still import.
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/services/campaigns/campaign_duplicator.dart';
import 'package:azerpg_client/services/campaigns/campaign_voices_service.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/speech/campaign_voices.dart';
import 'package:flutter_test/flutter_test.dart';

import 'campaign_portability_test.dart' show contentOf, fileWith, seedCampaign;
import 'support/memory_database.dart';

void main() {
  late MemoryDatabase phone;
  late MemoryDatabase desktop;

  setUp(() async {
    phone = MemoryDatabase();
    desktop = MemoryDatabase();
    await seedCampaign(phone, 'c1');
  });

  CampaignPorter porterOn(LocalDatabaseApi db) =>
      CampaignPorter(db, clock: () => DateTime.utc(2026, 12, 17, 12));

  Future<void> choose() async {
    final service = CampaignVoicesService(phone);
    await service.setVoice('c1', narratorVoiceKey, 'kokoro', (
      name: 'af_heart',
      locale: 'en-US',
    ));
    await service.setVoice('c1', 'c1-npc', 'device', (
      name: 'x-voice',
      locale: 'en-GB',
    ));
  }

  Future<void> importTo(MemoryDatabase db, Uint8List bytes) async {
    final porter = porterOn(db);
    await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
  }

  int versionOf(Uint8List bytes) =>
      (jsonDecode(utf8.decode(bytes)) as Map)['format_version'] as int;

  test(
    'a campaign with voices exports as format 13 and imports equal',
    () async {
      await choose();
      final bytes = await porterOn(phone).export(['c1']);
      expect(versionOf(bytes), CampaignBundle.readAloudVoicesFormatVersion);
      expect(CampaignBundle.readAloudVoicesFormatVersion, 13);

      await importTo(desktop, bytes);
      final voices = await CampaignVoicesService(desktop).load('c1');
      expect(
        voices.toJson(),
        (await CampaignVoicesService(phone).load('c1')).toJson(),
      );
      expect(voices.voiceFor('c1-npc', 'device')?.locale, 'en-GB');
    },
  );

  test('a campaign without voices keeps its older version', () async {
    final bytes = await porterOn(phone).export(['c1']);
    expect(versionOf(bytes), lessThan(13));
    final content = contentOf(bytes);
    expect(
      ((content['campaigns'] as List).single as Map)['campaign'],
      isNot(contains(readAloudVoicesKey)),
    );
    await importTo(desktop, bytes);
    expect((await CampaignVoicesService(desktop).load('c1')).isEmpty, isTrue);
  });

  test('an older file with no voices imports unchanged', () async {
    final content = contentOf(await porterOn(phone).export(['c1']));
    await importTo(desktop, fileWith(content, version: 9));
    expect((await desktop.get('campaigns', 'c1'))!['title'], 'Marsh Lights');
    expect(
      (await desktop.get('campaigns', 'c1'))!.containsKey(readAloudVoicesKey),
      isFalse,
    );
  });

  test('a file newer than format 13 is refused', () async {
    await choose();
    final content = contentOf(await porterOn(phone).export(['c1']));
    expect(
      () => CampaignBundle.decode(
        fileWith(content, version: CampaignBundle.formatVersion + 1),
      ),
      throwsA(
        isA<BundleException>().having(
          (e) => e.message,
          'message',
          contains('newer version of AzeRPG'),
        ),
      ),
    );
  });

  test('voices of an unknown shape are dropped, not the campaign', () async {
    await choose();
    final content = contentOf(await porterOn(phone).export(['c1']));
    final campaign =
        ((content['campaigns'] as List).single as Map)['campaign'] as Map;
    campaign[readAloudVoicesKey] = {
      'c1-npc': {'device': 'nope'},
      'narrator': {
        'betamax': {'name': 'x'},
      },
    };
    await importTo(desktop, fileWith(content, version: 13));
    expect((await desktop.get('campaigns', 'c1'))!['title'], 'Marsh Lights');
    expect((await CampaignVoicesService(desktop).load('c1')).isEmpty, isTrue);
  });

  test(
    'a copy of the campaign keeps its voices, the original unchanged',
    () async {
      await choose();
      final before = await CampaignVoicesService(phone).load('c1');
      final copy = await CampaignDuplicator(
        phone,
        porter: porterOn(phone),
      ).duplicate('c1');
      final voices = await CampaignVoicesService(phone).load(copy.id);
      expect(voices.toJson(), before.toJson());
      expect(
        (await CampaignVoicesService(phone).load('c1')).toJson(),
        before.toJson(),
      );
    },
  );

  test('a snapshot restore keeps the voices', () async {
    await choose();
    await phone.restoreCampaignTo('c1', 1);
    expect((await CampaignVoicesService(phone).load('c1')).isEmpty, isFalse);
  });

  test(
    'export leaves out voices of characters that are not exported',
    () async {
      await choose();
      final row = (await phone.get('campaigns', 'c1'))!;
      await phone.put('campaigns', 'c1', {
        ...row,
        readAloudVoicesKey: {
          ...(row[readAloudVoicesKey] as Map),
          'stranger': {
            'device': {'name': 'z', 'locale': ''},
          },
        },
      });
      final content = contentOf(await porterOn(phone).export(['c1']));
      final voices =
          (((content['campaigns'] as List).single as Map)['campaign']
                  as Map)[readAloudVoicesKey]
              as Map;
      expect(voices.keys.toSet(), {narratorVoiceKey, 'c1-npc'});
    },
  );
}
