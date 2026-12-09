import 'package:flutter/widgets.dart';

import '../campaign_prompt_settings.dart';
import '../campaign_settings_randomizer.dart';

/// The campaign settings form: its text fields, validation, randomize with
/// undo, and the preview text. The page only lays it out.
///
/// A blank model field means "use the default": the server's in backend
/// mode, the app's otherwise.
class CampaignSettingsForm extends ChangeNotifier {
  final storyTone = TextEditingController();
  final worldRules = TextEditingController();
  final customInstructions = TextEditingController();
  final contentBoundaries = TextEditingController();
  final model = TextEditingController();
  final temperature = TextEditingController();
  final maxOutputTokens = TextEditingController();

  /// Story and world text from before the last randomize, for Undo.
  ({String storyTone, String worldRules})? _beforeRandomize;

  /// The label of the temperature field, with its range.
  static final temperatureLabel =
      'Temperature (${_plain(minTemperature)}–${_plain(maxTemperature)})';

  /// Whether the last randomize can be undone.
  bool get canUndoRandomize => _beforeRandomize != null;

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

  /// Puts [result] in the story and world fields, keeping what was there
  /// for [undoRandomize].
  void applyRandomized(RandomizedSettings result) {
    _beforeRandomize = (
      storyTone: storyTone.text,
      worldRules: worldRules.text,
    );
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
        'Model: ${current.modelSettings.model ?? 'default'}\n'
        // The campaign layer only; the full prompt also holds the engine,
        // SX-5, character and scene layers.
        'Estimated tokens for this layer: about ${estimateTokens(layer)}';
  }

  @override
  void dispose() {
    for (final controller in [
      storyTone,
      worldRules,
      customInstructions,
      contentBoundaries,
      model,
      temperature,
      maxOutputTokens,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  static String? _blankToNull(String text) =>
      text.trim().isEmpty ? null : text.trim();

  /// [value] without a trailing `.0`, as a player would write it.
  static String _plain(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
