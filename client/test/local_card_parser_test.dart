import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/png_fixtures.dart';

void main() {
  final parser = LocalCardParser(clock: () => DateTime.utc(2026, 12, 8, 12));

  Map<String, dynamic> character(Map<String, dynamic> card) =>
      card['character'] as Map<String, dynamic>;
  List<String> codes(Map<String, dynamic> card) => [
    for (final d in card['diagnostics'] as List) d['code'] as String,
  ];

  group('JSON', () {
    test('normalizes a Chara Card v2 with nested data', () {
      final card = parser.parseJson(
        jsonEncode(charaCardV2(data: {'role': 'player'})),
        sourceName: 'mara.json',
      );
      final c = character(card);
      expect(c['name'], 'Mara');
      expect(c['role'], 'user');
      expect(c['description'], 'A wandering cartographer.');
      // v2 stores personality as a string; it must not be dropped.
      expect(c['personality'], ['Curious, guarded']);
      expect(card['diagnostics'], isEmpty);
    });

    test('keeps unmapped card fields and the card spec in extensions', () {
      final c = character(
        parser.parseJson(jsonEncode(charaCardV2()), sourceName: 'mara.json'),
      );
      final extensions = c['extensions'] as Map<String, dynamic>;
      expect(extensions['extensions'], {
        'depth_prompt': {'prompt': 'Stay in character', 'depth': 4},
      });
      expect(extensions['scenario'], 'A storm traps travelers at an inn.');
      expect(extensions['first_mes'], 'Mara looks up from her maps.');
      expect(extensions['tags'], ['explorer']);
      expect(extensions['spec'], 'chara_card_v2');
      expect(extensions['spec_version'], '2.0');
    });

    test('records provenance', () {
      final c = character(
        parser.parseJson(jsonEncode(charaCardV2()), sourceName: 'mara.json'),
      );
      expect(c['provenance'], {
        'source_format': 'json',
        'source_name': 'mara.json',
        'imported_at': '2026-12-08T12:00:00.000Z',
        'repair_status': 'needs_review', // role is ambiguous
      });
    });

    test('flags ambiguous roles, missing names, and conflicting names', () {
      expect(codes(parser.parseJson('{"name":"A"}', sourceName: 'a.json')), [
        'ambiguous_role',
      ]);
      final missing = parser.parseJson('{"role":"npc"}', sourceName: 'b.json');
      expect(codes(missing), ['missing_required_field']);
      expect(character(missing)['name'], 'Unnamed character');
      expect(
        codes(
          parser.parseJson(
            '{"name":"A","char_name":"B","role":"npc"}',
            sourceName: 'c.json',
          ),
        ),
        ['conflicting_field'],
      );
    });

    test('reports invalid JSON as an error diagnostic instead of throwing', () {
      final card = parser.parseJson('{nope', sourceName: 'bad.json');
      expect(codes(card), ['invalid_json']);
      expect((card['diagnostics'] as List).single['severity'], 'error');
      expect(codes(parser.parseJson('[1]', sourceName: 'list.json')), [
        'unsupported_field',
      ]);
    });
  });

  group('PNG', () {
    test('imports a card embedded in a PNG', () {
      final png =
          (PngBuilder()
                ..image()
                ..tEXt(
                  'chara',
                  charaPayload(charaCardV2(data: {'role': 'npc'})),
                ))
              .build();
      final card = parser.parsePng(png, sourceName: 'mara.png');
      final c = character(card);
      expect(c['name'], 'Mara');
      expect(c['role'], 'npc');
      expect(c['provenance']['source_format'], 'png');
      expect(card['diagnostics'], isEmpty);
    });

    test('turns reader failures into user-safe error diagnostics', () {
      final card = parser.parsePng(
        Uint8List.fromList(utf8.encode('not a png')),
        sourceName: 'bad.png',
      );
      final diagnostic = (card['diagnostics'] as List).single;
      expect(diagnostic['code'], 'unsupported_field');
      expect(diagnostic['severity'], 'error');
      expect(diagnostic['message'], 'File is not a PNG image.');

      final missing = parser.parsePng(
        (PngBuilder()..image()).build(),
        sourceName: 'plain.png',
      );
      expect(codes(missing), ['missing_required_field']);
    });
  });

  test('Markdown is read by heading sections', () {
    final card = parser.parseMarkdown(
      '# Name\nAri\n\n## Role\nplayer\n\n## Description\nBold.',
      sourceName: 'ari.md',
    );
    expect(character(card)['name'], 'Ari');
    expect(character(card)['role'], 'user');
    expect(character(card)['description'], 'Bold.');
    expect(character(card)['provenance']['source_format'], 'markdown');
    expect(card['diagnostics'], isEmpty);
  });

  group('lorebooks (#356)', () {
    Map<String, dynamic> lorebookCard(List<Map<String, dynamic>> entries) =>
        charaCardV2(
          data: {
            'role': 'npc',
            'character_book': {'entries': entries},
          },
        );

    test('a Locations section is kept as written, with no warning', () {
      final card = parser.parseMarkdown(
        '# Name\nWren\n\n## Role\nnpc\n\n## Locations\n'
        '- Ashford Market: Stalls.\n\n# Places\n- Saltgate Road',
        sourceName: 'wren.md',
      );
      final extensions = character(card)['extensions'] as Map;
      expect(
        extensions['markdown_locations'],
        '- Ashford Market: Stalls.\n\n- Saltgate Road',
      );
      expect(extensions.containsKey('markdown_sections'), isFalse);
      expect(card['diagnostics'], isEmpty);
    });

    test('a disabled entry is reported as skipped', () {
      final card = parser.parseJson(
        jsonEncode(
          lorebookCard([
            {'name': 'Market', 'keys': <String>[], 'content': 'Stalls.'},
            {'name': 'Tower', 'enabled': false, 'content': 'Dark.'},
          ]),
        ),
        sourceName: 'wren.json',
      );
      expect(card['diagnostics'], [
        {
          'code': 'lorebook_entry_skipped',
          'severity': 'warning',
          'message': '1 lorebook entry was skipped: 1 disabled.',
          'field_path': 'character.lorebook',
          'requires_review': false,
        },
      ]);
      expect(character(card)['provenance']['repair_status'], 'needs_review');
    });

    test('a clean lorebook gives no diagnostics', () {
      final card = parser.parseJson(
        jsonEncode(
          lorebookCard([
            {
              'name': 'Market',
              'keys': ['stalls'],
              'content': 'Stalls.',
            },
          ]),
        ),
        sourceName: 'wren.json',
      );
      expect(card['diagnostics'], isEmpty);
      expect(
        (character(card)['extensions'] as Map)['character_book'],
        isNotNull,
      );
    });
  });
}
