/// Default prompt settings that new campaigns copy when they are created.
///
/// The JSON shape matches the backend's `CampaignPromptSettings`, so a stored
/// value can be sent unchanged as `prompt_settings` when creating a campaign.
library;

import 'dart:convert';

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
        entry.key: _legacyModelDefaults[entry.key] == entry.value
            ? null
            : entry.value,
    },
  };
}

/// The default models before #1192 and before #1478.
const haikuDefaultModel = 'anthropic/claude-haiku-5.5';
const qwen4DefaultModel = 'qwen/qwen4-35b-a3b';

/// What a blank OpenRouter model choice meant before each change of the
/// default, by the first database schema after the change. Those versions'
/// upgrades write the model into what was saved until then.
const previousDefaultModels = {
  16: haikuDefaultModel, // #1192
  17: qwen4DefaultModel, // #1478
};

/// The model a blank OpenRouter choice meant in a database at [schema], or
/// null when it still means [defaultModel].
String? previousDefaultModelAt(int schema) {
  for (final MapEntry(key: changed, value: model)
      in previousDefaultModels.entries) {
    if (schema < changed) return model;
  }
  return null;
}

/// A campaign's stored `prompt_settings` from before a change of the default
/// model, with every blank OpenRouter choice naming [model], the default of
/// then, so its story goes on with the model it was played on. Named models
/// and other providers' choices are kept. Settings that are not a map are
/// returned as they are.
Object? pinPreviousDefault(Object? promptSettings, String model) => _pinned(
  promptSettings ?? const <String, dynamic>{},
  model,
  const ['backup', 'nsfw_fallback'],
  story: true,
);

/// The saved default settings from before such a change, with a blank
/// OpenRouter backup or refusal fallback naming [model]: as the new default
/// it could be the very model it stands in for. The default models
/// themselves stay blank, so new campaigns get the new default.
Object? pinPreviousDefaultBackups(Object? settings, String model) =>
    _pinned(settings, model, const ['backup', 'nsfw_fallback'], story: false);

Object? _pinned(
  Object? settings,
  String model,
  List<String> spares, {
  required bool story,
}) {
  if (settings is! Map) return settings;
  final stored = settings['model_settings'] ?? const <String, dynamic>{};
  if (stored is! Map) return settings;
  bool blank(Object? choice) =>
      choice is Map &&
      providerIdOf(choice['provider']) == openRouterProviderId &&
      _modelOf(choice['model']) == null;
  Map<String, dynamic> pin(Object? choice) => {
    ...Map<String, dynamic>.from(choice! as Map),
    'model': model,
  };
  final tasks = stored['tasks'];
  final changed = <String, dynamic>{
    if (story && blank(stored)) 'model': model,
    for (final spare in spares)
      if (blank(stored[spare])) spare: pin(stored[spare]),
    if (story && tasks is Map && tasks.values.any(blank))
      'tasks': {
        for (final MapEntry(:key, :value) in tasks.entries)
          '$key': blank(value) ? pin(value) : value,
      },
  };
  return changed.isEmpty
      ? settings
      : {
          ...Map<String, dynamic>.from(settings),
          'model_settings': {...Map<String, dynamic>.from(stored), ...changed},
        };
}

// Defaults and limits mirror the backend's. A campaign that leaves a model
// setting null uses these in direct mode. The model is not the backend's:
// Claude Haiku 5.5 replaced gpt-4o-mini on 2026-12-11, Qwen4 35B A3B replaced
// it on 2026-12-25 (#1192), and DeepSeek V4.1 Flash replaced that on
// 2026-12-31 (#1478). It names one release, the one the playtests used, so
// OpenRouter cannot move stories to another.
const defaultModel = 'deepseek/deepseek-v4.1-flash-1214';

/// [defaultModel] as players know it.
const defaultModelName = 'DeepSeek V4.1 Flash 1214';
const defaultTemperature = 0.7;
const defaultMaxOutputTokens = 2048;

const minTemperature = 0.0;
const maxTemperature = 2.0;
const minOutputTokens = 128;
const maxOutputTokensLimit = 32768;

/// The provider a model choice uses when it names none: every choice saved
/// before #446 was an OpenRouter model ID, so a missing provider is
/// OpenRouter, now and later.
const openRouterProviderId = 'openrouter';

/// What a model is chosen for (#446). Story turns, with their opening, the
/// story map and anything else a campaign asks a model, use the campaign's
/// own choice; a turn's rules check, the outline and character cards may each
/// have their own.
enum ModelTask {
  turns,

  /// The request before each turn's story: what to roll, who attacks, and
  /// what the last narration changed.
  checks,
  outline,
  characters;

  /// The tasks that may name their own provider and model.
  static const separate = [checks, outline, characters];
}

/// A provider and one of its models (#446). A null [model] is the
/// provider's default: OpenRouter's [defaultModel], or another provider's
/// first free model in the bundled catalog.
class ModelChoice {
  const ModelChoice({this.provider = openRouterProviderId, this.model});

  /// [json] as a choice, or null when it is not one. A provider that is
  /// missing or not a valid ID reads as OpenRouter.
  static ModelChoice? tryParse(Object? json) {
    if (json is! Map) return null;
    return ModelChoice(
      provider: providerIdOf(json['provider']),
      model: _modelOf(json['model']),
    );
  }

  final String provider;
  final String? model;

  bool get isOpenRouter => provider == openRouterProviderId;

  Map<String, dynamic> toJson() => {'provider': provider, 'model': model};

  @override
  bool operator ==(Object other) =>
      other is ModelChoice &&
      other.provider == provider &&
      other.model == model;

  @override
  int get hashCode => Object.hash(provider, model);

  @override
  String toString() => '$provider:${model ?? 'default'}';
}

/// A stored provider ID, or OpenRouter when it is missing or not an ID a
/// provider can have (the rule of `InferenceProvider.idPattern`).
String providerIdOf(Object? stored) =>
    stored is String && _providerId.hasMatch(stored)
    ? stored
    : openRouterProviderId;

final _providerId = RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$');

/// A stored model ID, or null for the default: blank, or longer than the
/// engine accepts for a campaign's model.
String? _modelOf(Object? stored) {
  final model = stored is String ? stored.trim() : '';
  return model.isEmpty || model.length > 200 ? null : model;
}

/// A campaign's model choices. Null means "use the default"; any value,
/// including one equal to the default, is the player's choice.
///
/// [provider] and [model] are the campaign's own choice, for its story
/// turns (#446). [tasks] holds the tasks that use another provider or
/// model; a task not in it uses the campaign's choice. [backup] is the
/// provider and model story turns switch to, once, when the campaign's
/// own reports a free limit (#448). The JSON leaves `provider` out for
/// OpenRouter, `tasks` out when it is empty and `backup` out when there is
/// none, so a campaign that only uses OpenRouter is stored as it was before
/// #446.
class CampaignModelSettings {
  const CampaignModelSettings({
    this.model,
    this.temperature,
    this.maxOutputTokens,
    this.provider = openRouterProviderId,
    this.tasks = const {},
    this.backup,
    this.nsfwFallback,
    this.reasoning = false,
  });

  factory CampaignModelSettings.fromJson(Map<String, dynamic> json) {
    final model = json['model'] as String?;
    final tasks = json['tasks'];
    return CampaignModelSettings(
      model: model == null || model.trim().isEmpty ? null : model,
      temperature: (json['temperature'] as num?)?.toDouble(),
      maxOutputTokens: (json['max_output_tokens'] as num?)?.toInt(),
      provider: providerIdOf(json['provider']),
      tasks: {
        if (tasks is Map)
          for (final task in ModelTask.separate)
            task: ?ModelChoice.tryParse(tasks[task.name]),
      },
      backup: ModelChoice.tryParse(json['backup']),
      nsfwFallback: ModelChoice.tryParse(json['nsfw_fallback']),
      reasoning: json['reasoning'] == true,
    );
  }

  final String? model;
  final double? temperature;
  final int? maxOutputTokens;

  /// The provider of [model], for the campaign's story turns.
  final String provider;

  /// The tasks with a choice of their own. Only [ModelTask.separate] tasks
  /// are kept. A backup provider and model (#448) can be kept the same way.
  final Map<ModelTask, ModelChoice> tasks;

  /// The backup for story turns (#448), or null for none. Older apps ignore
  /// it and play on [provider] alone.
  final ModelChoice? backup;

  /// The fallback for story turns a model refuses (#699), or null for none:
  /// used once, and only for a refusal, never for a free limit or an outage
  /// (that is [backup]'s). Older apps ignore it.
  final ModelChoice? nsfwFallback;

  /// Whether a model that reasons before it answers may reason as it
  /// likes on story turns (#481). Off by default: it is asked to reason as
  /// little as it can, so the output limit goes to the story. Older apps
  /// ignore it.
  final bool reasoning;

  /// The campaign's own choice, for its story turns.
  ModelChoice get turns => ModelChoice(provider: provider, model: model);

  /// The choice [task] uses: its own, or the campaign's.
  ModelChoice choiceFor(ModelTask task) => tasks[task] ?? turns;

  /// A copy with [provider], [tasks] and [backup] replaced when given.
  /// [backup] is a [ModelChoice] or null for none; leave it out to keep
  /// this one's.
  CampaignModelSettings copyWith({
    String? provider,
    Map<ModelTask, ModelChoice>? tasks,
    Object? backup = _keep,
    Object? nsfwFallback = _keep,
    bool? reasoning,
  }) => CampaignModelSettings(
    model: model,
    temperature: temperature,
    maxOutputTokens: maxOutputTokens,
    provider: provider ?? this.provider,
    tasks: tasks ?? this.tasks,
    backup: identical(backup, _keep) ? this.backup : backup as ModelChoice?,
    nsfwFallback: identical(nsfwFallback, _keep)
        ? this.nsfwFallback
        : nsfwFallback as ModelChoice?,
    reasoning: reasoning ?? this.reasoning,
  );

  static const _keep = Object();

  /// These settings with [other]'s model choices (#510): its story-turns
  /// provider and model and its outline and character-card choices. This
  /// one's backup, temperature, maximum output tokens and reasoning are
  /// kept.
  CampaignModelSettings withModelsOf(CampaignModelSettings other) =>
      CampaignModelSettings(
        model: other.model,
        provider: other.provider,
        tasks: other.tasks,
        temperature: temperature,
        maxOutputTokens: maxOutputTokens,
        backup: backup,
        nsfwFallback: nsfwFallback,
        reasoning: reasoning,
      );

  /// The model choices alone, as JSON with a stable key order: what "Don't
  /// ask for this campaign" remembers (#510).
  String get modelsFingerprint => jsonEncode({
    'provider': provider,
    'model': model,
    'tasks': {
      for (final task in ModelTask.separate)
        if (tasks[task] case final choice?) task.name: choice.toJson(),
    },
  });

  Map<String, dynamic> toJson() => {
    'model': model,
    'temperature': temperature,
    'max_output_tokens': maxOutputTokens,
    if (provider != openRouterProviderId) 'provider': provider,
    if (tasks.isNotEmpty)
      'tasks': {
        for (final task in ModelTask.separate)
          if (tasks[task] case final choice?) task.name: choice.toJson(),
      },
    if (backup case final backup?) 'backup': backup.toJson(),
    if (nsfwFallback case final fallback?) 'nsfw_fallback': fallback.toJson(),
    if (reasoning) 'reasoning': true,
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
