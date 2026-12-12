// The places a player keeps from a card's lorebook (#356).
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
        {'name': 'Captain Ilsa Brand', 'content': 'Harbor master.'},
        {'name': 'Old Lighthouse', 'enabled': false},
        {
          'name': 'The Drowned Chapel',
          'keys': ['chapel'],
          'content': 'Half sunk.',
        },
      ],
    });

void main() {
  test('from keeps only the entries marked place', () {
    final read = _read();
    final stored = StoredLorebookReview.from(
      read,
      const LorebookReview(choices: {
        0: LorebookChoice.place,
        1: LorebookChoice.skip,
        // A disabled entry is not reviewable, so it is never kept.
        2: LorebookChoice.place,
        3: LorebookChoice.place,
      }, showAll: true),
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
    });
  });

  test('toJson and of round-trip', () {
    const stored = StoredLorebookReview(
      reviewedAt: '2026-12-12T10:00:00Z',
      showAll: false,
      places: [
        CardPlace(name: 'Saltgate Road', aliases: ['the road'])
      ],
    );
    final back = StoredLorebookReview.of({
      'extensions': {lorebookReviewKey: stored.toJson()},
    })!;
    expect(back.toJson(), stored.toJson());
  });

  test('of skips unreadable items and ignores unknown keys', () {
    final stored = StoredLorebookReview.of({
      'extensions': {
        lorebookReviewKey: {
          'version': 1,
          'show_all': 'yes',
          'lore': [
            {'name': 'For #474'}
          ],
          'places': [
            {'name': '  Market  ', 'aliases': 'stalls', 'extra': 1},
            {'name': ''},
            {'name': 3},
            'not a place',
            {
              'name': 'Chapel',
              'aliases': ['chapel', 4],
              'description': 7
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
  });

  test('of is null without a readable review', () {
    for (final character in <Map<String, dynamic>>[
      {},
      {'extensions': 'nope'},
      {
        'extensions': {lorebookReviewKey: 'nope'}
      },
      {
        'extensions': {
          lorebookReviewKey: {'version': 2, 'places': []}
        }
      },
      {
        'extensions': {
          lorebookReviewKey: {'version': 1}
        }
      },
    ]) {
      expect(StoredLorebookReview.of(character), isNull, reason: '$character');
    }
  });

  test('choicesFor ticks stored places by name', () {
    const stored = StoredLorebookReview(
      reviewedAt: '',
      showAll: false,
      places: [CardPlace(name: 'drowned  chapel')],
    );
    expect(stored.choicesFor(_read()), {
      0: LorebookChoice.skip,
      1: LorebookChoice.skip,
      3: LorebookChoice.place,
    });
  });

  test('choices read their wire values', () {
    expect(LorebookChoice.fromWire('place'), LorebookChoice.place);
    expect(LorebookChoice.fromWire('skip'), LorebookChoice.skip);
    expect(LorebookChoice.fromWire('lore'), isNull);
  });
}
