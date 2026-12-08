import 'package:material_ui/material_ui.dart';

class CampaignSettingsPage extends StatefulWidget {
  const CampaignSettingsPage({super.key, this.onSave});

  final ValueChanged<CampaignPromptSettings>? onSave;

  @override
  State<CampaignSettingsPage> createState() => _CampaignSettingsPageState();
}

class CampaignModelSettings {
  const CampaignModelSettings({
    this.model = 'openai/gpt-4o-mini',
    this.temperature = 0.7,
    this.maxOutputTokens = 2048,
  });

  final String model;
  final double temperature;
  final int maxOutputTokens;
}

class CampaignPromptSettings {
  const CampaignPromptSettings({
    this.storyTone = '',
    this.worldRules = '',
    this.customInstructions = '',
    this.contentBoundaries = '',
    this.modelSettings = const CampaignModelSettings(),
    this.promptVersion = 1,
  });

  final String storyTone;
  final String worldRules;
  final String customInstructions;
  final String contentBoundaries;
  final CampaignModelSettings modelSettings;
  final int promptVersion;
}

class _CampaignSettingsPageState extends State<CampaignSettingsPage> {
  final _toneController = TextEditingController();
  final _worldRulesController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _boundariesController = TextEditingController();
  final _modelController = TextEditingController(text: 'openai/gpt-4o-mini');
  final _temperatureController = TextEditingController(text: '0.7');
  final _maxTokensController = TextEditingController(text: '2048');

  @override
  void dispose() {
    for (final controller in [
      _toneController,
      _worldRulesController,
      _instructionsController,
      _boundariesController,
      _modelController,
      _temperatureController,
      _maxTokensController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  CampaignPromptSettings _settings() {
    return CampaignPromptSettings(
      storyTone: _toneController.text.trim(),
      worldRules: _worldRulesController.text.trim(),
      customInstructions: _instructionsController.text.trim(),
      contentBoundaries: _boundariesController.text.trim(),
      modelSettings: CampaignModelSettings(
        model: _modelController.text.trim().isEmpty
            ? 'openai/gpt-4o-mini'
            : _modelController.text.trim(),
        temperature: double.tryParse(_temperatureController.text) ?? 0.7,
        maxOutputTokens: int.tryParse(_maxTokensController.text) ?? 2048,
      ),
    );
  }

  void _save() {
    widget.onSave?.call(_settings());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Campaign settings saved')),
    );
  }

  void _reset() {
    setState(() {
      _toneController.clear();
      _worldRulesController.clear();
      _instructionsController.clear();
      _boundariesController.clear();
      _modelController.text = 'openai/gpt-4o-mini';
      _temperatureController.text = '0.7';
      _maxTokensController.text = '2048';
    });
  }

  void _preview() {
    final settings = _settings();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Director prompt preview'),
        content: SingleChildScrollView(
          child: Text(
            'Campaign layer\n'
            'Story: ${settings.storyTone}\n'
            'World: ${settings.worldRules}\n'
            'Instructions: ${settings.customInstructions}\n'
            'Boundaries: ${settings.contentBoundaries}\n\n'
            'Model: ${settings.modelSettings.model}\n'
            'Estimated tokens: approximately 100',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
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
          const SizedBox(height: 12),
          TextField(
            controller: _modelController,
            decoration: const InputDecoration(labelText: 'OpenRouter model'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _temperatureController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Temperature (0–2)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _maxTokensController,
            keyboardType: TextInputType.number,
            decoration:
                const InputDecoration(labelText: 'Maximum output tokens'),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Save settings'),
          ),
          OutlinedButton(
            onPressed: _preview,
            child: const Text('Preview director context'),
          ),
          TextButton(
            onPressed: _reset,
            child: const Text('Reset campaign settings'),
          ),
        ],
      ),
    );
  }
}
