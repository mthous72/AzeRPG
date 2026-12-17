/// Narration as the on-device Kokoro voice (#898) can read it.
///
/// The engine has no spelling-to-sound fallback (espeak-ng is gone, #897):
/// a word that is not in its word list is dropped without a sound. So
/// everything that is not an ordinary word is written out here, before the
/// engine sees it: numbers, dice, times, fractions and game abbreviations.
/// Invented names and possessives are handled later, where the word list is
/// known (`kokoro_lexicon.dart`).
///
/// The engine also splits words only at spaces, and only copes with
/// punctuation that ends a word (`,.;:!?` and the ellipsis). A word with a
/// quote, bracket or dash attached ("Hello, (quietly), door-and) is not in
/// its list and is dropped, so the last step here removes them.
library;

import '../speech_text.dart' show speechSentences;

/// The longest sentence given to the engine in one call, in characters.
const kokoroSentenceChars = 500;

/// [text] as sentences the engine can read: numbers and the like written as
/// words, characters it has no symbol for replaced, then cut between
/// sentences. Blank text gives no sentences.
List<String> prepareKokoroText(String text) =>
    speechSentences(kokoroReadable(text), max: kokoroSentenceChars);

/// [text] with numbers, dice, times, fractions, symbols and game
/// abbreviations written out as words.
String kokoroReadable(String text) {
  var out = text;
  // Apostrophes: the word list uses the plain one.
  out = out.replaceAll('’', "'").replaceAll('‘', "'");
  // A plural possessive ("the elves' camp") sounds like the plural.
  out = out.replaceAllMapped(
    RegExp(r"(?<=[A-Za-z]s)'(?![A-Za-z0-9])"),
    (_) => '',
  );
  // Dashes: the engine has the long one only.
  out = out.replaceAll('–', '—').replaceAll('‒', '—').replaceAll('−', '-');

  // Before the numbers are written out: "#4" is "number four".
  out = out.replaceAllMapped(RegExp(r'#(?=\d)'), (_) => 'number ');
  out = _dice(out);
  out = _times(out);
  out = _money(out);
  out = _fractionsAndRanges(out);
  out = _ordinals(out);
  out = _percent(out);
  // "Mod12" is two words: the engine would drop it whole.
  out = out.replaceAllMapped(
    RegExp(r'(?<=[A-Za-z])(?=\d)|(?<=\d)(?=[A-Za-z])'),
    (_) => ' ',
  );
  out = _numbers(out);
  out = _symbols(out);
  out = _abbreviations(out);
  // A hyphen between letters separates two words; the engine has no hyphen.
  out = out.replaceAllMapped(RegExp(r'(?<=[A-Za-z])-(?=[A-Za-z])'), (_) => ' ');
  return _forTheEngine(out);
}

/// Text with only what the engine can say: words split by spaces, and
/// punctuation only at the end of a word. See the library comment.
String _forTheEngine(String text) {
  var out = text
      // Dialogue quotes carry no sound, and a word with one attached is lost.
      .replaceAll(RegExp('["\u201C\u201D]'), '')
      // A dash or a bracket is a pause: a comma.
      .replaceAll(RegExp(r'[ \t]*\u2014[ \t]*'), ', ')
      .replaceAll(RegExp(r'[ \t]*[()][ \t]*'), ', ')
      // An apostrophe that is not inside a word was a single quote mark.
      .replaceAll(RegExp(r"(?<![A-Za-z])'|'(?![A-Za-z])"), '')
      // Anything else the engine has no symbol for.
      .replaceAll(RegExp("[^A-Za-z\u00C0-\u024F0-9'\\s,.;:!?\u2026]"), ' ');
  // Tidy the commas that came from the above.
  return out
      .replaceAll(RegExp(r'[ \t]+,'), ',')
      .replaceAll(RegExp(r',(?:[ \t]*,)+'), ',')
      .replaceAll(RegExp(r',[ \t]*(?=[.!?;:\u2026])'), '')
      .replaceAll(RegExp(r'^[ \t,]+', multiLine: true), '')
      .replaceAll(RegExp(r'[ \t]+$', multiLine: true), '')
      .replaceAll(RegExp(r'[ \t]{2,}'), ' ');
}

// -- Dice ------------------------------------------------------------------

/// `d20`, `2d6`, `2d6+3`, `1d8 - 1`.
String _dice(String text) => text.replaceAllMapped(
  RegExp(r'\b(\d{0,2})[dD](\d{1,3})(?:[ \t]*([+\-])[ \t]*(\d{1,3}))?\b'),
  (m) {
    final count = m[1]!.isEmpty ? '' : '${numberWords(int.parse(m[1]!))} ';
    var spoken = '${count}d ${numberWords(int.parse(m[2]!))}';
    if (m[3] != null) {
      spoken +=
          ' ${m[3] == '+' ? 'plus' : 'minus'} ${numberWords(int.parse(m[4]!))}';
    }
    return spoken;
  },
);

// -- Times -----------------------------------------------------------------

/// `3:15 pm`, `12:00`, `9:05 a.m.`
String _times(String text) => text.replaceAllMapped(
  RegExp(r'\b(\d{1,2}):(\d{2})(?:[ \t]*([AaPp])\.?[Mm]\b)?(?!\d)'),
  (m) {
    final hour = int.parse(m[1]!);
    final minute = int.parse(m[2]!);
    if (hour > 24 || minute > 59) return m[0]!;
    final parts = [numberWords(hour)];
    if (minute == 0) {
      if (m[3] == null) parts.add("o'clock");
    } else if (minute < 10) {
      parts.addAll(['oh', numberWords(minute)]);
    } else {
      parts.add(numberWords(minute));
    }
    if (m[3] != null) parts.add('${m[3]!.toLowerCase()} m');
    return parts.join(' ');
  },
);

// -- Money -----------------------------------------------------------------

String _money(String text) => text.replaceAllMapped(
  RegExp(r'[$£€](\d{1,3}(?:,\d{3})*|\d+)(?:\.(\d{1,2}))?'),
  (m) {
    final unit = switch (m[0]![0]) {
      r'$' => 'dollars',
      '£' => 'pounds',
      _ => 'euros',
    };
    final whole = int.parse(m[1]!.replaceAll(',', ''));
    final cents = m[2];
    return cents == null
        ? '${numberWords(whole)} $unit'
        : '${numberWords(whole)} $unit and ${numberWords(int.parse(cents.padRight(2, '0')))} cents';
  },
);

// -- Fractions, ranges -------------------------------------------------------

String _fractionsAndRanges(String text) {
  // 12/20 -> "12 out of 20"; read as numbers later.
  var out = text.replaceAllMapped(
    RegExp(r'\b(\d+)/(\d+)\b'),
    (m) => '${m[1]} out of ${m[2]}',
  );
  // 5-10 -> "5 to 10".
  out = out.replaceAllMapped(
    RegExp(r'\b(\d+)[—\-](\d+)\b'),
    (m) => '${m[1]} to ${m[2]}',
  );
  // A minus sign before a number: "-5".
  out = out.replaceAllMapped(RegExp(r'(?<![\w)])-(?=\d)'), (_) => 'minus ');
  return out;
}

// -- Ordinals ----------------------------------------------------------------

String _ordinals(String text) => text.replaceAllMapped(
  RegExp(r'\b(\d{1,9})(st|nd|rd|th)\b', caseSensitive: false),
  (m) => ordinalWords(int.parse(m[1]!)),
);

// -- Percent -----------------------------------------------------------------

String _percent(String text) =>
    text.replaceAllMapped(RegExp(r'(\d)[ \t]*%'), (m) => '${m[1]} percent');

// -- Plain numbers ----------------------------------------------------------

String _numbers(String text) {
  // 1,500 -> 1500
  var out = text.replaceAllMapped(
    RegExp(r'\b\d{1,3}(?:,\d{3})+\b'),
    (m) => m[0]!.replaceAll(',', ''),
  );
  // 3.5 -> "three point five"
  out = out.replaceAllMapped(RegExp(r'\b(\d+)\.(\d+)\b'), (m) {
    final digits = m[2]!.split('').map((d) => numberWords(int.parse(d)));
    return '${_wholeNumber(m[1]!)} point ${digits.join(' ')}';
  });
  return out.replaceAllMapped(RegExp(r'\b\d+\b'), (m) => _wholeNumber(m[0]!));
}

String _wholeNumber(String digits) {
  if (digits.length > 9) {
    // Too long to say as one number: digit by digit.
    return digits.split('').map((d) => numberWords(int.parse(d))).join(' ');
  }
  final n = int.parse(digits);
  // A leading zero ("007") is spoken digit by digit.
  if (digits.length > 1 && digits.startsWith('0')) {
    return digits.split('').map((d) => numberWords(int.parse(d))).join(' ');
  }
  // Years: 1100 to 1999 and 2010 to 2099 are read in pairs.
  if (digits.length == 4 &&
      ((n >= 1100 && n <= 1999) || (n >= 2010 && n <= 2099))) {
    final high = n ~/ 100;
    final low = n % 100;
    if (low == 0) return '${numberWords(high)} hundred';
    if (low < 10) return '${numberWords(high)} oh ${numberWords(low)}';
    return '${numberWords(high)} ${numberWords(low)}';
  }
  return numberWords(n);
}

const _ones = [
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];

const _tens = [
  '',
  '',
  'twenty',
  'thirty',
  'forty',
  'fifty',
  'sixty',
  'seventy',
  'eighty',
  'ninety',
];

/// [n] (0 to 999,999,999,999) in words: "one hundred twenty-three".
String numberWords(int n) {
  if (n < 0) return 'minus ${numberWords(-n)}';
  if (n < 20) return _ones[n];
  if (n < 100) {
    final unit = n % 10;
    return unit == 0 ? _tens[n ~/ 10] : '${_tens[n ~/ 10]}-${_ones[unit]}';
  }
  if (n < 1000) {
    final rest = n % 100;
    final head = '${_ones[n ~/ 100]} hundred';
    return rest == 0 ? head : '$head ${numberWords(rest)}';
  }
  for (final (size, name) in const [
    (1000000000, 'billion'),
    (1000000, 'million'),
    (1000, 'thousand'),
  ]) {
    if (n >= size) {
      final rest = n % size;
      final head = '${numberWords(n ~/ size)} $name';
      return rest == 0 ? head : '$head ${numberWords(rest)}';
    }
  }
  return _ones[n];
}

/// [n] as an ordinal in words: 1 "first", 22 "twenty-second".
String ordinalWords(int n) {
  final words = numberWords(n);
  const irregular = {
    'one': 'first',
    'two': 'second',
    'three': 'third',
    'five': 'fifth',
    'eight': 'eighth',
    'nine': 'ninth',
    'twelve': 'twelfth',
  };
  final match = RegExp(r'([a-z]+)$').firstMatch(words)!;
  final last = match[1]!;
  String ordinal;
  if (irregular.containsKey(last)) {
    ordinal = irregular[last]!;
  } else if (last.endsWith('y')) {
    ordinal = '${last.substring(0, last.length - 1)}ieth';
  } else {
    ordinal = '${last}th';
  }
  return words.substring(0, match.start) + ordinal;
}

// -- Symbols ---------------------------------------------------------------

String _symbols(String text) {
  var out = text
      .replaceAll('&', ' and ')
      .replaceAllMapped(RegExp(r'(?<=\w)[ \t]*\+[ \t]*(?=\w)'), (_) => ' plus ')
      .replaceAll('=', ' equals ')
      .replaceAll('*', '')
      .replaceAll('~', '')
      .replaceAll('^', '')
      .replaceAll('_', ' ')
      .replaceAll('/', ' ')
      .replaceAll('\\', ' ');
  // Square and curly brackets, and the guillemets, read as parentheses and
  // quotes, which the engine has symbols for.
  out = out
      .replaceAll(RegExp(r'[\[{]'), '(')
      .replaceAll(RegExp(r'[\]}]'), ')')
      .replaceAll('«', '“')
      .replaceAll('»', '”');
  return out;
}

// -- Abbreviations -----------------------------------------------------------

/// Game abbreviations and what they are read as. Capitals only.
const _gameWords = {
  'HP': 'hit points',
  'AC': 'armor class',
  'XP': 'experience points',
  'GP': 'gold pieces',
  'SP': 'silver pieces',
  'CP': 'copper pieces',
  'STR': 'strength',
  'DEX': 'dexterity',
  'CON': 'constitution',
  'INT': 'intelligence',
  'WIS': 'wisdom',
  'CHA': 'charisma',
  'AoE': 'area of effect',
  'DPS': 'D P S',
  'DC': 'D C',
  'GM': 'G M',
  'DM': 'D M',
  'PC': 'P C',
  'PCs': 'P Cs',
  'NPC': 'N P C',
  'NPCs': 'N P Cs',
};

String _abbreviations(String text) {
  var out = text.replaceAllMapped(RegExp(r'\b(?:AoE|[A-Z]{2,5}s?)\b'), (m) {
    final word = m[0]!;
    final known = _gameWords[word];
    if (known != null) return known;
    // A shouted word ("STOP!") stays a word. A run of capitals with no
    // vowel ("TNT", "FBI") is spelled out.
    final letters = word.endsWith('s')
        ? word.substring(0, word.length - 1)
        : word;
    if (RegExp(r'[AEIOUY]').hasMatch(letters)) return word;
    final suffix = word.endsWith('s') ? 's' : '';
    return letters.split('').join(' ') + suffix;
  });
  // "Mr." and friends already end a sentence correctly in speechSentences.
  out = out.replaceAll(
    RegExp(r'\be\.g\.', caseSensitive: false),
    'for example',
  );
  out = out.replaceAll(RegExp(r'\bi\.e\.', caseSensitive: false), 'that is');
  return out;
}
