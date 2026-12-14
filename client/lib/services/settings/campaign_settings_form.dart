import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../../engine/engine.dart' show estimateTokens;
import '../campaign_prompt_settings.dart';
import '../campaign_settings_randomizer.dart';

/// The campaign settings form: its text fields, validation, randomize with
/// undo, and the preview text. The page only lays it out.
///
/// A blank model field means "use the app's default".
class CampaignSettingsForm extends ChangeNotifier {
  CampaignSettingsForm() {
    _saved = _values;
  }

  final storyTone = TextEditingController();
  final worldRules = TextEditingController();
  final customInstructions = TextEditingController();
  final contentBoundaries = TextEditingController();
  final model = TextEditingController();
  final temperature = TextEditingController();
  final maxOutputTokens = TextEditingController();

  /// The provider of [model], for story turns (#446). Never null here; it
  /// is nullable only so one picker serves every task.
  final provider = ValueNotifier<String?>(openRouterProviderId);

  /// Each separate task's provider (#446); null uses the campaign's choice.
  final taskProviders = {
    for (final task in ModelTask.separate) task: ValueNotifier<String?>(null),
  };

  /// Each separate task's model; blank is the provider's default.
  final taskModels = {
    for (final task in ModelTask.separate) task: TextEditingController(),
  };

  /// The backup provider for story turns (#448); null for none.
  final backupProvider = ValueNotifier<String?>(null);

  /// The backup's model; blank is the provider's default.
  final backupModel = TextEditingController();

  /// The fallback provider for story turns a model refuses (#699); null
  /// for none.
  final nsfwFallbackProvider = ValueNotifier<String?>(null);

  /// The fallback's model; blank is the provider's default.
  final nsfwFallbackModel = TextEditingController();

  /// Whether the model may reason as it likes on story turns (#481).
  final reasoning = ValueNotifier<bool>(false);

  /// Story and world text from before the last randomize, for Undo.
  ({String storyTone, String worldRules})? _beforeRandomize;

  /// The three fill fields from before the last fill, for Undo (#719).
  ({
    String storyTone,
    String worldRules,
    String customInstructions
  })? _beforeFill;

  /// The label of the temperature field, with its range.
  static final temperatureLabel =
      'Temperature (${_plain(minTemperature)}–${_plain(maxTemperature)})';

  /// Whether the last fill can be undone.
  bool get canUndoFill => _beforeFill != null;

  /// Whether the last randomize can be undone.
  bool get canUndoRandomize => _beforeRandomize != null;

  /// The fields as last loaded or saved (#537).
  late List<Object?> _saved;

  /// Every field's value, as typed.
  List<Object?> get _values => [
        for (final controller in _controllers) controller.text,
        for (final notifier in _notifiers) notifier.value,
      ];

  List<TextEditingController> get _controllers => [
        storyTone,
        worldRules,
        customInstructions,
        contentBoundaries,
        model,
        temperature,
        maxOutputTokens,
        ...taskModels.values,
        backupModel,
        nsfwFallbackModel,
      ];

  List<ValueNotifier<Object?>> get _notifiers => [
        provider,
        ...taskProviders.values,
        backupProvider,
        nsfwFallbackProvider,
        reasoning,
      ];

  /// Notifies on every edit to any field (#537).
  late final Listenable edits =
      Listenable.merge([this, ..._controllers, ..._notifiers]);

  /// Whether the fields differ from what was last loaded or saved (#537),
  /// randomized values not yet saved included.
  bool get isDirty => !listEquals(_values, _saved);

  /// Takes the fields as they are now as saved (#537): after loading the
  /// stored settings, and after saving them.
  void markSaved() {
    _saved = _values;
    notifyListeners();
  }

  /// Shows [settings] in the fields.
  void fill(CampaignPromptSettings settings) {
    storyTone.text = settings.storyTone;
    worldRules.text = settings.worldRules;
    customInstructions.text = settings.customInstructions;
    contentBoundaries.text = settings.contentBoundaries;
    model.text = settings.modelSettings.model ?? '';
    temperature.text = settings.modelSettings.temperature?.toString() ?? '';
    maxOutputTokens.text =
        settings.modelSettings.maxOutputTokens?.toString() ?? '';
    provider.value = settings.modelSettings.provider;
    for (final task in ModelTask.separate) {
      final choice = settings.modelSettings.tasks[task];
      taskProviders[task]!.value = choice?.provider;
      taskModels[task]!.text = choice?.model ?? '';
    }
    backupProvider.value = settings.modelSettings.backup?.provider;
    backupModel.text = settings.modelSettings.backup?.model ?? '';
    nsfwFallbackProvider.value = settings.modelSettings.nsfwFallback?.provider;
    nsfwFallbackModel.text = settings.modelSettings.nsfwFallback?.model ?? '';
    reasoning.value = settings.modelSettings.reasoning;
    notifyListeners();
  }

  /// Returns every field to the engine defaults.
  void reset() => fill(const CampaignPromptSettings());

  /// The settings in the fields. Check [validate] first: a field that does
  /// not parse is read as "use the default".
  CampaignPromptSettings get settings => CampaignPromptSettings(
        storyTone: storyTone.text.trim(),
        worldRules: worldRules.text.trim(),
        customInstructions: customInstructions.text.trim(),
        contentBoundaries: contentBoundaries.text.trim(),
        modelSettings: CampaignModelSettings(
          model: _blankToNull(model.text),
          temperature: double.tryParse(temperature.text.trim()),
          maxOutputTokens: int.tryParse(maxOutputTokens.text.trim()),
          provider: provider.value ?? openRouterProviderId,
          tasks: {
            for (final task in ModelTask.separate)
              if (taskProviders[task]!.value case final taskProvider?)
                task: ModelChoice(
                  provider: taskProvider,
                  model: _blankToNull(taskModels[task]!.text),
                ),
          },
          backup: switch (backupProvider.value) {
            final backup? => ModelChoice(
                provider: backup, model: _blankToNull(backupModel.text)),
            null => null,
          },
          nsfwFallback: switch (nsfwFallbackProvider.value) {
            final fallback? => ModelChoice(
                provider: fallback,
                model: _blankToNull(nsfwFallbackModel.text)),
            null => null,
          },
          reasoning: reasoning.value,
        ),
      );

  /// Returns an error message, or null when the model settings are valid.
  /// A blank field is valid: it uses the default.
  String? validate() {
    final temperatureText = temperature.text.trim();
    final temperatureValue = double.tryParse(temperatureText);
    if (temperatureText.isNotEmpty &&
        (temperatureValue == null ||
            temperatureValue < minTemperature ||
            temperatureValue > maxTemperature)) {
      return 'Temperature must be a number from ${_plain(minTemperature)} '
          'to ${_plain(maxTemperature)}';
    }
    final tokensText = maxOutputTokens.text.trim();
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

  /// Writes the non-null values (#719), keeping all three fields' text for
  /// [undoFill]. Drops the randomize undo, which would now be stale.
  void applyFill({
    String? storyTone,
    String? worldRules,
    String? customInstructions,
  }) {
    _beforeFill = (
      storyTone: this.storyTone.text,
      worldRules: this.worldRules.text,
      customInstructions: this.customInstructions.text,
    );
    _beforeRandomize = null;
    if (storyTone != null) this.storyTone.text = storyTone;
    if (worldRules != null) this.worldRules.text = worldRules;
    if (customInstructions != null) {
      this.customInstructions.text = customInstructions;
    }
    notifyListeners();
  }

  /// Restores the three fields from before the last fill.
  void undoFill() {
    final before = _beforeFill;
    if (before == null) return;
    storyTone.text = before.storyTone;
    worldRules.text = before.worldRules;
    customInstructions.text = before.customInstructions;
    _beforeFill = null;
    notifyListeners();
  }

  /// Puts [result] in the story and world fields, keeping what was there
  /// for [undoRandomize].
  void applyRandomized(RandomizedSettings result) {
    _beforeRandomize = (
      storyTone: storyTone.text,
      worldRules: worldRules.text,
    );
    _beforeFill = null;
    storyTone.text = result.storyTone;
    worldRules.text = result.worldRules;
    notifyListeners();
  }

  /// Restores the story and world text from before the last randomize.
  void undoRandomize() {
    final before = _beforeRandomize;
    if (before == null) return;
    storyTone.text = before.storyTone;
    worldRules.text = before.worldRules;
    _beforeRandomize = null;
    notifyListeners();
  }

  /// The campaign layer of the director prompt and its size, as the
  /// preview shows it.
  String get preview {
    final current = settings;
    final layer = 'Story: ${current.storyTone}\n'
        'World: ${current.worldRules}\n'
        'Instructions: ${current.customInstructions}\n'
        'Boundaries: ${current.contentBoundaries}';
    return 'Campaign layer\n$layer\n\n'
        'Model: ${_modelLine(current.modelSettings)}\n'
        // The campaign layer only; the full prompt also holds the engine,
        // SX-5, character and scene layers.
        // Counted as the engine counts the prompt budget, in code points
        // (#589).
        'Estimated tokens for this layer: about ${estimateTokens(layer)}';
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    provider.dispose();
    backupProvider.dispose();
    nsfwFallbackProvider.dispose();
    reasoning.dispose();
    for (final notifier in taskProviders.values) {
      notifier.dispose();
    }
    super.dispose();
  }

  /// The model for the preview: OpenRouter's as before #446, another
  /// provider's with its ID.
  static String _modelLine(CampaignModelSettings settings) {
    final model = settings.model ?? 'default';
    return settings.provider == openRouterProviderId
        ? model
        : '$model (${settings.provider})';
  }

  static String? _blankToNull(String text) =>
      text.trim().isEmpty ? null : text.trim();

  /// [value] without a trailing `.0`, as a player would write it.
  static String _plain(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
