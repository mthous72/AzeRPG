import '../secure_key_store.dart';
import '../settings/read_aloud_settings_store.dart';
import 'cloud_voice_provider.dart';

/// Whether a cloud voice may be used (#770): a key is saved and the player
/// confirmed sending text to its destination. The one check the dialog, the
/// service and the clip sources share.
class CloudVoiceAccess {
  CloudVoiceAccess(this._keys, this._settings);

  final SecureKeyStore _keys;
  final ReadAloudSettingsStore _settings;

  /// Whether a key is saved for [provider]. Never reads the key itself into
  /// a field; storage that cannot be read counts as no key.
  Future<bool> hasKey(CloudVoiceProvider provider) async {
    try {
      final ids = await _keys.providersWithKeys([provider.keyProviderId]);
      return ids.contains(provider.keyProviderId);
    } catch (_) {
      return false;
    }
  }

  /// Whether [provider] has a key and the player confirmed its destination.
  Future<bool> canUse(CloudVoiceProvider provider) async =>
      _settings.isConfirmed(provider) && await hasKey(provider);
}
