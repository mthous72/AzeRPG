import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/campaign_settings_page.dart';
import 'screens/campaign_creation_page.dart';
import 'screens/conversation_page.dart';
import 'screens/crash_reports_page.dart';
import 'screens/turn_events_page.dart';
import 'screens/openrouter_settings_page.dart';
import 'screens/resume_campaign_page.dart';
import 'services/app_services.dart';
import 'services/crash/crash_reports.dart';
import 'services/local_cache.dart';
import 'services/local_database.dart';
import 'services/openrouter_connection_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await startApp();
}

const appTitle = 'AzeRPG';

/// The theme shared by the app and its startup error screen.
ThemeData appTheme() =>
    ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true);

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
      theme: appTheme(),
      home: Scaffold(
        appBar: AppBar(title: const Text(appTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  newerData ? _newerMessage : _message,
                  key: const Key('startup-error'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onRetry,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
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
      theme: appTheme(),
      home: CampaignsPage(services: _services),
      routes: {
        '/campaigns': (_) => CampaignsPage(services: _services),
        '/settings': (_) => _OpenRouterSettingsRoute(services: _services),
      },
    );
  }
}

class CampaignsPage extends StatelessWidget {
  const CampaignsPage({required this.services, super.key});

  final AppServices services;

  void _openCampaignSettings(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CampaignSettingsPage(
        defaults: services.defaultPromptSettings,
        models: services.modelCatalog,
      ),
    ));
  }

  void _openNewCampaign(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CampaignCreationPage(
        campaignStore: services.campaignStore,
        characterGenerator: services.characterGenerator,
        cardRepairer: services.cardRepairer,
        playStyles: true,
        contentLimits: true,
        onCreated: (campaign) {
          unawaited(CampaignListCache(services.cache).remember(campaign));
          Navigator.of(context).pop();
          _openConversation(context, campaign.id);
        },
      ),
    ));
  }

  void _openConversation(BuildContext context, String campaignId) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ConversationPage(
        campaignId: campaignId,
        cache: services.cache,
        streamClient: services.turnStream,
        outlines: services.outlineService,
        npcState: services.npcStateService,
        journal: services.journalService,
        cast: services.campaignCastService,
        playStyle: services.playStyleService,
        contentLimits: services.contentLimitsService,
        modelSettings: services.campaignModelSettingsService,
        models: services.modelCatalog,
        keyStore: services.keyStore,
        playOpening: true,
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
        outlines: services.outlineService,
        npcState: services.npcStateService,
        journal: services.journalService,
        cast: services.campaignCastService,
        playStyle: services.playStyleService,
        contentLimits: services.contentLimitsService,
        modelSettings: services.campaignModelSettingsService,
        models: services.modelCatalog,
        keyStore: services.keyStore,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(appTitle)),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: () => _openCampaignSettings(context),
                child: const Text('Campaign settings'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _openNewCampaign(context),
                child: const Text('New campaign'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _openResume(context),
                child: const Text('Resume campaign'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pushNamed('/settings'),
                child: const Text('OpenRouter settings'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _openCrashReports(context),
                child: const Text('Crash reports'),
              ),
              TextButton(
                onPressed: () => _openTurnEvents(context),
                child: const Text('Turn events'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Owns the connection controller so it is disposed with the route.
class _OpenRouterSettingsRoute extends StatefulWidget {
  const _OpenRouterSettingsRoute({required this.services});

  final AppServices services;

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
      OpenRouterSettingsPage(controller: _controller);
}
