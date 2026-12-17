/// Validation that gives what the backend's pydantic models give.
///
/// A [Schema] lists a model's fields as `backend/app/domain/schemas.py`
/// declares them. [Schema.validate] takes decoded JSON and returns the
/// model as JSON in its one normal form, the backend's
/// `model_dump(mode="json")`: defaults filled in, text trimmed, numbers
/// converted, IDs and timestamps rewritten. It reports the same problems
/// in the same order with the same words.
library;

import 'dart:math';

import 'errors.dart';
import 'py_text.dart';
import 'timestamp.dart';

/// Where the engine gets new IDs and the time. Tests pass their own.
class EngineEnv {
  const EngineEnv();

  static final _random = Random.secure();

  /// A new random UUID, as Python's `uuid4()`.
  String newId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  /// The current time as a timestamp.
  String now() => formatTimestamp(DateTime.now());
}

/// What a field may hold. [check] returns the value in its normal form, or
/// adds to `issues`; its result is not used once it has added an issue.
abstract class FieldType {
  const FieldType();

  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  );

  /// The type's name in `fixtures/engine/schemas.json`.
  String describe();

  /// This type, or null.
  FieldType get nullable => _Nullable(this);
}

void _add(
  List<ValidationIssue> issues,
  String type,
  List<Object> loc,
  String msg,
) => issues.add(ValidationIssue(type, List.unmodifiable(loc), msg));

/// Whether [text] holds half of a surrogate pair. Such text cannot be
/// encoded, and the backend rejects it wherever it reads text.
bool _hasLoneSurrogate(String text) {
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if (unit < 0xd800 || unit > 0xdfff) continue;
    final paired =
        unit <= 0xdbff &&
        i + 1 < text.length &&
        (text.codeUnitAt(i + 1) & 0xfc00) == 0xdc00;
    if (!paired) return true;
    i++;
  }
  return false;
}

/// Adds an issue and returns true when [value] is text that cannot be
/// encoded.
bool _unreadable(
  Object? value,
  List<Object> loc,
  List<ValidationIssue> issues,
) {
  if (value is! String || !_hasLoneSurrogate(value)) return false;
  _add(
    issues,
    'string_unicode',
    loc,
    'Input should be a valid string, unable to parse raw data as a unicode string',
  );
  return true;
}

/// [key] as the backend names it in an error: each half of a surrogate
/// pair becomes three replacement characters.
String _lossy(String key) {
  final out = StringBuffer();
  for (final rune in key.runes) {
    if (rune >= 0xd800 && rune <= 0xdfff) {
      out.write(String.fromCharCodes(const [0xfffd, 0xfffd, 0xfffd]));
    } else {
      out.writeCharCode(rune);
    }
  }
  return out.toString();
}

String _plural(int count, String noun) =>
    '$count $noun${count == 1 ? '' : 's'}';

String _limits(Map<String, Object?> limits) {
  final set = [
    for (final entry in limits.entries)
      if (entry.value != null) '${entry.key}=${entry.value}',
  ];
  return set.isEmpty ? '' : '[${set.join(',')}]';
}

class _Nullable extends FieldType {
  const _Nullable(this.inner);

  final FieldType inner;

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) => value == null ? null : inner.check(value, loc, issues, env);

  @override
  String describe() => '${inner.describe()}?';
}

/// Text. Surrounding whitespace is removed before the length is checked,
/// and the length is counted in characters, not UTF-16 units.
class StrType extends FieldType {
  const StrType({this.min, this.max});

  final int? min;
  final int? max;

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (_unreadable(value, loc, issues)) return null;
    if (value is! String) {
      _add(issues, 'string_type', loc, 'Input should be a valid string');
      return null;
    }
    final text = rustTrim(value);
    if (min != null || max != null) {
      final length = pyLen(text);
      if (min != null && length < min!) {
        _add(
          issues,
          'string_too_short',
          loc,
          'String should have at least ${_plural(min!, 'character')}',
        );
      } else if (max != null && length > max!) {
        _add(
          issues,
          'string_too_long',
          loc,
          'String should have at most ${_plural(max!, 'character')}',
        );
      }
    }
    return text;
  }

  @override
  String describe() => 'str${_limits({'min': min, 'max': max})}';
}

bool _inRange(
  num value,
  int? ge,
  int? le,
  List<Object> loc,
  List<ValidationIssue> issues,
) {
  // Written so that NaN fails here: every comparison with it is false.
  if (ge != null && !(value >= ge)) {
    _add(
      issues,
      'greater_than_equal',
      loc,
      'Input should be greater than or equal to $ge',
    );
    return false;
  }
  // Written so that a value that is not a number fails here, as it does on
  // the backend.
  if (le != null && !(value <= le)) {
    _add(
      issues,
      'less_than_equal',
      loc,
      'Input should be less than or equal to $le',
    );
    return false;
  }
  return true;
}

/// Underscores between digits are allowed in number text, as in Python.
String? _withoutUnderscores(String text) =>
    text.startsWith('_') || text.endsWith('_') || text.contains('__')
    ? null
    : text.replaceAll('_', '');

/// A whole number. Also accepts a float with no fraction, a boolean, and
/// text such as `"42"`, `" +1_000 "` or `"42.0"`.
class IntType extends FieldType {
  const IntType({this.ge, this.le});

  final int? ge;
  final int? le;

  // A whole number as JSON writes one: no zero before another digit.
  static final _digits = RegExp(r'^-?(0|[1-9][0-9]*)$');
  static final _zeros = RegExp(r'^0+$');

  /// The digits of a whole number written as [text], or null.
  ///
  /// This follows the backend step by step, oddities included: zeros before
  /// a minus sign are dropped with the rest, so `"0-5"` is -5.
  static String? _clean(String text) {
    var body = rustTrim(text);
    var negative = false;
    if (body.startsWith('+')) {
      body = body.substring(1);
    } else if (body.startsWith('-')) {
      negative = true;
      body = body.substring(1);
    }
    if (body.isEmpty) return null;
    bool isDigit(String char) =>
        char.compareTo('1') >= 0 && char.compareTo('9') <= 0;
    if (body[0] == '0') {
      // All zeros and underscores: the last character is kept.
      var rest = body.substring(body.length - 1);
      for (var i = 1; i < body.length; i++) {
        final char = body[i];
        if (char == '0' || char == '_') continue;
        if (isDigit(char) || char == '-') {
          rest = body.substring(i);
        } else if (char == '.') {
          rest = body.substring(i - 1);
        } else {
          return null;
        }
        break;
      }
      body = rest;
    } else if (!isDigit(body[0])) {
      return null;
    }
    final dot = body.indexOf('.');
    if (dot >= 0) {
      if (!_zeros.hasMatch(body.substring(dot + 1))) return null;
      body = body.substring(0, dot);
    }
    body = _withoutUnderscores(body) ?? body;
    if (negative) body = '-$body';
    return _digits.hasMatch(body) ? body : null;
  }

  // The largest float below 2^63.
  static const _largest = 9223372036854774784.0;

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (_unreadable(value, loc, issues)) return null;
    const tooLarge =
        'Unable to parse input string as an integer, exceeded maximum size';
    int? number;
    if (value is bool) {
      number = value ? 1 : 0;
    } else if (value is int) {
      number = value;
    } else if (value is double) {
      if (!value.isFinite) {
        _add(issues, 'finite_number', loc, 'Input should be a finite number');
      } else if (value != value.truncateToDouble()) {
        _add(
          issues,
          'int_from_float',
          loc,
          'Input should be a valid integer, got a number with a fractional part',
        );
      } else if (value.abs() > _largest) {
        _add(issues, 'int_parsing_size', loc, tooLarge);
      } else {
        number = value.toInt();
      }
    } else if (value is String) {
      final digits = _clean(value);
      if (digits == null) {
        _add(
          issues,
          'int_parsing',
          loc,
          'Input should be a valid integer, unable to parse string as an integer',
        );
      } else {
        number = int.tryParse(digits);
        if (number == null) {
          // Beyond 64 bits. The backend still holds such a number, so one
          // past a limit is reported as that.
          final negative = digits.startsWith('-');
          final beyond = negative ? ge != null : le != null;
          if (beyond) {
            _inRange(
              negative ? double.negativeInfinity : double.infinity,
              ge,
              le,
              loc,
              issues,
            );
          } else {
            _add(issues, 'int_parsing_size', loc, tooLarge);
          }
        }
      }
    } else {
      _add(issues, 'int_type', loc, 'Input should be a valid integer');
    }
    if (number == null) return null;
    _inRange(number, ge, le, loc, issues);
    return number;
  }

  @override
  String describe() => 'int${_limits({'ge': ge, 'le': le})}';
}

/// A number, always kept as a double. Also accepts a boolean and text such
/// as `"0.5"`, `".5"` or `"1e3"`.
///
/// NaN and infinity are refused, as words (`"nan"`, `"inf"`), as numbers,
/// or as text too large for a double (`"1e400"`): JSON cannot store them
/// (#605). The backend accepted them.
class FloatType extends FieldType {
  const FloatType({this.ge, this.le});

  final int? ge;
  final int? le;

  static final _text = RegExp(
    r'^([+-]?)(?:(inf|infinity|nan)|'
    r'([0-9]+\.?[0-9]*|\.[0-9]+)(?:[eE]([+-]?[0-9]+))?)$',
    caseSensitive: false,
  );

  static double? _parse(String text) {
    final match = _text.firstMatch(text);
    if (match == null) return null;
    final negative = match[1] == '-';
    final word = match[2]?.toLowerCase();
    if (word != null) {
      if (word == 'nan') return double.nan;
      return negative ? double.negativeInfinity : double.infinity;
    }
    var digits = match[3]!;
    if (digits.startsWith('.')) digits = '0$digits';
    if (digits.endsWith('.')) digits = '${digits}0';
    final exponent = match[4] == null ? '' : 'e${match[4]}';
    final number = double.parse('$digits$exponent');
    return negative ? -number : number;
  }

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (_unreadable(value, loc, issues)) return null;
    double? number;
    if (value is bool) {
      number = value ? 1 : 0;
    } else if (value is num) {
      number = value.toDouble();
    } else if (value is String) {
      // Underscores are read only when there is no space around the number.
      final plain = _withoutUnderscores(value);
      number =
          _parse(rustTrim(value)) ?? (plain == null ? null : _parse(plain));
      if (number == null) {
        _add(
          issues,
          'float_parsing',
          loc,
          'Input should be a valid number, unable to parse string as a number',
        );
      }
    } else {
      _add(issues, 'float_type', loc, 'Input should be a valid number');
    }
    if (number == null) return null;
    if (!number.isFinite) {
      _add(issues, 'finite_number', loc, 'Input should be a finite number');
      return null;
    }
    _inRange(number, ge, le, loc, issues);
    return number;
  }

  @override
  String describe() => 'float${_limits({'ge': ge, 'le': le})}';
}

/// True or false. Also accepts 0 and 1, and words such as `"yes"`, `"off"`.
class BoolType extends FieldType {
  const BoolType();

  static const _true = {'1', 't', 'true', 'on', 'y', 'yes'};
  static const _false = {'0', 'f', 'false', 'off', 'n', 'no'};

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (_unreadable(value, loc, issues)) return null;
    const unclear =
        'Input should be a valid boolean, unable to interpret input';
    if (value is bool) return value;
    // A float is read as a whole number when it is one of ordinary size.
    if (value is int ||
        (value is double &&
            value == value.truncateToDouble() &&
            value > -9223372036854775808.0 &&
            value < 9223372036854775808.0)) {
      if (value == 0) return false;
      if (value == 1) return true;
      _add(issues, 'bool_parsing', loc, unclear);
    } else if (value is String) {
      final word = value.toLowerCase();
      if (_true.contains(word)) return true;
      if (_false.contains(word)) return false;
      _add(issues, 'bool_parsing', loc, unclear);
    } else {
      _add(issues, 'bool_type', loc, 'Input should be a valid boolean');
    }
    return null;
  }

  @override
  String describe() => 'bool';
}

/// One of a set of words, compared exactly.
class EnumType extends FieldType {
  const EnumType(this.values);

  final List<String> values;

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (_unreadable(value, loc, issues)) return null;
    if (value is String && values.contains(value)) return value;
    final quoted = [for (final item in values) "'$item'"];
    final listed = quoted.length == 1
        ? quoted.single
        : '${quoted.sublist(0, quoted.length - 1).join(', ')} or ${quoted.last}';
    _add(issues, 'enum', loc, 'Input should be $listed');
    return null;
  }

  @override
  String describe() => 'enum(${values.join('|')})';
}

final _uuid = RegExp(
  r'^(?:urn:uuid:)?([0-9a-fA-F]{8})-([0-9a-fA-F]{4})-([0-9a-fA-F]{4})-'
  r'([0-9a-fA-F]{4})-([0-9a-fA-F]{12})$',
);
final _bareUuid = RegExp(r'^[0-9a-f]{32}$', caseSensitive: false);

/// [text] as a UUID in lower case with hyphens, or null if it is not one.
String? normalizeUuid(String text) {
  var body = text;
  if (body.length == 38 && body.startsWith('{') && body.endsWith('}')) {
    body = body.substring(1, 37);
    if (body.length != 36) return null;
  }
  final match = _uuid.firstMatch(body);
  if (match != null) {
    // A braced UUID carries no "urn:uuid:" prefix.
    if (body != text && match[0]!.length != 36) return null;
    return [for (var i = 1; i <= 5; i++) match[i]!].join('-').toLowerCase();
  }
  if (!_bareUuid.hasMatch(text)) return null;
  final hex = text.toLowerCase();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

const _uuidTypeMessage = 'UUID input should be a string, bytes or UUID object';
const _uuidParseMessage = 'Input should be a valid UUID';

/// The ID of something the engine creates, always a UUID.
class UuidType extends FieldType {
  const UuidType();

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (_unreadable(value, loc, issues)) return null;
    if (value is! String) {
      _add(issues, 'uuid_type', loc, _uuidTypeMessage);
      return null;
    }
    final id = normalizeUuid(value);
    if (id == null) _add(issues, 'uuid_parsing', loc, _uuidParseMessage);
    return id;
  }

  @override
  String describe() => 'uuid';
}

/// The ID of something the device stores: a campaign, character or turn.
///
/// The backend requires a UUID here. The device's own IDs are not UUIDs, so
/// the engine accepts any text that is not empty. A UUID is still rewritten
/// in lower case with hyphens, so that one ID always compares equal.
class RefType extends FieldType {
  const RefType();

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (_unreadable(value, loc, issues)) return null;
    if (value is! String) {
      _add(issues, 'uuid_type', loc, _uuidTypeMessage);
      return null;
    }
    if (value.isEmpty) {
      _add(issues, 'uuid_parsing', loc, _uuidParseMessage);
      return null;
    }
    return normalizeUuid(value) ?? value;
  }

  @override
  String describe() => 'ref';
}

/// A timestamp, kept as text in UTC (see `timestamp.dart`).
class TimeType extends FieldType {
  const TimeType();

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (_unreadable(value, loc, issues)) return null;
    try {
      return normalizeTimestamp(value);
    } on TimestampError catch (error) {
      _add(issues, error.type, loc, 'Input should be a valid datetime');
      return null;
    }
  }

  @override
  String describe() => 'datetime';
}

class ListType extends FieldType {
  const ListType(this.item, {this.min});

  final FieldType item;
  final int? min;

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (value is! List) {
      _add(issues, 'list_type', loc, 'Input should be a valid list');
      return null;
    }
    final before = issues.length;
    final result = <dynamic>[
      for (var i = 0; i < value.length; i++)
        item.check(value[i], [...loc, i], issues, env),
    ];
    if (issues.length == before && min != null && result.length < min!) {
      _add(
        issues,
        'too_short',
        loc,
        'List should have at least ${_plural(min!, 'item')} after validation, '
            'not ${result.length}',
      );
    }
    return result;
  }

  @override
  String describe() => 'list<${item.describe()}>${_limits({'min': min})}';
}

/// An object with any keys. Whitespace around a key is removed.
class MapType extends FieldType {
  const MapType(this.value);

  final FieldType value;

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    if (value is! Map || value.keys.any((key) => key is! String)) {
      _add(issues, 'dict_type', loc, 'Input should be a valid dictionary');
      return null;
    }
    final result = <String, dynamic>{};
    for (final entry in value.entries) {
      var key = entry.key as String;
      if (_hasLoneSurrogate(key)) {
        key = _lossy(key);
        _unreadable(entry.key, [...loc, key, '[key]'], issues);
      }
      result[rustTrim(key)] = this.value.check(
        entry.value,
        [...loc, key],
        issues,
        env,
      );
    }
    return result;
  }

  @override
  String describe() => 'map<${value.describe()}>';
}

/// Anything JSON can hold, kept as it is.
class AnyType extends FieldType {
  const AnyType();

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) => value;

  @override
  String describe() => 'any';
}

/// Another model. The schema is looked up when it is first needed, so
/// schemas can be declared in any order.
class ModelType extends FieldType {
  const ModelType(this.schema);

  final Schema Function() schema;

  @override
  Object? check(
    Object? value,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) => schema()._check(value, loc, issues, env);

  @override
  String describe() => 'model:${schema().name}';
}

/// One field of a model. A field with no [orElse] is required.
class Field {
  const Field(this.name, this.type, {this.orElse});

  final String name;
  final FieldType type;

  /// The value when the field is left out. It is not validated, so it must
  /// already be in its normal form.
  final Object? Function(EngineEnv env)? orElse;

  bool get isRequired => orElse == null;
}

/// Raised by a model's `before` step to reject the whole input.
class ModelCheckFailure implements Exception {
  const ModelCheckFailure(this.message);

  final String message;
}

/// A model: its fields in the backend's order, and its own checks.
class Schema {
  Schema(
    this.name,
    this.fields, {
    this.retired = const {},
    this.before,
    this.after,
    this.checks = const [],
    this.omittedWhenNull = const {},
    this.requiredWhen = const {},
  });

  final String name;
  final List<Field> fields;

  /// Fields the model no longer has. Stored data may still hold them; they
  /// are dropped, not rejected.
  final Set<String> retired;

  /// Runs on the raw input, and may replace it or throw a
  /// [ModelCheckFailure].
  final Object? Function(Object? input)? before;

  /// Runs on the validated model when every field is valid. Returns what
  /// is wrong with it, or null.
  final String? Function(Map<String, dynamic> value)? after;

  /// The names of the backend's validators that [before] and [after] port.
  final List<String> checks;

  /// Fields left out of the normal form while they are null: fields the
  /// device added after the backend's schema was frozen, so a model that
  /// does not use them keeps the backend's shape (#568).
  final Set<String> omittedWhenNull;

  /// Optional fields that are still required while the test returns true
  /// for the raw input: a missing one is reported as the backend reports a
  /// required field. A game master story has no player character (#779).
  final Map<String, bool Function(Map<Object?, Object?> raw)> requiredWhen;

  late final Set<String> _names = {for (final field in fields) field.name};

  /// [json] with [changes] to this model's fields, not validated. A change
  /// to anything that is not a field is dropped, as the backend drops it.
  Map<String, dynamic> updated(
    Map<String, dynamic> json,
    Map<String, dynamic> changes,
  ) => {
    ...json,
    for (final change in changes.entries)
      if (_names.contains(change.key)) change.key: change.value,
  };

  /// [input] as this model in its normal form. Throws a [ValidationError]
  /// that lists every problem.
  Map<String, dynamic> validate(
    Object? input, [
    EngineEnv env = const EngineEnv(),
  ]) {
    final issues = <ValidationIssue>[];
    final value = _check(input, const [], issues, env);
    if (issues.isNotEmpty) throw ValidationError(name, issues);
    return value!;
  }

  Map<String, dynamic>? _check(
    Object? input,
    List<Object> loc,
    List<ValidationIssue> issues,
    EngineEnv env,
  ) {
    var raw = input;
    if (retired.isNotEmpty && raw is Map) {
      raw = {
        for (final entry in raw.entries)
          if (!retired.contains(entry.key)) entry.key: entry.value,
      };
    }
    if (before != null) {
      try {
        raw = before!(raw);
      } on ModelCheckFailure catch (failure) {
        _add(issues, 'value_error', loc, 'Value error, ${failure.message}');
        return null;
      }
    }
    if (raw is! Map || raw.keys.any((key) => key is! String)) {
      _add(
        issues,
        'model_type',
        loc,
        'Input should be a valid dictionary or instance of $name',
      );
      return null;
    }
    for (final key in raw.keys) {
      if (_unreadable(key, loc, issues)) return null;
    }
    final start = issues.length;
    final result = <String, dynamic>{};
    for (final field in fields) {
      if (raw.containsKey(field.name)) {
        result[field.name] = field.type.check(
          raw[field.name],
          [...loc, field.name],
          issues,
          env,
        );
      } else if (field.isRequired ||
          requiredWhen[field.name]?.call(raw) == true) {
        _add(issues, 'missing', [...loc, field.name], 'Field required');
        if (!field.isRequired) result[field.name] = null;
      } else {
        result[field.name] = field.orElse!(env);
      }
    }
    for (final key in raw.keys) {
      if (!_names.contains(key)) {
        _add(issues, 'extra_forbidden', [
          ...loc,
          key as String,
        ], 'Extra inputs are not permitted');
      }
    }
    if (issues.length > start) return null;
    final problem = after?.call(result);
    if (problem != null) {
      _add(issues, 'value_error', loc, 'Value error, $problem');
      return null;
    }
    for (final name in omittedWhenNull) {
      if (result[name] == null) result.remove(name);
    }
    return result;
  }
}
