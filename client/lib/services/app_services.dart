import 'memory/meaning_search.dart';
import 'memory/memory_model_manifest.dart';

import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import 'campaign_prompt_settings.dart';
import 'updates/automatic_update_check.dart';
import 'updates/update_checker.dart';
import 'campaigns/campaign_cast_service.dart';
import 'campaigns/campaign_characters_service.dart';
import 'campaigns/campaign_deleter.dart';
import 'campaigns/campaign_duplicator.dart';
import 'campaigns/campaign_fill_generator.dart';
import 'campaigns/campaign_model_settings_service.dart';
import 'campaigns/content_limits_service.dart';
import 'campaigns/default_models_service.dart';
import 'campaigns/house_rules_service.dart';
import 'campaigns/level_up_service.dart';
import 'campaigns/play_style_service.dart';
import 'campaigns/campaign_store.dart';
import 'campaigns/local_campaign_store.dart';
import 'characters/card_character_service.dart';
import 'characters/card_character_suggester.dart';
import 'characters/card_sheet_hints.dart';
import 'characters/character_library_service.dart';
import 'characters/character_saver.dart';
import 'character_generator.dart';
import 'crash/crash_reports.dart';
import 'custom_providers.dart';
import 'crash/turn_events.dart';
import 'diagnostic_logger.dart';
import 'characters/card_repair.dart';
import 'characters/lorebook_suggester.dart';
import 'characters/relationship_suggester.dart';
import 'journal/journal_service.dart';
import 'local_cache.dart';
import 'json_coerce.dart';
import 'local_database.dart';
import 'settings/my_providers_store.dart';
import 'settings/notice_store.dart';
import 'inference_client_factory.dart';
import 'model_router.dart';
import 'openrouter_client.dart';
import 'paid_providers.dart';
import 'openrouter_model_catalog.dart';
import 'npc_state/npc_state_service.dart';
import 'outlines/outline_service.dart';
import 'places/places_service.dart';
import 'portraits/portrait_cleaner.dart';
import 'portraits/portrait_creator.dart';
import 'portraits/portrait_store.dart';
import 'portraits/scene_writer.dart';
import 'places/story_map_builder.dart';
import 'portable/campaign_porter.dart';
import 'portable/safety_copies.dart';
import 'portable/story_exporter.dart';
import 'provider_catalog.dart';
import 'provider_mode.dart';
import 'reports/reply_report_service.dart';
import 'secure_key_store.dart';
import 'settings/advanced_features_store.dart';
import 'settings/starter_quests_store.dart';
import 'settings/startup_mode_store.dart';
import 'starter_characters/starter_characters.dart';
import 'starter_quests/starter_quests.dart';
import 'campaigns/arc_service.dart';
import 'campaigns/relationship_kind_service.dart';
import 'campaigns/relationship_pace_service.dart';
import 'settings/default_engine_rules_store.dart';
import 'settings/default_new_places_store.dart';
import 'settings/default_house_rules_store.dart';
import 'settings/default_prompt_settings_store.dart';
import 'settings/first_use_store.dart';
import 'settings/director_mode_store.dart';
import 'settings/encounters_store.dart';
import 'settings/outline_judge_store.dart';
import 'settings/narration_check_store.dart';
import 'settings/narration_variety_store.dart';
import 'settings/explicit_mode_store.dart';
import 'settings/favorite_characters_store.dart';
import 'settings/read_aloud_settings_store.dart';
import 'speech/clip_cache.dart';
import 'speech/clip_player.dart';
import 'speech/clip_speech_engine.dart';
import 'speech/cloud_voice_access.dart';
import 'speech/cloud_voice_provider.dart';
import 'speech/elevenlabs_clip_source.dart';
import 'speech/gemini_clip_source.dart';
import 'settings/refusal_flag_store.dart';
import 'device_capacity.dart';
import 'speech/kokoro/kokoro_setup.dart';
import 'speech/kokoro/kokoro_voice_store.dart';
import 'speech/speech_engine.dart';
import 'speech/speech_server_access.dart';
import 'speech/speech_server_clip_source.dart';
import 'speech/speech_service.dart';
import 'speech/story_voices_service.dart';
import 'settings/story_text_size_store.dart';
import 'content_guard.dart';
import 'whats_new/whats_new.dart';
import 'settings/theme_choice_store.dart';
import 'usage/usage_log.dart';
import 'turn_stream_client.dart';

/// The services the app's pages share, built once at startup.
///
/// Every page gets its clients from here instead of building its own, so they
/// share one HTTP client and one key store, and the provider mode is decided
/// in one place. Every build keeps its campaigns in [database] (ADR-010).
class AppServices {
  AppServices({
    required this.mode,
    required LocalDatabaseApi database,
    SecureKeyStore? keyStore,
    http.Client? httpClient,
    this.timeouts = NetworkTimeouts.standard,
    this.explicitModeAvailable = explicitModeBuild,
    this._updateChecker,
    this._usageLogFile,
    this._reportAddress = reportAddress,
    PortraitStore? portraits,
  }) : database = explicitModeAvailable ? database : GuardedDatabase(database),
       portraits = portraits ?? PortraitStore.forDevice(),
       keyStore = keyStore ?? FlutterSecureKeyStore(),
       _ownsHttpClient = httpClient == null,
       httpClient = httpClient ?? http.Client();

  /// The services for the mode this build resolves to (see
  /// [ProviderMode.resolve]). Keys live in the platform's secure storage
  /// unless a [keyStore] is given; tests pass one (#595).
  factory AppServices.configured({
    required LocalDatabaseApi database,
    SecureKeyStore? keyStore,
  }) =>
      AppServices(mode: configuredMode, database: database, keyStore: keyStore);

  final ProviderMode mode;

  /// The app's database: campaigns, characters, turns and settings. A build
  /// without Explicit mode saves no sexual content in it ([GuardedDatabase]).
  final LocalDatabaseApi database;

  /// Where each provider's key is kept (#444).
  final SecureKeyStore keyStore;

  /// The characters' portraits (#1365), kept as files outside [database].
  final PortraitStore portraits;

  /// Creates portraits with an image model (#1395); null in offline mode.
  late final PortraitCreator? portraitCreator = mode == ProviderMode.direct
      ? PortraitCreator(openRouterClient)
      : null;

  /// Deletes the portraits nothing uses any more.
  late final PortraitCleaner portraitCleaner = PortraitCleaner(
    database,
    portraits,
  );

  bool _keyLossNoticeDue = false;

  /// Asks the key store, once at startup and before any key is read, whether
  /// saved keys were lost in a plugin upgrade (#842). A loss is announced by
  /// the home page through [takeKeyLossNotice].
  Future<void> checkKeyStore() async {
    _keyLossNoticeDue = await keyStore.checkLostData();
  }

  /// Whether the key-loss notice is still to be shown; true once only.
  bool takeKeyLossNotice() {
    final due = _keyLossNoticeDue;
    _keyLossNoticeDue = false;
    return due;
  }

  /// How long every service waits for the network.
  final NetworkTimeouts timeouts;

  /// Whether this build offers Explicit mode (#676): the build's
  /// `AZERPG_EXPLICIT_MODE`, on by default. Without it, no screen shows
  /// it and a campaign that has it on plays with the default limits.
  final bool explicitModeAvailable;

  /// This device's 18+ confirmation for Explicit mode (#676). Null in a
  /// build without Explicit mode, which hides its sub-menu.
  ExplicitModeStore? get explicitMode => contentLimitsService.explicitMode;

  /// The one HTTP client every service sends through.
  final http.Client httpClient;
  final bool _ownsHttpClient;

  final UpdateChecker? _updateChecker;

  /// Asks GitHub for a newer release (#774, #775). Off in a development
  /// build and in a build with no update channel.
  late final UpdateChecker updateChecker =
      _updateChecker ?? UpdateChecker(client: httpClient);

  /// The daily update check and the update the home banner offers (#776).
  late final AutomaticUpdateCheck automaticUpdateCheck = AutomaticUpdateCheck(
    database,
    updateChecker,
  );

  /// The app's settings, such as the default campaign settings.
  late final SettingsRepository settingsRepository = LocalSettingsRepository(
    database,
  );

  /// The default settings new campaigns copy.
  late final MyProvidersStore myProviders = MyProvidersStore(database);
  late final DefaultPromptSettingsStore defaultPromptSettings =
      DefaultPromptSettingsStore(settingsRepository);

  /// The default house rules new campaigns start with (#670).
  late final DefaultHouseRulesStore defaultHouseRules = DefaultHouseRulesStore(
    settingsRepository,
  );

  /// The default engine rules new D&D 5e campaigns start with (#683).
  late final DefaultEngineRulesStore defaultEngineRules =
      DefaultEngineRulesStore(settingsRepository);

  /// What new campaigns do with a turn's new places (#806): ask first, by
  /// default, or add them to the map.
  late final DefaultNewPlacesStore defaultNewPlaces = DefaultNewPlacesStore(
    settingsRepository,
  );

  /// The play screen's story text size, one setting of this device (#418).
  late final StoryTextSizeStore storyTextSize = StoryTextSizeStore(database);

  /// How narration is read aloud, one setting of this device (#769).
  late final ReadAloudSettingsStore readAloud = ReadAloudSettingsStore(
    database,
  );

  /// Reads narration aloud in a device voice (#769). Null where the
  /// platform has no speech support (Linux). Made on first use.
  SpeechService? get speech {
    if (!_speechMade) {
      _speechMade = true;
      _speech = speechPlatformSupported
          ? SpeechService(
              engine: FlutterTtsEngine(),
              settings: readAloud,
              cloud: cloudVoiceAccess,
              cloudEngineFor: _cloudEngine,
              server: speechServerAccess,
              serverEngine: _speechServerEngine,
              serverSource: _speechServerSource,
              kokoro: kokoroSetup,
            )
          : null;
      if (_speech != null) {
        scheduleMicrotask(() => unawaited(checkKokoroAtStart()));
      }
    }
    return _speech;
  }

  /// Whether a cloud voice has a key and a confirmation (#770).
  late final CloudVoiceAccess cloudVoiceAccess = CloudVoiceAccess(
    keyStore,
    readAloud,
  );

  /// Whether the player's own speech server may be used, and its key (#815).
  late final SpeechServerAccess speechServerAccess = SpeechServerAccess(
    keyStore,
    readAloud,
  );

  /// The speech server's clip source (#815): reads the saved profile and
  /// the key for each request.
  late final SpeechServerClipSource _speechServerSource =
      SpeechServerClipSource(
        httpClient,
        () => readAloud.speechServer,
        speechServerAccess.readKey,
        () => speechServerAccess.canUse,
      );

  ClipSpeechEngine? _serverEngine;

  /// The engine of the speech server: made when first used, released in
  /// [close].
  PreparingSpeechEngine _speechServerEngine() =>
      _serverEngine ??= ClipSpeechEngine(
        source: _speechServerSource,
        cache: clipCache,
        player: JustAudioClipPlayer(),
        freshPreviews: true,
        // The server is the player's own and free to ask: the next sentence
        // is made while this one plays (#816).
        prefetchAhead: true,
      );

  /// The on-device Kokoro voice (#898): its files, the device check and the
  /// engine. Nothing loads until the player installs and plays it.
  late final KokoroSetup kokoroSetup = _makeKokoroSetup();

  KokoroSetup _makeKokoroSetup() {
    late final KokoroSetup setup;
    final store = KokoroVoiceStore(
      client: httpClient,
      beforeRemove: () => setup.free(),
      afterRemove: () async {
        // A removed voice cannot be the chosen one.
        if (readAloud.kokoroSelected) await readAloud.setProvider(null);
      },
    );
    setup = KokoroSetup(
      store: store,
      capacity: deviceCapacityForPlatform(),
      synth: KokoroSynthHost(folder: store.location),
      makeEngine: (source) => ClipSpeechEngine(
        source: source,
        cache: clipCache,
        player: JustAudioClipPlayer(),
      ),
    );
    return setup;
  }

  /// Checks the voice files and whether the last load of the model ended
  /// the app, once at start-up (#898). The player is told once, and read
  /// aloud goes back to the device's voices.
  Future<void> checkKokoroAtStart() async {
    if (!speechPlatformSupported) return;
    try {
      await readAloud.load();
      await kokoroSetup.refresh();
      if (await kokoroSetup.store.takeLoadingMarker()) {
        await readAloud.setProvider(null);
        speech?.setNotice(
          'The Kokoro voice stopped the app last time, so read-aloud is '
          'back on device voices.',
        );
      }
    } on Object catch (error) {
      debugPrint('kokoro start-up check failed: ${error.runtimeType}');
    }
  }

  final _cloudEngines = <CloudVoiceProvider, ClipSpeechEngine>{};

  /// The engine of [provider]'s cloud voice (#770): one per provider, made
  /// when first used and released in [close]. The key is read for each
  /// request, and nothing is sent unless the player confirmed the
  /// destination.
  PreparingSpeechEngine _cloudEngine(CloudVoiceProvider provider) =>
      _cloudEngines[provider] ??= ClipSpeechEngine(
        source: switch (provider) {
          CloudVoiceProvider.gemini => GeminiClipSource(
            httpClient,
            keyStore.keyReaderFor(provider.keyProviderId),
            () => cloudVoiceAccess.canUse(provider),
          ),
          CloudVoiceProvider.elevenlabs => ElevenLabsClipSource(
            httpClient,
            keyStore.keyReaderFor(provider.keyProviderId),
            () => cloudVoiceAccess.canUse(provider),
          ),
        },
        cache: clipCache,
        player: JustAudioClipPlayer(),
      );

  SpeechService? _speech;
  bool _speechMade = false;

  /// Each campaign's director mode, for the play screen's Last prompt
  /// (#471).
  late final DirectorModeStore directorMode = DirectorModeStore(database);
  late final NarrationVarietyStore narrationVariety = NarrationVarietyStore(
    database,
  );
  late final EncountersStore encounters = EncountersStore(database);
  late final OutlineJudgeStore outlineJudge = OutlineJudgeStore(database);
  late final NarrationCheckStore narrationCheck = NarrationCheckStore(database);

  /// Whether the advanced features are shown, one setting of this device
  /// (#430). The home listens to it.
  late final AdvancedFeaturesStore advancedFeatures = AdvancedFeaturesStore(
    database,
  );

  /// Which mode the app opens in, one setting of this device (#789).
  late final StartupModeStore startupMode = StartupModeStore(database);

  /// Whether the starter-quest chooser has been shown, one setting of this
  /// device (#936).
  late final StarterQuestsStore starterQuestsShown = StarterQuestsStore(
    database,
  );

  /// What this device has been shown of the app's own guidance: the
  /// what's-new card, New dots and the coach marks (#937).
  late final FirstUseStore firstUse = FirstUseStore(database);

  /// The cost and data-rate notices the player hid (#1059).
  late final NoticeStore notices = NoticeStore(database);

  /// The bundled what's-new lines (#937).
  final WhatsNewLibrary whatsNew = WhatsNewLibrary();

  /// The bundled starter quests (#936).
  final StarterQuestLibrary starterQuests = StarterQuestLibrary();

  /// Starts a starter quest as a campaign (#936).
  late final StarterQuestStarter starterQuestStarter = StarterQuestStarter(
    store: campaignStore,
  );

  /// The bundled starter characters, added from the Characters page.
  late final StarterCharacterLibrary starterCharacters =
      StarterCharacterLibrary(database);

  /// The app's theme, one setting of this device (#466). The app listens
  /// to it.
  late final ThemeChoiceStore themeChoice = ThemeChoiceStore(database);

  /// The usage log (#967): on by default, shown at launch, local only.
  late final UsageLogStore usageLog = UsageLogStore(
    database,
    file: _usageLogFile,
  );
  final UsageLogFile? _usageLogFile;

  /// The campaign list, conversation history and pending turns kept for
  /// offline use, in the database.
  late final LocalCacheStore cache = LocalCacheStore.forDevice(
    database: database,
  );

  /// The crash reports kept on the device, in [cache]. They are never sent.
  late final CrashReportStore crashReports = CrashReportStore(cache);

  /// The latest turn events kept on the device, in [cache], for problem
  /// reports (#310). They are never sent.
  late final TurnEventStore turnEvents = TurnEventStore(cache);

  /// The player's reports of AI replies (#656), kept in [cache] and sent to
  /// the developer.
  late final ReplyReportService replyReports = ReplyReportService(
    cache,
    client: httpClient,
    address: _reportAddress,
  );
  final String _reportAddress;

  /// OpenRouter with the stored key, for direct turns, the connection test
  /// and character generation.
  late final OpenRouterClient openRouterClient = OpenRouterClient(
    keyStore: keyStore,
    baseUrl: configuredOpenRouterBaseUrl,
    httpClient: httpClient,
    timeout: timeouts.openRouter,
  );

  /// The models each provider rejected the light-reasoning fields for, kept
  /// for the app's run and shared by every client built here (#525). It
  /// stays app-wide, not in each client (#576): a client is rebuilt when its
  /// provider's setup changes, and a model that rejected the fields still
  /// does.
  final LightReasoningRejections lightReasoningRejections =
      LightReasoningRejections();

  /// The clients [clientFor] built, reused by every turn (#576).
  final _clients = <String, ChatClient>{};

  /// A chat client for [provider] that reads only [provider]'s key, at
  /// request time, and sends it only to [provider]'s base URL (#444,
  /// ADR-014). OpenRouter gets [openRouterClient]; Anthropic its own
  /// Messages API client (#508). [model] is the client's default model.
  ///
  /// The client is built once and reused (#576): its key is read at request
  /// time, so a key saved later is used by the next request. A provider whose
  /// setup changed (its account ID, base URL or model) is a different
  /// [InferenceProvider.clientKey], so it gets a new client. [clearClients]
  /// drops them all.
  ChatClient clientFor(InferenceProvider provider, {String? model}) =>
      provider.id == InferenceProvider.openRouter.id
      ? openRouterClient
      : _clients.putIfAbsent(
          '${provider.clientKey}|$model',
          () => buildInferenceClient(
            provider,
            readKey: keyStore.keyReaderFor(provider.id),
            httpClient: httpClient,
            model: model,
            timeout: timeouts.openRouter,
            replyTimeout: provider.isLocal ? timeouts.localReply : null,
            lightReasoningRejections: lightReasoningRejections,
          ),
        );

  /// Forgets the clients [clientFor] kept, so the next request builds new
  /// ones: for a change of setup the clients cannot see (#576).
  void clearClients() {
    for (final client in _clients.values) {
      client.close();
    }
    _clients.clear();
  }

  /// [clientFor] the built-in paid [provider] (#508), with its default
  /// story model.
  ///
  /// With [readKey], a new client with that key, to test one that is not
  /// saved (#1164).
  ChatClient clientForPaid(
    PaidProvider provider, {
    ProviderKeyReader? readKey,
  }) => readKey == null
      ? clientFor(provider.provider, model: provider.defaultModel)
      : _clientToTest(provider.provider, readKey, provider.defaultModel);

  ChatClient _clientToTest(
    InferenceProvider provider,
    ProviderKeyReader readKey, [
    String? model,
  ]) => buildInferenceClient(
    provider,
    readKey: readKey,
    httpClient: httpClient,
    model: model,
    timeout: timeouts.openRouter,
    lightReasoningRejections: lightReasoningRejections,
  );

  /// [clientFor] the catalog's [provider], with the setup values saved next
  /// to its key, such as Cloudflare's account ID. Throws an [ArgumentError]
  /// when one is missing. [readKey] is as for [clientForPaid].
  Future<ChatClient> clientForCatalog(
    CatalogProvider provider, {
    ProviderKeyReader? readKey,
  }) async {
    final described = provider.toInferenceProvider(
      setup: provider.setupFields.isEmpty
          ? const {}
          : await keyStore.readProviderSetup(provider.id),
    );
    return readKey == null
        ? clientFor(described)
        : _clientToTest(described, readKey);
  }

  /// The player's custom providers (#447), in [database]; exported with
  /// campaigns. Their keys are in [keyStore].
  late final CustomProviderStore customProviders = CustomProviderStore(
    settingsRepository,
  );

  /// [clientFor] the custom [provider], whose default model is its first
  /// saved one (used by the one-token key test).
  ChatClient clientForCustom(CustomProvider provider) => clientForDescription(
    provider.toInferenceProvider(),
    model: provider.defaultModelId,
  );

  /// A client for [provider], an unsaved custom provider being set up, with
  /// [readKey] for the key typed so far (#447): its model list is read
  /// before it is saved.
  ChatClient clientForDescription(
    InferenceProvider provider, {
    ProviderKeyReader? readKey,
    String? model,
  }) => InferenceClient(
    provider: provider,
    readKey: readKey ?? keyStore.keyReaderFor(provider.id),
    httpClient: httpClient,
    model: model ?? defaultModel,
    timeout: timeouts.openRouter,
    lightReasoningRejections: lightReasoningRejections,
  );

  /// Picks each campaign's and task's provider and model, and lists what
  /// the model picker offers (#446). Every model request goes through a
  /// client it gets from [clientFor] / [clientForCatalog].
  late final ModelRouter modelRouter = ModelRouter(
    keyStore: keyStore,
    loadCatalog: ProviderCatalogLoader.shared.load,
    openRouter: clientFor(InferenceProvider.openRouter),
    clientForCatalog: clientForCatalog,
    campaignSettings: (campaignId) async {
      final row = await database.get('campaigns', campaignId);
      return row == null
          ? null
          : CampaignPromptSettings.fromJson(jsonMap(row['prompt_settings']))
                .modelSettings;
    },
    defaultSettings: () async =>
        (await defaultPromptSettings.load())?.modelSettings,
    customProviders: customProviders.load,
    clientForCustom: clientForCustom,
    clientForPaid: clientForPaid,
    // Each model's context, for fitting a turn's prompt (#531): the kept
    // list only, never fetched for a turn.
    openRouterModels: () async => modelCatalog?.cached(),
    refusalFlags: refusalFlags,
  );

  /// The models that refused an Explicit-mode turn on this device (#700).
  late final RefusalFlagStore refusalFlags = RefusalFlagStore(database);

  /// [modelRouter] in direct mode; null in offline mode, which asks no
  /// model.
  ModelRouter? get directModels =>
      mode == ProviderMode.direct ? modelRouter : null;

  /// Use the device defaults before a campaign exists.
  CampaignFillGenerator? campaignFillGenerator({String? campaignId}) {
    final models = directModels;
    return models == null
        ? null
        : CampaignFillGenerator(models, campaignId: campaignId);
  }

  /// OpenRouter's model list for the model picker, kept in [cache]. Null in
  /// offline mode, which makes no network requests.
  late final OpenRouterModelCatalog? modelCatalog = mode == ProviderMode.offline
      ? null
      : OpenRouterModelCatalog(client: openRouterClient, cache: cache);

  /// The campaigns, characters and snapshots on this device.
  late final CampaignStore campaignStore = LocalCampaignStore.fromDatabase(
    database,
    settings: settingsRepository,
    logger: DiagnosticLogger(sink: turnEvents.sink),
  );

  /// Generates and edits campaign outlines.
  late final OutlineService outlineService = OutlineService(
    database: database,
    mode: mode,
    models: modelRouter,
    logger: DiagnosticLogger(sink: turnEvents.sink),
    explicitModeAllowed: explicitModeAvailable,
  );

  /// Reads the primary NPC's state.
  late final NpcStateService npcStateService = NpcStateService(database);

  /// Each story's speakers and the voices chosen for them (#772).
  late final StoryVoicesService storyVoices = StoryVoicesService(database);

  /// Each campaign's play style.
  late final PlayStyleService playStyleService = PlayStyleService(database);

  /// Each campaign's structured content limits.
  late final ContentLimitsService contentLimitsService = ContentLimitsService(
    database,
    explicitModeAllowed: explicitModeAvailable,
  );

  /// Each campaign's house rules (#670).
  late final HouseRulesService houseRulesService = HouseRulesService(database);

  late final RelationshipKindService relationshipKindService =
      RelationshipKindService(database);

  late final RelationshipPaceService relationshipPaceService =
      RelationshipPaceService(database);

  /// Each campaign's model settings. Null in offline mode, whose turns use
  /// no model, which hides the play screen's Model button.
  late final CampaignModelSettingsService? campaignModelSettingsService =
      mode == ProviderMode.offline
      ? null
      : CampaignModelSettingsService(
          database,
          logger: DiagnosticLogger(sink: turnEvents.sink),
        );

  /// The default models and the play screen's notice when a campaign's
  /// differ from them (#510). Null in offline mode, which asks no model.
  late final DefaultModelsService? defaultModels =
      campaignModelSettingsService == null || directModels == null
      ? null
      : DefaultModelsService(
          defaults: defaultPromptSettings,
          campaigns: campaignModelSettingsService!,
          router: modelRouter,
          database: database,
          openRouterModels: modelCatalog,
        );

  /// Reads and changes each campaign's other NPCs.
  late final CampaignCastService campaignCastService = CampaignCastService(
    database,
    characters: campaignStore,
    favorites: favoriteCharacters,
    generator: characterGenerator,
    repairer: cardRepairer,
    campaignGenerator: (campaignId) => mode == ProviderMode.offline
        ? null
        : OpenRouterCharacterGenerator.routed(
            modelRouter,
            campaignId: campaignId,
          ),
    campaignRepairer: (campaignId) => mode == ProviderMode.offline
        ? null
        : OpenRouterCardRepairer.routed(modelRouter, campaignId: campaignId),
    lorebookSuggester: lorebookSuggester,
    cardCharacters: cardCharacters,
    campaignLorebookSuggester: (campaignId) => mode == ProviderMode.direct
        ? ModelLorebookSuggester.routed(
            modelRouter,
            campaignId: campaignId,
            logger: DiagnosticLogger(sink: turnEvents.sink),
          )
        : null,
    scenes: mode == ProviderMode.direct
        ? SceneWriter(LocalTurnRepository(database), modelRouter)
        : null,
    logger: DiagnosticLogger(sink: turnEvents.sink),
  );

  /// Reads each campaign's characters for the play screen's Characters
  /// view (#514): read-only, from local rows and the bundled rules, so it
  /// works offline and while a turn plays.
  late final CampaignCharactersService campaignCharactersService =
      CampaignCharactersService(database);

  /// Offers the player's character a level for each act the story finishes
  /// (#572).
  late final ArcService arcService = ArcService(database, outlineService);

  late final LevelUpService levelUpService = LevelUpService(
    database,
    outlineService,
    campaignCharactersService,
  );

  /// Reads each campaign's journal.
  late final JournalService journalService = JournalService(database);

  /// Reads each campaign's places. In direct mode it can also build a map
  /// from the story so far.
  late final PlacesService placesService = PlacesService(
    database,
    storyMap: mode == ProviderMode.direct
        ? StoryMapBuilder(
            database: database,
            models: modelRouter,
            logger: DiagnosticLogger(sink: turnEvents.sink),
            explicitModeAllowed: explicitModeAvailable,
          )
        : null,
    lorebookSuggester: (campaignId) => mode == ProviderMode.direct
        ? ModelLorebookSuggester.routed(
            modelRouter,
            campaignId: campaignId,
            logger: DiagnosticLogger(sink: turnEvents.sink),
          )
        : null,
    logger: DiagnosticLogger(sink: turnEvents.sink),
  );

  /// Exports and imports campaigns.
  late final CampaignPorter campaignPorter = CampaignPorter(
    database,
    portraits: portraits,
  );

  /// Saves a campaign's player character to the library (#1462).
  late final CharacterSaver characterSaver = CharacterSaver(
    database,
    characterLibrary,
  );

  /// The characters saved on this device: list, delete, export (#561).
  late final CharacterLibraryService characterLibrary = CharacterLibraryService(
    database,
    favorites: favoriteCharacters,
    portraits: portraitCleaner,
  );

  /// The saved characters the player starred, listed first in the pickers
  /// (#787).
  late final FavoriteCharactersStore favoriteCharacters =
      FavoriteCharactersStore(database);

  /// Exports each campaign's story as Markdown (#548).
  late final StoryExporter storyExporter = StoryExporter(database);

  /// Deletes campaigns from this device.
  /// Safety copies kept before a delete, a snapshot restore or a Replace
  /// import (#562), on this device only.
  late final SafetyCopies safetyCopies = SafetyCopies(
    database,
    porter: campaignPorter,
  );

  late final CampaignDeleter campaignDeleter = CampaignDeleter(
    database,
    safetyCopies: safetyCopies,
    clipCache: clipCache,
    forget: (id) => meaningSearch.forget(id),
  );

  /// The on-device model that finds memories by meaning (#1088). Nothing
  /// loads until the player downloads it.
  late final MeaningSearch meaningSearch = MeaningSearch(
    store: KokoroVoiceStore(
      client: httpClient,
      files: MemoryModelManifest.files,
      group: 'models',
      folderName: MemoryModelManifest.folderName,
      tag: MemoryModelManifest.tag,
      urlOf: MemoryModelManifest.urlOf,
    ),
    database: database,
    root: kokoroDeviceRoot,
    capacity: deviceCapacityForPlatform(),
  );

  /// Spoken clips kept on this device (#813), outside the database, so no
  /// export or backup carries them. Opened on first use.
  late final ClipCache clipCache = ClipCache.forDevice();

  /// Duplicates campaigns and branches them from a snapshot (#563).
  late final CampaignDuplicator campaignDuplicator = CampaignDuplicator(
    database,
    porter: campaignPorter,
  );

  late final TurnStreamClient turnStream = TurnStreamClient(
    narrativeChecks: true,
    outlineJudge: true,
    narrationCheck: true,
    httpClient: httpClient,
    mode: mode,
    localDatabase: database,
    openRouterClient: mode == ProviderMode.direct ? openRouterClient : null,
    models: directModels,
    explicitModeAllowed: explicitModeAvailable,
    refusalFlags: refusalFlags,
    timeouts: timeouts,
    meaning: (campaignId, action, candidates) =>
        meaningSearch.similarity(campaignId, action, candidates),
    logger: DiagnosticLogger(sink: turnEvents.sink),
  );

  /// Character generation with a language model. Null in offline mode, which
  /// makes no network requests; the offline randomizer is used instead.
  late final CharacterGenerator? characterGenerator =
      mode == ProviderMode.offline
      ? null
      : OpenRouterCharacterGenerator.routed(modelRouter);

  /// Card repair with a language model, like [characterGenerator]: null in
  /// offline mode, and asked directly with the stored key in direct mode.
  late final CardRepairer? cardRepairer = mode == ProviderMode.offline
      ? null
      : OpenRouterCardRepairer.routed(modelRouter);

  /// Pre-ticks the places in an imported card's lorebook (#356) with the
  /// model chosen for character cards: direct mode only.
  late final LorebookSuggester? lorebookSuggester = mode == ProviderMode.direct
      ? ModelLorebookSuggester.routed(
          modelRouter,
          logger: DiagnosticLogger(sink: turnEvents.sink),
        )
      : null;

  /// Pulls the characters one card describes out into the library (#785).
  /// The model finds them in direct mode only, like [lorebookSuggester];
  /// otherwise the player adds them by hand.
  late final CardCharacterService cardCharacters = CardCharacterService(
    database,
    suggester: mode == ProviderMode.direct
        ? ModelCardCharacterSuggester.routed(
            modelRouter,
            logger: DiagnosticLogger(sink: turnEvents.sink),
          )
        : null,
    sheetSuggester: mode == ProviderMode.direct
        ? ModelCardSheetSuggester.routed(
            modelRouter,
            logger: DiagnosticLogger(sink: turnEvents.sink),
          )
        : null,
  );

  /// Suggests the campaign type and where a relationship starts from an
  /// imported main NPC card in simple creation (#667), with the default
  /// model for character cards: direct mode only, like
  /// [lorebookSuggester].
  late final RelationshipSuggester? relationshipSuggester =
      mode == ProviderMode.direct
      ? ModelRelationshipSuggester.routed(
          modelRouter,
          logger: DiagnosticLogger(sink: turnEvents.sink),
        )
      : null;

  /// Closes the HTTP client when these services created it, and releases
  /// [advancedFeatures] and [themeChoice], whose only listeners are the home
  /// and the app, gone by now, and stops [speech] if it was made.
  void close() {
    clearClients();
    if (_ownsHttpClient) httpClient.close();
    _speech?.dispose();
    unawaited(kokoroSetup.dispose().catchError((Object _) {}));
    meaningSearch.dispose();
    for (final engine in _cloudEngines.values) {
      unawaited(engine.dispose().catchError((Object _) {}));
    }
    _cloudEngines.clear();
    final server = _serverEngine;
    if (server != null) unawaited(server.dispose().catchError((Object _) {}));
    advancedFeatures.dispose();
    startupMode.dispose();
    themeChoice.dispose();
    usageLog.dispose();
    automaticUpdateCheck.dispose();
  }
}
