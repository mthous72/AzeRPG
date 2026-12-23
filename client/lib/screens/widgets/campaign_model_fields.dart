import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart';
import '../../services/model_router.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/settings/campaign_settings_form.dart';
import '../../theme/storybook_theme.dart';
import 'model_picker.dart';
import 'model_slot_row.dart';
import 'provider_model_picker.dart';

/// The provider and model pickers for story turns and, with
/// [showSeparateTasks], the outline and character cards, in [form]'s fields
/// (#446). The Providers page's Default models (#510) and
/// [CampaignModelFields] lay them out the same way.
class ModelTaskPickers extends StatelessWidget {
  const ModelTaskPickers({
    required this.form,
    required this.router,
    this.catalog,
    this.showSeparateTasks = true,
    this.rows = false,
    super.key,
  });

  /// Whether each slot is a row that opens the model page (#1058), as it
  /// is everywhere but the Providers page.
  final bool rows;

  final CampaignSettingsForm form;
  final ModelRouter router;
  final OpenRouterModelCatalog? catalog;

  /// Whether the outline and character cards have their own pickers.
  final bool showSeparateTasks;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      _slot(
        provider: form.provider,
        model: form.model,
        label: 'Story turns',
        fieldKey: 'turns',
      ),
      if (showSeparateTasks) ...[
        if (!rows) const SizedBox(height: StorybookSpacing.medium),
        _slot(
          provider: form.taskProviders[ModelTask.outline]!,
          model: form.taskModels[ModelTask.outline]!,
          label: 'Outline',
          fieldKey: 'outline',
          sameAsLabel: 'Same as story turns',
        ),
        if (!rows) const SizedBox(height: StorybookSpacing.medium),
        _slot(
          provider: form.taskProviders[ModelTask.characters]!,
          model: form.taskModels[ModelTask.characters]!,
          label: 'Character cards',
          fieldKey: 'characters',
          sameAsLabel: "Story turns' provider, default model",
        ),
      ],
    ],
  );

  Widget _slot({
    required ValueNotifier<String?> provider,
    required TextEditingController model,
    required String label,
    required String fieldKey,
    String? sameAsLabel,
  }) => rows
      ? ModelSlotRow(
          router: router,
          provider: provider,
          model: model,
          maxOutputTokens: form.maxOutputTokens,
          openRouterModels: catalog,
          label: label,
          fieldKey: fieldKey,
          noneLabel: sameAsLabel,
        )
      : ProviderModelField(
          router: router,
          provider: provider,
          model: model,
          maxOutputTokens: form.maxOutputTokens,
          openRouterModels: catalog,
          label: '$label: provider',
          fieldKey: fieldKey,
          sameAsLabel: sameAsLabel,
        );
}

/// A campaign's model, temperature and maximum output tokens, in [form]'s
/// fields: the default Campaign settings and the play screen's Model
/// dialog lay them out the same way (#324, #334).
///
/// With [router] (#446) a provider and model are chosen for story turns,
/// and the outline and character cards may each have their own; with
/// [showTaskPickers] off (#510), as on the Campaign settings page, whose
/// default models are set on the Providers page, only the backup is
/// chosen here. Without a router, only OpenRouter's model is chosen: with
/// [catalog] from OpenRouter's list; without that either, as in an offline
/// build, it is typed in.
///
/// With [advanced] off (#535) only the story turns' provider and model are
/// shown; the fields left out keep their values in [form].
class CampaignModelFields extends StatelessWidget {
  const CampaignModelFields({
    required this.form,
    this.catalog,
    this.router,
    this.showTaskPickers = true,
    this.advanced = true,
    super.key,
  });

  final CampaignSettingsForm form;
  final OpenRouterModelCatalog? catalog;
  final ModelRouter? router;

  /// Whether the story turns, outline and character cards pickers are
  /// shown, when [router] is given.
  final bool showTaskPickers;

  /// Whether the advanced features are shown (#430, ADR-013): the outline
  /// and character cards' pickers, the backup, temperature, maximum output
  /// tokens and reasoning (#535).
  final bool advanced;

  /// The pickers for each task, when [router] is given.
  List<Widget> _taskPickers(BuildContext context, ModelRouter router) => [
    if (showTaskPickers) ...[
      ModelTaskPickers(
        form: form,
        router: router,
        catalog: catalog,
        showSeparateTasks: advanced,
        rows: true,
      ),
      if (advanced) const SizedBox(height: StorybookSpacing.medium),
    ],
    if (advanced) ..._backup(context, router),
    if (advanced) ..._nsfwFallback(context, router),
  ];

  /// The backup provider and model for story turns.
  List<Widget> _backup(BuildContext context, ModelRouter router) => [
    // Used once for a story turn when the story turns' provider says a
    // free limit was reached (#448).
    ModelSlotRow(
      router: router,
      provider: form.backupProvider,
      model: form.backupModel,
      maxOutputTokens: form.maxOutputTokens,
      openRouterModels: catalog,
      label: 'Backup for story turns',
      fieldKey: 'backup',
      noneLabel: 'No backup',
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

  /// The fallback provider and model for story turns a model refuses.
  List<Widget> _nsfwFallback(BuildContext context, ModelRouter router) => [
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
      if (advanced) ..._limits(),
    ],
  );

  /// The temperature, maximum output tokens and reasoning fields.
  List<Widget> _limits() => [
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
      decoration: const InputDecoration(labelText: 'Maximum output tokens'),
    ),
    // Off, a model that reasons first is asked to reason as little as
    // it can, so the output limit goes to the story (#481).
    ValueListenableBuilder<bool>(
      valueListenable: form.reasoning,
      builder: (context, reasoning, _) => SwitchListTile(
        key: const Key('campaign-model-reasoning'),
        contentPadding: EdgeInsets.zero,
        title: const Text('Let the model reason before each turn'),
        subtitle: const Text(
          'Slower and uses more of the output '
          'limit. Only some models reason, and only some providers are '
          'asked.',
        ),
        value: reasoning,
        onChanged: (value) => form.reasoning.value = value,
      ),
    ),
  ];
}
