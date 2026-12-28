import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show EngineRules;
import '../services/campaign_prompt_settings.dart';
import '../services/campaigns/campaign_fill_failure.dart';
import '../services/campaigns/campaign_fill_generator.dart';
import '../services/characters/character_library_service.dart';
import '../services/campaign_settings_randomizer.dart';
import '../services/model_router.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/settings/campaign_settings_form.dart';
import '../services/settings/default_engine_rules_store.dart';
import '../services/settings/default_new_places_store.dart';
import '../services/settings/default_house_rules_store.dart';
import '../services/settings/default_prompt_settings_store.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'randomize_settings_dialog.dart';
import 'widgets/campaign_expandable_field.dart';
import 'widgets/campaign_fill_review.dart';
import 'widgets/campaign_model_fields.dart';
import 'widgets/discard_changes_dialog.dart';
import 'widgets/engine_rules_editor.dart';
import 'widgets/new_places_field.dart';
import 'widgets/fill_cards_dialog.dart';
import 'widgets/house_rules_field.dart';
import 'widgets/messages.dart';

export '../services/campaign_prompt_settings.dart';
export '../services/settings/default_prompt_settings_store.dart';

const _notStoredMessage =
    'This build has no local storage, so campaign '
    'settings cannot be saved. New campaigns use the engine defaults.';

/// Edits the default prompt settings that new campaigns copy when created.
class CampaignSettingsPage extends StatefulWidget {
  const CampaignSettingsPage({
    super.key,
    this.onSave,
    this.defaults,
    this.houseRules,
    this.engineRules,
    this.newPlaces,
    this.models,
    this.providers,
    this.newSeed = CampaignSettingsRandomizer.newSeed,
    this.fillGenerator,
    this.library,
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

  /// Where the default for **New places** is kept (#806): new campaigns
  /// start with it, and changing it changes no campaign already made. Null
  /// hides the setting, as with Advanced features off.
  final DefaultNewPlacesStore? newPlaces;

  /// OpenRouter's model list, for choosing the model from it. Without it,
  /// as in an offline build, the model is typed in.
  final OpenRouterModelCatalog? models;

  /// Offers a provider and model for the backup for story turns (#448).
  /// With it, the default models for story turns, the outline and
  /// character cards are set on the Providers page (#510), and this page
  /// never changes them. Without it, as in an offline build, only
  /// OpenRouter's model is chosen, here.
  final ModelRouter? providers;

  /// Expands the text fields and regenerates them from cards (#719). Null
  /// when offline: Expand is disabled and Regenerate from cards is hidden.
  final CampaignFillGenerator? fillGenerator;

  /// The device character library, where Regenerate from cards picks its
  /// cards. Null hides the button.
  final CharacterLibraryService? library;

  /// Seeds for the randomizer; tests pass a fixed sequence.
  final int Function() newSeed;

  @override
  State<CampaignSettingsPage> createState() => _CampaignSettingsPageState();
}

class _CampaignSettingsPageState extends State<CampaignSettingsPage> {
  final _form = CampaignSettingsForm();
  late bool _loading =
      widget.defaults != null ||
      widget.houseRules != null ||
      widget.engineRules != null ||
      widget.newPlaces != null;

  /// The default house rules (#670), and the text last loaded or saved.
  final _houseRules = TextEditingController();
  String _savedHouseRules = '';

  /// The default engine rules (#683), and the rules last loaded or saved.
  EngineRules _engineRules = EngineRules.standard;
  EngineRules _savedEngineRules = EngineRules.standard;

  /// The default for New places (#806), and the value last loaded or saved.
  String _newPlaces = DefaultNewPlacesStore.fallback;
  String _savedNewPlaces = DefaultNewPlacesStore.fallback;

  /// The cards last picked for Regenerate from cards; Expand reads them too.
  List<Map<String, dynamic>> _cards = const [];

  /// The suggestions of the last Regenerate from cards, for the review.
  /// Nothing reaches the form until Accept.
  final Map<CampaignField, TextEditingController> _suggestions = {};
  bool _filling = false;
  String? _fillMessage;
  VoidCallback? _retry;

  /// Counts the reviews, so a reply that comes after Discard, Accept or
  /// leaving the page is dropped.
  int _fillGeneration = 0;
  final Map<CampaignField, int> _regenerateTokens = {};
  final Set<CampaignField> _regenerating = {};

  bool get _isDirty =>
      _form.isDirty ||
      _houseRules.text != _savedHouseRules ||
      _engineRules != _savedEngineRules ||
      _newPlaces != _savedNewPlaces;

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
    if (widget.newPlaces case final store?) {
      final value = await store.load();
      if (!mounted) return;
      _newPlaces = value;
      _savedNewPlaces = value;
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
    _fillGeneration++;
    _suggestions.values.forEach(_disposeLater);
    super.dispose();
  }

  /// Disposes [controller] once the frame that stops using it is done.
  void _disposeLater(TextEditingController controller) {
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  TextEditingController _controllerOf(CampaignField field) => switch (field) {
    CampaignField.storyTone => _form.storyTone,
    CampaignField.worldRules => _form.worldRules,
    _ => _form.customInstructions,
  };

  /// Only the three fields this page writes are sent; content boundaries
  /// never are.
  Map<CampaignField, String> _fields({
    Map<CampaignField, String> override = const {},
  }) => {
    for (final field in CampaignField.settingsFields)
      field: _controllerOf(field).text,
    ...override,
  };

  Future<String> Function(String)? _expander(CampaignField field) {
    final generator = widget.fillGenerator;
    if (generator == null) return null;
    return (text) => generator.suggest(
      field,
      cards: _cards,
      fields: _fields(override: {field: text}),
    );
  }

  /// Shows [error] as the fill message and keeps [retry] for its button
  /// (#720). Nothing the player typed is touched.
  void _fillFailure(Object error, VoidCallback retry) {
    _fillMessage = campaignFillFailureMessage(
      error,
      action: 'Could not regenerate from cards',
    );
    _retry = campaignFillFailureRetryable(error) ? retry : null;
  }

  bool get _hasReview => _suggestions.isNotEmpty;

  /// Ends the review: later replies are dropped.
  void _endReview() {
    _fillGeneration++;
    _suggestions.values.forEach(_disposeLater);
    _suggestions.clear();
    _regenerating.clear();
    _filling = false;
    _fillMessage = null;
    _retry = null;
  }

  Future<void> _regenerateFromCards() async {
    final generator = widget.fillGenerator;
    final library = widget.library;
    if (generator == null || library == null || _filling) return;
    final cards = await showDialog<List<Map<String, dynamic>>>(
      context: context,
      builder: (_) => FillCardsDialog(library: library),
    );
    if (cards == null || !mounted) return;
    await _runFill(cards);
  }

  /// Writes the settings fields from [cards] for review. A retry reuses the
  /// same cards without asking again.
  Future<void> _runFill(List<Map<String, dynamic>> cards) async {
    final generator = widget.fillGenerator;
    if (generator == null || _filling) return;
    setState(() {
      _endReview();
      _cards = cards;
      _filling = true;
    });
    final generation = _fillGeneration;
    try {
      final result = await generator.regenerate(
        targets: CampaignField.settingsFields,
        cards: cards,
        fields: _fields(),
      );
      if (!mounted || generation != _fillGeneration) return;
      setState(() {
        for (final MapEntry(key: field, value: text) in result.entries) {
          _suggestions[field] = TextEditingController(text: text);
        }
        if (result.isEmpty) {
          _fillMessage =
              'The model sent nothing that could be used. Try again.';
        }
      });
    } catch (error) {
      if (!mounted || generation != _fillGeneration) return;
      setState(() => _fillFailure(error, () => _runFill(cards)));
    } finally {
      if (mounted && generation == _fillGeneration) {
        setState(() => _filling = false);
      }
    }
  }

  bool _current(CampaignField field, int token, int generation) =>
      mounted &&
      generation == _fillGeneration &&
      _regenerateTokens[field] == token;

  Future<void> _regenerateSuggestion(CampaignField field) async {
    final generator = widget.fillGenerator;
    final controller = _suggestions[field];
    if (generator == null || controller == null) return;
    final generation = _fillGeneration;
    final token = (_regenerateTokens[field] ?? 0) + 1;
    setState(() {
      _regenerateTokens[field] = token;
      _regenerating.add(field);
      _fillMessage = null;
      _retry = null;
    });
    try {
      final text = await generator.suggest(
        field,
        cards: _cards,
        fields: _fields()..remove(field),
      );
      if (!_current(field, token, generation)) return;
      setState(() => controller.text = text);
    } catch (error) {
      if (!_current(field, token, generation)) return;
      setState(() => _fillFailure(error, () => _regenerateSuggestion(field)));
    } finally {
      if (_current(field, token, generation)) {
        setState(() => _regenerating.remove(field));
      }
    }
  }

  void _clearSuggestion(CampaignField field) {
    final controller = _suggestions.remove(field);
    if (controller == null) return;
    setState(() {
      _regenerateTokens[field] = (_regenerateTokens[field] ?? 0) + 1;
      _regenerating.remove(field);
    });
    _disposeLater(controller);
  }

  void _acceptFill() {
    String? text(CampaignField field) {
      final value = _suggestions[field]?.text.trim();
      return value == null || value.isEmpty ? null : value;
    }

    _form.applyFill(
      storyTone: text(CampaignField.storyTone),
      worldRules: text(CampaignField.worldRules),
      customInstructions: text(CampaignField.customInstructions),
    );
    setState(_endReview);
    context.showMessage(
      'Regenerated settings applied. Save to keep them.',
      action: SnackBarAction(label: 'Undo', onPressed: _form.undoFill),
    );
  }

  Widget _fillReview() {
    const labels = {
      CampaignField.storyTone: ('story-tone', 'Story and tone', 1, 3),
      CampaignField.worldRules: ('world-rules', 'World rules', 1, 4),
      CampaignField.customInstructions: (
        'custom-instructions',
        'Custom system instructions',
        1,
        5,
      ),
    };
    final byId = {for (final field in labels.keys) labels[field]!.$1: field};
    return CampaignFillReview(
      intro:
          'Nothing is applied until you press Accept. Accepting replaces '
          'the text in these fields. Clear a suggestion to keep what you '
          'have.',
      texts: [
        for (final field in labels.keys)
          if (_suggestions[field] case final controller?)
            FillTextSuggestion(
              id: labels[field]!.$1,
              label: labels[field]!.$2,
              controller: controller,
              busy: _regenerating.contains(field),
              minLines: labels[field]!.$3,
              maxLines: labels[field]!.$4,
            ),
      ],
      onRegenerate: (id) => unawaited(_regenerateSuggestion(byId[id]!)),
      onClear: (id) => _clearSuggestion(byId[id]!),
      onAccept: _acceptFill,
      onDiscard: () => setState(_endReview),
    );
  }

  /// False when nothing keeps the settings, as in a browser build.
  bool get _canStore =>
      widget.defaults != null ||
      widget.houseRules != null ||
      widget.engineRules != null ||
      widget.newPlaces != null ||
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
            stored?.modelSettings ?? const CampaignModelSettings(),
          ),
        );
      }
      await widget.defaults?.save(settings);
      await widget.houseRules?.save(_houseRules.text);
      await widget.engineRules?.save(_engineRules);
      await widget.newPlaces?.save(_newPlaces);
    } catch (_) {
      _showMessage('Could not save campaign settings');
      return;
    }
    _form.markSaved();
    setState(() {
      _savedHouseRules = _houseRules.text;
      _savedEngineRules = _engineRules;
      _savedNewPlaces = _newPlaces;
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
          if (!didPop) unawaited(_confirmLeave());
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
          const ErrorText(_notStoredMessage, key: Key('settings-not-stored')),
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
              if (widget.fillGenerator != null && widget.library != null)
                FilledButton.tonal(
                  key: const Key('settings-regenerate'),
                  onPressed: _filling ? null : _regenerateFromCards,
                  child: _filling
                      ? const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 8),
                            Text('Regenerating…'),
                          ],
                        )
                      : const Text('Regenerate from cards'),
                ),
              if (_form.canUndoRandomize)
                TextButton(
                  onPressed: _form.undoRandomize,
                  child: const Text('Undo randomize'),
                ),
            ],
          ),
        ),
        if (widget.fillGenerator != null && widget.library != null)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.small),
            child: Text(
              'Writes new text from the cards you choose. Review it, then Save to keep it.',
              key: const Key('settings-regenerate-help'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (_fillMessage case final message?)
          ErrorText(message, key: const Key('settings-fill-message')),
        if (_retry case final retry? when _fillMessage != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('settings-fill-retry'),
              onPressed: _filling || _regenerating.isNotEmpty ? null : retry,
              child: const Text('Try again'),
            ),
          ),
        if (_hasReview) _fillReview(),
        const SizedBox(height: StorybookSpacing.page),
        CampaignExpandableField(
          controller: _form.storyTone,
          id: 'story-tone',
          label: 'Story and tone',
          hintText: 'Quiet, adventurous, dramatic...',
          expand: _expander(CampaignField.storyTone),
          maxLines: 3,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        CampaignExpandableField(
          controller: _form.worldRules,
          id: 'world-rules',
          label: 'World rules',
          hintText: 'Magic has a cost...',
          expand: _expander(CampaignField.worldRules),
          maxLines: 4,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        CampaignExpandableField(
          controller: _form.customInstructions,
          id: 'custom-instructions',
          label: 'Custom system instructions',
          hintText: 'Favor meaningful NPC reactions...',
          expand: _expander(CampaignField.customInstructions),
          maxLines: 5,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        CampaignExpandableField(
          controller: _form.contentBoundaries,
          id: 'content-boundaries',
          label: 'Content boundaries',
          hintText: 'Themes to avoid or handle carefully...',
          expand: null,
          showExpand: false,
          maxLines: 4,
        ),
        if (widget.houseRules != null) ...[
          const SizedBox(height: StorybookSpacing.medium),
          HouseRulesField(controller: _houseRules, clearable: true),
        ],
        // Closed at first, as on the new campaign page, so the page stays
        // short on a phone.
        if (widget.engineRules != null)
          ExpansionTile(
            key: const Key('default-engine-rules-section'),
            tilePadding: EdgeInsets.zero,
            title: const Text('Engine rules'),
            subtitle: Text(
              _engineRules.isStandard
                  ? 'The 5e rules as written. For new D&D 5e campaigns.'
                  : 'Changed. For new D&D 5e campaigns.',
            ),
            children: [
              EngineRulesEditor(
                rules: _engineRules,
                onChanged: (rules) => setState(() => _engineRules = rules),
              ),
            ],
          ),
        if (widget.newPlaces != null) ...[
          const SizedBox(height: StorybookSpacing.medium),
          NewPlacesField(
            key: const Key('default-new-places'),
            value: _newPlaces,
            onChanged: (value) => setState(() => _newPlaces = value),
          ),
        ],
        // Separates the prompts from the model when they share one page.
        const SizedBox(height: StorybookSpacing.medium),
      ],
      right: [
        if (widget.providers != null) ...[
          Text(
            'Models for story turns, rules and dice, the outline and character '
            'cards are set on the Providers page, under Default models.',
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
          showTaskPickers: false,
        ),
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
            setState(() {
              _engineRules = EngineRules.standard;
              _newPlaces = DefaultNewPlacesStore.fallback;
            });
          },
          child: const Text('Reset campaign settings'),
        ),
      ],
    );
  }
}
