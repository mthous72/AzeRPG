import '../../engine/engine.dart' show EngineRules;
import '../local_repositories.dart';

/// The default engine rules new D&D 5e campaigns start with (#683), kept
/// on the device beside the default house rules and under their own key,
/// so the engine's prompt settings are unchanged.
///
/// The new campaign page starts its Engine rules from them; the player may
/// change them, and the campaign keeps its own copy. Changing the default
/// never changes a campaign already made, and a Story (no dice) campaign
/// has no engine rules at all.
class DefaultEngineRulesStore {
  const DefaultEngineRulesStore(this._settings);

  /// The setting's key. Its value is the rules that differ from the 5e
  /// rules, as [EngineRules.toJson] writes them.
  static const key = 'default_engine_rules';

  final SettingsRepository _settings;

  /// The saved default; the 5e rules when none is saved or it cannot be
  /// read.
  Future<EngineRules> load() async {
    try {
      return EngineRules.fromJson(await _settings.read<Object>(key));
    } catch (_) {
      return EngineRules.standard;
    }
  }

  /// Saves [rules] as the default. The 5e rules are not written when no
  /// default was ever saved, so the settings stay as they were.
  Future<void> save(EngineRules rules) async {
    if (rules.isStandard && await _settings.read<Object>(key) == null) return;
    await _settings.save(key, rules.toJson());
  }
}
