import 'package:material_ui/material_ui.dart';

import '../screens/widgets/model_slot_row.dart';
import '../services/model_router.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/settings/campaign_settings_form.dart';
import '../theme/storybook_theme.dart';

/// The fallback provider and model for story turns a model refuses (#699).
class RefusalFallbackPicker extends StatelessWidget {
  const RefusalFallbackPicker({
    required this.form,
    required this.router,
    this.catalog,
    super.key,
  });

  final CampaignSettingsForm form;
  final ModelRouter router;
  final OpenRouterModelCatalog? catalog;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(height: StorybookSpacing.medium),
      ModelSlotRow(
        router: router,
        provider: form.nsfwFallbackProvider,
        model: form.nsfwFallbackModel,
        maxOutputTokens: form.maxOutputTokens,
        openRouterModels: catalog,
        label: 'Fallback when a model refuses',
        fieldKey: 'nsfw-fallback',
        noneLabel: 'No fallback',
      ),
      Padding(
        padding: const EdgeInsets.only(top: StorybookSpacing.small),
        child: Text(
          'In Explicit mode, when the story turns\' model refuses a turn, '
          'the turn is tried once with this provider and model, which '
          'should be one built for the content. It is used for refusals '
          'only; the backup above is for limits and outages. An outline '
          'that is refused is asked for once here too.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );
}
