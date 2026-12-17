/// Python's `json.loads(text, strict=False)`.
///
/// The backend reads a model's reply with it, and it accepts things
/// `dart:convert` does not: `NaN` and `Infinity`, raw control characters
/// inside strings, and half of a surrogate pair. A reply must be read the
/// same way on the device, so the engine uses this parser for model output.
///
/// It differs from Python in two places. A whole number too large for a
/// Dart `int` is read as a double. Nesting deeper than [maxDepth] is an
/// error; Python's limit depends on its recursion limit.
library;

/// How deep arrays and objects may nest.
const maxDepth = 500;

/// A whole number with more digits than this is an error, as in Python.
const _maxIntDigits = 4300;

/// Decodes [text] as Python would. Throws a [FormatException] where Python
/// raises `ValueError` or `RecursionError`.
Object? pyJsonDecode(String text) {
  final parser = _Parser(text);
  parser.skipSpace();
  final value = parser.value(0);
  parser.skipSpace();
  if (parser.at < text.length) throw parser.error('Extra data');
  return value;
}

class _Parser {
  _Parser(this.text);

  final String text;
  int at = 0;

  FormatException error(String message) => FormatException(message, text, at);

  void skipSpace() {
    while (at < text.length) {
      final unit = text.codeUnitAt(at);
      if (unit != 0x20 && unit != 0x09 && unit != 0x0a && unit != 0x0d) return;
      at++;
    }
  }

  bool _takes(String word) {
    if (!text.startsWith(word, at)) return false;
    at += word.length;
    return true;
  }

  Object? value(int depth) {
    if (at >= text.length) throw error('Expecting value');
    switch (text.codeUnitAt(at)) {
      case 0x22: // "
        at++;
        return string();
      case 0x7b: // {
        if (depth >= maxDepth) throw error('Nested too deeply');
        at++;
        return object(depth + 1);
      case 0x5b: // [
        if (depth >= maxDepth) throw error('Nested too deeply');
        at++;
        return array(depth + 1);
    }
    if (_takes('null')) return null;
    if (_takes('true')) return true;
    if (_takes('false')) return false;
    if (_takes('NaN')) return double.nan;
    if (_takes('Infinity')) return double.infinity;
    if (_takes('-Infinity')) return double.negativeInfinity;
    return number();
  }

  static final _number = RegExp(
    r'-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][-+]?[0-9]+)?',
  );

  Object number() {
    final match = _number.matchAsPrefix(text, at);
    if (match == null) throw error('Expecting value');
    at = match.end;
    final source = match[0]!;
    if (match[2] != null || match[3] != null) return double.parse(source);
    if (match[1]!.length > _maxIntDigits) throw error('Number too long');
    return int.tryParse(source) ?? double.parse(source);
  }

  Map<String, dynamic> object(int depth) {
    final result = <String, dynamic>{};
    skipSpace();
    if (_takes('}')) return result;
    while (true) {
      if (!_takes('"')) {
        throw error('Expecting property name enclosed in double quotes');
      }
      final key = string();
      skipSpace();
      if (!_takes(':')) throw error("Expecting ':' delimiter");
      skipSpace();
      result[key] = value(depth);
      skipSpace();
      if (_takes('}')) return result;
      if (!_takes(',')) throw error("Expecting ',' delimiter");
      skipSpace();
    }
  }

  List<dynamic> array(int depth) {
    final result = <dynamic>[];
    skipSpace();
    if (_takes(']')) return result;
    while (true) {
      skipSpace();
      result.add(value(depth));
      skipSpace();
      if (_takes(']')) return result;
      if (!_takes(',')) throw error("Expecting ',' delimiter");
    }
  }

  int _hex4() {
    if (at + 4 > text.length) throw error('Invalid \\uXXXX escape');
    var code = 0;
    for (var i = 0; i < 4; i++) {
      final unit = text.codeUnitAt(at + i);
      final int digit;
      if (unit >= 0x30 && unit <= 0x39) {
        digit = unit - 0x30;
      } else if (unit >= 0x41 && unit <= 0x46) {
        digit = unit - 0x37;
      } else if (unit >= 0x61 && unit <= 0x66) {
        digit = unit - 0x57;
      } else {
        throw error('Invalid \\uXXXX escape');
      }
      code = code * 16 + digit;
    }
    at += 4;
    return code;
  }

  /// The string whose opening quote was just read. A surrogate escape is
  /// kept as the code unit it names, so a high and a low one side by side
  /// make one character, as in Python.
  String string() {
    final out = StringBuffer();
    var start = at;
    while (true) {
      if (at >= text.length) throw error('Unterminated string');
      final unit = text.codeUnitAt(at);
      if (unit == 0x22) {
        out.write(text.substring(start, at));
        at++;
        return out.toString();
      }
      if (unit != 0x5c) {
        at++;
        continue;
      }
      out.write(text.substring(start, at));
      at++;
      if (at >= text.length) throw error('Unterminated string');
      final escape = text.codeUnitAt(at++);
      switch (escape) {
        case 0x22:
          out.writeCharCode(0x22);
        case 0x5c:
          out.writeCharCode(0x5c);
        case 0x2f:
          out.writeCharCode(0x2f);
        case 0x62:
          out.writeCharCode(0x08);
        case 0x66:
          out.writeCharCode(0x0c);
        case 0x6e:
          out.writeCharCode(0x0a);
        case 0x72:
          out.writeCharCode(0x0d);
        case 0x74:
          out.writeCharCode(0x09);
        case 0x75:
          out.write(String.fromCharCodes([_hex4()]));
        default:
          at--;
          throw error('Invalid \\escape');
      }
      start = at;
    }
  }
}
