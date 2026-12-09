/// Default prompt settings that new campaigns copy when they are created.
///
/// The JSON shape matches the backend's `CampaignPromptSettings`, so a stored
/// value can be sent unchanged as `prompt_settings` when creating a campaign.
library;

/// Settings key for the defaults in the local settings table.
const defaultCampaignPromptSettingsKey = 'default_campaign_prompt_settings_v2';

/// Where the defaults were kept before #159, when a model setting equal to
/// the default meant "use the default". Read once if the new key is empty.
const legacyCampaignPromptSettingsKey = 'default_campaign_prompt_settings';

// The model-setting defaults before #159, fixed because they describe
// stored data.
const _legacyModelDefaults = <String, Object>{
  'model': 'openai/gpt-4o-mini',
  'temperature': 0.7,
  'max_output_tokens': 2048,
};

/// Settings saved under [legacyCampaignPromptSettingsKey], with model
/// settings that equal the old defaults set to null ("use the default"), so
/// they keep meaning what they meant when they were saved.
Map<String, dynamic> unsetLegacyModelDefaults(Map<String, dynamic> settings) {
  final model = settings['model_settings'];
  if (model is! Map<String, dynamic>) return settings;
  return {
    ...settings,
    'model_settings': {
      for (final entry in model.entries)
        entry.key:
            _legacyModelDefaults[entry.key] == entry.value ? null : entry.value,
    },
  };
}

// Defaults and limits mirror the backend's. A campaign that leaves a model
// setting null uses the server's setting in backend mode, and these in
// direct mode.
const defaultModel = 'openai/gpt-4o-mini';
const defaultTemperature = 0.7;
const defaultMaxOutputTokens = 2048;

/// A rough token count for display, about four characters per token, as the
/// backend's prompt preview estimates it.
int estimateTokens(String text) => text.length ~/ 4 < 1 ? 1 : text.length ~/ 4;
const minTemperature = 0.0;
const maxTemperature = 2.0;
const minOutputTokens = 128;
const maxOutputTokensLimit = 32768;

/// A campaign's model choices. Null means "use the default"; any value,
/// including one equal to the default, is the player's choice.
class CampaignModelSettings {
  const CampaignModelSettings({
    this.model,
    this.temperature,
    this.maxOutputTokens,
  });

  factory CampaignModelSettings.fromJson(Map<String, dynamic> json) {
    final model = json['model'] as String?;
    return CampaignModelSettings(
      model: model == null || model.trim().isEmpty ? null : model,
      temperature: (json['temperature'] as num?)?.toDouble(),
      maxOutputTokens: (json['max_output_tokens'] as num?)?.toInt(),
    );
  }

  final String? model;
  final double? temperature;
  final int? maxOutputTokens;

  Map<String, dynamic> toJson() => {
        'model': model,
        'temperature': temperature,
        'max_output_tokens': maxOutputTokens,
      };
}

class CampaignPromptSettings {
  const CampaignPromptSettings({
    this.storyTone = '',
    this.worldRules = '',
    this.customInstructions = '',
    this.contentBoundaries = '',
    this.modelSettings = const CampaignModelSettings(),
    this.promptVersion = 1,
  });

  factory CampaignPromptSettings.fromJson(Map<String, dynamic> json) {
    final model = json['model_settings'];
    return CampaignPromptSettings(
      storyTone: json['story_tone'] as String? ?? '',
      worldRules: json['world_rules'] as String? ?? '',
      customInstructions: json['custom_instructions'] as String? ?? '',
      contentBoundaries: json['content_boundaries'] as String? ?? '',
      modelSettings: model is Map<String, dynamic>
          ? CampaignModelSettings.fromJson(model)
          : const CampaignModelSettings(),
      promptVersion: (json['prompt_version'] as num?)?.toInt() ?? 1,
    );
  }

  final String storyTone;
  final String worldRules;
  final String customInstructions;
  final String contentBoundaries;
  final CampaignModelSettings modelSettings;
  final int promptVersion;

  Map<String, dynamic> toJson() => {
        'story_tone': storyTone,
        'world_rules': worldRules,
        'custom_instructions': customInstructions,
        'content_boundaries': contentBoundaries,
        'model_settings': modelSettings.toJson(),
        'prompt_version': promptVersion,
      };
}
