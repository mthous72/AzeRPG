/// Why a cloud voice request failed, in words for the player (#770).
library;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../json_http.dart';
import 'cloud_voice_provider.dart';
import 'speech_engine.dart';

/// What went wrong with a cloud voice.
enum CloudVoiceProblem {
  badKey,
  noCredit,
  rateLimited,
  offline,
  timedOut,
  unavailable,
  notConfirmed,
  noVoice,
  rejected,
}

/// A failed cloud voice request. Its message never holds the response
/// body, the URL or the key.
class CloudVoiceException implements Exception, SpeechFailure {
  const CloudVoiceException(this.problem, this.provider);

  final CloudVoiceProblem problem;
  final CloudVoiceProvider provider;

  @override
  String get userMessage {
    final name = provider.displayName;
    return switch (problem) {
      CloudVoiceProblem.badKey =>
        '$name rejected your key. Check it on the Providers page.',
      CloudVoiceProblem.noCredit => 'Your $name account is out of credit.',
      CloudVoiceProblem.rateLimited =>
        '$name says the limit is reached. Try again later.',
      CloudVoiceProblem.offline =>
        'Could not reach $name. Check your connection.',
      CloudVoiceProblem.timedOut => '$name took too long to answer.',
      CloudVoiceProblem.unavailable => '$name is unavailable.',
      CloudVoiceProblem.notConfirmed =>
        'Choose $name in Read-aloud settings and confirm it first.',
      CloudVoiceProblem.noVoice => 'Choose a voice in Read-aloud settings.',
      CloudVoiceProblem.rejected => '$name could not read this passage.',
    };
  }

  @override
  String toString() => 'CloudVoiceException: ${problem.name}';

  /// The problem for an HTTP [status], or null for a success. [body] is
  /// only searched, never kept.
  static CloudVoiceException? forStatus(
    CloudVoiceProvider provider,
    int status,
    String body,
  ) {
    if (status >= 200 && status < 300) return null;
    final problem = switch (status) {
      401 || 403 => CloudVoiceProblem.badKey,
      400 when _keyInvalid(body) => CloudVoiceProblem.badKey,
      402 => CloudVoiceProblem.noCredit,
      429 => CloudVoiceProblem.rateLimited,
      >= 500 => CloudVoiceProblem.unavailable,
      _ => CloudVoiceProblem.rejected,
    };
    debugPrint('cloud voice: ${provider.id} ${problem.name} ($status)');
    return CloudVoiceException(problem, provider);
  }

  static bool _keyInvalid(String body) {
    final lower = body.toLowerCase();
    return lower.contains('api key not valid') ||
        lower.contains('api_key_invalid') ||
        lower.contains('key is invalid');
  }
}

/// Sends [request], mapping a missing connection or a 60 second silence to a
/// [CloudVoiceException].
Future<http.Response> sendCloudRequest(
  CloudVoiceProvider provider,
  Future<http.Response> Function() request, {
  Duration timeout = const Duration(seconds: 60),
}) => sendWithTimeout(
  request,
  timeout: timeout,
  anyError: true,
  onFailure: (failure) => CloudVoiceException(
    failure == HttpFailure.timeout
        ? CloudVoiceProblem.timedOut
        : CloudVoiceProblem.offline,
    provider,
  ),
);
