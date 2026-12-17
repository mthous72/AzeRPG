import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart';
import '../../services/model_router.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/providers_controller.dart';
import '../../services/settings/campaign_settings_form.dart';
import '../../theme/storybook_theme.dart';
import 'campaign_model_fields.dart';
import 'messages.dart';

/// The default models on the Providers page (#510): the provider and model
/// new campaigns tell their story with and, with [advanced], those for the
/// outline and character cards. The one place they are set; Use for
/// stories sets the story turns' choice too.
class DefaultModelsSection extends StatefulWidget {
  const DefaultModelsSection({
    required this.controller,
    required this.router,
    this.openRouterModels,
    this.advanced = false,
    super.key,
  });

  final ProvidersController controller;
  final ModelRouter router;
  final OpenRouterModelCatalog? openRouterModels;

  /// Whether the outline and character cards have their own pickers.
  final bool advanced;

  @override
  State<DefaultModelsSection> createState() => _DefaultModelsSectionState();
}

class _DefaultModelsSectionState extends State<DefaultModelsSection> {
  final _form = CampaignSettingsForm();

  /// The controller's default models the fields show, so a change made
  /// elsewhere (Use for stories, a save) fills them again.
  CampaignModelSettings? _shown;

  ProvidersController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_refill);
    _refill();
  }

  @override
  void didUpdateWidget(DefaultModelsSection old) {
    super.didUpdateWidget(old);
    if (!identical(old.controller, widget.controller)) {
      old.controller.removeListener(_refill);
      widget.controller.addListener(_refill);
      _refill();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_refill);
    _form.dispose();
    super.dispose();
  }

  void _refill() {
    final models = _controller.defaultModels;
    if (models == null || identical(models, _shown)) return;
    _shown = models;
    _form.fill(CampaignPromptSettings(modelSettings: models));
  }

  Future<void> _save() async {
    if (_form.validate() case final error?) {
      context.showMessage(error);
      return;
    }
    final saved = await _controller.saveDefaultModels(
      _form.settings.modelSettings,
    );
    if (saved && mounted) {
      context.showMessage(
        'Default models saved. New campaigns start with '
        'them.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: StorybookSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Default models',
            key: const Key('default-models'),
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: StorybookSpacing.small),
          const Text(
            'New campaigns start with these. A campaign that uses '
            'other models says so when it opens.',
          ),
          const SizedBox(height: StorybookSpacing.medium),
          ModelTaskPickers(
            form: _form,
            router: widget.router,
            catalog: widget.openRouterModels,
            showSeparateTasks: widget.advanced,
          ),
          const SizedBox(height: StorybookSpacing.medium),
          FilledButton.icon(
            key: const Key('default-models-save'),
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('Save default models'),
          ),
        ],
      ),
    );
  }
}
