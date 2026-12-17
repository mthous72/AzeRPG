/// Why a speech server request failed, in words for the player (#815).
library;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../json_http.dart';
import 'speech_engine.dart';

/// What went wrong with the speech server.
enum SpeechServerProblem {
  badUrl,
  notConfirmed,
  incomplete,
  unauthorized,
  notFound,
  rejected,
  rateLimited,
  unavailable,
  errorBody,
  emptyAudio,
  invalidAudio,
  unreachable,
  timedOut,
}

/// A failed speech server request. The message never holds the response
/// body, the address, the key or any story text.
class SpeechServerException implements Exception, SpeechFailure {
  const SpeechServerException(this.problem);

  final SpeechServerProblem problem;

  @override
  String get userMessage => switch (problem) {
    SpeechServerProblem.badUrl =>
      'The speech server address is not valid. Check it in Read-aloud '
          'settings.',
    SpeechServerProblem.notConfirmed =>
      'Choose Speech server in Read-aloud settings and confirm it first.',
    SpeechServerProblem.incomplete =>
      'Enter the server address, a model and a voice in Read-aloud settings.',
    SpeechServerProblem.unauthorized =>
      'The speech server refused the key, or needs one. Check the key in '
          'Read-aloud settings.',
    SpeechServerProblem.notFound =>
      'The speech server has no speech endpoint at this address. Check '
          'the address, usually ending in /v1.',
    SpeechServerProblem.rejected =>
      'The speech server did not accept the request. Check the model and '
          'voice.',
    SpeechServerProblem.rateLimited =>
      'The speech server says the limit is reached. Try again later.',
    SpeechServerProblem.unavailable => 'The speech server is unavailable.',
    SpeechServerProblem.errorBody =>
      'The speech server answered with an error instead of audio.',
    SpeechServerProblem.emptyAudio =>
      'The speech server returned no audio. It may be stopped or still '
          'loading.',
    SpeechServerProblem.invalidAudio =>
      'The speech server returned audio the app cannot play. It must send '
          'WAV.',
    SpeechServerProblem.unreachable =>
      'Could not reach the speech server. Check that it is running and the '
          'address is right.',
    SpeechServerProblem.timedOut =>
      'The speech server took too long to answer.',
  };

  @override
  String toString() => 'SpeechServerException: ${problem.name}';

  /// The problem for an HTTP [status], or null for a 2xx success. Only the
  /// status is logged.
  static SpeechServerException? forStatus(int status) {
    if (status >= 200 && status < 300) return null;
    final problem = switch (status) {
      401 || 403 => SpeechServerProblem.unauthorized,
      404 || 405 => SpeechServerProblem.notFound,
      429 => SpeechServerProblem.rateLimited,
      >= 500 => SpeechServerProblem.unavailable,
      _ => SpeechServerProblem.rejected,
    };
    debugPrint('speech server: ${problem.name} ($status)');
    return SpeechServerException(problem);
  }
}

/// Sends [request], mapping a missing connection and a silence past
/// [timeout] to a [SpeechServerException].
Future<http.Response> sendSpeechServerRequest(
  Future<http.Response> Function() request, {
  required Duration timeout,
}) => sendWithTimeout(
  request,
  timeout: timeout,
  anyError: true,
  onFailure: (failure) => SpeechServerException(
    failure == HttpFailure.timeout
        ? SpeechServerProblem.timedOut
        : SpeechServerProblem.unreachable,
  ),
);
