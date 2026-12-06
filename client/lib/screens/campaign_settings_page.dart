import 'package:flutter/material.dart';

class CampaignSettingsPage extends StatefulWidget {
  const CampaignSettingsPage({super.key, this.onSave});

  final ValueChanged<CampaignPromptSettings>? onSave;

  @override
  State<CampaignSettingsPage> createState() => _CampaignSettingsPageState();
}

class CampaignPromptSettings {
  const CampaignPromptSettings({
    this.storyTone = '',
    this.worldRules = '',
    this.customInstructions = '',
    this.contentBoundaries = '',
  });

  final String storyTone;
  final String worldRules;
  final String customInstructions;
  final String contentBoundaries;
}

class _CampaignSettingsPageState extends State<CampaignSettingsPage> {
  final _toneController = TextEditingController();
  final _worldRulesController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _boundariesController = TextEditingController();

  @override
  void dispose() {
    _toneController.dispose();
    _worldRulesController.dispose();
    _instructionsController.dispose();
    _boundariesController.dispose();
    super.dispose();
  }

  void _save() {
    widget.onSave?.call(
      CampaignPromptSettings(
        storyTone: _toneController.text.trim(),
        worldRules: _worldRulesController.text.trim(),
        customInstructions: _instructionsController.text.trim(),
        contentBoundaries: _boundariesController.text.trim(),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Campaign settings saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Campaign settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Customize the campaign while protected engine and safety instructions remain active.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _toneController,
            decoration: const InputDecoration(
              labelText: 'Story and tone',
              hintText: 'Quiet, adventurous, dramatic...',
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _worldRulesController,
            decoration: const InputDecoration(
              labelText: 'World rules',
              hintText: 'Magic has a cost...',
            ),
            maxLines: 4,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _instructionsController,
            decoration: const InputDecoration(
              labelText: 'Custom system instructions',
              hintText: 'Favor meaningful NPC reactions...',
            ),
            maxLines: 5,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _boundariesController,
            decoration: const InputDecoration(
              labelText: 'Content boundaries',
              hintText: 'Themes to avoid or handle carefully...',
            ),
            maxLines: 4,
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Save settings'),
          ),
        ],
      ),
    );
  }
}
