import 'dart:convert';
import 'dart:developer' as developer;

import '../engine/engine.dart' show cutText;

/// One diagnostic line, before it is written.
class DiagnosticRecord {
  const DiagnosticRecord(this.level, this.fields);

  /// `info`, `warning` or `error`.
  final String level;

  /// The JSON object that is written, already redacted.
  final Map<String, Object?> fields;

  String toJson() => jsonEncode(fields);
}

typedef DiagnosticSink = void Function(DiagnosticRecord record);

/// Structured, redacted client diagnostics.
///
/// Each line is one JSON object with `level`, `logger` and either `message`
/// or `event` plus fields (see docs/operations/observability.md). Turn
/// events carry the turn's request ID, which the player also sees in an
/// error message, so a report can be matched with its log lines.
///
/// Never pass keys, prompts, player input, generated text or campaign data.
/// [redact] is a second line of defence, not a licence to log content.
class DiagnosticLogger {
  const DiagnosticLogger({this.sink});

  /// Where records go. Defaults to `dart:developer`'s log.
  final DiagnosticSink? sink;

  static const _maxText = 300;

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
    writeToLog(record);
  }

  /// Writes [record] to `dart:developer`'s log, where a logger with no
  /// [sink] writes it. A sink that also keeps records calls this.
  static void writeToLog(DiagnosticRecord record) {
    final level = record.level;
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
    return text.length <= _maxText ? text : '${cutText(text, _maxText)}...';
  }

  static final _patterns = <RegExp>[
    // Authorization headers keep their scheme: "Authorization: Bearer [REDACTED]".
    RegExp(
      r'''(authorization\s*[:=]\s*(?:bearer|basic|token)?\s*)[^\s,;"']+''',
      caseSensitive: false,
    ),
    RegExp(r'''(bearer\s+)[^\s,;"']+''', caseSensitive: false),
    // Named credentials: api_key=..., "x-openrouter-key": "...", password: ...
    RegExp(
      r'''((?:api[_-]?key|x-openrouter-key|openrouter[_-]?key|access[_-]?token|'''
      r'''refresh[_-]?token|secret|password)["']?\s*[:=]\s*["']?)[^\s,;"']+''',
      caseSensitive: false,
    ),
    // Provider keys by prefix: OpenAI, OpenRouter and Anthropic "sk-", Groq
    // "gsk_", Hugging Face "hf_", xAI "xai-", Cerebras "csk-", GitHub "ghp_"
    // and "github_pat_", Google AI Studio "AIza".
    RegExp(r'()\bsk-[A-Za-z0-9_-]{8,}'),
    RegExp(
      r'()(?<![\w-])(?:gsk_|hf_|xai-|csk-|ghp_|github_pat_)'
      r'[A-Za-z0-9_-]{20,}',
    ),
    RegExp(r'()(?<![\w-])AIza[A-Za-z0-9_-]{30,}'),
    // ElevenLabs "sk_" (#770).
    RegExp(r'()(?<![\w-])sk_[A-Za-z0-9]{20,}'),
    // Long runs of letters and digits look like keys.
    RegExp(r'()\b[A-Za-z0-9]{32,}\b'),
  ];

  /// A bare `key` or `token` named as a whole word: `key=...`,
  /// `"token": "..."`. Not `max_tokens`, `keys`, `key == x`, or an unquoted
  /// `key:`, which story text uses.
  static final _bareName = RegExp(
    r'''((?<![\w-])(?:(?:key|token)\s*=(?!=)|(["'])(?:key|token)\2\s*:)'''
    r'''\s*["']?)([^\s,;"'&]+)''',
    caseSensitive: false,
  );

  /// A run of 32 or more key characters, which [_keyLike] checks.
  static final _longRun = RegExp(r'(?<![\w-])[\w-]{32,}(?![\w-])');

  /// A UUID, such as a turn ID, which is never redacted.
  static final _uuid = RegExp(
    r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{12}',
  );

  static final _letterByDigit = RegExp('[A-Za-z][0-9]|[0-9][A-Za-z]');

  /// Whether the value after a bare `key` or `token` looks like a secret:
  /// eight or more characters with a letter right next to a digit. Names
  /// such as `"key": "fire-bolt"` or `"key": "arrows-20"` in game data are
  /// kept.
  static bool _secretValue(String value) =>
      value.length >= 8 && _letterByDigit.hasMatch(value);

  /// Whether [run], a run of letters, digits, `-` and `_`, looks like a key
  /// such as a Cloudflare token. Once any UUIDs are set aside, a key is 32
  /// or more characters that switch between letters and digits at least
  /// four times, as random text does. File names like
  /// `2026-12-12-issue-508-plan` and names like `settings_v2` switch at most
  /// once or twice within a word, so they are kept.
  static bool _keyLike(String run) {
    final rest = run.replaceAll(_uuid, ' ');
    return _longRun.allMatches(rest).any((match) {
      var switches = 0;
      var previous = 0;
      for (final unit in match[0]!.codeUnits) {
        final kind = unit >= 0x30 && unit <= 0x39
            ? 1
            : (unit | 0x20) >= 0x61 && (unit | 0x20) <= 0x7a
            ? 2
            : 0;
        if (kind != 0 && previous != 0 && kind != previous) switches++;
        previous = kind;
      }
      return switches >= 4;
    });
  }

  /// Replaces credentials and key-like values with `[REDACTED]`.
  static String redact(String value) {
    var text = value;
    for (final pattern in _patterns) {
      text = text.replaceAllMapped(
        pattern,
        (match) => '${match.group(1)}[REDACTED]',
      );
    }
    text = text.replaceAllMapped(
      _bareName,
      (match) => _secretValue(match[3]!) ? '${match[1]}[REDACTED]' : match[0]!,
    );
    text = text.replaceAllMapped(
      _longRun,
      (match) => _keyLike(match[0]!) ? '[REDACTED]' : match[0]!,
    );
    return text;
  }
}
