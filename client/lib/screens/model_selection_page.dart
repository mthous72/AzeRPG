import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../explicit_feature.dart';
import '../services/campaign_prompt_settings.dart' show defaultModel;
import '../services/model_router.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/openrouter_models.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';
import 'widgets/model_picker.dart';
import 'widgets/provider_model_picker.dart' show modelDetails;

/// What [ModelSelectionPage] pops: a provider and one of its models. A null
/// [provider] is the slot's "none" choice ("Same as story turns"); a blank
/// [model] is the provider's default.
typedef ModelSelection = ({String? provider, String model});

/// The one page every campaign model slot is chosen on (#1058): the
/// providers that can be used, then every model the chosen one offers, free
/// or paid. A tap chooses and goes back; Back changes nothing.
class ModelSelectionPage extends StatefulWidget {
  const ModelSelectionPage({
    required this.router,
    required this.title,
    required this.provider,
    required this.model,
    required this.outputTokens,
    this.openRouterModels,
    this.noneLabel,
    super.key,
  });

  final ModelRouter router;

  /// The slot's name, such as "Outline".
  final String title;

  /// The slot's saved choice.
  final String? provider;
  final String model;

  /// The campaign's maximum output tokens, for the cost estimate.
  final int outputTokens;

  /// OpenRouter's priced list; without it OpenRouter's model is typed in.
  final OpenRouterModelCatalog? openRouterModels;

  /// The label of the choice of no provider; null when one must be chosen.
  final String? noneLabel;

  @override
  State<ModelSelectionPage> createState() => _ModelSelectionPageState();
}

class _ModelSelectionPageState extends State<ModelSelectionPage> {
  final _query = TextEditingController();
  late final _typed = TextEditingController(
    text: widget.provider == openRouterProviderId ? widget.model : '',
  );

  /// The providers that can be used, or null while they are read.
  List<ProviderOption>? _options;

  /// The provider whose models are shown.
  String? _provider;

  /// Why the saved provider is not offered, if it is not.
  String? _unusable;

  OpenRouterModelList? _openRouter;
  ProviderModelList? _list;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProviders());
  }

  @override
  void dispose() {
    _query.dispose();
    _typed.dispose();
    super.dispose();
  }

  Future<void> _loadProviders() async {
    List<ProviderOption> options;
    try {
      options = await widget.router.providerOptions();
    } catch (error) {
      debugPrint('provider list failed: ${error.runtimeType}');
      options = const [];
    }
    final saved = widget.provider;
    final usable = options.any((option) => option.id == saved);
    String? unusable;
    if (saved != null && !usable) {
      final name = await widget.router.providerName(saved);
      unusable =
          '$name cannot be used now: no key is saved, or it is '
          'not on this device.';
    }
    if (!mounted) return;
    setState(() {
      _options = options;
      _unusable = unusable;
    });
    final first = options.isEmpty ? null : options.first.id;
    _show(usable ? saved : first);
  }

  /// Shows [provider]'s models.
  void _show(String? provider) {
    setState(() {
      _provider = provider;
      _list = null;
      _error = null;
      _loading = false;
      _query.clear();
    });
    if (provider == null) return;
    if (provider != openRouterProviderId) {
      unawaited(_loadList(provider));
    } else if (widget.openRouterModels case final catalog?) {
      if (_openRouter == null) unawaited(_loadOpenRouter(catalog.load));
    }
  }

  Future<void> _loadList(String provider) async {
    ProviderModelList list;
    try {
      list = await widget.router.modelsFor(provider);
    } catch (error) {
      debugPrint('provider model list failed: ${error.runtimeType}');
      list = const ProviderModelList(
        models: [],
        liveError: 'Could not load the model list.',
      );
    }
    if (mounted && _provider == provider) setState(() => _list = list);
  }

  Future<void> _loadOpenRouter(
    Future<OpenRouterModelList> Function() fetch,
  ) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await fetch();
      if (mounted) setState(() => _openRouter = list);
    } catch (error) {
      // A failed refresh keeps the list already shown (#540).
      if (mounted) setState(() => _error = modelListError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _pick(String? provider, String model) =>
      Navigator.of(context)
          .pop<ModelSelection>((provider: provider, model: model));

  /// Whether [id] of the shown provider is the saved choice; blank is its
  /// default.
  bool _chosen(String id) => widget.provider == _provider && widget.model == id;

  @override
  Widget build(BuildContext context) {
    final options = _options;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.title} model')),
      body: options == null
          ? const Center(child: Text('Loading providers...'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(StorybookSpacing.medium),
                      sliver: SliverToBoxAdapter(child: _header(options)),
                    ),
                    ..._models(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _header(List<ProviderOption> options) {
    final provider = _provider;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_unusable case final message?)
          ErrorText(message, key: const Key('model-page-unusable')),
        if (widget.noneLabel case final label?)
          ListTile(
            key: const Key('model-page-none'),
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            selected: widget.provider == null,
            onTap: () => _pick(null, ''),
          ),
        if (options.isEmpty)
          const Text(
            'No provider can be used yet. Save a key on the Providers page.',
          )
        else ...[
          DropdownButtonFormField<String>(
            key: const Key('model-page-provider'),
            initialValue: provider,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Provider'),
            items: [
              for (final option in options)
                DropdownMenuItem(value: option.id, child: Text(option.name)),
            ],
            onChanged: (id) {
              if (id != _provider) _show(id);
            },
          ),
          const SizedBox(height: StorybookSpacing.small),
          if (_typedOnly)
            ..._typedModel()
          else
            TextField(
              key: const Key('model-page-search'),
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Search models',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ..._notes(),
        ],
      ],
    );
  }

  bool get _typedOnly =>
      _provider == openRouterProviderId && widget.openRouterModels == null;

  List<Widget> _typedModel() => [
    TextField(
      key: const Key('model-page-typed'),
      controller: _typed,
      decoration: const InputDecoration(
        labelText: 'OpenRouter model',
        hintText: 'Default ($defaultModel)',
      ),
    ),
    const SizedBox(height: StorybookSpacing.small),
    FilledButton(
      key: const Key('model-page-use-typed'),
      onPressed: () => _pick(openRouterProviderId, _typed.text.trim()),
      child: const Text('Use this model'),
    ),
  ];

  /// What is said of the list shown, and of the saved model in it.
  List<Widget> _notes() {
    final small = Theme.of(context).textTheme.bodySmall;
    final saved = widget.provider == _provider;
    if (_provider == openRouterProviderId) {
      final catalog = widget.openRouterModels;
      if (catalog == null) return const [];
      final list = _openRouter;
      final id = widget.model.isEmpty ? defaultModel : widget.model;
      final model = list?.find(id);
      return [
        if (list != null)
          Text(
            '${list.models.length} models, updated '
            '${listDate(list.fetchedAt)}. '
            'Prices are per million tokens.',
            style: small,
          ),
        if (list != null)
          TextButton.icon(
            key: const Key('model-page-refresh'),
            onPressed: _loading ? null : () => _loadOpenRouter(catalog.refresh),
            icon: const Icon(Icons.refresh),
            label: Text(_loading ? 'Refreshing...' : 'Refresh list'),
          ),
        if (_loading && list == null)
          const Text("Loading OpenRouter's model list..."),
        if (_error case final error?) ErrorText(error),
        if (_error != null && list == null && !_loading)
          TextButton(
            onPressed: () => _loadOpenRouter(catalog.refresh),
            child: const Text('Retry'),
          ),
        if (saved && list != null && model == null)
          const ErrorText(
            "The chosen model is not in OpenRouter's current list.",
            key: Key('model-page-not-listed'),
          ),
        if (saved && model != null) Text('Chosen: ${model.name}'),
        if (saved && model != null)
          ModelCostEstimate(model: model, outputTokens: widget.outputTokens),
        if (saved) ?_flag(id),
      ];
    }
    final list = _list;
    if (list == null) return const [Text('Loading models...')];
    return [
      if (list.liveError case final error?)
        Text(
          list.custom
              ? 'Showing the models you saved. $error'
              : list.paid
              ? 'Showing the models AzeRPG suggests. $error'
              : 'Showing the free models AzeRPG knows. $error',
          style: small,
        ),
      if (saved && widget.model.isNotEmpty && list.find(widget.model) == null)
        const ErrorText(
          "The chosen model is not in this provider's list.",
          key: Key('model-page-not-listed'),
        ),
      if (saved)
        ?_flag(
          widget.model.isEmpty ? list.models.firstOrNull?.id : widget.model,
        ),
    ];
  }

  /// The refused-Explicit warning for the saved model [id] (#700).
  Widget? _flag(String? id) {
    final store = widget.router.refusalFlags;
    final provider = _provider;
    return store == null || provider == null || id == null
        ? null
        : explicitFeature?.refusalNotice(
            store: store,
            provider: provider,
            model: id,
          );
  }

  /// The default model's row, then the models that match the search.
  List<Widget> _models() {
    final provider = _provider;
    if (provider == null || _typedOnly) return const [];
    final query = _query.text.trim().toLowerCase();
    Widget defaultRow(String subtitle) => SliverToBoxAdapter(
      child: ListTile(
        key: const Key('model-page-default'),
        title: const Text('Use the default model'),
        subtitle: Text(subtitle),
        selected: _chosen(''),
        onTap: () => _pick(provider, ''),
      ),
    );
    const noMatches = SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.all(StorybookSpacing.medium),
        child: Text('No models match the search.'),
      ),
    );
    if (provider == openRouterProviderId) {
      final matches = _openRouter?.search(_query.text);
      if (matches == null) return [defaultRow(defaultModel)];
      return [
        defaultRow(defaultModel),
        SliverList.builder(
          itemCount: matches.length,
          itemBuilder: (context, index) {
            final model = matches[index];
            return ModelTile(
              model: model,
              selected: _chosen(model.id),
              expensive: model.isExpensive(outputTokens: widget.outputTokens),
              onTap: () => _pick(provider, model.id),
            );
          },
        ),
        if (matches.isEmpty) noMatches,
      ];
    }
    final list = _list;
    if (list == null) return const [];
    final matches = [
      for (final model in list.models)
        if (query.isEmpty ||
            model.id.toLowerCase().contains(query) ||
            model.name.toLowerCase().contains(query))
          model,
    ];
    return [
      defaultRow(list.models.isEmpty ? '' : list.models.first.id),
      SliverList.builder(
        itemCount: matches.length,
        itemBuilder: (context, index) {
          final model = matches[index];
          return ListTile(
            key: Key('provider-model-${model.id}'),
            title: Text(model.name),
            subtitle: Text('${model.id}\n${modelDetails(model)}'),
            isThreeLine: true,
            selected: _chosen(model.id),
            onTap: () => _pick(provider, model.id),
          );
        },
      ),
      if (matches.isEmpty) noMatches,
    ];
  }
}
