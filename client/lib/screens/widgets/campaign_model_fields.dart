import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart';
import '../../services/model_router.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/settings/campaign_settings_form.dart';
import '../../theme/storybook_theme.dart';
import 'model_picker.dart';
import 'provider_model_picker.dart';

/// A campaign's model, temperature and maximum output tokens, in [form]'s
/// fields: the default Campaign settings and the play screen's Model
/// dialog lay them out the same way (#324, #334).
///
/// With [router] (#446) a provider and model are chosen for story turns,
/// and the outline and character cards may each have their own. Without
/// it, only OpenRouter's model is chosen: with [catalog] from OpenRouter's
/// list; without that either, as in an offline build, it is typed in.
class CampaignModelFields extends StatelessWidget {
  const CampaignModelFields(
      {required this.form, this.catalog, this.router, super.key});

  final CampaignSettingsForm form;
  final OpenRouterModelCatalog? catalog;
  final ModelRouter? router;

  /// The pickers for each task, when [router] is given.
  List<Widget> _taskPickers(BuildContext context, ModelRouter router) => [
        ProviderModelField(
          router: router,
          provider: form.provider,
          model: form.model,
          maxOutputTokens: form.maxOutputTokens,
          openRouterModels: catalog,
          label: 'Story turns: provider',
          fieldKey: 'turns',
        ),
        const SizedBox(height: StorybookSpacing.medium),
        ProviderModelField(
          router: router,
          provider: form.taskProviders[ModelTask.outline]!,
          model: form.taskModels[ModelTask.outline]!,
          maxOutputTokens: form.maxOutputTokens,
          openRouterModels: catalog,
          label: 'Outline: provider',
          fieldKey: 'outline',
          sameAsLabel: 'Same as story turns',
        ),
        const SizedBox(height: StorybookSpacing.medium),
        ProviderModelField(
          router: router,
          provider: form.taskProviders[ModelTask.characters]!,
          model: form.taskModels[ModelTask.characters]!,
          maxOutputTokens: form.maxOutputTokens,
          openRouterModels: catalog,
          label: 'Character cards: provider',
          fieldKey: 'characters',
          sameAsLabel: "Story turns' provider, default model",
        ),
        const SizedBox(height: StorybookSpacing.medium),
        // Used once for a story turn when the story turns' provider says a
        // free limit was reached (#448).
        ProviderModelField(
          router: router,
          provider: form.backupProvider,
          model: form.backupModel,
          maxOutputTokens: form.maxOutputTokens,
          openRouterModels: catalog,
          label: 'Backup for story turns: provider',
          fieldKey: 'backup',
          sameAsLabel: 'No backup',
        ),
        Padding(
          padding: const EdgeInsets.only(top: StorybookSpacing.small),
          child: Text(
            'When the story turns\' provider says a free limit was reached '
            'before any narration arrives, the turn is tried once with the '
            'backup.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ];

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (router case final router?)
            ..._taskPickers(context, router)
          else if (catalog case final models?)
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
          // Off, a model that reasons first is asked to reason as little as
          // it can, so the output limit goes to the story (#481).
          ValueListenableBuilder<bool>(
            valueListenable: form.reasoning,
            builder: (context, reasoning, _) => SwitchListTile(
              key: const Key('campaign-model-reasoning'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Let the model reason before each turn'),
              subtitle: const Text('Slower and uses more of the output '
                  'limit. Only some models reason, and only OpenRouter is '
                  'asked.'),
              value: reasoning,
              onChanged: (value) => form.reasoning.value = value,
            ),
          ),
        ],
      );
}
