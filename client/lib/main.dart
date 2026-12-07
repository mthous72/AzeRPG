import 'package:flutter/material.dart';

import 'screens/campaign_settings_page.dart';
import 'screens/campaign_creation_page.dart';
import 'screens/conversation_page.dart';
import 'screens/openrouter_settings_page.dart';
import 'screens/outline_review_page.dart';
import 'screens/snapshot_restore_page.dart';
import 'services/openrouter_client.dart';
import 'services/campaign_api_client.dart';
import 'services/openrouter_connection_controller.dart';
import 'services/secure_key_store.dart';
import 'services/turn_stream_client.dart';

void main() {
  runApp(const AzeRpgApp());
}

class AzeRpgApp extends StatelessWidget {
  const AzeRpgApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AzeRPG',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const CampaignsPage(),
    );
  }
}

class CampaignsPage extends StatelessWidget {
  const CampaignsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final keyStore = FlutterSecureKeyStore();
    final openRouter = OpenRouterClient(keyStore: keyStore);
    final connectionController = OpenRouterConnectionController(
      keyStore: keyStore,
      client: openRouter,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('AzeRPG')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CampaignSettingsPage(
                      onSave: (_) {},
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
                        baseUrl: 'http://localhost:8000',
                      ),
                      onCreated: (campaign) {
                        Navigator.of(context).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ConversationPage(
                              campaignId: campaign.id,
                              streamClient: TurnStreamClient(
                                baseUrl: 'http://localhost:8000',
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
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ConversationPage(
                      campaignId: 'demo',
                      streamClient: TurnStreamClient(
                        baseUrl: 'http://localhost:8000',
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Play'),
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
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SnapshotRestorePage(
                      campaignId: 'demo',
                      apiClient: CampaignApiClient(
                        baseUrl: 'http://localhost:8000',
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Restore snapshot'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => OpenRouterSettingsPage(
                      controller: connectionController,
                    ),
                  ),
                );
              },
              child: const Text('OpenRouter settings'),
            ),
          ],
        ),
      ),
    );
  }
}
