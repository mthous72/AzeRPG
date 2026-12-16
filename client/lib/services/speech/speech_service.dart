import 'dart:async';

import 'package:flutter/foundation.dart';

import '../settings/read_aloud_settings_store.dart';
import 'speech_engine.dart';
import 'speech_text.dart';

/// Reads narration aloud in a device voice (#769): one passage at a time,
/// in pieces the engine accepts, with the voice and speed of
/// [ReadAloudSettingsStore].
///
/// Its state never waits on the engine alone. A piece ends at the first of:
/// the engine reporting its end, the engine reporting an error (which ends
/// the passage), or a safety timeout well past how long the piece should
/// take. [stop] resets the state at once, and anything the engine reports
/// for a stopped passage is ignored.
class SpeechService extends ChangeNotifier {
  SpeechService({
    required SpeechEngine engine,
    required ReadAloudSettingsStore settings,
    bool supported = true,
    Duration Function(String text, double speed)? timeoutFor,
    this.staleDone = const Duration(milliseconds: 250),
  })  : _engine = engine,
        _settings = settings,
        _supported = supported,
        _timeoutFor = timeoutFor ?? safetyTimeout {
    _engine.onDone = _pieceDone;
    _engine.onError = _pieceFailed;
    _autoRead = _settings.autoRead;
    _settings.addListener(_settingsChanged);
  }

  /// A reported end this soon after a piece started belongs to a piece
  /// stopped before it: Windows can report an end late (#769).
  final Duration staleDone;

  final SpeechEngine _engine;
  final ReadAloudSettingsStore _settings;
  final bool _supported;
  final Duration Function(String text, double speed) _timeoutFor;

  /// How long a piece may take before it is treated as finished: twice the
  /// time at 150 words a minute times [speed], plus five seconds.
  static Duration safetyTimeout(String text, double speed) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    final seconds = words / (150 * speed) * 60;
    return Duration(milliseconds: (seconds * 2000).round() + 5000);
  }

  Future<bool>? _ready;
  bool _available = false;
  List<SpeechVoice> _voices = const [];
  String? _playingKey;
  List<String> _pieces = const [];
  int _next = 0;
  int _generation = 0;
  Timer? _timer;
  bool _disposed = false;
  bool _wasAuto = false;
  bool _autoRead = false;
  final Stopwatch _sinceSpeak = Stopwatch();

  /// Whether the device can read aloud. False until [ensureReady] finds an
  /// engine with at least one voice.
  bool get available => _available;

  /// The engine's voices, as [ensureReady] found them.
  List<SpeechVoice> get voices => _voices;

  /// The passage being read, as given to [play]. Null when none is.
  String? get playingKey => _playingKey;

  /// Starts the engine and reads its voices, once. Never fails: an engine
  /// that is missing or fails to start leaves [available] false.
  Future<bool> ensureReady() => _ready ??= _start();

  Future<bool> _start() async {
    if (!_supported) return false;
    try {
      if (!await _engine.init()) return false;
      _voices = await _engine.voices();
      _available = _voices.isNotEmpty;
    } catch (error) {
      debugPrint('read aloud unavailable: $error');
      _available = false;
    }
    if (!_disposed) notifyListeners();
    return _available;
  }

  /// Reads [narration] aloud as the passage [key], stopping any other. Does
  /// nothing when read-aloud is unavailable or the text has no words.
  Future<void> play(String key, String narration) =>
      _play(key, narration, auto: false);

  /// Reads a new reply because **Read new replies aloud** is on.
  Future<void> playAuto(String key, String narration) =>
      _play(key, narration, auto: true);

  Future<void> _play(String key, String narration, {required bool auto}) async {
    if (!await ensureReady() || _disposed) return;
    final pieces = speechChunks(speechText(narration));
    if (pieces.isEmpty) return;
    await _halt();
    final generation = ++_generation;
    _playingKey = key;
    _wasAuto = auto;
    _pieces = pieces;
    _next = 0;
    notifyListeners();
    try {
      await _engine.setVoice(_voiceToUse());
      await _engine.setSpeed(_settings.speed);
    } catch (error) {
      debugPrint('read aloud settings not applied: $error');
    }
    if (generation != _generation) return;
    await _speakNext(generation);
  }

  /// The saved voice when the engine still offers it, otherwise null (the
  /// engine's default).
  SpeechVoice? _voiceToUse() {
    final saved = _settings.voice;
    return saved != null && _voices.contains(saved) ? saved : null;
  }

  Future<void> _speakNext(int generation) async {
    if (generation != _generation || _disposed) return;
    if (_next >= _pieces.length) {
      _finish();
      return;
    }
    final piece = _pieces[_next++];
    _timer?.cancel();
    _timer = Timer(_timeoutFor(piece, _settings.speed), () {
      if (generation != _generation) return;
      debugPrint('read aloud: no end reported, moving on');
      unawaited(_engine.stop().catchError((Object _) {}));
      unawaited(_speakNext(generation));
    });
    _sinceSpeak
      ..reset()
      ..start();
    try {
      await _engine.speak(piece);
    } catch (error) {
      if (generation == _generation) _pieceFailed('$error');
    }
  }

  void _pieceDone() {
    if (_playingKey == null || _sinceSpeak.elapsed < staleDone) return;
    unawaited(_speakNext(_generation));
  }

  void _pieceFailed(String message) {
    if (_playingKey == null) return;
    debugPrint('read aloud failed: $message');
    _generation++;
    _finish();
  }

  void _finish() {
    _timer?.cancel();
    _timer = null;
    _pieces = const [];
    if (_playingKey == null) return;
    _playingKey = null;
    if (!_disposed) notifyListeners();
  }

  /// Stops reading. Safe to call when nothing is read.
  Future<void> stop() async {
    if (_playingKey == null) return;
    await _halt();
  }

  Future<void> _halt() async {
    _generation++;
    final was = _playingKey;
    _finish();
    if (was == null) return;
    try {
      await _engine.stop();
    } catch (error) {
      debugPrint('read aloud: stop failed: $error');
    }
  }

  /// Reads [sample] with the current settings, as **Try it** does.
  Future<void> preview(String sample) => play('preview', sample);

  void _settingsChanged() {
    // Turning Read new replies aloud off stops what is read.
    final was = _autoRead;
    _autoRead = _settings.autoRead;
    if (was && !_autoRead && _playingKey != null) unawaited(stop());
  }

  /// Whether the passage being read was started by Read new replies aloud.
  @visibleForTesting
  bool get playingAuto => _playingKey != null && _wasAuto;

  @override
  void dispose() {
    _disposed = true;
    _settings.removeListener(_settingsChanged);
    _generation++;
    _timer?.cancel();
    if (_playingKey != null) {
      unawaited(_engine.stop().catchError((Object _) {}));
    }
    _engine.onDone = null;
    _engine.onError = null;
    super.dispose();
  }
}
