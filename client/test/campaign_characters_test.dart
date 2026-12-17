// The play screen's Characters view (#514): the read-only service that
// reads a campaign's characters in play order, and the sheet model that
// turns one into titled sections of display lines.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/play_sheet.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const _id = 'c';

/// A level 3 elf wizard (Evoker) sheet: two cantrips, two prepared spells
/// and one not prepared, a quarterstaff equipped and some gold.
Map<String, dynamic> wizardSheet() => sheetJson(
  cls: 'wizard',
  subclass: 'evoker',
  level: 3,
  species: 'elf',
  background: 'sage',
  base: const [8, 14, 13, 15, 12, 10],
  bonuses: const {'intelligence': 2, 'constitution': 1},
  skills: const ['arcana', 'history', 'investigation', 'perception'],
  equipment: [
    item('quarterstaff', 'Quarterstaff', equipped: true),
    item('dagger', 'Dagger', quantity: 2),
  ],
  gold: 5,
  spells: [
    spell('fire-bolt'),
    spell('light'),
    spell('magic-missile'),
    spell('shield'),
    {'spell': 'sleep', 'prepared': false},
  ],
);

/// Puts [sheet] on [characterId]'s card, with [extra] card fields.
Future<void> giveSheet(
  MemoryDatabase db,
  String characterId,
  Map<String, dynamic>? sheet, {
  Map<String, dynamic> extra = const {},
}) async {
  final row = (await db.get('characters', characterId))!;
  await db.put('characters', characterId, {
    ...row,
    if (sheet != null) 'extensions': {characterSheetKey: sheet},
    ...extra,
  });
}

Future<void> addNpc(
  MemoryDatabase db,
  String id,
  String name, {
  String role = 'npc',
  Map<String, dynamic> extra = const {},
}) async {
  await db.put('characters', id, {
    'id': id,
    'name': name,
    'role': role,
    'description': '$name.',
    ...extra,
  });
}

Future<void> listNpcs(
  MemoryDatabase db,
  List<String> ids, {
  Map<String, dynamic> extra = const {},
}) async {
  final row = (await db.get('campaigns', _id))!;
  await db.put('campaigns', _id, {...row, additionalNpcIdsKey: ids, ...extra});
}

Future<void> saveStory(
  MemoryDatabase db,
  String characterId,
  Map<String, dynamic> state,
) =>
    EngineStateStore(db)
        .saveMechanicalState(_id, characterId, MechanicalState.validate(state));

CampaignCharactersService service(
  MemoryDatabase db, {
  Future<SrdRules> Function()? rules,
}) => CampaignCharactersService(db, rules: rules ?? () async => loadSrdRules());

void main() {
  group('service (#514)', () {
    late MemoryDatabase db;

    setUp(() async {
      db = MemoryDatabase();
      await saveCampaignRows(db, _id);
    });

    test('orders the player, the primary NPC, then the others', () async {
      await addNpc(db, 'bram', 'Bram');
      await addNpc(db, 'cora', 'Cora');
      await listNpcs(db, ['cora', 'bram']);

      final loaded = await service(db).load(_id);

      expect(
        [for (final c in loaded.characters) c.name],
        ['Ari', 'Edrin', 'Cora', 'Bram'],
      );
      expect(
        [for (final c in loaded.characters) c.role],
        [
          PlayCharacterRole.player,
          PlayCharacterRole.primaryNpc,
          PlayCharacterRole.npc,
          PlayCharacterRole.npc,
        ],
      );
    });

    test('skips an empty primary NPC', () async {
      final row = (await db.get('campaigns', _id))!;
      await db.put('campaigns', _id, {...row, 'primary_npc_id': ''});

      final loaded = await service(db).load(_id);

      expect([for (final c in loaded.characters) c.name], ['Ari']);
    });

    test('skips a missing row, a non-NPC and a duplicate', () async {
      await addNpc(db, 'bram', 'Bram');
      await addNpc(db, 'pc2', 'Other player', role: 'user');
      await listNpcs(db, ['gone', 'pc2', 'npc-$_id', 'bram', 'bram']);

      final loaded = await service(db).load(_id);

      expect(
        [for (final c in loaded.characters) c.id],
        ['user-$_id', 'npc-$_id', 'bram'],
      );
    });

    test('throws for a missing campaign', () async {
      expect(() => service(db).load('nowhere'), throwsA(isA<CastException>()));
    });

    test('a sheet card gets its numbers', () async {
      await giveSheet(db, 'user-$_id', wizardSheet());

      final ari = (await service(db).load(_id)).characters.first;

      expect(ari.sheet, isNotNull);
      expect(ari.stats, isNotNull);
      expect(ari.sheetNote, isNull);
      expect(ari.stats!.spellSaveDc, isNotNull);
    });

    test('an unknown class gives a note and no numbers', () async {
      await giveSheet(db, 'user-$_id', {...wizardSheet(), 'class': 'psion'});

      final ari = (await service(db).load(_id)).characters.first;

      expect(ari.sheet, isNotNull);
      expect(ari.stats, isNull);
      expect(ari.sheetNote, CampaignCharactersService.unknownNote);
    });

    test('rules that fail to load give the note on sheet cards only', () async {
      await giveSheet(db, 'user-$_id', wizardSheet());

      final loaded = await service(
        db,
        rules: () async => throw const FormatException('broken'),
      ).load(_id);

      expect(loaded.rules, isNull);
      expect(loaded.characters[0].stats, isNull);
      expect(
        loaded.characters[0].sheetNote,
        CampaignCharactersService.rulesNote,
      );
      expect(loaded.characters[1].sheetNote, isNull);
      expect(loaded.characters[1].card['description'], 'The harbor master.');
    });

    test('returns the story HP and conditions', () async {
      await saveStory(db, 'npc-$_id', {
        'hit_points_current': 3,
        'hit_points_maximum': 10,
        'conditions': ['prone'],
      });

      final edrin = (await service(db).load(_id)).characters[1];

      expect(edrin.story!.hitPointsCurrent, 3);
      expect(edrin.story!.conditions, ['prone']);
      expect((await service(db).load(_id)).characters[0].story, isNull);
    });

    test(
      "an edited copy's maximum with the story's current HP (#515)",
      () async {
        await saveStory(db, 'npc-$_id', {
          'hit_points_current': 3,
          'hit_points_maximum': 10,
          'conditions': ['prone'],
        });
        final edrin = (await db.get('characters', 'npc-$_id'))!;
        final row = (await db.get('campaigns', _id))!;
        await db.put('campaigns', _id, {
          ...row,
          'character_copies': {
            'npc-$_id': {
              ...edrin,
              'description': 'The new harbor master.',
              'mechanical': {
                'hit_points_current': 16,
                'hit_points_maximum': 16,
              },
            },
          },
        });

        final loaded = (await service(db).load(_id)).characters[1];

        expect(loaded.card['description'], 'The new harbor master.');
        expect(loaded.story!.hitPointsCurrent, 3);
        expect(loaded.story!.hitPointsMaximum, 16);
        expect(loaded.story!.conditions, ['prone']);
        expect(
          (await db.get('characters', 'npc-$_id'))!['description'],
          'The harbor master.',
        );
      },
    );

    test('sets the narrative flag', () async {
      final row = (await db.get('campaigns', _id))!;
      await db.put('campaigns', _id, {...row, 'play_style': 'narrative'});

      expect((await service(db).load(_id)).narrative, isTrue);
    });

    test('does not load the rules when no card has a sheet', () async {
      var calls = 0;
      final loaded = await service(
        db,
        rules: () async {
          calls++;
          return loadSrdRules();
        },
      ).load(_id);

      expect(calls, 0);
      expect(loaded.rules, isNull);
      expect(loaded.characters, hasLength(2));
    });

    test('writes nothing', () async {
      await giveSheet(db, 'user-$_id', wizardSheet());
      await saveStory(db, 'user-$_id', {'hit_points_current': 4});
      final before = jsonEncode(db.tables);
      final settings = jsonEncode(db.settings);

      await service(db).load(_id);

      expect(jsonEncode(db.tables), before);
      expect(jsonEncode(db.settings), settings);
    });
  });

  group('play sheet (#514)', () {
    late MemoryDatabase db;

    setUp(() async {
      db = MemoryDatabase();
      await saveCampaignRows(db, _id);
    });

    Future<(PlayCharacter, CampaignCharacters)> load(int index) async {
      final loaded = await service(db).load(_id);
      return (loaded.characters[index], loaded);
    }

    Future<PlaySheet> sheetOf(int index) async {
      final (character, loaded) = await load(index);
      return playSheetOf(
        character,
        rules: loaded.rules,
        narrative: loaded.narrative,
      );
    }

    Future<PlaySheet> wizard() async {
      await giveSheet(db, 'user-$_id', wizardSheet());
      return sheetOf(0);
    }

    test('names a level 3 wizard with the SRD names', () async {
      final sheet = await wizard();

      expect(sheet.roleLabel, 'Your character');
      expect(sheet.identity, 'Level 3 Elf Wizard (Evoker)');
      expect(sheet.note, isNull);
    });

    test('lists all 18 skills with the proficient ones marked', () async {
      final skills = (await wizard()).section('skills')!.lines;

      expect(skills, hasLength(18));
      expect(skills.first, startsWith('Acrobatics '));
      expect(
        skills,
        contains(matches(RegExp(r'^Arcana \+\d \(proficient\)$'))),
      );
      expect(skills, contains(matches(RegExp(r'^Stealth \+\d$'))));
    });

    test('marks proficient saves', () async {
      final saves = (await wizard()).section('saves')!.lines;

      expect(saves, hasLength(6));
      expect(
        saves,
        contains(matches(RegExp(r'^Intelligence \+\d \(proficient\)$'))),
      );
      expect(saves, contains(matches(RegExp(r'^Strength [+-]\d$'))));
    });

    test(
      'shows cantrips and prepared and unprepared spells, and slots',
      () async {
        final spells = (await wizard()).section('spells')!.lines;

        expect(spells, contains(matches(RegExp(r'^Spell save DC \d+$'))));
        expect(spells, contains(matches(RegExp(r'^Spell attack \+\d$'))));
        expect(spells, contains('Slots: 1st 4, 2nd 2'));
        expect(spells, contains('Cantrips: Fire Bolt, Light'));
        expect(
          spells,
          contains('Level 1: Magic Missile, Shield, Sleep (not prepared)'),
        );
      },
    );

    test('shows weapons with their damage, equipped first, and gold', () async {
      final equipment = (await wizard()).section('equipment')!.lines;

      expect(equipment, [
        'Quarterstaff (equipped) — 1d6 bludgeoning; Versatile (1d8)',
        'Dagger (x2) — 1d4 piercing; Finesse, Light, Thrown (Range 20/60)',
        '5 GP',
      ]);
    });

    test(
      'lists class features by level, species traits and the feat',
      () async {
        final features = (await wizard()).section('features')!.lines;

        expect(features, contains('Level 1: Spellcasting'));
        expect(features, contains('Level 3: Evocation Savant'));
        expect(features, contains('Darkvision'));
        expect(features, contains(startsWith('Origin feat: ')));
      },
    );

    test('story HP and conditions override the sheet', () async {
      await giveSheet(db, 'user-$_id', wizardSheet());
      final (_, loaded) = await load(0);
      final maximum = loaded.characters[0].stats!.hitPointsMaximum;
      await saveStory(db, 'user-$_id', {
        'hit_points_current': 4,
        'hit_points_maximum': maximum,
        'conditions': ['poisoned'],
      });

      final sheet = await sheetOf(0);

      expect(sheet.section('vitals')!.lines.first, 'Hit points: 4/$maximum');
      expect(sheet.section('conditions')!.lines, ['poisoned']);
    });

    test('without a story row, full HP and no conditions', () async {
      await giveSheet(db, 'user-$_id', wizardSheet());
      final (character, _) = await load(0);
      final maximum = character.stats!.hitPointsMaximum;

      final sheet = await sheetOf(0);

      expect(
        sheet.section('vitals')!.lines.first,
        'Hit points: $maximum/$maximum',
      );
      expect(sheet.section('conditions'), isNull);
      expect(
        sheet.section('vitals')!.lines,
        containsAll(['Speed: 30 ft.', 'Proficiency bonus +2', 'Hit dice 3d6']),
      );
    });

    test('narrative hides the story HP and conditions and says why', () async {
      await giveSheet(db, 'user-$_id', wizardSheet());
      final (character, _) = await load(0);
      final maximum = character.stats!.hitPointsMaximum;
      await saveStory(db, 'user-$_id', {
        'hit_points_current': 1,
        'hit_points_maximum': maximum,
        'conditions': ['poisoned'],
      });
      final row = (await db.get('campaigns', _id))!;
      await db.put('campaigns', _id, {...row, 'play_style': 'narrative'});

      final sheet = await sheetOf(0);

      // Only the maximum, as a build stat; no "N/N" (#544).
      final vitals = sheet.section('vitals')!.lines;
      expect(vitals.first, 'Hit point maximum: $maximum');
      expect(vitals.where((line) => line.startsWith('Hit points')), isEmpty);
      expect(sheet.section('conditions'), isNull);
      expect(sheet.note, narrativeSheetNote);
    });

    test('narrative text card shows only its HP maximum (#544)', () async {
      await giveSheet(
        db,
        'npc-$_id',
        null,
        extra: {
          'mechanical': {
            'armor_class': 13,
            'hit_points_current': 9,
            'hit_points_maximum': 11,
            'conditions': ['prone'],
          },
        },
      );
      final row = (await db.get('campaigns', _id))!;
      await db.put('campaigns', _id, {...row, 'play_style': 'narrative'});

      final sheet = await sheetOf(1);

      final vitals = sheet.section('vitals')!.lines;
      expect(vitals, containsAll(['Hit point maximum: 11', 'Armor class 13']));
      expect(vitals.where((line) => line.startsWith('Hit points')), isEmpty);
      expect(vitals.where((line) => line.contains('9')), isEmpty);
      expect(sheet.section('conditions'), isNull);
    });

    test('narrative without a maximum shows no HP line (#544)', () async {
      await giveSheet(
        db,
        'npc-$_id',
        null,
        extra: {
          'mechanical': {'armor_class': 13, 'hit_points_current': 9},
        },
      );
      final row = (await db.get('campaigns', _id))!;
      await db.put('campaigns', _id, {...row, 'play_style': 'narrative'});

      final sheet = await sheetOf(1);

      final vitals = sheet.section('vitals')!.lines;
      expect(vitals, ['Armor class 13']);
    });

    test('a text card shows its text first, then its card mechanics', () async {
      await giveSheet(
        db,
        'npc-$_id',
        null,
        extra: {
          'personality': ['gruff'],
          'goals': ['keep the harbor safe'],
          'mechanical': {
            'level': 2,
            'armor_class': 13,
            'hit_points_current': 9,
            'hit_points_maximum': 11,
            'ability_scores': {
              'strength': 14,
              'dexterity': 12,
              'constitution': 13,
              'intelligence': 10,
              'wisdom': 11,
              'charisma': 9,
            },
            'skills': {'athletics': 4},
            'inventory': ['Spear'],
            'resources': {'second_wind': 1},
          },
        },
      );

      final sheet = await sheetOf(1);

      expect(sheet.roleLabel, 'Main NPC');
      expect(sheet.identity, 'Level 2');
      expect(sheet.sections.first.id, 'about');
      expect(sheet.sections.first.lines, [
        'The harbor master.',
        'Personality: gruff',
        'Goals: keep the harbor safe',
      ]);
      expect(
        sheet.section('vitals')!.lines,
        containsAll(['Hit points: 9/11', 'Armor class 13', 'Initiative +1']),
      );
      expect(sheet.section('abilities')!.lines.first, 'Strength 14 (+2)');
      expect(sheet.section('skills')!.lines, ['Athletics +4']);
      expect(sheet.section('equipment')!.lines, ['Spear']);
      expect(sheet.section('resources')!.lines, ['Second Wind: 1']);
    });

    test('leaves empty sections out', () async {
      final sheet = await sheetOf(0);

      expect([for (final s in sheet.sections) s.id], ['about']);
      expect(sheet.identity, isNull);
    });

    test('a bad sheet with a story row still shows the story vitals', () async {
      await giveSheet(db, 'user-$_id', {...wizardSheet(), 'class': 'psion'});
      await saveStory(db, 'user-$_id', {
        'hit_points_current': 5,
        'hit_points_maximum': 9,
        'armor_class': 12,
        'conditions': ['prone'],
        'resources': {'spell_slots_1': 2, 'ki': 3},
      });

      final sheet = await sheetOf(0);

      expect(sheet.note, CampaignCharactersService.unknownNote);
      expect(sheet.identity, 'Level 3 Elf Psion (Evoker)');
      expect(
        sheet.section('vitals')!.lines,
        containsAll(['Hit points: 5/9', 'Armor class 12']),
      );
      expect(sheet.section('conditions')!.lines, ['prone']);
      expect(sheet.section('resources')!.lines, ['Ki: 3']);
      expect(sheet.sections.last.id, 'about');
    });
  });
}
