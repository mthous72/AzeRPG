// Level-ups at milestones (#572): a finished act earns the player's
// character a level, offered once per act until it is taken or skipped.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/level_up_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const _id = 'c';

const _parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 2,
};

/// [outline] with each beat of the acts in [acts] given [status].
OutlineDraft withStatus(OutlineDraft outline, Set<int> acts, String status) {
  final done = <String>{
    for (final index in acts)
      for (final sceneId in outline.acts[index].sceneIds)
        ...outline.scenes.firstWhere((s) => s.id == sceneId).beatIds,
  };
  return OutlineDraft.raw({
    ...outline.json,
    'beats': [
      for (final beat in outline.beats)
        done.contains(beat.id) ? {...beat.json, 'status': status} : beat.json,
    ],
  });
}

void main() {
  group('the rule', () {
    late OutlineDraft outline;

    setUp(() async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, _id);
      final outlines = OutlineService(
        database: database,
        mode: ProviderMode.offline,
      );
      final draft = await outlines.generate(_id, _parameters);
      outline = await outlines.review(
        _id,
        draft.version,
        accept: true,
        reason: 'Good.',
      );
    });

    test('no act is finished while its beats are open', () {
      expect(outline.acts, hasLength(2));
      expect(finishedActs(outline), isEmpty);
      expect(pendingLevelUpAct(outline, {}), isNull);
    });

    test('an act whose beats are all played out is finished', () {
      final played = withStatus(outline, {0}, BeatStatus.completed);

      expect(
        [for (final act in finishedActs(played)) act.id],
        [outline.acts[0].id],
      );
    });

    test('skipped, invalidated and replaced beats count as played out', () {
      for (final status in [
        BeatStatus.skipped,
        BeatStatus.invalidated,
        BeatStatus.replaced,
      ]) {
        final played = withStatus(outline, {0}, status);
        expect(finishedActs(played), hasLength(1), reason: status);
      }
    });

    test('one open beat keeps the act open', () {
      final played = withStatus(outline, {0}, BeatStatus.completed);
      final reopened = OutlineDraft.raw({
        ...played.json,
        'beats': [
          for (final (index, beat) in played.beats.indexed)
            index == 0
                ? {...beat.json, 'status': BeatStatus.active}
                : beat.json,
        ],
      });

      expect(finishedActs(reopened), isEmpty);
    });

    test('the pending act is the first one not yet rewarded', () {
      final played = withStatus(outline, {0, 1}, BeatStatus.completed);

      expect(pendingLevelUpAct(played, {})!.id, outline.acts[0].id);
      expect(
        pendingLevelUpAct(played, {outline.acts[0].id})!.id,
        outline.acts[1].id,
      );
      expect(
        pendingLevelUpAct(played, {outline.acts[0].id, outline.acts[1].id}),
        isNull,
      );
    });

    test('no outline earns nothing', () {
      expect(finishedActs(null), isEmpty);
    });

    test('rewarded acts are read from the campaign row', () {
      expect(rewardedActIds(null), isEmpty);
      expect(
        rewardedActIds({
          rewardedActsKey: ['a', 2, 'b'],
        }),
        {'a', 'b'},
      );
    });
  });

  group('the service', () {
    late MemoryDatabase database;
    late OutlineService outlines;
    late LevelUpService service;
    late OutlineDraft approved;

    Future<void> givePlayerSheet(int level) async {
      final row = (await database.get('characters', 'user-$_id'))!;
      await database.put('characters', 'user-$_id', {
        ...row,
        'extensions': {
          characterSheetKey: sheetJson(
            level: level,
            subclass: level >= 3 ? 'champion' : null,
          ),
        },
      });
    }

    Future<void> finishActs(Set<int> acts) async {
      final played = withStatus(approved, acts, BeatStatus.completed);
      await database.applyChanges(
        LocalChanges(rows: [EngineStateStore.outlineRow(played)]),
      );
    }

    setUp(() async {
      database = MemoryDatabase();
      await saveCampaignRows(database, _id);
      outlines = OutlineService(database: database, mode: ProviderMode.offline);
      final draft = await outlines.generate(_id, _parameters);
      approved = await outlines.review(
        _id,
        draft.version,
        accept: true,
        reason: 'Good.',
      );
      service = LevelUpService(
        database,
        outlines,
        CampaignCharactersService(database, rules: () async => loadSrdRules()),
      );
      await givePlayerSheet(1);
    });

    test('offers nothing before an act is finished', () async {
      expect(await service.offer(_id), isNull);
    });

    test('offers the next level once an act is finished', () async {
      await finishActs({0});

      final offer = (await service.offer(_id))!;

      expect(offer.actId, approved.acts[0].id);
      expect(offer.actTitle, approved.acts[0].title);
      expect(offer.characterId, 'user-$_id');
      expect(offer.level, 1);
      expect(offer.newLevel, 2);
    });

    test(
      'skipping an act drops its offer, and the next act offers again',
      () async {
        await finishActs({0, 1});

        final first = (await service.offer(_id))!;
        await service.settle(first, _id);
        final second = (await service.offer(_id))!;
        await service.settle(second, _id);

        expect(second.actId, approved.acts[1].id);
        expect(await service.offer(_id), isNull);
        final row = (await database.get('campaigns', _id))!;
        expect(rewardedActIds(row), {approved.acts[0].id, approved.acts[1].id});
      },
    );

    test('settling keeps the rest of the campaign row', () async {
      await finishActs({0});
      final before = (await database.get('campaigns', _id))!;

      await service.settle((await service.offer(_id))!, _id);

      final after = (await database.get('campaigns', _id))!;
      expect({...after}..remove(rewardedActsKey), before);
    });

    test('taking the level counts only when the sheet reached it', () async {
      await finishActs({0});
      final offer = (await service.offer(_id))!;

      expect(await service.settleIfLevelled(offer, _id), isFalse);
      expect(await service.offer(_id), isNotNull);

      await givePlayerSheet(2);

      expect(await service.settleIfLevelled(offer, _id), isTrue);
      expect(await service.offer(_id), isNull);
    });

    Future<CharacterSheet> companion() async {
      final cast = await CampaignCharactersService(
        database,
        rules: () async => loadSrdRules(),
      ).load(_id);
      return cast.characters.singleWhere((c) => c.id == 'npc-$_id').sheet!;
    }

    test('the main NPC with a sheet levels with the player', () async {
      final row = (await database.get('characters', 'npc-$_id'))!;
      await database.put('characters', 'npc-$_id', {
        ...row,
        'extensions': {
          ...row['extensions'] as Map,
          characterSheetKey: sheetJson(
            level: 3,
            subclass: 'champion',
            improvements: const {},
          ),
        },
      });

      final raised = await service.levelCompanions(_id);

      expect(raised.single.level, 4);
      final sheet = await companion();
      expect(sheet.level, 4);
      // The two new points are spent.
      expect(sheet.improvements.values.fold(0, (a, b) => a + b), 2);
    });

    test('a companion without a sheet is left alone', () async {
      expect(await service.levelCompanions(_id), isEmpty);
    });

    test('offers nothing at level 20', () async {
      await givePlayerSheet(20);
      await finishActs({0});

      expect(await service.offer(_id), isNull);
    });

    test('offers nothing without a sheet', () async {
      final row = (await database.get('characters', 'user-$_id'))!;
      await database.put(
        'characters',
        'user-$_id',
        {...row}..remove('extensions'),
      );
      await finishActs({0});

      expect(await service.offer(_id), isNull);
    });

    test('offers nothing in a narrative campaign', () async {
      await finishActs({0});
      final row = (await database.get('campaigns', _id))!;
      await database.put('campaigns', _id, {
        ...row,
        playStyleKey: PlayStyle.narrative,
      });

      expect(await service.offer(_id), isNull);
    });

    test('offers nothing for a campaign that is not on this device', () async {
      expect(await service.offer('missing'), isNull);
    });
  });
}
