import 'dart:convert';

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
          sourceName: 'mara.json');
      final c = character(card);
      expect(c['name'], 'Mara');
      expect(c['role'], 'user');
      expect(c['description'], 'A wandering cartographer.');
      // v2 stores personality as a string; it must not be dropped.
      expect(c['personality'], ['Curious, guarded']);
      expect(card['diagnostics'], isEmpty);
    });

    test('preserves extensions and unmapped card fields', () {
      final c = character(
          parser.parseJson(jsonEncode(charaCardV2()), sourceName: 'mara.json'));
      final extensions = c['extensions'] as Map<String, dynamic>;
      expect(extensions['depth_prompt'],
          {'prompt': 'Stay in character', 'depth': 4});
      final unmapped = extensions['unmapped_fields'] as Map<String, dynamic>;
      expect(unmapped['scenario'], 'A storm traps travelers at an inn.');
      expect(unmapped['first_mes'], 'Mara looks up from her maps.');
      expect(unmapped['tags'], ['explorer']);
    });

    test('records provenance including the card spec', () {
      final c = character(
          parser.parseJson(jsonEncode(charaCardV2()), sourceName: 'mara.json'));
      expect(c['provenance'], {
        'source_format': 'json',
        'source_name': 'mara.json',
        'imported_at': '2026-12-08T12:00:00.000Z',
        'repair_status': 'needs_review', // role is ambiguous
        'spec': 'chara_card_v2',
        'spec_version': '2.0',
      });
    });

    test('flags ambiguous roles, missing names, and conflicting names', () {
      expect(codes(parser.parseJson('{"name":"A"}', sourceName: 'a.json')),
          ['ambiguous_role']);
      final missing = parser.parseJson('{"role":"npc"}', sourceName: 'b.json');
      expect(codes(missing), ['missing_required_field']);
      expect(character(missing)['name'], 'Unnamed character');
      expect(
          codes(parser.parseJson('{"name":"A","char_name":"B","role":"npc"}',
              sourceName: 'c.json')),
          ['conflicting_field']);
    });

    test('reports invalid JSON as an error diagnostic instead of throwing', () {
      final card = parser.parseJson('{nope', sourceName: 'bad.json');
      expect(codes(card), ['invalid_json']);
      expect((card['diagnostics'] as List).single['severity'], 'error');
      expect(codes(parser.parseJson('[1]', sourceName: 'list.json')),
          ['unsupported_field']);
    });
  });

  group('PNG', () {
    test('imports a card embedded in a PNG', () {
      final png = (PngBuilder()
            ..image()
            ..tEXt('chara', charaPayload(charaCardV2(data: {'role': 'npc'}))))
          .build();
      final card = parser.parsePng(png, sourceName: 'mara.png');
      final c = character(card);
      expect(c['name'], 'Mara');
      expect(c['role'], 'npc');
      expect(c['provenance']['source_format'], 'png');
      expect(c['provenance']['png_keyword'], 'chara');
      expect(card['diagnostics'], isEmpty);
    });

    test('turns reader failures into user-safe error diagnostics', () {
      final card = parser.parsePng(
          (PngBuilder()..tEXt('chara', 'not base64 !!!')).build(),
          sourceName: 'bad.png');
      final diagnostic = (card['diagnostics'] as List).single;
      expect(diagnostic['code'], 'unsupported_field');
      expect(diagnostic['severity'], 'error');
      expect(diagnostic['message'], contains('Base64'));

      final missing = parser.parsePng((PngBuilder()..image()).build(),
          sourceName: 'plain.png');
      expect(codes(missing), ['missing_required_field']);
    });
  });

  test('Markdown keeps the existing field mapping', () {
    final card = parser.parseMarkdown('Name: Ari\nRole: player\n\nBold.',
        sourceName: 'ari.md');
    expect(character(card)['name'], 'Ari');
    expect(character(card)['role'], 'user');
    expect(character(card)['provenance']['source_format'], 'markdown');
    expect(card['diagnostics'], isEmpty);
  });
}
