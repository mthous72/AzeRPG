import 'dart:async';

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
import 'services/secure_key_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final localDatabase = await LocalDatabase.open();
  runApp(AzeRpgApp(localDatabase: localDatabase));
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
  const CampaignsPage({this.localDatabase, super.key});

  final LocalDatabase? localDatabase;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AzeRPG')),
      body: SingleChildScrollView(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CampaignSettingsPage(
                        settingsRepository: localDatabase == null
                            ? null
                            : LocalSettingsRepository(localDatabase!),
                      ),
                    ),
                  );
                },
                child: const Text('Campaign settings'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CampaignCreationPage(
                        apiClient: CampaignApiClient(
                          baseUrl: const String.fromEnvironment(
                              'AZERPG_API_URL',
                              defaultValue: 'http://localhost:8000'),
                          localDatabase: localDatabase,
                        ),
                        onCreated: (campaign) {
                          unawaited(rememberCampaign(campaign));
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ConversationPage(
                                campaignId: campaign.id,
                                localDatabase: localDatabase,
                                streamClient: TurnStreamClient(
                                  baseUrl: const String.fromEnvironment(
                                      'AZERPG_API_URL',
                                      defaultValue: 'http://localhost:8000'),
                                  providerMode: const String.fromEnvironment(
                                      'AZERPG_PROVIDER_MODE',
                                      defaultValue: 'offline'),
                                  keyStore: FlutterSecureKeyStore(),
                                ),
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
                onPressed: () {
                  const baseUrl = String.fromEnvironment('AZERPG_API_URL',
                      defaultValue: 'http://localhost:8000');
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => ResumeCampaignPage(
                      apiClient: CampaignApiClient(
                          baseUrl: baseUrl, localDatabase: localDatabase),
                      localDatabase: localDatabase,
                      streamClient: TurnStreamClient(
                        baseUrl: baseUrl,
                        providerMode: const String.fromEnvironment(
                            'AZERPG_PROVIDER_MODE',
                            defaultValue: 'offline'),
                        keyStore: FlutterSecureKeyStore(),
                      ),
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
      client: OpenRouterClient(keyStore: keyStore),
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
        sendsKeyToBackend: const String.fromEnvironment(
              'AZERPG_PROVIDER_MODE',
              defaultValue: 'offline',
            ) ==
            'backend',
      );
}
