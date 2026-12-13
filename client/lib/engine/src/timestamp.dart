/// Timestamps as the backend reads and writes them.
///
/// The engine keeps every timestamp as text in one form, UTC with a `Z`:
/// `2026-12-09T10:00:00Z`, or `2026-12-09T10:00:00.250000Z` when there is
/// a fraction of a second. [normalizeTimestamp] accepts what the backend's
/// models accept and returns that form.
///
/// Seconds and microseconds are kept apart, so nothing here needs a whole
/// number beyond what JavaScript holds exactly.
library;

/// A value that is not a timestamp. [type] is the backend's error type.
class TimestampError implements Exception {
  const TimestampError(this.type);

  final String type;

  @override
  String toString() => 'TimestampError($type)';
}

const _typeError = TimestampError('datetime_type');
const _parseError = TimestampError('datetime_parsing');

const _secondsPerDay = 86400;

/// 0001-01-01T00:00:00Z and 9999-12-31T23:59:59Z, in seconds since 1970.
const _firstSecond = -62135596800;
const _lastSecond = 253402300799;

/// A number larger than this is read as milliseconds, not seconds.
const _millisecondsAbove = 20000000000;

int _floorDiv(int a, int b) => (a - a % b) ~/ b;

/// Days since 1970-01-01 of a date in the Gregorian calendar.
int _daysFromCivil(int year, int month, int day) {
  final y = month <= 2 ? year - 1 : year;
  final era = _floorDiv(y, 400);
  final yearOfEra = y - era * 400;
  final dayOfYear = (153 * (month + (month > 2 ? -3 : 9)) + 2) ~/ 5 + day - 1;
  final dayOfEra =
      yearOfEra * 365 + yearOfEra ~/ 4 - yearOfEra ~/ 100 + dayOfYear;
  return era * 146097 + dayOfEra - 719468;
}

(int, int, int) _civilFromDays(int days) {
  final z = days + 719468;
  final era = _floorDiv(z, 146097);
  final dayOfEra = z - era * 146097;
  final yearOfEra =
      (dayOfEra - dayOfEra ~/ 1460 + dayOfEra ~/ 36524 - dayOfEra ~/ 146096) ~/
          365;
  final dayOfYear =
      dayOfEra - (365 * yearOfEra + yearOfEra ~/ 4 - yearOfEra ~/ 100);
  final shifted = (5 * dayOfYear + 2) ~/ 153;
  final day = dayOfYear - (153 * shifted + 2) ~/ 5 + 1;
  final month = shifted < 10 ? shifted + 3 : shifted - 9;
  final year = yearOfEra + era * 400 + (month <= 2 ? 1 : 0);
  return (year, month, day);
}

int _daysInMonth(int year, int month) {
  const days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  final leap = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
  return month == 2 && leap ? 29 : days[month - 1];
}

String _pad(int value, int width) => value.toString().padLeft(width, '0');

String _format(int seconds, int microseconds) {
  if (seconds < _firstSecond || seconds > _lastSecond) throw _parseError;
  final (year, month, day) = _civilFromDays(_floorDiv(seconds, _secondsPerDay));
  final inDay = seconds % _secondsPerDay;
  final fraction = microseconds == 0 ? '' : '.${_pad(microseconds, 6)}';
  return '${_pad(year, 4)}-${_pad(month, 2)}-${_pad(day, 2)}'
      'T${_pad(inDay ~/ 3600, 2)}:${_pad(inDay % 3600 ~/ 60, 2)}'
      ':${_pad(inDay % 60, 2)}${fraction}Z';
}

/// [time] in the engine's form. [time] is read as an instant, so a local
/// time is converted to UTC.
String formatTimestamp(DateTime time) {
  final utc = time.toUtc();
  final seconds =
      _daysFromCivil(utc.year, utc.month, utc.day) * _secondsPerDay +
          utc.hour * 3600 +
          utc.minute * 60 +
          utc.second;
  return _format(seconds, utc.millisecond * 1000 + utc.microsecond);
}

final _dateTime = RegExp(r'^(\d{4})-(\d{2})-(\d{2})'
    r'(?:[Tt _](\d{2}):(\d{2})(?::(\d{2})(?:[.,](\d+))?)?'
    r'(?:([Zz])|([+\-\u2212])(\d{2}):?(\d{2}))?)?$');
final _wholeNumber = RegExp(r'^[+-]?\d+$');
// A number with a point, and perhaps an exponent: `1.5`, `.5`, `2.e3`.
final _decimalNumber = RegExp(r'^([+-]?)(\d*)\.(\d*)((?:[eE][+-]?\d+)?)$');

String _fromText(String text) {
  final match = _dateTime.firstMatch(text);
  if (match == null) {
    if (_wholeNumber.hasMatch(text)) {
      final number = int.tryParse(text);
      if (number == null) throw _parseError;
      return _fromNumber(number, 0);
    }
    final decimal = _decimalNumber.firstMatch(text);
    if (decimal != null && '${decimal[2]}${decimal[3]}'.isNotEmpty) {
      final digits = '${decimal[2]}.${decimal[3]}0${decimal[4]}';
      final number = double.parse('0$digits');
      return _fromDouble(decimal[1] == '-' ? -number : number, fromText: true);
    }
    throw _parseError;
  }
  int part(int group) => int.parse(match[group]!);
  final year = part(1);
  final month = part(2);
  final day = part(3);
  if (year < 1 || month < 1 || month > 12) throw _parseError;
  if (day < 1 || day > _daysInMonth(year, month)) throw _parseError;
  var seconds = _daysFromCivil(year, month, day) * _secondsPerDay;
  var microseconds = 0;
  if (match[4] != null) {
    final hour = part(4);
    final minute = part(5);
    final second = match[6] == null ? 0 : part(6);
    if (hour > 23 || minute > 59 || second > 59) throw _parseError;
    seconds += hour * 3600 + minute * 60 + second;
    final fraction = match[7];
    if (fraction != null) {
      // Digits past the sixth are dropped, not rounded.
      microseconds = int.parse(fraction.padRight(6, '0').substring(0, 6));
    }
    if (match[9] != null) {
      final offsetHours = part(10);
      final offsetMinutes = part(11);
      if (offsetHours > 23 || offsetMinutes > 59) throw _parseError;
      final offset = offsetHours * 3600 + offsetMinutes * 60;
      seconds += match[9] == '+' ? -offset : offset;
    }
  }
  return _format(seconds, microseconds);
}

/// A whole number of seconds, or of milliseconds when it is too large to
/// be seconds, plus [microseconds].
String _fromNumber(int number, int microseconds) {
  var seconds = number;
  var micros = microseconds;
  if (number.abs() > _millisecondsAbove) {
    seconds = _floorDiv(number, 1000);
    micros += (number % 1000) * 1000;
  }
  if (micros >= 1000000) {
    seconds += micros ~/ 1000000;
    micros %= 1000000;
  }
  return _format(seconds, micros);
}

String _fromDouble(double number, {bool fromText = false}) {
  if (!number.isFinite || number.abs() > 1e18) throw _parseError;
  if (fromText) {
    // Text is read exactly. A number too large to be seconds is
    // milliseconds, and what is left is judged again as a whole number, so
    // a very large one is divided twice.
    final seconds = number.abs() > _millisecondsAbove ? number / 1000 : number;
    final fraction = seconds - seconds.floorToDouble();
    return _fromNumber(seconds.floor(), (fraction * 1000000).round());
  }
  // A number is read as the backend reads it: the whole part rounds down,
  // and the size of the fraction is then added whatever the sign, so -1.25
  // is read as -1.75. The fraction is of a second, or of a millisecond.
  final whole = number.floor();
  final fraction = (number - number.truncateToDouble()).abs();
  final scale = number.abs() > _millisecondsAbove ? 1000 : 1000000;
  return _fromNumber(whole, (fraction * scale).round());
}

/// [value] as a timestamp in the engine's form.
///
/// Accepts ISO 8601 text (a time with no offset is UTC; a date alone is
/// midnight) and a number of seconds since 1970, or of milliseconds when it
/// is beyond 2e10. Throws a [TimestampError] for anything else.
String normalizeTimestamp(Object? value) {
  if (value is String) return _fromText(value);
  if (value is bool || value is! num) throw _typeError;
  if (value is int) return _fromNumber(value, 0);
  return _fromDouble(value.toDouble());
}

// The engine's own form, as [normalizeTimestamp] returns it.
final _engineForm =
    RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{6})?Z$');

/// [text] with six fraction digits, so that two keys compare as their
/// instants do (#528). Text that is not a timestamp is its own key.
String _sortKey(String text) {
  var form = text;
  if (!_engineForm.hasMatch(form)) {
    try {
      form = normalizeTimestamp(text);
    } on TimestampError {
      return text;
    }
  }
  return form.length == 20 ? '${form.substring(0, 19)}.000000Z' : form;
}

/// Compares two timestamps by the instant they name, as `compareTo` does:
/// negative when [a] is earlier (#528).
///
/// The engine writes a whole second without a fraction, and `Z` sorts after
/// `.`, so comparing the text would put `…10:00:00Z` after
/// `…10:00:00.250000Z`. Text that is not a timestamp is compared as text.
int compareTimestamps(String a, String b) => _sortKey(a).compareTo(_sortKey(b));
