import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/campaign_settings_page.dart';
import 'screens/campaign_creation_page.dart';
import 'screens/conversation_page.dart';
import 'screens/credits_page.dart';
import 'screens/crash_reports_page.dart';
import 'screens/turn_events_page.dart';
import 'screens/openrouter_settings_page.dart';
import 'screens/providers_page.dart';
import 'screens/resume_campaign_page.dart';
import 'screens/widgets/messages.dart';
import 'services/app_build.dart';
import 'services/app_services.dart';
import 'services/bundled_licenses.dart';
import 'services/crash/crash_reports.dart';
import 'services/local_cache.dart';
import 'services/local_database.dart';
import 'services/openrouter_connection_controller.dart';
import 'services/provider_catalog.dart';
import 'services/providers_controller.dart';
import 'services/provider_mode.dart';
import 'services/secure_key_store.dart';
import 'theme/closed_books.dart';
import 'theme/open_book.dart';
import 'theme/storybook_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerBundledLicenses();
  await startApp();
}

const appTitle = 'AzeRPG';

/// Opens local storage and runs the app. Shows [StartupErrorApp] when
/// storage cannot be opened.
Future<void> startApp() async {
  final LocalDatabase localDatabase;
  try {
    localDatabase = await LocalDatabase.open();
  } catch (error) {
    debugPrint('local database failed to open: $error');
    runApp(StartupErrorApp(
        onRetry: startApp, newerData: error is LocalDatabaseNewerException));
    return;
  }
  final services = AppServices.configured(database: localDatabase);
  // Uncaught errors are kept on the device from here on (see
  // docs/operations/observability.md).
  CrashReporter(services.crashReports).install();
  // The first frame already shows the saved Advanced features choice.
  await services.advancedFeatures.load();
  runApp(AzeRpgApp(services: services));
}

/// Shown when local storage cannot be opened at startup.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp(
      {required this.onRetry, this.newerData = false, super.key});

  final Future<void> Function() onRetry;

  /// The saved data was written by a newer version of the app, which this
  /// one must not open.
  final bool newerData;

  static const _message = 'AzeRPG could not open its saved data. Close other '
      'copies of AzeRPG, check that the app can write to its data folder, '
      'then try again. Your saved data has not been changed.';

  static const _newerMessage = 'Your saved data comes from a newer version '
      'of AzeRPG, and this version cannot open it safely. Install the newer '
      'version again to keep playing. Your saved data has not been changed.';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      theme: storybookTheme(),
      darkTheme: candlelightTheme(),
      // The home route: the book shows no ribbon and Esc does nothing.
      home: OpenBook.pages(
        title: appTitle,
        left: [
          Text(newerData ? _newerMessage : _message,
              key: const Key('startup-error')),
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

class AzeRpgApp extends StatefulWidget {
  /// Runs the app with [services]. Without them, it builds the configured
  /// services on [localDatabase], which must then be given, and closes them
  /// when it is removed.
  const AzeRpgApp({this.services, this.localDatabase, super.key})
      : assert(services != null || localDatabase != null);

  final AppServices? services;
  final LocalDatabaseApi? localDatabase;

  @override
  State<AzeRpgApp> createState() => _AzeRpgAppState();
}

class _AzeRpgAppState extends State<AzeRpgApp> {
  late final AppServices _services = widget.services ??
      AppServices.configured(database: widget.localDatabase!);

  @override
  void dispose() {
    if (widget.services == null) _services.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      theme: storybookTheme(),
      darkTheme: candlelightTheme(),
      home: CampaignsPage(services: _services),
      routes: {
        '/campaigns': (_) => CampaignsPage(services: _services),
        '/settings': (_) => _OpenRouterSettingsRoute(services: _services),
        '/providers': (_) => _ProvidersRoute(services: _services),
      },
    );
  }
}

class CampaignsPage extends StatefulWidget {
  const CampaignsPage({required this.services, super.key});

  final AppServices services;

  @override
  State<CampaignsPage> createState() => _CampaignsPageState();
}

class _CampaignsPageState extends State<CampaignsPage> {
  AppServices get services => widget.services;

  @override
  void initState() {
    super.initState();
    // Already loaded by startApp; this covers an app built on a database.
    unawaited(services.advancedFeatures.load());
  }

  void _setAdvancedFeatures(bool on) {
    services.advancedFeatures.set(on: on).catchError((Object error) {
      debugPrint('advanced features setting not saved: $error');
      if (mounted) {
        context.showMessage('Advanced features could not be saved. '
            'The change applies until AzeRPG closes.');
      }
    });
  }

  void _openCampaignSettings(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CampaignSettingsPage(
        defaults: services.defaultPromptSettings,
        models: services.modelCatalog,
        providers: services.directModels,
      ),
    ));
  }

  bool _openingNewCampaign = false;

  /// Opens campaign creation. In direct mode with no key saved, the key step
  /// comes first, and saving a key replaces it with creation (#434).
  Future<void> _openNewCampaign(BuildContext context) async {
    if (_openingNewCampaign) return;
    _openingNewCampaign = true;
    try {
      final navigator = Navigator.of(context);
      // Offline builds never use a key (ADR-013, #434). Only an OpenRouter
      // campaign gets the OpenRouter key step; one whose default settings
      // name another provider is told on the play screen when its key is
      // missing, before any turn (#446).
      final needsKey = services.mode == ProviderMode.direct &&
          await _defaultsUseOpenRouter() &&
          !await services.keyStore.hasOpenRouterKey();
      if (!context.mounted) return;
      if (!needsKey) {
        unawaited(navigator.push(_creationRoute(context)));
        return;
      }
      unawaited(navigator.push(MaterialPageRoute<void>(
        builder: (_) => _OpenRouterSettingsRoute(
          services: services,
          onSaved: () =>
              unawaited(navigator.pushReplacement(_creationRoute(context))),
        ),
      )));
    } finally {
      _openingNewCampaign = false;
    }
  }

  /// Whether new campaigns tell their story with OpenRouter: the default
  /// settings name no other provider, or cannot be read (#446).
  Future<bool> _defaultsUseOpenRouter() async {
    try {
      final defaults = await services.defaultPromptSettings.load();
      return (defaults?.modelSettings.provider ?? openRouterProviderId) ==
          openRouterProviderId;
    } catch (_) {
      return true;
    }
  }

  MaterialPageRoute<void> _creationRoute(BuildContext context) =>
      MaterialPageRoute<void>(
        builder: (_) => CampaignCreationPage(
          campaignStore: services.campaignStore,
          characterGenerator: services.characterGenerator,
          cardRepairer: services.cardRepairer,
          playStyles: true,
          contentLimits: true,
          advancedFeatures: services.advancedFeatures.isOn,
          onCreated: (campaign) {
            unawaited(CampaignListCache(services.cache).remember(campaign));
            Navigator.of(context).pop();
            _openConversation(context, campaign.id);
          },
        ),
      );

  void _openConversation(BuildContext context, String campaignId) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ConversationPage(
        campaignId: campaignId,
        cache: services.cache,
        streamClient: services.turnStream,
        outlines: services.outlineService,
        npcState: services.npcStateService,
        journal: services.journalService,
        places: services.placesService,
        cast: services.campaignCastService,
        playStyle: services.playStyleService,
        contentLimits: services.contentLimitsService,
        modelSettings: services.campaignModelSettingsService,
        models: services.modelCatalog,
        providers: services.directModels,
        keyStore: services.keyStore,
        textSize: services.storyTextSize,
        playOpening: true,
        advancedFeatures: services.advancedFeatures.isOn,
      ),
    ));
  }

  void _openCrashReports(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CrashReportsPage(store: services.crashReports),
    ));
  }

  void _openTurnEvents(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TurnEventsPage(store: services.turnEvents),
    ));
  }

  void _openResume(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ResumeCampaignPage(
        campaignStore: services.campaignStore,
        cache: services.cache,
        streamClient: services.turnStream,
        porter: services.campaignPorter,
        deleter: services.campaignDeleter,
        outlines: services.outlineService,
        npcState: services.npcStateService,
        journal: services.journalService,
        places: services.placesService,
        cast: services.campaignCastService,
        playStyle: services.playStyleService,
        contentLimits: services.contentLimitsService,
        modelSettings: services.campaignModelSettingsService,
        models: services.modelCatalog,
        providers: services.directModels,
        keyStore: services.keyStore,
        textSize: services.storyTextSize,
        advancedFeatures: services.advancedFeatures.isOn,
      ),
    ));
  }

  void _openCredits(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CreditsPage(
        name: appTitle,
        version: appVersionLabel(),
        legalese: 'Fonts and artwork: see their licenses below.',
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: services.advancedFeatures,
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
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).pushNamed('/settings'),
          icon: const Icon(Icons.key_outlined),
          label: const Text('OpenRouter settings'),
        ),
      ],
    ];
    return ClosedBooks(
      title: appTitle,
      menu: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MenuGrid(children: actions),
          const SizedBox(height: StorybookSpacing.small),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _ToolsMenu(
              // Credits stays in both modes: the SRD 5.2.1 CC-BY and font
              // licenses require attribution (#435).
              entries: advanced
                  ? [
                      // The free providers (#445). Play still uses
                      // OpenRouter, so simple mode keeps OpenRouter settings
                      // only until a provider can be chosen (#446).
                      (
                        'Providers',
                        () => Navigator.of(context).pushNamed('/providers')
                      ),
                      ('Crash reports', () => _openCrashReports(context)),
                      ('Turn events', () => _openTurnEvents(context)),
                      ('Credits and licenses', () => _openCredits(context)),
                    ]
                  : [
                      (
                        'OpenRouter settings',
                        () => Navigator.of(context).pushNamed('/settings')
                      ),
                      ('Credits and licenses', () => _openCredits(context)),
                    ],
              advanced: advanced,
              onAdvancedChanged: _setAdvancedFeatures,
            ),
          ),
        ],
      ),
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
    return LayoutBuilder(builder: (context, constraints) {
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
            Row(children: [
              for (final (column, button) in row.indexed) ...[
                if (column > 0) const SizedBox(width: gap),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: button,
                  ),
                ),
              ],
            ]),
          ],
        ],
      );
    });
  }
}

/// The support screens and the Advanced features switch, behind one quiet
/// "Tools" button. With Advanced features off it also holds OpenRouter
/// settings, which then leaves the home (#435).
class _ToolsMenu extends StatelessWidget {
  const _ToolsMenu({
    required this.entries,
    required this.advanced,
    required this.onAdvancedChanged,
  });

  final List<(String, VoidCallback)> entries;

  /// Whether Advanced features is ticked (#430).
  final bool advanced;
  final ValueChanged<bool> onAdvancedChanged;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        for (final (label, onPressed) in entries)
          MenuItemButton(onPressed: onPressed, child: Text(label)),
        CheckboxMenuButton(
          key: const Key('advanced-features'),
          value: advanced,
          onChanged: (on) => onAdvancedChanged(on ?? false),
          child: const Text('Advanced features'),
        ),
      ],
      builder: (context, controller, _) => TextButton.icon(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.handyman_outlined),
        label: const Text('Tools'),
      ),
    );
  }
}

/// Owns the connection controller so it is disposed with the route.
class _OpenRouterSettingsRoute extends StatefulWidget {
  const _OpenRouterSettingsRoute({required this.services, this.onSaved});

  final AppServices services;

  /// Makes the page the key step before creation (#434).
  final VoidCallback? onSaved;

  @override
  State<_OpenRouterSettingsRoute> createState() =>
      _OpenRouterSettingsRouteState();
}

class _OpenRouterSettingsRouteState extends State<_OpenRouterSettingsRoute> {
  late final OpenRouterConnectionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = OpenRouterConnectionController(
      keyStore: widget.services.keyStore,
      client: widget.services.openRouterClient,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      OpenRouterSettingsPage(controller: _controller, onSaved: widget.onSaved);
}

/// Owns the Providers page's controller so it is disposed with the route.
class _ProvidersRoute extends StatefulWidget {
  const _ProvidersRoute({required this.services});

  final AppServices services;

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
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProvidersPage(controller: _controller);
}
