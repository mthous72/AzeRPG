import '../../engine/engine.dart' show cleanHouseRules;
import '../local_repositories.dart';

/// The default house rules new campaigns start with (#670), kept on the
/// device beside the default campaign settings but under their own key, so
/// the engine's prompt settings are unchanged.
///
/// The new campaign page fills its House rules box from them; the player
/// may edit or clear it, and the campaign keeps its own copy. Changing the
/// default never changes a campaign already made.
class DefaultHouseRulesStore {
  const DefaultHouseRulesStore(this._settings);

  /// The setting's key. Its value is the house rules as text.
  static const key = 'default_house_rules';

  final SettingsRepository _settings;

  /// The saved default, cleaned as a campaign's house rules are; empty when
  /// none is saved or it cannot be read.
  Future<String> load() async {
    try {
      return cleanHouseRules(await _settings.read<Object>(key));
    } catch (_) {
      return '';
    }
  }

  /// Saves [rules], cleaned, as the default. Empty rules are not written
  /// when no default was ever saved, so the settings stay as they were.
  Future<void> save(String rules) async {
    final cleaned = cleanHouseRules(rules);
    if (cleaned.isEmpty && await _settings.read<Object>(key) == null) return;
    await _settings.save(key, cleaned);
  }
}
