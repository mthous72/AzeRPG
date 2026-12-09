/// Lenient readers for JSON values read from storage, a card or the network.
///
/// Each returns an empty value when [value] has the wrong type, so a reader
/// never throws on data it does not control.
library;

/// [value] as a JSON object (a copy), or an empty one.
Map<String, dynamic> jsonMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

/// [value] as trimmed text, or ''.
String jsonText(Object? value) => value is String ? value.trim() : '';

/// [value] as a list of non-empty trimmed strings. A single string counts
/// as a list of one, as Chara Card v2 stores `personality`; other items
/// are dropped.
List<String> jsonStrings(Object? value) {
  if (value is String) {
    return value.trim().isEmpty ? <String>[] : [value.trim()];
  }
  if (value is List) {
    return [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }
  return <String>[];
}
