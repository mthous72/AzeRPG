import '../campaign_setting_keys.dart';
import '../local_database_api.dart';
import '../model_router.dart';
import '../openrouter_model_catalog.dart';
import '../settings/default_prompt_settings_store.dart';
import 'campaign_model_settings_service.dart';

/// One task whose choice differs from the default models (#510), with
/// labels such as "Claude Haiku 5.5 (OpenRouter)".
class ModelDifference {
  const ModelDifference({
    required this.task,
    required this.campaign,
    required this.defaults,
  });

  final ModelTask task;

  /// What the campaign uses.
  final String campaign;

  /// What the default models name.
  final String defaults;
}

/// What the play screen's notice shows (#510): the tasks that differ, and
/// the fingerprint of the default models they were compared with.
class DefaultModelsCheck {
  const DefaultModelsCheck({
    required this.differences,
    required this.fingerprint,
  });

  /// The differing tasks, story turns first.
  final List<ModelDifference> differences;

  /// [CampaignModelSettings.modelsFingerprint] of the default models.
  final String fingerprint;
}

/// The default models (#510): the model choices of the default campaign
/// settings, which new campaigns start with, and the play screen's notice
/// when a campaign's own choices differ from them.
///
/// The default models are a setting of this device: a campaign export
/// never carries them (a full backup does, #560), and no file carries
/// "Don't ask for this campaign", kept under [dismissedKey].
class DefaultModelsService {
  DefaultModelsService({
    required DefaultPromptSettingsStore defaults,
    required CampaignModelSettingsService campaigns,
    required ModelRouter router,
    required LocalDatabaseApi database,
    OpenRouterModelCatalog? openRouterModels,
  }) : _defaults = defaults,
       _campaigns = campaigns,
       _router = router,
       _database = database,
       _openRouterModels = openRouterModels;

  final DefaultPromptSettingsStore _defaults;
  final CampaignModelSettingsService _campaigns;
  final ModelRouter _router;
  final LocalDatabaseApi _database;
  final OpenRouterModelCatalog? _openRouterModels;

  /// The settings key that holds the default models' fingerprint when the
  /// player chose "Don't ask for this campaign" for [campaignId].
  static String dismissedKey(String campaignId) =>
      CampaignSettingKeys.defaultsDismissed.of(campaignId);

  /// The differences between [campaignId]'s model choices and the default
  /// models, or null for no notice: no defaults are saved or they cannot be
  /// read; the defaults' story provider cannot play now; the player chose
  /// "Don't ask" against these default models; or nothing compared
  /// differs. Story turns are compared, and the outline and character
  /// cards too when [advanced]. Never throws.
  Future<DefaultModelsCheck?> check(
    String campaignId, {
    required bool advanced,
  }) async {
    try {
      final defaults = (await _defaults.load())?.modelSettings;
      if (defaults == null) return null;
      if (await _router.readiness(defaults.provider) !=
          ProviderReadiness.ready) {
        return null;
      }
      final fingerprint = defaults.modelsFingerprint;
      if (await _dismissed(campaignId) == fingerprint) return null;
      final campaign = await _campaigns.load(campaignId);
      final differences = <ModelDifference>[];
      for (final task in [
        ModelTask.turns,
        if (advanced) ...ModelTask.separate,
      ]) {
        // A task neither names its own choice for follows the story turns,
        // whose line already says how they differ.
        if (task != ModelTask.turns &&
            campaign.tasks[task] == null &&
            defaults.tasks[task] == null) {
          continue;
        }
        final mine = await _effective(campaign, task);
        final theirs = await _effective(defaults, task);
        if (mine != theirs) {
          differences.add(
            ModelDifference(
              task: task,
              campaign: await _label(mine),
              defaults: await _label(theirs),
            ),
          );
        }
      }
      return differences.isEmpty
          ? null
          : DefaultModelsCheck(
              differences: differences,
              fingerprint: fingerprint,
            );
    } catch (_) {
      return null;
    }
  }

  /// Writes the default models' choices to [campaignId] (from its next
  /// turn, logged as `campaign_model_changed`), keeping its backup,
  /// temperature, maximum output tokens and reasoning. Returns whether
  /// anything changed. Throws a [CampaignModelSettingsException] when the
  /// campaign is not on this device.
  Future<bool> useDefaults(String campaignId) async {
    final defaults =
        (await _defaults.load())?.modelSettings ??
        const CampaignModelSettings();
    final current = await _campaigns.load(campaignId);
    return _campaigns.set(campaignId, current.withModelsOf(defaults));
  }

  /// Remembers that the player does not want the notice for [campaignId]
  /// until the default models change from those [check] compared.
  Future<void> dontAsk(String campaignId, DefaultModelsCheck check) =>
      _database.putSetting(dismissedKey(campaignId), check.fingerprint);

  /// Saves [models]' choices as the default models, keeping the defaults'
  /// other settings.
  Future<CampaignModelSettings> makeDefaults(CampaignModelSettings models) =>
      _defaults.saveModels(models);

  Future<String?> _dismissed(String campaignId) async {
    try {
      return await _database.getSetting<String>(dismissedKey(campaignId));
    } catch (_) {
      return null;
    }
  }

  /// The provider and resolved model [task] uses with [settings], by the
  /// rules of [ModelRouter.resolve]: the outline falls back to the story
  /// turns' choice, character cards to the story turns' provider with its
  /// default model. A null model is that provider's default; one that
  /// cannot be resolved stays null.
  Future<ModelChoice> _effective(
    CampaignModelSettings settings,
    ModelTask task,
  ) async {
    final own = task == ModelTask.turns ? null : settings.tasks[task];
    final choice =
        own ??
        (task == ModelTask.characters
            ? ModelChoice(provider: settings.provider)
            : settings.turns);
    return ModelChoice(
      provider: choice.provider,
      model: choice.model ?? await _router.defaultModelOf(choice.provider),
    );
  }

  /// "`<model> on <provider>`", named without the network.
  Future<String> _label(ModelChoice choice) async {
    final provider = await _router.providerName(choice.provider);
    final model = choice.model;
    if (model == null) return 'the default model on $provider';
    return '${await _modelName(choice.provider, model)} on $provider';
  }

  Future<String> _modelName(String providerId, String modelId) async {
    if (providerId == openRouterProviderId) {
      try {
        final cached = await _openRouterModels?.cached();
        if (cached?.find(modelId) case final model?) return model.name;
      } catch (_) {
        // The ID is name enough.
      }
    }
    return _router.modelNameOf(providerId, modelId);
  }
}
