import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show EngineRules;
import '../services/campaign_prompt_settings.dart';
import '../services/campaign_settings_randomizer.dart';
import '../services/model_router.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/settings/campaign_settings_form.dart';
import '../services/settings/default_engine_rules_store.dart';
import '../services/settings/default_house_rules_store.dart';
import '../services/settings/default_prompt_settings_store.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'randomize_settings_dialog.dart';
import 'widgets/campaign_model_fields.dart';
import 'widgets/discard_changes_dialog.dart';
import 'widgets/engine_rules_editor.dart';
import 'widgets/house_rules_field.dart';
import 'widgets/messages.dart';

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
    this.houseRules,
    this.engineRules,
    this.models,
    this.providers,
    this.newSeed = CampaignSettingsRandomizer.newSeed,
  });

  final ValueChanged<CampaignPromptSettings>? onSave;

  /// Where the defaults are stored. Without it, settings are only passed to
  /// [onSave].
  final DefaultPromptSettingsStore? defaults;

  /// Where the default house rules are kept (#670): new campaigns start
  /// with them, and changing them changes no campaign already made. Null
  /// hides the box, as with Advanced features off.
  final DefaultHouseRulesStore? houseRules;

  /// Where the default engine rules are kept (#683): new D&D 5e campaigns
  /// start with them, and changing them changes no campaign already made.
  /// Null hides the section, as with Advanced features off.
  final DefaultEngineRulesStore? engineRules;

  /// OpenRouter's model list, for choosing the model from it. Without it,
  /// as in an offline build, the model is typed in.
  final OpenRouterModelCatalog? models;

  /// Offers a provider and model for the backup for story turns (#448).
  /// With it, the default models for story turns, the outline and
  /// character cards are set on the Providers page (#510), and this page
  /// never changes them. Without it, as in an offline build, only
  /// OpenRouter's model is chosen, here.
  final ModelRouter? providers;

  /// Seeds for the randomizer; tests pass a fixed sequence.
  final int Function() newSeed;

  @override
  State<CampaignSettingsPage> createState() => _CampaignSettingsPageState();
}

class _CampaignSettingsPageState extends State<CampaignSettingsPage> {
  final _form = CampaignSettingsForm();
  late bool _loading = widget.defaults != null ||
      widget.houseRules != null ||
      widget.engineRules != null;

  /// The default house rules (#670), and the text last loaded or saved.
  final _houseRules = TextEditingController();
  String _savedHouseRules = '';

  /// The default engine rules (#683), and the rules last loaded or saved.
  EngineRules _engineRules = EngineRules.standard;
  EngineRules _savedEngineRules = EngineRules.standard;

  bool get _isDirty =>
      _form.isDirty ||
      _houseRules.text != _savedHouseRules ||
      _engineRules != _savedEngineRules;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAll());
  }

  Future<void> _loadAll() async {
    if (widget.defaults case final defaults?) await _load(defaults);
    if (widget.houseRules case final store?) {
      final rules = await store.load();
      if (!mounted) return;
      _houseRules.text = rules;
      _savedHouseRules = rules;
    }
    if (widget.engineRules case final store?) {
      final rules = await store.load();
      if (!mounted) return;
      _engineRules = rules;
      _savedEngineRules = rules;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _load(DefaultPromptSettingsStore defaults) async {
    try {
      final stored = await defaults.load();
      if (stored != null && mounted) {
        _form
          ..fill(stored)
          ..markSaved();
      }
    } catch (_) {
      _showMessage('Could not load saved campaign settings');
    }
  }

  @override
  void dispose() {
    _form.dispose();
    _houseRules.dispose();
    super.dispose();
  }

  /// False when nothing keeps the settings, as in a browser build.
  bool get _canStore =>
      widget.defaults != null ||
      widget.houseRules != null ||
      widget.engineRules != null ||
      widget.onSave != null;

  Future<void> _save() async {
    if (!_canStore) {
      _showMessage(_notStoredMessage);
      return;
    }
    if (_form.validate() case final error?) {
      _showMessage(error);
      return;
    }
    var settings = _form.settings;
    try {
      if (widget.defaults case final defaults? when widget.providers != null) {
        // The default models stay as the Providers page saved them (#510),
        // also when they changed after this page opened.
        final stored = await defaults.load();
        settings = CampaignPromptSettings(
          storyTone: settings.storyTone,
          worldRules: settings.worldRules,
          customInstructions: settings.customInstructions,
          contentBoundaries: settings.contentBoundaries,
          promptVersion: settings.promptVersion,
          modelSettings: settings.modelSettings.withModelsOf(
              stored?.modelSettings ?? const CampaignModelSettings()),
        );
      }
      await widget.defaults?.save(settings);
      await widget.houseRules?.save(_houseRules.text);
      await widget.engineRules?.save(_engineRules);
    } catch (_) {
      _showMessage('Could not save campaign settings');
      return;
    }
    _form.markSaved();
    setState(() {
      _savedHouseRules = _houseRules.text;
      _savedEngineRules = _engineRules;
    });
    widget.onSave?.call(settings);
    _showMessage('Campaign settings saved. New campaigns will use them.');
  }

  /// Asks before leaving settings not yet saved (#537); Discard leaves.
  Future<void> _confirmLeave() async {
    if (await confirmDiscardChanges(context, 'the campaign settings') &&
        mounted) {
      Navigator.of(context).pop();
    }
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
    const title = 'Campaign settings';
    if (_loading) {
      return const OpenBook.pages(
        title: title,
        left: [Center(child: CircularProgressIndicator())],
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge([_form.edits, _houseRules]),
      builder: (context, child) => PopScope(
        canPop: !_isDirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmLeave();
        },
        child: child!,
      ),
      child: _book(context, title),
    );
  }

  Widget _book(BuildContext context, String title) {
    return OpenBook.pages(
      title: title,
      left: [
        Text(
          'Default settings for new campaigns. Protected engine and safety instructions remain active.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (!_canStore) ...[
          const SizedBox(height: StorybookSpacing.small),
          const ErrorText(
            _notStoredMessage,
            key: Key('settings-not-stored'),
          ),
        ],
        const SizedBox(height: StorybookSpacing.small),
        ListenableBuilder(
          listenable: _form,
          builder: (context, _) => Wrap(
            spacing: StorybookSpacing.small,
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
        const SizedBox(height: StorybookSpacing.page),
        TextField(
          controller: _form.storyTone,
          decoration: const InputDecoration(
            labelText: 'Story and tone',
            hintText: 'Quiet, adventurous, dramatic...',
          ),
          maxLines: 3,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        TextField(
          controller: _form.worldRules,
          decoration: const InputDecoration(
            labelText: 'World rules',
            hintText: 'Magic has a cost...',
          ),
          maxLines: 4,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        TextField(
          controller: _form.customInstructions,
          decoration: const InputDecoration(
            labelText: 'Custom system instructions',
            hintText: 'Favor meaningful NPC reactions...',
          ),
          maxLines: 5,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        TextField(
          controller: _form.contentBoundaries,
          decoration: const InputDecoration(
            labelText: 'Content boundaries',
            hintText: 'Themes to avoid or handle carefully...',
          ),
          maxLines: 4,
        ),
        if (widget.houseRules != null) ...[
          const SizedBox(height: StorybookSpacing.medium),
          HouseRulesField(controller: _houseRules),
        ],
        // Closed at first, as on the new campaign page, so the page stays
        // short on a phone.
        if (widget.engineRules != null)
          ExpansionTile(
            key: const Key('default-engine-rules-section'),
            tilePadding: EdgeInsets.zero,
            title: const Text('Engine rules'),
            subtitle: Text(_engineRules.isStandard
                ? 'The 5e rules as written. For new D&D 5e campaigns.'
                : 'Changed. For new D&D 5e campaigns.'),
            children: [
              EngineRulesEditor(
                  rules: _engineRules,
                  onChanged: (rules) => setState(() => _engineRules = rules)),
            ],
          ),
        // Separates the prompts from the model when they share one page.
        const SizedBox(height: StorybookSpacing.medium),
      ],
      right: [
        if (widget.providers != null) ...[
          Text(
            'Models for story turns, the outline and character cards are set '
            'on the Providers page, under Default models.',
            key: const Key('campaign-settings-models-elsewhere'),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: StorybookSpacing.medium),
        ],
        CampaignModelFields(
            form: _form,
            catalog: widget.models,
            router: widget.providers,
            // Set on the Providers page (#510).
            showTaskPickers: false),
        const SizedBox(height: StorybookSpacing.large),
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
          onPressed: () {
            _form.reset();
            _houseRules.clear();
            setState(() => _engineRules = EngineRules.standard);
          },
          child: const Text('Reset campaign settings'),
        ),
      ],
    );
  }
}
