// The places (#356) and lore (#474) a player keeps from a card's lorebook.
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:flutter_test/flutter_test.dart';

LorebookRead _read() => readLorebook({
  'entries': [
    {
      'name': 'Ashford Market',
      'keys': ['market', 'Ashford Square'],
      'content': 'Stalls.',
    },
    {
      'name': 'Captain Ilsa Brand',
      'keys': ['Ilsa'],
      'content': 'Harbor master.',
      'constant': true,
    },
    {'name': 'Old Lighthouse', 'enabled': false},
    {
      'name': 'The Drowned Chapel',
      'keys': ['chapel'],
      'content': 'Half sunk.',
    },
  ],
});

void main() {
  test('from keeps the entries marked place and lore apart', () {
    final read = _read();
    final stored = StoredLorebookReview.from(
      read,
      const LorebookReview(
        choices: {
          0: LorebookChoice.place,
          1: LorebookChoice.lore,
          // A disabled entry is not reviewable, so it is never kept.
          2: LorebookChoice.place,
          3: LorebookChoice.place,
        },
        showAll: true,
      ),
      now: '2026-12-12T10:00:00Z',
    );

    expect(stored.toJson(), {
      'version': 1,
      'reviewed_at': '2026-12-12T10:00:00Z',
      'show_all': true,
      'places': [
        {
          'name': 'Ashford Market',
          'aliases': ['market', 'Ashford Square'],
          'description': 'Stalls.',
        },
        {
          'name': 'The Drowned Chapel',
          'aliases': ['chapel'],
          'description': 'Half sunk.',
        },
      ],
      'lore': [
        {
          'name': 'Captain Ilsa Brand',
          'keys': ['Ilsa'],
          'content': 'Harbor master.',
          'constant': true,
        },
      ],
    });
    expect(stored.isEmpty, isFalse);
  });

  test('from with everything skipped keeps nothing', () {
    final stored = StoredLorebookReview.from(
      _read(),
      const LorebookReview(
        choices: {
          0: LorebookChoice.skip,
          1: LorebookChoice.skip,
          3: LorebookChoice.skip,
        },
        showAll: false,
      ),
      now: '',
    );
    expect(stored.isEmpty, isTrue);
    expect(stored.toJson()['lore'], isEmpty);
  });

  test('toJson and of round-trip', () {
    const stored = StoredLorebookReview(
      reviewedAt: '2026-12-12T10:00:00Z',
      showAll: false,
      places: [
        CardPlace(name: 'Saltgate Road', aliases: ['the road']),
      ],
      lore: [
        CardLore(
          name: 'The Tidewardens',
          keys: ['wardens'],
          content: 'They guard the channel.',
        ),
        CardLore(name: 'The Great Flood', constant: true),
      ],
    );
    final back = StoredLorebookReview.of({
      'extensions': {lorebookReviewKey: stored.toJson()},
    })!;
    expect(back.toJson(), stored.toJson());
    expect(back.lore!.last.constant, isTrue);
  });

  test('a review saved before lore reads with no lore', () {
    final stored = StoredLorebookReview.of({
      'extensions': {
        lorebookReviewKey: {
          'version': 1,
          'places': [
            {'name': 'Ashford Market'},
          ],
        },
      },
    })!;
    expect(stored.lore, isNull);
    expect(stored.isEmpty, isFalse);
    // On a new review, its unplaced entries start as lore.
    expect(stored.choicesFor(_read()), {
      0: LorebookChoice.place,
      1: LorebookChoice.lore,
      3: LorebookChoice.lore,
    });
  });

  test('of skips unreadable items and ignores unknown keys', () {
    final stored = StoredLorebookReview.of({
      'extensions': {
        lorebookReviewKey: {
          'version': 1,
          'show_all': 'yes',
          'lore': [
            {'name': ' Ilsa ', 'keys': 'x', 'content': 3, 'constant': 'yes'},
            {'name': ''},
            'not lore',
          ],
          'places': [
            {'name': '  Market  ', 'aliases': 'stalls', 'extra': 1},
            {'name': ''},
            {'name': 3},
            'not a place',
            {
              'name': 'Chapel',
              'aliases': ['chapel', 4],
              'description': 7,
            },
          ],
        },
      },
    })!;
    expect(stored.showAll, isFalse);
    expect(stored.reviewedAt, '');
    expect(stored.places.map((place) => place.name), ['Market', 'Chapel']);
    expect(stored.places.first.aliases, ['stalls']);
    expect(stored.places.last.aliases, ['chapel']);
    expect(stored.places.last.description, '');
    expect(stored.lore!.single.toJson(), {
      'name': 'Ilsa',
      'keys': ['x'],
      'content': '',
      'constant': false,
    });
  });

  test('of is null without a readable review', () {
    for (final character in <Map<String, dynamic>>[
      {},
      {'extensions': 'nope'},
      {
        'extensions': {lorebookReviewKey: 'nope'},
      },
      {
        'extensions': {
          lorebookReviewKey: {'version': 2, 'places': []},
        },
      },
      {
        'extensions': {
          lorebookReviewKey: {'version': 1},
        },
      },
    ]) {
      expect(StoredLorebookReview.of(character), isNull, reason: '$character');
    }
  });

  test('choicesFor sets stored places and lore by name, the rest skip', () {
    const stored = StoredLorebookReview(
      reviewedAt: '',
      showAll: false,
      places: [CardPlace(name: 'drowned  chapel')],
      lore: [CardLore(name: 'captain ilsa brand')],
    );
    expect(stored.choicesFor(_read()), {
      0: LorebookChoice.skip,
      1: LorebookChoice.lore,
      3: LorebookChoice.place,
    });
  });

  test('defaultChoices: Markdown locations are places, the rest lore', () {
    expect(StoredLorebookReview.defaultChoices(_read()), {
      0: LorebookChoice.lore,
      1: LorebookChoice.lore,
      3: LorebookChoice.lore,
    });
    final markdown = readMarkdownLocations(
      '- Ashford Market: Stalls.\n'
      '- The Drowned Chapel: Half sunk.',
    );
    expect(StoredLorebookReview.defaultChoices(markdown).values.toSet(), {
      LorebookChoice.place,
    });
  });

  group('characters (#785)', () {
    test('from keeps entries marked character, and they round-trip', () {
      final read = _read();
      final stored = StoredLorebookReview.from(
        read,
        const LorebookReview(
          choices: {
            0: LorebookChoice.place,
            1: LorebookChoice.character,
            3: LorebookChoice.lore,
          },
          showAll: false,
        ),
        now: '2026-12-12T10:00:00Z',
      );
      expect(stored.characters, hasLength(1));
      final json = stored.toJson();
      expect(json['characters'], [
        {
          'name': 'Captain Ilsa Brand',
          'aliases': ['Ilsa'],
          'description': 'Harbor master.',
        },
      ]);
      expect(json['places'], hasLength(1));
      expect(json['lore'], hasLength(1));

      final back = StoredLorebookReview.of({
        'extensions': {lorebookReviewKey: json},
      })!;
      expect(back.toJson(), json);
      expect(back.choicesFor(read), {
        0: LorebookChoice.place,
        1: LorebookChoice.character,
        3: LorebookChoice.lore,
      });
    });

    test('characters alone leave the review empty to copy', () {
      const stored = StoredLorebookReview(
        reviewedAt: '',
        showAll: false,
        places: [],
        lore: [],
        characters: [CardPlace(name: 'Captain Ilsa Brand')],
      );
      expect(stored.isEmpty, isTrue);
    });

    test('a review saved without the key reads as before', () {
      final json = {
        'version': 1,
        'reviewed_at': '',
        'show_all': false,
        'places': [
          {'name': 'Ashford Market'},
        ],
        'lore': [
          {'name': 'Captain Ilsa Brand'},
        ],
      };
      final stored = StoredLorebookReview.of({
        'extensions': {lorebookReviewKey: json},
      })!;
      expect(stored.characters, isEmpty);
      expect(stored.toJson().containsKey('characters'), isFalse);
      expect(stored.choicesFor(_read()), {
        0: LorebookChoice.place,
        1: LorebookChoice.lore,
        3: LorebookChoice.skip,
      });
    });

    test('unreadable character items are left out', () {
      final stored = StoredLorebookReview.of({
        'extensions': {
          lorebookReviewKey: {
            'version': 1,
            'places': <Object>[],
            'characters': [
              'junk',
              {'name': '  '},
              {'name': ' Mara ', 'aliases': 'the smith', 'description': 3},
            ],
          },
        },
      })!;
      expect(stored.characters.single.name, 'Mara');
      expect(stored.characters.single.aliases, ['the smith']);
      expect(stored.characters.single.description, '');
    });
  });

  test('choices read their wire values', () {
    expect(LorebookChoice.fromWire('character'), LorebookChoice.character);
    expect(LorebookChoice.fromWire('place'), LorebookChoice.place);
    expect(LorebookChoice.fromWire('lore'), LorebookChoice.lore);
    expect(LorebookChoice.fromWire('skip'), LorebookChoice.skip);
    expect(LorebookChoice.fromWire('note'), isNull);
  });
}
