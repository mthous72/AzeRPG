/// Why the on-device Kokoro voice (#898) could not read a passage.
library;

import '../speech_engine.dart' show SpeechFailure;

enum KokoroProblem {
  /// The voice files are missing or broken. Raised by the install check.
  notInstalled('Choose and install the Kokoro voice in Read-aloud settings.'),

  /// The model did not load.
  loadFailed('The Kokoro voice could not start on this device.'),

  /// The engine made no sound for text that has words.
  noAudio('The Kokoro voice could not read this passage.'),

  /// The work was stopped by the player. Never shown.
  cancelled('Stopped.');

  const KokoroProblem(this.message);

  final String message;
}

/// A failure of the on-device voice. Its [userMessage] never holds story
/// text, a path or an engine message.
class KokoroException implements Exception, SpeechFailure {
  const KokoroException(this.problem);

  final KokoroProblem problem;

  @override
  String get userMessage => problem.message;

  @override
  String toString() => 'KokoroException: ${problem.name}';
}
