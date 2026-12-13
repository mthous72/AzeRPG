import 'package:material_ui/material_ui.dart';

import '../../services/campaign_prompt_settings.dart';
import '../../services/inference_client.dart';
import '../../services/openrouter_model_catalog.dart';
import '../../services/openrouter_models.dart';
import '../../theme/storybook_theme.dart';
import 'messages.dart';

const _noKeyMessage =
    'Save an OpenRouter key on the Providers page to choose from its models.';

/// The model field of the campaign settings: the chosen model with its
/// prices and a rough cost per turn, and a button that opens a searchable
/// list of OpenRouter's models (#324).
///
/// [model] holds the chosen model ID; blank means the default model.
/// [maxOutputTokens] is read for the cost estimate; blank or invalid means
/// the default.
class ModelPickerField extends StatefulWidget {
  const ModelPickerField({
    required this.catalog,
    required this.model,
    required this.maxOutputTokens,
    super.key,
  });

  final OpenRouterModelCatalog catalog;
  final TextEditingController model;
  final TextEditingController maxOutputTokens;

  @override
  State<ModelPickerField> createState() => _ModelPickerFieldState();
}

class _ModelPickerFieldState extends State<ModelPickerField> {
  OpenRouterModelList? _list;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_changed);
    widget.maxOutputTokens.addListener(_changed);
    _fetch(widget.catalog.load);
  }

  @override
  void dispose() {
    widget.model.removeListener(_changed);
    widget.maxOutputTokens.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _fetch(Future<OpenRouterModelList> Function() fetch) async {
    if (!_loading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await fetch();
      if (mounted) setState(() => _list = list);
    } catch (error) {
      if (mounted) setState(() => _error = modelListError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _chosenId => widget.model.text.trim();

  int get _outputTokens {
    final tokens = int.tryParse(widget.maxOutputTokens.text.trim());
    return tokens == null ||
            tokens < minOutputTokens ||
            tokens > maxOutputTokensLimit
        ? defaultMaxOutputTokens
        : tokens;
  }

  Future<void> _choose() async {
    final list = _list;
    if (list == null) return;
    final chosen = await showDialog<String>(
      context: context,
      builder: (_) => ModelPickerDialog(
        list: list,
        refresh: () async {
          final fresh = await widget.catalog.refresh();
          if (mounted) setState(() => _list = fresh);
          return fresh;
        },
        selected: _chosenId.isEmpty ? null : _chosenId,
        outputTokens: _outputTokens,
      ),
    );
    if (chosen != null) widget.model.text = chosen;
  }

  @override
  Widget build(BuildContext context) {
    final chosenId = _chosenId;
    final effectiveId = chosenId.isEmpty ? defaultModel : chosenId;
    final list = _list;
    final model = list?.find(effectiveId);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputDecorator(
          decoration: const InputDecoration(labelText: 'OpenRouter model'),
          child: Text(
            chosenId.isEmpty
                ? 'Default: ${model?.name ?? defaultModel}'
                : model?.name ?? chosenId,
            key: const Key('model-chosen'),
          ),
        ),
        const SizedBox(height: 4),
        if (model != null && model.name != effectiveId)
          Text(effectiveId, style: theme.textTheme.bodySmall),
        if (model != null) ...[
          Text(priceLine(model), key: const Key('model-price')),
          _CostEstimate(model: model, outputTokens: _outputTokens),
        ],
        if (list != null && model == null)
          const ErrorText(
            "Not in OpenRouter's current list. Turns may fail until another "
            'model is chosen.',
            key: Key('model-not-listed'),
          ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: StorybookSpacing.small),
            child: Text("Loading OpenRouter's model list..."),
          ),
        if (_error case final error?) ErrorText(error),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            OutlinedButton.icon(
              onPressed: list == null || _loading ? null : _choose,
              icon: const Icon(Icons.list),
              label: const Text('Choose model'),
            ),
            if (_error != null && !_loading)
              TextButton(
                onPressed: () => _fetch(widget.catalog.refresh),
                child: const Text('Retry'),
              ),
          ],
        ),
      ],
    );
  }
}

/// The searchable list of OpenRouter's models. Pops the chosen model's ID,
/// an empty string for the default model, or null when cancelled.
class ModelPickerDialog extends StatefulWidget {
  const ModelPickerDialog({
    required this.list,
    required this.refresh,
    required this.selected,
    required this.outputTokens,
    super.key,
  });

  final OpenRouterModelList list;

  /// Fetches the list again from OpenRouter.
  final Future<OpenRouterModelList> Function() refresh;

  /// The chosen model's ID; null for the default model.
  final String? selected;

  /// The campaign's maximum output tokens, for the expensive flag.
  final int outputTokens;

  @override
  State<ModelPickerDialog> createState() => _ModelPickerDialogState();
}

class _ModelPickerDialogState extends State<ModelPickerDialog> {
  late OpenRouterModelList _list = widget.list;
  final _query = TextEditingController();
  bool _refreshing = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _refreshing = true;
      _error = null;
    });
    try {
      final list = await widget.refresh();
      if (mounted) setState(() => _list = list);
    } catch (error) {
      // A failed refresh keeps the list already shown (#540).
      if (mounted) setState(() => _error = modelListError(error));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final matches = _list.search(_query.text);
    final theme = Theme.of(context);
    final fetched =
        _list.fetchedAt.toLocal().toIso8601String().substring(0, 10);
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
              // The heading, search and note scroll with the list, so the
              // picker fits a phone at large text (#340); the list stays
              // lazy.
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
                            key: const Key('model-search'),
                            controller: _query,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Search models',
                              prefixIcon: Icon(Icons.search),
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Wraps, so Refresh drops below the note when the
                          // two do not fit on one line.
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${_list.models.length} models, updated '
                                '$fetched. Prices are per million tokens.',
                                style: theme.textTheme.bodySmall,
                              ),
                              TextButton.icon(
                                onPressed: _refreshing ? null : _refresh,
                                icon: const Icon(Icons.refresh),
                                label: Text(_refreshing
                                    ? 'Refreshing...'
                                    : 'Refresh list'),
                              ),
                            ],
                          ),
                          if (_error case final error?) ErrorText(error),
                        ],
                      ),
                    ),
                    SliverList.builder(
                      itemCount: matches.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return ListTile(
                            title: const Text('Use the default model'),
                            subtitle: const Text(defaultModel),
                            selected: widget.selected == null,
                            onTap: () => Navigator.of(context).pop(''),
                          );
                        }
                        final model = matches[index - 1];
                        return _ModelTile(
                          model: model,
                          selected: model.id == widget.selected,
                          expensive: model.isExpensive(
                              outputTokens: widget.outputTokens),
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

class _ModelTile extends StatelessWidget {
  const _ModelTile({
    required this.model,
    required this.selected,
    required this.expensive,
    required this.onTap,
  });

  final OpenRouterModel model;
  final bool selected;
  final bool expensive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tag = model.isFree
        ? _Tag('Free', color: colors.primary)
        : expensive
            ? _Tag('Expensive', color: colors.error, icon: Icons.warning_amber)
            : null;
    return ListTile(
      key: Key('model-${model.id}'),
      title: Text(model.name),
      // The tag follows the price line, not the trailing slot, so a wide
      // tag at large text flows onto its own line (#340).
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${model.id}\n${priceLine(model)}'),
          if (tag != null) Wrap(children: [tag]),
        ],
      ),
      isThreeLine: true,
      selected: selected,
      onTap: onTap,
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
          ],
          // Flexible lets the label wrap at large text sizes instead of
          // running past the row.
          Flexible(child: Text(label, style: TextStyle(color: color))),
        ],
      );
}

/// The rough cost of a turn with the chosen model, flagged when it is
/// expensive.
class _CostEstimate extends StatelessWidget {
  const _CostEstimate({required this.model, required this.outputTokens});

  final OpenRouterModel model;
  final int outputTokens;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cost = model.estimatedTurnCost(outputTokens: outputTokens);
    if (cost == null || model.isFree) return const SizedBox.shrink();
    final basis = 'Estimate for about ${formatTokens(typicalPromptTokens)} '
        'prompt tokens and up to ${formatTokens(outputTokens)} output tokens.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Estimated cost per turn: about ${formatUsd(cost)}',
            key: const Key('model-turn-cost')),
        Text(basis, style: theme.textTheme.bodySmall),
        if (model.isExpensive(outputTokens: outputTokens))
          Padding(
            key: const Key('model-expensive'),
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(Icons.warning_amber,
                    size: 18, color: theme.colorScheme.error),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Expensive: ${formatUsd(expensiveTurnCost)} or more a '
                    'turn. A long campaign can cost a lot.',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A model's prices and context length on one line.
String priceLine(OpenRouterModel model) {
  final price = model.isFree
      ? 'Free'
      : model.hasPrice
          ? '${formatPerMillion(model.promptPrice!)} in, '
              '${formatPerMillion(model.completionPrice!)} out per million '
              'tokens'
          : 'Price varies by request';
  final context = model.contextLength;
  return context == null
      ? price
      : '$price · ${formatContextLength(context)} context';
}

/// The message for a model list that could not be loaded.
String listErrorMessage(InferenceException error) =>
    error.code == InferenceException.keyMissing
        ? _noKeyMessage
        : 'Could not load the model list: ${error.message}';

/// The message for any error from loading the model list, shared by the
/// field and the dialog so they cannot drift apart (#540).
///
/// An error that is not an [InferenceException] (storage or parsing, say)
/// is not about the key, so the message must not ask for one (#389). It is
/// logged by type only, so nothing that could hold the key is printed.
String modelListError(Object error) {
  if (error is InferenceException) return listErrorMessage(error);
  debugPrint('model list failed: ${error.runtimeType}');
  return 'Could not load the model list. Try again.';
}
