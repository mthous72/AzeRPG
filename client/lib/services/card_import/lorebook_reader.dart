import 'dart:convert';

import '../../engine/engine.dart'
    show cutText, locationKey, unsafeImportMessage;
import '../characters/character_card.dart';

/// The most lorebook entries read from one card; later ones are skipped.
const maxLorebookEntries = 100;

/// The most entries read from a standalone lorebook file (#357).
const maxLorebookFileEntries = 500;

/// The most trigger keywords kept per entry (they become a place's aliases).
const maxLorebookKeys = 8;

/// An entry's longest name and keyword, as a place's name.
const maxLorebookNameLength = 200;

/// An entry's longest content, as a place's description.
const maxLorebookContentLength = 2000;

/// What an entry was read from.
enum LorebookShape { embedded, worldInfo, markdown }

/// One lorebook entry as the place review (#356) and lore facts (#474)
/// need it.
class LorebookEntry {
  const LorebookEntry({
    required this.index,
    required this.name,
    this.keys = const [],
    this.content = '',
    this.enabled = true,
    this.constant = false,
    this.declaredPlace = false,
    this.extensions = const {},
  });

  /// Its position in [LorebookRead.entries].
  final int index;

  /// Its name; empty when it has none (then it is not reviewed).
  final String name;

  /// Plain trigger keywords, not the name.
  final List<String> keys;
  final String content;
  final bool enabled;
  final bool constant;

  /// An item of a Markdown card's `# Locations` section.
  final bool declaredPlace;

  /// The entry's own `extensions`, as the card has them.
  final Map<String, dynamic> extensions;
}

/// The entries read from one lorebook.
class LorebookRead {
  const LorebookRead({
    required this.shape,
    this.entries = const [],
    this.overLimit = 0,
    this.shortened = 0,
    this.unreadable = false,
    this.invalid = 0,
    this.limit = maxLorebookEntries,
  });

  final LorebookShape shape;

  /// Every entry up to [limit], disabled ones too.
  final List<LorebookEntry> entries;

  /// Entries beyond [limit], not read.
  final int overLimit;

  /// The most entries read: [maxLorebookEntries] for a card,
  /// [maxLorebookFileEntries] for a lorebook file.
  final int limit;

  /// Entries whose name, keywords or content were cut.
  final int shortened;

  /// The book was there but was not an object with entries.
  final bool unreadable;

  /// Entries that were not objects; counted with [unnamed].
  final int invalid;

  /// Entries that are turned off.
  int get disabled => entries.where((entry) => !entry.enabled).length;

  /// Enabled entries with no name, and entries that were not objects.
  int get unnamed =>
      invalid +
      entries.where((entry) => entry.enabled && entry.name.isEmpty).length;

  /// Enabled entries with a name: the ones the review lists.
  List<LorebookEntry> get reviewable => [
    for (final entry in entries)
      if (entry.enabled && entry.name.isNotEmpty) entry,
  ];

  bool get isEmpty => reviewable.isEmpty;
}

final _spaces = RegExp(r'\s+');
final _regexKey = RegExp(r'^/.+/[a-z]*$', dotAll: true);

String _flatten(String value) => value.trim().replaceAll(_spaces, ' ');

/// [value] cut to [max] characters, and whether it was cut.
(String, bool) _cut(String value, int max) {
  if (value.length <= max) return (value, false);
  return (cutText(value, max).trimRight(), true);
}

Map<String, dynamic> _object(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

/// One entry read from [raw], and whether something in it was cut.
(LorebookEntry, bool) _entry(
  int index,
  Map<String, dynamic> raw, {
  bool declaredPlace = false,
}) {
  var shortened = false;
  final rawKeys = <String>[
    ...switch (raw['keys'] ?? raw['key']) {
      final List<dynamic> list => [
        for (final item in list)
          if (item is String) item,
      ],
      final String text => text.split(','),
      _ => const <String>[],
    },
  ];
  final plainKeys = [
    for (final key in rawKeys)
      if (_flatten(key) case final text
          when text.isNotEmpty && !_regexKey.hasMatch(text))
        text,
  ];
  String nameFrom(Object? value) => value is String ? _flatten(value) : '';
  var name = nameFrom(raw['name']);
  if (name.isEmpty) name = nameFrom(raw['comment']);
  if (name.isEmpty && plainKeys.isNotEmpty) name = plainKeys.first;
  final (cutName, nameCut) = _cut(name, maxLorebookNameLength);
  name = cutName;
  shortened |= nameCut;

  final seen = <String>{if (name.isNotEmpty) locationKey(name)};
  final keys = <String>[];
  for (final key in plainKeys) {
    final (text, cut) = _cut(key, maxLorebookNameLength);
    if (!seen.add(locationKey(text))) continue;
    if (keys.length == maxLorebookKeys) {
      shortened = true;
      break;
    }
    shortened |= cut;
    keys.add(text);
  }

  final content = raw['content'] is String
      ? const LineSplitter()
            .convert(raw['content'] as String)
            .where((line) => !line.trimLeft().startsWith('@@'))
            .join('\n')
            .trim()
      : '';
  final (cutContent, contentCut) = _cut(content, maxLorebookContentLength);
  shortened |= contentCut;

  final enabled = switch ((raw['enabled'], raw['disable'])) {
    (final bool enabled, _) => enabled,
    (_, final bool disable) => !disable,
    _ => true,
  };
  return (
    LorebookEntry(
      index: index,
      name: name,
      keys: List.unmodifiable(keys),
      content: cutContent,
      enabled: enabled,
      constant: raw['constant'] == true,
      declaredPlace: declaredPlace,
      extensions: _object(raw['extensions']),
    ),
    shortened,
  );
}

LorebookRead _read(
  LorebookShape shape,
  List<Object?> raw, {
  bool declaredPlace = false,
  int limit = maxLorebookEntries,
}) {
  final entries = <LorebookEntry>[];
  var shortened = 0;
  var invalid = 0;
  for (final item in raw.take(limit)) {
    if (item is! Map) {
      invalid++;
      continue;
    }
    final (entry, cut) = _entry(
      entries.length,
      Map<String, dynamic>.from(item),
      declaredPlace: declaredPlace,
    );
    entries.add(entry);
    if (cut) shortened++;
  }
  return LorebookRead(
    shape: shape,
    entries: List.unmodifiable(entries),
    overLimit: raw.length > limit ? raw.length - limit : 0,
    shortened: shortened,
    invalid: invalid,
    limit: limit,
  );
}

/// [book] as an embedded `character_book` (`entries` a list, `keys`, `name`,
/// `enabled`) or a World Info file (`entries` an object keyed by number,
/// `key`, `comment`, `disable`), reading at most [limit] entries. Never
/// throws.
LorebookRead readLorebook(Object? book, {int limit = maxLorebookEntries}) {
  final entries = book is Map ? book['entries'] : null;
  if (entries is List) {
    return _read(LorebookShape.embedded, entries, limit: limit);
  }
  if (entries is Map) {
    final keys = entries.keys.map((key) => key.toString()).toList()
      ..sort((a, b) {
        final x = int.tryParse(a);
        final y = int.tryParse(b);
        if (x != null && y != null) return x.compareTo(y);
        if (x != null) return -1;
        if (y != null) return 1;
        return a.compareTo(b);
      });
    final byKey = {
      for (final entry in entries.entries) entry.key.toString(): entry.value,
    };
    return _read(LorebookShape.worldInfo, [
      for (final key in keys) byKey[key],
    ], limit: limit);
  }
  return LorebookRead(
    shape: LorebookShape.embedded,
    unreadable: true,
    limit: limit,
  );
}

final _listMarker = RegExp(r'^\s*(?:[-*+]\s+|\d+[.)]\s+)');
final _also = RegExp(r'\(\s*also\s*:\s*([^)]*)\)\s*$', caseSensitive: false);

/// The `# Locations` body of a Markdown card. Each list item is a place:
/// `Name: description (also: a, b)`; lines that are not list items continue
/// the previous item's description. Never throws.
LorebookRead readMarkdownLocations(String body) {
  final items = <String>[];
  for (final line in const LineSplitter().convert(body)) {
    final marker = _listMarker.matchAsPrefix(line);
    if (marker != null) {
      items.add(line.substring(marker.end).trim());
    } else if (line.trim().isNotEmpty && items.isNotEmpty) {
      items[items.length - 1] = '${items.last} ${line.trim()}';
    }
  }
  final raw = <Map<String, dynamic>>[];
  for (final item in items) {
    var text = item;
    var keys = const <String>[];
    final also = _also.firstMatch(text);
    if (also != null) {
      keys = also.group(1)!.split(',');
      text = text.substring(0, also.start).trim();
    }
    final colon = text.indexOf(':');
    raw.add({
      'name': colon < 0 ? text : text.substring(0, colon),
      'keys': keys,
      'content': colon < 0 ? '' : text.substring(colon + 1).trim(),
    });
  }
  return _read(LorebookShape.markdown, raw, declaredPlace: true);
}

/// The lorebook of a saved or previewed character:
/// `extensions.character_book`, else `extensions.unmapped_fields
/// .character_book`, else `extensions.markdown_locations`. Null when it has
/// none.
/// Each entry of [book] as one text, turned off ones too: its name, keywords
/// and content.
List<String> lorebookTexts(LorebookRead? book) => [
  for (final entry in book?.entries ?? const <LorebookEntry>[])
    '${entry.name}. ${entry.keys.join(', ')}. ${entry.content}',
];

/// An import refused by the age rules (#1333), or for sexual content in a
/// build that allows none (#251).
class UnsafeImportException implements Exception {
  const UnsafeImportException([this.message = unsafeImportMessage]);

  final String message;

  @override
  String toString() => 'UnsafeImportException';
}

LorebookRead? lorebookOf(Map<String, dynamic> character) {
  final extensions = _object(character['extensions']);
  if (extensions.containsKey('character_book') &&
      extensions['character_book'] != null) {
    return readLorebook(extensions['character_book']);
  }
  final unmapped = _object(extensions['unmapped_fields']);
  if (unmapped['character_book'] != null) {
    return readLorebook(unmapped['character_book']);
  }
  if (extensions['markdown_locations'] case final String body
      when body.trim().isNotEmpty) {
    return readMarkdownLocations(body);
  }
  return null;
}

String _entries(int count) => count == 1 ? 'entry' : 'entries';
String _were(int count) => count == 1 ? 'was' : 'were';

/// Card diagnostics for [read]: one `lorebook_entry_skipped` warning
/// counting disabled, unnamed and over-the-limit entries, one
/// `lorebook_entry_shortened` warning, and an `unsupported_field` warning
/// when the lorebook could not be read. Empty when nothing was skipped or
/// cut.
List<Map<String, dynamic>> lorebookDiagnostics(LorebookRead? read) {
  if (read == null) return const [];
  Map<String, dynamic> warning(DiagnosticCode code, String message) => {
    'code': code.wire,
    'severity': 'warning',
    'message': message,
    'field_path': 'character.lorebook',
    'requires_review': false,
  };
  if (read.unreadable) {
    return [
      warning(
        DiagnosticCode.unsupportedField,
        "The card's lorebook could not be read.",
      ),
    ];
  }
  final diagnostics = <Map<String, dynamic>>[];
  final message = lorebookSkippedMessage(read);
  if (message != null) {
    diagnostics.add(warning(DiagnosticCode.lorebookEntrySkipped, message));
  }
  if (read.shortened > 0) {
    diagnostics.add(
      warning(
        DiagnosticCode.lorebookEntryShortened,
        '${read.shortened} lorebook ${_entries(read.shortened)} '
        '${_were(read.shortened)} shortened to fit.',
      ),
    );
  }
  return diagnostics;
}

/// What was skipped from [read], such as "2 lorebook entries were skipped:
/// 1 disabled, 1 without a name.", or null when nothing was.
String? lorebookSkippedMessage(LorebookRead read) {
  final parts = <String>[];
  final skipped = read.disabled + read.unnamed;
  if (skipped > 0) {
    final reasons = [
      if (read.disabled > 0) '${read.disabled} disabled',
      if (read.unnamed > 0) '${read.unnamed} without a name',
    ];
    parts.add(
      '$skipped lorebook ${_entries(skipped)} ${_were(skipped)} '
      'skipped: ${reasons.join(', ')}.',
    );
  }
  if (read.overLimit > 0) {
    parts.add(
      '${read.overLimit} lorebook ${_entries(read.overLimit)} beyond '
      'the first ${read.limit} ${_were(read.overLimit)} skipped.',
    );
  }
  return parts.isEmpty ? null : parts.join(' ');
}
