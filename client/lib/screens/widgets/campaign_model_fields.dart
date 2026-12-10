import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/settings/campaign_settings_form.dart';
import '../../theme/storybook_theme.dart';
import 'model_picker.dart';

/// A campaign's model, temperature and maximum output tokens, in [form]'s
/// fields: the default Campaign settings and the play screen's Model
/// dialog lay them out the same way (#324, #334).
///
/// With [catalog] the model is chosen from OpenRouter's list; without it,
/// as in an offline build, the model is typed in.
class CampaignModelFields extends StatelessWidget {
  const CampaignModelFields({required this.form, this.catalog, super.key});

  final CampaignSettingsForm form;
  final OpenRouterModelCatalog? catalog;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (catalog case final models?)
            ModelPickerField(
              catalog: models,
              model: form.model,
              maxOutputTokens: form.maxOutputTokens,
            )
          else
            TextField(
              controller: form.model,
              decoration: const InputDecoration(
                labelText: 'OpenRouter model',
                hintText: 'Default ($defaultModel)',
                helperText: 'Leave a model field blank to use the default.',
              ),
            ),
          const SizedBox(height: StorybookSpacing.medium),
          TextField(
            controller: form.temperature,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: CampaignSettingsForm.temperatureLabel,
              hintText: 'Default ($defaultTemperature)',
            ),
          ),
          const SizedBox(height: StorybookSpacing.medium),
          TextField(
            controller: form.maxOutputTokens,
            keyboardType: TextInputType.number,
            decoration:
                const InputDecoration(labelText: 'Maximum output tokens'),
          ),
        ],
      );
}
