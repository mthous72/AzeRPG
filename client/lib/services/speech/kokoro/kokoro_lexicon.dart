/// Which words the Kokoro engine knows, and what to tell it about the rest
/// (#898).
///
/// The engine reads two word lists (`lexicon-us-en.txt`,
/// `lexicon-gb-en.txt`), one `word phoneme phoneme ...` per line, and drops
/// any word that is in neither. [KokoroLexicon] holds only a 64-bit hash of
/// each word (about 3 MB for 370,000 words) so the check is cheap, and
/// [kokoroEntriesFor] writes the missing entries for a third list the
/// engine is also given.
library;

import 'dart:typed_data';

import 'letter_to_sound.dart';

/// The words in [text], lower case, as the engine splits them: letters with
/// inner apostrophes ("don't", "dragon's").
Iterable<String> kokoroWordsIn(String text) =>
    _word.allMatches(text).map((match) => match[0]!.toLowerCase());

final _word = RegExp("[A-Za-zÀ-ɏ]+(?:'[A-Za-zÀ-ɏ]+)*");

int _hash(String word) {
  // FNV-1a, 64 bits. Dart's int arithmetic wraps at 64 bits.
  var h = 0xcbf29ce484222325;
  for (final unit in word.codeUnits) {
    h = (h ^ unit) * 0x100000001b3;
  }
  return h;
}

/// A set of known words, by hash.
class KokoroLexicon {
  KokoroLexicon._(this._sorted);

  /// Reads the words from the text of word lists ("word sounds..." lines).
  factory KokoroLexicon.fromTexts(Iterable<String> texts) {
    final hashes = <int>[];
    for (final text in texts) {
      var start = 0;
      while (start < text.length) {
        var end = text.indexOf('\n', start);
        if (end < 0) end = text.length;
        final space = text.indexOf(' ', start);
        final wordEnd = space < 0 || space > end ? end : space;
        if (wordEnd > start) {
          hashes.add(_hash(text.substring(start, wordEnd).toLowerCase()));
        }
        start = end + 1;
      }
    }
    final sorted = Int64List.fromList(hashes)..sort();
    return KokoroLexicon._(sorted);
  }

  final Int64List _sorted;

  /// Words added since, which the files do not hold yet.
  final _added = <int>{};

  int get length => _sorted.length + _added.length;

  bool contains(String word) {
    final h = _hash(word.toLowerCase());
    if (_added.contains(h)) return true;
    var low = 0;
    var high = _sorted.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final value = _sorted[mid];
      if (value == h) return true;
      if (value < h) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return false;
  }

  void add(String word) => _added.add(_hash(word.toLowerCase()));
}

/// The sounds of [words] from the word lists' [texts], for words that are in
/// them. One scan of each text.
Map<String, String> kokoroSoundsOf(Set<String> words, Iterable<String> texts) {
  final found = <String, String>{};
  if (words.isEmpty) return found;
  for (final text in texts) {
    var start = 0;
    while (start < text.length) {
      var end = text.indexOf('\n', start);
      if (end < 0) end = text.length;
      final space = text.indexOf(' ', start);
      if (space > start && space < end) {
        final word = text.substring(start, space).toLowerCase();
        if (words.contains(word) && !found.containsKey(word)) {
          found[word] = text.substring(space + 1, end).trim();
        }
      }
      start = end + 1;
    }
  }
  return found;
}

/// Word list lines (`word sounds`) for the words in [tokens] that
/// [lexicon] lacks, or an empty list when it has them all.
///
/// - A possessive ("dragon's", "Eldrinwyn's") is its base word's sounds
///   plus an "s" or "z": the engine's lists hold almost none. The base
///   word's real sounds are used when the lists have it ([listTexts], read
///   only when needed), otherwise [pronounce] is.
/// - Any other word is [pronounce]d.
///
/// A word with no usable letters gets no line (the engine drops it).
List<String> kokoroEntriesFor(
  Iterable<String> tokens,
  KokoroLexicon lexicon,
  Iterable<String> Function() listTexts,
) {
  final missing = <String>{
    for (final token in tokens)
      if (!lexicon.contains(token)) token,
  };
  if (missing.isEmpty) return const [];
  final bases = <String>{
    for (final token in missing)
      if (token.endsWith("'s")) token.substring(0, token.length - 2),
  }..removeWhere((base) => !lexicon.contains(base));
  final known = bases.isEmpty
      ? const <String, String>{}
      : kokoroSoundsOf(bases, listTexts());

  final lines = <String>[];
  for (final token in missing) {
    String? sounds;
    if (token.endsWith("'s")) {
      final base = token.substring(0, token.length - 2);
      final baseSounds = known[base] ?? pronounce(base);
      if (baseSounds != null) sounds = possessive(baseSounds);
    } else {
      sounds = pronounce(token.replaceAll("'", ''));
    }
    if (sounds != null) lines.add('$token $sounds');
  }
  return lines;
}
