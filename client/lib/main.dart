import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'screens/campaign_settings_page.dart';
import 'screens/campaign_creation_page.dart';
import 'screens/conversation_page.dart';
import 'screens/openrouter_settings_page.dart';
import 'screens/outline_review_page.dart';
import 'screens/resume_campaign_page.dart';
import 'services/campaign_api_client.dart';
import 'services/turn_stream_client.dart';
import 'services/local_database.dart';
import 'services/openrouter_client.dart';
import 'services/openrouter_connection_controller.dart';
import 'services/provider_mode.dart';
import 'services/secure_key_store.dart';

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
  runApp(AzeRpgApp(localDatabase: localDatabase));
}

/// One HTTP client for the app's lifetime, shared by every screen's API
/// clients so navigating does not leave connections open.
final http.Client _sharedHttpClient = http.Client();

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

class AzeRpgApp extends StatelessWidget {
  const AzeRpgApp({this.localDatabase, super.key});

  final LocalDatabase? localDatabase;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AzeRPG',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: CampaignsPage(localDatabase: localDatabase),
      routes: {
        '/campaigns': (_) => CampaignsPage(localDatabase: localDatabase),
        '/play': (_) => const ShellPlaceholderPage(title: 'Play'),
        '/characters': (_) => const ShellPlaceholderPage(title: 'Characters'),
        '/journal': (_) => const ShellPlaceholderPage(title: 'Journal'),
        '/settings': (_) => const _OpenRouterSettingsRoute(),
      },
    );
  }
}

class CampaignsPage extends StatelessWidget {
  const CampaignsPage({
    this.localDatabase,
    this.mode,
    this.baseUrl = configuredApiUrl,
    super.key,
  });

  final LocalDatabase? localDatabase;
  final ProviderMode? mode;
  final String baseUrl;

  ProviderMode get _mode => mode ?? ProviderMode.parse(configuredProviderMode);

  /// The database campaigns, characters and turns are stored in, or null when
  /// they live on the backend.
  LocalDatabase? get _campaignStorage =>
      _mode.storesLocally ? localDatabase : null;

  /// Offline and direct modes need local storage, which the web build lacks.
  bool get _unsupported => _mode.storesLocally && localDatabase == null;

  /// Default campaign settings stay on the device in every mode, so backend
  /// campaigns get them too. Null when the build has no local storage.
  SettingsRepository? get _settingsRepository =>
      localDatabase == null ? null : LocalSettingsRepository(localDatabase!);

  CampaignApiClient _apiClient() => campaignApiClient();

  /// The campaign client the pages use; tests pass their own [httpClient].
  @visibleForTesting
  CampaignApiClient campaignApiClient({http.Client? httpClient}) =>
      CampaignApiClient(
          baseUrl: baseUrl,
          httpClient: httpClient ?? _sharedHttpClient,
          localDatabase: _campaignStorage,
          settingsRepository: _settingsRepository);

  TurnStreamClient _streamClient() {
    final keyStore = FlutterSecureKeyStore();
    return TurnStreamClient(
      baseUrl: baseUrl,
      httpClient: _sharedHttpClient,
      providerMode: _mode.name,
      keyStore: keyStore,
      localDatabase: _campaignStorage,
      openRouterClient: _mode == ProviderMode.direct
          ? OpenRouterClient(keyStore: keyStore, httpClient: _sharedHttpClient)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AzeRPG')),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_unsupported)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'This build uses ${_mode.name} mode, which needs local '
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
                        settingsRepository: _settingsRepository,
                      ),
                    ),
                  );
                },
                child: const Text('Campaign settings'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _unsupported
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CampaignCreationPage(
                              apiClient: _apiClient(),
                              onCreated: (campaign) {
                                unawaited(rememberCampaign(campaign));
                                Navigator.of(context).pop();
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ConversationPage(
                                      campaignId: campaign.id,
                                      localDatabase: localDatabase,
                                      streamClient: _streamClient(),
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
                onPressed: _unsupported
                    ? null
                    : () {
                        Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => ResumeCampaignPage(
                            apiClient: _apiClient(),
                            localDatabase: localDatabase,
                            streamClient: _streamClient(),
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
  const _OpenRouterSettingsRoute();

  @override
  State<_OpenRouterSettingsRoute> createState() =>
      _OpenRouterSettingsRouteState();
}

class _OpenRouterSettingsRouteState extends State<_OpenRouterSettingsRoute> {
  late final OpenRouterConnectionController _controller;

  @override
  void initState() {
    super.initState();
    final keyStore = FlutterSecureKeyStore();
    _controller = OpenRouterConnectionController(
      keyStore: keyStore,
      client:
          OpenRouterClient(keyStore: keyStore, httpClient: _sharedHttpClient),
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
        sendsKeyToBackend:
            ProviderMode.parse(configuredProviderMode) == ProviderMode.backend,
      );
}
