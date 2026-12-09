import 'package:material_ui/material_ui.dart';

import '../services/campaign_prompt_settings.dart';
import '../services/campaign_settings_randomizer.dart';
import '../services/campaigns/campaign_store.dart'
    show loadDefaultPromptSettings;
import '../services/local_repositories.dart';
import 'randomize_settings_dialog.dart';

export '../services/campaign_prompt_settings.dart';

const _notStoredMessage = 'This build has no local storage, so campaign '
    'settings cannot be saved. New campaigns use the engine defaults.';

/// Edits the default prompt settings that new campaigns copy when created.
class CampaignSettingsPage extends StatefulWidget {
  const CampaignSettingsPage({
    super.key,
    this.onSave,
    this.settingsRepository,
    this.newSeed = CampaignSettingsRandomizer.newSeed,
  });

  final ValueChanged<CampaignPromptSettings>? onSave;

  /// Where the defaults are stored. Without one, settings are only passed to
  /// [onSave].
  final SettingsRepository? settingsRepository;

  /// Seeds for the randomizer; tests pass a fixed sequence.
  final int Function() newSeed;

  @override
  State<CampaignSettingsPage> createState() => _CampaignSettingsPageState();
}

class _CampaignSettingsPageState extends State<CampaignSettingsPage> {
  final _toneController = TextEditingController();
  final _worldRulesController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _boundariesController = TextEditingController();
  // Blank model fields mean "use the default": the server's in backend mode.
  final _modelController = TextEditingController();
  final _temperatureController = TextEditingController();
  final _maxTokensController = TextEditingController();

  bool _loading = false;

  /// Story and world text from before the last randomize, for Undo.
  ({String storyTone, String worldRules})? _beforeRandomize;

  @override
  void initState() {
    super.initState();
    if (widget.settingsRepository != null) {
      _loading = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final stored = await loadDefaultPromptSettings(widget.settingsRepository);
      if (stored != null && mounted) {
        _fill(CampaignPromptSettings.fromJson(stored));
      }
    } catch (_) {
      _showMessage('Could not load saved campaign settings');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fill(CampaignPromptSettings settings) {
    _toneController.text = settings.storyTone;
    _worldRulesController.text = settings.worldRules;
    _instructionsController.text = settings.customInstructions;
    _boundariesController.text = settings.contentBoundaries;
    _modelController.text = settings.modelSettings.model ?? '';
    _temperatureController.text =
        settings.modelSettings.temperature?.toString() ?? '';
    _maxTokensController.text =
        settings.modelSettings.maxOutputTokens?.toString() ?? '';
  }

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
        model: _blankToNull(_modelController.text),
        temperature: double.tryParse(_temperatureController.text.trim()),
        maxOutputTokens: int.tryParse(_maxTokensController.text.trim()),
      ),
    );
  }

  static String? _blankToNull(String text) =>
      text.trim().isEmpty ? null : text.trim();

  /// Returns an error message, or null when the model settings are valid.
  /// A blank field is valid: it uses the default.
  String? _validate() {
    final temperatureText = _temperatureController.text.trim();
    final temperature = double.tryParse(temperatureText);
    if (temperatureText.isNotEmpty &&
        (temperature == null ||
            temperature < minTemperature ||
            temperature > maxTemperature)) {
      return 'Temperature must be a number from 0 to 2';
    }
    final tokensText = _maxTokensController.text.trim();
    final tokens = int.tryParse(tokensText);
    if (tokensText.isNotEmpty &&
        (tokens == null ||
            tokens < minOutputTokens ||
            tokens > maxOutputTokensLimit)) {
      return 'Maximum output tokens must be a whole number from '
          '$minOutputTokens to $maxOutputTokensLimit';
    }
    return null;
  }

  /// False when nothing keeps the settings, as in a browser build.
  bool get _canStore =>
      widget.settingsRepository != null || widget.onSave != null;

  Future<void> _save() async {
    if (!_canStore) {
      _showMessage(_notStoredMessage);
      return;
    }
    final error = _validate();
    if (error != null) {
      _showMessage(error);
      return;
    }
    final settings = _settings();
    try {
      await widget.settingsRepository
          ?.save(defaultCampaignPromptSettingsKey, settings.toJson());
    } catch (_) {
      _showMessage('Could not save campaign settings');
      return;
    }
    widget.onSave?.call(settings);
    _showMessage('Campaign settings saved. New campaigns will use them.');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _reset() {
    setState(() => _fill(const CampaignPromptSettings()));
  }

  Future<void> _randomize() async {
    final result = await showDialog<RandomizedSettings>(
      context: context,
      builder: (_) => RandomizeSettingsDialog(
        initialSeed: widget.newSeed(),
        newSeed: widget.newSeed,
        contentBoundaries: _boundariesController.text,
        currentStoryTone: _toneController.text,
        currentWorldRules: _worldRulesController.text,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _beforeRandomize = (
        storyTone: _toneController.text,
        worldRules: _worldRulesController.text,
      );
      _toneController.text = result.storyTone;
      _worldRulesController.text = result.worldRules;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Randomized settings applied (seed ${result.seed}). '
            'Save to keep them.'),
        action: SnackBarAction(label: 'Undo', onPressed: _undoRandomize),
      ));
  }

  void _undoRandomize() {
    final before = _beforeRandomize;
    if (before == null || !mounted) return;
    setState(() {
      _toneController.text = before.storyTone;
      _worldRulesController.text = before.worldRules;
      _beforeRandomize = null;
    });
  }

  void _preview() {
    final settings = _settings();
    final layer = 'Story: ${settings.storyTone}\n'
        'World: ${settings.worldRules}\n'
        'Instructions: ${settings.customInstructions}\n'
        'Boundaries: ${settings.contentBoundaries}';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Director prompt preview'),
        content: SingleChildScrollView(
          child: Text(
            'Campaign layer\n$layer\n\n'
            'Model: ${settings.modelSettings.model ?? 'default'}\n'
            // The campaign layer only; the full prompt also holds the
            // engine, SX-5, character and scene layers.
            'Estimated tokens for this layer: about ${estimateTokens(layer)}',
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
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Campaign settings')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Campaign settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Default settings for new campaigns. Protected engine and safety instructions remain active.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (!_canStore) ...[
            const SizedBox(height: 8),
            Text(
              _notStoredMessage,
              key: const Key('settings-not-stored'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _randomize,
                icon: const Icon(Icons.casino_outlined),
                label: const Text('Randomize settings'),
              ),
              if (_beforeRandomize != null)
                TextButton(
                  onPressed: _undoRandomize,
                  child: const Text('Undo randomize'),
                ),
            ],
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
            decoration: const InputDecoration(
              labelText: 'OpenRouter model',
              hintText: 'Default ($defaultModel)',
              helperText: 'Leave a model field blank to use the default. '
                  'In backend mode the server sets the default.',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _temperatureController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Temperature (0–2)',
              hintText: 'Default ($defaultTemperature)',
            ),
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
