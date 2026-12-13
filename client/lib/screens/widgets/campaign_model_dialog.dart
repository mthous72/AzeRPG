import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart';
import '../../services/model_router.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/settings/campaign_settings_form.dart';
import '../../theme/storybook_theme.dart';
import 'campaign_model_fields.dart';
import 'cards_context_note.dart';
import 'messages.dart';

/// Changes one campaign's model, temperature and maximum output tokens
/// (#334). Pops the settings chosen, or null when cancelled.
///
/// A blank field uses the default. A model that is not in OpenRouter's
/// list is only a warning, as on the Campaign settings page, so it can be
/// saved.
///
/// With [advanced] off (#535), as from the missing-key banner in simple
/// mode, only the story turns' provider and model are shown; the rest are
/// saved as they were.
class CampaignModelDialog extends StatefulWidget {
  const CampaignModelDialog(
      {required this.current,
      this.catalog,
      this.router,
      this.onMakeDefaults,
      this.advanced = true,
      this.cardTokens,
      super.key});

  /// The campaign's stored model settings, shown in the fields.
  final CampaignModelSettings current;

  /// OpenRouter's model list. Without it the model is typed in.
  final OpenRouterModelCatalog? catalog;

  /// Offers a provider and model for each task (#446). Without it only
  /// OpenRouter's model is chosen.
  final ModelRouter? router;

  /// Saves the chosen models as the default models (#510): offers Make
  /// these my defaults. Throws when they cannot be saved.
  final Future<void> Function(CampaignModelSettings models)? onMakeDefaults;

  /// Whether the advanced features are shown (#430, ADR-013). Off, only
  /// the story turns' provider and model are offered, and Make these my
  /// defaults is hidden: simple mode sets the defaults on the Providers
  /// page (#535).
  final bool advanced;

  /// The tokens the campaign's player character and primary NPC cards take
  /// in a prompt (#531). With [router], a note says when they take more
  /// than half the chosen story model's context. Null: no note.
  final int? cardTokens;

  @override
  State<CampaignModelDialog> createState() => _CampaignModelDialogState();
}

class _CampaignModelDialogState extends State<CampaignModelDialog> {
  final _form = CampaignSettingsForm();
  String? _error;

  /// The story turns' provider and model, for the cards' note (#531).
  late final _storyModel = Listenable.merge([_form.provider, _form.model]);

  @override
  void initState() {
    super.initState();
    _form.fill(CampaignPromptSettings(modelSettings: widget.current));
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  void _save() {
    final error = _form.validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(_form.settings.modelSettings);
  }

  /// Saves the dialog's models as the default models; the dialog stays
  /// open.
  Future<void> _makeDefaults(
      Future<void> Function(CampaignModelSettings) save) async {
    final error = _form.validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    String message;
    try {
      await save(_form.settings.modelSettings);
      message = 'These models are now your defaults. New campaigns start '
          'with them.';
    } catch (_) {
      message = 'The default models could not be saved.';
    }
    if (mounted) context.showMessage(message);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Model'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              CampaignModelFields(
                  form: _form,
                  catalog: widget.catalog,
                  router: widget.router,
                  advanced: widget.advanced),
              if ((widget.router, widget.cardTokens)
                  case (final router?, final tokens?))
                CardsContextNote(
                  cardTokens: tokens,
                  model: () =>
                      router.turnsModelContext(_form.settings.modelSettings),
                  changes: _storyModel,
                ),
              const SizedBox(height: StorybookSpacing.medium),
              if (_error case final error?) ...[
                ErrorText(error),
                const SizedBox(height: StorybookSpacing.medium),
              ],
              const Text('Applies from the next turn. Turns already played '
                  'keep the model that wrote them.'),
            ],
          ),
        ),
        actions: [
          if (widget.onMakeDefaults case final save? when widget.advanced)
            TextButton(
              key: const Key('campaign-model-make-defaults'),
              onPressed: () => _makeDefaults(save),
              child: const Text('Make these my defaults'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('campaign-model-save'),
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      );
}
