import '../../engine/engine.dart' show locationKey;
import '../card_import/lorebook_reader.dart';
import '../json_coerce.dart';

/// The extension key that holds what the player chose from a card's
/// lorebook (#356).
const lorebookReviewKey = 'lorebook_review';

/// What the player does with one lorebook entry: a place on the map (#356),
/// lore the story gets when its keywords come up (#474), a library character
/// of its own (#785), or nothing.
enum LorebookChoice {
  place('place'),
  lore('lore'),
  character('character'),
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
  const CardPlace({
    required this.name,
    this.aliases = const [],
    this.description = '',
  });

  final String name;
  final List<String> aliases;
  final String description;

  Map<String, dynamic> toJson() => {
    'name': name,
    'aliases': aliases,
    'description': description,
  };
}

/// A lore entry kept with a character (#474).
class CardLore {
  const CardLore({
    required this.name,
    this.keys = const [],
    this.content = '',
    this.constant = false,
  });

  final String name;

  /// The entry's trigger keywords.
  final List<String> keys;
  final String content;

  /// Whether the card marks the entry as always known.
  final bool constant;

  Map<String, dynamic> toJson() => {
    'name': name,
    'keys': keys,
    'content': content,
    'constant': constant,
  };
}

/// `extensions.lorebook_review` as stored:
/// `{"version": 1, "reviewed_at": "&lt;timestamp&gt;", "show_all": false,
/// "places": [{"name": "...", "aliases": ["..."], "description": "..."}],
/// "lore": [{"name": "...", "keys": ["..."], "content": "...",
/// "constant": false}]}`. A review saved before #474 has no `lore`.
/// Entries marked Character (#785) are kept as `"characters": [{"name": ...,
/// "aliases": [...], "description": ...}]`, in the same version; a review
/// saved before has no such key, and an older build ignores it.
class StoredLorebookReview {
  const StoredLorebookReview({
    required this.reviewedAt,
    required this.showAll,
    required this.places,
    this.lore = const [],
    this.characters = const [],
  });

  /// Built from the entries of [read] that [review] marks place, lore or
  /// character.
  factory StoredLorebookReview.from(
    LorebookRead read,
    LorebookReview review, {
    required String now,
  }) => StoredLorebookReview(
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
    lore: [
      for (final entry in read.reviewable)
        if (review.choices[entry.index] == LorebookChoice.lore)
          CardLore(
            name: entry.name,
            keys: entry.keys,
            content: entry.content,
            constant: entry.constant,
          ),
    ],
    characters: [
      for (final entry in read.reviewable)
        if (review.choices[entry.index] == LorebookChoice.character)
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

  /// The lore entries; null for a review saved before #474, which never
  /// offered lore.
  final List<CardLore>? lore;

  /// The entries marked Character (#785), saved to the library as
  /// characters of their own. Never copied as places or lore.
  final List<CardPlace> characters;

  /// Whether the review keeps nothing to copy: [characters] are not copied,
  /// so they do not count.
  bool get isEmpty => places.isEmpty && (lore?.isEmpty ?? true);

  /// The stored review of [character], or null when it has none or it
  /// cannot be read (then nothing is copied).
  static StoredLorebookReview? of(Map<String, dynamic> character) {
    final raw = jsonMap(jsonMap(character['extensions'])[lorebookReviewKey]);
    if (raw['version'] != version || raw['places'] is! List) return null;
    return StoredLorebookReview(
      reviewedAt: raw['reviewed_at'] is String
          ? raw['reviewed_at'] as String
          : '',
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
      lore: raw['lore'] is List
          ? [
              for (final item in raw['lore'] as List)
                if (item is Map &&
                    item['name'] is String &&
                    (item['name'] as String).trim().isNotEmpty)
                  CardLore(
                    name: (item['name'] as String).trim(),
                    keys: jsonStrings(item['keys']),
                    content: item['content'] is String
                        ? item['content'] as String
                        : '',
                    constant: item['constant'] == true,
                  ),
            ]
          : null,
      characters: [
        if (raw['characters'] is List)
          for (final item in raw['characters'] as List)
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
    'lore': [for (final entry in lore ?? const <CardLore>[]) entry.toJson()],
    if (characters.isNotEmpty)
      'characters': [for (final entry in characters) entry.toJson()],
  };

  /// The initial choice for each reviewable entry of [read] when the review
  /// is opened again: place where a stored place has its name (by
  /// `locationKey`), character where a stored character has it (#785), lore
  /// where a stored lore entry has it, else skip. A
  /// review saved before #474 ([lore] null) never offered lore, so its
  /// unplaced entries start as lore.
  Map<int, LorebookChoice> choicesFor(LorebookRead read) {
    final places = {for (final place in this.places) locationKey(place.name)};
    final lore = this.lore;
    final loreNames = {
      for (final entry in lore ?? const <CardLore>[]) locationKey(entry.name),
    };
    final characters = {
      for (final entry in this.characters) locationKey(entry.name),
    };
    return {
      for (final entry in read.reviewable)
        entry.index: switch (locationKey(entry.name)) {
          final key when places.contains(key) => LorebookChoice.place,
          final key when characters.contains(key) => LorebookChoice.character,
          final key when lore == null || loreNames.contains(key) =>
            LorebookChoice.lore,
          _ => LorebookChoice.skip,
        },
    };
  }

  /// The choices a review opens with when nothing is stored and no model
  /// sorts the entries: a Markdown card's `# Locations` items are places,
  /// every other entry is lore (#474).
  static Map<int, LorebookChoice> defaultChoices(LorebookRead read) => {
    for (final entry in read.reviewable)
      entry.index: entry.declaredPlace
          ? LorebookChoice.place
          : LorebookChoice.lore,
  };
}
