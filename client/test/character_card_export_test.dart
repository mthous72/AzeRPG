// Exporting a character as a card and importing it back unchanged (#561).
import 'dart:convert';

import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/card_import/png_card_reader.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_png.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_database.dart';

Map<String, dynamic> _rich() => {
      'id': 'c1',
      'name': 'Mära Ünder',
      'role': 'npc',
      'description': 'A wandering cartographer.\nShe trusts few.',
      'aliases': ['The Mapper', 'Old Mär'],
      'goals': ['Chart the marsh'],
      'personality': ['Curious', 'Guarded'],
      'mechanical': {
        'level': 3,
        'armor_class': 14,
        'hit_points_current': 10,
        'hit_points_maximum': 20,
        'speed': 30,
        'ability_scores': {
          'strength': 8,
          'dexterity': 14,
          'constitution': 12,
          'intelligence': 15,
          'wisdom': 13,
          'charisma': 10,
        },
      },
      'extensions': <String, dynamic>{
        'character_sheet': {
          'class': 'Rogue',
          'skills': ['Stealth']
        },
        'character_book': {
          'entries': [
            {
              'name': 'Net Shed',
              'keys': ['shed'],
              'content': 'Where {{char}} keeps maps.',
            },
          ],
        },
        'my_unknown_key': {'a': 1},
      },
      'provenance': {
        'source_format': 'json',
        'source_name': 'old.json',
        'imported_at': '2026-01-01T00:00:00Z',
        'repair_status': 'original',
      },
    };

/// What a round trip must keep: everything but the id and provenance.
Map<String, dynamic> _content(Map<String, dynamic> character) => {...character}
  ..remove('id')
  ..remove('provenance');

void _expectRoundTrip(
    Map<String, dynamic> parsed, Map<String, dynamic> original, String format) {
  final card = CharacterCard.fromJson(parsed);
  expect(card.diagnostics, isEmpty);
  expect(_content(card.character), _content(original));
  expect(card.provenance?['repair_status'], 'original');
  expect(card.provenance?['source_format'], format);
}

void main() {
  final parser = LocalCardParser();

  group('cardJson', () {
    test('is flat, with extensions at the top and no id or provenance', () {
      final card = CharacterLibraryService.cardJson(_rich());

      expect(card.keys,
          containsAll(['name', 'character_sheet', 'my_unknown_key']));
      expect(card.keys, isNot(contains('id')));
      expect(card.keys, isNot(contains('provenance')));
      expect(card.keys, isNot(contains('extensions')));
      expect(card.keys, isNot(contains('data')));
    });

    test('leaves out an extension named like a card field', () {
      final character = _rich();
      (character['extensions'] as Map<String, dynamic>)
        ..['data'] = {'x': 1}
        ..['name'] = 'Imposter';

      final card = CharacterLibraryService.cardJson(character);

      expect(card['name'], 'Mära Ünder');
      expect(card.containsKey('data'), isFalse);
      final parsed = CharacterCard.fromJson(
          parser.parseJson(jsonEncode(card), sourceName: 'x.json'));
      final expected = _rich();
      expect(_content(parsed.character), _content(expected));
    });

    test('a narrative card with no mechanical round-trips', () {
      final character = {..._rich()}..remove('mechanical');

      final card = CharacterLibraryService.cardJson(character);
      expect(card.containsKey('mechanical'), isFalse);
      final parsed =
          parser.parseJson(jsonEncode(card), sourceName: 'mara.json');

      _expectRoundTrip(parsed, character, 'json');
    });
  });

  test('JSON: export then import gives the same character', () {
    final bytes = CharacterLibraryService.cardJsonBytes(_rich());

    final parsed =
        parser.parseJson(utf8.decode(bytes), sourceName: 'mara.json');

    _expectRoundTrip(parsed, _rich(), 'json');
  });

  test('PNG: export then import gives the same character', () {
    final png = cardPng(CharacterLibraryService.cardJson(_rich()));

    final payload = const PngCardReader().read(png);
    final parsed = parser.parsePng(png, sourceName: 'mara.png');

    expect(payload.keyword, 'chara');
    _expectRoundTrip(parsed, _rich(), 'png');
  });

  test('the store previews both formats the same way', () async {
    final database = MemoryDatabase();
    final store = LocalCampaignStore(
      campaigns: LocalCampaignRepository(database),
      characters: LocalCharacterRepository(database),
    );
    final card = CharacterLibraryService.cardJson(_rich());

    final fromJson = await store.previewCharacter(
        format: 'json', content: jsonEncode(card), sourceName: 'mara.json');
    final fromPng = await store.previewCharacter(
        format: 'png',
        content: base64Encode(cardPng(card)),
        sourceName: 'm.png');

    expect(fromJson.diagnostics, isEmpty);
    expect(fromPng.diagnostics, isEmpty);
    expect(_content(fromJson.character), _content(_rich()));
    expect(_content(fromPng.character), _content(_rich()));
  });
}
