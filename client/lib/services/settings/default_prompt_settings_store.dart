import '../campaign_prompt_settings.dart';
import '../local_repositories.dart';

/// The default prompt settings that new campaigns copy, kept on the
/// device.
///
/// This store owns the storage key and reads settings saved before #159
/// from their old key, converting them once.
class DefaultPromptSettingsStore {
  const DefaultPromptSettingsStore(this._settings);

  final SettingsRepository _settings;

  /// The saved defaults, or null when none are saved. Throws when they
  /// cannot be read.
  Future<CampaignPromptSettings?> load() async {
    final json = await _read();
    return json == null ? null : CampaignPromptSettings.fromJson(json);
  }

  /// Saves [settings] as the defaults for new campaigns.
  Future<void> save(CampaignPromptSettings settings) =>
      _settings.save(defaultCampaignPromptSettingsKey, settings.toJson());

  /// Saves [models]' choices (story turns, outline, character cards) as the
  /// default models (#510), keeping every other default: tone, rules,
  /// backup, temperature, maximum output tokens and reasoning. Returns the
  /// saved model settings. Throws when the defaults cannot be read or
  /// saved.
  Future<CampaignModelSettings> saveModels(CampaignModelSettings models) async {
    final current = await load() ?? const CampaignPromptSettings();
    final saved = current.modelSettings.withModelsOf(models);
    await save(
      CampaignPromptSettings(
        storyTone: current.storyTone,
        worldRules: current.worldRules,
        customInstructions: current.customInstructions,
        contentBoundaries: current.contentBoundaries,
        promptVersion: current.promptVersion,
        modelSettings: saved,
      ),
    );
    return saved;
  }

  /// The saved defaults in the backend's JSON shape, as sent with a new
  /// campaign; null when none are saved or they cannot be read. Settings
  /// are optional: a campaign without them uses the engine defaults.
  Future<Map<String, dynamic>?> forNewCampaign() async {
    try {
      return await _read();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _read() async {
    final current = await _settings.read<Map<String, dynamic>>(
      defaultCampaignPromptSettingsKey,
    );
    if (current != null) return current;
    final legacy = await _settings.read<Map<String, dynamic>>(
      legacyCampaignPromptSettingsKey,
    );
    return legacy == null ? null : unsetLegacyModelDefaults(legacy);
  }
}
