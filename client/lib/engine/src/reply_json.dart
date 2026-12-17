/// Finding the JSON object in a model's whole reply (#408), and the end of
/// a balanced object, which turn replies (#407) use too.
///
/// The backend has no counterpart (ADR-009), so this has no parity
/// fixtures.
library;

import 'py_json.dart';
import 'turn_output.dart';

/// The repair recorded when text around the JSON object was ignored.
const surroundingTextRemoved = 'surrounding_text_removed';

/// The JSON object in a model's whole reply [raw] (#408).
///
/// Tries, in order:
///  1. the reply without a fence around the whole of it (`stripCodeFence`);
///  2. the first balanced `{...}` in the reply that decodes to an object,
///     so prose before or after the object, or a fence followed by prose,
///     is ignored. The scan skips braces inside JSON strings, honours
///     escapes, and gives up after the first [maxStarts] opening braces.
///
/// Adds `surrounding_text_removed` to [repairs] when step 2 was needed.
/// Throws a [FormatException] when no step yields a JSON object (a
/// top-level array or bare value is not one). Never repairs JSON syntax
/// (trailing commas, comments, single quotes).
///
/// Also suits other model replies (story map; check decisions), which do
/// not use it yet. Turn replies (#407) have their own reader,
/// `readTurnReply`, which shares [balancedObjectEnd].
Map<String, dynamic> readReplyObject(
  String raw, {
  Set<String>? repairs,
  int maxStarts = 8,
}) {
  final Object? whole;
  try {
    whole = pyJsonDecode(stripCodeFence(raw));
  } on FormatException {
    final found = _firstObject(raw, maxStarts);
    if (found == null) {
      throw const FormatException('the reply holds no JSON object');
    }
    repairs?.add(surroundingTextRemoved);
    return found;
  }
  if (whole is Map<String, dynamic>) return whole;
  throw const FormatException('the reply is not a JSON object');
}

/// The first balanced `{...}` in [text] that decodes to an object, trying
/// at most [maxStarts] opening braces. A balanced candidate that is not an
/// object is skipped whole, so an object nested inside it is never taken
/// for the reply; an unbalanced one (a cut-off reply) ends the search.
Map<String, dynamic>? _firstObject(String text, int maxStarts) {
  var from = 0;
  for (var tries = 0; tries < maxStarts; tries++) {
    final start = text.indexOf('{', from);
    if (start < 0) return null;
    final end = balancedObjectEnd(text, start);
    if (end == null) return null;
    try {
      final value = pyJsonDecode(text.substring(start, end));
      if (value is Map<String, dynamic>) return value;
    } on FormatException {
      // Not JSON: look after it.
    }
    from = end;
  }
  return null;
}

/// The index just after the `}` that closes the `{` at [start], skipping
/// braces inside JSON strings and honouring escapes. Null when it is never
/// closed. Used by [readReplyObject] and by turn replies (#407).
int? balancedObjectEnd(String text, int start) {
  var depth = 0;
  var inString = false;
  var escaped = false;
  for (var i = start; i < text.length; i++) {
    final char = text[i];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (char == r'\') {
        escaped = true;
      } else if (char == '"') {
        inString = false;
      }
    } else if (char == '"') {
      inString = true;
    } else if (char == '{') {
      depth++;
    } else if (char == '}') {
      depth--;
      if (depth == 0) return i + 1;
    }
  }
  return null;
}
