import 'package:flutter/material.dart';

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
    return Scaffold(
      appBar: AppBar(title: const Text('AzeRPG')),
      body: Center(
        child: FilledButton(
          onPressed: () {},
          child: const Text('Create campaign'),
        ),
      ),
    );
  }
}
