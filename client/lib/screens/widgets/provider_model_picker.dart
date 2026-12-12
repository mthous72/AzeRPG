import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart' show defaultModel;
import '../../services/model_router.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/openrouter_models.dart';
import '../../theme/storybook_theme.dart';
import 'messages.dart';
import 'model_picker.dart';

/// A provider and one of its models (#446): the provider, from those with a
/// saved key, then its model. OpenRouter's models are chosen from its
/// priced list ([ModelPickerField]); another provider's from the catalog's
/// free models and the provider's live list.
///
/// [provider] holds the provider's ID. With [sameAsLabel], null is offered
/// as that choice ("Same as story turns") and hides the model. [model]
/// holds the model ID; blank is the provider's default. Changing the
/// provider clears the model.
class ProviderModelField extends StatefulWidget {
  const ProviderModelField({
    required this.router,
    required this.provider,
    required this.model,
    required this.maxOutputTokens,
    required this.label,
    required this.fieldKey,
    this.openRouterModels,
    this.sameAsLabel,
    super.key,
  });

  final ModelRouter router;
  final ValueNotifier<String?> provider;
  final TextEditingController model;
  final TextEditingController maxOutputTokens;

  /// The provider field's label, such as "Story turns: provider".
  final String label;

  /// Names this field's parts for tests: `<fieldKey>-provider` and so on.
  final String fieldKey;

  /// OpenRouter's priced model list; without it OpenRouter's model is
  /// typed in.
  final OpenRouterModelCatalog? openRouterModels;

  /// The label of the null choice; null when a provider must be chosen.
  final String? sameAsLabel;

  @override
  State<ProviderModelField> createState() => _ProviderModelFieldState();
}

class _ProviderModelFieldState extends State<ProviderModelField> {
  List<ProviderOption>? _options;

  /// The name of a chosen provider that has no key, which the list leaves
  /// out.
  String? _missingName;

  /// Whether the chosen provider is not on this device (#447).
  bool _missingUnknown = false;

  @override
  void initState() {
    super.initState();
    widget.provider.addListener(_changed);
    _load();
  }

  @override
  void dispose() {
    widget.provider.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
    _nameMissing();
  }

  Future<void> _load() async {
    List<ProviderOption> options;
    try {
      options = await widget.router.providerOptions();
    } catch (error) {
      debugPrint('provider list failed: $error');
      options = const [];
    }
    if (!mounted) return;
    setState(() => _options = options);
    await _nameMissing();
  }

  Future<void> _nameMissing() async {
    final id = widget.provider.value;
    final options = _options;
    if (id == null || options == null || options.any((o) => o.id == id)) {
      if (_missingName != null && mounted) setState(() => _missingName = null);
      return;
    }
    final name = await widget.router.providerName(id);
    final unknown =
        await widget.router.readiness(id) == ProviderReadiness.unknown;
    if (mounted && widget.provider.value == id) {
      setState(() {
        _missingName = name;
        _missingUnknown = unknown;
      });
    }
  }

  void _choose(String? id) {
    if (id == widget.provider.value) return;
    widget.model.text = '';
    widget.provider.value = id;
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final chosen = widget.provider.value;
    if (options == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: StorybookSpacing.small),
        child: Text('Loading providers...'),
      );
    }
    final listed = options.any((option) => option.id == chosen);
    final items = [
      if (widget.sameAsLabel case final label?)
        DropdownMenuItem<String?>(value: null, child: Text(label)),
      for (final option in options)
        DropdownMenuItem<String?>(value: option.id, child: Text(option.name)),
      if (chosen != null && !listed)
        DropdownMenuItem<String?>(
          value: chosen,
          child: Text(_missingUnknown
              ? '${_missingName ?? chosen} (not on this device)'
              : '${_missingName ?? chosen} (no key saved)'),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Built again when the choice changes from outside, as when saved
        // settings load: the field only reads its first value.
        KeyedSubtree(
          key: ValueKey('${widget.fieldKey}-provider-$chosen'),
          child: DropdownButtonFormField<String?>(
            key: Key('${widget.fieldKey}-provider'),
            initialValue: chosen,
            isExpanded: true,
            decoration: InputDecoration(labelText: widget.label),
            items: items,
            onChanged: _choose,
          ),
        ),
        if (chosen != null && !listed)
          ErrorText(
            _missingUnknown
                ? 'This provider is not on this device. Add it on the '
                    'Providers page, or choose another provider.'
                : 'No ${_missingName ?? chosen} key is saved. Save one on '
                    'the Providers page, or choose another provider.',
            key: Key('${widget.fieldKey}-no-key'),
          ),
        const SizedBox(height: StorybookSpacing.small),
        if (chosen == null)
          const SizedBox.shrink()
        else if (chosen == openRouterProviderId)
          if (widget.openRouterModels case final models?)
            ModelPickerField(
              key: ValueKey('${widget.fieldKey}-openrouter'),
              catalog: models,
              model: widget.model,
              maxOutputTokens: widget.maxOutputTokens,
            )
          else
            TextField(
              controller: widget.model,
              decoration: const InputDecoration(
                labelText: 'OpenRouter model',
                hintText: 'Default ($defaultModel)',
              ),
            )
        else
          _CatalogModelField(
            key: ValueKey('${widget.fieldKey}-$chosen'),
            router: widget.router,
            providerId: chosen,
            model: widget.model,
            fieldKey: widget.fieldKey,
          ),
      ],
    );
  }
}

/// The model of a provider other than OpenRouter: its name, context length
/// and image support when known, and a button that opens its list.
class _CatalogModelField extends StatefulWidget {
  const _CatalogModelField({
    required this.router,
    required this.providerId,
    required this.model,
    required this.fieldKey,
    super.key,
  });

  final ModelRouter router;
  final String providerId;
  final TextEditingController model;
  final String fieldKey;

  @override
  State<_CatalogModelField> createState() => _CatalogModelFieldState();
}

class _CatalogModelFieldState extends State<_CatalogModelField> {
  ProviderModelList? _list;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_changed);
    _load();
  }

  @override
  void dispose() {
    widget.model.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    ProviderModelList list;
    try {
      list = await widget.router.modelsFor(widget.providerId);
    } catch (error) {
      debugPrint('provider model list failed: $error');
      list = const ProviderModelList(
          models: [], liveError: 'Could not load the model list.');
    }
    if (mounted) setState(() => _list = list);
  }

  Future<void> _choose(ProviderModelList list) async {
    final chosenId = widget.model.text.trim();
    final chosen = await showDialog<String>(
      context: context,
      builder: (_) => ProviderModelDialog(
        list: list,
        selected: chosenId.isEmpty ? null : chosenId,
      ),
    );
    if (chosen != null) widget.model.text = chosen;
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    if (list == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: StorybookSpacing.small),
        child: Text('Loading models...'),
      );
    }
    final chosenId = widget.model.text.trim();
    final fallback = list.models.isEmpty ? null : list.models.first;
    final model = chosenId.isEmpty ? fallback : list.find(chosenId);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        InputDecorator(
          decoration: const InputDecoration(labelText: 'Model'),
          child: Text(
            chosenId.isEmpty
                ? 'Default: ${fallback?.name ?? 'none listed'}'
                : model?.name ?? chosenId,
            key: Key('${widget.fieldKey}-model-chosen'),
          ),
        ),
        const SizedBox(height: 4),
        if (model != null) ...[
          if (model.name != model.id)
            Text(model.id, style: theme.textTheme.bodySmall),
          Text(modelDetails(model),
              key: Key('${widget.fieldKey}-model-details')),
        ] else if (chosenId.isNotEmpty)
          const ErrorText(
            "Not in this provider's list. Turns may fail until another "
            'model is chosen.',
          ),
        if (list.liveError case final error?)
          Text(
              list.custom
                  ? 'Showing the models you saved. $error'
                  : list.paid
                      ? 'Showing the models AzeRPG suggests. $error'
                      : 'Showing the free models AzeRPG knows. $error',
              style: theme.textTheme.bodySmall),
        const SizedBox(height: StorybookSpacing.small),
        OutlinedButton.icon(
          key: Key('${widget.fieldKey}-choose-model'),
          onPressed: list.models.isEmpty ? null : () => _choose(list),
          icon: const Icon(Icons.list),
          label: const Text('Choose model'),
        ),
      ],
    );
  }
}

/// What is known of [model] on one line: free, paid (#508) or not in the
/// free list, context length and image support.
String modelDetails(ModelOption model) => [
      if (model.custom)
        'Your provider'
      else if (model.paid)
        'Paid (your account)'
      else if (model.free)
        'Free'
      else
        'Not in the free list',
      if (model.contextLength case final context?)
        '${formatContextLength(context)} context',
      if (model.vision) 'Reads images',
    ].join(' · ');

/// The searchable list of a provider's models. Pops the chosen model's ID,
/// an empty string for the provider's default, or null when cancelled.
class ProviderModelDialog extends StatefulWidget {
  const ProviderModelDialog({
    required this.list,
    required this.selected,
    super.key,
  });

  final ProviderModelList list;

  /// The chosen model's ID; null for the default.
  final String? selected;

  @override
  State<ProviderModelDialog> createState() => _ProviderModelDialogState();
}

class _ProviderModelDialogState extends State<ProviderModelDialog> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim().toLowerCase();
    final matches = [
      for (final model in widget.list.models)
        if (query.isEmpty ||
            model.id.toLowerCase().contains(query) ||
            model.name.toLowerCase().contains(query))
          model,
    ];
    final theme = Theme.of(context);
    final fallback =
        widget.list.models.isEmpty ? null : widget.list.models.first;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              StorybookSpacing.page,
              StorybookSpacing.page,
              StorybookSpacing.page,
              StorybookSpacing.small),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: CustomScrollView(
                  shrinkWrap: true,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Choose a model',
                              style: theme.textTheme.titleLarge),
                          const SizedBox(height: StorybookSpacing.medium),
                          TextField(
                            key: const Key('provider-model-search'),
                            controller: _query,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Search models',
                              prefixIcon: Icon(Icons.search),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.list.models.length} models. Free '
                            'limits change: check the provider.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    SliverList.builder(
                      itemCount: matches.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return ListTile(
                            title: const Text('Use the default model'),
                            subtitle: Text(fallback?.id ?? ''),
                            selected: widget.selected == null,
                            onTap: () => Navigator.of(context).pop(''),
                          );
                        }
                        final model = matches[index - 1];
                        return ListTile(
                          key: Key('provider-model-${model.id}'),
                          title: Text(model.name),
                          subtitle: Text('${model.id}\n${modelDetails(model)}'),
                          isThreeLine: true,
                          selected: model.id == widget.selected,
                          onTap: () => Navigator.of(context).pop(model.id),
                        );
                      },
                    ),
                    if (matches.isEmpty)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(StorybookSpacing.small),
                          child: Text('No models match the search.'),
                        ),
                      ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
