import 'package:material_ui/material_ui.dart';

import '../services/campaign_prompt_settings.dart';
import '../services/campaign_settings_randomizer.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/settings/campaign_settings_form.dart';
import '../services/settings/default_prompt_settings_store.dart';
import 'randomize_settings_dialog.dart';
import 'widgets/messages.dart';
import 'widgets/model_picker.dart';

export '../services/campaign_prompt_settings.dart';
export '../services/settings/default_prompt_settings_store.dart';

const _notStoredMessage = 'This build has no local storage, so campaign '
    'settings cannot be saved. New campaigns use the engine defaults.';

/// Edits the default prompt settings that new campaigns copy when created.
class CampaignSettingsPage extends StatefulWidget {
  const CampaignSettingsPage({
    super.key,
    this.onSave,
    this.defaults,
    this.models,
    this.newSeed = CampaignSettingsRandomizer.newSeed,
  });

  final ValueChanged<CampaignPromptSettings>? onSave;

  /// Where the defaults are stored. Without it, settings are only passed to
  /// [onSave].
  final DefaultPromptSettingsStore? defaults;

  /// OpenRouter's model list, for choosing the model from it. Without it,
  /// as in an offline build, the model is typed in.
  final OpenRouterModelCatalog? models;

  /// Seeds for the randomizer; tests pass a fixed sequence.
  final int Function() newSeed;

  @override
  State<CampaignSettingsPage> createState() => _CampaignSettingsPageState();
}

class _CampaignSettingsPageState extends State<CampaignSettingsPage> {
  final _form = CampaignSettingsForm();
  late bool _loading = widget.defaults != null;

  @override
  void initState() {
    super.initState();
    if (widget.defaults case final defaults?) _load(defaults);
  }

  Future<void> _load(DefaultPromptSettingsStore defaults) async {
    try {
      final stored = await defaults.load();
      if (stored != null && mounted) _form.fill(stored);
    } catch (_) {
      _showMessage('Could not load saved campaign settings');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  /// False when nothing keeps the settings, as in a browser build.
  bool get _canStore => widget.defaults != null || widget.onSave != null;

  Future<void> _save() async {
    if (!_canStore) {
      _showMessage(_notStoredMessage);
      return;
    }
    if (_form.validate() case final error?) {
      _showMessage(error);
      return;
    }
    final settings = _form.settings;
    try {
      await widget.defaults?.save(settings);
    } catch (_) {
      _showMessage('Could not save campaign settings');
      return;
    }
    widget.onSave?.call(settings);
    _showMessage('Campaign settings saved. New campaigns will use them.');
  }

  void _showMessage(String message) {
    if (mounted) context.showMessage(message);
  }

  Future<void> _randomize() async {
    final result = await showDialog<RandomizedSettings>(
      context: context,
      builder: (_) => RandomizeSettingsDialog(
        initialSeed: widget.newSeed(),
        newSeed: widget.newSeed,
        contentBoundaries: _form.contentBoundaries.text,
        currentStoryTone: _form.storyTone.text,
        currentWorldRules: _form.worldRules.text,
      ),
    );
    if (result == null || !mounted) return;
    _form.applyRandomized(result);
    context.showMessage(
      'Randomized settings applied (seed ${result.seed}). Save to keep them.',
      action: SnackBarAction(label: 'Undo', onPressed: _form.undoRandomize),
    );
  }

  void _preview() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Director prompt preview'),
        content: SingleChildScrollView(child: Text(_form.preview)),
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
            const ErrorText(
              _notStoredMessage,
              key: Key('settings-not-stored'),
            ),
          ],
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: _form,
            builder: (context, _) => Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _randomize,
                  icon: const Icon(Icons.casino_outlined),
                  label: const Text('Randomize settings'),
                ),
                if (_form.canUndoRandomize)
                  TextButton(
                    onPressed: _form.undoRandomize,
                    child: const Text('Undo randomize'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _form.storyTone,
            decoration: const InputDecoration(
              labelText: 'Story and tone',
              hintText: 'Quiet, adventurous, dramatic...',
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _form.worldRules,
            decoration: const InputDecoration(
              labelText: 'World rules',
              hintText: 'Magic has a cost...',
            ),
            maxLines: 4,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _form.customInstructions,
            decoration: const InputDecoration(
              labelText: 'Custom system instructions',
              hintText: 'Favor meaningful NPC reactions...',
            ),
            maxLines: 5,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _form.contentBoundaries,
            decoration: const InputDecoration(
              labelText: 'Content boundaries',
              hintText: 'Themes to avoid or handle carefully...',
            ),
            maxLines: 4,
          ),
          const SizedBox(height: 12),
          if (widget.models case final models?)
            ModelPickerField(
              catalog: models,
              model: _form.model,
              maxOutputTokens: _form.maxOutputTokens,
            )
          else
            TextField(
              controller: _form.model,
              decoration: const InputDecoration(
                labelText: 'OpenRouter model',
                hintText: 'Default ($defaultModel)',
                helperText: 'Leave a model field blank to use the default.',
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _form.temperature,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: CampaignSettingsForm.temperatureLabel,
              hintText: 'Default ($defaultTemperature)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _form.maxOutputTokens,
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
            onPressed: _form.reset,
            child: const Text('Reset campaign settings'),
          ),
        ],
      ),
    );
  }
}
