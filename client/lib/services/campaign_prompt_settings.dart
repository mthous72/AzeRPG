/// Default prompt settings that new campaigns copy when they are created.
///
/// The JSON shape matches the backend's `CampaignPromptSettings`, so a stored
/// value can be sent unchanged as `prompt_settings` when creating a campaign.
library;

/// Settings key for the defaults in the local settings table.
const defaultCampaignPromptSettingsKey = 'default_campaign_prompt_settings';

// Limits mirror the backend's ModelSettings validation.
const minTemperature = 0.0;
const maxTemperature = 2.0;
const minOutputTokens = 128;
const maxOutputTokensLimit = 32768;

class CampaignModelSettings {
  const CampaignModelSettings({
    this.model = 'openai/gpt-4o-mini',
    this.temperature = 0.7,
    this.maxOutputTokens = 2048,
  });

  factory CampaignModelSettings.fromJson(Map<String, dynamic> json) {
    const defaults = CampaignModelSettings();
    return CampaignModelSettings(
      model: json['model'] as String? ?? defaults.model,
      temperature:
          (json['temperature'] as num?)?.toDouble() ?? defaults.temperature,
      maxOutputTokens: (json['max_output_tokens'] as num?)?.toInt() ??
          defaults.maxOutputTokens,
    );
  }

  final String model;
  final double temperature;
  final int maxOutputTokens;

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
