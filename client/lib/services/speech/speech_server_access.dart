import '../secure_key_store.dart';
import '../settings/read_aloud_settings_store.dart';
import 'speech_server_profile.dart';

/// The one check for the player's own speech server (#815), shared by the
/// settings, the speech service and the clip source, and the speech server's
/// key. The key is stored under [speechServerKeyId], apart from every story
/// provider's key.
class SpeechServerAccess {
  SpeechServerAccess(this._keys, this._settings);

  final SecureKeyStore _keys;
  final ReadAloudSettingsStore _settings;

  /// Whether text may be sent to the server now: chosen, complete and the
  /// player confirmed its address.
  bool get canUse => _settings.serverReady;

  /// Reads the key for one request. Null when none is saved or storage
  /// cannot be read: a server that needs no key then works, and one that
  /// does answers 401.
  Future<String?> readKey() async {
    try {
      return await _keys.readProviderKey(speechServerKeyId);
    } catch (_) {
      return null;
    }
  }

  /// Whether a key is saved. Never reads the key into a field.
  Future<bool> hasKey() async {
    try {
      final ids = await _keys.providersWithKeys([speechServerKeyId]);
      return ids.contains(speechServerKeyId);
    } catch (_) {
      return false;
    }
  }

  Future<void> saveKey(String key) =>
      _keys.writeProviderKey(speechServerKeyId, key);

  Future<void> removeKey() => _keys.deleteProviderKey(speechServerKeyId);
}
