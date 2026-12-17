import 'package:flutter/foundation.dart';

import '../local_database.dart';
import '../speech/cloud_voice_provider.dart';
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
/// voice: voices differ from one device to another. The voice provider
/// (#770), its voices and the confirmations stay out of backups too: a
/// restore must not start sending text to a provider.
class ReadAloudSettingsStore extends ChangeNotifier {
  ReadAloudSettingsStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings keys. Global, not per campaign.
  static const voiceKey = 'read_aloud_voice';
  static const speedKey = 'read_aloud_speed';
  static const autoKey = 'read_aloud_auto';

  /// The voice provider (#770): `device`, `gemini` or `elevenlabs`.
  static const providerKey = 'read_aloud_provider';

  /// The chosen cloud voice of each provider, `{providerId: voiceId}`.
  static const cloudVoicesKey = 'read_aloud_cloud_voices';

  /// The destinations the player confirmed sending text to.
  static const cloudConfirmedKey = 'read_aloud_cloud_confirmed';

  SpeechVoice? _voice;
  int _speed = ReadAloudSpeed.standard;
  bool _autoRead = false;
  CloudVoiceProvider? _provider;
  Map<String, String> _cloudVoices = const {};
  Set<String> _confirmed = const {};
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

  /// The cloud voice provider, or null for the device's voices (#770).
  CloudVoiceProvider? get provider => _provider;

  /// The voice chosen for [provider], or null.
  String? cloudVoice(CloudVoiceProvider provider) => _cloudVoices[provider.id];

  /// Whether the player confirmed sending text to [provider]'s current
  /// destination.
  bool isConfirmed(CloudVoiceProvider provider) =>
      _confirmed.contains(provider.destination);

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
    final provider = await _get(providerKey);
    final voices = await _get(cloudVoicesKey);
    final confirmed = await _get(cloudConfirmedKey);
    if (_disposed) return;
    if (!_setByPlayer.contains(providerKey)) {
      _provider = CloudVoiceProvider.byId(provider);
    }
    if (!_setByPlayer.contains(cloudVoicesKey)) {
      _cloudVoices = {
        if (voices is Map)
          for (final entry in voices.entries)
            if (entry.key is String && entry.value is String)
              entry.key as String: entry.value as String,
      };
    }
    if (!_setByPlayer.contains(cloudConfirmedKey)) {
      _confirmed = {
        if (confirmed is List)
          for (final item in confirmed)
            if (item is String) item,
      };
    }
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

  /// Chooses [provider], or the device's voices for null, and saves it.
  Future<void> setProvider(CloudVoiceProvider? provider) {
    _setByPlayer.add(providerKey);
    _provider = provider;
    notifyListeners();
    return _database.putSetting(providerKey, provider?.id ?? 'device');
  }

  /// Chooses [voiceId] for [provider], or its default for null.
  Future<void> setCloudVoice(CloudVoiceProvider provider, String? voiceId) {
    _setByPlayer.add(cloudVoicesKey);
    _cloudVoices = {..._cloudVoices};
    if (voiceId == null) {
      _cloudVoices.remove(provider.id);
    } else {
      _cloudVoices[provider.id] = voiceId;
    }
    notifyListeners();
    return _database.putSetting(cloudVoicesKey, _cloudVoices);
  }

  /// Records that the player confirmed sending text to [provider]'s
  /// destination.
  Future<void> confirm(CloudVoiceProvider provider) {
    _setByPlayer.add(cloudConfirmedKey);
    _confirmed = {..._confirmed, provider.destination};
    notifyListeners();
    return _database.putSetting(cloudConfirmedKey, _confirmed.toList());
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
