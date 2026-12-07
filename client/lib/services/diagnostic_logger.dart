import 'dart:developer' as developer;

class DiagnosticLogger {
  const DiagnosticLogger({this.verbose = false});

  final bool verbose;

  void debug(String message, {String? requestId}) {
    if (verbose) _write('debug', message, requestId);
  }

  void warning(String message, {String? requestId}) {
    _write('warning', message, requestId);
  }

  void error(String message, {String? requestId}) {
    _write('error', message, requestId);
  }

  void _write(String level, String message, String? requestId) {
    final safe = _redact(message);
    developer.log(
      '${requestId == null ? '' : '[request_id=$requestId] '}$safe',
      name: 'azerpg.$level',
      level: level == 'error'
          ? 1000
          : level == 'warning'
              ? 900
              : 500,
    );
  }

  static String _redact(String value) => value.replaceAllMapped(
        RegExp(r'(bearer\s+|sk-or-v1-)[^\s,;]+', caseSensitive: false),
        (match) => '${match.group(1)}[REDACTED]',
      );
}
