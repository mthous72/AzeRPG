import 'package:flutter/foundation.dart';

import '../local_database.dart';
import '../speech/speech_engine.dart';

/// The read-aloud speed steps (#769), in percent of normal speed. The same
/// on every platform, so a backup restores the same speed anywhere.
abstract final class ReadAloudSpeed {
  static const steps = [75, 100, 125, 150];
  static const standard = 100;

  /// Whether [value] is a speed as saved.
  static bool isStep(Object? value) => value is int && steps.contains(value);
}

/// How narration is read aloud on this device (#769): the voice, the speed
/// and **Read new replies aloud**.
///
/// One setting of this device, used by every campaign, kept in the local
/// database's settings so it survives a restart. It is not part of any
/// campaign. A full backup (#560) carries the speed and the toggle, not the
/// voice: voices differ from one device to another.
class ReadAloudSettingsStore extends ChangeNotifier {
  ReadAloudSettingsStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings keys. Global, not per campaign.
  static const voiceKey = 'read_aloud_voice';
  static const speedKey = 'read_aloud_speed';
  static const autoKey = 'read_aloud_auto';

  SpeechVoice? _voice;
  int _speed = ReadAloudSpeed.standard;
  bool _autoRead = false;
  final Set<String> _setByPlayer = {};
  bool _disposed = false;
  Future<void>? _loading;

  /// The chosen voice, or null for the device's default.
  SpeechVoice? get voice => _voice;

  /// The speed in percent, one of [ReadAloudSpeed.steps].
  int get speedPercent => _speed;

  /// The speed as a multiplier, 1.0 being normal.
  double get speed => _speed / 100;

  /// Whether each new reply is read aloud once it has finished. Off until
  /// the player turns it on.
  bool get autoRead => _autoRead;

  /// Reads the saved settings once; later calls return the same future. It
  /// never fails: anything unreadable is the default. A setting changed
  /// before the read finishes wins over it.
  Future<void> load() => _loading ??= _read();

  /// Reads the saved settings again, after a restore from a backup (#560).
  Future<void> reload() {
    _setByPlayer.clear();
    return _loading = _read();
  }

  Future<Object?> _get(String key) async {
    try {
      return await _database.getSetting<Object>(key);
    } catch (error) {
      debugPrint('read aloud setting $key unreadable: $error');
      return null;
    }
  }

  Future<void> _read() async {
    final voice = await _get(voiceKey);
    final speed = await _get(speedKey);
    final auto = await _get(autoKey);
    if (_disposed) return;
    if (!_setByPlayer.contains(voiceKey)) _voice = _voiceFrom(voice);
    if (!_setByPlayer.contains(speedKey)) {
      _speed = ReadAloudSpeed.isStep(speed)
          ? speed! as int
          : ReadAloudSpeed.standard;
    }
    if (!_setByPlayer.contains(autoKey)) _autoRead = auto == true;
    notifyListeners();
  }

  static SpeechVoice? _voiceFrom(Object? stored) {
    if (stored case {
      'name': final String name,
      'locale': final String locale,
    }) {
      return (name: name, locale: locale);
    }
    return null;
  }

  /// Chooses [voice], or the device's default for null, and saves it.
  Future<void> setVoice(SpeechVoice? voice) {
    _setByPlayer.add(voiceKey);
    _voice = voice;
    notifyListeners();
    return _database.putSetting(
      voiceKey,
      voice == null
          ? const <String, Object>{}
          : {'name': voice.name, 'locale': voice.locale},
    );
  }

  /// Sets the speed to [percent], one of [ReadAloudSpeed.steps], and saves
  /// it.
  Future<void> setSpeed(int percent) {
    assert(ReadAloudSpeed.steps.contains(percent));
    _setByPlayer.add(speedKey);
    _speed = percent;
    notifyListeners();
    return _database.putSetting(speedKey, percent);
  }

  /// Turns **Read new replies aloud** on or off and saves it.
  Future<void> setAutoRead(bool on) {
    _setByPlayer.add(autoKey);
    _autoRead = on;
    notifyListeners();
    return _database.putSetting(autoKey, on);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
