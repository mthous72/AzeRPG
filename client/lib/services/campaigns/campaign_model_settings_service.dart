import '../campaign_prompt_settings.dart';
import 'campaign_row_repository.dart';
import '../context_fit.dart';
import '../crash/turn_events.dart';
import '../diagnostic_logger.dart';
import '../engine_campaign.dart';
import '../json_coerce.dart';
import '../local_database.dart';
import '../model_profiles.dart';
import 'campaign_cards.dart';

export '../campaign_prompt_settings.dart'
    show CampaignModelSettings, ModelChoice, ModelTask;

class CampaignModelSettingsException implements Exception {
  const CampaignModelSettingsException(this.message);

  /// Safe to show the player.
  final String message;

  @override
  String toString() => message;
}

/// Reads and changes the model settings of the campaigns on this device
/// (#334). A change applies from the campaign's next turn; turns already
/// played are not changed.
class CampaignModelSettingsService {
  CampaignModelSettingsService(
    this._database, {
    this._logger = const DiagnosticLogger(),
  });

  final LocalDatabaseApi _database;
  late final _rows = CampaignRowRepository(_database);
  final DiagnosticLogger _logger;

  /// [campaignId]'s stored model settings; null fields use the default.
  /// Values the engine would ignore (see [enginePromptSettings]) read as
  /// null, so this is what the campaign's turns use.
  Future<CampaignModelSettings> load(String campaignId) async {
    final row = await _rows.get(campaignId);
    return _effective(row?['prompt_settings']);
  }

  /// The tokens [campaignId]'s player character and primary NPC cards
  /// take in a turn's prompt, estimated (#531): 0 when the campaign or a
  /// card is not on this device.
  Future<int> cardTokens(String campaignId) async {
    final row = await _rows.get(campaignId);
    if (row == null) return 0;
    final cards = CampaignCards(_database);
    return cardTokensOf([
      await cards.cardIn(row, row['user_character_id']),
      await cards.cardIn(row, row['primary_npc_id']),
    ]);
  }

  /// Stores [settings] as [campaignId]'s model settings, keeping every
  /// other prompt setting, and logs a `campaign_model_changed` event.
  /// Returns false, writing and logging nothing, when they equal the
  /// stored ones. Throws a [CampaignModelSettingsException] when the
  /// campaign is not on this device.
  Future<bool> set(String campaignId, CampaignModelSettings settings) async {
    CampaignModelSettings? previous;
    final written = await _rows.update(
      campaignId,
      (row) {
        previous = _effective(row['prompt_settings']);
        if (_same(previous!, settings)) return null;
        final stored = row['prompt_settings'] is Map
            ? jsonMap(row['prompt_settings'])
            : const CampaignPromptSettings().toJson();
        return {
          ...row,
          'prompt_settings': {...stored, 'model_settings': settings.toJson()},
        };
      },
      notFound: () => const CampaignModelSettingsException(
        'This campaign is not on this device.',
      ),
    );
    if (written == null) return false;
    // No campaign ID: the log never names a campaign.
    _logger.event(campaignModelChangedEvent, {
      'model': _modelName(settings),
      'previous_model': _modelName(previous!),
      'provider': settings.provider,
      'previous_provider': previous!.provider,
      'backup_provider': settings.backup?.provider,
      'nsfw_fallback_provider': settings.nsfwFallback?.provider,
      'temperature': settings.temperature ?? defaultTemperature,
      'max_output_tokens':
          settings.maxOutputTokens ??
          defaultOutputTokensFor(
            settings.provider,
            settings.model,
            reasoning: settings.reasoning,
          ),
      'reasoning': settings.reasoning,
    });
    return true;
  }

  /// The model the log names: OpenRouter's default resolved, another
  /// provider's left as "default" (the catalog knows it, not this service).
  static String _modelName(CampaignModelSettings settings) =>
      settings.model ??
      (settings.provider == openRouterProviderId ? defaultModel : 'default');

  /// The stored settings as the campaign's turns use them: model values the
  /// engine would ignore read as null; the provider and task choices
  /// (#446), which the engine does not read, are kept as stored.
  static CampaignModelSettings _effective(Object? stored) {
    final device = CampaignPromptSettings.fromJson(jsonMap(stored));
    return CampaignPromptSettings.fromJson(enginePromptSettings(stored))
        .modelSettings
        .copyWith(
          provider: device.modelSettings.provider,
          tasks: device.modelSettings.tasks,
          backup: device.modelSettings.backup,
          nsfwFallback: device.modelSettings.nsfwFallback,
          reasoning: device.modelSettings.reasoning,
        );
  }

  static bool _same(CampaignModelSettings a, CampaignModelSettings b) =>
      a.model == b.model &&
      a.temperature == b.temperature &&
      a.maxOutputTokens == b.maxOutputTokens &&
      a.provider == b.provider &&
      _sameTasks(a.tasks, b.tasks) &&
      a.backup == b.backup &&
      a.nsfwFallback == b.nsfwFallback &&
      a.reasoning == b.reasoning;

  static bool _sameTasks(
    Map<ModelTask, ModelChoice> a,
    Map<ModelTask, ModelChoice> b,
  ) =>
      a.length == b.length &&
      a.entries.every((entry) => b[entry.key] == entry.value);
}
