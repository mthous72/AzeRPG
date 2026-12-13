// The campaign's characters in an outline prompt (#411): each stored card
// pruned to size-limited JSON, and the cast text built from them.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'srd_support.dart';

/// A stored card like `fixtures/character_cards/json_chara_v2.json`'s.
Map<String, dynamic> maraRow() => {
      'id': 'mara',
      'name': 'Mara',
      'role': 'user',
      'description': 'A wandering cartographer.',
      'personality': ['Curious, guarded'],
      'extensions': {
        'scenario': 'A storm traps travelers at an inn.',
        'first_mes': 'Mara looks up from her maps.',
        'tags': ['explorer'],
        'extensions': {
          'depth_prompt': {'prompt': 'Stay in character', 'depth': 4},
        },
        'spec': 'chara_card_v2',
        'spec_version': '2.0',
      },
      'provenance': {
        'source_format': 'json',
        'source_name': 'json_chara_v2.json',
        'repair_status': 'original',
      },
    };

void main() {
  group('outlineCardJson', () {
    test('keeps the card and leaves out bookkeeping and chat-play text', () {
      final card = outlineCardJson(maraRow())!;

      expect(card, {
        'name': 'Mara',
        'role': 'user',
        'description': 'A wandering cartographer.',
        'personality': ['Curious, guarded'],
        'extensions': {
          'scenario': 'A storm traps travelers at an inn.',
          'tags': ['explorer'],
        },
      });
    });

    test('leaves out places chosen from a card (#356)', () {
      final row = maraRow();
      row['extensions'] = {
        ...row['extensions'] as Map<String, dynamic>,
        'lorebook_review': {
          'version': 1,
          'places': [
            {'name': 'Ashford Market'}
          ],
        },
        'markdown_locations': '- Ashford Market: Stalls.',
      };

      final extensions = outlineCardJson(row)!['extensions'] as Map;

      expect(extensions.containsKey('lorebook_review'), isFalse);
      expect(extensions.containsKey('markdown_locations'), isFalse);
      expect(extensions['scenario'], isNotNull);
    });

    test('leaves out images at any depth', () {
      final card = outlineCardJson({
        ...maraRow(),
        'extensions': {
          'avatar': 'mara.webp',
          'markdown_sections': [
            'Maps of the coast.',
            'data:image/png;base64,iVBORw0KGgo=',
          ],
          'gallery': ['https://x/y.png', 'A note.'],
          'Portrait_URL': 'anything',
        },
      })!;
      final encoded = jsonEncode(card);

      expect(card['extensions'], {
        'markdown_sections': ['Maps of the coast.'],
        'gallery': ['A note.'],
      });
      expect(encoded, isNot(contains('data:')));
      expect(encoded, isNot(contains('.png')));
      expect(encoded, isNot(contains('avatar')));
    });

    test('leaves out long fields and cuts a long description', () {
      final card = outlineCardJson({
        ...maraRow(),
        'description': 'word ' * 1000,
        'extensions': {
          'lore': 'x' * 5000,
          'story': {
            'background': 'y' * 1000,
            'speech_style': 'Clipped and dry.',
          },
        },
      })!;

      final description = card['description'] as String;
      expect(description.length, maxOutlineCardDescriptionLength);
      expect(description, endsWith('...'));
      expect(card['extensions'], {
        'story': {'speech_style': 'Clipped and dry.'},
      });
    });

    test('shortens escaped and supplementary text to the JSON budget', () {
      final card = outlineCardJson({
        ...maraRow(),
        'name': '😀' * 200,
        'description': '😀"' * 750,
      })!;

      final description = card['description'] as String;
      expect(jsonEncode(card).length, lessThanOrEqualTo(maxOutlineCardLength));
      expect(description, startsWith('😀"'));
      expect(description, endsWith('...'));
      expect(description.runes, isNot(contains(0xfffd)));
    });

    test('a card over the size limit loses its largest entries first', () {
      final extensions = {
        for (var i = 0; i < 6; i++) 'note_$i': 'z' * (700 + i * 10),
      };
      final card = outlineCardJson({
        ...maraRow(),
        'description': 'd' * maxOutlineCardDescriptionLength,
        'extensions': extensions,
      })!;

      expect(jsonEncode(card).length, lessThanOrEqualTo(maxOutlineCardLength));
      expect(card['name'], 'Mara');
      expect(card['role'], 'user');
      expect(card['description'], 'd' * maxOutlineCardDescriptionLength);
      final kept = (card['extensions'] as Map? ?? const {}).keys.toList();
      expect(kept, isNotEmpty);
      final dropped = extensions.keys.where((key) => !kept.contains(key));
      // Every entry left out is longer than every entry kept.
      for (final key in dropped) {
        for (final other in kept) {
          expect(
              extensions[key]!.length, greaterThan(extensions[other]!.length));
        }
      }
      expect(dropped, contains('note_5'));
    });

    test('a readable sheet is given as its identity, not as JSON', () {
      final row = {
        ...maraRow(),
        'extensions': {
          characterSheetKey: sheetJson(),
          'scenario': 'A storm.',
        },
      };

      final card = outlineCardJson(row)!;

      expect(card['sheet'], sheetIdentity(characterSheetOf(row)!));
      expect(card.keys.last, 'sheet');
      expect(jsonEncode(card), isNot(contains(characterSheetKey)));
    });

    test('a card with no name is not given', () {
      expect(outlineCardJson(null), isNull);
      expect(outlineCardJson({'role': 'npc'}), isNull);
      expect(outlineCardJson({'name': '  '}), isNull);
      expect(outlineCardJson({'name': 7}), isNull);
    });

    test('values JSON cannot hold are left out, never thrown', () {
      final card = outlineCardJson({
        'name': 'Mara',
        'odd': DateTime(2026),
        'ratio': double.nan,
        'empty': {'a': null, 'b': ''},
        'extensions': {1: 'numeric key', 'kept': 'yes'},
      })!;

      expect(card, {
        'name': 'Mara',
        'extensions': {'kept': 'yes'},
      });
    });
  });

  group('outlineCastText', () {
    OutlineCastCard card(String role, String name) =>
        (castRole: role, card: {'name': name});

    test('is empty with no cards', () {
      expect(outlineCastText(const []), '');
    });

    test('is the heading and a line per card, in order', () {
      final text = outlineCastText([
        card(OutlineCastRole.player, 'Ari'),
        card(OutlineCastRole.primaryNpc, 'Edrin'),
        card(OutlineCastRole.otherNpc, 'Bram'),
      ]);

      expect(
          text,
          '$outlineCastHeading\n'
          '- player character: {"name":"Ari"}\n'
          '- primary NPC: {"name":"Edrin"}\n'
          '- other NPC: {"name":"Bram"}');
    });

    test('gives at most maxOutlineCastCards cards', () {
      final text = outlineCastText([
        for (var i = 0; i < maxOutlineCastCards + 3; i++)
          card(OutlineCastRole.otherNpc, 'N$i'),
      ]);

      expect(text.split('\n'), hasLength(maxOutlineCastCards + 1));
    });
  });
}
