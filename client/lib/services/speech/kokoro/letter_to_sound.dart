/// A guess at how an unknown English word sounds (#898).
///
/// The on-device Kokoro engine speaks only words in its word list. An
/// invented name ("Thrandor") is not in it, so [pronounce] writes one as
/// the engine's phoneme symbols, by context rules in the style of the
/// classic letter-to-sound rule sets: each rule is `left | letters | right
/// | sounds`, tried in order at each position, first match wins. The rules
/// are this project's own (the NRL set was not used: its licence status is
/// unconfirmed).
///
/// The result is understandable, not perfect: it is a fallback for names
/// and made-up words, never used for a word the engine already knows.
library;

/// The symbols the engine's `tokens.txt` accepts, for the sounds this file
/// writes. `test/kokoro_letter_to_sound_test.dart` checks every rule's output
/// against the real token list.
const kokoroVowelSounds = {
  'ɑ',
  'æ',
  'ɔ',
  'ɛ',
  'ɪ',
  'ʊ',
  'ʌ',
  'ə',
  'i',
  'u',
  'A',
  'I',
  'O',
  'W',
  'Y',
  'ɚ',
  'ɜ',
};

/// Pronunciation of [word] (letters only; case is ignored) as space
/// separated phoneme symbols with a primary stress mark, or null when the
/// word has no letters this file knows.
String? pronounce(String word) {
  final letters = _clean(word);
  if (letters.isEmpty) return null;
  final sounds = <String>[];
  var at = 0;
  while (at < letters.length) {
    final rule = _match(letters, at);
    if (rule == null) {
      // No rule for this letter: leave it out.
      at++;
      continue;
    }
    sounds.addAll(rule.sounds);
    at += rule.letters.length;
  }
  if (sounds.isEmpty) return null;
  final firstVowel = sounds.indexWhere(kokoroVowelSounds.contains);
  if (firstVowel >= 0) sounds.insert(firstVowel, 'ˈ');
  return sounds.join(' ');
}

/// Pronunciation of the possessive "[base]'s" given the pronunciation
/// [baseSounds] of the base word, or null when [baseSounds] is blank.
String? possessive(String baseSounds) {
  final sounds = baseSounds.trim().split(RegExp(r'\s+'));
  if (sounds.isEmpty || sounds.first.isEmpty) return null;
  final last = sounds.last;
  const sibilant = {'s', 'z', 'ʃ', 'ʒ', 'ʧ', 'ʤ'};
  const voiceless = {'p', 't', 'k', 'f', 'θ'};
  if (sibilant.contains(last)) return '${sounds.join(' ')} ᵻ z';
  if (voiceless.contains(last)) return '${sounds.join(' ')} s';
  return '${sounds.join(' ')} z';
}

String _clean(String word) {
  final buffer = StringBuffer();
  for (final rune in word.toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    if (ch.codeUnitAt(0) >= 0x61 && ch.codeUnitAt(0) <= 0x7a) {
      buffer.write(ch);
    } else if (_accents.containsKey(ch)) {
      buffer.write(_accents[ch]);
    }
  }
  // Doubled consonants are one sound ("tt" is "t"); vowels keep both.
  return buffer.toString().replaceAllMapped(
    RegExp(r'([bcdfgjklmnpqrstvwxz])\1+'),
    (m) => m[1]!,
  );
}

const _accents = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ä': 'a',
  'å': 'a',
  'æ': 'ae',
  'ç': 'c',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ñ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'ö': 'o',
  'ø': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ß': 'ss',
};

class _Rule {
  _Rule(this.left, this.letters, this.right, this.sounds);

  final RegExp left;
  final String letters;
  final RegExp right;
  final List<String> sounds;
}

/// Context symbols in a rule's left and right parts:
/// `#` one or more vowels, `:` zero or more consonants, `^` one consonant,
/// `+` a front vowel (e, i, y), `.` a voiced consonant, `%` a suffix
/// (e, es, ed, er, ely, ing), `<` the start and `>` the end of the word.
String _context(String pattern) {
  final out = StringBuffer();
  for (final ch in pattern.split('')) {
    out.write(switch (ch) {
      '#' => '[aeiouy]+',
      ':' => '[bcdfghjklmnpqrstvwxz]*',
      '^' => '[bcdfghjklmnpqrstvwxz]',
      '+' => '[eiy]',
      '.' => '[bdgjlmnrvwz]',
      '%' => '(?:e|es|ed|er|ely|ing)',
      '<' => '^',
      '>' => r'$',
      _ => ch,
    });
  }
  return out.toString();
}

_Rule _rule(String line) {
  final parts = line.split('|');
  assert(parts.length == 4, 'bad rule: $line');
  return _Rule(
    RegExp('(?:${_context(parts[0])})\$'),
    parts[1],
    RegExp('^(?:${_context(parts[2])})'),
    parts[3].isEmpty ? const [] : parts[3].split(' '),
  );
}

/// Rules by the first letter of the letters they match. Within a letter the
/// longer matches come first.
final Map<String, List<_Rule>> _rules = () {
  final byLetter = <String, List<_Rule>>{};
  for (final line in _ruleLines) {
    final rule = _rule(line);
    byLetter.putIfAbsent(rule.letters[0], () => []).add(rule);
  }
  return byLetter;
}();

_Rule? _match(String word, int at) {
  final candidates = _rules[word[at]];
  if (candidates == null) return null;
  for (final rule in candidates) {
    if (!word.startsWith(rule.letters, at)) continue;
    if (!rule.left.hasMatch(word.substring(0, at))) continue;
    if (!rule.right.hasMatch(word.substring(at + rule.letters.length))) {
      continue;
    }
    return rule;
  }
  return null;
}

/// `left|letters|right|sounds`. The sounds are the engine's symbols:
/// A is the vowel of "day", I of "my", O of "go", W of "now", Y of "boy".
const _ruleLines = [
  // a
  '<|a|>|ə',
  '|a|^e>|A',
  '|a|^es>|A',
  '|a|^ed>|A',
  '|ae||A',
  '|ai|>|A',
  '|ai||A',
  '|ay||A',
  '|aw||ɔ',
  '|au||ɔ',
  '|ar||ɑ ɹ',
  '<|al|^|ɔ l',
  '|a||æ',
  // b
  'm|b|>|',
  '|b||b',
  // c
  '|ch||ʧ',
  '|ck||k',
  '|c|+|s',
  '|c||k',
  // d
  '|dg|+|ʤ',
  '|d||d',
  // e
  '<^|e|>|i',
  '<th|e|>|ə',
  '^|e|>|',
  '#:|e|>|',
  '|ee||i',
  '|ea||i',
  '|ei||A',
  '|ew||u',
  '|eu||u',
  '|er|>|ɚ',
  '|er||ɛ ɹ',
  '|e||ɛ',
  // f
  '|f||f',
  // g
  '<|gn||n',
  '|gh||ɡ',
  '|g|+|ʤ',
  '|g||ɡ',
  // h
  '|h||h',
  // i
  '|i|^e>|I',
  '|igh||I',
  '|ie|>|I',
  '|ie||i',
  '|ir||ɜ ɹ',
  '<|i|>|I',
  '|i||ɪ',
  // j
  '|j||ʤ',
  // k
  '<|kn||n',
  '|k||k',
  // l
  '|l||l',
  // m
  '|m||m',
  // n
  '|ng||ŋ',
  '|n||n',
  // o
  '|o|^e>|O',
  '|oo||u',
  '|ou||W',
  '|ow|>|O',
  '|ow||W',
  '|oi||Y',
  '|oy||Y',
  '|oa||O',
  '|or||ɔ ɹ',
  '<^|o|>|O',
  '|o|>|O',
  '|o||ɑ',
  // p
  '|ph||f',
  '|p||p',
  // q
  '|qu||k w',
  '|q||k',
  // r
  '|r||ɹ',
  // s
  '|sh||ʃ',
  '.|s|>|z',
  '|s||s',
  // t
  '|tch||ʧ',
  '|tion||ʃ ə n',
  '|th||θ',
  '|t||t',
  // u
  '|u|^e>|u',
  '|ue|>|u',
  '|ur||ɜ ɹ',
  '|u||ʌ',
  // v
  '|v||v',
  // w
  '<|wr||ɹ',
  '|wh||w',
  '|w||w',
  // x
  '<|x||z',
  '|x||k s',
  // y
  '<|y|#|j',
  '<^|y|>|I',
  '^|y|>|i',
  '|y||ɪ',
  // z
  '|z||z',
];
