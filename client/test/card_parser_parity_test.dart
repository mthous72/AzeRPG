// The on-device card parser and local store give the results the backend
// gives for the same card (#186).
import 'dart:convert';

import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_import_service.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

class MemoryCharacterRepository implements CharacterRepository {
  final saved = <Map<String, dynamic>>[];

  @override
  Future<void> save(Map<String, dynamic> character) async =>
      saved.add(character);

  @override
  Future<List<Map<String, dynamic>>> list() async => saved;
}

void main() {
  final parser = LocalCardParser(clock: () => DateTime.utc(2026, 12, 9));

  Map<String, dynamic> parse(Map<String, dynamic> card) =>
      parser.parseJson(jsonEncode(card), sourceName: 'card.json');
  Map<String, dynamic> character(Map<String, dynamic> card) =>
      card['character'] as Map<String, dynamic>;
  List<(String, String, String?)> diagnostics(Map<String, dynamic> card) => [
    for (final d in card['diagnostics'] as List)
      (d['code'] as String, d['severity'] as String, d['field_path']),
  ];

  group('conflicting fields', () {
    test('are errors that block attaching', () {
      final card = parse({'name': 'Mara', 'char_name': 'Oren', 'role': 'npc'});

      expect(diagnostics(card), [
        ('conflicting_field', 'error', 'character.name'),
      ]);
      final check = CharacterImportService.checkAttach(
        card: CharacterCard.fromJson(card),
        role: CharacterRole.npc,
      );
      expect(check, isA<AttachBlocked>());
    });

    test('compare names as written, as the backend does', () {
      expect(
        diagnostics(parse({'name': 'Mara', 'char_name': 'mara'})),
        contains(('conflicting_field', 'error', 'character.name')),
      );
      expect(
        diagnostics(parse({'role': 'NPC', 'type': 'npc', 'name': 'Mara'})),
        [('conflicting_field', 'error', 'character.role')],
      );
      expect(
        diagnostics(
          parse({'name': ' Mara ', 'char_name': 'Mara', 'role': 'npc'}),
        ),
        isEmpty,
        reason: 'surrounding spaces are ignored',
      );
    });
  });

  group('mechanics', () {
    test('are mapped, with the aliases the backend accepts', () {
      final card = parse({
        'name': 'Mara',
        'role': 'user',
        'stats': {
          'level': 3,
          'ac': '15',
          'hp': 18.9,
          'max_hp': 24,
          'speed': 30,
          'skills': {'stealth': 5},
          'abilities': {
            'strength': 10,
            'dexterity': 16,
            'constitution': 12,
            'intelligence': 14,
            'wisdom': 11,
            'charisma': 8,
          },
        },
      });

      expect(card['diagnostics'], isEmpty);
      expect(character(card)['mechanical'], {
        'level': 3,
        'armor_class': 15,
        'hit_points_current': 18,
        'hit_points_maximum': 24,
        'speed': 30,
        'ability_scores': {
          'strength': 10,
          'dexterity': 16,
          'constitution': 12,
          'intelligence': 14,
          'wisdom': 11,
          'charisma': 8,
        },
      });
      expect(
        character(card)['extensions'],
        isNot(contains('stats')),
        reason: 'stats are mapped, not kept as extensions',
      );
    });

    test('are read from mechanical before stats and system', () {
      final card = parse({
        'name': 'Mara',
        'role': 'user',
        'mechanical': {'level': 2},
        'system': {'level': 9},
      });
      expect(character(card)['mechanical'], {'level': 2});
    });

    test('a card without mechanics has none', () {
      expect(
        character(parse({'name': 'Mara', 'role': 'user'})),
        isNot(contains('mechanical')),
      );
    });

    test('that are not an object are an error', () {
      final card = parse({'name': 'Mara', 'role': 'user', 'stats': 'strong'});
      expect(diagnostics(card), [
        ('unsupported_field', 'error', 'character.mechanical'),
      ]);
      expect(character(card), isNot(contains('mechanical')));
    });

    test('a stat that is not a number is an error on that stat', () {
      final card = parse({
        'name': 'Mara',
        'role': 'user',
        'mechanical': {'level': 'high', 'speed': 30},
      });
      expect(diagnostics(card), [
        ('invalid_numeric_value', 'error', 'character.mechanical.level'),
      ]);
      expect(character(card)['mechanical'], {'speed': 30});
    });

    test('out of range or inconsistent stats fail validation', () {
      for (final stats in [
        {'level': 21},
        {'armor_class': -1},
        {'hit_points_current': 30, 'hit_points_maximum': 20},
      ]) {
        final card = parse({'name': 'Mara', 'role': 'user', 'stats': stats});
        expect(diagnostics(card), [
          ('invalid_numeric_value', 'error', 'character.mechanical'),
        ], reason: '$stats');
        expect(character(card), isNot(contains('mechanical')));
      }
    });

    test('incomplete ability scores are a warning and are left out', () {
      final card = parse({
        'name': 'Mara',
        'role': 'user',
        'stats': {
          'level': 4,
          'ability_scores': {'strength': 10, 'dexterity': 40},
        },
      });
      expect(diagnostics(card), [
        (
          'incomplete_ability_scores',
          'warning',
          'character.mechanical.ability_scores',
        ),
      ]);
      expect(character(card)['mechanical'], {'level': 4});
    });
  });

  group('saving on the device', () {
    late MemoryCharacterRepository characters;
    late LocalCampaignStore store;

    setUp(() {
      characters = MemoryCharacterRepository();
      store = LocalCampaignStore(
        campaigns: MemoryCampaignRepository(),
        characters: characters,
      );
    });

    test('refuses a character in the wrong slot', () async {
      await expectLater(
        store.saveCharacter(
          character: {'name': 'Mara', 'role': 'npc'},
          expectedRole: 'user',
        ),
        throwsA(
          isA<CampaignApiException>().having(
            (e) => e.message,
            'message',
            'Character role does not match the selected slot',
          ),
        ),
      );
      expect(characters.saved, isEmpty);
    });

    test('refuses a character with no name', () async {
      for (final name in ['', '  ', unnamedCharacter]) {
        await expectLater(
          store.saveCharacter(
            character: {'name': name, 'role': 'user'},
            expectedRole: 'user',
          ),
          throwsA(
            isA<CampaignApiException>().having(
              (e) => e.message,
              'message',
              'Character name is required',
            ),
          ),
        );
      }
      expect(characters.saved, isEmpty);
    });

    test('saves a named character in its slot', () async {
      final saved = await store.saveCharacter(
        character: {'name': 'Mara', 'role': 'user'},
        expectedRole: 'user',
      );
      expect(saved.id, isA<String>());
      expect(characters.saved.single['name'], 'Mara');
    });
  });
}
