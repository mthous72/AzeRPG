import '../../engine/engine.dart' show locationKey;
import '../card_import/lorebook_reader.dart';
import '../json_coerce.dart';

/// The extension key that holds what the player chose from a card's
/// lorebook (#356).
const lorebookReviewKey = 'lorebook_review';

/// What the player does with one lorebook entry. #474 adds `lore`.
enum LorebookChoice {
  place('place'),
  skip('skip');

  const LorebookChoice(this.wire);

  /// The value stored and sent for this choice.
  final String wire;

  /// The choice with [wire] as its value, or null for one this app does not
  /// know.
  static LorebookChoice? fromWire(Object? wire) {
    for (final choice in values) {
      if (choice.wire == wire) return choice;
    }
    return null;
  }
}

/// The review screen's result: a choice per reviewable entry index, and
/// whether the places are shown from the start.
class LorebookReview {
  const LorebookReview({required this.choices, required this.showAll});

  final Map<int, LorebookChoice> choices;
  final bool showAll;
}

/// A place kept with a character.
class CardPlace {
  const CardPlace(
      {required this.name, this.aliases = const [], this.description = ''});

  final String name;
  final List<String> aliases;
  final String description;

  Map<String, dynamic> toJson() => {
        'name': name,
        'aliases': aliases,
        'description': description,
      };
}

/// `extensions.lorebook_review` as stored:
/// `{"version": 1, "reviewed_at": "<timestamp>", "show_all": false,
/// "places": [{"name": "...", "aliases": ["..."], "description": "..."}]}`.
class StoredLorebookReview {
  const StoredLorebookReview(
      {required this.reviewedAt, required this.showAll, required this.places});

  /// Built from the entries of [read] that [review] marks place.
  factory StoredLorebookReview.from(LorebookRead read, LorebookReview review,
          {required String now}) =>
      StoredLorebookReview(
        reviewedAt: now,
        showAll: review.showAll,
        places: [
          for (final entry in read.reviewable)
            if (review.choices[entry.index] == LorebookChoice.place)
              CardPlace(
                name: entry.name,
                aliases: entry.keys,
                description: entry.content,
              ),
        ],
      );

  /// The stored shape's version.
  static const version = 1;

  final String reviewedAt;
  final bool showAll;
  final List<CardPlace> places;

  /// The stored review of [character], or null when it has none or it
  /// cannot be read (then nothing is copied).
  static StoredLorebookReview? of(Map<String, dynamic> character) {
    final raw = jsonMap(jsonMap(character['extensions'])[lorebookReviewKey]);
    if (raw['version'] != version || raw['places'] is! List) return null;
    return StoredLorebookReview(
      reviewedAt:
          raw['reviewed_at'] is String ? raw['reviewed_at'] as String : '',
      showAll: raw['show_all'] == true,
      places: [
        for (final item in raw['places'] as List)
          if (item is Map &&
              item['name'] is String &&
              (item['name'] as String).trim().isNotEmpty)
            CardPlace(
              name: (item['name'] as String).trim(),
              aliases: jsonStrings(item['aliases']),
              description: item['description'] is String
                  ? item['description'] as String
                  : '',
            ),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'reviewed_at': reviewedAt,
        'show_all': showAll,
        'places': [for (final place in places) place.toJson()],
      };

  /// The initial choice for each reviewable entry of [read] when the review
  /// is opened again: place where a stored place has its name (by
  /// `locationKey`), else skip.
  Map<int, LorebookChoice> choicesFor(LorebookRead read) {
    final names = {for (final place in places) locationKey(place.name)};
    return {
      for (final entry in read.reviewable)
        entry.index: names.contains(locationKey(entry.name))
            ? LorebookChoice.place
            : LorebookChoice.skip,
    };
  }
}
