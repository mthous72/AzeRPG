import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'screens/campaign_settings_page.dart';
import 'screens/campaign_creation_page.dart';
import 'screens/conversation_page.dart';
import 'screens/openrouter_settings_page.dart';
import 'screens/outline_review_page.dart';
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
      title: 'AzeRPG',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(title: const Text('AzeRPG')),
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
      title: 'AzeRPG',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: CampaignsPage(services: _services),
      routes: {
        '/campaigns': (_) => CampaignsPage(services: _services),
        '/play': (_) => const ShellPlaceholderPage(title: 'Play'),
        '/characters': (_) => const ShellPlaceholderPage(title: 'Characters'),
        '/journal': (_) => const ShellPlaceholderPage(title: 'Journal'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AzeRPG')),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (services.storageUnavailable)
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
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CampaignSettingsPage(
                        settingsRepository: services.settingsRepository,
                      ),
                    ),
                  );
                },
                child: const Text('Campaign settings'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: services.storageUnavailable
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CampaignCreationPage(
                              apiClient: services.campaignApi,
                              characterGenerator: services.characterGenerator,
                              onCreated: (campaign) {
                                unawaited(CampaignListCache(services.cache)
                                    .remember(campaign));
                                Navigator.of(context).pop();
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ConversationPage(
                                      campaignId: campaign.id,
                                      cache: services.cache,
                                      streamClient: services.turnStream,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                child: const Text('New campaign'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: services.storageUnavailable
                    ? null
                    : () {
                        Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ResumeCampaignPage(
                            apiClient: services.campaignApi,
                            cache: services.cache,
                            streamClient: services.turnStream,
                          ),
                        ));
                      },
                child: const Text('Resume campaign'),
              ),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pushNamed('/play');
                },
                child: const Text('Play'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pushNamed('/characters'),
                child: const Text('Characters'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pushNamed('/journal'),
                child: const Text('Journal'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OutlineReviewPage(
                        acts: [
                          OutlineAct(
                            title: 'Example Act',
                            purpose: 'Review a generated campaign outline.',
                            scenes: [
                              OutlineScene(
                                title: 'First scene',
                                objective: 'Establish the opening situation.',
                                beats: [
                                  OutlineBeat(
                                    title: 'The first choice',
                                    objective: 'Make a meaningful decision.',
                                    playerSummary:
                                        'A meaningful decision awaits.',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                        onApprove: () {},
                      ),
                    ),
                  );
                },
                child: const Text('Review outline'),
              ),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pushNamed('/settings');
                },
                child: const Text('OpenRouter settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShellPlaceholderPage extends StatelessWidget {
  const ShellPlaceholderPage({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text('$title is ready for the next implementation sprint.'),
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
