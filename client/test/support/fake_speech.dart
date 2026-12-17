import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:flutter/foundation.dart';

/// A speech engine that records what it is asked to do (#769). The test
/// reports the end of a piece with [finish] or a failure with [fail].
class FakeSpeechEngine implements SpeechEngine {
  FakeSpeechEngine({
    this.starts = true,
    List<SpeechVoice>? voices,
    this.throwOnInit = false,
  }) : _voices =
           voices ??
           const [
             (name: 'Zira', locale: 'en-US'),
             (name: 'Mark', locale: 'en-US'),
             (name: 'Hortense', locale: 'fr-FR'),
           ];

  final bool starts;
  final bool throwOnInit;
  final List<SpeechVoice> _voices;

  /// Every piece passed to [speak], in order.
  final spoken = <String>[];
  int stops = 0;
  final voicesSet = <SpeechVoice?>[];
  final speedsSet = <double>[];

  VoidCallback? _onDone;
  void Function(String message)? _onError;

  @override
  set onDone(VoidCallback? callback) => _onDone = callback;

  @override
  set onError(void Function(String message)? callback) => _onError = callback;

  /// Reports the end of the piece being read.
  void finish() => _onDone?.call();

  /// Reports a failure.
  void fail([String message = 'boom']) => _onError?.call(message);

  @override
  Future<bool> init() async {
    if (throwOnInit) throw StateError('no engine');
    return starts;
  }

  @override
  Future<List<SpeechVoice>> voices() async => _voices;

  @override
  Future<void> setVoice(SpeechVoice? voice) async => voicesSet.add(voice);

  @override
  Future<void> setSpeed(double multiplier) async => speedsSet.add(multiplier);

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async => stops++;
}
