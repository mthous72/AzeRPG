// Game master stories (#779): a campaign with no player character. It saves,
// lists, duplicates, branches, exports and imports; its readers cope with
// there being no player character; the rows and files a game master story
// cannot be in are refused. Existing campaigns stay player stories.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' as engine;
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_duplicator.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/portable/story_exporter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'campaign_portability_test.dart' show seedCampaign;
import 'support/app_storage.dart';
import 'support/memory_database.dart';

LocalCampaignStore _storeOn(MemoryDatabase db) => LocalCampaignStore(
  campaigns: LocalCampaignRepository(db),
  characters: LocalCharacterRepository(db),
  snapshots: LocalSnapshotRepository(db),
  settings: LocalSettingsRepository(db),
);

/// A game master story with an NPC, as the store saves one.
Future<String> _saveGameMaster(MemoryDatabase db) async {
  await db.put('characters', 'gm-npc', {
    'id': 'gm-npc',
    'name': 'Oren',
    'role': 'npc',
    'description': 'Oren of the marsh',
  });
  final summary = await _storeOn(db).createGameMasterStory(
    title: 'Marsh Lights',
    premise: 'Lights over the marsh.',
    primaryNpcId: 'gm-npc',
  );
  return summary.id;
}

void main() {
  useIsolatedAppStorage();

  group('the row', () {
    Map<String, dynamic> row({
      Object? kind,
      Object? player,
      Object? type,
      Object? style = 'narrative',
    }) => {
      'story_kind': ?kind,
      'user_character_id': ?player,
      'campaign_type': ?type,
      'play_style': ?style,
    };

    test('a row with no kind is a player story', () {
      expect(campaignStoryKind({'user_character_id': 'a'}), 'player');
      expect(isGameMasterStory({'user_character_id': 'a'}), isFalse);
      expect(isGameMasterStory(row(kind: 'game_master')), isTrue);
    });

    test('a player story needs a player character', () {
      expect(storyKindProblem(row(player: 'a', style: 'rules')), isNull);
      expect(
        storyKindProblem(row(kind: 'player', style: 'rules')),
        contains('needs a player character'),
      );
      expect(
        storyKindProblem(row(style: 'rules')),
        contains('needs a player character'),
      );
      expect(storyKindProblem(row(player: '', style: 'rules')), isNotNull);
    });

    test('a game master story has none, and plays either style', () {
      expect(storyKindProblem(row(kind: 'game_master')), isNull);
      expect(
        storyKindProblem(row(kind: 'game_master', type: 'adventure')),
        isNull,
      );
      expect(
        storyKindProblem(row(kind: 'game_master', player: 'a')),
        contains('no player character'),
      );
      expect(
        storyKindProblem(row(kind: 'game_master', type: 'romance')),
        contains('not known'),
      );
      // The D&D 5e style is allowed (#784): its NPCs roll and have hit
      // points.
      expect(
        storyKindProblem(row(kind: 'game_master', style: 'rules')),
        isNull,
      );
      expect(
        storyKindProblem(row(kind: 'game_master', style: 'narrative')),
        isNull,
      );
      expect(
        storyKindProblem(row(kind: 'ghost', player: 'a')),
        contains('not known'),
      );
    });

    test('the engine campaign reads both kinds and checks them', () {
      final base = {'id': 'c', 'title': 't', 'premise': 'p'};
      final player = engine.Campaign.validate({
        ...base,
        'user_character_id': 'a',
      });
      expect(player.isGameMaster, isFalse);
      expect(player.userCharacterId, 'a');

      final master = engine.Campaign.validate({
        ...base,
        'story_kind': 'game_master',
      });
      expect(master.isGameMaster, isTrue);
      expect(master.userCharacterId, isNull);

      expect(
        () => engine.Campaign.validate({
          ...base,
          'story_kind': 'game_master',
          'user_character_id': 'a',
        }),
        throwsA(anything),
      );
      expect(() => engine.Campaign.validate(base), throwsA(anything));
    });
  });

  group('the store', () {
    late MemoryDatabase db;
    setUp(() => db = MemoryDatabase());

    test('saves a game master story with no player character', () async {
      final id = await _saveGameMaster(db);
      final row = (await db.get('campaigns', id))!;
      expect(row['story_kind'], 'game_master');
      expect(row.containsKey('user_character_id'), isFalse);
      expect(row['play_style'], 'narrative');
      final listed = await _storeOn(db).listCampaigns();
      expect(listed.map((c) => c.id), contains(id));
    });

    test('saves a game master story that plays D&D 5e (#784)', () async {
      await db.put('characters', 'gm-npc', {
        'id': 'gm-npc',
        'name': 'Oren',
        'role': 'npc',
        'description': 'Oren of the marsh',
      });
      final summary = await _storeOn(db).createGameMasterStory(
        title: 'Marsh Lights',
        premise: 'Lights over the marsh.',
        primaryNpcId: 'gm-npc',
        playStyle: 'rules',
      );
      final row = (await db.get('campaigns', summary.id))!;
      expect(row['story_kind'], 'game_master');
      expect(row['play_style'], 'rules');
      expect(storyKindProblem(row), isNull);
    });

    test('a player story keeps no story kind on its row', () async {
      await seedCampaign(db, 'p1');
      final row = (await db.get('campaigns', 'p1'))!;
      expect(row.containsKey('story_kind'), isFalse);
      expect(isGameMasterStory(row), isFalse);
    });
  });

  group('readers cope with no player character', () {
    late MemoryDatabase db;
    late String id;
    setUp(() async {
      db = MemoryDatabase();
      id = await _saveGameMaster(db);
    });

    test('cards, characters, summary and story export', () async {
      final campaign = (await db.get('campaigns', id))!;
      expect(await CampaignCards(db).cardIn(campaign, null), isNull);
      expect(await CampaignCards(db).card(id, null), isNull);

      expect(await CampaignCharactersService(db).load(id), isNotNull);
      expect(await StoryExporter(db).export(id), isNotNull);

      final summaries = await _storeOn(db).listCampaigns();
      expect(summaries.where((c) => c.id == id), hasLength(1));
    });
  });

  group('bundles', () {
    late MemoryDatabase phone;
    late String id;
    setUp(() async {
      phone = MemoryDatabase();
      id = await _saveGameMaster(phone);
      await seedCampaign(phone, 'p1');
    });

    test('a game master story round trips as format 12', () async {
      final export = await CampaignPorter(phone).exportFile([id]);
      final document = jsonDecode(utf8.decode(export.bytes)) as Map;
      expect(
        document['format_version'],
        CampaignBundle.gameMasterFormatVersion,
      );
      expect(CampaignBundle.formatVersion, greaterThanOrEqualTo(12));

      final tablet = MemoryDatabase();
      final porter = CampaignPorter(tablet);
      await porter.apply(
        await porter.plan(CampaignBundle.decode(export.bytes)),
      );
      final imported = (await tablet.list('campaigns')).single;
      expect(imported['story_kind'], 'game_master');
      expect(imported.containsKey('user_character_id'), isFalse);
      expect(imported['title'], 'Marsh Lights');
      expect((await tablet.list('characters')).map((c) => c['name']), ['Oren']);
    });

    test('a game master story that plays D&D 5e round trips (#784)', () async {
      final rules = MemoryDatabase();
      await rules.put('characters', 'gm-npc', {
        'id': 'gm-npc',
        'name': 'Oren',
        'role': 'npc',
        'description': 'Oren of the marsh',
      });
      final summary = await _storeOn(rules).createGameMasterStory(
        title: 'Marsh Lights',
        premise: 'Lights over the marsh.',
        primaryNpcId: 'gm-npc',
        playStyle: 'rules',
      );
      final export = await CampaignPorter(rules).exportFile([summary.id]);
      final tablet = MemoryDatabase();
      final porter = CampaignPorter(tablet);
      await porter.apply(
        await porter.plan(CampaignBundle.decode(export.bytes)),
      );
      final imported = (await tablet.list('campaigns')).single;
      expect(imported['story_kind'], 'game_master');
      expect(imported['play_style'], 'rules');
    });

    test('a player story is still written in the older format', () async {
      final export = await CampaignPorter(phone).exportFile(['p1']);
      final document = jsonDecode(utf8.decode(export.bytes)) as Map;
      expect(document['format_version'], lessThan(12));
    });

    test('an older build refuses a game master file as a newer one', () {
      // What an app from before #779 does with any version it does not know.
      expect(
        () => CampaignBundle.decode(
          utf8.encode(
            jsonEncode({
              'format': CampaignBundle.format,
              'format_version': CampaignBundle.formatVersion + 1,
              'content': <String, dynamic>{},
            }),
          ),
        ),
        throwsA(
          isA<BundleException>().having(
            (e) => e.toString(),
            'message',
            contains('newer version of AzeRPG'),
          ),
        ),
      );
    });

    test('a file whose game master story has a player is refused', () async {
      final export = await CampaignPorter(phone).exportFile([id]);
      final document =
          jsonDecode(utf8.decode(export.bytes)) as Map<String, dynamic>;
      final content = document['content'] as Map<String, dynamic>;
      final entry =
          (content['campaigns'] as List).single as Map<String, dynamic>;
      (entry['campaign'] as Map<String, dynamic>)['user_character_id'] = 'x';
      document['checksum'] = CampaignBundle.checksumOf(content);
      expect(
        () => CampaignBundle.decode(utf8.encode(jsonEncode(document))),
        throwsA(isA<BundleException>()),
      );
    });
  });

  group('copies', () {
    test('duplicate and branch keep the story a game master story', () async {
      final db = MemoryDatabase();
      final id = await _saveGameMaster(db);
      final copy = await CampaignPorter(db)
          .duplicate(id, title: 'Marsh Lights 2');
      final row = (await db.get('campaigns', copy))!;
      expect(row['story_kind'], 'game_master');
      expect(row.containsKey('user_character_id'), isFalse);

      await db.put('turns', 'gm-t1', {
        'id': 'gm-t1',
        'campaign_id': id,
        'sequence': 1,
        'player_input': 'look',
        'narration': 'Lights drift.',
      });
      await db.put('snapshots', 'snapshot-gm-t1', {
        'id': 'snapshot-gm-t1',
        'campaign_id': id,
        'sequence': 1,
        'created_at': '2026-12-01T00:00:01Z',
      });
      final branch = await CampaignDuplicator(db).branch(id, sequence: 1);
      final branched = (await db.get('campaigns', branch.id))!;
      expect(branched['story_kind'], 'game_master');
    });
  });
}
