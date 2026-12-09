import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Why a request got no response.
enum HttpFailure {
  /// No response within the timeout.
  timeout,

  /// The server could not be reached, or the connection failed.
  unreachable,
}

/// Sends [request] with [timeout]. A request that gets no response throws
/// what [onFailure] returns for the reason, so each client keeps its own
/// exception type and messages.
///
/// Only network failures ([http.ClientException]) count as unreachable unless
/// [anyError] is set, in which case every other error does too.
Future<T> sendWithTimeout<T>(
  Future<T> Function() request, {
  required Duration timeout,
  required Exception Function(HttpFailure failure) onFailure,
  bool anyError = false,
}) async {
  try {
    return await request().timeout(timeout);
  } on TimeoutException {
    throw onFailure(HttpFailure.timeout);
  } on http.ClientException {
    throw onFailure(HttpFailure.unreachable);
  } catch (error) {
    if (!anyError) rethrow;
    throw onFailure(HttpFailure.unreachable);
  }
}

/// [body] decoded as JSON, or null when it is empty or not JSON.
Object? tryDecodeJson(String body) {
  if (body.isEmpty) return null;
  try {
    return jsonDecode(body);
  } on FormatException {
    return null;
  }
}

/// The readable message in an error value: a non-empty string, or the first
/// non-empty string under [keys] in an object.
String? errorDetail(Object? value,
    {List<String> keys = const ['message', 'detail']}) {
  if (value is String && value.trim().isNotEmpty) return value;
  if (value is Map) {
    for (final key in keys) {
      final detail = value[key];
      if (detail is String && detail.trim().isNotEmpty) return detail;
    }
  }
  return null;
}
