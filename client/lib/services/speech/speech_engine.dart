import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// A voice of the device's speech engine (#769).
typedef SpeechVoice = ({String name, String locale});

/// A speech failure with a message fit to show the player (#770). Never
/// holds a key, a URL or a response body.
abstract interface class SpeechFailure {
  String get userMessage;
}

/// Whether read-aloud can run here: Android and Windows. `flutter_tts` has
/// no Linux support, and the other platforms are not targets.
bool get speechPlatformSupported =>
    !kIsWeb && (Platform.isAndroid || Platform.isWindows);

/// The device's speech engine, as [SpeechService] uses it (#769). Tests use
/// a fake.
///
/// [speak] only starts a piece of speech. Its end is reported to [onDone],
/// and a failure to [onError]. Neither is guaranteed: on Windows the end of
/// speech is sometimes reported late or not at all, and on Android a
/// rejected request reports only the error.
abstract interface class SpeechEngine {
  /// Starts the engine. False when there is none or it cannot start.
  Future<bool> init();

  /// The voices the engine offers. Empty when it offers none.
  Future<List<SpeechVoice>> voices();

  /// Uses [voice], or the engine's default for null.
  Future<void> setVoice(SpeechVoice? voice);

  /// Sets the speed, 1.0 being normal speed.
  Future<void> setSpeed(double multiplier);

  Future<void> speak(String text);

  Future<void> stop();

  set onDone(VoidCallback? callback);

  set onError(void Function(String message)? callback);
}

/// A [SpeechEngine] that has to prepare each piece before its audio begins
/// (#813): a clip is looked up or requested, checked and decoded first.
///
/// [speak] only starts the preparation. Preparation and playback report
/// separately: [onStarted] once the audio begins, with its length when
/// known, then [SpeechEngine.onDone] at its end. A failure at either stage
/// goes to [SpeechEngine.onError]. Nothing is reported for a piece after
/// [stop] or after the next [speak].
abstract interface class PreparingSpeechEngine implements SpeechEngine {
  /// Starts a passage of [pieces], in order, belonging to campaign
  /// [campaignId] (null for none, such as **Try it**). Its pieces are then
  /// passed to [speak] one by one.
  ///
  /// With [voices] (#772), one per piece, each piece is read in its own
  /// voice: the service calls [SpeechEngine.setVoice] with that voice before
  /// the piece's [speak], and the engine keys the piece by it. Null reads the
  /// whole passage in the voice set when it began.
  ///
  /// [startAt] is the index of the piece read first, when a passage is
  /// resumed at the piece that failed (#816).
  Future<void> beginPassage({
    required String? campaignId,
    required List<String> pieces,
    List<SpeechVoice?>? voices,
    int startAt = 0,
  });

  set onStarted(void Function(Duration? length)? callback);
}

/// The speed passed to `flutter_tts` for [multiplier] times normal speed
/// on Android or Windows. Both treat 0.5 as normal; Android doubles the
/// value, Windows adds 0.5 to it (measured for #769).
double flutterTtsRate(double multiplier, {required bool android}) =>
    android ? multiplier / 2 : multiplier - 0.5;

/// [SpeechEngine] on the device's voices through `flutter_tts`.
class FlutterTtsEngine implements SpeechEngine {
  FlutterTtsEngine({FlutterTts? tts, bool? android})
    : _tts = tts ?? FlutterTts(),
      _android = android ?? (!kIsWeb && Platform.isAndroid) {
    _tts.setCompletionHandler(() => _onDone?.call());
    _tts.setCancelHandler(() {});
    _tts.setErrorHandler((message) => _onError?.call('$message'));
  }

  final FlutterTts _tts;
  final bool _android;
  VoidCallback? _onDone;
  void Function(String message)? _onError;

  @override
  set onDone(VoidCallback? callback) => _onDone = callback;

  @override
  set onError(void Function(String message)? callback) => _onError = callback;

  @override
  Future<bool> init() async {
    // Completion comes through onDone; waiting on speak is unreliable.
    await _tts.awaitSpeakCompletion(false);
    if (_android) {
      final engines = await _tts.getEngines;
      if (engines is! List || engines.isEmpty) return false;
    }
    return true;
  }

  @override
  Future<List<SpeechVoice>> voices() async {
    final raw = await _tts.getVoices;
    if (raw is! List) return const [];
    return [
      for (final voice in raw)
        if (voice is Map &&
            voice['name'] is String &&
            voice['locale'] is String)
          (name: voice['name'] as String, locale: voice['locale'] as String),
    ];
  }

  @override
  Future<void> setVoice(SpeechVoice? voice) async {
    if (voice != null) {
      await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
      return;
    }
    try {
      await _tts.clearVoice();
    } catch (error) {
      // Not every platform has it; the voice then stays as it was.
      debugPrint('read aloud: clearVoice unavailable: $error');
    }
  }

  @override
  Future<void> setSpeed(double multiplier) =>
      _tts.setSpeechRate(flutterTtsRate(multiplier, android: _android));

  @override
  Future<void> speak(String text) => _tts.speak(text);

  @override
  Future<void> stop() => _tts.stop();
}
