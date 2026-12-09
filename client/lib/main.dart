import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'screens/campaign_settings_page.dart';
import 'screens/campaign_creation_page.dart';
import 'screens/conversation_page.dart';
import 'screens/openrouter_settings_page.dart';
import 'screens/resume_campaign_page.dart';
import 'services/app_services.dart';
import 'services/local_cache.dart';
import 'services/local_database.dart';
import 'services/openrouter_connection_controller.dart';
import 'services/provider_mode.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await startApp();
}

const appTitle = 'AzeRPG';

/// The theme shared by the app and its startup error screen.
ThemeData appTheme() =>
    ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true);

/// Opens local storage and runs the app, or shows [StartupErrorApp] when
/// storage cannot be opened.
Future<void> startApp() async {
  final LocalDatabase? localDatabase;
  try {
    // The web build has no local database (see docs/platform-support.md).
    localDatabase = kIsWeb ? null : await LocalDatabase.open();
  } catch (error) {
    debugPrint('local database failed to open: $error');
    runApp(StartupErrorApp(onRetry: startApp));
    return;
  }
  runApp(AzeRpgApp(
      services: AppServices.configured(localDatabase: localDatabase)));
}

/// Shown when local storage cannot be opened at startup.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({required this.onRetry, super.key});

  final Future<void> Function() onRetry;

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
                const Text(
                  'AzeRPG could not open its saved data. Close other copies '
                  'of AzeRPG, check that the app can write to its data '
                  'folder, then try again. Your saved data has not been '
                  'changed.',
                  key: Key('startup-error'),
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
  /// services on [localDatabase] and closes them when it is removed.
  const AzeRpgApp({this.services, this.localDatabase, super.key});

  final AppServices? services;
  final LocalDatabase? localDatabase;

  @override
  State<AzeRpgApp> createState() => _AzeRpgAppState();
}

class _AzeRpgAppState extends State<AzeRpgApp> {
  late final AppServices _services = widget.services ??
      AppServices.configured(localDatabase: widget.localDatabase);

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
  /// Shows the home page for [services]. Without them, it uses services for
  /// [mode] (the configured mode by default), [localDatabase] and [baseUrl].
  CampaignsPage({
    AppServices? services,
    LocalDatabase? localDatabase,
    ProviderMode? mode,
    String baseUrl = configuredApiUrl,
    super.key,
  }) : services = services ??
            AppServices(
              mode: mode ?? ProviderMode.parse(configuredProviderMode),
              localDatabase: localDatabase,
              baseUrl: baseUrl,
            );

  final AppServices services;

  void _openCampaignSettings(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CampaignSettingsPage(
        settingsRepository: services.settingsRepository,
      ),
    ));
  }

  void _openNewCampaign(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CampaignCreationPage(
        apiClient: services.campaignApi,
        characterGenerator: services.characterGenerator,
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
      ),
    ));
  }

  void _openResume(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ResumeCampaignPage(
        apiClient: services.campaignApi,
        cache: services.cache,
        streamClient: services.turnStream,
        porter: services.campaignPorter,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    // Creating and resuming campaigns need local storage.
    final canStore = !services.storageUnavailable;
    return Scaffold(
      appBar: AppBar(title: const Text(appTitle)),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!canStore)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'This build uses ${services.mode.name} mode, which needs local '
                    'storage. In a browser, build with '
                    'AZERPG_PROVIDER_MODE=backend.',
                    key: const Key('unsupported-mode-banner'),
                    textAlign: TextAlign.center,
                  ),
                ),
              FilledButton(
                onPressed: () => _openCampaignSettings(context),
                child: const Text('Campaign settings'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: canStore ? () => _openNewCampaign(context) : null,
                child: const Text('New campaign'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: canStore ? () => _openResume(context) : null,
                child: const Text('Resume campaign'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pushNamed('/settings'),
                child: const Text('OpenRouter settings'),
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
  Widget build(BuildContext context) => OpenRouterSettingsPage(
        controller: _controller,
        sendsKeyToBackend: widget.services.mode == ProviderMode.backend,
      );
}
