// Experience points (#801): a campaign can level the player character up by
// XP instead of milestones. The story awards XP, the Characters view shows it
// with the next threshold, the prompt tells the model how to award it, and
// reaching a threshold offers the level-up of #572.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/level_up_service.dart';
import 'package:azerpg_client/services/campaigns/play_sheet.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _id = 'c';
const _user = 'user-c';

MechanicalState stateAt({int level = 1, int? xp}) => MechanicalState.validate({
  'hit_points_current': 10,
  'hit_points_maximum': 10,
  'level': level,
  if (xp != null) 'experience_points': xp,
});

Map<String, dynamic> award({
  Object? amount = 300,
  String? character = 'player',
  String? extra,
}) => {
  'type': 'mechanical_change',
  'updates': {
    if (character != null) 'character': character,
    'change': experienceGainedChange,
    'amount': amount,
    if (extra != null) extra: 1,
  },
  'reason': 'They won the fight.',
};

MechanicalResult apply(
  List<Map<String, dynamic>> proposals, {
  required MechanicalState player,
  bool experience = true,
}) => applyMechanicalProposals(
  Turn.validate({
    'id': 'turn-1',
    'campaign_id': _id,
    'player_input': 'act',
    'narration': 'Time passes.',
    'proposed_updates': proposals,
  }),
  {
    MechanicalTarget.player: MechanicalCharacter(
      characterId: _user,
      name: 'Ari',
      state: player,
    ),
    MechanicalTarget.npc: MechanicalCharacter(
      characterId: 'npc-c',
      name: 'Edrin',
      state: stateAt(),
    ),
  },
  experience: experience,
);

List<String> problems(MechanicalResult result) => [
  for (final rejected in result.rejected) rejected.problem,
];

void main() {
  group('the XP table', () {
    test('has the SRD thresholds for levels 1 to 20', () {
      expect(experienceThresholds, hasLength(20));
      expect(experienceForLevel(1), 0);
      expect(experienceForLevel(2), 300);
      expect(experienceForLevel(5), 6500);
      expect(experienceForLevel(20), 355000);
    });

    test('maps XP to the level it reaches', () {
      expect(levelForExperience(0), 1);
      expect(levelForExperience(299), 1);
      expect(levelForExperience(300), 2);
      expect(levelForExperience(2699), 3);
      expect(levelForExperience(2700), 4);
      expect(levelForExperience(355000), 20);
      expect(levelForExperience(999999), 20);
    });

    test('holds a level out of range to 1 to 20', () {
      expect(experienceForLevel(0), 0);
      expect(experienceForLevel(25), 355000);
    });

    test('a character with no XP has what its level starts at', () {
      expect(experienceOf(stateAt(level: 3)), 900);
      expect(experienceOf(stateAt(level: 3, xp: 1000)), 1000);
      expect(experienceOf(MechanicalState.validate(const {})), 0);
    });

    test('the field is left out of a stored state until it is awarded', () {
      expect(stateAt().json.containsKey('experience_points'), isFalse);
      expect(awardExperience(stateAt(), 50).json['experience_points'], 50);
      expect(storyTrackedMechanicalKeys, contains('experience_points'));
    });

    test('an award adds to the total and stops at the most', () {
      expect(experienceOf(awardExperience(stateAt(level: 3), 300)), 1200);
      expect(
        experienceOf(awardExperience(stateAt(xp: maxExperience), 100)),
        maxExperience,
      );
    });
  });

  group('the Level up by rule', () {
    test('is milestones by default, and the standard rules', () {
      expect(EngineRules.standard.levelUpBy, LevelUpBy.milestones);
      expect(EngineRules.standard.usesExperience, isFalse);
      expect(EngineRules.standard.toJson(), isEmpty);
    });

    test('is stored only when it is experience', () {
      const rules = EngineRules(levelUpBy: LevelUpBy.experience);

      expect(rules.isStandard, isFalse);
      expect(rules.toJson(), {'level_up_by': 'experience'});
      expect(EngineRules.fromJson(rules.toJson()), rules);
    });

    test('reads an unknown value as milestones', () {
      expect(
        EngineRules.fromJson({'level_up_by': 'luck'}).levelUpBy,
        LevelUpBy.milestones,
      );
      expect(
        EngineRules.fromJson({'level_up_by': 3}).levelUpBy,
        LevelUpBy.milestones,
      );
    });

    test('copyWith keeps it, changes it, and ignores an unknown value', () {
      final xp = EngineRules.standard.copyWith(levelUpBy: LevelUpBy.experience);

      expect(xp.usesExperience, isTrue);
      expect(xp.copyWith(dcAdjustment: 1).usesExperience, isTrue);
      expect(xp.copyWith(levelUpBy: 'luck').levelUpBy, LevelUpBy.experience);
      expect(
        xp.copyWith(levelUpBy: LevelUpBy.milestones),
        EngineRules.standard,
      );
    });

    test('is read from a campaign row', () {
      expect(campaignEngineRules({}).usesExperience, isFalse);
      expect(
        campaignEngineRules({
          engineRulesKey: {'level_up_by': 'experience'},
        }).usesExperience,
        isTrue,
      );
    });
  });

  group('an xp_gained change', () {
    test('adds to the player character\'s XP and says so', () {
      final result = apply([award(amount: 300)], player: stateAt());

      expect(problems(result), isEmpty);
      expect(
        result.characters[MechanicalTarget.player]!.state.experiencePoints,
        300,
      );
      expect(result.outcomes.single.summary, 'Ari gains 300 XP (300 XP).');
    });

    test('starts from the XP the character\'s level has', () {
      final result = apply([award(amount: 100)], player: stateAt(level: 3));

      expect(
        result.characters[MechanicalTarget.player]!.state.experiencePoints,
        1000,
      );
    });

    test('adds up across changes in a turn', () {
      final result = apply([
        award(amount: 100),
        award(amount: 250),
      ], player: stateAt());

      expect(
        result.characters[MechanicalTarget.player]!.state.experiencePoints,
        350,
      );
    });

    test('does not need the character named', () {
      final result = apply([award(character: null)], player: stateAt());

      expect(problems(result), isEmpty);
    });

    test('is refused in a campaign that levels up by milestones', () {
      final result = apply([award()], player: stateAt(), experience: false);

      expect(problems(result), [
        'this campaign levels up by milestones, not XP',
      ]);
      expect(
        result.characters[MechanicalTarget.player]!.state.experiencePoints,
        isNull,
      );
    });

    test('is refused for an NPC', () {
      final result = apply([award(character: 'npc')], player: stateAt());

      expect(problems(result), ['only the player character earns XP']);
    });

    test('is refused with an amount out of range or not a whole number', () {
      for (final amount in <Object?>[
        0,
        -5,
        maxExperienceChange + 1,
        2.5,
        '9',
      ]) {
        final result = apply([award(amount: amount)], player: stateAt());

        expect(problems(result), hasLength(1), reason: '$amount');
      }
    });

    test('is refused with a field a change does not have', () {
      final result = apply([award(extra: 'item')], player: stateAt());

      expect(problems(result), ['it has fields a change does not have']);
    });
  });

  group('the prompt', () {
    String instructions({required bool experience, MechanicalState? player}) =>
        mechanicsInstructions(
          player: MechanicalCharacter(
            characterId: _user,
            name: 'Ari',
            state: player ?? stateAt(level: 3),
          ),
          npc: null,
          experience: experience,
        );

    test('tells the model the XP, the next threshold and how to award it', () {
      final text = instructions(experience: true);

      expect(text, contains('Ari has 900 XP. Level 4 needs 2700 XP.'));
      expect(text, contains('"change": "xp_gained"'));
    });

    test('has no XP for a campaign that levels up by milestones', () {
      expect(instructions(experience: false), isNot(contains('xp_gained')));
    });

    test('says a level 20 character is at the highest level', () {
      expect(
        instructions(experience: true, player: stateAt(level: 20)),
        contains('highest level'),
      );
    });
  });

  group('a played turn', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      requests = [];
      await saveCampaignRows(database, _id);
      final card = (await database.get('characters', _user))!;
      await database.put('characters', _user, {
        ...card,
        'extensions': {characterSheetKey: sheetJson()},
      });
    });

    Future<void> setRules(Map<String, dynamic>? rules) async {
      final row = (await database.get('campaigns', _id))!;
      await database.put('campaigns', _id, {
        ...row,
        if (rules != null) engineRulesKey: rules,
      });
    }

    /// Plays one turn whose model answers with an award of 300 XP; returns
    /// what the player is told the turn changed.
    Future<List<String>> play() async {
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
                  'narration': 'The bandits flee.',
                  'proposals': [award()],
                }),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      final told = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: _id,
        playerInput: 'fight the bandits',
      )) {
        if (event case TurnStateOutcome(:final summary)) told.add(summary);
      }
      return told;
    }

    String systemPrompt() =>
        messageText((requests.last['messages'] as List).first);

    test(
      'an XP campaign gets the XP instruction, and the award is kept',
      () async {
        await setRules({'level_up_by': 'experience'});

        final told = await play();

        expect(systemPrompt(), contains('Experience: Ari has 0 XP.'));
        expect(told, contains('Ari gains 300 XP (300 XP).'));
        final story = await EngineStateStore(database)
            .mechanicalState(_id, _user);
        expect(story!.experiencePoints, 300);
      },
    );

    test(
      'a milestone campaign has no XP instruction, and refuses an award',
      () async {
        await setRules(null);

        final told = await play();

        expect(systemPrompt(), isNot(contains('xp_gained')));
        expect(told.where((line) => line.contains('XP')), isEmpty);
        final story = await EngineStateStore(database)
            .mechanicalState(_id, _user);
        expect(story?.experiencePoints, isNull);
      },
    );
  });

  group('the Characters view and the level-up offer', () {
    late MemoryDatabase database;
    late LevelUpService service;
    late CampaignCharactersService characters;

    Future<void> useExperience() async {
      final row = (await database.get('campaigns', _id))!;
      await database.put('campaigns', _id, {
        ...row,
        engineRulesKey: {'level_up_by': 'experience'},
      });
    }

    Future<void> giveXp(int xp) =>
        EngineStateStore(database)
            .saveMechanicalState(_id, _user, stateAt(xp: xp));

    Future<void> giveSheet(int level) async {
      final row = (await database.get('characters', _user))!;
      await database.put('characters', _user, {
        ...row,
        'extensions': {
          characterSheetKey: sheetJson(
            level: level,
            subclass: level >= 3 ? 'champion' : null,
          ),
        },
      });
    }

    Future<List<String>> vitals({bool experience = true}) async {
      final loaded = await characters.load(_id);
      return playSheetOf(
        loaded.characters.first,
        rules: loaded.rules,
        experience: loaded.experience && experience,
      ).section('vitals')!.lines;
    }

    setUp(() async {
      database = MemoryDatabase();
      await saveCampaignRows(database, _id);
      await giveSheet(1);
      characters = CampaignCharactersService(
        database,
        rules: () async => loadSrdRules(),
      );
      service = LevelUpService(
        database,
        OutlineService(database: database, mode: ProviderMode.offline),
        characters,
      );
    });

    test('shows no XP for a campaign that levels up by milestones', () async {
      expect(
        (await vitals()).where((line) => line.startsWith('Experience')),
        isEmpty,
      );
    });

    test('shows the XP and the next threshold', () async {
      await useExperience();

      expect(await vitals(), contains('Experience: 0 of 300 XP'));

      await giveXp(450);

      expect(await vitals(), contains('Experience: 450 of 300 XP'));
    });

    test('shows XP only for the player character', () async {
      await useExperience();
      final loaded = await characters.load(_id);

      final npc = playSheetOf(
        loaded.characters[1],
        rules: loaded.rules,
        experience: true,
      );

      expect(
        npc.section('vitals')?.lines ?? const [],
        isNot(contains(startsWith('Experience'))),
      );
    });

    test('offers nothing below the next threshold', () async {
      await useExperience();
      await giveXp(299);

      expect(await service.offer(_id), isNull);
    });

    test('offers the next level at the threshold, with the XP', () async {
      await useExperience();
      await giveXp(300);

      final offer = (await service.offer(_id))!;

      expect(offer.byExperience, isTrue);
      expect(offer.experience, 300);
      expect(offer.actId, isNull);
      expect(offer.level, 1);
      expect(offer.newLevel, 2);
    });

    test('offers one level at a time when an award passes two', () async {
      await useExperience();
      await giveXp(900);

      expect((await service.offer(_id))!.newLevel, 2);

      await giveSheet(2);

      expect((await service.offer(_id))!.newLevel, 3);

      await giveSheet(3);

      expect(await service.offer(_id), isNull);
    });

    test('taking the level ends the offer', () async {
      await useExperience();
      await giveXp(300);
      final offer = (await service.offer(_id))!;

      expect(await service.settleIfLevelled(offer, _id), isFalse);
      await giveSheet(2);

      expect(await service.settleIfLevelled(offer, _id), isTrue);
      expect(await service.offer(_id), isNull);
    });

    test('skipping hides it until more XP is earned', () async {
      await useExperience();
      await giveXp(300);

      await service.settle((await service.offer(_id))!, _id);

      expect(await service.offer(_id), isNull);
      final row = (await database.get('campaigns', _id))!;
      expect(skippedExperience(row), 300);

      await giveXp(350);

      expect((await service.offer(_id))!.experience, 350);
    });

    test(
      'a character with no XP yet is at the XP its sheet level has',
      () async {
        await useExperience();
        await giveSheet(3);

        expect(await service.offer(_id), isNull);
        expect(await vitals(), contains('Experience: 900 of 2700 XP'));
      },
    );

    test('offers nothing at level 20, in a narrative campaign or without a '
        'sheet', () async {
      await useExperience();
      await giveXp(400000);
      await giveSheet(20);
      expect(await service.offer(_id), isNull);

      await giveSheet(1);
      final row = (await database.get('campaigns', _id))!;
      await database.put('campaigns', _id, {
        ...row,
        playStyleKey: PlayStyle.narrative,
      });
      expect(await service.offer(_id), isNull);

      await database.put('campaigns', _id, row);
      final card = (await database.get('characters', _user))!;
      await database.put('characters', _user, {...card}..remove('extensions'));
      expect(await service.offer(_id), isNull);
    });

    test(
      'switching to milestones brings back the act rule and keeps the XP',
      () async {
        await useExperience();
        await giveXp(300);
        expect(await service.offer(_id), isNotNull);

        final row = (await database.get('campaigns', _id))!;
        await database.put('campaigns', _id, {...row}..remove(engineRulesKey));

        // No finished act, so no offer; the XP stays on the story row.
        expect(await service.offer(_id), isNull);
        final story = await EngineStateStore(database)
            .mechanicalState(_id, _user);
        expect(story!.experiencePoints, 300);
      },
    );
  });
}
