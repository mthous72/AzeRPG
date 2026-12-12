// Reading a card's lorebook and its Markdown Locations section (#356).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _fixtureBook() {
  final card = jsonDecode(
    File('../fixtures/character_cards/json_chara_v2_lorebook.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  return (card['data'] as Map<String, dynamic>)['character_book']
      as Map<String, dynamic>;
}

void main() {
  group('readLorebook', () {
    test('reads the fixture card in order, with its fallbacks', () {
      final read = readLorebook(_fixtureBook());

      expect(read.shape, LorebookShape.embedded);
      expect(read.entries.map((entry) => entry.name), [
        'Ashford Market',
        'The Drowned Chapel',
        'Captain Ilsa Brand',
        'The Tidewardens',
        'Old Lighthouse',
        'Saltgate Road',
        'The Great Flood',
      ]);
      expect(read.entries.map((entry) => entry.index), [0, 1, 2, 3, 4, 5, 6]);
      expect(read.entries.first.keys, ['market', 'Ashford Square']);
      // A regular-expression key is dropped; the name came from `comment`.
      expect(read.entries[5].keys, ['the road']);
      expect(read.entries[4].enabled, isFalse);
      expect(read.entries[6].constant, isTrue);
      expect(
        read.entries[6].content,
        'The great flood took the lower town forty years ago.',
      );
      expect(read.disabled, 1);
      expect(read.unnamed, 0);
      expect(
        read.reviewable.map((entry) => entry.name),
        isNot(contains('Old Lighthouse')),
      );
      expect(read.reviewable, hasLength(6));
      expect(read.shortened, 0);
      expect(lorebookDiagnostics(read), hasLength(1));
    });

    test('World Info entries read as the embedded shape does', () {
      final embedded = readLorebook({
        'entries': [
          {
            'name': 'Market',
            'keys': ['stalls', 'square'],
            'content': 'Stalls.',
            'enabled': true,
          },
          {
            'name': 'Tower',
            'keys': ['tower'],
            'content': 'Dark.',
            'enabled': false,
          },
        ],
      });
      final worldInfo = readLorebook({
        'entries': {
          '10': {
            'comment': 'Tower',
            'key': ['tower'],
            'content': 'Dark.',
            'disable': true,
          },
          '2': {
            'comment': 'Market',
            'key': ['stalls', 'square'],
            'content': 'Stalls.',
            'disable': false,
          },
        },
      });

      expect(worldInfo.shape, LorebookShape.worldInfo);
      String describe(LorebookRead read) => [
            for (final entry in read.entries)
              '${entry.index}|${entry.name}|${entry.keys}|${entry.content}|'
                  '${entry.enabled}',
          ].join('\n');
      expect(describe(worldInfo), describe(embedded));
    });

    test('a name falls back to the comment, then the first keyword', () {
      final read = readLorebook({
        'entries': [
          {
            'comment': 'From comment',
            'keys': ['a'],
          },
          {
            'keys': ['First key', 'second'],
          },
          {'name': '  Spaced   out  ', 'comment': 'ignored'},
        ],
      });
      expect(read.entries.map((entry) => entry.name), [
        'From comment',
        'First key',
        'Spaced out',
      ]);
      // The keyword that became the name is not also a keyword.
      expect(read.entries[1].keys, ['second']);
    });

    test('a comma-separated keyword string is split', () {
      final read = readLorebook({
        'entries': {
          '0': {'comment': 'Market', 'key': 'stalls, square ,'},
        },
      });
      expect(read.entries.single.keys, ['stalls', 'square']);
    });

    test(
      'regex keys and keys equal to the name or an earlier key are dropped',
      () {
        final read = readLorebook({
          'entries': [
            {
              'name': 'The Market',
              'keys': ['/mark(et)?/i', 'market', 'Stalls', 'stalls', 'square'],
            },
          ],
        });
        expect(read.entries.single.keys, ['Stalls', 'square']);
        expect(read.shortened, 0);
      },
    );

    test('at most 8 keywords are kept and the cut counts as shortened', () {
      final read = readLorebook({
        'entries': [
          {
            'name': 'Market',
            'keys': [for (var i = 0; i < 12; i++) 'key $i'],
          },
        ],
      });
      expect(read.entries.single.keys, hasLength(maxLorebookKeys));
      expect(read.shortened, 1);
    });

    test('v3 decorator lines are removed from the content', () {
      final read = readLorebook({
        'entries': [
          {'name': 'Market', 'content': '@@depth 4\n@@activate\nStalls.\n'},
        ],
      });
      expect(read.entries.single.content, 'Stalls.');
    });

    test('long names, keys and content are cut and counted', () {
      final read = readLorebook({
        'entries': [
          {'name': 'N' * 250},
          {
            'name': 'Market',
            'keys': ['k' * 300],
          },
          {'name': 'Chapel', 'content': 'c' * 2500},
          {'name': 'Road', 'content': 'fine'},
        ],
      });
      expect(read.entries[0].name, hasLength(maxLorebookNameLength));
      expect(read.entries[1].keys.single, hasLength(maxLorebookNameLength));
      expect(read.entries[2].content, hasLength(maxLorebookContentLength));
      expect(read.shortened, 3);
      expect(
        lorebookDiagnostics(read).last['message'],
        '3 lorebook entries were shortened to fit.',
      );
      expect(
        lorebookDiagnostics(read).last['code'],
        'lorebook_entry_shortened',
      );
    });

    test('disabled and unnamed entries are counted, not reviewed', () {
      final read = readLorebook({
        'entries': [
          {'name': 'Market'},
          {'name': 'Tower', 'enabled': false},
          {'content': 'No name at all.'},
          'not an entry',
        ],
      });
      expect(read.disabled, 1);
      expect(read.unnamed, 2);
      expect(read.reviewable.map((entry) => entry.name), ['Market']);
      expect(
        lorebookDiagnostics(read).single['message'],
        '3 lorebook entries were skipped: 1 disabled, 2 without a name.',
      );
    });

    test('entries beyond the limit are counted and not read', () {
      final read = readLorebook({
        'entries': [
          for (var i = 0; i < maxLorebookEntries + 40; i++)
            {'name': 'Place $i'},
        ],
      });
      expect(read.entries, hasLength(maxLorebookEntries));
      expect(read.overLimit, 40);
      expect(
        lorebookDiagnostics(read).single['message'],
        '40 lorebook entries beyond the first 100 were skipped.',
      );
    });

    test('unreadable shapes never throw', () {
      for (final book in [
        {'entries': 'nope'},
        [1, 2],
        'text',
        42,
        {'no_entries': true},
      ]) {
        final read = readLorebook(book);
        expect(read.unreadable, isTrue, reason: '$book');
        expect(read.isEmpty, isTrue);
        expect(lorebookDiagnostics(read).single['code'], 'unsupported_field');
      }
      final odd = readLorebook({
        'entries': [
          {'name': 7, 'keys': 'x', 'content': 3, 'enabled': 'yes'},
        ],
      });
      expect(odd.entries.single.name, 'x');
      expect(odd.entries.single.content, '');
      expect(odd.entries.single.enabled, isTrue);
    });

    test('a clean lorebook has no diagnostics', () {
      expect(
        lorebookDiagnostics(
          readLorebook({
            'entries': [
              {'name': 'Market'},
            ],
          }),
        ),
        isEmpty,
      );
      expect(lorebookDiagnostics(null), isEmpty);
    });
  });

  group('lorebookOf', () {
    test('finds the embedded book, the legacy one and Markdown locations', () {
      expect(
        lorebookOf({
          'extensions': {'character_book': _fixtureBook()},
        })!
            .entries,
        hasLength(7),
      );
      expect(
        lorebookOf({
          'extensions': {
            'unmapped_fields': {'character_book': _fixtureBook()},
          },
        })!
            .entries,
        hasLength(7),
      );
      expect(
        lorebookOf({
          'extensions': {'markdown_locations': '- Market: Stalls.'},
        })!
            .shape,
        LorebookShape.markdown,
      );
      expect(lorebookOf({'extensions': <String, dynamic>{}}), isNull);
      expect(lorebookOf(<String, dynamic>{}), isNull);
    });
  });

  group('readMarkdownLocations', () {
    test('reads items, also-names and continuation lines', () {
      final read = readMarkdownLocations(
        '- Ashford Market: A square of stalls under striped awnings. '
        '(also: the market, Ashford Square)\n'
        '- The Drowned Chapel: Half sunk in the marsh.\n'
        '  Bells are heard at low tide.\n'
        '- Saltgate Road\n',
      );

      expect(read.shape, LorebookShape.markdown);
      expect(read.entries.map((entry) => entry.name), [
        'Ashford Market',
        'The Drowned Chapel',
        'Saltgate Road',
      ]);
      expect(
        read.entries[0].content,
        'A square of stalls under striped awnings.',
      );
      expect(read.entries[0].keys, ['the market', 'Ashford Square']);
      expect(
        read.entries[1].content,
        'Half sunk in the marsh. Bells are heard at low tide.',
      );
      expect(read.entries[2].content, '');
      expect(read.entries.every((entry) => entry.declaredPlace), isTrue);
      expect(read.entries.every((entry) => entry.enabled), isTrue);
      expect(lorebookDiagnostics(read), isEmpty);
    });

    test('reads the Markdown fixture card', () {
      final markdown = File('../fixtures/character_cards/markdown_locations.md')
          .readAsStringSync();
      final body = markdown.substring(markdown.indexOf('## Locations') + 13);
      expect(readMarkdownLocations(body).reviewable, hasLength(3));
    });
  });
}
