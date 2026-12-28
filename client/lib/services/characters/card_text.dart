/// The parts of a character card kept in its extensions that the editor can
/// change (#1311): greetings, scenario, example messages, instructions,
/// creator notes and lorebook entries.
library;

import 'dart:convert';

import '../../engine/engine.dart' show locationKey;
import '../card_import/lorebook_reader.dart';
import '../json_coerce.dart';
import 'card_greetings.dart';
import 'lorebook_review.dart';

/// A long text of a card, by its extension key.
enum CardText {
  scenario('scenario', 'Scenario'),
  exampleMessages('mes_example', 'Example messages'),
  systemPrompt('system_prompt', 'System prompt'),
  postHistory('post_history_instructions', 'Post-history instructions'),
  creatorNotes('creator_notes', 'Creator notes'),

  /// A Markdown card's `# Locations` section, shown only for a card that has
  /// one.
  locations('markdown_locations', 'Places list');

  const CardText(this.key, this.label);

  final String key;
  final String label;
}

const _firstMessage = 'first_mes';
const _alternates = 'alternate_greetings';
const _book = 'character_book';

/// Where cards saved by older builds keep the fields above.
const _unmapped = 'unmapped_fields';

/// The extension keys [CardTextDraft] edits.
final cardTextKeys = <String>{
  _firstMessage,
  _alternates,
  _book,
  for (final text in CardText.values) text.key,
};

/// What the player changes of one lorebook entry.
typedef LorebookEntryText = ({
  String title,
  List<String> keys,
  String content,
  bool enabled,
});

/// An editable copy of a card's extensions. Only what is changed is
/// rewritten, in the place it was read from; everything else stays as the
/// card has it.
class CardTextDraft {
  CardTextDraft(Map<String, dynamic> character)
    : extensions = jsonMap(
        jsonDecode(jsonEncode(jsonMap(character['extensions']))),
      );

  final Map<String, dynamic> extensions;

  /// The values this draft edits, to compare two drafts.
  Map<String, dynamic> get values => {
    for (final key in [...cardTextKeys, _unmapped])
      if (extensions.containsKey(key)) key: extensions[key],
  };

  /// Puts the edited values into [character]'s extensions.
  void applyTo(Map<String, dynamic> character) {
    final had = character['extensions'] is Map;
    final result = jsonMap(character['extensions']);
    for (final key in [...cardTextKeys, _unmapped]) {
      if (extensions.containsKey(key)) {
        result[key] = extensions[key];
      } else {
        result.remove(key);
      }
    }
    if (had || result.isNotEmpty) character['extensions'] = result;
  }

  // Decoded from JSON, so every object in it is a Map<String, dynamic>.
  Map<String, dynamic>? get _legacy => switch (extensions[_unmapped]) {
    final Map<String, dynamic> legacy => legacy,
    _ => null,
  };

  /// The map [key] is read from, and so written to.
  Map<String, dynamic> _target(String key) {
    final legacy = _legacy;
    return !extensions.containsKey(key) &&
            legacy != null &&
            legacy.containsKey(key)
        ? legacy
        : extensions;
  }

  // ---- Greetings ----

  /// The greetings by position, the first message first; never empty.
  List<String> get greetings => cardGreetings({'extensions': extensions});

  /// The greetings as stored, so one that is not text is kept until edited.
  List<Object?> get _rawGreetings {
    final alternates = _target(_alternates)[_alternates];
    return [
      _target(_firstMessage)[_firstMessage] ?? '',
      if (alternates is List) ...alternates,
    ];
  }

  void _writeGreetings(List<Object?> greetings) {
    _target(_firstMessage)[_firstMessage] = greetings.isEmpty
        ? ''
        : greetings.first;
    final target = _target(_alternates);
    if (greetings.length > 1 || target[_alternates] is List) {
      target[_alternates] = greetings.skip(1).toList();
    }
  }

  void setGreeting(int index, String text) =>
      _writeGreetings(_rawGreetings..[index] = text);

  void addGreeting(String text) => _writeGreetings(_rawGreetings..add(text));

  void removeGreeting(int index) =>
      _writeGreetings(_rawGreetings..removeAt(index));

  void swapGreetings(int a, int b) {
    final greetings = _rawGreetings;
    final held = greetings[a];
    greetings[a] = greetings[b];
    greetings[b] = held;
    _writeGreetings(greetings);
  }

  // ---- Long texts ----

  String text(CardText field) {
    for (final value in [extensions[field.key], _legacy?[field.key]]) {
      if (value is String && value.trim().isNotEmpty) return value;
    }
    return '';
  }

  void setText(CardText field, String value) {
    if (value.trim().isEmpty) {
      extensions.remove(field.key);
      _legacy?.remove(field.key);
    } else {
      _target(field.key)[field.key] = value;
    }
  }

  // ---- Lorebook ----

  /// The map holding the lorebook, or null when the card has none.
  Map<String, dynamic>? get _bookHolder {
    if (extensions[_book] != null) return extensions;
    final legacy = _legacy;
    return legacy?[_book] != null ? legacy : null;
  }

  /// Whether entries can be listed and added: a lorebook that can be read,
  /// or no lorebook and no Markdown places (which a new one would hide).
  bool get canEditLorebook {
    final holder = _bookHolder;
    if (holder == null) return text(CardText.locations).isEmpty;
    final book = holder[_book];
    return book is Map && (book['entries'] is List || book['entries'] is Map);
  }

  /// The lorebook's entries in the order they are read, as the stored maps.
  List<Map<String, dynamic>> get entries {
    final book = _bookHolder?[_book];
    final raw = book is Map ? book['entries'] : null;
    if (raw is List) return raw.whereType<Map<String, dynamic>>().toList();
    if (raw is! Map) return const [];
    final keys = raw.keys.map((key) => '$key').toList()..sort(_byNumber);
    return [
      for (final key in keys)
        if (raw[key] case final Map<String, dynamic> entry) entry,
    ];
  }

  static int _byNumber(String a, String b) {
    final x = int.tryParse(a);
    final y = int.tryParse(b);
    if (x != null && y != null) return x.compareTo(y);
    if (x != null) return -1;
    if (y != null) return 1;
    return a.compareTo(b);
  }

  static String _string(Object? value) => value is String ? value : '';

  static LorebookEntryText textOf(Map<String, dynamic> entry) {
    final name = _string(entry['name']);
    final keys = entry['keys'] ?? entry['key'];
    return (
      title: name.trim().isEmpty ? _string(entry['comment']) : name,
      keys: switch (keys) {
        final List<dynamic> list => list.whereType<String>().toList(),
        final String text => [
          for (final key in text.split(','))
            if (key.trim().isNotEmpty) key.trim(),
        ],
        _ => const <String>[],
      },
      content: _string(entry['content']),
      enabled: switch ((entry['enabled'], entry['disable'])) {
        (final bool enabled, _) => enabled,
        (_, final bool disable) => !disable,
        _ => true,
      },
    );
  }

  /// Writes the parts of [value] that differ into [entry].
  void updateEntry(Map<String, dynamic> entry, LorebookEntryText value) {
    final old = textOf(entry);
    final worldInfo = (_bookHolder?[_book] as Map?)?['entries'] is Map;
    if (value.title != old.title) {
      final comment = _string(entry['comment']);
      final named = !worldInfo || entry.containsKey('name');
      if (named) entry['name'] = value.title;
      if (!named || (comment.isNotEmpty && comment == old.title)) {
        entry['comment'] = value.title;
      }
    }
    if (jsonEncode(value.keys) != jsonEncode(old.keys)) {
      final key =
          entry.containsKey('keys') || (!worldInfo && !entry.containsKey('key'))
          ? 'keys'
          : 'key';
      entry[key] = entry[key] is String ? value.keys.join(', ') : value.keys;
    }
    if (value.content != old.content) entry['content'] = value.content;
    if (value.enabled != old.enabled) {
      if (entry.containsKey('disable') && !entry.containsKey('enabled')) {
        entry['disable'] = !value.enabled;
      } else {
        entry['enabled'] = value.enabled;
      }
    }
  }

  void addEntry(LorebookEntryText value) {
    final holder = _bookHolder ?? extensions;
    final book = holder[_book] is Map
        ? holder[_book] as Map
        : holder[_book] = <String, dynamic>{
            'entries': <dynamic>[],
            'extensions': <String, dynamic>{},
          };
    final raw = book['entries'];
    if (raw is Map) {
      var next = 0;
      for (final key in raw.keys) {
        final number = int.tryParse('$key');
        if (number != null && number >= next) next = number + 1;
      }
      raw['$next'] = <String, dynamic>{
        'uid': next,
        'key': value.keys,
        'comment': value.title,
        'content': value.content,
        'disable': !value.enabled,
      };
    } else {
      final list = raw is List ? raw : book['entries'] = <dynamic>[];
      list.add(<String, dynamic>{
        'name': value.title,
        'keys': value.keys,
        'content': value.content,
        'enabled': value.enabled,
        'insertion_order': list.length,
        'extensions': <String, dynamic>{},
      });
    }
  }

  void removeEntry(Map<String, dynamic> entry) {
    final book = _bookHolder?[_book];
    if (book is! Map) return;
    final raw = book['entries'];
    if (raw is List) {
      raw.removeWhere((item) => identical(item, entry));
    } else if (raw is Map) {
      raw.removeWhere((_, item) => identical(item, entry));
    }
  }

  // ---- The review of the lorebook ----

  LorebookRead? get _read => lorebookOf({'extensions': extensions});

  /// Each reviewable entry, by the stored map it is read from (a Markdown
  /// card's places by name).
  Map<Object, LorebookEntry> _reviewable() {
    final read = _read;
    if (read == null) return {};
    final result = Map<Object, LorebookEntry>.identity();
    if (read.shape == LorebookShape.markdown) {
      return {
        for (final entry in read.reviewable) locationKey(entry.name): entry,
      };
    }
    final raw = entries;
    for (final entry in read.reviewable) {
      if (entry.index < raw.length) result[raw[entry.index]] = entry;
    }
    return result;
  }

  /// Makes [change] to the lorebook and returns [review] brought up to date:
  /// each entry keeps its choice under its new name and text, and a new one
  /// starts as lore, or as a place in a Markdown list. A card that had no
  /// entries gets a review, so what the player adds is used; one whose
  /// lorebook was never reviewed stays that way.
  StoredLorebookReview? changeLorebook(
    StoredLorebookReview? review,
    void Function() change, {
    required String now,
  }) {
    final before = _reviewable();
    final oldRead = _read;
    final chosen = oldRead == null ? null : review?.choicesFor(oldRead);
    change();
    final read = _read;
    if (review == null && (read == null || before.isNotEmpty)) return null;
    // A cleared Markdown list leaves nothing to keep.
    if (read == null) {
      return StoredLorebookReview(
        reviewedAt: review!.reviewedAt,
        showAll: review.showAll,
        places: const [],
      );
    }
    final after = _reviewable();
    return StoredLorebookReview.from(
      read,
      LorebookReview(
        choices: {
          for (final MapEntry(:key, :value) in after.entries)
            value.index:
                chosen?[before[key]?.index] ??
                (value.declaredPlace
                    ? LorebookChoice.place
                    : LorebookChoice.lore),
        },
        showAll: review?.showAll ?? false,
      ),
      now: review?.reviewedAt ?? now,
    );
  }
}
