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
/// [anyError] is set, in which case every other error does too. A request
/// stopped by its abort trigger ([http.RequestAbortedException]) is not a
/// failure: it is rethrown for the caller (#526).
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
  } on http.RequestAbortedException {
    rethrow;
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

/// Why a request did not give the response its caller expected.
enum RequestFailure {
  /// No response within the timeout.
  timeout,

  /// The server could not be reached, or the connection failed.
  unreachable,

  /// The response had a status the caller does not accept.
  status,

  /// The body was not JSON, or not the shape the caller reads.
  malformed,
}

/// A failed request: why it failed, and the response when one arrived.
class FailedRequest {
  const FailedRequest(this.reason, [this.response]);

  final RequestFailure reason;

  /// Set for [RequestFailure.status] and [RequestFailure.malformed].
  final http.Response? response;

  int? get statusCode => response?.statusCode;
}

/// Whether [status] is a 2xx success.
bool isSuccessStatus(int status) => status >= 200 && status < 300;

/// Sends [request] with [timeout] and checks its status with [accept].
///
/// Every failure throws what [onFailure] returns, so each client keeps its
/// own exception type and messages. [anyError] is passed to
/// [sendWithTimeout].
Future<http.Response> sendChecked(
  Future<http.Response> Function() request, {
  required Duration timeout,
  required Exception Function(FailedRequest failure) onFailure,
  bool Function(int status) accept = isSuccessStatus,
  bool anyError = false,
}) async {
  final response = await sendWithTimeout(
    request,
    timeout: timeout,
    anyError: anyError,
    onFailure: (failure) => onFailure(FailedRequest(switch (failure) {
      HttpFailure.timeout => RequestFailure.timeout,
      HttpFailure.unreachable => RequestFailure.unreachable,
    })),
  );
  if (!accept(response.statusCode)) {
    throw onFailure(FailedRequest(RequestFailure.status, response));
  }
  return response;
}

/// [sendChecked], then [read] the decoded JSON body.
///
/// A body that is not JSON, or that [read] cannot read because it throws a
/// [FormatException] or a [TypeError], is [RequestFailure.malformed]. Any
/// other exception from [read] passes through unchanged.
Future<T> requestJson<T>(
  Future<http.Response> Function() request, {
  required Duration timeout,
  required Exception Function(FailedRequest failure) onFailure,
  required T Function(Object? json) read,
  bool Function(int status) accept = isSuccessStatus,
  bool anyError = false,
}) async {
  final response = await sendChecked(
    request,
    timeout: timeout,
    onFailure: onFailure,
    accept: accept,
    anyError: anyError,
  );
  try {
    return read(jsonDecode(response.body));
  } on FormatException {
    throw onFailure(FailedRequest(RequestFailure.malformed, response));
  } on TypeError {
    throw onFailure(FailedRequest(RequestFailure.malformed, response));
  }
}

/// [json] as an object, or a [FormatException].
Map<String, dynamic> jsonObject(Object? json) => switch (json) {
      final Map<String, dynamic> object => object,
      _ => throw const FormatException('Expected a JSON object'),
    };

/// [json] as a list of objects, or a [FormatException].
List<Map<String, dynamic>> jsonObjectList(Object? json) => switch (json) {
      final List<dynamic> list => [for (final item in list) jsonObject(item)],
      _ => throw const FormatException('Expected a JSON list'),
    };
