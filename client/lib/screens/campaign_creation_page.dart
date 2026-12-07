import 'package:flutter/material.dart';

import '../services/campaign_api_client.dart';

class CampaignCreationPage extends StatefulWidget {
  const CampaignCreationPage({
    required this.apiClient,
    required this.onCreated,
    super.key,
  });

  final CampaignApiClient apiClient;
  final ValueChanged<CampaignSummary> onCreated;

  @override
  State<CampaignCreationPage> createState() => _CampaignCreationPageState();
}

class _CampaignCreationPageState extends State<CampaignCreationPage> {
  final _titleController = TextEditingController();
  final _premiseController = TextEditingController();
  final _userIdController = TextEditingController();
  final _npcIdController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _titleController.dispose();
    _premiseController.dispose();
    _userIdController.dispose();
    _npcIdController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_titleController.text.trim().isEmpty ||
        _userIdController.text.trim().isEmpty ||
        _npcIdController.text.trim().isEmpty) {
      setState(
        () => _errorMessage = 'Title and both character IDs are required',
      );
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final campaign = await widget.apiClient.createCampaign(
        title: _titleController.text.trim(),
        premise: _premiseController.text.trim(),
        userCharacterId: _userIdController.text.trim(),
        primaryNpcId: _npcIdController.text.trim(),
      );
      if (mounted) widget.onCreated(campaign);
    } on CampaignApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New campaign')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Attach characters that have already been created or imported.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Campaign title'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _premiseController,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Premise'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _userIdController,
            decoration: const InputDecoration(labelText: 'User character ID'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _npcIdController,
            decoration: const InputDecoration(labelText: 'Primary NPC ID'),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isSaving ? null : _create,
            child: Text(_isSaving ? 'Creating…' : 'Create and play'),
          ),
        ],
      ),
    );
  }
}
