/// The names in play on a turn: the other NPCs and the places the player
/// knows that the player's action or the last turns name. Campaign facts
/// that refer to one of them are listed first in the turn prompt (#472).
/// The same scan over the windows of the last few turns keeps those facts
/// in the prompt for a few more turns after a name was last said (#473).
/// A lore fact (#474) is matched by its own keywords against the scanned
/// text ([NamesInPlay.namesAny]).
///
/// The backend has no counterpart to this (ADR-009: new engine features are
/// built here), so this has no parity fixtures.
library;

import 'py_text.dart';

/// A character or place whose name can put facts first: its [name] and
/// [aliases], and for a character its [characterId].
class PlayName {
  const PlayName(this.name, {this.aliases = const [], this.characterId});

  final String name;
  final List<String> aliases;
  final String? characterId;
}

final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);
const _articles = {'the', 'a', 'an'};

/// A pattern that finds [name] in a text as whole words, in any case, with
/// any run of spaces or punctuation between its words ("Silver-Gate" and
/// "silver  gate" both find "The Silver Gate"). A leading "the", "a" or
/// "an" is left out unless it is the whole name. Null for a name with no
/// letters or digits.
RegExp? namePattern(String name) {
  final words = [for (final m in _word.allMatches(name)) m[0]!];
  if (words.length > 1 && _articles.contains(words.first.toLowerCase())) {
    words.removeAt(0);
  }
  if (words.isEmpty) return null;
  return RegExp(
    '(?<![\\p{L}\\p{N}])'
    '${words.map(RegExp.escape).join('[^\\p{L}\\p{N}]+')}'
    '(?![\\p{L}\\p{N}])',
    caseSensitive: false,
    unicode: true,
  );
}

/// The names a turn's prompt counts as in play (#472).
class NamesInPlay {
  const NamesInPlay._(
    this.characterIds,
    this._patterns, [
    this._text = '',
    this._namePatterns = const {},
  ]);

  /// Nothing in play: facts are picked by recency alone.
  static const none = NamesInPlay._({}, []);

  /// Those of [candidates] that [text] names, by name or alias. A candidate
  /// found by one of its names puts all of them in play, so a fact may use
  /// another name than the text did. The text is kept for [namesAny], also
  /// when no candidate is found.
  factory NamesInPlay.find(String text, Iterable<PlayName> candidates) {
    if (pyStrip(text).isEmpty) return none;
    final characterIds = <String>{};
    final patterns = <RegExp>[];
    for (final candidate in candidates) {
      final own = [
        for (final name in [candidate.name, ...candidate.aliases])
          if (namePattern(name) case final pattern?) pattern,
      ];
      if (!own.any((pattern) => pattern.hasMatch(text))) continue;
      patterns.addAll(own);
      if (candidate.characterId case final id?) characterIds.add(id);
    }
    return NamesInPlay._(characterIds, patterns, text, <String, RegExp?>{});
  }

  /// All of [names] in play, by ID, name and alias, with no text scanned,
  /// so [namesAny] finds nothing and no lore fact is matched. Used for the
  /// primary NPC, whose hidden facts have a tier of their own (#658).
  factory NamesInPlay.of(Iterable<PlayName> names) {
    final characterIds = <String>{};
    final patterns = <RegExp>[];
    for (final name in names) {
      for (final text in [name.name, ...name.aliases]) {
        if (namePattern(text) case final pattern?) patterns.add(pattern);
      }
      if (name.characterId case final id?) characterIds.add(id);
    }
    return characterIds.isEmpty && patterns.isEmpty
        ? none
        : NamesInPlay._(characterIds, patterns);
  }

  /// The characters in play, by ID.
  final Set<String> characterIds;

  /// Every name and alias of each candidate found.
  final List<RegExp> _patterns;

  /// The text scanned, or '' for [none].
  final String _text;

  /// The [namePattern] of each name [namesAny] was asked about, compiled
  /// once and kept for later calls (#588): one prompt asks about each lore
  /// fact's names several times. Empty, and never written, with no text.
  final Map<String, RegExp?> _namePatterns;

  /// How many names [namesAny] has compiled a pattern for. For tests
  /// (#588).
  int get compiledNameCount => _namePatterns.length;

  /// Whether no candidate was found.
  bool get isEmpty => characterIds.isEmpty && _patterns.isEmpty;

  /// Whether there was text to scan.
  bool get hasText => _text.isNotEmpty;

  /// Whether [text] names something in play.
  bool mentionedIn(String text) => _patterns.any((p) => p.hasMatch(text));

  /// Whether the scanned text names any of [names], as [namePattern] finds
  /// them: whole words, in any case. Used for a lore fact's own entry name
  /// and keywords (#474). Each name's pattern is compiled only once.
  bool namesAny(Iterable<String> names) {
    if (_text.isEmpty) return false;
    for (final name in names) {
      final pattern = _namePatterns.putIfAbsent(name, () => namePattern(name));
      if (pattern?.hasMatch(_text) ?? false) return true;
    }
    return false;
  }
}
