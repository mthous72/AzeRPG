import 'package:flutter/material.dart';

import 'screens/campaign_settings_page.dart';
import 'screens/openrouter_settings_page.dart';
import 'services/openrouter_client.dart';
import 'services/openrouter_connection_controller.dart';
import 'services/secure_key_store.dart';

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
