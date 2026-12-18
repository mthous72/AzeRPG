import '../json_coerce.dart';
import '../portable/campaign_bundle.dart' show canonicalJson;
import 'card_characters.dart';

/// What two saved characters share when one is a copy of the other (#974):
/// every field but the ID and the import provenance, with a card link read
/// by the card's fingerprint rather than its row ID. The same card imported
/// twice gives two rows with one key; a copy edited in any field does not.
String characterCopyKey(Map<String, dynamic> row) {
  final content = Map<String, dynamic>.of(row)
    ..remove('id')
    ..remove('provenance');
  final extensions = content['extensions'];
  if (extensions is Map) {
    final link = SourceCardLink.of(row);
    content['extensions'] = {
      for (final entry in extensions.entries)
        if (entry.key != sourceCardKey) '${entry.key}': entry.value,
      if (link != null) sourceCardKey: link.fingerprint,
    };
  }
  return canonicalJson(content);
}

/// Orders copies of one character so the one kept comes first: the oldest
/// import, then the lowest ID. A row with no import time comes first.
int compareCopies(Map<String, dynamic> a, Map<String, dynamic> b) {
  String importedAt(Map<String, dynamic> row) =>
      jsonText(jsonMap(row['provenance'])['imported_at']);
  final byTime = importedAt(a).compareTo(importedAt(b));
  return byTime != 0 ? byTime : jsonText(a['id']).compareTo(jsonText(b['id']));
}

/// [items] with each character once (#974): of the copies, the one
/// [compareCopies] keeps, in its place in [items]. [json] reads an
/// item's character row. An item that is a copy of one of [taken] (rows
/// already chosen) is left out.
List<T> distinctCharacters<T>(
  Iterable<T> items,
  Map<String, dynamic> Function(T item) json, {
  Iterable<Map<String, dynamic>> taken = const [],
}) {
  final takenKeys = {for (final row in taken) characterCopyKey(row)};
  final kept = <String, T>{};
  for (final item in items) {
    final key = characterCopyKey(json(item));
    if (takenKeys.contains(key)) continue;
    final earlier = kept[key];
    if (earlier == null || compareCopies(json(item), json(earlier)) < 0) {
      kept[key] = item;
    }
  }
  final keptItems = kept.values.toSet();
  return [
    for (final item in items)
      if (keptItems.contains(item)) item,
  ];
}

/// The saved copy of [character] among [rows], the one [compareCopies]
/// keeps, or null when none has the same [characterCopyKey].
Map<String, dynamic>? savedCopyOf(
  Map<String, dynamic> character,
  Iterable<Map<String, dynamic>> rows,
) {
  final key = characterCopyKey(character);
  Map<String, dynamic>? found;
  for (final row in rows) {
    final id = row['id'];
    if (id is! String || id.isEmpty || characterCopyKey(row) != key) continue;
    if (found == null || compareCopies(row, found) < 0) found = row;
  }
  return found;
}
