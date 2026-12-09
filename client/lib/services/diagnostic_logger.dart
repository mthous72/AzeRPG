import 'dart:convert';
import 'dart:developer' as developer;

/// One diagnostic line, before it is written.
class DiagnosticRecord {
  const DiagnosticRecord(this.level, this.fields);

  /// `debug`, `info`, `warning` or `error`.
  final String level;

  /// The JSON object that is written, already redacted.
  final Map<String, Object?> fields;

  String toJson() => jsonEncode(fields);
}

typedef DiagnosticSink = void Function(DiagnosticRecord record);

/// Structured, redacted client diagnostics.
///
/// Each line is one JSON object with `level`, `logger` and either `message`
/// or `event` plus fields, the same shape as the backend's logs (see
/// docs/operations/observability.md). Turn events carry the request ID that
/// was sent as `X-Request-ID`, so a client line can be matched with the
/// backend's lines for the same turn.
///
/// Never pass keys, prompts, player input, generated text or campaign data.
/// [redact] is a second line of defence, not a licence to log content.
class DiagnosticLogger {
  const DiagnosticLogger({this.verbose = false, this.sink});

  final bool verbose;

  /// Where records go. Defaults to `dart:developer`'s log.
  final DiagnosticSink? sink;

  static const _maxText = 300;

  void debug(String message, {String? requestId}) {
    if (verbose) _message('debug', message, requestId);
  }

  void warning(String message, {String? requestId}) {
    _message('warning', message, requestId);
  }

  void error(String message, {String? requestId}) {
    _message('error', message, requestId);
  }

  /// Logs a named event. Pass only fixed identifiers, numbers and booleans.
  void event(
    String name,
    Map<String, Object?> fields, {
    String level = 'info',
  }) {
    _write(level, {
      'logger': 'azerpg.client',
      'event': name,
      for (final entry in fields.entries) entry.key: _safe(entry.value),
    });
  }

  void _message(String level, String message, String? requestId) {
    _write(level, {
      'logger': 'azerpg.client',
      'message': _safe(message),
      if (requestId != null) 'request_id': _safe(requestId),
    });
  }

  void _write(String level, Map<String, Object?> fields) {
    final record = DiagnosticRecord(level, {'level': level, ...fields});
    final target = sink;
    if (target != null) {
      target(record);
      return;
    }
    developer.log(
      record.toJson(),
      name: 'azerpg.$level',
      level: switch (level) {
        'error' => 1000,
        'warning' => 900,
        'info' => 800,
        _ => 500,
      },
    );
  }

  static Object? _safe(Object? value) {
    if (value == null || value is bool || value is num) return value;
    final text = redact(value.toString());
    return text.length <= _maxText ? text : '${text.substring(0, _maxText)}...';
  }

  static final _patterns = <RegExp>[
    // Authorization headers keep their scheme: "Authorization: Bearer [REDACTED]".
    RegExp(r'''(authorization\s*[:=]\s*(?:bearer|basic|token)?\s*)[^\s,;"']+''',
        caseSensitive: false),
    RegExp(r'''(bearer\s+)[^\s,;"']+''', caseSensitive: false),
    // Named credentials: api_key=..., "x-openrouter-key": "...", password: ...
    RegExp(
        r'''((?:api[_-]?key|x-openrouter-key|openrouter[_-]?key|access[_-]?token|'''
        r'''refresh[_-]?token|secret|password)["']?\s*[:=]\s*["']?)[^\s,;"']+''',
        caseSensitive: false),
    // OpenRouter and similar "sk-" keys on their own.
    RegExp(r'()\bsk-[A-Za-z0-9_-]{8,}'),
    // Long runs of letters and digits look like keys. UUIDs are split into
    // short groups by hyphens, and snake_case names by underscores.
    RegExp(r'()\b[A-Za-z0-9]{32,}\b'),
  ];

  /// Replaces credentials and key-like values with `[REDACTED]`.
  static String redact(String value) {
    var text = value;
    for (final pattern in _patterns) {
      text = text.replaceAllMapped(
          pattern, (match) => '${match.group(1)}[REDACTED]');
    }
    return text;
  }
}
