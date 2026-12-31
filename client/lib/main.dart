import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/memory_model_page.dart';
import 'screens/campaign_settings_page.dart';
import 'screens/campaign_creation_page.dart';
import 'screens/game_master_creation_page.dart';
import 'services/campaigns/campaign_store.dart' show GameMasterStoryStore;
import 'screens/credits_page.dart';
import 'screens/character_library_page.dart';
import 'screens/crash_reports_page.dart';
import 'screens/get_started_page.dart';
import 'screens/providers_page.dart';
import 'screens/reports_page.dart';
import 'screens/resume_campaign_page.dart';
import 'screens/settings_page.dart';
import 'screens/widgets/character_portrait.dart';
import 'screens/widgets/new_campaign_model.dart';
import 'screens/starter_quests_page.dart';
import 'screens/widgets/new_dot.dart';
import 'screens/widgets/whats_new_card.dart';
import 'services/settings/first_use_store.dart';
import 'services/whats_new/whats_new.dart';
import 'screens/widgets/backup_restore.dart';
import 'screens/widgets/cost_notices.dart';
import 'screens/widgets/meaning_memory_settings.dart';
import 'screens/widgets/hear_your_story.dart';
import 'screens/widgets/make_it_yours.dart';
import 'screens/widgets/memory_model_banner.dart';
import 'screens/widgets/update_banner.dart';
import 'screens/widgets/update_dialog.dart';
import 'screens/widgets/usage_log_notice.dart';
import 'screens/widgets/messages.dart';
import 'services/app_build.dart';
import 'services/app_services.dart';
import 'services/bundled_licenses.dart';
import 'services/crash/crash_reports.dart';
import 'services/local_database.dart';
import 'services/model_router.dart';
import 'services/provider_catalog.dart';
import 'services/providers_controller.dart';
import 'services/provider_mode.dart';
import 'services/secure_key_store.dart';
import 'services/settings/startup_mode_store.dart';
import 'services/usage/usage_recorder.dart';
import 'theme/book_transitions.dart';
import 'theme/closed_books.dart';
import 'theme/open_book.dart';
import 'theme/storybook_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerBundledLicenses();
  await startApp();
}

const appTitle = 'AzeRPG';

/// Decides what this start shows of the what's-new card, New dots and coach
/// marks (#937). Guidance is a hint: nothing here may stop the app opening.
Future<void> _startFirstUse(AppServices services) async {
  try {
    final bool hasCampaigns;
    try {
      hasCampaigns = (await services.campaignStore.listCampaigns()).isNotEmpty;
    } catch (error) {
      debugPrint('campaigns unreadable for the first-use check: $error');
      // Cannot tell a fresh install from an update: show nothing.
      return;
    }
    List<WhatsNewRelease> releases;
    try {
      releases = await services.whatsNew.load();
    } catch (error) {
      debugPrint("what's new unreadable: $error");
      releases = const [];
    }
    await services.firstUse.startUp(
      releases: releases,
      currentVersion: appVersion,
      hasCampaigns: hasCampaigns,
    );
  } catch (error) {
    debugPrint('first-use start-up failed: $error');
  }
}

/// Opens local storage and runs the app. Shows [StartupErrorApp] when
/// storage cannot be opened.
Future<void> startApp() async {
  final LocalDatabase localDatabase;
  try {
    localDatabase = await LocalDatabase.open();
  } catch (error) {
    debugPrint('local database failed to open: $error');
    runApp(
      StartupErrorApp(
        onRetry: startApp,
        newerData: error is LocalDatabaseNewerException,
      ),
    );
    return;
  }
  final services = AppServices.configured(database: localDatabase);
  // Uncaught errors are kept on the device from here on (see
  // docs/operations/observability.md).
  CrashReporter(services.crashReports).install();
  // The first frame already shows the saved Advanced features and theme
  // choices.
  await Future.wait([
    services.advancedFeatures.load(),
    services.startupMode.load(),
    services.themeChoice.load(),
    // On unless the player turned it off: the notice at launch needs it.
    services.usageLog.load(),
  ]);
  // A chosen default opens in its mode at once; otherwise the app opens in
  // the mode used last, Simple on a first install (#789, #936).
  await services.startupMode.applyTo(services.advancedFeatures);
  // A first install is offered the starter quests once the key is saved
  // (#936).
  final firstRun = await services.starterQuestsShown.isFirstRun(
    services.campaignStore,
  );
  // What an update or a fresh install shows of the what's-new card, New dots
  // and coach marks (#937).
  await _startFirstUse(services);
  // Before any key is read: were saved keys lost in the plugin upgrade?
  await services.checkKeyStore();
  // Copies of one saved character, such as a card imported twice before
  // the app asked about saved names, are removed once, before anything
  // lists them (#974). A failure leaves them, to try at the next start.
  try {
    await services.characterLibrary.removeDuplicatesOnce();
  } catch (error) {
    debugPrint('duplicate characters not removed: ${error.runtimeType}');
  }
  // Characters deleted while a campaign used them, once none does.
  try {
    await services.characterLibrary.purgeHidden();
  } catch (error) {
    debugPrint('deleted characters not purged: ${error.runtimeType}');
  }
  // Pictures no character, campaign or safety copy uses any more (#1365).
  try {
    await services.portraitCleaner.removeUnused();
  } catch (error) {
    debugPrint('unused portraits not removed: ${error.runtimeType}');
  }
  runApp(AzeRpgApp(services: services, showFirstRun: firstRun));
  // Reports made offline (#656).
  unawaited(services.replyReports.sendWaiting());
}

/// Shown when local storage cannot be opened at startup.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({
    required this.onRetry,
    this.newerData = false,
    this.themeMode = ThemeMode.system,
    super.key,
  });

  final Future<void> Function() onRetry;

  /// The saved data was written by a newer version of the app, which this
  /// one must not open.
  final bool newerData;

  /// The theme to use. Storage could not be opened, so the saved choice is
  /// unknown: startup leaves this as [ThemeMode.system] (#466).
  final ThemeMode themeMode;

  static const _message =
      'AzeRPG could not open its saved data. Close other '
      'copies of AzeRPG, check that the app can write to its data folder, '
      'then try again. Your saved data has not been changed.';

  static const _newerMessage =
      'Your saved data comes from a newer version '
      'of AzeRPG, and this version cannot open it safely. Install the newer '
      'version again to keep playing. Your saved data has not been changed.';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      theme: storybookTheme(),
      darkTheme: candlelightTheme(),
      themeMode: themeMode,
      // The home route: the book shows no ribbon and Esc does nothing.
      home: OpenBook.pages(
        title: appTitle,
        left: [
          Text(
            newerData ? _newerMessage : _message,
            key: const Key('startup-error'),
          ),
          const SizedBox(height: StorybookSpacing.page),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown once at start-up when an upgrade of the secure storage plugin lost
/// the saved API keys (#842).
const keyLossMessage =
    'Your saved API keys could not be carried over by this update. '
    'Open Providers and paste each key again.';

class AzeRpgApp extends StatefulWidget {
  /// Runs the app with [services]. Without them, it builds the configured
  /// services on [localDatabase], which must then be given, and closes them
  /// when it is removed.
  const AzeRpgApp({
    this.services,
    this.localDatabase,
    this.keyStore,
    this.pickBundle,
    this.saveBundle,
    this.showFirstRun = false,
    super.key,
  }) : assert(services != null || localDatabase != null);

  /// Offers the starter quests when the home opens (#936). startApp sets it
  /// on a first install; tests that start on the home leave it off.
  final bool showFirstRun;

  final AppServices? services;
  final LocalDatabaseApi? localDatabase;

  /// Where the configured services keep provider keys; the platform's secure
  /// storage by default. Tests pass one (#595). Unused when [services] is
  /// given.
  final SecureKeyStore? keyStore;

  /// Chooses the file to restore from (#560); the platform file picker by
  /// default. Tests pass one.
  final PickBundle? pickBundle;

  /// Saves a backup (#560); the platform save dialog by default. Tests pass
  /// one.
  final SaveBundle? saveBundle;

  @override
  State<AzeRpgApp> createState() => _AzeRpgAppState();
}

class _AzeRpgAppState extends State<AzeRpgApp> {
  late final AppServices _services =
      widget.services ??
      AppServices.configured(
        database: widget.localDatabase!,
        keyStore: widget.keyStore,
      );

  /// Tells the book transitions which screens open from the menu (#338).
  final _bookRoutes = BookRouteObserver();

  /// Records screens and taps for the usage log (#967), in one place.
  late final _usage = UsageRecorder(_services.usageLog);

  @override
  void initState() {
    super.initState();
    // Already loaded by startApp; this covers an app built on a database.
    unawaited(_services.themeChoice.load());
    unawaited(_services.usageLog.load());
    _usage.start();
  }

  @override
  void dispose() {
    _usage.stop();
    if (widget.services == null) _services.close();
    super.dispose();
  }

  CampaignsPage _home() => CampaignsPage(
    services: _services,
    pickBundle: widget.pickBundle,
    saveBundle: widget.saveBundle,
    firstRun: widget.showFirstRun,
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _services.themeChoice,
    // The scope is above the navigator, so every screen and dialog can reach
    // it (#1059).
    builder: (context, _) => NoticeScope(
      store: _services.notices,
      child: PortraitScope(
        store: _services.portraits,
        creator: _services.portraitCreator,
        reports: _services.replyReports,
        child: MaterialApp(
          title: appTitle,
          theme: storybookTheme(),
          darkTheme: candlelightTheme(),
          // Follow system, storybook or candlelight, from Tools › Theme (#466).
          themeMode: _services.themeChoice.mode,
          home: _home(),
          navigatorObservers: [_bookRoutes, _usage.observer],
          routes: {
            '/campaigns': (_) => _home(),
            // The one place for providers and keys (#449). The old OpenRouter
            // page and its '/settings' route are gone: OpenRouter is a card
            // here.
            '/providers': (_) => _ProvidersRoute(services: _services),
          },
        ),
      ),
    ),
  );
}

class CampaignsPage extends StatefulWidget {
  const CampaignsPage({
    required this.services,
    this.pickBundle,
    this.saveBundle,
    this.firstRun = false,
    super.key,
  });

  final AppServices services;

  /// Opens the starter quests once, after the key is saved (#936).
  final bool firstRun;

  /// Passed to Restore from backup (#560); the platform picker when null.
  final PickBundle? pickBundle;

  /// Passed to Back up everything (#560), to Resume's exports and to play's
  /// Export story (#548, #573); the platform dialog when null.
  final SaveBundle? saveBundle;

  @override
  State<CampaignsPage> createState() => _CampaignsPageState();
}

class _CampaignsPageState extends State<CampaignsPage> {
  AppServices get services => widget.services;

  /// Whether the home offers **Finish setting up**: no storyteller is
  /// connected (#1165).
  bool _needsSetup = false;

  Future<void> _checkSetup() async {
    final needs = (await _getStartedState()).storyteller == false;
    if (mounted && needs != _needsSetup) setState(() => _needsSetup = needs);
  }

  /// What Get started shows as done, read from the saved key and the stories.
  /// A setting that cannot be read reads as not done.
  Future<GetStartedState> _getStartedState() async {
    bool? storyteller;
    if (services.mode == ProviderMode.direct) {
      try {
        storyteller = await _storyProviderReady();
      } catch (error) {
        debugPrint('storyteller unreadable: ${error.runtimeType}');
        storyteller = false;
      }
    }
    var story = false;
    try {
      story = (await services.campaignStore.listCampaigns()).isNotEmpty;
    } catch (error) {
      debugPrint('campaigns unreadable: ${error.runtimeType}');
    }
    return (storyteller: storyteller, story: story);
  }

  /// Opens Get started (#1165): on a first install, from the home's
  /// **Finish setting up**, and from Tools. Leaving it in any way but closing
  /// the app keeps it from opening by itself again.
  Future<void> _openGetStarted() async {
    final navigator = Navigator.of(context);
    // A way into a story closes the page first, so play returns to the home.
    void leaveFor(Future<void> Function() open) {
      navigator.pop();
      unawaited(open());
    }

    await navigator.push(
      MaterialPageRoute<void>(
        builder: (pageContext) => GetStartedPage(
          load: _getStartedState,
          onConnect: () => navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => _ProvidersRoute(
                services: services,
                onContinue: navigator.pop,
              ),
            ),
          ),
          onStarterQuests: () => leaveFor(() => _openStarterQuests(context)),
          onOwnCard: () => leaveFor(
            () => _afterKey(
              context,
              (route) => _playCreationRoute(route, importCard: true),
            ),
          ),
          onOwnCampaign: () => leaveFor(() => _openNewCampaign(context)),
          onExplore: navigator.pop,
          notice: _usageLogNotice(pageContext),
          onRestore: () => _restoreNow(pageContext),
          comfort: MakeItYours(
            textSize: services.storyTextSize,
            theme: services.themeChoice,
            onThemeChanged: _setTheme,
            advanced: services.advancedFeatures,
            onAdvancedChanged: _setAdvancedFeatures,
          ),
          memory: MeaningMemorySettings(search: services.meaningSearch),
          voice: switch (services.speech) {
            final speech? => HearYourStory(
              speech: speech,
              settings: services.readAloud,
              onOpenProviders: () => navigator.push(
                MaterialPageRoute<void>(
                  builder: (_) => _ProvidersRoute(services: services),
                ),
              ),
            ),
            null => null,
          },
        ),
      ),
    );
    await services.starterQuestsShown.markShown();
    if (mounted) await _checkSetup();
  }

  Widget _usageLogNotice(BuildContext context) => UsageLogNotice(
    log: services.usageLog,
    onTurnOffFailed: () => context.showMessage(
      'The usage log choice could not be saved. '
      'It applies until AzeRPG closes.',
    ),
  );

  @override
  void initState() {
    super.initState();
    // Already loaded by startApp; this covers an app built on a database.
    unawaited(services.advancedFeatures.load());
    // Says whether the home offers the memory model (#1092).
    unawaited(services.meaningSearch.load());
    // The daily update check (#776) runs after the first frame, so it never
    // delays start-up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.firstRun && mounted) {
        // Get started offers it; the home's banner waits for another day.
        services.meaningSearch.holdOffer();
        unawaited(_openGetStarted());
        return;
      }
      unawaited(_checkSetup());
      unawaited(services.automaticUpdateCheck.runIfDue());
      // Keys lost in a plugin upgrade read as missing; say so here, once,
      // and point to where they are entered again (#842).
      if (mounted && services.takeKeyLossNotice()) {
        context.showMessage(keyLossMessage);
      }
    });
  }

  void _setAutomaticUpdates(bool on) {
    unawaited(
      services.automaticUpdateCheck.setAutomatic(on: on).catchError((Object e) {
        debugPrint('update check setting not saved: $e');
        if (mounted) {
          context.showMessage(
            'The update setting could not be saved. '
            'The change applies until AzeRPG closes.',
          );
        }
      }),
    );
  }

  void _setAdvancedFeatures(bool on) {
    unawaited(
      services.advancedFeatures.set(on: on).catchError((Object error) {
        debugPrint('advanced features setting not saved: $error');
        if (mounted) {
          context.showMessage(
            'Advanced features could not be saved. '
            'The change applies until AzeRPG closes.',
          );
        }
      }),
    );
  }

  void _setStartupMode(StartupMode mode) {
    unawaited(
      services.startupMode.set(mode).catchError((Object error) {
        debugPrint('start-up mode setting not saved: $error');
        if (mounted) {
          context.showMessage(
            'The start-up mode could not be saved. '
            'The change applies until AzeRPG closes.',
          );
        }
      }),
    );
  }

  void _setTheme(ThemeMode mode) {
    unawaited(
      services.themeChoice.set(mode).catchError((Object error) {
        debugPrint('theme setting not saved: $error');
        if (mounted) {
          context.showMessage(
            'The theme could not be saved. '
            'The change applies until AzeRPG closes.',
          );
        }
      }),
    );
  }

  /// Builds a screen opened from the menu with the current Advanced features
  /// setting, and again whenever it changes, so an open screen follows the
  /// mode (#578). Settings are passed as listenables, not copied when a page
  /// opens; see docs/decisions/ADR-019-settings-as-listenables.md.
  Widget _followingAdvanced(Widget Function(bool advanced) build) =>
      ListenableBuilder(
        listenable: services.advancedFeatures,
        builder: (_, _) => build(services.advancedFeatures.isOn),
      );

  void _openCampaignSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _followingAdvanced(
          (advanced) => CampaignSettingsPage(
            // A new state per mode: the page loads its defaults when it opens.
            key: ValueKey(advanced),
            defaults: services.defaultPromptSettings,
            // The default house rules, with Advanced features on (#670).
            houseRules: advanced ? services.defaultHouseRules : null,
            // And the default engine rules (#683).
            engineRules: advanced ? services.defaultEngineRules : null,
            // And the default for New places (#806).
            newPlaces: advanced ? services.defaultNewPlaces : null,
            models: services.modelCatalog,
            providers: services.directModels,
            fillGenerator: services.campaignFillGenerator(),
            library: services.characterLibrary,
          ),
        ),
      ),
    );
  }

  bool _openingNewCampaign = false;

  /// Opens campaign creation. In direct mode with no key saved, the key step
  /// comes first, and saving a key replaces it with creation (#434).
  Future<void> _openNewCampaign(BuildContext context) =>
      _afterKey(context, _creationRoute);

  /// Opens the starter quests: from the home's Tools, and by itself once on a
  /// first install (#936). As for a new campaign, the key step comes first
  /// when no key is saved, and saving one replaces it with the chooser.
  Future<void> _openStarterQuests(BuildContext context) =>
      _afterKey(context, _starterQuestsRoute);

  /// Pushes the screen [route] makes. Offline builds never use a key
  /// (ADR-013, #434). In direct mode the key step comes first until the
  /// provider used for stories can play (#449).
  Future<void> _afterKey(
    BuildContext context,
    MaterialPageRoute<void> Function(BuildContext context) route,
  ) async {
    if (_openingNewCampaign) return;
    _openingNewCampaign = true;
    try {
      final navigator = Navigator.of(context);
      final needsKey =
          services.mode == ProviderMode.direct && !await _storyProviderReady();
      if (!context.mounted) return;
      if (!needsKey) {
        unawaited(navigator.push(route(context)));
        return;
      }
      unawaited(
        navigator
            .push(
              MaterialPageRoute<void>(
                builder: (_) => _ProvidersRoute(
                  services: services,
                  onContinue: () =>
                      unawaited(navigator.pushReplacement(route(context))),
                ),
              ),
            )
            .then((_) => _checkSetup()),
      );
    } finally {
      _openingNewCampaign = false;
    }
  }

  /// The starter-quest chooser (#936). A quest starts as a campaign and play
  /// takes the chooser's place; Skip goes back to the home.
  MaterialPageRoute<void> _starterQuestsRoute(BuildContext context) =>
      MaterialPageRoute<void>(
        builder: (pageContext) => StarterQuestsPage(
          quests: services.starterQuests.load,
          start: services.starterQuestStarter.start,
          onShown: () => unawaited(services.starterQuestsShown.markShown()),
          onStarted: (campaign) => _openConversation(
            pageContext,
            campaign.id,
            title: campaign.title,
            replace: true,
          ),
          onSkip: () => unawaited(Navigator.of(pageContext).maybePop()),
        ),
      );

  /// Whether the provider new campaigns tell their story with (the default
  /// settings' provider; OpenRouter when none is saved or they cannot be
  /// read) has its key, or needs none (#446, #449).
  Future<bool> _storyProviderReady() async {
    var provider = openRouterProviderId;
    try {
      final defaults = await services.defaultPromptSettings.load();
      provider = defaults?.modelSettings.provider ?? openRouterProviderId;
    } catch (_) {
      // As a new campaign does with unreadable defaults.
    }
    return await services.modelRouter.readiness(provider) ==
        ProviderReadiness.ready;
  }

  /// The story model new campaigns play with: the default settings', or
  /// OpenRouter's default when none are saved or they cannot be read
  /// (#531).
  Future<ModelContext?> _defaultStoryModel() async {
    CampaignModelSettings? settings;
    try {
      settings = (await services.defaultPromptSettings.load())?.modelSettings;
    } catch (_) {
      // As a new campaign does with unreadable defaults.
    }
    return services.modelRouter.turnsModelContext(
      settings ?? const CampaignModelSettings(),
    );
  }

  /// The story model choice of the New campaign screens (#1024); null
  /// offline, which asks no model.
  NewCampaignModels? get _newCampaignModels {
    final settings = services.campaignModelSettingsService;
    if (settings == null) return null;
    return NewCampaignModels(
      defaults: () async =>
          (await services.defaultPromptSettings.load())?.modelSettings,
      save: settings.set,
      router: services.directModels,
      catalog: services.modelCatalog,
    );
  }

  /// New campaign: first Play a character or Direct a story (#781), when the
  /// store can make one; else straight to Play a character.
  MaterialPageRoute<void> _creationRoute(BuildContext context) {
    final play = _playCreationRoute(context);
    if (services.campaignStore is! GameMasterStoryStore) return play;
    return MaterialPageRoute<void>(
      builder: (_) => NewCampaignKindPage(
        play: play.builder,
        direct: (_) => GameMasterCreationPage(
          campaignStore: services.campaignStore,
          lorebookSuggester: services.lorebookSuggester,
          cardCharacters: services.cardCharacters,
          library: services.characterLibrary,
          models: _newCampaignModels,
          relationshipKind: services.relationshipKindService,
          relationshipPace: services.relationshipPaceService,
          onCreated: (campaign) {
            _openConversation(
              context,
              campaign.id,
              title: campaign.title,
              replace: true,
            );
          },
        ),
      ),
    );
  }

  MaterialPageRoute<void> _playCreationRoute(
    BuildContext context, {
    bool importCard = false,
  }) => MaterialPageRoute<void>(
    builder: (_) => _followingAdvanced(
      (advanced) => CampaignCreationPage(
        campaignStore: services.campaignStore,
        characterGenerator: services.characterGenerator,
        cardRepairer: services.cardRepairer,
        lorebookSuggester: services.lorebookSuggester,
        cardCharacters: services.cardCharacters,
        relationshipSuggester: services.relationshipSuggester,
        playStyles: true,
        importCardOnOpen: importCard,
        contentLimits: true,
        explicitMode: services.explicitMode,
        advancedFeatures: advanced,
        // Fills the House rules box (#670).
        defaultHouseRules: services.defaultHouseRules.load,
        // Starts a D&D 5e campaign's Engine rules (#683).
        defaultEngineRules: services.defaultEngineRules.load,
        defaultNewPlaces: services.defaultNewPlaces.load,
        // Expand and Fill in the rest (#718); offline asks no model.
        fillGenerator: services.campaignFillGenerator(),
        // Offers the characters saved on this device (#736).
        library: services.characterLibrary,
        // The default story model, for the note when the cards are large
        // for its context (#531). Offline asks no model.
        storyModel: services.directModels == null ? null : _defaultStoryModel,
        models: _newCampaignModels,
        relationshipKind: services.relationshipKindService,
        relationshipPace: services.relationshipPaceService,
        onCreated: (campaign) {
          // One page turn from creation to play, not a close and an open.
          _openConversation(
            context,
            campaign.id,
            title: campaign.title,
            replace: true,
          );
        },
      ),
    ),
  );

  /// What the play screen needs, the same on every path into play (#573).
  PlayServices get _play => PlayServices(
    streamClient: services.turnStream,
    cache: services.cache,
    outlines: services.outlineService,
    npcState: services.npcStateService,
    journal: services.journalService,
    places: services.placesService,
    cast: services.campaignCastService,
    characters: services.campaignCharactersService,
    characterSaver: services.characterSaver,
    playStyle: services.playStyleService,
    levelUps: services.levelUpService,
    campaignStore: services.campaignStore,
    arcs: services.arcService,
    contentLimits: services.contentLimitsService,
    houseRules: services.houseRulesService,
    relationshipKind: services.relationshipKindService,
    relationshipPace: services.relationshipPaceService,
    modelSettings: services.campaignModelSettingsService,
    models: services.modelCatalog,
    providers: services.directModels,
    keyStore: services.keyStore,
    textSize: services.storyTextSize,
    readAloud: services.readAloud,
    speech: services.speech,
    storyVoices: services.storyVoices,
    directorMode: services.directorMode,
    turnEvents: services.turnEvents,
    replyReports: services.replyReports,
    narrationVariety: services.narrationVariety,
    outlineJudge: services.outlineJudge,
    narrationCheck: services.narrationCheck,
    encounters: services.encounters,
    defaultModels: services.defaultModels,
    story: services.storyExporter,
    saveStory: widget.saveBundle,
    firstUse: services.firstUse,
    advancedFeatures: services.advancedFeatures.isOn,
    advancedSettings: services.advancedFeatures,
  );

  /// Opens play. With [replace], it takes the place of the screen on top.
  /// [title] names the campaign in the app bar (#549).
  void _openConversation(
    BuildContext context,
    String campaignId, {
    String? title,
    bool replace = false,
  }) => unawaited(
    _play.open(context, campaignId, title: title, replace: replace),
  );

  /// Whether a backup or restore is under way (#560): Tools disables both
  /// until it ends.
  bool _backupBusy = false;

  Future<void> _whileBackupBusy(Future<void> Function() action) async {
    if (_backupBusy) return;
    setState(() => _backupBusy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  /// Tools › Back up everything (#560), in both modes.
  void _backUp(BuildContext context) => unawaited(
    _whileBackupBusy(
      () => backUpEverything(
        context,
        services.campaignPorter,
        save: widget.saveBundle,
      ),
    ),
  );

  /// Tools › Restore from backup (#560), in both modes. A restored theme
  /// applies at once.
  void _restore(BuildContext context) => unawaited(_restoreNow(context));

  /// Restores a backup; true when something came back.
  Future<bool> _restoreNow(BuildContext context) async {
    var restored = false;
    await _whileBackupBusy(() async {
      restored = await restoreFromBackup(
        context,
        services.campaignPorter,
        pick: widget.pickBundle,
        safetyCopies: services.safetyCopies,
      );
      if (restored) {
        await services.themeChoice.reload();
        await services.readAloud.reload();
      }
    });
    return restored;
  }

  /// Tools › Reports (#656), in both modes.
  void _openReports(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportsPage(reports: services.replyReports),
      ),
    );
  }

  void _openCrashReports(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CrashReportsPage(store: services.crashReports),
      ),
    );
  }

  /// Tools › Characters (#561), in both modes.
  void _openCharacters(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _followingAdvanced(
          (advanced) => CharacterLibraryPage(
            library: services.characterLibrary,
            cardCharacters: services.cardCharacters,
            starters: services.starterCharacters,
            saveFile: widget.saveBundle,
            campaignStore: services.campaignStore,
            generator: services.characterGenerator,
            repairer: services.cardRepairer,
            lorebookSuggester: services.lorebookSuggester,
            advancedFeatures: advanced,
          ),
        ),
      ),
    );
  }

  void _openResume(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _followingAdvanced(
          (_) => ResumeCampaignPage(
            campaignStore: services.campaignStore,
            play: _play,
            porter: services.campaignPorter,
            deleter: services.campaignDeleter,
            duplicator: services.campaignDuplicator,
            safetyCopies: services.safetyCopies,
            saveBundle: widget.saveBundle,
          ),
        ),
      ),
    );
  }

  /// Tools › Check for updates (#775), on a build that checks.
  void _checkForUpdates(BuildContext context) => unawaited(
    checkForUpdates(
      context,
      checker: services.updateChecker,
      openLink: openLinkExternally,
      onBackUp: _backupBusy ? null : () => _backUp(context),
    ),
  );

  /// Settings (#951): theme, mode, updates and what's new.
  void _openSettings(BuildContext context) {
    unawaited(services.firstUse.markOpened(NewDotIds.settings));
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          theme: services.themeChoice,
          onThemeChanged: _setTheme,
          advancedFeatures: services.advancedFeatures,
          onAdvancedChanged: _setAdvancedFeatures,
          startupMode: services.startupMode,
          onStartupModeChanged: _setStartupMode,
          automaticUpdates: services.automaticUpdateCheck,
          onAutomaticUpdatesChanged: _setAutomaticUpdates,
          firstUse: services.firstUse,
          releases: services.whatsNew.load,
          usageLog: services.usageLog,
          meaningMemory: services.meaningSearch,
        ),
      ),
    );
  }

  /// Tools › Memory enhancement (#1092), in both modes.
  void _openMemoryModel(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MemoryModelPage(search: services.meaningSearch),
      ),
    );
  }

  void _openCredits(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CreditsPage(
          name: appTitle,
          version: appVersionLabel(),
          updateChecker: services.updateChecker,
          onBackUp: () => _backUp(context),
          legalese: 'Fonts and artwork: see their licenses below.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    // The Tools menu shows the current theme too (#466).
    listenable: Listenable.merge([
      services.advancedFeatures,
      services.startupMode,
      services.themeChoice,
      services.automaticUpdateCheck,
      services.meaningSearch,
    ]),
    builder: (context, _) => _buildHome(context),
  );

  Widget _buildHome(BuildContext context) {
    final advanced = services.advancedFeatures.isOn;
    // The main actions first, then the support screens, quieter, under Tools.
    // Simple mode keeps New campaign and Continue only (#435).
    final actions = [
      FilledButton.icon(
        onPressed: () => unawaited(_openNewCampaign(context)),
        icon: const Icon(Icons.auto_stories_outlined),
        label: const Text('New campaign'),
      ),
      FilledButton.icon(
        key: const Key('home-continue'),
        onPressed: () => _openResume(context),
        icon: const Icon(Icons.bookmark_outline),
        label: Text(advanced ? 'Resume campaign' : 'Continue'),
      ),
      if (advanced) ...[
        OutlinedButton.icon(
          onPressed: () => _openCampaignSettings(context),
          icon: const Icon(Icons.tune),
          label: const Text('Campaign settings'),
        ),
      ],
    ];
    // The one place for providers and keys, in both modes (#449).
    final providers = (
      'Providers',
      () => unawaited(
        Navigator.of(context)
            .pushNamed('/providers')
            .then((_) => _checkSetup()),
      ),
    );
    final getStarted = ('Get started', () => unawaited(_openGetStarted()));
    // The saved characters, in both modes (#561).
    final characters = ('Characters', () => _openCharacters(context));
    // The ready-made stories, offered once on a first install (#936).
    final starterQuests = (
      'Starter quests',
      () {
        unawaited(services.firstUse.markOpened(NewDotIds.starterQuests));
        unawaited(_openStarterQuests(context));
      },
    );
    // The model that finds memories by meaning (#1092).
    final memoryModel = ('Memory enhancement', () => _openMemoryModel(context));
    // Back up and restore everything, in both modes (#560).
    final backup = [
      ('Back up everything', _backupBusy ? null : () => _backUp(context)),
      ('Restore from backup', _backupBusy ? null : () => _restore(context)),
    ];
    // Check for updates, in both modes, on a release build with a channel.
    final updates = [
      if (services.updateChecker.enabled)
        ('Check for updates', () => _checkForUpdates(context)),
    ];
    final book = ClosedBooks(
      title: appTitle,
      // The memory model's offer, in its own strip below the books (#1092).
      footer: services.meaningSearch.offered
          ? Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: MemoryModelBanner(
                  search: services.meaningSearch,
                  onOpen: () => _openMemoryModel(context),
                ),
              ),
            )
          : null,
      menu: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UpdateBanner(
            check: services.automaticUpdateCheck,
            platform: services.updateChecker.platform,
            onBackUp: _backupBusy ? null : () => _backUp(context),
          ),
          WhatsNewCard(
            store: services.firstUse,
            releases: services.whatsNew.load,
          ),
          if (_needsSetup) ...[
            FilledButton.tonalIcon(
              key: const Key('home-finish-setup'),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => unawaited(_openGetStarted()),
              icon: const Icon(Icons.checklist),
              label: const Text('Finish setting up'),
            ),
            const SizedBox(height: StorybookSpacing.small),
          ],
          _MenuGrid(children: actions),
          const SizedBox(height: StorybookSpacing.small),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _SettingsButton(
                  firstUse: services.firstUse,
                  onPressed: () => _openSettings(context),
                ),
                _ToolsMenu(
                  // Credits stays in both modes: the SRD 5.2.1 CC-BY and font
                  // licenses require attribution (#435).
                  entries: advanced
                      ? [
                          getStarted,
                          providers,
                          characters,
                          starterQuests,
                          memoryModel,
                          ...backup,
                          ...updates,
                          ('Reports', () => _openReports(context)),
                          ('Crash reports', () => _openCrashReports(context)),
                          ('Credits and licenses', () => _openCredits(context)),
                        ]
                      : [
                          getStarted,
                          providers,
                          characters,
                          starterQuests,
                          memoryModel,
                          ...backup,
                          ...updates,
                          ('Reports', () => _openReports(context)),
                          ('Credits and licenses', () => _openCredits(context)),
                        ],
                  firstUse: services.firstUse,
                  newDots: const {'Starter quests': NewDotIds.starterQuests},
                ),
              ],
            ),
          ),
        ],
      ),
    );
    // The usage log notice floats over the top, so it takes no room from the
    // menu on a small screen (#967). It is gone once the player answers it.
    return Stack(
      children: [
        book,
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Material(
                  type: MaterialType.transparency,
                  child: _usageLogNotice(context),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The main actions in one column, or two when the card is wide enough.
class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.children});

  final List<Widget> children;

  static const double _twoColumnsWidth = 440;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = StorybookSpacing.small;
        final columns = constraints.maxWidth >= _twoColumnsWidth ? 2 : 1;
        final rows = [
          for (var i = 0; i < children.length; i += columns)
            children.sublist(i, (i + columns).clamp(0, children.length)),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, row) in rows.indexed) ...[
              if (index > 0) const SizedBox(height: gap),
              Row(
                children: [
                  for (final (column, button) in row.indexed) ...[
                    if (column > 0) const SizedBox(width: gap),
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: button,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The Settings entry on the home screen, with a New dot until opened once.
class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.firstUse, required this.onPressed});

  final FirstUseStore firstUse;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('home-settings'),
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    onPressed: onPressed,
    icon: const Icon(Icons.settings_outlined),
    label: NewDot(
      store: firstUse,
      id: NewDotIds.settings,
      child: const Text('Settings'),
    ),
  );
}

/// The support screens, behind one quiet "Tools" button: destinations and
/// one-shot actions only. The settings are on the Settings screen (#951).
/// Providers is here in both modes (#449); with Advanced features on the home
/// shows it too. Back up everything and Restore from backup are here in both
/// modes (#560).
class _ToolsMenu extends StatelessWidget {
  const _ToolsMenu({
    required this.entries,
    required this.firstUse,
    required this.newDots,
  });

  /// Each entry's label and action; a null action disables it.
  final List<(String, VoidCallback?)> entries;

  /// Which entries can carry a New dot, by label (#937), and what says so.
  final FirstUseStore firstUse;
  final Map<String, String> newDots;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        for (final (label, onPressed) in entries)
          MenuItemButton(
            onPressed: onPressed,
            child: switch (newDots[label]) {
              final id? => NewDot(store: firstUse, id: id, child: Text(label)),
              null => Text(label),
            },
          ),
      ],
      builder: (context, controller, _) => TextButton.icon(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.handyman_outlined),
        label: ListenableBuilder(
          listenable: firstUse,
          builder: (context, _) => firstUse.anyNew(newDots.values)
              ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Tools'),
                    SizedBox(width: 8),
                    Badge(key: Key('tools-new-dot'), smallSize: 8),
                  ],
                )
              : const Text('Tools'),
        ),
      ),
    );
  }
}

/// Owns the Providers page's controller so it is disposed with the route.
class _ProvidersRoute extends StatefulWidget {
  const _ProvidersRoute({required this.services, this.onContinue});

  final AppServices services;

  /// Makes the page the step before the first campaign (#434, #449).
  final VoidCallback? onContinue;

  @override
  State<_ProvidersRoute> createState() => _ProvidersRouteState();
}

class _ProvidersRouteState extends State<_ProvidersRoute> {
  late final ProvidersController _controller = ProvidersController(
    keyStore: widget.services.keyStore,
    loadCatalog: ProviderCatalogLoader.shared.load,
    clientFor: widget.services.clientForCatalog,
    customStore: widget.services.customProviders,
    customClientFor: widget.services.clientForDescription,
    defaults: widget.services.defaultPromptSettings,
    paidClientFor: widget.services.clientForPaid,
    myProviders: widget.services.myProviders,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.services.advancedFeatures,
    builder: (_, _) => ProvidersPage(
      controller: _controller,
      onContinue: widget.onContinue,
      advanced: widget.services.advancedFeatures.isOn,
      router: widget.services.directModels,
      openRouterModels: widget.services.modelCatalog,
    ),
  );
}
