import 'package:http/http.dart' as http;

import 'campaigns/campaign_cast_service.dart';
import 'campaigns/content_limits_service.dart';
import 'campaigns/play_style_service.dart';
import 'campaigns/campaign_store.dart';
import 'campaigns/http_campaign_store.dart';
import 'campaigns/local_campaign_store.dart';
import 'character_generator.dart';
import 'crash/crash_reports.dart';
import 'characters/card_repair.dart';
import 'journal/journal_service.dart';
import 'local_cache.dart';
import 'local_database.dart';
import 'openrouter_client.dart';
import 'npc_state/npc_state_service.dart';
import 'outlines/outline_service.dart';
import 'portable/campaign_porter.dart';
import 'provider_mode.dart';
import 'secure_key_store.dart';
import 'settings/default_prompt_settings_store.dart';
import 'turn_stream_client.dart';

/// The services the app's pages share, built once at startup.
///
/// Every page gets its clients from here instead of building its own, so they
/// share one HTTP client and one key store, and the provider mode is decided
/// in one place.
class AppServices {
  AppServices({
    required this.mode,
    this.localDatabase,
    this.baseUrl = configuredApiUrl,
    SecureKeyStore? keyStore,
    http.Client? httpClient,
    this.timeouts = NetworkTimeouts.standard,
  })  : keyStore = keyStore ?? FlutterSecureKeyStore(),
        _ownsHttpClient = httpClient == null,
        httpClient = httpClient ?? http.Client();

  /// The services for the mode and server this build was configured with.
  factory AppServices.configured({LocalDatabase? localDatabase}) => AppServices(
        mode: ProviderMode.parse(configuredProviderMode),
        localDatabase: localDatabase,
      );

  final ProviderMode mode;

  /// The app's database, or null when the build has none (the web build).
  final LocalDatabase? localDatabase;

  /// The AzeRPG backend, used in backend mode.
  final String baseUrl;

  /// Where the OpenRouter key is kept.
  final SecureKeyStore keyStore;

  /// How long every service waits for the network.
  final NetworkTimeouts timeouts;

  /// The one HTTP client every service sends through.
  final http.Client httpClient;
  final bool _ownsHttpClient;

  /// The database campaigns, characters and turns are stored in, or null when
  /// they live on the backend.
  LocalDatabase? get campaignStorage =>
      mode.storesLocally ? localDatabase : null;

  /// Offline and direct modes need local storage, which the web build lacks.
  bool get storageUnavailable => mode.storesLocally && localDatabase == null;

  /// Default campaign settings stay on the device in every mode, so backend
  /// campaigns get them too. Null when the build has no local storage.
  late final SettingsRepository? settingsRepository = switch (localDatabase) {
    final database? => LocalSettingsRepository(database),
    null => null,
  };

  /// The default settings new campaigns copy, or null when the build has
  /// no local storage.
  late final DefaultPromptSettingsStore? defaultPromptSettings =
      switch (settingsRepository) {
    final settings? => DefaultPromptSettingsStore(settings),
    null => null,
  };

  /// The campaign list, conversation history and pending turns kept for
  /// offline use: in the database, or secure storage on the web build.
  late final LocalCacheStore cache =
      LocalCacheStore.forDevice(database: localDatabase);

  /// The crash reports kept on the device, in [cache]. They are never sent.
  late final CrashReportStore crashReports = CrashReportStore(cache);

  /// OpenRouter with the stored key, for direct turns, the connection test
  /// and character generation.
  late final OpenRouterClient openRouterClient = OpenRouterClient(
    keyStore: keyStore,
    httpClient: httpClient,
    timeout: timeouts.openRouter,
  );

  /// The local store in offline and direct modes, the backend otherwise.
  late final CampaignStore campaignStore = switch (campaignStorage) {
    final database? =>
      LocalCampaignStore.fromDatabase(database, settings: settingsRepository),
    null => HttpCampaignStore(
        baseUrl: baseUrl,
        httpClient: httpClient,
        settings: settingsRepository,
        timeout: timeouts.request,
      ),
  };

  /// Generates outlines for campaigns kept on this device; null when
  /// they live on the backend or there is no local storage.
  late final OutlineService? outlineService = switch (campaignStorage) {
    final database? => OutlineService(
        database: database,
        mode: mode,
        openRouter: openRouterClient,
      ),
    null => null,
  };

  /// Reads the primary NPC's state for campaigns kept on this device;
  /// null when they live on the backend or there is no local storage.
  late final NpcStateService? npcStateService = switch (campaignStorage) {
    final database? => NpcStateService(database),
    null => null,
  };

  /// Reads and changes the other NPCs of campaigns kept on this device;
  /// null when they live on the backend or there is no local storage.
  /// Each campaign's play style, in offline and direct mode. Null when
  /// campaigns live on the backend, which has none.
  late final PlayStyleService? playStyleService = switch (campaignStorage) {
    final database? => PlayStyleService(database),
    null => null,
  };

  /// Each campaign's structured content limits, in offline and direct mode.
  /// Null when campaigns live on the backend, which has none.
  late final ContentLimitsService? contentLimitsService =
      switch (campaignStorage) {
    final database? => ContentLimitsService(database),
    null => null,
  };

  late final CampaignCastService? campaignCastService =
      switch (campaignStorage) {
    final database? => CampaignCastService(database,
        characters: campaignStore,
        generator: characterGenerator,
        repairer: cardRepairer),
    null => null,
  };

  /// Reads the journal of campaigns kept on this device; null when they
  /// live on the backend or there is no local storage.
  late final JournalService? journalService = switch (campaignStorage) {
    final database? => JournalService(database),
    null => null,
  };

  /// Exports and imports campaigns kept on this device; null when they
  /// live on the backend or there is no local storage.
  late final CampaignPorter? campaignPorter = switch (campaignStorage) {
    final database? => CampaignPorter(database),
    null => null,
  };

  late final TurnStreamClient turnStream = TurnStreamClient(
    narrativeChecks: true,
    baseUrl: baseUrl,
    httpClient: httpClient,
    mode: mode,
    keyStore: keyStore,
    localDatabase: campaignStorage,
    openRouterClient: mode == ProviderMode.direct ? openRouterClient : null,
    timeouts: timeouts,
  );

  /// Character generation with a language model. Null in offline mode, which
  /// makes no network requests; the offline randomizer is used instead.
  late final CharacterGenerator? characterGenerator =
      mode == ProviderMode.offline
          ? null
          : OpenRouterCharacterGenerator(openRouterClient);

  /// Card repair with a language model, like [characterGenerator]: null in
  /// offline mode, and asked directly with the stored key in the other
  /// modes, since the client reads cards itself.
  late final CardRepairer? cardRepairer = mode == ProviderMode.offline
      ? null
      : OpenRouterCardRepairer(openRouterClient);

  /// Closes the HTTP client when these services created it.
  void close() {
    if (_ownsHttpClient) httpClient.close();
  }
}
