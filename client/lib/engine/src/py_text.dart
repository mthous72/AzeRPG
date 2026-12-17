/// Text helpers that behave exactly as the backend's Python does.
///
/// The engine is a port of `backend/app/engine`, and prompts, limits and
/// validation must come out the same on both sides. Python counts and cuts
/// strings by code point and has its own idea of whitespace, so the engine
/// uses these helpers and never `String.length`, `substring` or `trim` on
/// text that players or models wrote.
library;

/// Whether [rune] is whitespace to Python's `str.strip` and `str.isspace`.
bool isPySpace(int rune) => (rune >= 0x1c && rune <= 0x1f) || isRustSpace(rune);

/// Whether [rune] is whitespace to pydantic's `str_strip_whitespace`, which
/// trims with Rust's `str::trim` (the Unicode `White_Space` property).
bool isRustSpace(int rune) =>
    (rune >= 0x09 && rune <= 0x0d) ||
    rune == 0x20 ||
    rune == 0x85 ||
    rune == 0xa0 ||
    rune == 0x1680 ||
    (rune >= 0x2000 && rune <= 0x200a) ||
    rune == 0x2028 ||
    rune == 0x2029 ||
    rune == 0x202f ||
    rune == 0x205f ||
    rune == 0x3000;

// Every whitespace character is in the Basic Multilingual Plane, so these
// can step through UTF-16 code units: half of a surrogate pair never matches.
String _trim(
  String text,
  bool Function(int) isSpace, {
  bool left = true,
  bool right = true,
}) {
  var start = 0;
  var end = text.length;
  if (left) {
    while (start < end && isSpace(text.codeUnitAt(start))) {
      start++;
    }
  }
  if (right) {
    while (end > start && isSpace(text.codeUnitAt(end - 1))) {
      end--;
    }
  }
  return text.substring(start, end);
}

/// Python's `text.strip()`.
String pyStrip(String text) => _trim(text, isPySpace);

/// Python's `text.lstrip()`.
String pyLstrip(String text) => _trim(text, isPySpace, right: false);

/// Python's `text.rstrip()`.
String pyRstrip(String text) => _trim(text, isPySpace, left: false);

/// What pydantic's `str_strip_whitespace` leaves of [text].
String rustTrim(String text) => _trim(text, isRustSpace);

bool _hasSurrogate(String text) {
  for (var i = 0; i < text.length; i++) {
    if ((text.codeUnitAt(i) & 0xf800) == 0xd800) return true;
  }
  return false;
}

/// Python's `len(text)`: the number of code points.
int pyLen(String text) => _hasSurrogate(text) ? text.runes.length : text.length;

/// Python's `text[start:end]` for `0 <= start <= end`, counted in code
/// points. An [end] past the text is the end of the text, as in Python.
String pySlice(String text, int start, [int? end]) {
  if (!_hasSurrogate(text)) {
    final length = text.length;
    final from = start > length ? length : start;
    final to = end == null || end > length ? length : end;
    return to <= from ? '' : text.substring(from, to);
  }
  final runes = text.runes.toList();
  final from = start > runes.length ? runes.length : start;
  final to = end == null || end > runes.length ? runes.length : end;
  return to <= from ? '' : String.fromCharCodes(runes, from, to);
}

/// One trimmed prompt line of at most [max] Unicode code points.
///
/// Runs of Python whitespace become one ASCII space. If text is shortened,
/// the ASCII ellipsis counts toward [max].
String pyPromptLine(String text, int max) {
  if (max <= 0) return '';
  final buffer = StringBuffer();
  var needsSpace = false;
  for (final rune in text.runes) {
    if (isPySpace(rune)) {
      needsSpace = buffer.isNotEmpty;
    } else {
      if (needsSpace) buffer.write(' ');
      buffer.writeCharCode(rune);
      needsSpace = false;
    }
  }
  final line = buffer.toString();
  if (pyLen(line) <= max) return line;
  if (max <= 3) return '.' * max;
  return '${pyRstrip(pySlice(line, 0, max - 3))}...';
}

bool _isHighSurrogate(int unit) => (unit & 0xfc00) == 0xd800;
bool _isLowSurrogate(int unit) => (unit & 0xfc00) == 0xdc00;

/// [text] cut to at most [max] UTF-16 code units (`String.length`), never
/// between the two halves of a surrogate pair (#529): a cut that would
/// split an emoji steps back one unit and leaves it out. A lone half is
/// unreadable to validation, so a plain `substring` there would make the
/// text fail wherever it is checked next.
///
/// Use it, not `substring(0, max)`, to cut text that players, models or
/// cards wrote. [max] keeps the meaning a limit counted in `String.length`
/// has; [pySlice] is the cut counted in code points, as Python counts.
String cutText(String text, int max) {
  if (text.length <= max) return text;
  if (max <= 0) return '';
  final end =
      _isHighSurrogate(text.codeUnitAt(max - 1)) &&
          _isLowSurrogate(text.codeUnitAt(max))
      ? max - 1
      : max;
  return text.substring(0, end);
}

/// The end of [text], at most [max] UTF-16 code units of it, never
/// starting with the second half of a surrogate pair (#529): [cutText]
/// from the other side.
String cutTextStart(String text, int max) {
  if (text.length <= max) return text;
  if (max <= 0) return '';
  final start = text.length - max;
  return text.substring(
    _isLowSurrogate(text.codeUnitAt(start)) &&
            _isHighSurrogate(text.codeUnitAt(start - 1))
        ? start + 1
        : start,
  );
}

/// Python's `repr(value)` of a float, which is also its `str`.
String pyFloatRepr(double value) {
  if (value.isNaN) return 'nan';
  if (value.isInfinite) return value < 0 ? '-inf' : 'inf';
  final sign = value.isNegative ? '-' : '';
  if (value == 0) return '${sign}0.0';
  // The shortest digits that read back as the same number: "d.ddde+x".
  final parts = value.abs().toStringAsExponential().split('e');
  final digits = parts[0].replaceAll('.', '');
  final exponent = int.parse(parts[1]);
  final point = exponent + 1; // The decimal point comes after this many digits.
  if (point > -4 && point <= 16) {
    if (point <= 0) return '${sign}0.${'0' * -point}$digits';
    if (point >= digits.length) {
      return '$sign$digits${'0' * (point - digits.length)}.0';
    }
    return '$sign${digits.substring(0, point)}.${digits.substring(point)}';
  }
  final mantissa = digits.length == 1
      ? digits
      : '${digits[0]}.${digits.substring(1)}';
  final magnitude = exponent.abs().toString().padLeft(2, '0');
  return '$sign${mantissa}e${exponent < 0 ? '-' : '+'}$magnitude';
}

/// Python's `repr(text)` of a string.
///
/// Python escapes the code points Unicode calls non-printable. This knows
/// the control, format, separator, surrogate, private-use and noncharacter
/// ranges; a code point that Unicode has not assigned is printed as it is,
/// where Python would escape it.
String pyStringRepr(String text) {
  final quote = text.contains("'") && !text.contains('"') ? '"' : "'";
  final out = StringBuffer(quote);
  for (final rune in text.runes) {
    switch (rune) {
      case 0x5c:
        out.write(r'\\');
      case 0x09:
        out.write(r'\t');
      case 0x0a:
        out.write(r'\n');
      case 0x0d:
        out.write(r'\r');
      default:
        if (rune == quote.codeUnitAt(0)) {
          out.write('\\$quote');
        } else if (_isPrintable(rune)) {
          out.writeCharCode(rune);
        } else if (rune <= 0xff) {
          out.write('\\x${rune.toRadixString(16).padLeft(2, '0')}');
        } else if (rune <= 0xffff) {
          out.write('\\u${rune.toRadixString(16).padLeft(4, '0')}');
        } else {
          out.write('\\U${rune.toRadixString(16).padLeft(8, '0')}');
        }
    }
  }
  out.write(quote);
  return out.toString();
}

/// Inclusive ranges of code points above ASCII that Python's `repr` escapes.
const _unprintable = <(int, int)>[
  (0x80, 0xa0), // C1 controls and the no-break space.
  (0xad, 0xad),
  (0x600, 0x605),
  (0x61c, 0x61c),
  (0x6dd, 0x6dd),
  (0x70f, 0x70f),
  (0x890, 0x891),
  (0x8e2, 0x8e2),
  (0x1680, 0x1680),
  (0x180e, 0x180e),
  (0x2000, 0x200f),
  (0x2028, 0x202f),
  (0x205f, 0x2064),
  (0x2066, 0x206f),
  (0x3000, 0x3000),
  (0xd800, 0xf8ff), // Surrogates and private use.
  (0xfdd0, 0xfdef),
  (0xfeff, 0xfeff),
  (0xfff9, 0xfffb),
  (0xfffe, 0xffff),
  (0x110bd, 0x110bd),
  (0x110cd, 0x110cd),
  (0x13430, 0x1343f),
  (0x1bca0, 0x1bca3),
  (0x1d173, 0x1d17a),
  (0xe0001, 0xe0001),
  (0xe0020, 0xe007f),
  (0xf0000, 0x10ffff), // Private-use planes.
];

bool _isPrintable(int rune) {
  if (rune < 0x7f) return rune >= 0x20;
  if (rune == 0x7f) return false;
  // The last two code points of every plane are noncharacters.
  if ((rune & 0xfffe) == 0xfffe) return false;
  for (final (low, high) in _unprintable) {
    if (rune < low) return true;
    if (rune <= high) return false;
  }
  return true;
}

/// Python's `repr` of a `dict[str, float]`, such as `{'fear': 0.5}`.
String pyFloatMapRepr(Map<String, double> map) =>
    '{${map.entries.map((e) => '${pyStringRepr(e.key)}: '
        '${pyFloatRepr(e.value)}').join(', ')}}';

/// Orders text as Python's `sorted` does: by code point.
int pyCompare(String a, String b) {
  final left = a.runes.iterator;
  final right = b.runes.iterator;
  while (true) {
    final hasLeft = left.moveNext();
    final hasRight = right.moveNext();
    if (!hasLeft || !hasRight) return hasLeft ? 1 : (hasRight ? -1 : 0);
    if (left.current != right.current) return left.current - right.current;
  }
}

/// Python's `repr` of a list of strings, such as `['a', 'b']`.
String pyStringListRepr(Iterable<String> items) =>
    '[${items.map(pyStringRepr).join(', ')}]';
